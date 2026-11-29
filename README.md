# PocketDock

Un dock de accesos directos para tu Mac que vive en tu iPhone, como un macro pad o Stream Deck.

## Estructura

```
PocketDock/
├── PocketDock.xcodeproj        # Proyecto de Xcode
├── Config/                     # Info.plist con claves que no caben en build settings
├── Packages/PocketDockKit/     # Código compartido: modelos y protocolo de red
├── Apps/Mac/                   # App de barra de menú: anuncia la Mac y ejecuta acciones
└── Apps/iOS/                   # App del iPhone: cuadrícula de botones
```

## Cómo funciona

1. La app de Mac abre un servidor TCP y se anuncia por Bonjour como `_pocketdock._tcp`.
2. El iPhone busca ese servicio en la red local y se conecta (solo, si hay una sola Mac).
3. Los mensajes viajan como JSON con un prefijo de 4 bytes que indica el largo (`MessageChannel`).
4. Al conectarse, el iPhone pide la lista de apps instaladas (con íconos) para armar botones.
5. Tocar un botón manda `.run(acción)` y la Mac la ejecuta (`ActionRunner`).

La primera vez, la Mac muestra un código de 6 dígitos en la barra de menú y el iPhone lo pide.
Si es correcto, la Mac entrega un token que el iPhone guarda en el Keychain; las siguientes
conexiones entran solas. Tres intentos fallidos cortan la conexión. Desde el menú de la Mac
se puede "Olvidar" un dispositivo.

Para agregar un tipo de acción nuevo: agrega un caso a `DockAction` en `PocketDockKit` y
manéjalo en `ActionRunner`.

## Correr el proyecto

```sh
open PocketDock.xcodeproj
```

- Corre `PocketDockMac` (aparece un ícono en la barra de menú) y luego `PocketDock` en tu iPhone,
  conectado a la misma red Wi-Fi. Acepta el permiso de red local en ambos.

Tests del paquete compartido:

```sh
cd Packages/PocketDockKit && swift test
```

## Pendiente

- [x] Emparejamiento con código de 6 dígitos (token en Keychain del iPhone, hash en la Mac)
- [ ] Cifrar la conexión (TLS con clave derivada del emparejamiento): hoy el tráfico va en claro por la red local
- [ ] Acciones: combinaciones de teclas (permiso de Accesibilidad), Atajos de Apple, control de media
- [ ] Reordenar botones, páginas y carpetas
- [ ] Panel flotante en la Mac con atajo de teclado
- [ ] Perfiles por app activa, widget

## Versión 2

- [ ] App de Apple Watch: botones favoritos sincronizados desde el iPhone. El reloj no puede
      conectarse directo a la Mac (watchOS limita Network.framework y Bonjour), así que manda
      los comandos al iPhone por WatchConnectivity y el iPhone los reenvía. Hay que validar la
      latencia con la app del iPhone en segundo plano.
