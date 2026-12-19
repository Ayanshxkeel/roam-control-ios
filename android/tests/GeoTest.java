package com.ayanshxkeel.roamcontrol;

public class GeoTest {
    public static void main(String[] args) {
        Geo start = Geo.parse("43.642566, -79.387057");
        assert start != null && start.lon == -79.387057;
        assert Geo.parse("San Diego") == null;
        for (String invalid : new String[]{"90.1,0", "1,181", "NaN,0", "Infinity,0"}) {
            try { Geo.parse(invalid); throw new AssertionError("Invalid location accepted"); }
            catch (IllegalArgumentException expected) { }
        }
        for (double latitude : new double[]{-85, 0, 42.86, 85}) {
            Geo p = new Geo(latitude, -179.99);
            Geo roundtrip = Geo.fromXY(p.x(), p.y());
            assert Math.abs(roundtrip.lat - p.lat) < 1e-7;
            assert Math.abs(roundtrip.lon - p.lon) < 1e-7;
        }
        assert Math.abs(new Geo(0,0).walk(90, 1000).lon - 0.0089932) < 1e-6;
        assert new Geo(0,179.99999).walk(90, 10).lon < -179.99;
        assert new Geo(89.99999,60).walk(0, 10).lat < 90;
        assert start.walk(180,1.4).lat < start.lat;
        System.out.println("Coordinates, map projection, pole and dateline walking checks passed.");
    }
}
