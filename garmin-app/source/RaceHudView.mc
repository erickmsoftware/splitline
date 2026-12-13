import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class RaceHudView extends WatchUi.View {
    private var _model as RaceModel;
    public var pageIndex as Number = 0; // 0 = Chrono, 1 = Projected Finish & HR, 2 = Form Coach, 3 = Split Ledger

    function initialize(model as RaceModel) {
        View.initialize();
        _model = model;
    }

    public function nextPage() as Void {
        pageIndex = (pageIndex + 1) % 4;
        WatchUi.requestUpdate();
    }

    public function prevPage() as Void {
        pageIndex = (pageIndex + 3) % 4;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        var cur = _model.getCurrentStage();
        var accent = categoryColor(cur.category);

        // Outer race progress bezel arc
        var totalStages = _model.stages.size();
        var progressDeg = totalStages > 0 ? ((_model.currentStageIdx + 1) * 360) / totalStages : 30;
        dc.setPenWidth(5);
        dc.setColor(0x1B1E24, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, cy, (w / 2) - 7);

        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        if (progressDeg >= 360) {
            dc.drawCircle(cx, cy, (w / 2) - 7);
        } else {
            var endDeg = 90 - progressDeg;
            if (endDeg < 0) {
                endDeg += 360;
            }
            dc.drawArc(cx, cy, (w / 2) - 7, Graphics.ARC_CLOCKWISE, 90, endDeg);
        }

        // Subtle inner stage-target elapsed arc on Chrono page
        if (pageIndex == 0 && cur.targetSec > 0) {
            var segSec = _model.getCurrentStageSeconds();
            var stageDeg = (segSec * 360) / cur.targetSec;
            if (stageDeg > 360) { stageDeg = 360; }
            if (stageDeg > 0) {
                dc.setPenWidth(2);
                dc.setColor(segSec > cur.targetSec ? 0xFF5722 : 0xD4FF00, Graphics.COLOR_TRANSPARENT);
                if (stageDeg >= 360) {
                    dc.drawCircle(cx, cy, (w / 2) - 13);
                } else {
                    var segEndDeg = 90 - stageDeg;
                    if (segEndDeg < 0) { segEndDeg += 360; }
                    dc.drawArc(cx, cy, (w / 2) - 13, Graphics.ARC_CLOCKWISE, 90, segEndDeg);
                }
            }
        }

        if (pageIndex == 0) {
            drawPrimaryChrono(dc, w, h, cx, cur, accent);
        } else if (pageIndex == 1) {
            drawPaceAndZones(dc, w, h, cx, cur, accent);
        } else if (pageIndex == 2) {
            drawFormCoach(dc, w, h, cx, cur, accent);
        } else {
            drawSplitLedger(dc, w, h, cx);
        }

        // Bottom 4-dot page indicator
        for (var p = 0; p < 4; p++) {
            var px = cx + ((p * 12) - 18);
            var py = h - 15;
            dc.setColor(p == pageIndex ? 0xD4FF00 : 0x3A404D, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(px, py, p == pageIndex ? 3 : 2);
        }
    }

    private function drawPrimaryChrono(dc as Graphics.Dc, w as Number, h as Number, cx as Number, cur as StagePlanItem, accent as Number) as Void {
        // Stage index & code (or PAUSED state badge)
        var stageStr = _model.isPaused
            ? ("PAUSED · " + cur.code)
            : (cur.code + " · " + (_model.currentStageIdx + 1).toString() + "/" + _model.stages.size().toString());
        dc.setColor(_model.isPaused ? 0xF5B700 : accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.11).toNumber(), Graphics.FONT_XTINY, stageStr, Graphics.TEXT_JUSTIFY_CENTER);

        // Stage title
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.19).toNumber(), Graphics.FONT_SMALL, cur.title.toUpper(), Graphics.TEXT_JUSTIFY_CENTER);

        // Target + Remaining / Over readout
        var segSec = _model.getCurrentStageSeconds();
        var tgtLabel = "TGT " + formatClock(cur.targetSec);
        var diffLabel = segSec > cur.targetSec
            ? ("+" + (segSec - cur.targetSec).toString() + "s")
            : ("REM " + formatClock(cur.targetSec - segSec));
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.28).toNumber(), Graphics.FONT_XTINY, tgtLabel + " · " + diffLabel, Graphics.TEXT_JUSTIFY_CENTER);

        // Massive monospaced segment timer scaled per circular AMOLED diameter
        var timerFont = (w < 420) ? Graphics.FONT_NUMBER_HOT : Graphics.FONT_NUMBER_THAI_HOT;
        dc.setColor(_model.isPaused ? 0xF5B700 : 0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.48).toNumber(), timerFont, formatClock(segSec), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Total & Target Delta row (inset safely inside circular bezel)
        var totalStr = "TOT " + formatClock(_model.getTotalElapsedSeconds());
        var delta = _model.getCumulativeDeltaSeconds();
        var deltaStr = formatDelta(delta);
        var deltaColor = delta <= 0 ? 0x2EE59D : 0xFF5722;

        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText((w * 0.20).toNumber(), (h * 0.64).toNumber(), Graphics.FONT_XTINY, totalStr, Graphics.TEXT_JUSTIFY_LEFT);
        dc.setColor(deltaColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText((w * 0.80).toNumber(), (h * 0.64).toNumber(), Graphics.FONT_XTINY, deltaStr, Graphics.TEXT_JUSTIFY_RIGHT);

        // Live HR
        var hrText = _model.liveHeartRate > 0 ? (_model.liveHeartRate.toString() + " BPM") : "-- BPM";
        dc.setColor(0xFF5722, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.73).toNumber(), Graphics.FONT_XTINY, hrText, Graphics.TEXT_JUSTIFY_CENTER);

        // Bottom area: Live Coach Alert Banner (when active) OR LAP -> NEXT cue
        if (_model.hasActiveCoachBanner()) {
            var bW = (w * 0.72).toNumber();
            var bH = (h * 0.13).toNumber();
            var bX = cx - (bW / 2);
            var bY = (h * 0.78).toNumber();
            dc.setColor(0x131519, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(bX, bY, bW, bH, 8);
            dc.setPenWidth(1);
            dc.setColor(_model.coachBannerColor, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(bX, bY, bW, bH, 8);

            dc.drawText(cx, bY + (bH * 0.30).toNumber(), Graphics.FONT_XTINY, _model.coachBannerTitle, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, bY + (bH * 0.72).toNumber(), Graphics.FONT_XTINY, _model.coachBannerSub, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            var next = _model.getNextStage();
            var nextText = "LAP · FINISH RACE";
            if (next != null) {
                var n = next as StagePlanItem;
                if (w < 420) {
                    nextText = "LAP -> " + n.code + " " + formatClock(n.targetSec);
                } else {
                    nextText = "LAP -> NEXT: " + n.title + " (" + formatClock(n.targetSec) + ")";
                }
            }
            dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, (h * 0.82).toNumber(), Graphics.FONT_XTINY, nextText, Graphics.TEXT_JUSTIFY_CENTER);
        }
    }

    private function drawPaceAndZones(dc as Graphics.Dc, w as Number, h as Number, cx as Number, cur as StagePlanItem, accent as Number) as Void {
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.11).toNumber(), Graphics.FONT_XTINY, "PROJECTED FINISH", Graphics.TEXT_JUSTIFY_CENTER);

        var projSec = _model.getProjectedFinishSeconds();
        var projColor = projSec <= _model.goalSeconds ? 0x2EE59D : 0xFF5722;
        dc.setColor(projColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.20).toNumber(), Graphics.FONT_MEDIUM, formatClock(projSec), Graphics.TEXT_JUSTIFY_CENTER);

        // Live pace from GPS speed + Stage distance
        var paceStr = "--:--/km";
        if (_model.liveSpeedMps > 0.5f) {
            var secPerKm = (1000.0f / _model.liveSpeedMps).toNumber();
            paceStr = formatClock(secPerKm) + "/km";
        }
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.36).toNumber(), Graphics.FONT_XTINY, paceStr + " · DIST " + _model.getStageDistanceMeters().toString() + "m", Graphics.TEXT_JUSTIFY_CENTER);

        var driftStr = "RUN1 DRIFT: " + (_model.latestDriftSecPerKm >= 0 ? "+" : "") + _model.latestDriftSecPerKm.toString() + "s/km";
        dc.setColor(_model.latestDriftSecPerKm > 10 ? 0xFF5722 : 0x2EE59D, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.46).toNumber(), Graphics.FONT_XTINY, driftStr, Graphics.TEXT_JUSTIFY_CENTER);

        // 5-Zone Heart Rate Bar
        var zone = _model.getCurrentHrZone();
        var barW = (w * 0.70).toNumber();
        var segW = (barW - 16) / 5;
        var startX = cx - (barW / 2);
        var barY = (h * 0.59).toNumber();

        for (var z = 1; z <= 5; z++) {
            var x = startX + ((z - 1) * (segW + 4));
            dc.setColor(z <= zone ? zoneColor(z) : 0x252932, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, barY, segW, 12, 3);
        }

        var zLabel = "Z" + zone.toString() + " · " + (_model.liveHeartRate > 0 ? _model.liveHeartRate.toString() + " BPM" : "HR READY");
        dc.setColor(zoneColor(zone), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.70).toNumber(), Graphics.FONT_SMALL, zLabel, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawFormCoach(dc as Graphics.Dc, w as Number, h as Number, cx as Number, cur as StagePlanItem, accent as Number) as Void {
        var lines = _model.getLiveCoachLines();
        var statusColor = _model.getLiveCoachColor();

        dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.11).toNumber(), Graphics.FONT_XTINY, lines[0], Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.20).toNumber(), Graphics.FONT_SMALL, cur.title.toUpper(), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.30).toNumber(), Graphics.FONT_XTINY, cur.spec + " · TGT " + formatClock(cur.targetSec), Graphics.TEXT_JUSTIFY_CENTER);

        // 2-line adaptive directive box
        var boxW = (w * 0.78).toNumber();
        var boxH = (h * 0.25).toNumber();
        var boxX = cx - (boxW / 2);
        var boxY = (h * 0.40).toNumber();
        dc.setColor(0x131519, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX, boxY, boxW, boxH, 10);
        dc.setPenWidth(1);
        dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(boxX, boxY, boxW, boxH, 10);

        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, boxY + (boxH * 0.30).toNumber(), Graphics.FONT_XTINY, lines[1], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(cx, boxY + (boxH * 0.70).toNumber(), Graphics.FONT_XTINY, lines[2], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Judge No-Rep / Rule guard
        dc.setColor(0xF5B700, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.70).toNumber(), Graphics.FONT_XTINY, _model.getStageNoRepTrap(cur), Graphics.TEXT_JUSTIFY_CENTER);

        var next = _model.getNextStage();
        var footer = next != null ? ("NEXT: " + (next as StagePlanItem).title) : "FINAL STAGE";
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.80).toNumber(), Graphics.FONT_XTINY, footer, Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawSplitLedger(dc as Graphics.Dc, w as Number, h as Number, cx as Number) as Void {
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.11).toNumber(), Graphics.FONT_XTINY, "SPLIT LEDGER · " + _model.splits.size().toString() + "/" + _model.stages.size().toString(), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xF5B700, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.20).toNumber(), Graphics.FONT_XTINY, "ROXZONE TOTAL " + formatClock(_model.totalRoxzoneSeconds), Graphics.TEXT_JUSTIFY_CENTER);

        var total = _model.splits.size();
        if (total == 0) {
            dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, (h * 0.48).toNumber(), Graphics.FONT_SMALL, "NO SPLITS YET", Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        var startIdx = total > 4 ? (total - 4) : 0;
        var rowY = (h * 0.33).toNumber();
        var stepY = (h * 0.12).toNumber();

        for (var i = total - 1; i >= startIdx; i--) {
            var sp = _model.splits[i];
            dc.setColor(categoryColor(sp.category), Graphics.COLOR_TRANSPARENT);
            dc.drawText((w * 0.16).toNumber(), rowY, Graphics.FONT_XTINY, sp.code, Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
            dc.drawText((w * 0.33).toNumber(), rowY, Graphics.FONT_XTINY, formatClock(sp.actualSec), Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(sp.deltaSec <= 0 ? 0x2EE59D : 0xFF5722, Graphics.COLOR_TRANSPARENT);
            dc.drawText((w * 0.84).toNumber(), rowY, Graphics.FONT_XTINY, formatDelta(sp.deltaSec), Graphics.TEXT_JUSTIFY_RIGHT);

            rowY += stepY;
        }
    }

    private function categoryColor(cat as Number) as Number {
        if (cat == CAT_RUN) { return 0x38BDF8; }
        if (cat == CAT_ROXZONE) { return 0xF5B700; }
        return 0xFF5722;
    }

    private function zoneColor(z as Number) as Number {
        if (z <= 1) { return 0x8A93A4; }
        if (z == 2) { return 0x38BDF8; }
        if (z == 3) { return 0x2EE59D; }
        if (z == 4) { return 0xF5B700; }
        return 0xFF5722;
    }

    private function formatClock(seconds as Number) as String {
        if (seconds < 0) { seconds = 0; }
        var h = seconds / 3600;
        var m = (seconds % 3600) / 60;
        var s = seconds % 60;
        if (h > 0) {
            return h.toString() + ":" + m.format("%02d") + ":" + s.format("%02d");
        }
        return m.format("%02d") + ":" + s.format("%02d");
    }

    private function formatDelta(delta as Number) as String {
        if (delta == 0) { return "EVEN"; }
        var sign = delta > 0 ? "+" : "-";
        var absSec = delta < 0 ? -delta : delta;
        var m = absSec / 60;
        var s = absSec % 60;
        return sign + m.toString() + ":" + s.format("%02d");
    }
}
