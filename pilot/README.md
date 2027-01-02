# TimeFirst Pilot

**[Get TimeFirst Pilot in the Connect IQ Store](https://apps.garmin.com/apps/d36d8b24-5ac0-4bb8-b1a5-460f82a2c362)**, free. Prefer digits? TimeFirst is the digital version: [here](../timefirst/README.md), [Connect IQ Store](https://apps.garmin.com/apps/4403927e-a1c0-4e17-82db-af7fac582542).

<p align="center"><img src="docs/makes-way.gif" width="480" alt="The fields and the date move out of the way of the hands"></p>

<p align="center">
  <img src="docs/store/screen-02-pilot-look.jpg" width="32%" alt="The triangle at 12 is the battery, the minute ring the step goal, the amber dot the next sunset">
  <img src="docs/store/screen-03-values.jpg" width="32%" alt="The 27 values a field can show, each with its icon">
  <img src="docs/store/screen-04-always-on.jpg" width="32%" alt="Always-on with the hands or with the whole dial">
  <img src="docs/store/screen-05-colors.jpg" width="32%" alt="Eight colors: blue, green, lime, yellow, orange, pink, violet, silver">
</p>

Analog watch face in the style of a classic pilot's watch, for Garmin watches with a round AMOLED or MIP display such as the Forerunner 965 and 265 or the fēnix 7 and 8. Hands first, then day and date at 3 and three configurable fields, which can also be empty. Default: weather at 12, heart rate at 9, steps at 6.

## Features

The dial itself shows:

- The triangle at 12 is the battery and empties from the top. It can show any value of the minute ring instead, or be plain. A battery below 20 % turns it red, the top field then shows the exact value, unless a field shows it already, and in always-on with the hands only the triangle shows it in red. With "Notification color" on, the outline of the triangle and the two dots next to it turn amber while there are unread notifications (off by default).
- The minute ring lights up clockwise: steps toward the daily goal, or Body Battery, sleep score, battery, solar (on solar watches), stress, floors or intensity minutes, in the accent color. It can be off, then it is a plain minute track.
- The amber dot sits where the hour hand will be at the next sunrise or sunset. It can be off.
- A white triangle can show the second time zone where its hour hand would be, the same zone as the field: UTC (the default) or one of 22 cities, with daylight saving. The marker is off by default.

More:

- A field can also show the digital time, the second time zone, the ISO week, battery days, air pressure (on watches with a barometer), solar (on solar watches), the UV index, the wind with an arrow that points where it blows to, or the high and low temperature. The sleep score is only offered on watches that have it for watch faces (API 6.0.2, not the Forerunner 965 or 265).
- A crossed out phone below the triangle means that the phone is out of reach.
- The second hand, in the accent color, sweeps in eight steps a second like an automatic movement, or ticks, or is off. It only runs while the watch is awake.
- Values from 10000 are shortened: 12840 steps show as 12.8k.
- The fields and the date move out of the way of the hands. With long values the icon makes room first; if there is still none, the hand covers the value for a few minutes. Or let nothing move: the hands are then see-through, or they cover the data like on a real watch.
- Press and hold on a field, the triangle or the date opens Garmin's app for it.
- °C/°F, meters/feet, km/miles and 12/24 hours (sunrise, sunset) follow the watch settings.
- Always-on (AMOLED) shows the same hands, glowing green like lume or in the pale paint of the awake face, with day and date, or the whole dial with new data every minute, and moves within 4 px (burn-in protection).
- The menu is in English. The weekday can follow the watch language, except for Arabic, Chinese, Hebrew, Japanese, Korean, Thai and Vietnamese.

## Settings

On the watch only: watch face list > TimeFirst Pilot > Customize.

- What can be set: the fields, the triangle and its notification color, the minute ring, the sun dot and the marker of the second time zone (under "Data"), its city, the color, the icons (colored or gray), the second hand, what happens to data under the hands, always-on (hands or whole dial) with its color (green or as awake) and brightness, and the language of the weekday.
- Looks are previewed on the face: up and down or the arrows to try, START or a tap elsewhere to keep, BACK to cancel.
- The list of cities opens when a field is set to "Second time zone" or the marker is switched on, both share one city.
- "Date language" is only there if the watch has another language than English that the face can write.

## More

The watches it runs on, the technical rules and how to build it are the same for both faces and stand in the [README of the repository](../README.md).
