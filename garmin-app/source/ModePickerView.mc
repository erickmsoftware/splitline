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
        var yBrand = (h * 0.11).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yBrand, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "SPLITLINE", Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yBrand, 18));

        // Division · Unit · Stage Count / Sync badge
        var unitTag = _model.useMetric ? "KM" : "MI";
        var statusTag = _model.hasSyncedPlan ? "SYNCED" : (_model.stages.size().toString() + " STG");
        var subBadge = _model.getDivisionLabel() + " · " + unitTag + " · " + statusTag;
        var ySub = (h * 0.20).toNumber();
        dc.setColor(_model.hasSyncedPlan ? 0x2EE59D : 0x38BDF8, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, ySub, Graphics.FONT_XTINY, Graphics.FONT_XTINY, subBadge, Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, ySub, 18));

        // Target finish time
        var goalClock = WatchLayout.formatClock(_model.getEffectiveGoalSeconds());
        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.34).toNumber(), Graphics.FONT_NUMBER_MILD, goalClock, Graphics.TEXT_JUSTIFY_CENTER);

        // Sculpted Circular-Safe Format Pill (< FORMAT >)
        var pillY = (h * 0.51).toNumber();
        var pillChord = WatchLayout.safeChordWidth(w, h, pillY + 18, 22);
        var boxW = (w * 0.68).toNumber();
        if (boxW > pillChord) { boxW = pillChord; }
        var boxH = (h * 0.13).toNumber();
        var boxX = cx - (boxW / 2);

        var borderTint = 0x38BDF8;
        if (_model.isGhostMode()) { borderTint = 0x2EE59D; }
        else if (_model.isWorkoutMode()) { borderTint = 0xD4FF00; }

        dc.setColor(0x161A22, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX, pillY, boxW, boxH, boxH / 2);
        dc.setPenWidth(1);
        dc.setColor(borderTint, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(boxX, pillY, boxW, boxH, boxH / 2);

        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(
            dc,
            cx,
            pillY + (boxH / 2),
            Graphics.FONT_SMALL,
            Graphics.FONT_XTINY,
            "< " + _model.getFormatLabel() + " >",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
            boxW - 18
        );

        // 4-dot format indicator centered below format pill
        var dotY = pillY + boxH + 10;
        for (var p = 0; p < 4; p++) {
            var dx = cx + ((p * 12) - 18);
            dc.setColor(p == _model.formatIndex ? 0xD4FF00 : 0x3A404D, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(dx, dotY, p == _model.formatIndex ? 3 : 2);
        }

        // Action prompt & Menu tip safely inside lower circular curve
        var yGo = (h * 0.74).toNumber();
        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yGo, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "START · GO", Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yGo + 8, 20));

        var yTip = (h * 0.83).toNumber();
        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        WatchLayout.drawFittedText(dc, cx, yTip, Graphics.FONT_XTINY, Graphics.FONT_XTINY, "HOLD UP · SETUP", Graphics.TEXT_JUSTIFY_CENTER, WatchLayout.safeChordWidth(w, h, yTip + 8, 22));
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
        var runLabel = _model.useMetric ? "1km" : "0.62mi";
        var menu = new WatchUi.Menu2({ :title => "Race Setup" });
        menu.addItem(new WatchUi.MenuItem("Station Coach", "8 Stations · Rules & Form", :station_coach, null));
        menu.addItem(new WatchUi.MenuItem("Live Coach", _model.coachEnabled ? "ON · Alerts & Cues" : "OFF · Silent", :toggle_coach, null));
        menu.addItem(new WatchUi.MenuItem("Units", _model.useMetric ? "Metric (km / kg)" : "Imperial (mi / lb)", :toggle_units, null));
        menu.addItem(new WatchUi.MenuItem("Full Race", "8x" + runLabel + " + 8 Stations", :fmt_full, null));
        menu.addItem(new WatchUi.MenuItem("Half Sim", "4x" + runLabel + " + 4 Stations", :fmt_half, null));
        menu.addItem(new WatchUi.MenuItem("Doubles", "Partner Split Plan", :fmt_doubles, null));
        menu.addItem(new WatchUi.MenuItem("Station + Run", "Station + " + runLabel + " Blocks", :fmt_brick, null));
        menu.addItem(new WatchUi.MenuItem("Division", _model.getDivisionLabel(), :cycle_div, null));
        menu.addItem(new WatchUi.MenuItem("Goal +2 min", WatchLayout.formatClock(_model.goalSeconds), :goal_plus, null));
        menu.addItem(new WatchUi.MenuItem("Goal -2 min", WatchLayout.formatClock(_model.goalSeconds), :goal_minus, null));
        menu.addItem(new WatchUi.MenuItem("Transition Alert", _model.roxAlertSeconds.toString() + "s beep", :rox_alert, null));
        WatchUi.pushView(menu, new ModeSetupMenuDelegate(_model, menu), WatchUi.SLIDE_UP);
        return true;
    }

    private function startSelectedMode() as Void {
        _model.startRace();
        var hudView = new RaceHudView(_model);
        var hudDelegate = new RaceInputDelegate(_model, hudView);
        WatchUi.pushView(hudView, hudDelegate, WatchUi.SLIDE_LEFT);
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
        } else if (id == :toggle_units) {
            _model.toggleUnits();
            item.setSubLabel(_model.useMetric ? "Metric (km / kg)" : "Imperial (mi / lb)");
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
        var clock = WatchLayout.formatClock(_model.goalSeconds);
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
}
