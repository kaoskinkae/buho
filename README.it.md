![Buho](Header.svg)

<p align="center">Creato da <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Aiuto col codice · <strong>Codex</strong> (prima Claude)</p>

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · **🇮🇹 Italiano** · [🇵🇹 Português](README.pt.md)

**macOS 14+ · Intel · Apple silicon**

I sensori di casa sul Mac: temperatura, umidità, porte, acqua e batterie.

**[Buho-Swift.zip](https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip)** · [Swift / Xcode](Swift/) · [Releases](https://github.com/kaoskinkae/buho/releases) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/kaoskinkae/buho/issues/new)

![Schermata con dati di esempio](Screenshots/panel.png)

*Schermata con dati di esempio*

## Funzioni

- Due schede: temperatura/umidità, e porte, movimento, vibrazione e acqua.
- Grafici di oggi, settimana, mese e anno.
- Avvisi rossi di batteria scarica e vista su iPhone col Wi-Fi di casa e PIN.
- Sei lingue e avviso di nuova versione da questo repository, installabile con un clic.

## Installazione

Estrai **Buho-Swift.zip**, sposta **Buho Swift.app** in Applicazioni e aprila. Cerca il gufo nella barra dei menu. Usa una sola versione alla volta.

### Python · [Buho.zip](https://github.com/kaoskinkae/buho/raw/main/Buho.zip) · macOS Tahoe / Intel

1. Installa Python 3 da [python.org](https://www.python.org/downloads/macos/).
2. Decomprimi e trascina **Buho.app** in Applicazioni.
3. Aprila. Non è firmata: Impostazioni di Sistema → Privacy e sicurezza → **Apri comunque**.
4. Il primo avvio richiede Internet e qualche minuto.

## Collegare i sensori SmartLife

1. Crea un progetto Cloud su [platform.tuya.com](https://platform.tuya.com) (data center: **Central Europe**) con **IoT Core**.
2. Devices → Link App Account → Add App Account, poi scansiona il QR con SmartLife.
3. Nell’app premi **⚙️ Chiavi** e incolla Access ID e Access Secret.

Chiavi e cronologia restano sul tuo Mac.

## Da sapere

- **Non è un allarme**: legge ogni pochi minuti e solo col Mac attivo. Lascia attivi gli avvisi di SmartLife.
- La cronologia parte dall’installazione (Tuya conserva circa 7 giorni).
- Il piano di prova Tuya scade e va esteso sul loro sito.
