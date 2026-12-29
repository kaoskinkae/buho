# Búho Link · Mac preferente y alertas en la v15

Búho Link permite que varios Mac con el mismo proyecto de Tuya compartan lecturas e historial. Cada uno mantiene su propia base de datos. El enlace es opcional y viene apagado. Funciona sin iCloud.

## Preparar los equipos

1. Cierra la versión anterior en todos los Mac desde el menú del búho. Conserva una copia de la app anterior y de la carpeta `~/Library/Application Support/Buho` con Búho cerrado. Esa carpeta contiene credenciales. Guárdala en privado.
2. Abre la v15 en el primer equipo. Pulsa **Búho Link** en la parte inferior y actívalo.
3. Si el otro equipo ya tiene las mismas claves de Tuya, omite la transferencia. Si no las tiene, selecciona **Exportar**, escribe dos veces una contraseña única de al menos 12 caracteres y guarda el archivo `.buhokeys`.
4. Transfiere el archivo al segundo equipo. En la v15 abre **Búho Link → Importar**, introduce la contraseña y elige el archivo. La importación sustituye las claves y los ajustes de conexión. El PIN web y el historial quedan fuera del archivo.
5. Activa Link en el segundo Mac. Permite el acceso a la red local cuando macOS lo solicite. Ambos deben estar en la misma red, con Bonjour disponible. Pueden usar wifi o Ethernet.

## Mac preferente y alertas

Actualiza todos los equipos a la v15. En el que usas a diario activa **Búho Link → Preferir este Mac para consultar Tuya**. Deja esa opción apagada en los demás. Cuando el preferente se desconecta, otro toma el relevo. Si falla la consulta, el preferente vuelve a intentar asumirla pasados cinco minutos.

En **Centro de alertas → Reglas** puedes cambiar los umbrales de cada Mac. Por defecto avisa el que consulta Tuya. El retraso de puertas y desconexiones se comprueba al recibir lecturas, por lo que un aviso puede llegar después del tiempo marcado. La caída de temperatura se compara con una muestra de hace una hora, con cinco minutos de margen. Las reglas de temperatura, humedad, descenso y desconexión están inicialmente apagadas. **Esta sesión** conserva hasta 50 avisos mientras la app sigue abierta.

El menú del búho permite activar **Liquid Glass**. El diseño clásico viene seleccionado. La opción de macOS para reducir la transparencia tiene prioridad.

## Prueba de relevo

- Abre Búho Link en todos. Deben aparecer todos los nombres. Uno indica **Consulta Tuya** y el otro **Recibe datos**. La carga inicial puede tardar varios minutos.
- Cierra Búho en el que consulta Tuya. El otro debe pasar a **Consulta Tuya**. El enlace comprueba la conexión cada pocos segundos y descarta un equipo tras unos 15 segundos sin mensajes. Una consulta a Tuya puede tardar más.
- Tras una lectura nueva, vuelve a abrir el primer Búho. Espera a que termine el intercambio y compara las gráficas de los dos equipos.
- Si cada uno solo muestra **Este Mac**, revisa las claves, los permisos de red local de macOS y el aislamiento de clientes de la red. Una red de invitados puede impedir el descubrimiento.
- Para regresar al funcionamiento individual, desactiva Link en cada equipo. Las lecturas ya sincronizadas se conservan.

## Alcance de la sincronización

La comunicación utiliza Bonjour y TLS con una clave compartida derivada de las credenciales de Tuya. Cualquier equipo de la red local con esas mismas credenciales y Link activo puede participar. Usa esta función solo en redes de confianza. Las claves locales siguen en el archivo de configuración de la app. La contraseña protege el archivo de transferencia.

Se sincronizan los dispositivos presentes en el panel. Las filas con el mismo sensor, instante y campo conservan el primer valor local. Las lecturas tomadas en instantes distintos se conservan por separado. Si se corta el enlace, todos los Mac pueden consultar Tuya y consumir cuota simultáneamente. Con todos los Mac dormidos o apagados, Búho deja de consultar. Mantén activas las alertas de SmartLife.
