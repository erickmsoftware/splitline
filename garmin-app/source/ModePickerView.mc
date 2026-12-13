import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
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
        dc.drawText(cx, (h * 0.13).toNumber(), Graphics.FONT_XTINY, "SPLITLINE", Graphics.TEXT_JUSTIFY_CENTER);

        // Division + Stage Count / Sync badge
        var statusTag = _model.hasSyncedPlan ? "SYNCED" : (_model.stages.size().toString() + " STG");
        var subBadge = _model.getDivisionLabel() + " · " + statusTag;
        dc.setColor(_model.hasSyncedPlan ? 0x2EE59D : 0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.22).toNumber(), Graphics.FONT_XTINY, subBadge, Graphics.TEXT_JUSTIFY_CENTER);

        // Target finish time
        var goalClock = formatClock(_model.goalSeconds);
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.34).toNumber(), Graphics.FONT_NUMBER_MILD, goalClock, Graphics.TEXT_JUSTIFY_CENTER);

        // Selectable Format Pill
        var boxW = (w * 0.64).toNumber();
        var boxH = (h * 0.14).toNumber();
        var boxX = cx - (boxW / 2);
        var boxY = (h * 0.54).toNumber();
        dc.setColor(0x1B1E24, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX, boxY, boxW, boxH, 10);
        dc.setPenWidth(1);
        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(boxX, boxY, boxW, boxH, 10);

        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, boxY + (boxH / 2), Graphics.FONT_SMALL, _model.getFormatLabel(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // 4-dot format indicator right below the mode pill
        for (var p = 0; p < 4; p++) {
            var dx = cx + ((p * 12) - 18);
            var dy = boxY + boxH + 9;
            dc.setColor(p == _model.formatIndex ? 0xD4FF00 : 0x3A404D, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(dx, dy, p == _model.formatIndex ? 3 : 2);
        }

        // Action prompt & Menu tip
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.77).toNumber(), Graphics.FONT_XTINY, "START · LAUNCH", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.85).toNumber(), Graphics.FONT_XTINY, "UP/DN · MODE | HOLD UP · SETUP", Graphics.TEXT_JUSTIFY_CENTER);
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
    private const DEBOUNCE_NAV_MS = 220;
    private const DEBOUNCE_SELECT_MS = 500;

    private var _model as RaceModel;
    private var _lastNavMs as Number = 0;
    private var _lastSelectMs as Number = 0;

    function initialize(model as RaceModel) {
        BehaviorDelegate.initialize();
        _model = model;
    }

    function onSelect() as Boolean {
        var now = System.getTimer();
        if (now - _lastSelectMs < DEBOUNCE_SELECT_MS) {
            return true;
        }
        _lastSelectMs = now;
        startSelectedMode();
        return true;
    }

    function onNextPage() as Boolean {
        var now = System.getTimer();
        if (now - _lastNavMs < DEBOUNCE_NAV_MS) {
            return true;
        }
        _lastNavMs = now;
        _model.nextFormat();
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() as Boolean {
        var now = System.getTimer();
        if (now - _lastNavMs < DEBOUNCE_NAV_MS) {
            return true;
        }
        _lastNavMs = now;
        _model.prevFormat();
        WatchUi.requestUpdate();
        return true;
    }

    function onMenu() as Boolean {
        var menu = new WatchUi.Menu2({ :title => "Race Setup" });
        menu.addItem(new WatchUi.MenuItem("Station Coach", "8 Stations · Rules & Form", :station_coach, null));
        menu.addItem(new WatchUi.MenuItem("Live Coach", _model.coachEnabled ? "ON · Alerts & Cues" : "OFF · Silent", :toggle_coach, null));
        menu.addItem(new WatchUi.MenuItem("Full Race", "8x1km + 8 Stations", :fmt_full, null));
        menu.addItem(new WatchUi.MenuItem("Half Sim", "4x1km + 4 Stations", :fmt_half, null));
        menu.addItem(new WatchUi.MenuItem("Doubles", "Partner Split Plan", :fmt_doubles, null));
        menu.addItem(new WatchUi.MenuItem("Brick 4x1", "Station + 1km Blocks", :fmt_brick, null));
        menu.addItem(new WatchUi.MenuItem("Division", _model.getDivisionLabel(), :cycle_div, null));
        menu.addItem(new WatchUi.MenuItem("Goal +2 min", formatClock(_model.goalSeconds), :goal_plus, null));
        menu.addItem(new WatchUi.MenuItem("Goal -2 min", formatClock(_model.goalSeconds), :goal_minus, null));
        menu.addItem(new WatchUi.MenuItem("Roxzone Alert", _model.roxAlertSeconds.toString() + "s beep", :rox_alert, null));
        WatchUi.pushView(menu, new ModeSetupMenuDelegate(_model, menu), WatchUi.SLIDE_UP);
        return true;
    }

    private function startSelectedMode() as Void {
        _model.startRace();
        var hudView = new RaceHudView(_model);
        var hudDelegate = new RaceInputDelegate(_model, hudView);
        WatchUi.pushView(hudView, hudDelegate, WatchUi.SLIDE_LEFT);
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

class ModeSetupMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as RaceModel;
    private var _menu as WatchUi.Menu2;

    function initialize(model as RaceModel, menu as WatchUi.Menu2) {
        Menu2InputDelegate.initialize();
        _model = model;
        _menu = menu;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :station_coach) {
            StationCoachCardView.pushStationMenu(_model);
            return;
        } else if (id == :toggle_coach) {
            _model.toggleCoach();
            item.setSubLabel(_model.coachEnabled ? "ON · Alerts & Cues" : "OFF · Silent");
            WatchUi.requestUpdate();
        } else if (id == :fmt_full) {
            _model.setFormatIndex(0);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            WatchUi.requestUpdate();
        } else if (id == :fmt_half) {
            _model.setFormatIndex(1);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            WatchUi.requestUpdate();
        } else if (id == :fmt_doubles) {
            _model.setFormatIndex(2);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            WatchUi.requestUpdate();
        } else if (id == :fmt_brick) {
            _model.setFormatIndex(3);
            WatchUi.popView(WatchUi.SLIDE_DOWN);
            WatchUi.requestUpdate();
        } else if (id == :cycle_div) {
            var nextDiv = (_model.divisionIndex + 1) % 5;
            _model.setDivisionIndex(nextDiv);
            item.setSubLabel(_model.getDivisionLabel());
            WatchUi.requestUpdate();
        } else if (id == :goal_plus) {
            _model.adjustGoalMinutes(2);
            refreshGoalSubLabels();
            WatchUi.requestUpdate();
        } else if (id == :goal_minus) {
            _model.adjustGoalMinutes(-2);
            refreshGoalSubLabels();
            WatchUi.requestUpdate();
        } else if (id == :rox_alert) {
            _model.cycleRoxAlert();
            item.setSubLabel(_model.roxAlertSeconds.toString() + "s beep");
            WatchUi.requestUpdate();
        }
    }

    private function refreshGoalSubLabels() as Void {
        var clock = formatClock(_model.goalSeconds);
        var idxPlus = _menu.findItemById(:goal_plus);
        if (idxPlus >= 0) {
            var itemPlus = _menu.getItem(idxPlus);
            if (itemPlus != null) { itemPlus.setSubLabel(clock); }
        }
        var idxMinus = _menu.findItemById(:goal_minus);
        if (idxMinus >= 0) {
            var itemMinus = _menu.getItem(idxMinus);
            if (itemMinus != null) { itemMinus.setSubLabel(clock); }
        }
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
