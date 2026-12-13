import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

class WatchLayout {
    // Returns usable horizontal width inside a circular bezel at vertical coordinate y.
    public static function safeChordWidth(w as Number, h as Number, y as Number, pad as Number) as Number {
        var cx = w / 2;
        var cy = h / 2;
        var r = (w < h ? cx : cy) - pad;
        if (r < 40) { r = 40; }
        var dy = (y - cy).toFloat();
        var rf = r.toFloat();
        var inside = (rf * rf) - (dy * dy);
        var minW = (w * 0.40).toNumber();
        if (inside <= 0.0f) {
            return minW;
        }
        var chord = (2.0f * Math.sqrt(inside)).toNumber();
        return chord < minW ? minW : chord;
    }

    // Draws text auto-scaled from primaryFont -> fallbackFont -> trimmed with ".." so it never clips a circular edge.
    public static function drawFittedText(
        dc as Graphics.Dc,
        x as Number,
        y as Number,
        primaryFont as Graphics.FontType,
        fallbackFont as Graphics.FontType,
        text as String,
        justify as Number,
        maxW as Number
    ) as Void {
        var font = primaryFont;
        var out = text;
        if (dc.getTextWidthInPixels(out, font) > maxW) {
            font = fallbackFont;
            var rawLen = text.length();
            while (dc.getTextWidthInPixels(out, font) > maxW && rawLen > 2) {
                rawLen -= 1;
                var piece = text.substring(0, rawLen);
                if (piece == null) { break; }
                var pStr = piece as String;
                while (pStr.length() > 1) {
                    var lastCh = pStr.substring(pStr.length() - 1, pStr.length());
                    if (lastCh != null && lastCh.equals(" ")) {
                        var trimmed = pStr.substring(0, pStr.length() - 1);
                        if (trimmed == null) { break; }
                        pStr = trimmed as String;
                    } else {
                        break;
                    }
                }
                out = pStr + "..";
            }
        }
        dc.drawText(x, y, font, out, justify);
    }

    public static function drawPageDots(dc as Graphics.Dc, cx as Number, h as Number, count as Number, activeIdx as Number) as Void {
        if (count <= 1) { return; }
        var spacing = 12;
        var startX = cx - (((count - 1) * spacing) / 2);
        var py = h - 12;
        for (var p = 0; p < count; p++) {
            var px = startX + (p * spacing);
            dc.setColor(p == activeIdx ? 0xD4FF00 : 0x3A404D, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(px, py, p == activeIdx ? 3 : 2);
        }
    }

    public static function formatClock(seconds as Number) as String {
        if (seconds < 0) { seconds = 0; }
        var h = seconds / 3600;
        var m = (seconds % 3600) / 60;
        var s = seconds % 60;
        if (h > 0) {
            return h.toString() + ":" + m.format("%02d") + ":" + s.format("%02d");
        }
        return m.format("%02d") + ":" + s.format("%02d");
    }

    public static function formatDelta(delta as Number) as String {
        if (delta == 0) { return "EVEN"; }
        var sign = delta > 0 ? "+" : "-";
        var absSec = delta < 0 ? -delta : delta;
        var m = absSec / 60;
        var s = absSec % 60;
        return sign + m.toString() + ":" + s.format("%02d");
    }

    public static function formatPace(speedMps as Float, useMetric as Boolean) as String {
        var unit = useMetric ? "/km" : "/mi";
        if (speedMps <= 0.5f) {
            return "--:--" + unit;
        }
        var metersPerUnit = useMetric ? 1000.0f : 1609.34f;
        var secPerUnit = (metersPerUnit / speedMps).toNumber();
        return formatClock(secPerUnit) + unit;
    }

    public static function formatDist(meters as Number, useMetric as Boolean) as String {
        if (useMetric) {
            return meters.toString() + "m";
        }
        var hundredthsMi = ((meters.toFloat() / 1609.34f) * 100.0f + 0.5f).toNumber();
        var whole = hundredthsMi / 100;
        var frac = hundredthsMi % 100;
        return whole.toString() + "." + frac.format("%02d") + "mi";
    }

    public static function formatDrift(driftSecPerKm as Number, useMetric as Boolean) as String {
        var val = useMetric ? driftSecPerKm : ((driftSecPerKm.toFloat() * 1.60934f).toNumber());
        var sign = val >= 0 ? "+" : "";
        return sign + val.toString() + (useMetric ? "s/km" : "s/mi");
    }
}
