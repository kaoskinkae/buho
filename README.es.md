![Búho · SmartLife · macOS](Header.svg)

<p align="center"><a href="README.md">🇬🇧 English</a> · <strong>🇪🇸 Español</strong> · <a href="README.fr.md">🇫🇷 Français</a> · <a href="README.de.md">🇩🇪 Deutsch</a> · <a href="README.it.md">🇮🇹 Italiano</a> · <a href="README.pt.md">🇵🇹 Português</a></p>

<h1 align="center">Tu casa en la barra de menús</h1>
<p align="center">Consulta la temperatura de cada habitación, comprueba si quedó una ventana abierta y revisa tus sensores SmartLife desde el Mac.</p>
<p align="center">
  <strong><a href="https://github.com/kaoskinkae/buho/releases/latest/download/Buho-Swift.zip">↓ Descargar Búho para Mac</a></strong><br>
  <sub>v29 &nbsp; · &nbsp; macOS 14+ &nbsp; · &nbsp; Intel &amp; Apple silicon &nbsp; · &nbsp; SwiftUI</sub>
</p>

<p align="center">
  <a href="Screenshots/climate.png"><img src="Screenshots/climate.png" width="800" alt="Temperatura y humedad por habitación"></a>
</p>

| Puertas, movimiento y agua | Una semana en el salón |
| :---: | :---: |
| [![Puertas, movimiento y agua](Screenshots/sensors.png)](Screenshots/sensors.png) | [![Una semana en el salón](Screenshots/history.png)](Screenshots/history.png) |

<p align="center"><sub>Capturas de la app en español con datos de ejemplo. Pulsa una imagen para ampliarla.</sub></p>

## [Novedades de Búho v29](https://github.com/kaoskinkae/buho/releases/tag/v29)

**Consulta los dispositivos por conexión en Opciones y revisa las novedades de varias versiones en una sola ventana.**

En Opciones → Dispositivos, despliega cada ficha para consultar el modelo, la pasarela, el estado y las lecturas disponibles. Un asterisco indica Wi-Fi estimado.

Puedes instalar la actualización, omitir esa versión o recibir un recordatorio en 24 horas. La instalación automática es opcional y viene desactivada.

<p align="center"><a href="Screenshots/update29.png"><img src="Screenshots/update29.png" width="510" alt="Consulta los dispositivos por conexión en Opciones y revisa las novedades de varias versiones en una sola ventana. (ES)"></a></p>

<details>
<summary>Versiones anteriores</summary>

**v28** &nbsp; Bocadillos más pequeños y aviso compacto cuando Búho está al día.

**v27** &nbsp; Pasa el ratón sobre una habitación para ver las mínimas y máximas de hoy y sus horas.

**v26** &nbsp; Gráfica de batería y estimación de autonomía por habitación.

**v25** &nbsp; El punto rojo desaparece al abrir el menú del búho. Las alertas siguen disponibles en el Centro de alertas. El punto vuelve cuando llega una alerta nueva.

**v24** &nbsp; Las alertas aparecen primero y el punto rojo desaparece al consultarlas. Busca actualizaciones desde Opciones.

**v23** &nbsp; Consulta las novedades antes de instalar y revisa los cambios de las versiones anteriores.

**v22** &nbsp; Nueva ventana de Opciones y dos aleteos al recibir una lectura nueva.

**v21** &nbsp; Abre Opciones desde el panel pulsando el engranaje a la izquierda de Búho Link.

**v20** &nbsp; Búho se queda en la barra superior y oculta su icono del Dock por defecto. Para recuperarlo, pulsa el búho y desmarca Opciones → Ocultar del Dock.

**v19** &nbsp; En Informes tienes hasta 30 días de incidencias, mínimas y máximas de hoy, baterías y exportación a PDF. En Opciones encontrarás el idioma, las alertas y las conexiones.

**v18** &nbsp; El búho te saluda al iniciar, duerme de noche y despierta con las alertas. Pulsa el búho del panel para consultar las incidencias de hoy y ayer.

**v17** &nbsp; Elige avisos de apertura y cierre por separado para puertas y ventanas. La vibración tiene su propio interruptor.

**v16** &nbsp; Elige el idioma por su bandera y nombre desde el panel o la barra de menús.

**v15** &nbsp; Configura el centro de alertas y elige qué Mac consulta Tuya. Liquid Glass es opcional y viene desactivado. [Liquid Glass](Screenshots/glass.png) · [PDF (ES)](https://github.com/kaoskinkae/buho/releases/download/v15/Buho-Link-3-Mac.pdf)

</details>

Consulta la cuenta atrás de temperatura y humedad, abre el panel con la última lectura guardada y busca actualizaciones desde el menú del búho.

**Búho Link** &nbsp; Activa Búho Link en cada Mac con las mismas claves de Tuya para compartir lecturas e historial en tu red local. [Guía de configuración](Swift/BUHO-LINK.es.md)

## Funciones

- Dos pestañas: temperatura/humedad, y puertas, movimiento, vibración y agua.
- Gráficas de hoy, semana, mes y año en curso.
- Avisos rojos de batería baja y vista en el iPhone por el wifi de casa con PIN.
- Seis idiomas y aviso de versión nueva desde este repositorio, que se instala con un clic.

## Instalación

Descomprime **Buho-Swift.zip**, mueve **Buho Swift.app** a Aplicaciones y ábrela. Busca el búho en la barra de menús.

## Conectar tus sensores SmartLife

1. Crea un proyecto Cloud en [platform.tuya.com](https://platform.tuya.com) (centro de datos: **Central Europe**) con **IoT Core**.
2. Devices → Link App Account → Add App Account, y escanea el QR con SmartLife.
3. En la app, pulsa **⚙️ Claves** y pega el Access ID y el Access Secret.

Las claves y el historial se quedan en tu Mac.

## A tener en cuenta

- **No es una alarma**: lee cada pocos minutos y solo con el Mac despierto. Deja activados los avisos de SmartLife.
- El historial empieza al instalarla (Tuya conserva unos 7 días).
- El plan de prueba de Tuya caduca y hay que ampliarlo en su web.

---

<p align="center"><a href="https://github.com/kaoskinkae/buho/releases">Novedades</a> · <a href="Swift/">Swift / Xcode</a> · <a href="https://github.com/kaoskinkae/buho/issues/new">Informar de un problema</a></p>

<p align="center">Creado por <a href="https://github.com/kaoskinkae"><strong>kaoskinkae</strong></a> · Ayuda con el código · <strong>Codex</strong> (antes Claude)</p>
