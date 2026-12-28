![Buho](Header.svg)

<p align="center">Created by <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Coding assistance · <strong>Codex</strong> (previously Claude)</p>

**🇬🇧 English** · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md)

**macOS 14+ · Intel · Apple silicon**

Your home sensors on your Mac: temperature, humidity, doors, water and batteries.

**[Buho-Swift.zip](https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip)** · [Swift / Xcode](Swift/) · [Releases](https://github.com/kaoskinkae/buho/releases) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/kaoskinkae/buho/issues/new)

![Screenshot with sample data](Screenshots/panel.png)

*Screenshot with sample data*

## Features

- Two tabs: temperature/humidity, and doors, motion, vibration and water.
- Charts for today, week, month and this year.
- Red low-battery warnings, iPhone view on home Wi-Fi with a PIN.
- Six languages and update notices from this repository, installed with one click.

## Install

Unzip **Buho-Swift.zip**, move **Buho Swift.app** to Applications and open it. Look for the owl in the menu bar. Run only one version at a time.

### Python · [Buho.zip](https://github.com/kaoskinkae/buho/raw/main/Buho.zip) · macOS Tahoe / Intel

1. Install Python 3 from [python.org](https://www.python.org/downloads/macos/).
2. Unzip and drag **Buho.app** to Applications.
3. Open it. The app is not signed: System Settings → Privacy & Security → **Open Anyway**.
4. The first run needs Internet and takes a few minutes.

## Connect your SmartLife sensors

1. Create a Cloud project at [platform.tuya.com](https://platform.tuya.com) (data center: **Central Europe**) with **IoT Core**.
2. Devices → Link App Account → Add App Account, and scan the QR with SmartLife.
3. In the app, click **⚙️ Keys** and paste the Access ID and Access Secret.

Keys and history stay on your Mac.

## Good to know

- It is **not an alarm**: readings are every few minutes and only while the Mac is awake. Keep SmartLife alerts on.
- History starts when you install it (Tuya keeps about 7 days).
- The Tuya trial plan expires and must be extended on their site.
