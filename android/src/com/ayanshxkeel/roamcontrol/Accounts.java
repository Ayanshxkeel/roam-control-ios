package com.ayanshxkeel.roamcontrol;

import android.content.*;
import android.os.*;
import android.security.keystore.*;
import android.util.Base64;
import java.io.*;
import java.net.*;
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.concurrent.*;
import javax.crypto.*;
import javax.crypto.spec.GCMParameterSpec;
import org.json.*;

final class Accounts {
    static final String ENDPOINT = "https://overline-orcin.vercel.app/api/roam-accounts";
    private static final String KEY = "roam-session";
    private final SharedPreferences local;
    private final Handler main = new Handler(Looper.getMainLooper());
    private final ExecutorService queue = Executors.newSingleThreadExecutor();
    private volatile boolean closed;
    private String token;
    Accounts(Context context) {
        local = context.getSharedPreferences("signed-in",Context.MODE_PRIVATE);
        try {
            if (local.contains("iv")) {
                Cipher cipher = Cipher.getInstance("AES/GCM/NoPadding");
                cipher.init(Cipher.DECRYPT_MODE,key(),new GCMParameterSpec(128,Base64.decode(local.getString("iv",""),0)));
                token = new String(cipher.doFinal(Base64.decode(local.getString("cipher",""),0)),StandardCharsets.UTF_8);
            }
        } catch (Exception e) { clear(); }
    }
    boolean hasSession() { return token!=null; }
    private SecretKey key() throws Exception {
        KeyStore ks = KeyStore.getInstance("AndroidKeyStore"); ks.load(null);
        if (ks.containsAlias(KEY)) return (SecretKey)ks.getKey(KEY,null);
        KeyGenerator gen = KeyGenerator.getInstance("AES","AndroidKeyStore");
        gen.init(new KeyGenParameterSpec.Builder(KEY,KeyProperties.PURPOSE_ENCRYPT|KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build());
        return gen.generateKey();
    }
    boolean save(String received) {
        token=received;
        try {
            Cipher cipher=Cipher.getInstance("AES/GCM/NoPadding");
            cipher.init(Cipher.ENCRYPT_MODE,key());
            byte[] data=cipher.doFinal(token.getBytes(StandardCharsets.UTF_8));
            local.edit().putString("cipher",Base64.encodeToString(data,Base64.NO_WRAP))
                .putString("iv",Base64.encodeToString(cipher.getIV(),Base64.NO_WRAP)).apply();
            return true;
        } catch (Exception e) { local.edit().clear().apply(); return false; }
    }
    void clear() { token=null; local.edit().clear().apply(); }
    void close() { closed=true; queue.shutdown(); }
    interface Result { void done(JSONObject response,String message); }
    static JSONObject object(String... pairs) {
        JSONObject obj = new JSONObject();
        try { for (int i=0;i<pairs.length;i+=2) obj.put(pairs[i],pairs[i+1]); }
        catch (JSONException impossible) { throw new IllegalArgumentException(impossible); }
        return obj;
    }
    void call(JSONObject body, Result callback) {
        String auth = token;
        queue.execute(() -> {
            HttpURLConnection c=null;
            try {
                c=(HttpURLConnection)new URL(ENDPOINT).openConnection();
                c.setRequestMethod("POST"); c.setInstanceFollowRedirects(false);
                c.setConnectTimeout(10000); c.setReadTimeout(15000); c.setUseCaches(false);
                c.setRequestProperty("Content-Type","application/json");
                if (auth!=null) c.setRequestProperty("Authorization","Bearer "+auth);
                c.setDoOutput(true);
                try (OutputStream out=c.getOutputStream()) { out.write(body.toString().getBytes(StandardCharsets.UTF_8)); }
                int code=c.getResponseCode();
                boolean ok=code>=200 && code<300;
                try (InputStream in=ok?c.getInputStream():c.getErrorStream()) {
                    if (in==null) throw new IOException();
                    ByteArrayOutputStream sink=new ByteArrayOutputStream();
                    byte[] block=new byte[8192];
                    int n;
                    while ((n=in.read(block))>=0) {
                        if (sink.size()+n>2_000_000) throw new IOException();
                        sink.write(block,0,n);
                    }
                    JSONObject result=new JSONObject(sink.toString("UTF-8"));
                    main.post(() -> {
                        if (closed || token!=auth) return;
                        if (code==401 && "SESSION_INVALID".equals(result.optString("code"))) clear();
                        callback.done(ok?result:null,ok?null:result.optString("message","Please try again."));
                    });
                }
            } catch (Exception ex) {
                main.post(() -> {
                    if (!closed && token==auth) callback.done(null,"Can't reach Roam. Check your connection and try again.");
                });
            } finally { if (c!=null) c.disconnect(); }
        });
    }
}
