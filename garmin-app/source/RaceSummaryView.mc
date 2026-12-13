import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class RaceSummaryView extends WatchUi.View {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        View.initialize();
        _model = model;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // Outer completion ring
        dc.setPenWidth(4);
        dc.setColor(_model.lastFinishDeltaSec <= 0 ? 0x2EE59D : 0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(cx, h / 2, (w / 2) - 8);

        // Header eyebrow
        var yEye = (h * 0.12).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yEye, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "RACE COMPLETE", Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yEye + 8, 20));

        var ySplits = (h * 0.20).toNumber();
        dc.setColor(0x2EE59D, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, ySplits, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "SAVED · " + _model.lastFinishStageCount.toString() + " SPLITS", Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, ySplits + 8, 20));

        // Hero total clock
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.34).toNumber(), Graphics.FONT_NUMBER_MILD, WatchLayout.formatClock(_model.lastFinishTotalSec), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Delta vs Target
        var deltaColor = _model.lastFinishDeltaSec <= 0 ? 0x2EE59D : 0xFF5722;
        var yDelta = (h * 0.45).toNumber();
        var deltaSuffix = _model.isGhostMode() ? " VS PR" : " VS PLAN";
        dc.setColor(deltaColor, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yDelta, Graphics.FONT_XTINY, Graphics.FONT_XTINY, WatchLayout.formatDelta(_model.lastFinishDeltaSec) + deltaSuffix, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yDelta + 8, 18));

        // 3-column chord-safe breakdown: RUN / STN / ROX
        var colYLabel = (h * 0.55).toNumber();
        var colYVal = (h * 0.62).toNumber();
        var colChord = WatchLayout.safeChordWidth(w, h, colYVal + 8, 22);
        var leftColX = cx - (colChord / 3);
        var rightColX = cx + (colChord / 3);

        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(leftColX, colYLabel, Graphics.FONT_XTINY, "RUN", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(leftColX, colYVal, Graphics.FONT_XTINY, WatchLayout.formatClock(_model.lastFinishRunSec), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xFF5722, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, colYLabel, Graphics.FONT_XTINY, "STN", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, colYVal, Graphics.FONT_XTINY, WatchLayout.formatClock(_model.lastFinishStationSec), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xF5B700, Graphics.COLOR_TRANSPARENT);
        dc.drawText(rightColX, colYLabel, Graphics.FONT_XTINY, "ROX", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(rightColX, colYVal, Graphics.FONT_XTINY, WatchLayout.formatClock(_model.lastFinishRoxSec), Graphics.TEXT_JUSTIFY_CENTER);

        // HR & Unit-Aware Drift summary
        var yHr = (h * 0.71).toNumber();
        var hrStr = _model.lastFinishAvgHr > 0 ? (_model.lastFinishAvgHr.toString() + " BPM") : "-- BPM";
        var driftStr = "DRIFT " + WatchLayout.formatDrift(_model.lastFinishDriftSec, _model.useMetric);
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yHr, Graphics.FONT_XTINY, Graphics.FONT_XTINY, hrStr + " · " + driftStr, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yHr + 8, 22));

        // Personalized coach takeaway
        var yCoach = (h * 0.79).toNumber();
        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yCoach, Graphics.FONT_XTINY, Graphics.FONT_XTINY, _model.getPostRaceCoachTakeaway(), Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yCoach + 8, 22));

        // Dismiss cue
        var yDone = (h * 0.87).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yDone, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "KEY · DONE", Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yDone + 8, 24));
    }
}

class RaceSummaryDelegate extends WatchUi.BehaviorDelegate {
    function initialize() {
        BehaviorDelegate.initialize();
    }

    function onSelect() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
