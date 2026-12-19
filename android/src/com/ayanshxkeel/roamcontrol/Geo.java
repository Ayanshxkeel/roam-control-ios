package com.ayanshxkeel.roamcontrol;

import java.util.Locale;

final class Geo {
    static final double LIMIT = 85.05112878, RADIUS = 6371008.8;
    final double lat, lon;

    Geo(double lat, double lon) {
        if (!Double.isFinite(lat) || !Double.isFinite(lon) || Math.abs(lat) > 90 || Math.abs(lon) > 180)
            throw new IllegalArgumentException("Check latitude and longitude.");
        this.lat = lat;
        this.lon = lon;
    }
    static Geo parse(String input) {
        String[] parts = input.trim().split("\\s*,\\s*|\\s+");
        if (parts.length != 2) return null;
        try { return new Geo(Double.parseDouble(parts[0]), Double.parseDouble(parts[1])); }
        catch (NumberFormatException e) { return null; }
    }
    static double wrap(double value) { return value - Math.floor(value); }
    double x() { return (lon + 180) / 360; }
    double y() {
        double r = Math.toRadians(Math.max(-LIMIT, Math.min(LIMIT, lat)));
        return (1 - Math.log(Math.tan(Math.PI / 4 + r / 2)) / Math.PI) / 2;
    }
    static Geo fromXY(double x, double y) {
        return new Geo(Math.toDegrees(Math.atan(Math.sinh(Math.PI * (1 - 2 * Math.max(0, Math.min(1, y)))))), wrap(x) * 360 - 180);
    }
    Geo walk(double bearing, double meters) {
        double angle = meters / RADIUS, heading = Math.toRadians(bearing);
        double phi = Math.toRadians(lat);
        double s = Math.sin(phi) * Math.cos(angle) + Math.cos(phi) * Math.sin(angle) * Math.cos(heading);
        double newPhi = Math.asin(Math.min(1, Math.max(-1, s)));
        double east = Math.atan2(Math.sin(heading) * Math.sin(angle) * Math.cos(phi),
                Math.cos(angle) - Math.sin(phi) * Math.sin(newPhi));
        return new Geo(Math.toDegrees(newPhi), wrap(x() + east / (2 * Math.PI)) * 360 - 180);
    }
    String label() { return String.format(Locale.US, "%.6f, %.6f", lat, lon); }
}
