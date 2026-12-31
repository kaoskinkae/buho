# Changelog

## v29 · Devices and update controls
- Browse the device inventory by connection in Options. Expand a device to see available readings, model, status and gateway. Inferred Wi-Fi connections carry an asterisk.
- Review release notes in one scrolling list, skip a release or request a reminder after 24 hours. Automatic downloads and installation are off by default.

## v28 · Smaller room bubbles and update notices
- Daily highs and lows take less space while timestamps keep their original font size.
- A compact macOS alert confirms when Búho is up to date and offers direct access to version history. Available updates still show release notes before installation.

## v27 · Daily lows and highs at a glance
- Hover over a room for half a second to see today’s temperature and humidity extremes and their first recorded times.
- Split the battery chart into smaller views to address a compiler timeout in Xcode 16.4.

## v26 · Battery history by room
- View battery levels alongside temperature and humidity, with a red line at the configured low battery threshold.
- Track 7-day and 30-day consumption in percentage points. Daily medians help estimate remaining life and identify possible battery replacements.
- Import available battery readings from Tuya and share them through Búho Link.

## v25 · Clear the red dot from the menu bar
- Opening the owl menu marks alerts as read. Active alerts and session history remain available, and new alerts bring the dot back.

## v24 · Unread alerts and clearer update controls
- Alert Center opens on Alerts. Viewing alerts clears the red dot without removing active incidents or session history. New incidents bring it back.
- Check for updates in Options, or choose Update Búho… from the menu bar. The dashboard refresh button is labeled Refresh sensors in all six languages.

## v23 · Release notes and update history
- Review release notes before installing from the menu or dashboard.
- Browse the history from v8 in six languages, even offline. The installed version is marked.

## v22 · A new Options window and a signal for fresh readings
- Open Options from the dashboard gear or the owl in the menu bar. General settings, owl behavior, connections and alerts now share one window in six languages.
- The gear is now 20 points wide with a softer background. Its 44 × 40 point click area is unchanged.
- Two quiet wingbeats mark a successful sensor refresh or a newer Búho Link reading. Cached data, failed requests and repeated history syncs do not trigger the animation.
- Wingbeats are enabled by default. Turn them off under Owl personality or use Reduce Motion in macOS.

## v21 · Dashboard shortcut to Options
- Open the same Options menu from the gear to the left of Búho Link. The entire 44 × 40 point button is clickable.

## v20 · Menu bar mode
- Búho hides its Dock icon by default. Closing the dashboard keeps monitoring active while the Mac is awake.
- Click the owl in the menu bar to reopen the dashboard or access Reports and Options. Uncheck Options → Hide from Dock to restore the Dock icon. Each Mac remembers its own preference.

## v19 · Reports and Options
- Open Reports from the menu bar or owl to see daily summaries, up to 30 days of local incidents, today’s temperature range, battery levels and Tuya diagnostics.
- Save individual or combined A4 PDF reports for incidents, temperatures and batteries. Tuya diagnostics stay out of the PDF.
- Options groups language, Liquid Glass, owl behavior, alerts, Tuya, Búho Link, iPhone and login settings. The dashboard keeps quick access to alerts, daily summary and link status.
- History builds from retained records. Earlier entries already discarded by v18 cannot be recovered.

## v18 · Owl expressions and daily summary
- The owl sleeps from 22:00 to 07:00 local time. Alerts and errors take priority.
- The two-second welcome animation respects Reduce Motion.
- Click the dashboard owl or choose Daily Summary to review incidents recorded on this Mac today and yesterday. Recording starts with v18.

## v17 · Door, window and vibration alerts
- Configure opening delays and closing notifications independently for doors and windows. Closing alerts start disabled and appear in session history when a previously open contact closes.
- Existing opening settings apply to both groups. Vibration inherits the previous activity setting and can now be muted separately.
- Changes between readings may be missed. Vibration alone cannot identify wind or a slammed door.

## v16 · Language menus
- Choose from six languages with flags and native names in the dashboard and menu bar. Native macOS menus use the selected language on the next launch.

## v15 · Alert center and preferred Mac
- Configure temperature, humidity, hourly temperature drop, open doors, offline sensors, battery, water and activity alerts. Review active alerts and the last 50 alerts of the current session.
- Notifications default to the Mac polling Tuya. Alert settings are local to each Mac.
- Select a preferred Mac in Búho Link. Update all linked Macs to v15 for priority and automatic handover.
- Optional Liquid Glass on macOS Tahoe, with a translucent fallback on older systems. Classic appearance remains the default.

## v14 · Countdown and faster startup
- Show the last saved readings with a timestamp while fresh data loads. Import history in the background.
- Count down to the next temperature and humidity check on Mac and the web panel.
- Check for updates from the owl menu and explore the new About window.
- Share the polling deadline across linked Macs running v14.

## v13 · Búho Link
- Discover Macs on the same local network using the same Tuya project. Enable Búho Link separately on each Mac.
- Share sensor readings and history, with automatic takeover when the polling Mac disconnects.
- Transfer Tuya settings in a password-protected file. [Guía en español](Swift/BUHO-LINK.es.md)
- The web panel now distinguishes connection errors from sample data.

## v12
- Native SwiftUI app for Intel and Apple silicon with iPhone access and in-app updates.

## v11
- Arrows showing whether temperature and humidity went up or down in the last hour.
- No more false low-battery warning when the percentage is high.
- Larger update button, larger orange version label, window fitted to the sensors.
- Versions are now published under GitHub Releases.

## v10
- The owl tells you when a new version is available; you choose when to install it.

## v9
- White owl icon in the menu bar, with a red dot for alerts.
- Menu bar icon updates now run on the main thread.

## v8
- Six languages: English, Spanish, French, German, Italian and Portuguese.
- Automatic updates from this repository (replaces installing from a ZIP).
- First public release.
