import Toybox.Application;
import Toybox.Complications;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Settings: indexes 0 to 2 are the fields (top, left, bottom), 3 the accent, 4 the second hand,
// 5 the minute ring, 6 the hands (0 solid and the data makes way, 1 see-through, 2 solid over the data),
// 7 the icons (0 gray, 1 colored), 8 the dot for the next sunrise or sunset (0 off, 1 on),
// 9 the weekday (0 English, 1 the watch's language), 10 the triangle, 11 always-on
// (0 the hands, 1 the whole dial), 12 its light (0 normal, 1 bright), 13 the second time zone (1 UTC, from 2 a city,
// see ZONES), 14 its marker on the dial (0 off, 1 on), 15 the color of
// always-on (0 green, 1 as awake), 16 notification color on the triangle (0 off, 1 on).
// The numbers are stored on the watch, the menu has its own order.
const ACCENT = 3;
const SECOND_HAND = 4;
const RING = 5;
const HANDS = 6;
const ICONS = 7;
const SUN = 8;
const DATE = 9;
const TRIANGLE = 10;
const ALWAYS_ON = 11;
const BRIGHTNESS = 12;
const ZONE = 13;
const ZONE_MARKER = 14;
const AOD_COLOR = 15;
const NOTIFY_COLOR = 16;
const DEFAULTS = [
    Complications.COMPLICATION_TYPE_CURRENT_WEATHER,
    Complications.COMPLICATION_TYPE_HEART_RATE,
    Complications.COMPLICATION_TYPE_STEPS,
    0x5CC4FF,
    0,
    Complications.COMPLICATION_TYPE_STEPS,
    0,
    0,
    1,
    0,
    Complications.COMPLICATION_TYPE_BATTERY,
    0,
    0,
    1,
    0,
    0,
    0
] as Array<Number>;

// Everything a field can show. Only types whose value reads well without a unit label.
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
    TIME,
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
    "Digital time", "Second time zone",
    "Altitude", "VO2 max", "Respiration", "Pulse Ox", "None"
] as Array<String>;

// Everything the minute ring and the triangle can show: values up to a goal or up to 100.
const RINGS = [
    Complications.COMPLICATION_TYPE_STEPS,
    Complications.COMPLICATION_TYPE_BODY_BATTERY,
    SLEEP_SCORE,
    Complications.COMPLICATION_TYPE_STRESS,
    Complications.COMPLICATION_TYPE_INTENSITY_MINUTES,
    Complications.COMPLICATION_TYPE_FLOORS_CLIMBED,
    Complications.COMPLICATION_TYPE_BATTERY,
    Complications.COMPLICATION_TYPE_SOLAR_INPUT,
    EMPTY
] as Array<Number>;

const RING_NAMES = [
    "Steps", "Body Battery", "Sleep score", "Stress", "Intensity minutes", "Floors climbed", "Battery", "Solar", "None"
] as Array<String>;

// What a setting offers, names and stored values in the same order.
function choiceNames(index as Number) as Array<String> {
    switch (index) {
        case ACCENT:
            return COLORS;
        case SECOND_HAND:
            return ["Sweeping", "Ticking", "Off"] as Array<String>;
        case RING:
        case TRIANGLE:
            return RING_NAMES;
        case HANDS:
            return ["Moves aside", "Visible", "Covered"] as Array<String>;
        case ALWAYS_ON:
            return ["Hands", "Whole dial"] as Array<String>;
        case AOD_COLOR:
            return ["Green", "As awake"] as Array<String>;
        case BRIGHTNESS:
            return ["Normal", "Bright"] as Array<String>;
        case ICONS:
        case SUN:
        case ZONE_MARKER:
        case NOTIFY_COLOR:
            return ["On", "Off"] as Array<String>;
        case DATE:
            return ["English", "As on watch"] as Array<String>;
        case ZONE:
            return ZONE_NAMES;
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
        case TRIANGLE:
            return RINGS;
        case DATE:
        case ALWAYS_ON:
        case BRIGHTNESS:
        case AOD_COLOR:
            return [0, 1] as Array<Number>;
        case ICONS:
        case SUN:
        case ZONE_MARKER:
        case NOTIFY_COLOR:
            return [1, 0] as Array<Number>;
        case ZONE:
            return ZONES;
    }
    return FIELDS;
}

