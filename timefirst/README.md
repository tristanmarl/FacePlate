# TimeFirst

**[Get TimeFirst in the Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542)**, free. Prefer hands? TimeFirst Pilot is the analog version: [here](../pilot/README.md), [Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362).

<p align="center"><img src="docs/store/screen-01-time-first.jpg" width="480" alt="TimeFirst: large time in the center, date above, battery and steps as arcs, four fields"></p>

<p align="center">
  <img src="docs/store/screen-02-your-data.jpg" width="32%" alt="Four fields and two arcs, or just time and date">
  <img src="docs/store/screen-03-colors.jpg" width="32%" alt="Eight colors: blue, green, lime, yellow, orange, pink, violet, silver">
  <img src="docs/store/screen-04-always-on.jpg" width="32%" alt="Always-on with time and date or with all data">
</p>

Watch face for Garmin watches with a round AMOLED or MIP display, such as the Forerunner 965 and 265 or the fēnix 7 and 8. Time and date first, then two configurable arcs and four configurable fields. Default: battery (top arc), steps toward the daily goal (bottom arc), weather, next sunrise or sunset, heart rate, active calories. Below 20 % the battery always shows.

## Features

- **Arcs:** each shows Body Battery, sleep score, battery, stress, steps, floors, intensity minutes (toward Garmin's goals), daylight (from sunrise to sunset) or none, with its icon and exact value next to it. Daylight shows the next sunrise or sunset. The segments have the accent color and get lighter toward the full end.
- **Fields:** each shows one of Garmin's values, the chance of rain, the ISO week, the second time zone or none, with an icon. Steps from 10000 are shortened in a field (12.8k) and exact next to an arc.
- **Sleep score:** only offered on watches that have it for watch faces (API 6.0.2, not the Forerunner 965 or 265).
- **Second time zone:** UTC (the default) or one of 22 cities, with daylight saving. The list of cities opens when a field is set to "Second time zone", all fields share one city.
- **Press and hold** on a field or an arc opens Garmin's app for it, on the date the calendar.
- **Phone out of reach:** a crossed out phone appears left of the time.
- **Always-on (AMOLED):** time and date, or all data. The time glows green like lume, or keeps the colors of the awake face (the accent for the minutes). Everything moves one pixel a minute within 4 px of the center (burn-in protection).
- **Units:** 12/24 hours, °C/°F, meters/feet and km/miles follow the watch settings.
- **Language:** menu and field names are in English. The date can follow the watch language, except for Arabic, Chinese, Hebrew, Japanese, Korean, Thai and Vietnamese.

## Settings

On the watch only: watch face list > TimeFirst > Customize.

- What can be set: the four fields and two arcs (under "Data"), the color, the icons (colored or gray), the seconds (on or off), always-on with its color and brightness, the city of the second time zone, and the language of the date.
- Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- "Date language" is only there if the watch has another language than English that the face can write.

## More

The watches it runs on, the technical rules and how to build it are the same for both faces and stand in the [README of the repository](../README.md).
