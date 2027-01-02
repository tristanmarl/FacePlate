import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The lighter shade that each accent reaches at the full end of an arc.
const ARC_TIPS = [
    0xA6F0FF, 0xD6FF9E, 0xF0F46A, 0xF6FF8C, 0xFFC23C, 0xFFBE96, 0x8CC8FF, 0xF2F6F9
] as Array<Number>;

// Settings: indexes 0 to 3 are the fields (two rows, from left to right), 4 the accent,
// 5 always-on (0 time and date, 2 all data; 1 was outlined digits until 1.8.0 and must not be used again),
// 6 the top arc, 7 the bottom arc, 8 the icons (0 gray, 1 colored), 9 the date (0 English, 1 the watch's language),
// 10 the seconds (0 off, 1 on), 11 the light of always-on (0 normal, 1 bright), 12 the second time zone (1 UTC,
// from 2 a city, see ZONES), 13 the color of always-on (0 green, 1 as awake), 14 the small battery (0 off, 1 on),
// 15 the notification bell (0 off, 1 on).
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
// 13 was the color of always-on up to 1.11.0, never use it again.
const BATTERY = 14;
const NOTIFY_BELL = 15;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_SUNRISE,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_CALORIES,
    0xE8F53C,
    0,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    Complications.COMPLICATION_TYPE_STEPS,
    1,
    0,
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
    UV,
    WIND,
    HIGH_LOW,
    Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE,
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
    Complications.COMPLICATION_TYPE_WEEKLY_BIKE_DISTANCE,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    BATTERY_DAYS,
    Complications.COMPLICATION_TYPE_SOLAR_INPUT,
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
    "Weather", "Chance of rain", "UV index", "Wind", "High / low", "Air pressure", "Sunrise / sunset",
    "Heart rate", "Steps", "Active calories",
    "Body Battery", "Sleep score", "Stress", "Recovery time", "Intensity minutes", "Weekly run distance",
    "Weekly bike distance",
    "Floors climbed", "Battery", "Battery days", "Solar", "Notifications", "Next event", "Week number",
    "Second time zone", "Altitude",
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
    Complications.COMPLICATION_TYPE_SOLAR_INPUT,
    Complications.COMPLICATION_TYPE_SUNRISE,
    EMPTY
] as Array<Number>;

const ARC_NAMES = [
    "Steps", "Body Battery", "Sleep score", "Stress", "Intensity minutes", "Floors climbed", "Battery", "Solar",
    "Daylight", "None"
] as Array<String>;

// What a setting offers, names and stored values in the same order.
function choiceNames(index as Number) as Array<String> {
    if (index == ACCENT) {
        return COLORS;
    }
    if (index == ALWAYS_ON) {
        return ["Time & date", "All data"] as Array<String>;
    }
    if (index == BRIGHTNESS) {
        return ["Normal", "Bright"] as Array<String>;
    }
    if (index == DATE) {
        return ["English", "As on watch"] as Array<String>;
    }
    if (index == ZONE) {
        return ZONE_NAMES;
    }
    if (index == ICONS || index == SECONDS || index == BATTERY || index == NOTIFY_BELL) {
        return ["On", "Off"] as Array<String>;
    }
    return index < 4 ? NAMES : ARC_NAMES;
}

function choiceValues(index as Number) as Array<Number> {
    if (index == ACCENT) {
        return ACCENTS;
    }
    if (index == ALWAYS_ON) {
        return [0, 2] as Array<Number>;
    }
    if (index == DATE || index == BRIGHTNESS) {
        return [0, 1] as Array<Number>;
    }
    if (index == ZONE) {
        return ZONES;
    }
    if (index == ICONS || index == SECONDS || index == BATTERY || index == NOTIFY_BELL) {
        return [1, 0] as Array<Number>;
    }
    return index < 4 ? FIELDS : ARCS;
}

