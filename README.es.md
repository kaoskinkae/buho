![Buho](Header.svg)

<p align="center">Creado por <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Ayuda con el código · <strong>Codex</strong> (antes Claude)</p>

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md)

**macOS 14+ · Intel · Apple silicon**

Tus sensores de casa en el Mac: temperatura, humedad, puertas, agua y baterías.

**[Buho-Swift.zip](https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip)** · [Swift / Xcode](Swift/) · [Releases](https://github.com/kaoskinkae/buho/releases) · [Changelog](CHANGELOG.md) · [Issues](https://github.com/kaoskinkae/buho/issues/new)

![Captura con datos de ejemplo](Screenshots/panel.png)

*Captura con datos de ejemplo*

## Funciones

- Dos pestañas: temperatura/humedad, y puertas, movimiento, vibración y agua.
- Gráficas de hoy, semana, mes y año en curso.
- Avisos rojos de batería baja y vista en el iPhone por el wifi de casa con PIN.
- Seis idiomas y aviso de versión nueva desde este repositorio, que se instala con un clic.

## Instalación

Descomprime **Buho-Swift.zip**, mueve **Buho Swift.app** a Aplicaciones y ábrela. Busca el búho en la barra de menús. Usa una sola versión a la vez para evitar duplicar las consultas a Tuya.

### Python · [Buho.zip](https://github.com/kaoskinkae/buho/raw/main/Buho.zip) · macOS Tahoe / Intel

1. Instala Python 3 desde [python.org](https://www.python.org/downloads/macos/).
2. Descomprime y arrastra **Buho.app** a Aplicaciones.
3. Ábrela. No está firmada: Ajustes del Sistema → Privacidad y seguridad → **Abrir igualmente**.
4. La primera vez necesita Internet y tarda unos minutos.

## Conectar tus sensores SmartLife

1. Crea un proyecto Cloud en [platform.tuya.com](https://platform.tuya.com) (centro de datos: **Central Europe**) con **IoT Core**.
2. Devices → Link App Account → Add App Account, y escanea el QR con SmartLife.
3. En la app, pulsa **⚙️ Claves** y pega el Access ID y el Access Secret.

Las claves y el historial se quedan en tu Mac.

## A tener en cuenta

- **No es una alarma**: lee cada pocos minutos y solo con el Mac despierto. Deja activados los avisos de SmartLife.
- El historial empieza al instalarla (Tuya conserva unos 7 días).
- El plan de prueba de Tuya caduca y hay que ampliarlo en su web.
