package com.ayanshxkeel.roamcontrol;

import android.content.Context;
import android.graphics.*;
import android.net.http.HttpResponseCache;
import android.util.LruCache;
import android.view.*;
import java.io.File;
import java.io.InputStream;
import java.net.URL;
import java.net.HttpURLConnection;
import java.util.*;
import java.util.concurrent.*;
import java.util.function.Consumer;

final class StreetMap extends View {
    private static final String SOURCE = "https://tile.openstreetmap.org/";
    private final LruCache<String,Bitmap> memory = new LruCache<>(42);
    private final Set<String> pending = new HashSet<>();
    private final Map<String,Long> failed = new HashMap<>();
    private final ExecutorService requests = Executors.newFixedThreadPool(3);
    private final float density = getResources().getDisplayMetrics().density;
    private final Paint brush = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final Paint image = new Paint(Paint.FILTER_BITMAP_FLAG);
    private final GestureDetector pan;
    private final ScaleGestureDetector pinch;
    private final Consumer<Geo> changed;
    private double centerX, centerY, zoom = 14;
    private Geo selected, live;
    private boolean pinching;
    private boolean closed;
    private final Runnable retry = this::invalidate;
    private final Paint guide = new Paint(Paint.ANTI_ALIAS_FLAG);

    StreetMap(Context c, Geo initial, Consumer<Geo> changed) {
        super(c);
        this.changed = changed;
        selected = initial;
        center(initial);
        setContentDescription("Street map. Tap a point or enter coordinates in the search field.");
        try {
            if (HttpResponseCache.getInstalled() == null)
                HttpResponseCache.install(new File(c.getCacheDir(), "street-map"), 72L * 1024 * 1024);
        } catch (Exception ignored) { }
        guide.setColor(0xffc1d9e7);
        guide.setTextSize(13 * density);
        guide.setTextAlign(Paint.Align.CENTER);
        image.setColorFilter(new ColorMatrixColorFilter(new float[]{
            .82f, .03f, .02f, 0, 15, .03f, .90f, .04f, 0, 4, .01f, .06f, .9f, 0, 8, 0, 0, 0, 1, 0
        }));
        pan = new GestureDetector(c, new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onDown(MotionEvent e) { return true; }
            @Override public boolean onScroll(MotionEvent a, MotionEvent b, float dx, float dy) {
                if (!pinching) move(dx / scale(), dy / scale());
                return true;
            }
            @Override public boolean onSingleTapConfirmed(MotionEvent event) {
                if (pinching) return true;
                selected = Geo.fromXY(centerX + (event.getX() - getWidth() / 2d) / scale(),
                        centerY + (event.getY() - getHeight() / 2d) / scale());
                changed.accept(selected);
                performClick();
                invalidate();
                return true;
            }
            @Override public boolean onDoubleTap(MotionEvent e) {
                scaleBy(1, e.getX(), e.getY()); return true;
            }
        });
        pinch = new ScaleGestureDetector(c, new ScaleGestureDetector.SimpleOnScaleGestureListener() {
            @Override public boolean onScale(ScaleGestureDetector s) {
                scaleBy(Math.log(s.getScaleFactor()) / Math.log(2), s.getFocusX(), s.getFocusY());
                return true;
            }
        });
        pinch.setQuickScaleEnabled(false);
    }
    void close() { closed=true; removeCallbacks(retry); requests.shutdownNow(); }
    void center(Geo location) {
        centerX = location.x();
        centerY = location.y();
        invalidate();
    }
    Geo centerPoint() { return Geo.fromXY(centerX, centerY); }
    void select(Geo value) { selected=value; center(value); changed.accept(value); }
    void updateLive(Geo value) { if (live!=value) { live=value; invalidate(); } }
    void zoomBy(double by) { scaleBy(by, getWidth()/2f, getHeight()/2f); }
    private double scale() { return Math.pow(2, zoom) * 256 * density; }
    private void scaleBy(double by, float x, float y) {
        double before = scale();
        zoom = Math.max(2, Math.min(19, zoom + by));
        move((x - getWidth()/2d) * (1/before - 1/scale()), (y - getHeight()/2d) * (1/before - 1/scale()));
    }
    private void move(double dx, double dy) {
        centerX = Geo.wrap(centerX + dx);
        centerY = Math.min(1, Math.max(0, centerY + dy));
        invalidate();
    }
    @Override public boolean performClick() { super.performClick(); return true; }
    @Override public boolean onTouchEvent(MotionEvent event) {
        if (event.getActionMasked() == MotionEvent.ACTION_DOWN) pinching = false;
        if (event.getPointerCount() > 1) pinching = true;
        pinch.onTouchEvent(event);
        pan.onTouchEvent(event);
        return true;
    }
    private Bitmap fetch(String tile) {
        HttpURLConnection link = null;
        try {
            link = (HttpURLConnection)new URL(SOURCE + tile + ".png").openConnection();
            link.setConnectTimeout(5500);
            link.setReadTimeout(6500);
            link.setRequestProperty("User-Agent","RoamControlAndroid/1.0 (+https://github.com/Ayanshxkeel/roam-control-ios)");
            if (link.getResponseCode() != 200) return null;
            try (InputStream stream = link.getInputStream()) { return BitmapFactory.decodeStream(stream); }
        } catch (Exception e) { return null; }
        finally { if (link!=null) link.disconnect(); }
    }
    private void load(String key) {
        if (closed || pending.size() >= 12 || failed.getOrDefault(key,0L) > System.currentTimeMillis() || !pending.add(key)) return;
        requests.execute(() -> {
            Bitmap b = fetch(key);
            post(() -> {
                if (closed) return;
                pending.remove(key);
                if (b != null) { memory.put(key,b); failed.remove(key); }
                else {
                    failed.entrySet().removeIf(e -> e.getValue() <= System.currentTimeMillis());
                    failed.put(key,System.currentTimeMillis() + 30000);
                    removeCallbacks(retry);
                    postDelayed(retry,31000);
                }
                invalidate();
            });
        });
    }
    @Override protected void onDraw(Canvas canvas) {
        canvas.drawColor(0xff122a37);
        int z = (int)Math.floor(zoom), n = 1 << z;
        double tileSize = scale() / n;
        double left = centerX * n - getWidth() / (2 * tileSize);
        double top = centerY * n - getHeight() / (2 * tileSize);
        boolean anyTile=false, error=false;
        for (int x = (int)Math.floor(left); x < left + getWidth()/tileSize; x++) {
            for (int y = Math.max(0,(int)Math.floor(top)); y < Math.min(n,top + getHeight()/tileSize); y++) {
                int lx=(int)Math.round((x-left)*tileSize), ty=(int)Math.round((y-top)*tileSize);
                Rect r = new Rect(lx, ty, (int)Math.round((x+1-left)*tileSize), (int)Math.round((y+1-top)*tileSize));
                String key = z + "/" + Math.floorMod(x,n) + "/" + y;
                Bitmap b = memory.get(key);
                if (b==null) {
                    brush.setColor(0xff1a3948);
                    for (float a = 0; a < 1; a += .125f) {
                        canvas.drawLine(lx + a*r.width(), ty, lx + a*r.width(), r.bottom, brush);
                        canvas.drawLine(lx, ty + a*r.height(), r.right, ty + a*r.height(), brush);
                    }
                    error |= failed.containsKey(key);
                    load(key);
                } else {
                    canvas.drawBitmap(b, null, r, image);
                    anyTile=true;
                }
            }
        }
        if (!anyTile) canvas.drawText(error ? "Offline map  ·  Search by coordinates" : "Loading streets…",
                getWidth()/2f, getHeight()/2f + density*42, guide);
        if (selected != null) pin(canvas,selected,0xffef515c,false);
        if (live != null) pin(canvas,live,0xff11dbc3,true);
    }
    private void pin(Canvas canvas, Geo point, int color, boolean moving) {
        float x = (float)(getWidth()/2d + (Geo.wrap(point.x()-centerX+.5)-.5)*scale());
        float y = (float)(getHeight()/2d + (point.y()-centerY)*scale());
        if (Math.abs(x)>getWidth()+50*density || Math.abs(y)>getHeight()+50*density) return;
        canvas.save();
        canvas.translate(x,y);
        canvas.scale(density,density);
        brush.setColor(color & 0x00ffffff | 0x44000000);
        canvas.drawCircle(0,0,moving?22:13,brush);
        if (!moving) {
            Path p = new Path();
            p.moveTo(0,0); p.cubicTo(-3,-5,-12,-13,-12,-20); p.arcTo(-12,-32,12,-8,180,180,false);
            p.cubicTo(12,-13,3,-5,0,0); p.close();
            brush.setStyle(Paint.Style.STROKE); brush.setStrokeWidth(3);
            brush.setColor(Color.WHITE); canvas.drawPath(p,brush);
            brush.setStyle(Paint.Style.FILL);
            brush.setColor(color); canvas.drawPath(p,brush);
            brush.setColor(Color.WHITE); canvas.drawCircle(0,-20,4.5f,brush);
        } else {
            brush.setColor(Color.WHITE); canvas.drawCircle(0,0,10,brush);
            brush.setColor(0xff00675e); canvas.drawCircle(0,0,8,brush);
            brush.setColor(color); canvas.drawCircle(0,0,5,brush);
        }
        canvas.restore();
    }
}
