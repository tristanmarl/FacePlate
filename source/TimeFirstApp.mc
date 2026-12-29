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
// The lighter shade that each accent reaches at the full end of an arc.
const ARC_TIPS = [
    0xA6F0FF, 0xD6FF9E, 0xF0F46A, 0xF6FF8C, 0xFFC23C, 0xFFBE96, 0x8CC8FF, 0xF2F6F9
] as Array<Number>;
const COLORS = [
    "Blue", "Green", "Lime", "Yellow", "Orange", "Pink", "Violet", "Silver"
] as Array<String>;

// Settings: indexes 0 to 3 are the fields (top left, top right, bottom left, bottom right), 4 the accent,
// 5 the digits in always-on (0 filled, 1 outlined), 6 the top arc, 7 the bottom arc, 8 the icons
// (0 gray, 1 colored). The numbers are stored on the watch, the menu has its own order.
const ACCENT = 4;
const ALWAYS_ON = 5;
const TOP_ARC = 6;
const BOTTOM_ARC = 7;
const ICONS = 8;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    0xE8F53C,
    0,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_STEPS,
    1
] as Array<Number>;

// Data that is not a complication: nothing, and the chance of rain, a number that Garmin does not use.
const EMPTY = Complications.COMPLICATION_TYPE_INVALID as Number;
const RAIN = 1000;

// Everything a field can show: outside, body, activity, the rest. Only types whose value reads
// well without a unit label.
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

// Everything an arc can show: values up to 100, up to a goal, and the day from sunrise to sunset.
const ARCS = [
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_SUNRISE,
    EMPTY
] as Array<Number>;

const ARC_NAMES = [
    "Steps", "Body Battery", "Stress", "Intensity minutes", "Floors climbed", "Battery", "Daylight",
    "None"
] as Array<String>;

// What a setting offers, names and stored values in the same order.
function choiceNames(index as Number) as Array<String> {
    if (index == ACCENT) {
        return COLORS;
    }
    if (index == ALWAYS_ON) {
        return ["Filled", "Outlined"] as Array<String>;
    }
    if (index == ICONS) {
        return ["Gray", "Colored"] as Array<String>;
    }
    return index < 4 ? NAMES : ARC_NAMES;
}

function choiceValues(index as Number) as Array<Number> {
    if (index == ACCENT) {
        return ACCENTS;
    }
    if (index == ALWAYS_ON || index == ICONS) {
        return [0, 1] as Array<Number>;
    }
    return index < 4 ? FIELDS : ARCS;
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

// What the top arc shows: a low battery, unless the bottom arc or a field shows it already.
function topArc() as Number {
    var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
    if (System.getSystemStats().battery.toNumber() >= 20 || setting(BOTTOM_ARC) == battery) {
        return setting(TOP_ARC);
    }
    for (var i = 0; i < 4; i++) {
        if (setting(i) == battery) {
            return setting(TOP_ARC);
        }
    }
    return battery;
}

function complicationOf(type as Number) as Complication? {
    try {
        return Complications.getComplication(new Complications.Id(type as Complications.Type));
    } catch (e instanceof Complications.ComplicationNotFoundException) {
        return null;
    }
}

class TimeFirstApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new FaceView(), new FaceDelegate()];
    }

    // Shown by the watch as "Customize". There is no settings.xml, so the phone offers nothing.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        // Looks first, then the face from top to bottom.
        var names = ["Color", "Icons", "Top arc", "Top left field", "Top right field", "Bottom left field",
            "Bottom right field", "Bottom arc", "Always-on digits"];
        var indexes = [ACCENT, ICONS, TOP_ARC, 0, 1, 2, 3, BOTTOM_ARC, ALWAYS_ON];
        var menu = new WatchUi.Menu2({:title => "TimeFirst"});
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

// Press and hold on a field, an arc or the date opens Garmin's app for it.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var point = pointOf(clickEvent);
        var y = point[1];
        // The rows follow the positions in FaceView.onUpdate(): top arc, date, fields, bottom arc. The date and the
        // upper fields reach into the time, which has no app: their own rows are too low for a finger.
        var index = TOP_ARC;
        if (y > 395) {
            index = BOTTOM_ARC;
        } else if (y >= 230) {
            index = (y < 345 ? 0 : 2) + (point[0] < 227 ? 0 : 1);
        } else if (y > 190) {
            return false;
        } else if (y > 85) {
            return open(Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number);
        }
        return open(index == TOP_ARC ? topArc() : setting(index));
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
        if (index == ACCENT || index == ALWAYS_ON || index == ICONS) {
            // A look: tried out on the face itself.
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
        if (triedIndex == ALWAYS_ON) {
            _face.onEnterSleep();
        }
    }

    function onHide() as Void {
        triedIndex = -1;
    }

    function onUpdate(screen as Dc) as Void {
        _face.onUpdate(screen);
        var dc = canvas(screen);
        // At the bottom, so that the icons stay visible.
        dc.setPenWidth(40);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(111, 403, 343, 403);
        dc.setPenWidth(2);
        dc.setColor(0x7A8792, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(103, 381, 248, 44, 22);
        dc.setPenWidth(3);
        dc.setColor(0xEEF1F3, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(113, 407, 120, 399);
        dc.drawLine(120, 399, 127, 407);
        dc.drawLine(327, 399, 334, 407);
        dc.drawLine(334, 407, 341, 399);
        dc.drawText(227, 403, Graphics.FONT_XTINY, choiceName(triedIndex),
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
