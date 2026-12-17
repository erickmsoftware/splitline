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
            if (endDeg < 0) { endDeg += 360; }
            dc.drawArc(cx, cy, (w / 2) - 7, Graphics.ARC_CLOCKWISE, 90, endDeg);
        }

        // Inner stage-target elapsed arc on Chrono page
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

        WatchLayout.drawPageDots(dc, cx, h, 4, pageIndex);
    }

    private function drawPrimaryChrono(dc as Graphics.Dc, w as Number, h as Number, cx as Number, cur as StagePlanItem, accent as Number) as Void {
        // Stage index & code pill (or PAUSED state badge)
        var yStage = (h * 0.11).toNumber();
        var stageStr = _model.isPaused
            ? ("PAUSED · " + cur.code)
            : (cur.code + " · " + (_model.currentStageIdx + 1).toString() + "/" + _model.stages.size().toString());
        dc.setColor(_model.isPaused ? 0xF5B700 : accent, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yStage, Graphics.FONT_XTINY, Graphics.FONT_XTINY, stageStr, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yStage + 8, 22));

        // Short crisp stage title fitted inside upper chord
        var yTitle = (h * 0.19).toNumber();
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(
            dc,
            cx,
            yTitle,
            Graphics.FONT_SMALL,
            Graphics.FONT_XTINY,
            _model.getShortStageTitle(cur),
            Graphics.TEXT_JUSTIFY_CENTER,
            WatchLayout.safeChordWidth(w, h, yTitle + 10, 22)
        );

        // Target + Remaining / Over readout
        var segSec = _model.getCurrentStageSeconds();
        var tgtLabel = "TGT " + WatchLayout.formatClock(cur.targetSec);
        var diffLabel = segSec > cur.targetSec
            ? ("+" + (segSec - cur.targetSec).toString() + "s")
            : ("REM " + WatchLayout.formatClock(cur.targetSec - segSec));
        var ySub = (h * 0.28).toNumber();
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, ySub, Graphics.FONT_XTINY, Graphics.FONT_XTINY, tgtLabel + " · " + diffLabel, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, ySub + 8, 20));

        // Massive monospaced segment timer at widest equatorial diameter
        var timerFont = (w < 300) ? Graphics.FONT_NUMBER_MEDIUM : ((w < 420) ? Graphics.FONT_NUMBER_HOT : Graphics.FONT_NUMBER_THAI_HOT);
        dc.setColor(_model.isPaused ? 0xF5B700 : 0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.47).toNumber(), timerFont, WatchLayout.formatClock(segSec), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Total & Target Delta row positioned strictly inside circular chord
        var yTot = (h * 0.63).toNumber();
        var chordTot = WatchLayout.safeChordWidth(w, h, yTot + 8, 22);
        var leftX = cx - (chordTot / 2);
        var rightX = cx + (chordTot / 2);

        var totalStr = "TOT " + WatchLayout.formatClock(_model.getTotalElapsedSeconds());
        var delta = _model.getCumulativeDeltaSeconds();
        var deltaStr = (_model.isGhostMode() ? "PR " : "") + WatchLayout.formatDelta(delta);
        var deltaColor = delta <= 0 ? 0x2EE59D : 0xFF5722;

        var maxSideW = (chordTot / 2) - 4;
        if (maxSideW < 40) { maxSideW = 40; }
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, leftX, yTot, Graphics.FONT_XTINY, Graphics.FONT_XTINY, totalStr, Graphics.TEXT_JUSTIFY_LEFT, maxSideW);
        dc.setColor(deltaColor, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, rightX, yTot, Graphics.FONT_XTINY, Graphics.FONT_XTINY, deltaStr, Graphics.TEXT_JUSTIFY_RIGHT, maxSideW);

        // Lower curve slot: Active Coach Alert Banner OR HR + LAP -> NEXT cue
        if (_model.hasActiveCoachBanner()) {
            var bY = (h * 0.69).toNumber();
            var bH = (h * 0.17).toNumber();
            var maxBannerChord = WatchLayout.safeChordWidth(w, h, bY + bH, 22);
            var bW = (w * 0.74).toNumber();
            if (bW > maxBannerChord) { bW = maxBannerChord; }
            var bX = cx - (bW / 2);

            dc.setColor(0x131519, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(bX, bY, bW, bH, 10);
            dc.setPenWidth(1);
            dc.setColor(_model.coachBannerColor, Graphics.COLOR_TRANSPARENT);
            dc.drawRoundedRectangle(bX, bY, bW, bH, 10);

            WatchLayout.drawFittedText(dc, cx, bY + (bH * 0.30).toNumber(), Graphics.FONT_XTINY, Graphics.FONT_XTINY, _model.coachBannerTitle, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER, bW - 14);
            dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
            WatchLayout.drawFittedText(dc, cx, bY + (bH * 0.72).toNumber(), Graphics.FONT_XTINY, Graphics.FONT_XTINY, _model.coachBannerSub, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER, bW - 14);
        } else {
            var yHr = (h * 0.72).toNumber();
            var hrText = _model.liveHeartRate > 0 ? (_model.liveHeartRate.toString() + " BPM") : "-- BPM";
            dc.setColor(0xFF5722, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, yHr, Graphics.FONT_XTINY, hrText, Graphics.TEXT_JUSTIFY_CENTER);

            var next = _model.getNextStage();
            var nextText = "LAP · FINISH";
            if (next != null) {
                var n = next as StagePlanItem;
                nextText = "LAP · " + _model.getShortStageTitle(n) + " " + WatchLayout.formatClock(n.targetSec);
            }
            var yNext = (h * 0.81).toNumber();
            dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
            WatchLayout.drawFittedText(dc, cx, yNext, Graphics.FONT_XTINY, Graphics.FONT_XTINY, nextText, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yNext + 8, 22));
        }
    }

    private function drawPaceAndZones(dc as Graphics.Dc, w as Number, h as Number, cx as Number, cur as StagePlanItem, accent as Number) as Void {
        var yHdr = (h * 0.11).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        var projHdr = _model.isGhostMode() ? "PACE VS BEST" : "PROJECTED FINISH";
        WatchLayout.drawFittedText(dc, cx, yHdr, Graphics.FONT_XTINY, Graphics.FONT_XTINY, projHdr, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yHdr + 8, 20));

        var projSec = _model.getProjectedFinishSeconds();
        var projColor = projSec <= _model.goalSeconds ? 0x2EE59D : 0xFF5722;
        var projFont = (w < 300) ? Graphics.FONT_SMALL : Graphics.FONT_MEDIUM;
        dc.setColor(projColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.20).toNumber(), projFont, WatchLayout.formatClock(projSec), Graphics.TEXT_JUSTIFY_CENTER);

        // Live unit-calibrated pace + stage distance
        var yPace = (h * 0.36).toNumber();
        var paceStr = WatchLayout.formatPace(_model.liveSpeedMps, _model.useMetric);
        var distStr = WatchLayout.formatDist(_model.getStageDistanceMeters(), _model.useMetric);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yPace, Graphics.FONT_XTINY, Graphics.FONT_XTINY, paceStr + " · " + distStr, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yPace + 8, 18));

        var yDrift = (h * 0.46).toNumber();
        var driftStr = "PACE DROP " + WatchLayout.formatDrift(_model.latestDriftSecPerKm, _model.useMetric);
        dc.setColor(_model.latestDriftSecPerKm > 10 ? 0xFF5722 : 0x2EE59D, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yDrift, Graphics.FONT_XTINY, Graphics.FONT_XTINY, driftStr, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yDrift + 8, 18));

        // 5-Zone Heart Rate Bar fitted strictly inside circular chord
        var zone = _model.getCurrentHrZone();
        var barY = (h * 0.59).toNumber();
        var maxBarW = WatchLayout.safeChordWidth(w, h, barY + 12, 24);
        var barW = (w * 0.72).toNumber();
        if (barW > maxBarW) { barW = maxBarW; }
        var segW = (barW - 16) / 5;
        var startX = cx - (barW / 2);

        for (var z = 1; z <= 5; z++) {
            var x = startX + ((z - 1) * (segW + 4));
            dc.setColor(z <= zone ? zoneColor(z) : 0x252932, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x, barY, segW, 12, 4);
        }

        var yZ = (h * 0.71).toNumber();
        var zLabel = "Z" + zone.toString() + " · " + (_model.liveHeartRate > 0 ? _model.liveHeartRate.toString() + " BPM" : "HR READY");
        dc.setColor(zoneColor(zone), Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yZ, Graphics.FONT_SMALL, Graphics.FONT_XTINY, zLabel, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yZ + 10, 22));
    }

    private function drawFormCoach(dc as Graphics.Dc, w as Number, h as Number, cx as Number, cur as StagePlanItem, accent as Number) as Void {
        var lines = _model.getLiveCoachLines();
        var statusColor = _model.getLiveCoachColor();

        var yBadge = (h * 0.11).toNumber();
        dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yBadge, Graphics.FONT_XTINY, Graphics.FONT_XTINY, lines[0], Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yBadge + 8, 22));

        var yTitle = (h * 0.20).toNumber();
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yTitle, Graphics.FONT_SMALL, Graphics.FONT_XTINY, _model.getShortStageTitle(cur), Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yTitle + 10, 20));

        var ySpec = (h * 0.30).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, ySpec, Graphics.FONT_XTINY, Graphics.FONT_XTINY, cur.spec + " · TGT " + WatchLayout.formatClock(cur.targetSec), Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, ySpec + 8, 18));

        // 2-line adaptive directive box sized cleanly for circular walls
        var boxY = (h * 0.40).toNumber();
        var boxH = (h * 0.24).toNumber();
        var boxChord = WatchLayout.safeChordWidth(w, h, boxY + boxH, 20);
        var boxW = (w * 0.78).toNumber();
        if (boxW > boxChord) { boxW = boxChord; }
        var boxX = cx - (boxW / 2);

        dc.setColor(0x131519, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX, boxY, boxW, boxH, 10);
        dc.setPenWidth(1);
        dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(boxX, boxY, boxW, boxH, 10);

        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, boxY + (boxH * 0.30).toNumber(), Graphics.FONT_XTINY, Graphics.FONT_XTINY, lines[1], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER, boxW - 14);
        WatchLayout.drawFittedText(dc, cx, boxY + (boxH * 0.70).toNumber(), Graphics.FONT_XTINY, Graphics.FONT_XTINY, lines[2], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER, boxW - 14);

        // Judge No-Rep / Rule guard
        var yRule = (h * 0.69).toNumber();
        dc.setColor(0xF5B700, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yRule, Graphics.FONT_XTINY, Graphics.FONT_XTINY, _model.getStageNoRepTrap(cur), Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yRule + 8, 22));

        var next = _model.getNextStage();
        var footer = next != null ? ("NEXT: " + _model.getShortStageTitle(next as StagePlanItem)) : "FINAL STAGE";
        var yFooter = (h * 0.79).toNumber();
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yFooter, Graphics.FONT_XTINY, Graphics.FONT_XTINY, footer, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yFooter + 8, 24));
    }

    private function drawSplitLedger(dc as Graphics.Dc, w as Number, h as Number, cx as Number) as Void {
        var yHdr = (h * 0.11).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yHdr, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "SPLITS · " + _model.splits.size().toString() + "/" + _model.stages.size().toString(), Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yHdr + 8, 20));

        var yRox = (h * 0.20).toNumber();
        dc.setColor(0xF5B700, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yRox, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "TRANSITIONS " + WatchLayout.formatClock(_model.totalRoxzoneSeconds), Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yRox + 8, 20));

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
            var chord = WatchLayout.safeChordWidth(w, h, rowY + 8, 22);
            var rowLeft = cx - (chord / 2);
            var rowRight = cx + (chord / 2);

            dc.setColor(categoryColor(sp.category), Graphics.COLOR_TRANSPARENT);
            dc.drawText(rowLeft, rowY, Graphics.FONT_XTINY, sp.code, Graphics.TEXT_JUSTIFY_LEFT);

            dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, rowY, Graphics.FONT_XTINY, WatchLayout.formatClock(sp.actualSec), Graphics.TEXT_JUSTIFY_CENTER);

            dc.setColor(sp.deltaSec <= 0 ? 0x2EE59D : 0xFF5722, Graphics.COLOR_TRANSPARENT);
            dc.drawText(rowRight, rowY, Graphics.FONT_XTINY, WatchLayout.formatDelta(sp.deltaSec), Graphics.TEXT_JUSTIFY_RIGHT);

            rowY += stepY;
        }
    }

    private function categoryColor(cat as Number) as Number {
        if (cat == CAT_RUN) { return 0x38BDF8; }
        if (cat == CAT_ROXZONE) { return 0xF5B700; }
        if (cat == CAT_RECOVERY) { return 0x6366F1; }
        return 0xFF5722;
    }

    private function zoneColor(z as Number) as Number {
        if (z <= 1) { return 0x8A93A4; }
        if (z == 2) { return 0x38BDF8; }
        if (z == 3) { return 0x2EE59D; }
        if (z == 4) { return 0xF5B700; }
        return 0xFF5722;
    }
}
