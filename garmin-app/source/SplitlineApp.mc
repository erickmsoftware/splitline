import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.WatchUi;

class SplitlineApp extends Application.AppBase {
    private var _raceModel as RaceModel?;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        _raceModel = new RaceModel();
        Communications.registerForPhoneAppMessages(method(:onPhoneMessage));
    }

    function onStop(state as Dictionary?) as Void {
        if (_raceModel != null) {
            (_raceModel as RaceModel).cleanupHardware();
        }
    }

    function onSettingsChanged() as Void {
        if (_raceModel != null) {
            (_raceModel as RaceModel).reloadFromProperties();
        }
        WatchUi.requestUpdate();
    }

    function onPhoneMessage(msg as Communications.PhoneAppMessage) as Void {
        if (_raceModel != null && msg.data != null) {
            var model = _raceModel as RaceModel;
            model.applySyncedPlan(msg.data as Object);
            model.notifySyncReceived();
            WatchUi.requestUpdate();
        }
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var model = _raceModel != null ? (_raceModel as RaceModel) : new RaceModel();
        _raceModel = model;
        var view = new ModePickerView(model);
        var delegate = new ModePickerDelegate(model);
        return [view, delegate];
    }
}
