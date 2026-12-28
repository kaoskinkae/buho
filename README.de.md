![Buho](Header.svg)

<p align="center">Erstellt von <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Code-Unterstützung · <strong>Codex</strong> (zuvor Claude)</p>

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · **🇩🇪 Deutsch** · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md)

**macOS 14+ · Intel · Apple silicon**

Deine Haussensoren auf dem Mac: Temperatur, Feuchte, Türen, Wasser und Batterien.

**[Buho-Swift.zip](https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip)** · [Swift / Xcode](Swift/) · [Releases](https://github.com/kaoskinkae/buho/releases) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/kaoskinkae/buho/issues/new)

![Bild mit Beispieldaten](Screenshots/panel.png)

*Bild mit Beispieldaten*

## Funktionen

- Zwei Tabs: Temperatur/Feuchte sowie Türen, Bewegung, Erschütterung und Wasser.
- Diagramme für heute, Woche, Monat und Jahr.
- Rote Batteriewarnungen und Ansicht auf dem iPhone im Heim-WLAN mit PIN.
- Sechs Sprachen und Update-Hinweise aus diesem Repository, Installation per Klick.

## Installation

Entpacke **Buho-Swift.zip**, verschiebe **Buho Swift.app** nach Programme und öffne sie. Die Eule erscheint in der Menüleiste. Starte jeweils nur eine Version.

### Python · [Buho.zip](https://github.com/kaoskinkae/buho/raw/main/Buho.zip) · macOS Tahoe / Intel

1. Python 3 von [python.org](https://www.python.org/downloads/macos/) installieren.
2. Entpacken und **Buho.app** in Programme ziehen.
3. Öffnen. Die App ist nicht signiert: Systemeinstellungen → Datenschutz & Sicherheit → **Dennoch öffnen**.
4. Der erste Start braucht Internet und dauert einige Minuten.

## SmartLife-Sensoren verbinden

1. Cloud-Projekt auf [platform.tuya.com](https://platform.tuya.com) anlegen (Rechenzentrum: **Central Europe**) mit **IoT Core**.
2. Devices → Link App Account → Add App Account und den QR-Code mit SmartLife scannen.
3. In der App **⚙️ Schlüssel** klicken und Access ID und Access Secret einfügen.

Schlüssel und Verlauf bleiben auf deinem Mac.

## Gut zu wissen

- **Keine Alarmanlage**: Messung alle paar Minuten, nur bei wachem Mac. SmartLife-Hinweise aktiv lassen.
- Der Verlauf beginnt mit der Installation (Tuya speichert etwa 7 Tage).
- Der Tuya-Testplan läuft ab und muss dort verlängert werden.
