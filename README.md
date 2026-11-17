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

- [ ] Emparejamiento con código de 6 dígitos (hoy cualquier dispositivo en la red puede conectarse)
- [ ] Acciones: combinaciones de teclas (permiso de Accesibilidad), Atajos de Apple, control de media
- [ ] Reordenar botones, páginas y carpetas
- [ ] Panel flotante en la Mac con atajo de teclado
- [ ] Perfiles por app activa, widget

## Versión 2

- [ ] App de Apple Watch: botones favoritos sincronizados desde el iPhone. El reloj no puede
      conectarse directo a la Mac (watchOS limita Network.framework y Bonjour), así que manda
      los comandos al iPhone por WatchConnectivity y el iPhone los reenvía. Hay que validar la
      latencia con la app del iPhone en segundo plano.
