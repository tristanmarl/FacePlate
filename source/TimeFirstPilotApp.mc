import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// In the order of COLORS. Yellow is the Forerunner 970's band, orange the fenix 9's.
const ACCENTS = [
    0x5CC4FF, 0x78FFA2, 0xA6E22E, 0xE8F53C, 0xFF6A1F, 0xFF7AC0, 0xB79BFF, 0xB4C0CC
] as Array<Number>;
const COLORS = [
    "Blue", "Green", "Lime", "Yellow", "Orange", "Pink", "Violet", "Silver"
] as Array<String>;

// Settings: indexes 0 to 2 are the fields (top, left, bottom), 3 the accent, 4 the second hand,
// 5 the minute ring, 6 the hands (0 solid and the data makes way, 1 see-through, 2 solid over the data),
// 7 the icons (0 gray, 1 colored), 8 the dot for the next sunrise or sunset (0 off, 1 on).
// The numbers are stored on the watch, the menu has its own order.
const ACCENT = 3;
const SECOND_HAND = 4;
const RING = 5;
const HANDS = 6;
const ICONS = 7;
const SUN = 8;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_STEPS,
    0x5CC4FF,
    0,
    Complications.COMPLICATION_TYPE_STEPS,
    0,
    0,
    1
] as Array<Number>;

// Data that is not a complication: nothing, and the chance of rain, a number that Garmin does not use.
const EMPTY = Complications.COMPLICATION_TYPE_INVALID as Number;
const RAIN = 1000;

// Everything a field can show. Only types whose value reads well without a unit label.
const FIELDS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    RAIN,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_CALORIES,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_RECOVERY_TIME,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT,
    Complications.COMPLICATION_TYPE_CALENDAR_EVENTS,
    Complications.COMPLICATION_TYPE_ALTITUDE,
    Complications.COMPLICATION_TYPE_VO2MAX_RUN,
    Complications.COMPLICATION_TYPE_RESPIRATION_RATE,
    Complications.COMPLICATION_TYPE_PULSE_OX,
    EMPTY
] as Array<Number>;

// Menu names in the order of FIELDS. Fixed English, Garmin's longLabel follows the watch language.
const NAMES = [
    "Weather", "Chance of rain", "Sunrise / sunset", "Heart rate", "Steps", "Active calories",
    "Body Battery", "Stress", "Recovery time", "Intensity minutes", "Weekly run distance",
    "Floors climbed", "Battery", "Notifications", "Next event", "Altitude", "VO2 max", "Respiration",
    "Pulse Ox", "None"
] as Array<String>;

// Everything the minute ring can show: values up to a goal or up to 100.
const RINGS = [
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    EMPTY
] as Array<Number>;

const RING_NAMES = [
    "Steps", "Body Battery", "Stress", "Intensity minutes", "Floors climbed", "Battery", "None"
] as Array<String>;

// What a setting offers, names and stored values in the same order.
function choiceNames(index as Number) as Array<String> {
    switch (index) {
        case ACCENT:
            return COLORS;
        case SECOND_HAND:
            return ["Sweeping", "Ticking", "Off"] as Array<String>;
        case RING:
            return RING_NAMES;
        case HANDS:
            return ["Moves aside", "Visible", "Covered"] as Array<String>;
        case ICONS:
            return ["Gray", "Colored"] as Array<String>;
        case SUN:
            return ["On", "Off"] as Array<String>;
    }
    return NAMES;
}

function choiceValues(index as Number) as Array<Number> {
    switch (index) {
        case ACCENT:
            return ACCENTS;
        case SECOND_HAND:
        case HANDS:
            return [0, 1, 2] as Array<Number>;
        case RING:
            return RINGS;
        case ICONS:
            return [0, 1] as Array<Number>;
        case SUN:
            return [1, 0] as Array<Number>;
    }
    return FIELDS;
}

// The current choice, for the menu.
function choiceName(index as Number) as String {
    return choiceNames(index)[choiceValues(index).indexOf(setting(index))];
}

// A look being tried out in the preview, not stored yet.
var triedIndex as Number = -1;
var triedValue as Number = 0;

// A stored value that is not offered any more counts as not set, so a choice can be removed.
function setting(index as Number) as Number {
    if (index == triedIndex) {
        return triedValue;
    }
    var value = Application.Storage.getValue(index) as Number?;
    return value == null || choiceValues(index).indexOf(value) < 0 ? DEFAULTS[index] : value;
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

class TimeFirstPilotApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new FaceView(), new FaceDelegate()];
    }

    // Shown by the watch as "Customize". There is no settings.xml, so the phone offers nothing.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        // Looks first, then the data, then the hands.
        var names = ["Color", "Icons", "Top field", "Left field", "Bottom field", "Minute ring", "Sun dot",
            "Second hand", "Data under hands"];
        var indexes = [ACCENT, ICONS, 0, 1, 2, RING, SUN, SECOND_HAND, HANDS];
        var menu = new WatchUi.Menu2({:title => "TimeFirst Pilot"});
        for (var i = 0; i < names.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(names[i], choiceName(indexes[i]), indexes[i], null));
        }
        return [menu, new SettingsDelegate()];
    }
}

