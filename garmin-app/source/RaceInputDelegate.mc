import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class RaceInputDelegate extends WatchUi.BehaviorDelegate {
    private const DEBOUNCE_ADVANCE_MS = 350;
    private const DEBOUNCE_MENU_MS = 400;
    private const DEBOUNCE_PAGE_MS = 200;

    private var _model as RaceModel;
    private var _view as RaceHudView;
    private var _lastAdvanceMs as Number = 0;
    private var _lastMenuMs as Number = 0;
    private var _lastPageMs as Number = 0;

    function initialize(model as RaceModel, view as RaceHudView) {
        BehaviorDelegate.initialize();
        _model = model;
        _view = view;
    }

    public function advanceStageOnce() as Boolean {
        var now = System.getTimer();
        if (now - _lastAdvanceMs < DEBOUNCE_ADVANCE_MS) {
            return true;
        }
        _lastAdvanceMs = now;
        var keepGoing = _model.advanceStage();
        if (!keepGoing) {
            WatchUi.switchToView(new RaceSummaryView(_model), new RaceSummaryDelegate(), WatchUi.SLIDE_LEFT);
        }
        return true;
    }

    // Physical LAP / BACK button advances stage so sweaty/chalky hands never touch the screen
    function onBack() as Boolean {
        return advanceStageOnce();
    }

    function onSelect() as Boolean {
        var now = System.getTimer();
        if (now - _lastMenuMs < DEBOUNCE_MENU_MS) {
            return true;
        }
        _lastMenuMs = now;
        openActionMenu();
        return true;
    }

    function onNextPage() as Boolean {
        var now = System.getTimer();
        if (now - _lastPageMs < DEBOUNCE_PAGE_MS) {
            return true;
        }
        _lastPageMs = now;
        _view.nextPage();
        return true;
    }

    function onPreviousPage() as Boolean {
        var now = System.getTimer();
        if (now - _lastPageMs < DEBOUNCE_PAGE_MS) {
            return true;
        }
        _lastPageMs = now;
        _view.prevPage();
        return true;
    }

    // Handle dedicated physical KEY_LAP only; BehaviorDelegate handles BACK/SELECT/UP/DOWN without double-firing
    function onKey(keyEvent as WatchUi.KeyEvent) as Boolean {
        if (keyEvent.getKey() == WatchUi.KEY_LAP) {
            return advanceStageOnce();
        }
        return false;
    }

    private function openActionMenu() as Void {
        var cur = _model.getCurrentStage();
        var menu = new WatchUi.Menu2({ :title => "Splitline" });
        menu.addItem(new WatchUi.MenuItem(_model.isPaused ? "Resume" : "Pause", cur.code + " · " + cur.title, :pause, null));
        menu.addItem(new WatchUi.MenuItem("Next Stage", "Advance & record split", :next_stage, null));
        menu.addItem(new WatchUi.MenuItem("Station Guide", "Form, Pace & No-Reps", :station_guide, null));
        menu.addItem(new WatchUi.MenuItem("Live Coach", _model.coachEnabled ? "ON" : "OFF", :toggle_coach, null));
        menu.addItem(new WatchUi.MenuItem("Units", _model.useMetric ? "Metric (km/kg)" : "Imperial (mi/lb)", :toggle_units, null));
        if (_model.splits.size() > 0) {
            menu.addItem(new WatchUi.MenuItem("Undo Last Split", "Restore prior stage", :undo, null));
        }
        menu.addItem(new WatchUi.MenuItem("Save & Summary", "Finish workout cleanly", :save, null));
        menu.addItem(new WatchUi.MenuItem("Discard Race", "Delete current session", :discard, null));
        WatchUi.pushView(menu, new RaceActionMenuDelegate(_model), WatchUi.SLIDE_UP);
    }
}

class RaceActionMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        if (id == :toggle_coach) {
            _model.toggleCoach();
            item.setSubLabel(_model.coachEnabled ? "ON" : "OFF");
            WatchUi.requestUpdate();
            return;
        } else if (id == :toggle_units) {
            _model.toggleUnits();
            item.setSubLabel(_model.useMetric ? "Metric (km/kg)" : "Imperial (mi/lb)");
            WatchUi.requestUpdate();
            return;
        }
        WatchUi.popView(WatchUi.SLIDE_DOWN);

        if (id == :pause) {
            _model.togglePause();
        } else if (id == :next_stage) {
            var keepGoing = _model.advanceStage();
            if (!keepGoing) {
                WatchUi.switchToView(new RaceSummaryView(_model), new RaceSummaryDelegate(), WatchUi.SLIDE_LEFT);
            }
        } else if (id == :station_guide) {
            var cardView = new StationCoachCardView(_model, _model.getRelevantStationIndex());
            WatchUi.pushView(cardView, new StationCoachCardDelegate(cardView), WatchUi.SLIDE_LEFT);
        } else if (id == :undo) {
            _model.undoLastSplit();
        } else if (id == :save) {
            var saveDialog = new WatchUi.Confirmation("Save & End Race?");
            WatchUi.pushView(saveDialog, new SaveConfirmDelegate(_model), WatchUi.SLIDE_IMMEDIATE);
        } else if (id == :discard) {
            var dialog = new WatchUi.Confirmation("Discard Race?");
            WatchUi.pushView(dialog, new DiscardConfirmDelegate(_model), WatchUi.SLIDE_IMMEDIATE);
        }
    }
}

class SaveConfirmDelegate extends WatchUi.ConfirmationDelegate {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        ConfirmationDelegate.initialize();
        _model = model;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _model.finishAndSave();
            WatchUi.switchToView(new RaceSummaryView(_model), new RaceSummaryDelegate(), WatchUi.SLIDE_LEFT);
        }
        return true;
    }
}

class DiscardConfirmDelegate extends WatchUi.ConfirmationDelegate {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        ConfirmationDelegate.initialize();
        _model = model;
    }

    function onResponse(response as WatchUi.Confirm) as Boolean {
        if (response == WatchUi.CONFIRM_YES) {
            _model.discardRace();
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }
}
