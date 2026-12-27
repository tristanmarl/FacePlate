import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

const ACCENTS = [0x2FE0C8, 0x5CC4FF, 0xB79BFF, 0xFF7AC0, 0xFF8040, 0xFFB020] as Array<Number>;

// Settings: indexes 0 to 2 are the fields (top, left, bottom), 3 the accent, 4 the second hand,
// 5 the minute ring, 6 the hands (0 solid, 1 see-through).
const ACCENT = 3;
const SECOND_HAND = 4;
const RING = 5;
const HANDS = 6;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    0,
    0,
    Complications.COMPLICATION_TYPE_STEPS,
    0
] as Array<Number>;

// Everything a field can show. Only types whose value reads well without a unit label.
const FIELDS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT,
    Complications.COMPLICATION_TYPE_CALENDAR_EVENTS,
    Complications.COMPLICATION_TYPE_VO2MAX_RUN,
    Complications.COMPLICATION_TYPE_RESPIRATION_RATE,
    Complications.COMPLICATION_TYPE_PULSE_OX,
    Complications.COMPLICATION_TYPE_ALTITUDE,
    Complications.COMPLICATION_TYPE_BATTERY
] as Array<Number>;

// Menu names in the order of FIELDS. Fixed English, Garmin's longLabel follows the watch language.
const NAMES = [
    "Weather", "Sunrise / sunset", "Heart rate", "Calories", "Steps", "Body Battery",
    "Stress", "Intensity minutes", "Floors climbed", "Notifications", "Next event", "VO2 max",
    "Respiration", "Pulse Ox", "Altitude", "Battery"
] as Array<String>;

// Everything the minute ring can show: values up to a goal or up to 100.
const RINGS = [
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES
] as Array<Number>;

const RING_NAMES = [
    "Steps", "Body Battery", "Battery", "Stress", "Floors climbed", "Intensity minutes"
] as Array<String>;

function setting(index as Number) as Number {
    var value = Application.Storage.getValue(index) as Number?;
    return value == null ? DEFAULTS[index] : value;
}

// The type of a field. A low battery takes the top field, unless a field shows it already.
function shownField(index as Number) as Number {
    var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
    if (index == 0 && System.getSystemStats().battery.toNumber() < 20 && setting(1) != battery
            && setting(2) != battery) {
        return battery;
    }
    return setting(index);
}

function complicationOf(type as Number) as Complication? {
    try {
        return Complications.getComplication(new Complications.Id(type as Complications.Type));
    } catch (e instanceof Complications.ComplicationNotFoundException) {
        return null;
    }
}

// Centers of the three fields and the battery (the triangle), for drawing and for press and hold.
const SPOTS = [[227, 125], [90, 227], [227, 329], [227, 47]] as Array<Array<Number> >;
// How far the fields and the date have moved out of the way of the hands: top and bottom sideways, left and
// the date up or down.
var shifts as Array<Number> = [0, 0, 0, 0] as Array<Number>;

class PilotPlateApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new FaceView(), new FaceDelegate()];
    }

    // Shown by the watch as "Customize". There is no settings.xml, so the phone offers nothing.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        var names = ["Top", "Left", "Bottom", "Accent", "Second hand", "Minute ring", "Hands"];
        var menu = new WatchUi.Menu2({:title => "PilotPlate"});
        for (var i = 0; i < names.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(names[i], null, i, null));
        }
        return [menu, new SettingsDelegate()];
    }
}

// Press and hold on a field or the triangle opens Garmin's app for it.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var point = clickEvent.getCoordinates();
        var nearest = 1600;
        var spot = -1;
        for (var i = 0; i < SPOTS.size(); i++) {
            var x = point[0] - SPOTS[i][0] - (i % 2 == 0 ? shifts[i] : 0);
            var y = point[1] - SPOTS[i][1] - (i == 1 ? shifts[i] : 0);
            if (x * x + y * y < nearest) {
                nearest = x * x + y * y;
                spot = i;
            }
        }
        if (spot < 0) {
            return false;
        }
        return open(spot < 3 ? shownField(spot) : Complications.COMPLICATION_TYPE_BATTERY as Number);
    }

    private function open(type as Number) as Boolean {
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
        if (index == ACCENT || index == SECOND_HAND || index == HANDS) {
            var names = index == ACCENT
                ? ["Teal", "Ice blue", "Violet", "Pink", "Orange", "Amber"]
                : (index == HANDS ? ["Solid", "See-through"] : ["Sweeping", "Ticking", "Off"]);
            for (var i = 0; i < names.size(); i++) {
                menu.addItem(new WatchUi.MenuItem(names[i], null, i, null));
            }
        } else {
            var types = index == RING ? RINGS : FIELDS;
            var names = index == RING ? RING_NAMES : NAMES;
            for (var i = 0; i < types.size(); i++) {
                menu.addItem(new WatchUi.MenuItem(names[i], null, types[i], null));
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
