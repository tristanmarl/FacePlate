import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.WatchUi;

const ACCENTS = [0x2FE0C8, 0x5CC4FF, 0xB79BFF, 0xFF7AC0, 0xFF8040, 0xFFB020] as Array<Number>;

// Settings: indexes 0 to 3 are the fields (top left, top right, bottom left, bottom right), 4 the accent,
// 5 the digits in always-on (0 filled, 1 outlined).
const ACCENT = 4;
const ALWAYS_ON = 5;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    0,
    0
] as Array<Number>;

// Everything a field can show. Only types whose value reads well without a unit label.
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

// Menu names in the order of FIELDS. Fixed English, Garmin's longLabel follows the watch language.
const NAMES = [
    "Weather", "Sunrise / sunset", "Heart rate", "Calories", "Body Battery", "Stress",
    "Intensity minutes", "Floors climbed", "Notifications", "Next event", "VO2 max",
    "Respiration", "Pulse Ox", "Altitude"
] as Array<String>;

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
        return [new FaceView(), new FaceDelegate()];
    }

    // Shown by the watch as "Customize". There is no settings.xml, so the phone offers nothing.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var names = ["Top left", "Top right", "Bottom left", "Bottom right", "Accent", "Always-on"];
        var menu = new WatchUi.Menu2({:title => "FacePlate"});
        for (var i = 0; i < names.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(names[i], null, i, null));
        }
        return [menu, new SettingsDelegate()];
    }
}

// Press and hold on a field, the battery or the steps opens Garmin's app for it.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var point = clickEvent.getCoordinates();
        var y = point[1];
        // The rows follow the positions in FaceView.onUpdate(): battery, date and time, fields, steps.
        var type = Complications.COMPLICATION_TYPE_BATTERY as Number;
        if (y > 362) {
            type = Complications.COMPLICATION_TYPE_STEPS as Number;
        } else if (y >= 272) {
            type = setting((y < 317 ? 0 : 2) + (point[0] < 227 ? 0 : 1));
        } else if (y > 72) {
            return false;
        }
        try {
            Complications.exitTo(new Complications.Id(type as Complications.Type));
        } catch (e instanceof Lang.Exception) {
            // Not every type has an app.
            return false;
        }
        return true;
    }
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item as MenuItem) as Void {
        var index = item.getId() as Number;
        var menu = new WatchUi.Menu2({:title => item.getLabel()});
        if (index >= ACCENT) {
            var names = index == ACCENT
                ? ["Teal", "Ice blue", "Violet", "Pink", "Orange", "Amber"]
                : ["Filled", "Outlined"];
            for (var i = 0; i < names.size(); i++) {
                menu.addItem(new WatchUi.MenuItem(names[i], null, i, null));
            }
        } else {
            for (var i = 0; i < FIELDS.size(); i++) {
                menu.addItem(new WatchUi.MenuItem(NAMES[i], null, FIELDS[i], null));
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
