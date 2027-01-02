<img src="logo/eureka.png" width="88" alt="Eureka logo"/>

# Eureka

A Formula 1 companion app for Android and iOS, built with Flutter. The interface is available in Turkish (default) and English, and you choose where your news comes from.

Eureka brings F1 news, championship standings, season statistics, a statistical race prediction and searchable profiles of drivers, teams and circuits, past and present, together in one place. Pick the source of your home screen news, add any RSS feed, and read local papers from 42 Turkish cities in one mixed list. Optional AI summaries are off by default and use your own Gemini API key.

<p align="center">
  <img src="screenshots/1_news.jpg" width="19%" alt="News"/>
  <img src="screenshots/2_standings.jpg" width="19%" alt="Standings"/>
  <img src="screenshots/3_driver.jpg" width="19%" alt="Driver page"/>
  <img src="screenshots/4_team.jpg" width="19%" alt="Team page"/>
  <img src="screenshots/5_race_analysis.jpg" width="19%" alt="Race analysis"/>
</p>

## Privacy and Data Security

Eureka has no accounts, ads or analytics, and the developer receives none of your data.

**Stored on your device.** Your profile, the date you first set up the app, settings, saved articles, custom feeds and recent searches stay on the device. If system backup (Google or iCloud) is turned on, they are included in your own backup. You can also export them to a file yourself.

**Gemini API key.** The key is kept in the device's secure storage (Keychain or Keystore) and is never included in backups or exports. No API keys ship with the app.

**Location (optional).** Used only while the app is open, to find your city for weather and local news and to show your distance to circuits. The city and distances are worked out on the device. Coordinates sent for the weather forecast are rounded to about 1 km. Without permission, the app uses a default city.

**Notifications (optional).** Race reminders and race-finished alerts are scheduled on the device from the public calendar. There is no push server, and permission is asked only when you turn them on.

**Services the app connects to.** Like any website you visit, these can see your IP address.

| Service | Purpose | What is sent |
| :--- | :--- | :--- |
| [OpenF1](https://openf1.org), [Jolpica](https://github.com/jolpica/jolpica-f1) | Race data and standings | Nothing personal |
| Formula 1 live timing (unofficial use) | Live lap and order, only during race weekends | Nothing personal |
| [Open-Meteo](https://open-meteo.com) | Weather | Approximate location |
| News sites | Feeds and articles | Articles open in a built-in browser, so the site may set cookies |
| Image hosts (including Wikimedia) | Photos, flags and circuit maps | Nothing personal |
| GitHub | Checks for a new version and links to it (can be turned off) | Nothing personal |
| Google Gemini | AI summaries, only if you turn them on | Article text and race data, with your own key |

## License

Copyright (C) 2026-2027 sumire4

Eureka is free software, released under the [GNU General Public License v3.0 or later](LICENSE). It comes with no warranty.

The license covers the source code of this app. News, photos, team logos, circuit maps and race data shown in the app belong to their owners. The live timing client is based on protocol details from [undercut-f1](https://github.com/JustAman62/undercut-f1) (GPL-3.0).

Third-party parts in this repository: `assets/data/history.json` is built from [Jolpica](https://github.com/jolpica/jolpica-f1) data (CC BY-NC-SA 4.0), and `third_party/geolocator_android` is a copy of the [Baseflow plugin](https://pub.dev/packages/geolocator_android) (MIT) without Google Play Services.

---

Developed as a bachelor's graduation project at Fırat University. Eureka is an independent project and is not affiliated with Formula 1, the FIA or any team.
