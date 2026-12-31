![Búho · SmartLife · macOS](Header.svg)

<p align="center"><strong>🇬🇧 English</strong> · <a href="README.es.md">🇪🇸 Español</a> · <a href="README.fr.md">🇫🇷 Français</a> · <a href="README.de.md">🇩🇪 Deutsch</a> · <a href="README.it.md">🇮🇹 Italiano</a> · <a href="README.pt.md">🇵🇹 Português</a></p>

<h1 align="center">Your home in the menu bar</h1>
<p align="center">Compare rooms, check whether you left a window open and follow your SmartLife sensors from your Mac.</p>
<p align="center">
  <strong><a href="https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip">↓ Download Búho for Mac</a></strong><br>
  <sub>v29 &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; Intel &amp; Apple silicon &nbsp; · &nbsp; SwiftUI</sub>
</p>

<p align="center">
  <a href="Screenshots/climate.png"><img src="Screenshots/climate.png" width="800" alt="Temperature and humidity by room"></a>
</p>

| Doors, motion and water | A week in the living room |
| :---: | :---: |
| [![Doors, motion and water](Screenshots/sensors.png)](Screenshots/sensors.png) | [![A week in the living room](Screenshots/history.png)](Screenshots/history.png) |

<p align="center"><sub>Screenshots show the Spanish interface with sample data. Select an image to enlarge it.</sub></p>

## [What’s new in Búho v29](https://github.com/kaoskinkae/buho/releases/tag/v29)

**View devices by connection in Options and read release notes in one window.**

In Options → Devices, expand a row to see the model, gateway, status and available readings. An asterisk marks inferred Wi-Fi connections.

Install an update, skip that version or get a reminder in 24 hours. Automatic installation is off by default.

<p align="center"><a href="Screenshots/update29.png"><img src="Screenshots/update29.png" width="510" alt="View devices by connection in Options and read release notes in one window. (ES)"></a></p>

<details>
<summary>Previous versions</summary>

**v28** &nbsp; Smaller speech bubbles and a compact notice when Búho is up to date.

**v27** &nbsp; Hover over a room to see today’s lows and highs and when they occurred.

**v26** &nbsp; Battery chart and runtime estimate for each room.

**v25** &nbsp; The red dot clears when you open the owl menu. Alerts remain in Alert Center. The dot returns when a new alert arrives.

**v24** &nbsp; Alerts open first and the red dot clears when you view them. Check for updates in Options.

**v23** &nbsp; Read what’s new before installing and browse previous changes.

**v22** &nbsp; New Options window and two wingbeats on fresh readings.

**v21** &nbsp; Open Options directly from the dashboard using the gear to the left of Búho Link.

**v20** &nbsp; Búho runs in the menu bar and hides its Dock icon by default. Click the owl and uncheck Options → Hide from Dock to show it again.

**v19** &nbsp; Open Reports for incident history (up to 30 days), daily temperature lows and highs, batteries and PDF export. Find language, alerts and connections under Options.

**v18** &nbsp; The owl greets you at launch, sleeps at night and wakes for alerts. Click it in the dashboard for today’s and yesterday’s incidents.

**v17** &nbsp; Choose opening and closing alerts separately for doors and windows. Vibration has its own switch.

**v16** &nbsp; Choose your language by flag and name from the dashboard or the menu bar.

**v15** &nbsp; Configure the alert center and choose a preferred Mac to poll Tuya. Liquid Glass is optional and off by default. [Liquid Glass](Screenshots/glass.png) · [PDF (ES)](https://github.com/kaoskinkae/buho/releases/download/v15/Buho-Link-3-Mac.pdf)

</details>

See the countdown to the next temperature and humidity check, open the panel with saved readings and check for updates from the owl menu.

**Búho Link** &nbsp; Enable Búho Link on each Mac with the same Tuya keys to share readings and history on your local network.

## Features

- Two tabs: temperature/humidity, and doors, motion, vibration and water.
- Charts for today, week, month and this year.
- Red low-battery warnings, iPhone view on home Wi-Fi with a PIN.
- Six languages and update notices from this repository, installed with one click.

## Install

Unzip **Buho-Swift.zip**, move **Buho Swift.app** to Applications and open it. Look for the owl in the menu bar.

## Connect your SmartLife sensors

1. Create a Cloud project at [platform.tuya.com](https://platform.tuya.com) (data center: **Central Europe**) with **IoT Core**.
2. Devices → Link App Account → Add App Account, and scan the QR with SmartLife.
3. In the app, click **⚙️ Keys** and paste the Access ID and Access Secret.

Keys and history stay on your Mac.

## Good to know

- It is **not an alarm**: readings are every few minutes and only while the Mac is awake. Keep SmartLife alerts on.
- History starts when you install it (Tuya keeps about 7 days).
- The Tuya trial plan expires and must be extended on their site.

---

<p align="center"><a href="https://github.com/kaoskinkae/buho/releases">Release notes</a> · <a href="Swift/">Swift / Xcode</a> · <a href="https://github.com/kaoskinkae/buho/issues/new">Report an issue</a></p>

<p align="center">Created by <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Coding assistance · <strong>Codex</strong> (previously Claude)</p>
