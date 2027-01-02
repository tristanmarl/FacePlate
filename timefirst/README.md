# TimeFirst

**[Get TimeFirst in the Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542)**, free. Prefer hands? TimeFirst Pilot is the analog version: [here](../pilot/README.md), [Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362).

<p align="center"><img src="docs/store/screen-01-time-first.jpg" width="480" alt="TimeFirst: large time in the center, date above, Body Battery and steps as arcs, a small battery on the left, four fields"></p>

<p align="center">
  <img src="docs/store/screen-02-values.jpg" width="32%" alt="The 26 values a field can show, each with its icon">
  <img src="docs/store/screen-03-your-data.jpg" width="32%" alt="Everything, two fields, or just time and date">
  <img src="docs/store/screen-04-always-on.jpg" width="32%" alt="Always-on with time and date or with all data">
  <img src="docs/store/screen-05-colors.jpg" width="32%" alt="Eight colors: blue, green, lime, yellow, orange, pink, violet, silver">
</p>

Watch face for Garmin watches with a round AMOLED or MIP display, such as the Forerunner 965 and 265 or the fēnix 7 and 8. Time and date first, then two configurable arcs and four configurable fields. Default: Body Battery (top arc), steps toward the daily goal (bottom arc), weather, next sunrise or sunset, heart rate, active calories. A small battery sits at 9 o'clock.

## Features

- **Arcs:** each shows Body Battery, sleep score, battery, solar (on solar watches), stress, steps, floors, intensity minutes (toward Garmin's goals), daylight (from sunrise to sunset) or none, with its icon and value in the middle. Steps from 10000 are shortened (12.8k). Daylight shows the next sunrise or sunset. The segments have the accent color and get lighter toward the full end.
- **Fields:** each shows one of Garmin's values (including air pressure on watches with a barometer and solar on solar watches), battery days, the chance of rain, the UV index, the wind with an arrow that points where it blows to, the high and low temperature, the ISO week, the second time zone or none, with an icon. Steps from 10000 are shortened here too. Set a field to None and the others move to fill the space.
- **Small battery:** five cells of 20 % at 9 o'clock, the last one turns red below 20 %. It can be switched off, then a battery below 20 % takes the top arc instead, unless an arc or a field shows it already.
- **Notification bell:** optional amber bell above the seconds while there are unread notifications (off by default, also in always-on).
- **Sleep score:** only offered on watches that have it for watch faces (API 6.0.2, not the Forerunner 965 or 265).
- **Second time zone:** UTC (the default) or one of 22 cities, with daylight saving. The list of cities opens when a field is set to "Second time zone", all fields share one city.
- **Press and hold** on a field or an arc opens Garmin's app for it, on the date the calendar.
- **Phone out of reach:** a crossed out phone appears above the seconds.
- **Always-on (AMOLED):** time and date, or all data. The time is as large as on the awake face and keeps its colors (the accent for the minutes). Everything moves one pixel a minute within 4 px of the center (burn-in protection).
- **Units:** 12/24 hours, °C/°F, meters/feet and km/miles follow the watch settings.
- **Language:** menu and field names are in English. The date can follow the watch language, except for Arabic, Chinese, Hebrew, Japanese, Korean, Thai and Vietnamese.

## Settings

On the watch only: watch face list > TimeFirst > Customize.

- What can be set: the four fields, two arcs, small battery and notification bell (under "Data"), the color, the icons (colored or gray), the seconds (on or off), always-on with its brightness, the city of the second time zone, and the language of the date.
- Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- "Date language" is only there if the watch has another language than English that the face can write.

## More

The watches it runs on, the technical rules and how to build it are the same for both faces and stand in the [README of the repository](../README.md).
