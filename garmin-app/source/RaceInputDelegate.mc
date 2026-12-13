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

    private function advanceStageOnce() as Boolean {
        var now = System.getTimer();
        if (now - _lastAdvanceMs < DEBOUNCE_ADVANCE_MS) {
            return true;
        }
        _lastAdvanceMs = now;
        var keepGoing = _model.advanceStage();
        if (!keepGoing) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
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
        var menu = new WatchUi.Menu2({ :title => "Splitline" });
        menu.addItem(new WatchUi.MenuItem(_model.isPaused ? "Resume" : "Pause", null, :pause, null));
        if (_model.splits.size() > 0) {
            menu.addItem(new WatchUi.MenuItem("Undo Last Split", null, :undo, null));
        }
        menu.addItem(new WatchUi.MenuItem("Save & Exit", null, :save, null));
        menu.addItem(new WatchUi.MenuItem("Discard", null, :discard, null));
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
        WatchUi.popView(WatchUi.SLIDE_DOWN);

        if (id == :pause) {
            _model.togglePause();
        } else if (id == :undo) {
            _model.undoLastSplit();
        } else if (id == :save) {
            _model.finishAndSave();
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        } else if (id == :discard) {
            _model.discardRace();
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
    }
}
