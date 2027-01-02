import Toybox.ActivityMonitor;
import Toybox.Application;
import Toybox.Complications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// How settings are stored, chosen and tried out. The same file in TimeFirst and TimeFirst Pilot. What there is to
// choose is in the app's own file: DEFAULTS, FIELDS, choiceNames(), choiceValues(), isLook(), isSwitch(), needsZone(),
// dataMenu(), alwaysOnMenu().

// Entries of the main menu that open a menu of their own, not settings.
const DATA_MENU = 100;
const ALWAYS_ON_MENU = 101;

// Not written with the Latin, Greek or Cyrillic letters of Roboto, or too long (Vietnamese).
const ENGLISH_ONLY = [
    System.LANGUAGE_ARA, System.LANGUAGE_CHS, System.LANGUAGE_CHT, System.LANGUAGE_HEB, System.LANGUAGE_JPN,
    System.LANGUAGE_KOR, System.LANGUAGE_THA, System.LANGUAGE_VIE
] as Array<System.Language>;

// In the order of COLORS. Yellow is the Forerunner 970's band, orange the fenix 9's.
const ACCENTS = [
    0x5CC4FF, 0x78FFA2, 0xA6E22E, 0xE8F53C, 0xFF6A1F, 0xFF7AC0, 0xB79BFF, 0xB4C0CC
] as Array<Number>;
const COLORS = [
    "Blue", "Green", "Lime", "Yellow", "Orange", "Pink", "Violet", "Silver"
] as Array<String>;

// Data that is not a complication: nothing (Garmin's COMPLICATION_TYPE_INVALID), and numbers that Garmin does not use.
// Only Pilot offers the time. Plain numbers, because the lists in the other files need them at start.
const EMPTY = 0;
const RAIN = 1000;
const WEEK = 1001;
const ZONE_TIME = 1002;
const TIME = 1003;
const UV = 1004;
const WIND = 1005;
const HIGH_LOW = 1006;
const BATTERY_DAYS = 1007;
// COMPLICATION_TYPE_SLEEP_SCORE, which needs API 6.0.2: the name alone would crash older watches.
const SLEEP_SCORE = 42;

// The second time zone in the order of the menu: UTC, then the cities from west to east. The watch stores the number,
// so a new city gets a new number and may stand anywhere.
const ZONES = [
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23
] as Array<Number>;

const ZONE_NAMES = [
    "UTC", "Honolulu", "Anchorage", "Los Angeles", "Denver", "Phoenix", "Chicago", "New York", "Halifax",
    "Sao Paulo", "London", "Paris", "Athens", "Moscow", "Dubai", "Karachi", "Delhi", "Dhaka", "Bangkok",
    "Singapore", "Tokyo", "Sydney", "Auckland"
] as Array<String>;

// Latitude and longitude in degrees, in the order of ZONES.
const ZONE_PLACES = [
    null, [21.31, -157.86], [61.22, -149.90], [34.05, -118.24], [39.74, -104.99], [33.45, -112.07],
    [41.88, -87.63], [40.71, -74.01], [44.65, -63.57], [-23.55, -46.63], [51.51, -0.13], [48.86, 2.35],
    [37.98, 23.73], [55.76, 37.62], [25.20, 55.27], [24.86, 67.01], [28.61, 77.21], [23.81, 90.41],
    [13.76, 100.50], [1.35, 103.82], [35.68, 139.69], [-33.87, 151.21], [-36.85, 174.76]
] as Array<Array<Float>?>;

// Seconds east of UTC, with daylight saving. Null if Garmin does not know it. It knows the zone of a place, this needs
// no permission.
function zoneOffset(zone as Number, now as Moment) as Number? {
    var place = ZONE_PLACES[ZONES.indexOf(zone)];
    if (place == null) {
        return 0;
    }
    var location = new Position.Location({:latitude => place[0], :longitude => place[1], :format => :degrees});
    var local = Gregorian.localMoment(location, now);
    return local == null ? null : local.getOffset();
}

// The current choice, for the menu. Where it is the second time zone, the city.
function choiceName(index as Number) as String {
    var value = setting(index);
    if (needsZone(index, value)) {
        return ZONE_NAMES[ZONES.indexOf(setting(ZONE))];
    }
    return choiceNames(index)[choiceValues(index).indexOf(value)];
}

