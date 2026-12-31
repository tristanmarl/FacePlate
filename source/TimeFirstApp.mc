import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The lighter shade that each accent reaches at the full end of an arc.
const ARC_TIPS = [
    0xA6F0FF, 0xD6FF9E, 0xF0F46A, 0xF6FF8C, 0xFFC23C, 0xFFBE96, 0x8CC8FF, 0xF2F6F9
] as Array<Number>;

// Settings: indexes 0 to 3 are the fields (top left, top right, bottom left, bottom right), 4 the accent,
// 5 the digits in always-on (0 filled, 1 outlined), 6 the top arc, 7 the bottom arc, 8 the icons
// (0 gray, 1 colored), 9 the date (0 English, 1 the watch's language), 10 the seconds (0 off, 1 on),
// 11 the light of always-on (0 normal, 1 bright), 12 the second time zone (1 UTC, from 2 a city, see ZONES),
// 13 the color of always-on (0 lume, 1 as awake).
// The numbers are stored on the watch, the menu has its own order.
const ACCENT = 4;
const ALWAYS_ON = 5;
const TOP_ARC = 6;
const BOTTOM_ARC = 7;
const ICONS = 8;
const DATE = 9;
const SECONDS = 10;
const BRIGHTNESS = 11;
const ZONE = 12;
const AOD_COLOR = 13;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    0xE8F53C,
    0,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_STEPS,
    1,
    0,
    1,
    0,
    1,
    0
] as Array<Number>;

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
    SLEEP_SCORE,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_RECOVERY_TIME,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_WEEKLY_RUN_DISTANCE,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT,
    Complications.COMPLICATION_TYPE_CALENDAR_EVENTS,
    WEEK,
    ZONE_TIME,
    Complications.COMPLICATION_TYPE_ALTITUDE,
    Complications.COMPLICATION_TYPE_VO2MAX_RUN,
    Complications.COMPLICATION_TYPE_RESPIRATION_RATE,
    Complications.COMPLICATION_TYPE_PULSE_OX,
    EMPTY
] as Array<Number>;

// Menu names in the order of FIELDS. Fixed English, Garmin's longLabel follows the watch language.
const NAMES = [
    "Weather", "Chance of rain", "Sunrise / sunset", "Heart rate", "Steps", "Active calories",
    "Body Battery", "Sleep score", "Stress", "Recovery time", "Intensity minutes", "Weekly run distance",
    "Floors climbed", "Battery", "Notifications", "Next event", "Week number", "Second time zone", "Altitude",
    "VO2 max", "Respiration", "Pulse Ox", "None"
] as Array<String>;

// Everything an arc can show: values up to 100, up to a goal, and the day from sunrise to sunset.
const ARCS = [
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    SLEEP_SCORE,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_SUNRISE,
    EMPTY
] as Array<Number>;

const ARC_NAMES = [
    "Steps", "Body Battery", "Sleep score", "Stress", "Intensity minutes", "Floors climbed", "Battery",
    "Daylight", "None"
] as Array<String>;

// What a setting offers, names and stored values in the same order.
function choiceNames(index as Number) as Array<String> {
    if (index == ACCENT) {
        return COLORS;
    }
    if (index == ALWAYS_ON) {
        return ["Filled", "Outlined", "All data"] as Array<String>;
    }
    if (index == AOD_COLOR) {
        return ["Lume", "As awake"] as Array<String>;
    }
    if (index == BRIGHTNESS) {
        return ["Normal", "Bright"] as Array<String>;
    }
    if (index == ICONS) {
        return ["Gray", "Colored"] as Array<String>;
    }
    if (index == DATE) {
        return ["English", "As on watch"] as Array<String>;
    }
    if (index == ZONE) {
        return ZONE_NAMES;
    }
    if (index == SECONDS) {
        return ["On", "Off"] as Array<String>;
    }
    return index < 4 ? NAMES : ARC_NAMES;
}

function choiceValues(index as Number) as Array<Number> {
    if (index == ACCENT) {
        return ACCENTS;
    }
    if (index == ALWAYS_ON) {
        return [0, 1, 2] as Array<Number>;
    }
    if (index == ICONS || index == DATE || index == BRIGHTNESS || index == AOD_COLOR) {
        return [0, 1] as Array<Number>;
    }
    if (index == ZONE) {
        return ZONES;
    }
    if (index == SECONDS) {
        return [1, 0] as Array<Number>;
    }
    return index < 4 ? FIELDS : ARCS;
}

// Tried out on the face itself, everything else is chosen from a list.
function isLook(index as Number) as Boolean {
    return index > 3 && index != TOP_ARC && index != BOTTOM_ARC && index != ZONE;
}

// The middle of the name in the preview, low enough to leave the icons visible.
const PREVIEW_Y = 403;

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

class TimeFirstApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        return [new FaceView(), new FaceDelegate()];
    }

    // Shown by the watch as "Customize". There is no settings.xml, so the phone offers nothing.
    function getSettingsView() as [Views] or [Views, InputDelegates] or Null {
        // Looks first, then the data from top to bottom, then what is rarely changed.
        var names = ["Color", "Icons", "Top arc", "Top left field", "Top right field", "Bottom left field",
            "Bottom right field", "Bottom arc", "Second time zone", "Seconds", "Always-on",
            "Always-on color", "Always-on brightness", "Date language"] as Array<String>;
        var indexes = [ACCENT, ICONS, TOP_ARC, 0, 1, 2, 3, BOTTOM_ARC, ZONE, SECONDS, ALWAYS_ON, AOD_COLOR,
            BRIGHTNESS, DATE] as Array<Number>;
        if (MIP) {
            // It has no dim face.
            names.remove("Always-on");
            indexes.remove(ALWAYS_ON);
            names.remove("Always-on color");
            indexes.remove(AOD_COLOR);
            names.remove("Always-on brightness");
            indexes.remove(BRIGHTNESS);
        }
        return [settingsMenu("TimeFirst", names, indexes), new SettingsDelegate()];
    }
}

// Press and hold on a field, an arc or the date opens Garmin's app for it.
class FaceDelegate extends WatchUi.WatchFaceDelegate {
    function initialize() {
        WatchFaceDelegate.initialize();
    }

    function onPress(clickEvent as ClickEvent) as Boolean {
        var point = pointOf(clickEvent);
        return openApp(typeAt(point[0], point[1]));
    }

    // What is shown there, EMPTY where there is nothing to open.
    function typeAt(x as Number, y as Number) as Number {
        // The rows follow the positions in FaceView.onUpdate(): top arc, date, fields, bottom arc. The date and the
        // upper fields reach into the time, which has no app: their own rows are too low for a finger.
        var index = TOP_ARC;
        if (y > 395) {
            index = BOTTOM_ARC;
        } else if (y >= 230) {
            index = (y < 345 ? 0 : 2) + (x < 227 ? 0 : 1);
        } else if (y > 190) {
            return EMPTY;
        } else if (y > 85) {
            return Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number;
        }
        return index == TOP_ARC ? topArc() : setting(index);
    }
}
