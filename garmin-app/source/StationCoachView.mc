import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

class StationCoachCardView extends WatchUi.View {
    private var _model as RaceModel;
    public var stationIndex as Number;

    function initialize(model as RaceModel, idx as Number) {
        View.initialize();
        _model = model;
        stationIndex = idx % 8;
        if (stationIndex < 0) {
            stationIndex += 8;
        }
    }

    public function nextStation() as Void {
        stationIndex = (stationIndex + 1) % 8;
        WatchUi.requestUpdate();
    }

    public function prevStation() as Void {
        stationIndex = (stationIndex + 7) % 8;
        WatchUi.requestUpdate();
    }

    public static function pushStationMenu(model as RaceModel) as Void {
        var menu = new WatchUi.Menu2({ :title => "Station Coach" });
        for (var i = 0; i < 8; i++) {
            var card = model.getStationCoachCard(i);
            menu.addItem(new WatchUi.MenuItem((i + 1).toString() + ". " + card[0], card[1], i, null));
        }
        WatchUi.pushView(menu, new StationCoachMenuDelegate(model), WatchUi.SLIDE_LEFT);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        // Outer Station Ember arc
        dc.setPenWidth(4);
        dc.setColor(0xFF5722, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, h / 2, (w / 2) - 8, Graphics.ARC_CLOCKWISE, 125, 55);

        var card = _model.getStationCoachCard(stationIndex);

        dc.setColor(0x38BDF8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.11).toNumber(), Graphics.FONT_XTINY, "STATION COACH · " + (stationIndex + 1).toString() + "/8", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xF2F4F8, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.20).toNumber(), Graphics.FONT_SMALL, card[0], Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(0xD4FF00, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.30).toNumber(), Graphics.FONT_XTINY, card[1], Graphics.TEXT_JUSTIFY_CENTER);

        // FORM block
        drawCoachStrip(dc, w, cx, (h * 0.40).toNumber(), 0x38BDF8, "FORM", card[2]);
        // PACE block
        drawCoachStrip(dc, w, cx, (h * 0.53).toNumber(), 0x2EE59D, "PACE", card[3]);
        // NO-REP block
        drawCoachStrip(dc, w, cx, (h * 0.66).toNumber(), 0xFF5722, "RULE", card[4]);

        dc.setColor(0x8A93A4, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, (h * 0.84).toNumber(), Graphics.FONT_XTINY, "UP/DN · NEXT | BACK · EXIT", Graphics.TEXT_JUSTIFY_CENTER);
    }

    private function drawCoachStrip(dc as Graphics.Dc, w as Number, cx as Number, y as Number, accent as Number, tag as String, text as String) as Void {
        var boxW = (w * 0.78).toNumber();
        var boxX = cx - (boxW / 2);
        dc.setColor(0x131519, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX, y, boxW, 38, 7);
        dc.setColor(accent, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(boxX + 4, y + 6, 3, 26, 1);

        dc.drawText(boxX + 12, y + 19, Graphics.FONT_XTINY, tag + ": " + text, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

class StationCoachCardDelegate extends WatchUi.BehaviorDelegate {
    private const DEBOUNCE_NAV_MS = 200;

    private var _view as StationCoachCardView;
    private var _lastNavMs as Number = 0;

    function initialize(view as StationCoachCardView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onNextPage() as Boolean {
        var now = System.getTimer();
        if (now - _lastNavMs < DEBOUNCE_NAV_MS) {
            return true;
        }
        _lastNavMs = now;
        _view.nextStation();
        return true;
    }

    function onPreviousPage() as Boolean {
        var now = System.getTimer();
        if (now - _lastNavMs < DEBOUNCE_NAV_MS) {
            return true;
        }
        _lastNavMs = now;
        _view.prevStation();
        return true;
    }

    function onBack() as Boolean {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}

class StationCoachMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _model as RaceModel;

    function initialize(model as RaceModel) {
        Menu2InputDelegate.initialize();
        _model = model;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        var id = item.getId();
        var idx = (id instanceof Number) ? (id as Number) : 0;
        var cardView = new StationCoachCardView(_model, idx);
        WatchUi.pushView(cardView, new StationCoachCardDelegate(cardView), WatchUi.SLIDE_LEFT);
    }
}