// Tried out on the face itself.
function isLook(index as Number) as Boolean {
    return index == ACCENT || index == SECOND_HAND || index == HANDS || index == ALWAYS_ON || index == AOD_COLOR
        || index == BRIGHTNESS || index == DATE;
}

// On or off, right in the menu.
function isSwitch(index as Number) as Boolean {
    return index == ICONS || index == SUN || index == NOTIFY_COLOR;
}

// Whether a choice asks for the city of the second time zone too.
function needsZone(index as Number, value as Number) as Boolean {
    return index < 3 && value == ZONE_TIME || index == ZONE_MARKER && value == 1;
}

// The data as on the face, from the triangle down, then what is on the dial.
function dataMenu() as Menu2 {
    return settingsMenu("Data",
        ["Triangle", "Notification color", "Top", "Left", "Bottom", "Minute ring", "Sun dot",
            "Time zone marker"] as Array<String>,
        [TRIANGLE, NOTIFY_COLOR, 0, 1, 2, RING, SUN, ZONE_MARKER] as Array<Number>);
}

function alwaysOnMenu() as Menu2 {
    return settingsMenu("Always-on", ["Show", "Color", "Brightness"] as Array<String>,
        [ALWAYS_ON, AOD_COLOR, BRIGHTNESS] as Array<Number>);
}

// The middle of the name in the preview, low enough to leave the icons visible.
const PREVIEW_Y = 399;

// The type of a field. A low battery takes the top field, unless a field shows it already.
function shownFieldFor(index as Number, level as Number) as Number {
    var battery = Complications.COMPLICATION_TYPE_BATTERY as Number;
    if (index == 0 && level < 20 && setting(1) != battery && setting(2) != battery
            && setting(1) != BATTERY_DAYS && setting(2) != BATTERY_DAYS) {
        return battery;
    }
    return setting(index);
}

function shownField(index as Number) as Number {
    return shownFieldFor(index, System.getSystemStats().battery.toNumber());
}

// The minute mark, 0 to 59, where the hour hand would be that many seconds after 00:00: one step every 12 minutes.
function zoneMark(seconds as Number) as Number {
    return seconds % 43200 / 720;
}

// Centers of the three fields and the triangle, for drawing and for press and hold.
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
        var menu = settingsMenu("TimeFirst Pilot",
            ["Color", "Data", "Always-on", "Second hand", "Data under hands", "Colored icons",
                "Date language"] as Array<String>,
            [ACCENT, DATA_MENU, ALWAYS_ON_MENU, SECOND_HAND, HANDS, ICONS, DATE] as Array<Number>);
        return [menu, new SettingsDelegate(menu)];
    }
}

// Press and hold on a field, the triangle or the date opens Garmin's app for it.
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
        // The date at 3.
        if ((x - 364).abs() < 60 && (y - 227 - shifts[3]).abs() < 30) {
            return Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number;
        }
        var nearest = 1600;
        var spot = -1;
        for (var i = 0; i < SPOTS.size(); i++) {
            var dx = x - SPOTS[i][0] - (i % 2 == 0 ? shifts[i] : 0);
            var dy = y - SPOTS[i][1] - (i == 1 ? shifts[i] : 0);
            if (dx * dx + dy * dy < nearest) {
                nearest = dx * dx + dy * dy;
                spot = i;
            }
        }
        if (spot < 0) {
            return EMPTY;
        }
        return spot < 3 ? shownField(spot) : setting(TRIANGLE);
    }
}
