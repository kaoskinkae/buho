![Búho · SmartLife · macOS](Header.svg)

<p align="center"><a href="README.md">🇬🇧 English</a> · <a href="README.es.md">🇪🇸 Español</a> · <strong>🇫🇷 Français</strong> · <a href="README.de.md">🇩🇪 Deutsch</a> · <a href="README.it.md">🇮🇹 Italiano</a> · <a href="README.pt.md">🇵🇹 Português</a></p>

<h1 align="center">Votre maison dans la barre des menus</h1>
<p align="center">Comparez la température des pièces et vérifiez depuis votre Mac si une fenêtre est restée ouverte grâce à vos capteurs SmartLife.</p>
<p align="center">
  <strong><a href="https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip">↓ Télécharger Búho pour Mac</a></strong><br>
  <sub>v29 &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; Intel &amp; Apple silicon &nbsp; · &nbsp; SwiftUI</sub>
</p>

<p align="center">
  <a href="Screenshots/climate.png"><img src="Screenshots/climate.png" width="800" alt="Température et humidité par pièce"></a>
</p>

| Portes, mouvement et eau | Une semaine dans le salon |
| :---: | :---: |
| [![Portes, mouvement et eau](Screenshots/sensors.png)](Screenshots/sensors.png) | [![Une semaine dans le salon](Screenshots/history.png)](Screenshots/history.png) |

<p align="center"><sub>Interface en espagnol avec des données fictives. Cliquez sur une image pour l’agrandir.</sub></p>

## [Nouveautés de Búho v29](https://github.com/kaoskinkae/buho/releases/tag/v29)

**Consultez les appareils par connexion dans Options et les nouveautés dans une seule fenêtre.**

Dans Options → Appareils, dépliez une fiche pour consulter le modèle, la passerelle, l’état et les mesures disponibles. Un astérisque signale le Wi-Fi présumé.

Installez la mise à jour, ignorez la version ou demandez un rappel dans 24 heures. L’installation automatique est désactivée par défaut.

<p align="center"><a href="Screenshots/update29.png"><img src="Screenshots/update29.png" width="510" alt="Consultez les appareils par connexion dans Options et les nouveautés dans une seule fenêtre. (ES)"></a></p>

<details>
<summary>Versions précédentes</summary>

**v28** &nbsp; Bulles plus petites et message compact quand Búho est à jour.

**v27** &nbsp; Survolez une pièce pour voir les minima et maxima du jour et leurs horaires.

**v26** &nbsp; Courbe de batterie et autonomie estimée par pièce.

**v25** &nbsp; Le point rouge disparaît à l’ouverture du menu du hibou. Les alertes restent disponibles dans le centre des alertes. Le point revient à la prochaine alerte.

**v24** &nbsp; Les alertes apparaissent en premier et le point rouge disparaît à la consultation. Recherchez les mises à jour dans Options.

**v23** &nbsp; Consultez les nouveautés avant l’installation et les changements des versions précédentes.

**v22** &nbsp; Nouvelle fenêtre d’options et deux battements d’ailes à chaque nouvelle mesure.

**v21** &nbsp; Ouvrez les options depuis le panneau en cliquant sur la roue dentée à gauche de Búho Link.

**v20** &nbsp; Búho reste dans la barre des menus et masque son icône dans le Dock par défaut. Cliquez sur le hibou et décochez Options → Masquer dans le Dock pour la rétablir.

**v19** &nbsp; Rapports regroupe les incidents sur 30 jours, les températures extrêmes du jour, les piles et l’export PDF. Options regroupe la langue, les alertes et les connexions.

**v18** &nbsp; Le hibou vous salue au démarrage, dort la nuit et se réveille en cas d’alerte. Cliquez sur le hibou du panneau pour voir les incidents du jour et de la veille.

**v17** &nbsp; Réglez séparément les alertes d’ouverture et de fermeture des portes et des fenêtres. Les vibrations ont leur propre interrupteur.

**v16** &nbsp; Choisissez votre langue par son drapeau et son nom dans le panneau ou la barre des menus.

**v15** &nbsp; Configurez les alertes et choisissez le Mac prioritaire pour interroger Tuya. Liquid Glass est désactivé par défaut. [Liquid Glass](Screenshots/glass.png) · [PDF (ES)](https://github.com/kaoskinkae/buho/releases/download/v15/Buho-Link-3-Mac.pdf)

</details>

Suivez le compte à rebours avant le prochain relevé de température et d’humidité, retrouvez les dernières mesures au démarrage et recherchez les mises à jour depuis le menu du hibou.

**Búho Link** &nbsp; Activez Búho Link sur chaque Mac avec les mêmes clés Tuya pour partager les mesures et l’historique sur le réseau local.

## Fonctions

- Deux onglets : température/humidité, et portes, mouvement, vibration et eau.
- Graphiques du jour, de la semaine, du mois et de l’année.
- Alertes de pile faible et affichage sur iPhone en Wi-Fi maison avec PIN.
- Six langues et avis de nouvelle version depuis ce dépôt, installée en un clic.

## Installation

Décompressez **Buho-Swift.zip**, déplacez **Buho Swift.app** dans Applications et ouvrez-la. Cherchez le hibou dans la barre des menus.

## Connecter vos capteurs SmartLife

1. Créez un projet Cloud sur [platform.tuya.com](https://platform.tuya.com) (centre de données : **Central Europe**) avec **IoT Core**.
2. Devices → Link App Account → Add App Account, puis scannez le QR avec SmartLife.
3. Dans l’app, cliquez sur **⚙️ Clés** et collez l’Access ID et l’Access Secret.

Les clés et l’historique restent sur votre Mac.

## À savoir

- **Ce n’est pas une alarme** : lecture toutes les quelques minutes, Mac éveillé. Gardez les alertes SmartLife.
- L’historique commence à l’installation (Tuya garde environ 7 jours).
- L’offre d’essai Tuya expire et doit être prolongée sur leur site.

---

<p align="center"><a href="https://github.com/kaoskinkae/buho/releases">Nouveautés</a> · <a href="Swift/">Swift / Xcode</a> · <a href="https://github.com/kaoskinkae/buho/issues/new">Signaler un problème</a></p>

<p align="center">Créé par <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Aide au code · <strong>Codex</strong> (auparavant Claude)</p>
