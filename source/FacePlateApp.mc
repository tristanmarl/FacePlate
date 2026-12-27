import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

const ACCENTS = [0x2FE0C8, 0x5CC4FF, 0xB79BFF, 0xFF7AC0, 0xFF8040, 0xFFB020] as Array<Number>;

// Settings: indexes 0 to 3 are the fields (top left, top right, bottom left, bottom right), 4 the accent.
const ACCENT = 4;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    0
] as Array<Number>;

// Everything a field can show. Only types whose value reads well without a unit conversion.
const FIELDS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT,
    Complications.COMPLICATION_TYPE_CALENDAR_EVENTS,
    Complications.COMPLICATION_TYPE_VO2MAX_RUN,
    Complications.COMPLICATION_TYPE_RESPIRATION_RATE,
    Complications.COMPLICATION_TYPE_PULSE_OX,
    Complications.COMPLICATION_TYPE_ALTITUDE
] as Array<Number>;

function setting(index as Number) as Number {
    var value = Application.Storage.getValue(index) as Number?;
    return value == null ? DEFAULTS[index] : value;
}

function complicationOf(type as Number) as Complication? {
    try {
        return Complications.getComplication(new Complications.Id(type as Complications.Type));
    } catch (e instanceof Complications.ComplicationNotFoundException) {
        return null;
    }
}

class FacePlateApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new FaceView()];
    }

    // Shown by the watch as "Customize". There is no settings.xml, so the phone offers nothing.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var names = ["Top left", "Top right", "Bottom left", "Bottom right", "Accent"];
        var menu = new WatchUi.Menu2({:title => "FacePlate"});
        for (var i = 0; i < names.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(names[i], null, i, null));
        }
        return [menu, new SettingsDelegate()];
    }
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var index = item.getId() as Number;
        var menu = new WatchUi.Menu2({:title => item.getLabel()});
        if (index == ACCENT) {
            var names = ["Teal", "Ice blue", "Violet", "Pink", "Orange", "Amber"];
            for (var i = 0; i < names.size(); i++) {
                menu.addItem(new WatchUi.MenuItem(names[i], null, i, null));
            }
        } else {
            for (var i = 0; i < FIELDS.size(); i++) {
                var complication = complicationOf(FIELDS[i]);
                var label = complication == null ? null : complication.longLabel;
                if (label != null) {
                    menu.addItem(new WatchUi.MenuItem(label, null, FIELDS[i], null));
                }
            }
        }
        menu.setFocus(menu.findItemById(setting(index)));
        WatchUi.pushView(menu, new ChoiceDelegate(index), WatchUi.SLIDE_LEFT);
    }
}

class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    private var _index as Number;

    function initialize(index as Number) {
        Menu2InputDelegate.initialize();
        _index = index;
    }

    function onSelect(item as MenuItem) as Void {
        Application.Storage.setValue(_index, item.getId() as Number);
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