// Where a tap was, in the coordinates of the face.
function pointOf(event as ClickEvent) as Array<Number> {
    var tap = event.getCoordinates();
    return [toFace(tap[0]), toFace(tap[1])] as Array<Number>;
}

// Press and hold on a field, the triangle or the date opens Garmin's app for it.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var point = pointOf(clickEvent);
        // The date at 3.
        if ((point[0] - 364).abs() < 60 && (point[1] - 227 - shifts[3]).abs() < 30) {
            return open(Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number);
        }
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
        if (type == EMPTY) {
            return false;
        }
        if (type == RAIN) {
            type = Complications.COMPLICATION_TYPE_CURRENT_WEATHER as Number;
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
        if (index > 2 && index != RING && index != SUN) {
            // A look: tried out on the face itself. Not the sun, the name in the preview may cover it.
            var view = new PreviewView(index);
            WatchUi.pushView(view, new PreviewDelegate(view, item), WatchUi.SLIDE_LEFT);
            return;
        }
        var names = choiceNames(index);
        var values = choiceValues(index);
        var menu = new WatchUi.Menu2({:title => item.getLabel()});
        for (var i = 0; i < names.size(); i++) {
            menu.addItem(new WatchUi.MenuItem(names[i], null, values[i], null));
        }
        menu.setFocus(menu.findItemById(setting(index)));
        WatchUi.pushView(menu, new ChoiceDelegate(item), WatchUi.SLIDE_LEFT);
    }
}

// Stores the choice, shows it in the menu before and goes back there.
function choose(item as MenuItem, value as Number) as Void {
    var index = item.getId() as Number;
    Application.Storage.setValue(index, value);
    item.setSubLabel(choiceName(index));
    WatchUi.popView(WatchUi.SLIDE_RIGHT);
}

class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    // The setting in the menu before.
    private var _setting as MenuItem;

    function initialize(setting as MenuItem) {
        Menu2InputDelegate.initialize();
        _setting = setting;
    }

    function onSelect(item as MenuItem) as Void {
        choose(_setting, item.getId() as Number);
    }
}

// The face with the look that is being tried out and its name. A watch face cannot be pushed itself,
// so a plain view draws it.
class PreviewView extends WatchUi.View {
    private var _face as FaceView;

    function initialize(index as Number) {
        View.initialize();
        _face = new FaceView();
        triedValue = setting(index);
        triedIndex = index;
    }

    function onShow() as Void {
        _face.onShow();
    }

    function onHide() as Void {
        _face.onHide();
        triedIndex = -1;
    }

    function onUpdate(screen as Dc) as Void {
        _face.onUpdate(screen);
        var dc = canvas(screen);
        // At the bottom, so that the icons stay visible. Only lines, fills may be see-through (setFill).
        dc.setPenWidth(40);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(111, 399, 343, 399);
        dc.setPenWidth(2);
        dc.setColor(0x7A8792, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(103, 377, 248, 44, 22);
        dc.setPenWidth(3);
        dc.setColor(0xEEF1F3, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(113, 403, 120, 395);
        dc.drawLine(120, 395, 127, 403);
        dc.drawLine(327, 395, 334, 403);
        dc.drawLine(334, 403, 341, 395);
        dc.drawText(227, 399, Graphics.FONT_XTINY, choiceName(triedIndex),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

// Up and down, a swipe or the arrows try the next one, START or a tap elsewhere keeps it,
// BACK leaves everything as it was.
class PreviewDelegate extends WatchUi.BehaviorDelegate {
    private var _view as PreviewView;
    private var _setting as MenuItem;

    function initialize(view as PreviewView, setting as MenuItem) {
        BehaviorDelegate.initialize();
        _view = view;
        _setting = setting;
    }

    function onNextPage() as Boolean {
        return move(1);
    }

    function onPreviousPage() as Boolean {
        return move(-1);
    }

    // Not onSelect(), that does not tell where a tap was: the arrows beside the name work as buttons.
    function onTap(clickEvent as ClickEvent) as Boolean {
        var point = pointOf(clickEvent);
        if (point[1] > 360 && (point[0] - 227).abs() > 40) {
            return move(point[0] < 227 ? -1 : 1);
        }
        return keep();
    }

    function onKey(keyEvent as KeyEvent) as Boolean {
        return keyEvent.getKey() == WatchUi.KEY_ENTER && keep();
    }

    private function keep() as Boolean {
        choose(_setting, triedValue);
        return true;
    }

    private function move(step as Number) as Boolean {
        var values = choiceValues(triedIndex);
        triedValue = values[(values.indexOf(triedValue) + step + values.size()) % values.size()];
        _view.onShow();
        WatchUi.requestUpdate();
        return true;
    }
}
