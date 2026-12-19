package com.ayanshxkeel.roamcontrol;

import android.app.Activity;
import android.content.Context;
import android.graphics.*;
import android.graphics.drawable.GradientDrawable;
import android.text.InputType;
import android.view.*;
import android.widget.*;

abstract class Design extends Activity {
    static final int INK=0xff071825, CARD=0xf9132d3e, CLEAR=0x00ffffff, LINE=0xff315363;
    static final int ICE=0xffeffafd, MUTED=0xffadc6d3, AQUA=0xff56f0d7, ROSE=0xffffa7ae;
    static final int WRAP=ViewGroup.LayoutParams.WRAP_CONTENT, FULL=ViewGroup.LayoutParams.MATCH_PARENT;
    int dp(float value) { return Math.round(value*getResources().getDisplayMetrics().density); }
    GradientDrawable bg(int fill,int border,int corner) {
        GradientDrawable d=new GradientDrawable();
        d.setColor(fill); d.setCornerRadius(dp(corner));
        if (border!=CLEAR) d.setStroke(Math.max(1,dp(1)),border);
        return d;
    }
    LinearLayout box(boolean horizontal) {
        LinearLayout layout=new LinearLayout(this);
        layout.setOrientation(horizontal?LinearLayout.HORIZONTAL:LinearLayout.VERTICAL);
        layout.setGravity(horizontal?Gravity.CENTER_VERTICAL:Gravity.START);
        return layout;
    }
    void pad(View v,int h,int vertical) { v.setPadding(dp(h),dp(vertical),dp(h),dp(vertical)); }
    TextView text(String title,int size,int color,boolean bold) {
        TextView t=new TextView(this); t.setText(title); t.setTextSize(size); t.setTextColor(color);
        t.setTypeface(Typeface.create(bold?"sans-serif-medium":"sans-serif",Typeface.NORMAL));
        t.setIncludeFontPadding(false); t.setLineSpacing(dp(1),1);
        return t;
    }
    TextView action(String label,int tint, Runnable onTap) {
        Button b=new Button(this,null,android.R.attr.borderlessButtonStyle);
        b.setAllCaps(false); b.setMinWidth(0); b.setMinHeight(dp(46)); b.setMinimumWidth(0); b.setMinimumHeight(dp(46));
        b.setTextSize(15); b.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
        b.setText(label); b.setTextColor(tint==AQUA || tint==ROSE?INK:ICE);
        b.setBackground(bg(tint,tint==AQUA || tint==ROSE?CLEAR:LINE,18));
        b.setGravity(Gravity.CENTER); pad(b,13,9); b.setOnClickListener(v -> onTap.run());
        return b;
    }
    EditText input(String hint, int inputType) {
        EditText e=new EditText(this);
        e.setSingleLine(true); e.setInputType(InputType.TYPE_CLASS_TEXT|inputType);
        e.setHint(hint); e.setHintTextColor(MUTED); e.setTextSize(16);
        e.setTextColor(ICE); e.setBackground(bg(INK,LINE,16)); pad(e,14,13);
        e.setMinHeight(dp(48)); return e;
    }
    void fill(LinearLayout parent,View v) { parent.addView(v,new LinearLayout.LayoutParams(FULL,WRAP)); }
    void flex(LinearLayout parent,View v) { parent.addView(v,new LinearLayout.LayoutParams(0,WRAP,1)); }
    void gap(LinearLayout parent,int px) { parent.addView(new Space(this),dp(px),dp(px)); }
    void toast(String message) { Toast.makeText(this,message,Toast.LENGTH_LONG).show(); }
    void chrome(View content) {
        FrameLayout root=new FrameLayout(this);
        root.setBackgroundColor(INK); root.addView(content);
        root.setOnApplyWindowInsetsListener((v,i) -> {
            Insets insets=android.os.Build.VERSION.SDK_INT>=30?
                i.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.displayCutout()|WindowInsets.Type.ime()):
                i.getSystemWindowInsets();
            v.setPadding(insets.left,insets.top,insets.right,insets.bottom); return i;
        });
        if (android.os.Build.VERSION.SDK_INT>=30) getWindow().setDecorFitsSystemWindows(false);
        setContentView(root);
    }
    void panel(LinearLayout panel,View child,int top) {
        gap(panel,top); fill(panel,child);
    }
}

final class Stick extends View {
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private float x,y;
    private boolean pressed;
    private final Runnable keepWalking = new Runnable() {
        @Override public void run() {
            if (!pressed) return;
            double radius=Math.min(1,Math.hypot(x,y));
            SimulationService.walk((Math.toDegrees(Math.atan2(x,-y))+360)%360, radius<.13?0:radius*1.45);
            postDelayed(this,120);
        }
    };
    Stick(Context context) {
        super(context); setContentDescription("Hold and drag to walk. Release to pause.");
        setFocusable(true); setClickable(true);
    }
    void release() { pressed=false; x=0; y=0; removeCallbacks(keepWalking); SimulationService.walk(0,0); invalidate(); }
    @Override protected void onDetachedFromWindow() { release(); super.onDetachedFromWindow(); }
    @Override public boolean onTouchEvent(MotionEvent e) {
        switch (e.getActionMasked()) {
            case MotionEvent.ACTION_DOWN:
            case MotionEvent.ACTION_MOVE:
                float r=Math.min(getWidth(),getHeight())*.31f;
                x=(e.getX()-getWidth()/2f)/r; y=(e.getY()-getHeight()/2f)/r;
                float length=(float)Math.max(1,Math.hypot(x,y)); x/=length; y/=length;
                if (!pressed) { pressed=true; keepWalking.run(); }
                invalidate(); break;
            default: release();
        }
        return true;
    }
    @Override protected void onDraw(Canvas c) {
        float r=Math.min(getWidth(),getHeight())/2f;
        c.translate(getWidth()/2f,getHeight()/2f);
        paint.setColor(0xf3072030); c.drawCircle(0,0,r,paint);
        paint.setColor(0xff47677a); paint.setStyle(Paint.Style.STROKE); paint.setStrokeWidth(r*.025f);
        c.drawCircle(0,0,r*.96f,paint); c.drawCircle(0,0,r*.61f,paint);
        paint.setStyle(Paint.Style.FILL); paint.setColor(Design.MUTED);
        for (int i=0;i<4;i++) { c.drawCircle(0,-r*.79f,r*.045f,paint); c.rotate(90); }
        c.translate(x*r*.61f,y*r*.61f);
        paint.setColor(0x3556f0d7); c.drawCircle(0,0,r*.40f,paint);
        paint.setColor(Design.AQUA); c.drawCircle(0,0,r*.30f,paint);
    }
}
