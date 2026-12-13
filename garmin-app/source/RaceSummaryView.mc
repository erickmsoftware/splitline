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
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.12).toNumber(), Graphics.FONT_XTINY, "RACE COMPLETE", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0x2EE59D, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.20).toNumber(), Graphics.FONT_XTINY, "SAVED · " + _model.lastFinishStageCount.toString() + " SPLITS", Graphics.TEXT_JUSTIFY_CENTER);

        // Hero total clock
        dc.setColor(0xFFFFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.34).toNumber(), Graphics.FONT_NUMBER_MILD, formatClock(_model.lastFinishTotalSec), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Delta vs Target
        var deltaColor = _model.lastFinishDeltaSec <= 0 ? 0x2EE59D : 0xFF5722;
        dc.setColor(deltaColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.45).toNumber(), Graphics.FONT_XTINY, formatDelta(_model.lastFinishDeltaSec) + " VS PLAN", Graphics.TEXT_JUSTIFY_CENTER);

        // 3-column breakdown: RUN / STN / ROX
        var colYLabel = (h * 0.56).toNumber();
        var colYVal = (h * 0.63).toNumber();

        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawText((w * 0.23).toNumber(), colYLabel, Graphics.FONT_XTINY, "RUN", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText((w * 0.23).toNumber(), colYVal, Graphics.FONT_XTINY, formatClock(_model.lastFinishRunSec), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xFF5722, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, colYLabel, Graphics.FONT_XTINY, "STN", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, colYVal, Graphics.FONT_XTINY, formatClock(_model.lastFinishStationSec), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xF5B700, Graphics.COLOR_TRANSPARENT);
        dc.drawText((w * 0.77).toNumber(), colYLabel, Graphics.FONT_XTINY, "ROX", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText((w * 0.77).toNumber(), colYVal, Graphics.FONT_XTINY, formatClock(_model.lastFinishRoxSec), Graphics.TEXT_JUSTIFY_CENTER);

        // HR & Drift summary
        var hrStr = _model.lastFinishAvgHr > 0 ? (_model.lastFinishAvgHr.toString() + " BPM") : "-- BPM";
        var driftSign = _model.lastFinishDriftSec >= 0 ? "+" : "";
        var driftStr = "DRIFT " + driftSign + _model.lastFinishDriftSec.toString() + "s";
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.71).toNumber(), Graphics.FONT_XTINY, hrStr + " · " + driftStr, Graphics.TEXT_JUSTIFY_CENTER);

        // Personalized coach takeaway
        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.79).toNumber(), Graphics.FONT_XTINY, _model.getPostRaceCoachTakeaway(), Graphics.TEXT_JUSTIFY_CENTER);

        // Dismiss cue
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.87).toNumber(), Graphics.FONT_XTINY, "KEY · DONE", Graphics.TEXT_JUSTIFY_CENTER);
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
