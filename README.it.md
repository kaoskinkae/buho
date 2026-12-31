![Búho · SmartLife · macOS](Header.svg)

<p align="center"><a href="README.md">🇬🇧 English</a> · <a href="README.es.md">🇪🇸 Español</a> · <a href="README.fr.md">🇫🇷 Français</a> · <a href="README.de.md">🇩🇪 Deutsch</a> · <strong>🇮🇹 Italiano</strong> · <a href="README.pt.md">🇵🇹 Português</a></p>

<h1 align="center">La tua casa nella barra dei menu</h1>
<p align="center">Confronta le temperature delle stanze e controlla dal Mac se una finestra è rimasta aperta con i sensori SmartLife.</p>
<p align="center">
  <strong><a href="https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip">↓ Scarica Búho per Mac</a></strong><br>
  <sub>v29 &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; Intel &amp; Apple silicon &nbsp; · &nbsp; SwiftUI</sub>
</p>

<p align="center">
  <a href="Screenshots/climate.png"><img src="Screenshots/climate.png" width="800" alt="Temperatura e umidità per stanza"></a>
</p>

| Porte, movimento e acqua | Una settimana in soggiorno |
| :---: | :---: |
| [![Porte, movimento e acqua](Screenshots/sensors.png)](Screenshots/sensors.png) | [![Una settimana in soggiorno](Screenshots/history.png)](Screenshots/history.png) |

<p align="center"><sub>Schermate in spagnolo con dati di esempio. Seleziona un’immagine per ingrandirla.</sub></p>

## [Novità di Búho v29](https://github.com/kaoskinkae/buho/releases/tag/v29)

**Dispositivi per connessione in Opzioni e novità delle versioni in una sola finestra.**

In Opzioni → Dispositivi, espandi una scheda per vedere modello, gateway, stato e letture disponibili. Un asterisco indica il Wi-Fi presunto.

Installa, salta questa versione o richiedi un promemoria tra 24 ore. L’installazione automatica è disattivata per impostazione predefinita.

<p align="center"><a href="Screenshots/update29.png"><img src="Screenshots/update29.png" width="510" alt="Dispositivi per connessione in Opzioni e novità delle versioni in una sola finestra. (ES)"></a></p>

<details>
<summary>Versioni precedenti</summary>

**v28** &nbsp; Fumetti più piccoli e avviso compatto quando Búho è aggiornato.

**v27** &nbsp; Passa il mouse su una stanza per vedere le minime e le massime di oggi con gli orari.

**v26** &nbsp; Grafico della batteria e autonomia stimata per stanza.

**v25** &nbsp; Il punto rosso scompare quando apri il menu del gufo. Gli avvisi restano disponibili nel centro avvisi. Il punto ricompare quando arriva un nuovo avviso.

**v24** &nbsp; Gli avvisi appaiono per primi e il punto rosso scompare alla lettura. Cerca gli aggiornamenti in Opzioni.

**v23** &nbsp; Leggi le novità prima di installare e consulta le modifiche precedenti.

**v22** &nbsp; Nuova finestra delle opzioni e due battiti d’ali per ogni nuova lettura.

**v21** &nbsp; Apri le opzioni dal pannello facendo clic sull’ingranaggio a sinistra di Búho Link.

**v20** &nbsp; Búho resta nella barra dei menu e nasconde la sua icona nel Dock per impostazione predefinita. Per mostrarla, fai clic sul gufo e deseleziona Opzioni → Nascondi dal Dock.

**v19** &nbsp; In Rapporti trovi fino a 30 giorni di eventi, minime e massime di oggi, batterie ed esportazione PDF. In Opzioni trovi lingua, avvisi e connessioni.

**v18** &nbsp; Il gufo ti saluta all’avvio, dorme di notte e si sveglia in caso di avviso. Fai clic sul gufo nel pannello per vedere gli eventi di oggi e ieri.

**v17** &nbsp; Scegli avvisi di apertura e chiusura separati per porte e finestre. La vibrazione ha un interruttore dedicato.

**v16** &nbsp; Scegli la lingua per bandiera e nome dal pannello o dalla barra dei menu.

**v15** &nbsp; Configura gli avvisi e scegli il Mac preferito per le richieste a Tuya. Liquid Glass è disattivato per impostazione predefinita. [Liquid Glass](Screenshots/glass.png) · [PDF (ES)](https://github.com/kaoskinkae/buho/releases/download/v15/Buho-Link-3-Mac.pdf)

</details>

Controlla il conto alla rovescia per temperatura e umidità, visualizza le ultime letture salvate all’avvio e cerca gli aggiornamenti dal menu del gufo.

**Búho Link** &nbsp; Attiva Búho Link su ogni Mac con le stesse chiavi Tuya per condividere letture e cronologia in rete locale.

## Funzioni

- Due schede: temperatura/umidità, e porte, movimento, vibrazione e acqua.
- Grafici di oggi, settimana, mese e anno.
- Avvisi rossi di batteria scarica e vista su iPhone col Wi-Fi di casa e PIN.
- Sei lingue e avviso di nuova versione da questo repository, installabile con un clic.

## Installazione

Estrai **Buho-Swift.zip**, sposta **Buho Swift.app** in Applicazioni e aprila. Cerca il gufo nella barra dei menu.

## Collegare i sensori SmartLife

1. Crea un progetto Cloud su [platform.tuya.com](https://platform.tuya.com) (data center: **Central Europe**) con **IoT Core**.
2. Devices → Link App Account → Add App Account, poi scansiona il QR con SmartLife.
3. Nell’app premi **⚙️ Chiavi** e incolla Access ID e Access Secret.

Chiavi e cronologia restano sul tuo Mac.

## Da sapere

- **Non è un allarme**: legge ogni pochi minuti e solo col Mac attivo. Lascia attivi gli avvisi di SmartLife.
- La cronologia parte dall’installazione (Tuya conserva circa 7 giorni).
- Il piano di prova Tuya scade e va esteso sul loro sito.

---

<p align="center"><a href="https://github.com/kaoskinkae/buho/releases">Novità</a> · <a href="Swift/">Swift / Xcode</a> · <a href="https://github.com/kaoskinkae/buho/issues/new">Segnala un problema</a></p>

<p align="center">Creato da <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Aiuto col codice · <strong>Codex</strong> (prima Claude)</p>
