import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class ModePickerView extends WatchUi.View {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        View.initialize();
        _model = model;
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        // Pure OLED black canvas
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // Outer Signal Volt accent ring arc
        dc.setPenWidth(4);
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, h / 2, (w / 2) - 8, Graphics.ARC_CLOCKWISE, 125, 55);

        // Brand eyebrow
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.14).toNumber(), Graphics.FONT_XTINY, "SPLITLINE", Graphics.TEXT_JUSTIFY_CENTER);

        // Division + Sync badge
        var subBadge = _model.getDivisionLabel() + (_model.hasSyncedPlan ? " · SYNCED" : "");
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.23).toNumber(), Graphics.FONT_XTINY, subBadge, Graphics.TEXT_JUSTIFY_CENTER);

        // Target finish time
        var goalClock = formatClock(_model.goalSeconds);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.34).toNumber(), Graphics.FONT_NUMBER_MILD, goalClock, Graphics.TEXT_JUSTIFY_CENTER);

        // Selectable Format Pill
        var boxW = (w * 0.62).toNumber();
        var boxH = (h * 0.14).toNumber();
        var boxX = cx - (boxW / 2);
        var boxY = (h * 0.56).toNumber();
        dc.setColor(0x1B1E24, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX, boxY, boxW, boxH, 10);
        dc.setPenWidth(1);
        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(boxX, boxY, boxW, boxH, 10);

        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, boxY + (boxH / 2), Graphics.FONT_SMALL, _model.getFormatLabel(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Action prompt
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.77).toNumber(), Graphics.FONT_XTINY, "START · LAUNCH", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.85).toNumber(), Graphics.FONT_XTINY, "UP/DN · MODE", Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function formatClock(seconds as Number) as String {
        var h = seconds / 3600;
        var m = (seconds % 3600) / 60;
        var s = seconds % 60;
        if (h > 0) {
            return h.toString() + ":" + m.format("%02d") + ":" + s.format("%02d");
        }
        return m.format("%02d") + ":" + s.format("%02d");
    }
}

class ModePickerDelegate extends WatchUi.BehaviorDelegate {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    function onSelect() as Boolean {
        startSelectedMode();
        return true;
    }

    function onNextPage() as Boolean {
        _model.cycleFormat();
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        _model.cycleFormat();
        WatchUi.requestUpdate();
        return true;
    }

    function onKeyPressed(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            startSelectedMode();
            return true;
        }
        if (key == WatchUi.KEY_UP || key == WatchUi.KEY_DOWN) {
            _model.cycleFormat();
            WatchUi.requestUpdate();
            return true;
        }
        return false;
    }

    private function startSelectedMode() as Void {
        _model.startRace();
        var hudView = new RaceHudView(_model);
        var hudDelegate = new RaceInputDelegate(_model, hudView);
        WatchUi.pushView(hudView, hudDelegate, WatchUi.SLIDE_LEFT);
    }
}