// Whether the setting DATE makes a difference: not in English, and not in a language that stays English.
function dateTranslates() as Boolean {
    var language = System.getDeviceSettings().systemLanguage;
    return language != System.LANGUAGE_ENG && ENGLISH_ONLY.indexOf(language) < 0;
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

function complicationOf(type as Number) as Complication? {
    try {
        return Complications.getComplication(new Complications.Id(type as Complications.Type));
    } catch (e instanceof Complications.ComplicationNotFoundException) {
        return null;
    }
}

// A menu of settings. names and indexes are in the order of the menu, the watch stores the index.
function settingsMenu(title as String, names as Array<String>, indexes as Array<Number>) as Menu2 {
    var menu = new WatchUi.Menu2({:title => title});
    for (var i = 0; i < names.size(); i++) {
        var index = indexes[i];
        // A MIP watch has no dim face.
        if (index == ALWAYS_ON_MENU && MIP || index == DATE && !dateTranslates()) {
            continue;
        }
        if (index >= DATA_MENU) {
            menu.addItem(new WatchUi.MenuItem(names[i], null, index, null));
        } else if (isSwitch(index)) {
            menu.addItem(new WatchUi.ToggleMenuItem(names[i], null, index, setting(index) == 1, null));
        } else {
            menu.addItem(new WatchUi.MenuItem(names[i], choiceName(index), index, null));
        }
    }
    return menu;
}

// Data that not every watch has: sleep score, solar input, air pressure (barometer), recovery time, floors climbed.
function lacks(type as Number) as Boolean {
    if (type == SLEEP_SCORE) {
        return complicationOf(SLEEP_SCORE) == null;
    }
    if (type == Complications.COMPLICATION_TYPE_SOLAR_INPUT) {
        return complicationOf(type) == null || System.getSystemStats().solarIntensity == null;
    }
    if (type == Complications.COMPLICATION_TYPE_SEA_LEVEL_PRESSURE) {
        return complicationOf(type) == null || !(ActivityMonitor.getInfo() has :floorsClimbed);
    }
    if (type != Complications.COMPLICATION_TYPE_RECOVERY_TIME
            && type != Complications.COMPLICATION_TYPE_FLOORS_CLIMBED) {
        return false;
    }
    var activity = ActivityMonitor.getInfo();
    return type == Complications.COMPLICATION_TYPE_RECOVERY_TIME && !(activity has :timeToRecovery)
        || type == Complications.COMPLICATION_TYPE_FLOORS_CLIMBED && !(activity has :floorsClimbed);
}

// The list of a setting's choices, the current one in focus.
function choiceList(title as String, index as Number) as Menu2 {
    var names = choiceNames(index);
    var values = choiceValues(index);
    var list = new WatchUi.Menu2({:title => title});
    // Fields and arcs. The numbers of other settings can be the same as a type of data.
    var data = values.indexOf(SLEEP_SCORE) >= 0;
    for (var i = 0; i < names.size(); i++) {
        if (!data || !lacks(values[i])) {
            list.addItem(new WatchUi.MenuItem(names[i], null, values[i], null));
        }
    }
    // The stored choice can be one that is not listed.
    var focus = list.findItemById(setting(index));
    if (focus >= 0) {
        list.setFocus(focus);
    }
    return list;
}

// Where a tap was, in the coordinates of the face.
function pointOf(event as ClickEvent) as Array<Number> {
    var tap = event.getCoordinates();
    return [toFace(tap[0]), toFace(tap[1])] as Array<Number>;
}

// Garmin's app for a field, an arc or the date. False if there is none.
function openApp(type as Number) as Boolean {
    if (type == EMPTY || type == ZONE_TIME || type == TIME) {
        return false;
    }
    if (type == RAIN || type == UV || type == WIND || type == HIGH_LOW) {
        type = Complications.COMPLICATION_TYPE_CURRENT_WEATHER as Number;
    } else if (type == WEEK) {
        type = Complications.COMPLICATION_TYPE_CALENDAR_EVENTS as Number;
    } else if (type == BATTERY_DAYS) {
        type = Complications.COMPLICATION_TYPE_BATTERY as Number;
    }
    try {
        Complications.exitTo(new Complications.Id(type as Complications.Type));
    } catch (e instanceof Lang.Exception) {
        // Not every type has an app.
        return false;
    }
    return true;
}

class SettingsDelegate extends WatchUi.Menu2InputDelegate {
    private var _menu as Menu2;

    function initialize(menu as Menu2) {
        Menu2InputDelegate.initialize();
        _menu = menu;
    }

    function onSelect(item as MenuItem) as Void {
        var index = item.getId() as Number;
        if (item instanceof WatchUi.ToggleMenuItem) {
            Application.Storage.setValue(index, item.isEnabled() ? 1 : 0);
        } else if (index == DATA_MENU) {
            open(dataMenu());
        } else if (index == ALWAYS_ON_MENU) {
            open(alwaysOnMenu());
        } else if (isLook(index)) {
            // A look: tried out on the face itself.
            var view = new PreviewView(index);
            WatchUi.pushView(view, new PreviewDelegate(view, _menu, index), WatchUi.SLIDE_LEFT);
        } else {
            WatchUi.pushView(choiceList(item.getLabel(), index), new ChoiceDelegate(_menu, index),
                WatchUi.SLIDE_LEFT);
        }
    }

    private function open(menu as Menu2) as Void {
        WatchUi.pushView(menu, new SettingsDelegate(menu), WatchUi.SLIDE_LEFT);
    }
}

// Stores the choice, shows it in the menu before and goes back there. The second time zone asks for its city first.
function choose(menu as Menu2, index as Number, value as Number) as Void {
    Application.Storage.setValue(index, value);
    // Several entries can show the city, so all of them.
    var item = menu.getItem(0);
    for (var i = 1; item != null; i++) {
        var id = item.getId() as Number;
        if (id < DATA_MENU && !(item instanceof WatchUi.ToggleMenuItem)) {
            item.setSubLabel(choiceName(id));
        }
        item = menu.getItem(i);
    }
    if (needsZone(index, value)) {
        WatchUi.switchToView(choiceList("Second time zone", ZONE), new ChoiceDelegate(menu, ZONE),
            WatchUi.SLIDE_LEFT);
    } else {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    // The menu before and the setting that is chosen.
    private var _menu as Menu2;
    private var _index as Number;

    function initialize(menu as Menu2, index as Number) {
        Menu2InputDelegate.initialize();
        _menu = menu;
        _index = index;
    }

    function onSelect(item as MenuItem) as Void {
        choose(_menu, _index, item.getId() as Number);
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
        triedIndex = -1;
        _face.onHide();
        _face.free();
    }

    function onUpdate(screen as Dc) as Void {
        _face.onUpdate(screen);
        var dc = canvas(screen);
        // Only lines, fills may be see-through (setFill in Pilot).
        var y = PREVIEW_Y;
        dc.setPenWidth(40);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(111, y, 343, y);
        dc.setPenWidth(2);
        dc.setColor(0x7A8792, Graphics.COLOR_TRANSPARENT);
        dc.drawRoundedRectangle(103, y - 22, 248, 44, 22);
        dc.setPenWidth(3);
        dc.setColor(0xEEF1F3, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(113, y + 4, 120, y - 4);
        dc.drawLine(120, y - 4, 127, y + 4);
        dc.drawLine(327, y - 4, 334, y + 4);
        dc.drawLine(334, y + 4, 341, y - 4);
        dc.drawText(227, y, Graphics.FONT_XTINY, choiceName(triedIndex),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }
}

// Up and down, a swipe or the arrows try the next one, START or a tap elsewhere keeps it,
// BACK leaves everything as it was.
class PreviewDelegate extends WatchUi.BehaviorDelegate {
    private var _view as PreviewView;
    private var _menu as Menu2;
    private var _index as Number;

    function initialize(view as PreviewView, menu as Menu2, index as Number) {
        BehaviorDelegate.initialize();
        _view = view;
        _menu = menu;
        _index = index;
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
        choose(_menu, _index, triedValue);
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
