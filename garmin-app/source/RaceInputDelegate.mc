import Toybox.Lang;
import Toybox.WatchUi;

class RaceInputDelegate extends WatchUi.BehaviorDelegate {
    private var _model as RaceModel;
    private var _view as RaceHudView;

    function initialize(model as RaceModel, view as RaceHudView) {
        BehaviorDelegate.initialize();
        _model = model;
        _view = view;
    }

    // Physical LAP / BACK button advances stage so sweaty/chalky hands never touch the screen
    function onBack() as Boolean {
        var keepGoing = _model.advanceStage();
        if (!keepGoing) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);
        }
        return true;
    }

    function onSelect() as Boolean {
        openActionMenu();
        return true;
    }

    function onNextPage() as Boolean {
        _view.nextPage();
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.prevPage();
        return true;
    }

    function onKeyPressed(keyEvent as WatchUi.KeyEvent) as Boolean {
        var key = keyEvent.getKey();
        if (key == WatchUi.KEY_LAP || key == WatchUi.KEY_ESC) {
            return onBack();
        }
        if (key == WatchUi.KEY_ENTER || key == WatchUi.KEY_START) {
            openActionMenu();
            return true;
        }
        if (key == WatchUi.KEY_DOWN) {
            _view.nextPage();
            return true;
        }
        if (key == WatchUi.KEY_UP) {
            _view.prevPage();
            return true;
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
