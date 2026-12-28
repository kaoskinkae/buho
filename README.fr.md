![Buho](Header.svg)

<p align="center">Créé par <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Aide au code · <strong>Codex</strong> (auparavant Claude)</p>

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · **🇫🇷 Français** · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md)

**macOS 14+ · Intel · Apple silicon**

Les capteurs de la maison sur votre Mac : température, humidité, portes, eau et piles.

**[Buho-Swift.zip](https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip)** · [Swift / Xcode](Swift/) · [Releases](https://github.com/kaoskinkae/buho/releases) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/kaoskinkae/buho/issues/new)

![Capture avec des données d’exemple](Screenshots/panel.png)

*Capture avec des données d’exemple*

## Fonctions

- Deux onglets : température/humidité, et portes, mouvement, vibration et eau.
- Graphiques du jour, de la semaine, du mois et de l’année.
- Alertes de pile faible et affichage sur iPhone en Wi-Fi maison avec PIN.
- Six langues et avis de nouvelle version depuis ce dépôt, installée en un clic.

## Installation

Décompressez **Buho-Swift.zip**, déplacez **Buho Swift.app** dans Applications et ouvrez-la. Cherchez le hibou dans la barre des menus. Utilisez une seule version à la fois.

### Python · [Buho.zip](https://github.com/kaoskinkae/buho/raw/main/Buho.zip) · macOS Tahoe / Intel

1. Installez Python 3 depuis [python.org](https://www.python.org/downloads/macos/).
2. Décompressez et glissez **Buho.app** dans Applications.
3. Ouvrez-la. Elle n’est pas signée : Réglages Système → Confidentialité et sécurité → **Ouvrir quand même**.
4. Le premier lancement nécessite Internet et dure quelques minutes.

## Connecter vos capteurs SmartLife

1. Créez un projet Cloud sur [platform.tuya.com](https://platform.tuya.com) (centre de données : **Central Europe**) avec **IoT Core**.
2. Devices → Link App Account → Add App Account, puis scannez le QR avec SmartLife.
3. Dans l’app, cliquez sur **⚙️ Clés** et collez l’Access ID et l’Access Secret.

Les clés et l’historique restent sur votre Mac.

## À savoir

- **Ce n’est pas une alarme** : lecture toutes les quelques minutes, Mac éveillé. Gardez les alertes SmartLife.
- L’historique commence à l’installation (Tuya garde environ 7 jours).
- L’offre d’essai Tuya expire et doit être prolongée sur leur site.