// Tried out on the face itself, everything else is chosen from a list.
function isLook(index as Number) as Boolean {
    return index == ACCENT || index == ALWAYS_ON || index == BRIGHTNESS || index == DATE;
}

// On or off, right in the menu.
function isSwitch(index as Number) as Boolean {
    return index == ICONS || index == SECONDS || index == BATTERY || index == NOTIFY_BELL;
}

// Whether a choice asks for the city of the second time zone too.
function needsZone(index as Number, value as Number) as Boolean {
    return index < 4 && value == ZONE_TIME;
}

// The data from top to bottom.
function dataMenu() as Menu2 {
    return settingsMenu("Data",
        ["Top arc", "Field 1", "Field 2", "Field 3", "Field 4", "Bottom arc", "Small battery",
            "Notification bell"] as Array<String>,
        [TOP_ARC, 0, 1, 2, 3, BOTTOM_ARC, BATTERY, NOTIFY_BELL] as Array<Number>);
}

function alwaysOnMenu() as Menu2 {
    return settingsMenu("Always-on", ["Show", "Brightness"] as Array<String>,
        [ALWAYS_ON, BRIGHTNESS] as Array<Number>);
}

// The middle of the name in the preview: it covers the lower fields and nothing else.
const PREVIEW_Y = 385;

// Where each field is drawn: the middle of its icon and the baseline, null for an empty one. A field alone in its row
// is at x 227, icon and value are centered there as one. A row alone sits between time and steps.
function fieldPlaces(types as Array<Number>) as Array<Array<Number>?> {
    var places = [null, null, null, null] as Array<Array<Number>?>;
    var both = (types[0] != EMPTY || types[1] != EMPTY) && (types[2] != EMPTY || types[3] != EMPTY);
    for (var i = 0; i < 4; i++) {
        if (types[i] == EMPTY) {
            continue;
        }
        var lower = both && i >= 2;
        var x = i % 2 == 0 ? (lower ? 122 : 104) : (lower ? 332 : 350);
        var alone = types[i % 2 == 0 ? i + 1 : i - 1] == EMPTY;
        places[i] = [alone ? 227 : x, both ? (lower ? 393 : 344) : 360] as Array<Number>;
    }
    return places;
}

// The field at a point of the field area, -1 for none. The area is split only between what is there.
function fieldAt(types as Array<Number>, x as Number, y as Number) as Number {
    var places = fieldPlaces(types);
    for (var i = 0; i < 4; i++) {
        var place = places[i];
        if (place == null || place[1] == 344 && y >= 354 || place[1] == 393 && y < 354
                || place[0] != 227 && (x < 227) != (i % 2 == 0)) {
            continue;
        }
        return i;
    }
    return -1;
}

// What the top arc shows: a low battery, if neither the small battery nor the bottom arc nor a field shows it.
function topArcFor(level as Number) as Number {
    var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
    if (level >= 20 || setting(BATTERY) == 1 || setting(BOTTOM_ARC) == battery) {
        return setting(TOP_ARC);
    }
    for (var i = 0; i < 4; i++) {
        if (setting(i) == battery || setting(i) == BATTERY_DAYS) {
            return setting(TOP_ARC);
        }
    }
    return battery;
}

function topArc() as Number {
    return topArcFor(System.getSystemStats().battery.toNumber());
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
        var menu = settingsMenu("TimeFirst",
            ["Color", "Data", "Always-on", "Colored icons", "Seconds", "Date language"] as Array<String>,
            [ACCENT, DATA_MENU, ALWAYS_ON_MENU, ICONS, SECONDS, DATE] as Array<Number>);
        return [menu, new SettingsDelegate(menu)];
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
        if (y > 400) {
            return setting(BOTTOM_ARC);
        }
        if (y >= 230) {
            var field = fieldAt([setting(0), setting(1), setting(2), setting(3)] as Array<Number>, x, y);
            return field < 0 ? EMPTY : setting(field);
        }
        if (y > 190) {
            return EMPTY;
        }
        return y > 60 ? Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number : topArc();
    }
}
