![Búho · SmartLife · macOS](Header.svg)

<p align="center"><a href="README.md">🇬🇧 English</a> · <a href="README.es.md">🇪🇸 Español</a> · <a href="README.fr.md">🇫🇷 Français</a> · <strong>🇩🇪 Deutsch</strong> · <a href="README.it.md">🇮🇹 Italiano</a> · <a href="README.pt.md">🇵🇹 Português</a></p>

<h1 align="center">Dein Zuhause in der Menüleiste</h1>
<p align="center">Vergleiche die Raumtemperaturen und prüfe auf dem Mac mit deinen SmartLife-Sensoren, ob noch ein Fenster offen ist.</p>
<p align="center">
  <strong><a href="https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip">↓ Búho für Mac laden</a></strong><br>
  <sub>v22 &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; Intel &amp; Apple silicon &nbsp; · &nbsp; SwiftUI</sub>
</p>

<p align="center">
  <a href="Screenshots/climate.png"><img src="Screenshots/climate.png" width="800" alt="Temperatur und Luftfeuchte nach Raum"></a>
</p>

| Türen, Bewegung und Wasser | Eine Woche im Wohnzimmer |
| :---: | :---: |
| [![Türen, Bewegung und Wasser](Screenshots/sensors.png)](Screenshots/sensors.png) | [![Eine Woche im Wohnzimmer](Screenshots/history.png)](Screenshots/history.png) |

<p align="center"><sub>Die Screenshots zeigen die spanische Oberfläche mit Beispieldaten. Zum Vergrößern anklicken.</sub></p>

## [Neu in Búho v22](https://github.com/kaoskinkae/buho/releases/tag/v22)

**Zwei Flügelschläge** · Die Eule schlägt zweimal mit den Flügeln, wenn neue Messwerte von Tuya oder Búho Link eintreffen. Beim Warten, bei Fehlern und bei gespeicherten Werten bleibt sie ruhig.

**Ein Fenster für alle Optionen** · Das kleinere Zahnrad links neben Búho Link hat dieselbe Klickfläche. Es öffnet die allgemeinen Einstellungen, das Eulenverhalten, Verbindungen und Hinweise. Unter **Eulenverhalten** kannst du den Flügelschlag abschalten. Búho berücksichtigt auch „Bewegung reduzieren“.

<p align="center"><a href="Screenshots/options.png"><img src="Screenshots/options.png" width="460" alt="Vorschau der Optionen auf Spanisch"></a></p>

<details>
<summary>Frühere Versionen</summary>

**v21** &nbsp; Öffne die Optionen im Dashboard über das Zahnrad links neben Búho Link.

**v20** &nbsp; Búho bleibt in der Menüleiste und blendet das Dock-Symbol standardmäßig aus. Klicke auf die Eule und deaktiviere Optionen → Im Dock ausblenden, um es wieder einzublenden.

**v19** &nbsp; Berichte zeigt bis zu 30 Tage Vorfälle, heutige Tiefst- und Höchstwerte, Batterien und PDF-Export. Unter Optionen findest du Sprache, Warnungen und Verbindungen.

**v18** &nbsp; Die Eule begrüßt dich beim Start, schläft nachts und wacht bei Alarm auf. Klicke im Dashboard auf die Eule für die Vorfälle von heute und gestern.

**v17** &nbsp; Wähle für Türen und Fenster getrennt, ob du beim Öffnen oder Schließen benachrichtigt wirst. Vibrationen lassen sich separat aktivieren.

**v16** &nbsp; Wähle die Sprache anhand von Flagge und Name im Dashboard oder in der Menüleiste.

**v15** &nbsp; Richte Hinweise ein und wähle den bevorzugten Mac für Tuya-Abfragen. Liquid Glass ist standardmäßig deaktiviert. [Liquid Glass](Screenshots/glass.png) · [PDF (ES)](https://github.com/kaoskinkae/buho/releases/download/v15/Buho-Link-3-Mac.pdf)

</details>

Sieh den Countdown zur nächsten Temperatur- und Feuchteabfrage, öffne das Panel mit gespeicherten Werten und suche im Eulenmenü nach Updates.

**Búho Link** &nbsp; Aktiviere Búho Link auf jedem Mac mit denselben Tuya-Schlüsseln, um Messwerte und Verlauf im lokalen Netzwerk zu teilen.

## Funktionen

- Zwei Tabs: Temperatur/Feuchte sowie Türen, Bewegung, Erschütterung und Wasser.
- Diagramme für heute, Woche, Monat und Jahr.
- Rote Batteriewarnungen und Ansicht auf dem iPhone im Heim-WLAN mit PIN.
- Sechs Sprachen und Update-Hinweise aus diesem Repository, Installation per Klick.

## Installation

Entpacke **Buho-Swift.zip**, verschiebe **Buho Swift.app** nach Programme und öffne sie. Die Eule erscheint in der Menüleiste.

## SmartLife-Sensoren verbinden

1. Cloud-Projekt auf [platform.tuya.com](https://platform.tuya.com) anlegen (Rechenzentrum: **Central Europe**) mit **IoT Core**.
2. Devices → Link App Account → Add App Account und den QR-Code mit SmartLife scannen.
3. In der App **⚙️ Schlüssel** klicken und Access ID und Access Secret einfügen.

Schlüssel und Verlauf bleiben auf deinem Mac.

## Gut zu wissen

- **Keine Alarmanlage**: Messung alle paar Minuten, nur bei wachem Mac. SmartLife-Hinweise aktiv lassen.
- Der Verlauf beginnt mit der Installation (Tuya speichert etwa 7 Tage).
- Der Tuya-Testplan läuft ab und muss dort verlängert werden.

---

<p align="center"><a href="https://github.com/kaoskinkae/buho/releases">Neuigkeiten</a> · <a href="Swift/">Swift / Xcode</a> · <a href="https://github.com/kaoskinkae/buho/issues/new">Problem melden</a></p>

<p align="center">Erstellt von <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Code-Unterstützung · <strong>Codex</strong> (zuvor Claude)</p>
