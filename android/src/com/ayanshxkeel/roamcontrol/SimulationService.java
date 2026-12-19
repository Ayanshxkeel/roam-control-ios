package com.ayanshxkeel.roamcontrol;

import android.app.*;
import android.content.*;
import android.location.*;
import android.os.*;
import java.util.ArrayList;
import java.util.concurrent.TimeUnit;

@SuppressWarnings("deprecation")
public final class SimulationService extends Service {
    private static final int ID = 202;
    private static final String STOP = "com.ayanshxkeel.roamcontrol.STOP";
    private static final String CHANNEL = "playback";
    private static final long MAX_MS = TimeUnit.MINUTES.toMillis(30);
    private final Handler handler = new Handler(Looper.getMainLooper());
    private final ArrayList<String> active = new ArrayList<>();
    private LocationManager locations;
    private long previous;
    private static long lastTouch, started;
    static Geo point;
    static String error;
    static boolean starting;
    private static double heading, speed;
    static int remainingSeconds() { return (int)Math.max(0,(MAX_MS - (SystemClock.elapsedRealtime()-started))/1000); }

    static void walk(double bearing, double metersPerSecond) {
        heading = bearing;
        speed = metersPerSecond;
        lastTouch = SystemClock.elapsedRealtime();
    }
    static void stop(Context context) {
        walk(0,0);
        context.stopService(new Intent(context,SimulationService.class));
    }
    static void start(Context context, Geo target) {
        if (starting || point!=null) return;
        starting=true;
        error=null;
        try {
            context.startForegroundService(new Intent(context,SimulationService.class)
                    .putExtra("lat",target.lat).putExtra("lon",target.lon));
        } catch (RuntimeException failure) {
            error="Open the app and allow location access before starting.";
            starting=false;
        }
    }
    private void startNotice() {
        NotificationManager manager = getSystemService(NotificationManager.class);
        manager.createNotificationChannel(new NotificationChannel(CHANNEL,"Simulation",NotificationManager.IMPORTANCE_LOW));
        int flags = PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT;
        PendingIntent stop = PendingIntent.getService(this,0,new Intent(this,SimulationService.class).setAction(STOP),flags);
        PendingIntent open = PendingIntent.getActivity(this,1,new Intent(this,MainActivity.class),flags);
        Notification notification = new Notification.Builder(this,CHANNEL).setSmallIcon(R.drawable.pin)
                .setContentTitle("Roam Control · Mock GPS active")
                .setContentText("Stops in 30 minutes or when you close the task.")
                .setContentIntent(open).setOngoing(true).setOnlyAlertOnce(true)
                .addAction(new Notification.Action.Builder(null,"Stop & restore",stop).build()).build();
        startForeground(ID,notification);
    }
    @Override public int onStartCommand(Intent intent,int flags,int startId) {
        if (intent==null || STOP.equals(intent.getAction())) { finish(null); return START_NOT_STICKY; }
        if (point!=null) return START_NOT_STICKY;
        try {
            locations = getSystemService(LocationManager.class);
            startNotice();
            if (!locations.isLocationEnabled()) throw new IllegalStateException();
            Geo initial = new Geo(intent.getDoubleExtra("lat", Double.NaN),intent.getDoubleExtra("lon",Double.NaN));
            for (String provider : new String[]{LocationManager.GPS_PROVIDER,LocationManager.NETWORK_PROVIDER}) {
                if (!locations.getAllProviders().contains(provider)) continue;
                boolean gps = LocationManager.GPS_PROVIDER.equals(provider);
                locations.addTestProvider(provider,!gps,gps,false,false,true,true,true,
                        gps?Criteria.POWER_HIGH:Criteria.POWER_LOW, gps?Criteria.ACCURACY_FINE:Criteria.ACCURACY_COARSE);
                active.add(provider);
                locations.setTestProviderEnabled(provider,true);
            }
            if (!active.contains(LocationManager.GPS_PROVIDER)) throw new IllegalStateException();
            started = previous = SystemClock.elapsedRealtime();
            point = initial;
            tick.run();
        } catch (SecurityException e) {
            finish("Choose Roam Control under Developer options → Select mock location app and allow location access.");
        } catch (RuntimeException e) {
            finish("Could not start mock GPS. Turn Location on and check your mock location app.");
        } finally { starting=false; }
        return START_NOT_STICKY;
    }
    private final Runnable tick = new Runnable() {
        @Override public void run() {
            if (point==null) return;
            long now = SystemClock.elapsedRealtime();
            if (now-started>=MAX_MS) { finish("The 30-minute session ended."); return; }
            if (now-lastTouch>500) speed=0;
            try {
                if (!locations.isLocationEnabled()) { finish("Location was turned off."); return; }
                if (speed>0) point = point.walk(heading, speed * Math.min(1,(now-previous)/1000d));
                previous=now;
                for (String provider : active) {
                    Location l = new Location(provider);
                    l.setLatitude(point.lat); l.setLongitude(point.lon);
                    l.setAccuracy(5f); l.setAltitude(0d);
                    l.setTime(System.currentTimeMillis());
                    l.setElapsedRealtimeNanos(SystemClock.elapsedRealtimeNanos());
                    l.setSpeed((float)speed);
                    if (speed>0) l.setBearing((float)heading);
                    locations.setTestProviderLocation(provider,l);
                }
                handler.postDelayed(this,250);
            } catch (RuntimeException e) {
                finish("Mock GPS stopped. Please check the mock location setting.");
            }
        }
    };
    private void restore() {
        handler.removeCallbacks(tick);
        point=null; starting=false; walk(0,0);
        for (String provider: active) {
            try { locations.removeTestProvider(provider); }
            catch (IllegalArgumentException alreadyRemoved) { /* The OS already removed this provider. */ }
            catch (RuntimeException denied) { error="Could not verify GPS restoration. Clear the mock location app in Developer options."; }
        }
        active.clear();
    }
    private void finish(String reason) {
        if (reason!=null) error=reason;
        restore();
        stopForeground(STOP_FOREGROUND_REMOVE);
        stopSelf();
    }
    @Override public void onTaskRemoved(Intent ignored) { finish(null); }
    @Override public void onDestroy() { restore(); super.onDestroy(); }
    @Override public IBinder onBind(Intent ignored) { return null; }
}
