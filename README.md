# Internet Speed Monitor for KDE Plasma 6

A minimal panel widget for KDE Plasma 6 that shows your current internet
upload/download speed directly in the panel and your daily data usage in a
popup.

Inspired by the GNOME Shell extension
[InternetSpeedMonitor](https://github.com/rishuinfinity/InternetSpeedMonitor).

<p align="center">
  <img src="docs/images/popup.png" alt="Internet Speed Monitor popup showing download and upload speed, downloaded, uploaded and total data usage since midnight, and the Reset Data Usage button" width="380">
</p>

## Features

- Live download / upload speed (or a combined value) in the panel
- Daily totals — downloaded, uploaded and combined — in the popup, with a
  manual **Reset Data Usage** button
- Totals auto-reset at midnight
- Configurable: separate vs combined speeds, arrows/icons, panel text update
  interval
- **Configurable disk-write interval** for the daily totals (5 / 10 / 15
  minutes, or completely off) — see [Disk writes](#disk-writes) below

## Installation

From the prebuilt package in this repo:

```sh
kpackagetool6 --type Plasma/Applet --install org.kde.plasma.internetspeedmonitor.plasmoid
# to update an existing install:
kpackagetool6 --type Plasma/Applet --upgrade org.kde.plasma.internetspeedmonitor.plasmoid
```

Then restart the shell so the widget is picked up:

```sh
kquitapp6 plasmashell && kstart plasmashell
```

Right-click the panel → *Add Widgets* → search for **Internet Speed Monitor**.

### From source

The full QML source lives in this repository (`metadata.json` +
`contents/`). Build and install with:

```sh
zip -r org.kde.plasma.internetspeedmonitor.plasmoid metadata.json contents
kpackagetool6 --type Plasma/Applet --install org.kde.plasma.internetspeedmonitor.plasmoid
```

## Settings

All options are in the widget's *General* settings tab:

| Option | Description |
| --- | --- |
| Only show current speed | Hides the data-usage total in the panel text |
| Show Data Usage | Appends the daily total to the panel text |
| Show Upload and Download speeds separately | `↑ 1.2K  ↓ 3.4K` instead of `⇅ 4.6K` |
| Show Upload/Download icons | The `↑ ↓ / ⇅` arrows |
| Update interval (ms) | How often the panel text refreshes (default 1500) |
| Save data usage totals | How often daily totals are written to disk — see below |

### Disk writes

KDE stores every widget's settings in one shared file,
`~/.config/plasma-org.kde.plasma.desktop-appletsrc`. Writing a single key
rewrites the whole file (~20 KB). The daily totals are the only thing this
widget needs to persist, so the *Save data usage totals* option controls how
often that file gets rewritten:

| Option | Saves per day | Data written per day |
| --- | --- | --- |
| Off | 0 | 0 — totals are kept in memory and reset when Plasma restarts |
| Every 5 minutes | ~288 | ~5.8 MB |
| Every 10 minutes | ~144 | ~2.9 MB |
| Every 15 minutes (default) | ~96 | ~1.9 MB |

History: version 1.0 saved the running byte counters on **every 1.5 s update
tick**, which came out to ~57,600 writes and **up to ~1.2 GB of disk writes
per day** from this one widget. Since 1.1 the totals live in memory and are
saved on the interval you pick.

Notes:

- Totals are not written at logout — Plasma does not flush widget config on
  exit, so the periodic save is the persistence point. A crash loses at most
  the last interval of daily usage.
- With *Off*, no traffic totals are counted or displayed; speeds still work
  normally and the widget writes nothing to disk.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE).
Inspired by [rishuinfinity/InternetSpeedMonitor](https://github.com/rishuinfinity/InternetSpeedMonitor).
