package com.ayanshxkeel.roamcontrol;

import android.Manifest;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.location.*;
import android.net.Uri;
import android.os.*;
import android.provider.Settings;
import android.text.InputType;
import android.view.*;
import android.view.inputmethod.EditorInfo;
import android.widget.*;
import java.time.Instant;
import java.util.*;
import java.util.concurrent.*;
import org.json.*;

public final class MainActivity extends Design {
    private Accounts accounts;
    private final Handler main=new Handler(Looper.getMainLooper());
    private final ExecutorService searcher=Executors.newSingleThreadExecutor();
    private JSONObject profile;
    private boolean signedIn, resumed;
    private StreetMap map;
    private Geo point;
    private String name="Toronto waterfront", manualLabel;
    private Stick stick;
    private TextView pinTitle, detail, mainAction, status, profileButton;
    private long lastCheck;
    private int searchID;
    private EditText query;
    private AlertDialog confirmation;
    private static void updateLabel(TextView label, String next) {
        if (!android.text.TextUtils.equals(label.getText(), next)) label.setText(next);
    }
    private Boolean displayedActive;
    private final Runnable monitor=new Runnable() {
        public void run() {
            if (!resumed || map==null) return;
            Geo active=SimulationService.point;
            if (SimulationService.error!=null) { toast(SimulationService.error); SimulationService.error=null; }
            boolean running=active!=null;
            if (displayedActive==null || displayedActive!=running) {
                displayedActive=running;
                stick.setVisibility(running?View.VISIBLE:View.GONE);
                mainAction.setText(running?"Stop & restore":"Start simulation");
                mainAction.setBackground(bg(running?ROSE:AQUA,CLEAR,17));
            }
            map.updateLive(active);
            int seconds=SimulationService.remainingSeconds();
            updateLabel(status,running ? String.format(Locale.US,"●   LIVE   %02d:%02d",seconds/60,seconds%60)
                    : (SimulationService.starting?"STARTING…":"●   READY"));
            updateLabel(pinTitle,running?"Mock GPS active":name);
            updateLabel(detail,(running?active:point).label());
            mainAction.setEnabled(!SimulationService.starting);
            if (accounts.hasSession() && SystemClock.elapsedRealtime()-lastCheck>30000) refresh();
            main.postDelayed(this,400);
        }
    };
    @Override public void onCreate(Bundle state) {
        super.onCreate(state);
        accounts=new Accounts(this);
        point=new Geo(43.64025,-79.38041);
        if (state!=null && state.containsKey("pinLat")) {
            point=new Geo(state.getDouble("pinLat"),state.getDouble("pinLon"));
            name=state.getString("title","Selected pin");
        }
        if (accounts.hasSession() || SimulationService.point!=null) {
            showMap();
            if (accounts.hasSession()) refresh();
        } else login(false,false);
    }
    @Override protected void onSaveInstanceState(Bundle state) {
        super.onSaveInstanceState(state);
        state.putDouble("pinLat",point.lat); state.putDouble("pinLon",point.lon); state.putString("title",name);
    }
    @Override protected void onResume() {
        super.onResume(); resumed=true; main.removeCallbacks(monitor); monitor.run();
    }
    @Override protected void onPause() {
        resumed=false; main.removeCallbacks(monitor); if (stick!=null) stick.release(); super.onPause();
    }
    @Override protected void onDestroy() {
        if (confirmation!=null) confirmation.dismiss();
        if (map!=null) map.close();
        accounts.close(); searcher.shutdownNow(); main.removeCallbacksAndMessages(null);
        super.onDestroy();
    }
    private void login(boolean signup,boolean owner) {
        if (map!=null) { map.close(); map=null; searchID++; }
        ScrollView scroll=new ScrollView(this); scroll.setFillViewport(true);
        scroll.setBackground(new android.graphics.drawable.GradientDrawable(
                android.graphics.drawable.GradientDrawable.Orientation.TL_BR,new int[]{0xff10424c,INK,0xff08131e}));
        LinearLayout content=box(false); content.setGravity(Gravity.CENTER_VERTICAL); pad(content,24,24);
        scroll.addView(content,FULL,WRAP);
        ImageView mark=new ImageView(this); mark.setImageResource(R.drawable.launcher);
        mark.setClipToOutline(true); mark.setBackground(bg(INK,CLEAR,18)); content.addView(mark,dp(62),dp(62));
        TextView eyebrow=text("ROAM CONTROL     /     ANDROID",12,AQUA,true); eyebrow.setLetterSpacing(.12f);
        panel(content,eyebrow,20);
        panel(content,text(owner?"Owner sign in":signup?"Create account":"Welcome back",31,ICE,true),8);
        panel(content,text("Choose a pin, test GPS or walk with the joystick.",15,MUTED,false),7);
        EditText username=input("Username",0), email=input("Email",InputType.TYPE_TEXT_VARIATION_EMAIL_ADDRESS);
        EditText password=input(owner?"First password":"Password",InputType.TYPE_TEXT_VARIATION_PASSWORD);
        EditText second=input("Second password",InputType.TYPE_TEXT_VARIATION_PASSWORD);
        EditText third=input("Third password",InputType.TYPE_TEXT_VARIATION_PASSWORD);
        EditText handle=input("Your social @handle",0);
        Spinner source=new Spinner(this);
        source.setAdapter(new ArrayAdapter<>(this,android.R.layout.simple_spinner_dropdown_item,
                new String[]{"TikTok","Instagram","LinkedIn","Resume"}));
        if (signup) panel(content,username,22);
        panel(content,email,signup?9:24); panel(content,password,9);
        if (owner) { panel(content,second,9); panel(content,third,9); }
        if (signup) { panel(content,text("How did you hear about Roam?",14,MUTED,false),12); panel(content,source,6); panel(content,handle,8); }
        TextView feedback=text("",14,ROSE,false); panel(content,feedback,10);
        String label=signup?"Create account":"Sign in";
        TextView submit=action(label,AQUA,()->{});
        submit.setOnClickListener(v -> {
            JSONObject body=Accounts.object("action",owner?"owner-signin":signup?"signup":"signin","email",email.getText().toString().trim());
            try {
                if (owner) body.put("passwords",new JSONArray().put(password.getText().toString()).put(second.getText().toString()).put(third.getText().toString()));
                else body.put("password",password.getText().toString());
                if (signup) body.put("username",username.getText().toString()).put("referral_source",source.getSelectedItem().toString()).put("referral_handle",handle.getText().toString());
            } catch (JSONException e) { feedback.setText("Check the fields and try again."); return; }
            feedback.setText(""); submit.setEnabled(false); submit.setText("Connecting…");
            accounts.call(body,(response,message) -> {
                if (!submit.isAttachedToWindow()) return;
                submit.setEnabled(true); submit.setText(label);
                if (response==null || response.optJSONObject("profile")==null || response.optString("token").isEmpty()) {
                    feedback.setText(message!=null?message:"Unexpected account response."); return;
                }
                if (!accounts.save(response.optString("token"))) toast("This session could not be saved securely. Sign in again next launch.");
                signedIn=true; profile=response.optJSONObject("profile"); showMap(); refresh();
            });
        });
        panel(content,submit,8);
        panel(content,action(owner || signup?"Back to sign in":"Create account",CARD,()->login(!signup && !owner,false)),10);
        if (!owner && !signup) panel(content,action("Owner sign in",INK,()->login(false,true)),10);
        if (signup) panel(content,text("Your name, email, handle, recent activity and app version are visible to the owner. Starting a session asks you to share a typed destination.",12,MUTED,false),10);
        panel(content,text("Your session stays signed in on this device. Sign out from your profile.",12,MUTED,false),14);
        chrome(scroll);
    }
    private void refresh() {
        lastCheck=SystemClock.elapsedRealtime();
        JSONObject request=Accounts.object("action","status");
        if (profile!=null && !profile.optBoolean("is_owner")) {
            request=Accounts.object("action","presence","app_version","1.0.1","app_build","2");
            try { request.put("active",true); }
            catch (JSONException impossible) { throw new IllegalStateException(impossible); }
        }
        accounts.call(request,(reply,error) -> {
            if (!accounts.hasSession()) { signOut(); toast("Sign in to resume."); return; }
            if (reply==null || reply.optJSONObject("profile")==null) {
                if (!signedIn) toast("Account offline. You can still browse and select a pin.");
                return;
            }
            profile=reply.optJSONObject("profile"); signedIn=true;
            if (suspended()) { SimulationService.stop(this); toast("Account suspended until "+profile.optString("suspended_until")); }
            if (profileButton!=null) profileButton.setText((profile.optString("username","Me")+"R").substring(0,1).toUpperCase(Locale.ROOT));
        });
    }
    private boolean suspended() {
        if (profile==null || profile.isNull("suspended_until")) return false;
        try { return Instant.parse(profile.getString("suspended_until")).isAfter(Instant.now()); }
        catch (Exception malformed) { return true; }
    }
    private void signOut() {
        SimulationService.stop(this);
        if (confirmation!=null) confirmation.dismiss();
        if (accounts.hasSession()) accounts.call(Accounts.object("action","signout"),(r,e)->{});
        accounts.clear(); profile=null; signedIn=false;
        login(false,false);
    }
    private void showMap() {
        displayedActive=null;
        LinearLayout page=box(false), top=box(true); pad(top,16,10);
        flex(top,text("Roam Control",21,ICE,true));
        status=text("●   READY",11,AQUA,true); pad(status,10,8); status.setBackground(bg(0xff103539,CLEAR,24)); top.addView(status);
        gap(top,8); profileButton=action("Me",CARD,this::accountDialog); top.addView(profileButton,dp(48),dp(46)); fill(page,top);
        FrameLayout viewport=new FrameLayout(this);
        page.addView(viewport,new LinearLayout.LayoutParams(FULL,0,1));
        map=new StreetMap(this,point,p -> {point=p; name=manualLabel==null?"Selected pin":manualLabel; manualLabel=null; searchID++;});
        viewport.addView(map);
        LinearLayout find=box(true); pad(find,10,9);
        query=input("Place or coordinates",InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS);
        query.setImeOptions(EditorInfo.IME_ACTION_SEARCH);
        query.setOnEditorActionListener((v,a,e)-> { if (a==EditorInfo.IME_ACTION_SEARCH) { search(); return true; } return false; });
        flex(find,query); gap(find,6); find.addView(action("Find",CARD,this::search));
        viewport.addView(find,new FrameLayout.LayoutParams(FULL,WRAP,Gravity.TOP));
        LinearLayout tools=box(false);
        TextView plus=action("+",CARD,()->map.zoomBy(1)), minus=action("−",CARD,()->map.zoomBy(-1));
        plus.setTextSize(21); minus.setTextSize(21);
        plus.setContentDescription("Zoom in"); minus.setContentDescription("Zoom out");
        tools.addView(plus,dp(46),dp(46)); gap(tools,4); tools.addView(minus,dp(46),dp(46));
        gap(tools,6); tools.addView(action("Pin",CARD,()->map.center(SimulationService.point==null?point:SimulationService.point)),dp(51),dp(46));
        FrameLayout.LayoutParams toolParams=new FrameLayout.LayoutParams(WRAP,WRAP,Gravity.END|Gravity.CENTER_VERTICAL);
        toolParams.setMargins(0,dp(32),dp(12),0); viewport.addView(tools,toolParams);
        stick=new Stick(this); stick.setVisibility(View.GONE);
        FrameLayout.LayoutParams joyParams=new FrameLayout.LayoutParams(dp(105),dp(105),Gravity.BOTTOM|Gravity.START);
        joyParams.setMargins(dp(14),0,0,dp(28)); viewport.addView(stick,joyParams);
        TextView copy=text("© OpenStreetMap contributors",11,ICE,false); copy.setBackgroundColor(0xee071825); pad(copy,7,5);
        copy.setOnClickListener(v->open(new Intent(Intent.ACTION_VIEW,Uri.parse("https://www.openstreetmap.org/copyright"))));
        viewport.addView(copy,new FrameLayout.LayoutParams(WRAP,WRAP,Gravity.END|Gravity.BOTTOM));
        LinearLayout dock=box(false); dock.setBackground(bg(CARD,LINE,23)); pad(dock,17,13);
        LinearLayout pinRow=box(true), pinInfo=box(false);
        pinTitle=text(name,18,ICE,true); pinTitle.setSingleLine(true); pinTitle.setEllipsize(android.text.TextUtils.TruncateAt.END);
        detail=text(point.label(),13,MUTED,false); fill(pinInfo,pinTitle); panel(pinInfo,detail,4);
        flex(pinRow,pinInfo); gap(pinRow,6); pinRow.addView(action("Drop here",INK,()->map.select(map.centerPoint())));
        fill(dock,pinRow);
        mainAction=action("Start simulation",AQUA,() -> {
            if (SimulationService.point!=null) { SimulationService.stop(this); return; }
            prepare();
        });
        panel(dock,mainAction,11); fill(page,dock); chrome(page);
        main.removeCallbacks(monitor); monitor.run();
    }
    private void search() {
        String target=query.getText().toString().trim();
        if (target.isEmpty()) { toast("Enter a place or a pair such as 43.64, -79.38."); return; }
        getSystemService(android.view.inputmethod.InputMethodManager.class).hideSoftInputFromWindow(query.getWindowToken(),0);
        int id=++searchID;
        try {
            Geo coords=Geo.parse(target);
            if (coords!=null) { map.select(coords); return; }
        } catch (IllegalArgumentException e) { toast(e.getMessage()); return; }
        if (!Geocoder.isPresent()) { toast("Address search unavailable. Enter latitude, longitude instead."); return; }
        query.clearFocus();
        searcher.execute(() -> {
            try {
                List<Address> matches=new Geocoder(getApplicationContext()).getFromLocationName(target,5);
                if (matches==null || matches.isEmpty()) throw new java.io.IOException();
                ArrayList<String> labels=new ArrayList<>(); ArrayList<Geo> values=new ArrayList<>();
                for (Address item:matches) {
                    if (!item.hasLatitude() || !item.hasLongitude()) continue;
                    Geo p=new Geo(item.getLatitude(),item.getLongitude()); values.add(p);
                    labels.add(item.getAddressLine(0)==null?p.label():item.getAddressLine(0));
                }
                if (values.isEmpty()) throw new java.io.IOException();
                main.post(()->{
                    if (!resumed || id!=searchID || map==null) return;
                    new AlertDialog.Builder(this).setTitle("Select a place").setItems(labels.toArray(new String[0]),
                            (d,i)->{manualLabel=labels.get(i); map.select(values.get(i));}).setNegativeButton("Cancel",null).show();
                });
            } catch (Exception failed) { main.post(()->{ if (resumed && id==searchID) toast("No result. Try another address or latitude, longitude."); }); }
        });
    }
    private void accountDialog() {
        String title=profile==null?"Roam Control":profile.optString("username","My account");
        new AlertDialog.Builder(this).setTitle(title).setMessage("Android 1.0.1  ·  GPS simulation\n\nTap the map or find a place. Start a session and drag the joystick to walk. Release to pause. Stop from here or the ongoing notification.\n\nMap tiles are provided by OpenStreetMap. Place searches use your device’s geocoder. Mock locations are marked as simulated by Android.")
            .setPositiveButton("Done",null).setNeutralButton("Setup",(d,w)->showSetup()).setNegativeButton("Sign out",(d,w)->signOut()).show();
    }
    private void open(Intent intent) {
        try { startActivity(intent); } catch (RuntimeException e) { toast("Open the corresponding page in Settings."); }
    }
    private void showSetup() {
        new AlertDialog.Builder(this).setTitle("Choose your mock location app")
            .setMessage("On Samsung, open Settings → About phone → Software information. Tap Build number seven times to enable Developer options.\n\nOpen Developer options → Select mock location app and choose Roam Control. Leave Location enabled. No VPN or USB debugging is needed.")
            .setPositiveButton("Developer options",(d,w)->open(new Intent(Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)))
            .setNegativeButton("Back",null).show();
    }
    private void prepare() {
        if (!accounts.hasSession()) { login(false,false); return; }
        if (!signedIn) { refresh(); toast("Reconnect to verify your account, then try again."); return; }
        if (suspended()) { toast("Your account is suspended until "+profile.optString("suspended_until")); return; }
        if (!getSystemService(LocationManager.class).isLocationEnabled()) { open(new Intent(Settings.ACTION_LOCATION_SOURCE_SETTINGS)); return; }
        AppOpsManager ops=getSystemService(AppOpsManager.class);
        if (ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_MOCK_LOCATION,android.os.Process.myUid(),getPackageName())!=AppOpsManager.MODE_ALLOWED) {
            showSetup(); return;
        }
        if (checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)!=PackageManager.PERMISSION_GRANTED) {
            String[] permissions=Build.VERSION.SDK_INT>=33?
                    new String[]{Manifest.permission.ACCESS_COARSE_LOCATION,Manifest.permission.POST_NOTIFICATIONS}:
                    new String[]{Manifest.permission.ACCESS_COARSE_LOCATION};
            requestPermissions(permissions,7); return;
        }
        LinearLayout panel=box(false); pad(panel,20,10);
        fill(panel,text("Tell someone you trust where you’re actually going. Your typed destination will be saved to your account and shared with the Roam Control owner. It’s separate from the simulated pin. This is not an emergency service.",15,ICE,false));
        EditText destination=input("Actual destination",InputType.TYPE_TEXT_FLAG_CAP_WORDS);
        panel(panel,destination,14); TextView error=text("",13,ROSE,false); panel(panel,error,7);
        panel(panel,text("Other apps may use the simulated location. Stops after 30 minutes.",13,MUTED,false),5);
        Geo start=point;
        ScrollView scroll=new ScrollView(this); scroll.addView(panel);
        AlertDialog dialog=new AlertDialog.Builder(this).setTitle("Before you start").setView(scroll).setNegativeButton("Cancel",null).setPositiveButton("Send & start",null).create();
        confirmation=dialog; dialog.show();
        Button send=dialog.getButton(AlertDialog.BUTTON_POSITIVE);
        send.setOnClickListener(v->{
            String actual=destination.getText().toString().trim();
            if (actual.length()<3 || actual.length()>1000) { error.setText("Enter a destination of 3–1,000 characters."); return; }
            send.setEnabled(false); error.setText("Sending…");
            accounts.call(Accounts.object("action","safety-submit","kind","fixed","destination",actual,"request_id",UUID.randomUUID().toString()),
                (result,message)->{
                    if (!dialog.isShowing()) return;
                    send.setEnabled(true);
                    if (result==null || !result.optBoolean("ok")) { error.setText(message!=null?message:"Couldn't save check-in."); return; }
                    dialog.dismiss();
                    if (resumed && signedIn && !suspended()) { map.center(start); SimulationService.start(this,start); }
                    else toast("Check-in saved. Reopen Roam to start a session.");
                });
        });
    }
    @Override public void onRequestPermissionsResult(int request,String[] permissions,int[] grants) {
        super.onRequestPermissionsResult(request,permissions,grants);
        if (request!=7) return;
        if (checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION)==PackageManager.PERMISSION_GRANTED) prepare();
        else new AlertDialog.Builder(this).setTitle("Allow approximate location").setMessage("Android needs this permission to run the mock GPS service. You can continue using the map without it.")
             .setPositiveButton("Settings",(d,w)->open(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:"+getPackageName()))))
             .setNegativeButton("Cancel",null).show();
    }
}
