# AN STUPID RACE

**Tagline:** Build stupid. Race anyway.
**Pitch:** Un juego multijugador caótico de construcción y carreras de vehículos. Los jugadores tienen 5 minutos para construir el vehículo más ridículo posible, 1 minuto para probarlo, 1 minuto para arreglarlo desesperadamente, y luego corren con la decisión de ingeniería que hayan tomado.

Motor: **Godot 4.3**, solo GDScript.

Nota de idioma: hablamos en español. Los textos de UI/gameplay dentro del juego pueden quedar en inglés (es el idioma en el que está pensado el humor y el naming), salvo que se indique lo contrario.

## Filosofía de diseño (innegociable, chequear cada decisión contra esto)

- DIVERSIÓN > REALISMO
- SIMPLICIDAD > COMPLEJIDAD
- CREATIVIDAD DEL JUGADOR > BUILDS ÓPTIMOS
- CAOS > EJECUCIÓN PERFECTA
- MOMENTOS > SIMULACIÓN

Esto NO es un simulador realista de vehículos. Es una máquina para generar momentos graciosos entre amigos ("SE ME SALIÓ UNA RUEDA", "¿CÓMO GANASTE CON ESO?"). Los vehículos absurdos (una banana con ruedas, una silla con motor, un piso con ruedas) tienen que ser genuinamente construibles y genuinamente manejables, aunque sea mal.

El tono del humor en UI/textos debe ser seco, absurdo, autoconsciente — pero no constante. La mayor parte de la comedia debe surgir de la física y de las decisiones de los jugadores, no de chistes escritos. Ejemplo de tono: "BUILD YOUR STUPID VEHICLE", "TEST YOUR TERRIBLE DECISION", "SOMEHOW YOU WON."

## Principio de desarrollo

**PRIMERO QUE FUNCIONE. DESPUÉS QUE ESTÉ BIEN. DESPUÉS QUE SEA RÁPIDO.**

Nada de optimización prematura ni sobre-arquitectura, y nada de backend antes de comprobar que el core gameplay es divertido. Construir primero offline/single-player; agregar multiplayer solo cuando el loop solo ya funcione.

## Core game loop

```
LOBBY → BUILD (5 min) → TEST (1 min) → MODIFY (1 min) → LOCK → RACE → RESULTADOS → siguiente ronda
```

- **Build**: drag & drop de piezas sobre un chassis; las piezas se auto-ajustan a sockets compatibles. Nada de posicionamiento manual con coordenadas 3D.
- **Test**: 1 min en una pista chica para descubrir si el vehículo realmente funciona.
- **Modify**: 1 min de cambios de emergencia de vuelta en el taller.
- **Lock**: el vehículo queda congelado, no se puede editar más durante la carrera.
- **Race**: pista arcade llena de obstáculos y caos; se espera daño, pérdida de piezas, vuelcos, explosiones.
- **Resultados**: no solo 1ro/2do/3ro — incluir premios graciosos (Most Stupid Vehicle, Biggest Explosion, Lost a Wheel, Longest Jump, Worst Engineering, Best Banana, etc).

## Sistema de construcción / sockets

Vehículo = piezas modulares conectadas a sockets nombrados en un chassis (base):

```
Chassis (Base)
├── ENGINE_SOCKET
├── STEERING_SOCKET
├── SEAT_SOCKET
├── BRAKE_SOCKET
├── PROPULSION_SOCKET
├── SUSPENSION_SOCKET
├── WHEEL_SOCKET_FRONT_LEFT / FRONT_RIGHT / REAR_LEFT / REAR_RIGHT
├── BODY_SOCKET
└── ACCESSORY_SOCKET[]
```

`BRAKE_SOCKET` y `SUSPENSION_SOCKET` son módulos globales (afectan las 4 ruedas por igual) para mantener esto simple — no per-wheel salvo que el gameplay lo pida más adelante.

- Las piezas son **data-driven** (Godot `Resource` / `.tres`), no hardcodeadas por pieza en el código de gameplay. Un recurso `PartDefinition` guarda: id, display_name, category, mass, durability, engine_power, torque, grip, drag, size, attachment_types, visual_scene, physics_properties, rarity, y un texto de personalidad/flavor.
- Agregar una pieza nueva debería ser sobre todo agregar datos + un modelo, no código nuevo. Ver [ASSET_PIPELINE.md](ASSET_PIPELINE.md) para el convenio exacto de carpetas al bajar un asset nuevo.
- Los tipos de conexión (ej. `BODY_TOP`, `BODY_FRONT`, `BODY_REAR`, `ENGINE`, `STEERING`, `SEAT`, `BRAKE`, `PROPULSION`, `SUSPENSION`, `WHEEL`, `ACCESSORY`) determinan compatibilidad de sockets. Esto le da al jugador la *sensación* de libertad total mientras la implementación se mantiene acotada y manejable.
- Arrastrar cerca de un socket compatible → detectar compatibilidad → preview → auto ajustar posición/rotación → soltar para conectar.
- Cada pieza tiene además una línea de **personalidad** (texto con voz propia, ej. "It's a banana. We don't know why it works as a body either.") — no solo stats. Ver [PARTS_CATALOG.md](PARTS_CATALOG.md).

### Categorías de piezas

**Obligatorias** (si falta una, el vehículo no debería andar — y eso tiene que ser gracioso y notorio):
`base` (plataforma/chassis) · `wheels` · `steering` · `seats` · `engines` · `propulsion` · `brakes`

**Secundarias** (cambian comportamiento/look, pero no son bloqueantes):
`bodies` · `suspension` · `accessories`

El catálogo completo de piezas por categoría (~200 ideas a largo plazo, banco de ideas y guía de naming/tono) vive en [PARTS_CATALOG.md](PARTS_CATALOG.md). Ese documento NO es el scope del MVP — es la visión completa del sistema.

### Piezas del MVP (no superar esto hasta que las fases 1-4 estén andando)
- Base: Basic Floor, Small Kart Chassis, Tubular Chassis
- Ruedas: Small / Normal / Big
- Dirección: Kart Wheel, Bicycle Handlebar
- Asiento: Kart Seat, Office Chair
- Motores: Small / Normal / Big
- Propulsión: Normal Exhaust, Rocket
- Frenos: Standard Brakes, None
- Body: Box, Banana, Chair
- Accesorios: Bumper, Spoiler, Rocket, Propeller

Meta para el MVP: 20–30 piezas en total, no cientos. Priorizar cubrir las 7 categorías obligatorias con 2-3 opciones cada una antes de invertir en variedad de piezas secundarias.

### Pool de piezas por partida (diseño futuro, no MVP)

Cada partida podría entregar un subconjunto aleatorio del catálogo en vez de mostrar todas las piezas siempre — fuerza a improvisar en vez de converger a un build óptimo fijo. Es responsabilidad del futuro `BuildManager` (Fase 2/4). No implementar hasta que el catálogo fijo chico del MVP esté probado como divertido; ver detalle en [PARTS_CATALOG.md](PARTS_CATALOG.md).

## Física

Arcade, no realista. El vehículo debe acelerar, frenar, girar, derrapar, saltar, volcar, recibir daño, perder ruedas, romper piezas. Las stats de las piezas se contraponen entre sí, por ejemplo:

- Motor grande: +potencia +aceleración +velocidad, −estabilidad, +peso
- Rueda chica: +aceleración, −velocidad máxima, −estabilidad
- Rueda gigante: +paso sobre obstáculos +estabilidad, −aceleración, +peso

La destrucción (ruedas que salen volando, piezas que se desprenden, vuelcos, explosiones) debe ser visualmente divertida, no físicamente precisa.

## Multiplayer (fase posterior, pero diseñar pensando en esto desde ahora)

Objetivo: 2–8 jugadores (idealmente 4–8). Autoritativo del lado del servidor. Multiplayer de alto nivel de Godot sobre ENet, servidor dedicado headless. El servidor controla el estado de partida, fases/timers, checkpoints, resultados — nunca confiar en el estado que reporta el cliente. Mantener estas responsabilidades separadas en el código:

```
GAMEPLAY LOCAL | ESTADO DE RED | AUTORIDAD DEL SERVIDOR | PRESENTACIÓN DEL CLIENTE
```

División sugerida de managers (no crear managers solo por crear arquitectura — solo si se justifican): `GameManager`, `MatchManager`, `BuildManager`, `VehicleManager`, `RaceManager`, `PlayerManager`, `NetworkManager`.

Sin backend custom para el MVP (sin cuentas, economía, marketplace, servicio de matchmaking). Si el juego demuestra que es divertido más adelante, evaluar Nakama + PostgreSQL para persistencia/cuentas/inventario — no antes.

## Estilo visual

3D, estilizado, cartoon, low-poly, colorido, exagerado. Cada pieza debe leerse instantáneamente por lo que es (una banana se ve como banana, un motor sobredimensionado se ve absurdamente grande). Nada de realismo.

## Estructura del proyecto

```
res://
├── assets/
│   ├── models/parts/{base,wheels,steering,seats,engines,propulsion,brakes,bodies,suspension,accessories}/
│   ├── textures/
│   ├── materials/
│   ├── audio/{engines,sfx,music}/
│   └── ui/
├── data/
│   ├── parts/{base,wheels,steering,seats,engines,propulsion,brakes,bodies,suspension,accessories}/
│   ├── vehicles/
│   └── tracks/
├── prefabs/
│   ├── parts/{base,wheels,steering,seats,engines,propulsion,brakes,bodies,suspension,accessories}/
│   ├── vehicles/
│   └── obstacles/
├── scenes/{main,workshop,vehicle,race,ui,world}/
├── scripts/{core,vehicle,construction,race,multiplayer,ui}/
├── addons/  ← gevp (Godot Easy Vehicle Physics), godot_ai, terrain_3d, road-generator
└── tests/
```

Cada categoría de pieza tiene su carpeta espejo en `assets/models/parts/`, `data/parts/` y `prefabs/parts/`. Ver [ASSET_PIPELINE.md](ASSET_PIPELINE.md) para el flujo exacto al agregar una pieza (asset crudo → `PartDefinition` → prefab instanciable), y [PARTS_CATALOG.md](PARTS_CATALOG.md) para el catálogo completo de piezas por categoría.

Estado actual real (revisar antes de asumir que una fase no empezó):
- `scenes/main/Main.tscn`, `scripts/core/Main.gd`
- `scenes/vehicle/Vehicle.tscn`, `scripts/vehicle/VehicleController.gd` (controller propio sobre `VehicleBody3D`, Fase 1 temprana)
- `scenes/vehicle/VehicleCamera.tscn`, `scripts/vehicle/VehicleCamera.gd`
- `scenes/world/TestTrack.tscn`
- `scenes/ui/DebugHUD.tscn`, `scripts/ui/DebugHUD.gd`
- `addons/gevp` — addon de física de vehículos (raycar, MIT) instalado como reemplazo candidato del controller propio; todavía no integrado en `Main.tscn`. Trae sus propios inputs (`Throttle`, `Brakes`, `Steer Left/Right`, `Handbrake`, etc., ya agregados al Input Map) y requiere `physics/common/physics_ticks_per_second=120` (ya seteado).
- `addons/godot_ai` — servidor MCP embebido en el editor, conectado como servidor MCP `godot-ai`.
- **Flujo de arranque actual**: `run/main_scene` apunta a `scenes/main/MainMenu.tscn` (no a `Main.tscn`). Flujo: `MainMenu` (botón PLAY, más un botón "DEBUG: VEHICLE TEST" que carga `Main.tscn` directo) → `Loading` (sortea 8 de los 100 containers) → `ContainerSelect` (8 containers ciegos, 20s para elegir uno, auto-pick random si se acaba el tiempo) → `Garage`. Scripts en `scripts/ui/{MainMenu,LoadingScreen,ContainerSelect,Garage}.gd`.
- **`Garage` es un wizard de armado guiado**, no free drag&drop todavía: recorre las categorías del container elegido una por una ("SELECT YOUR WHEELS" → elegís entre las opciones que trajo el container → aparece en el vehículo con un parpadeo tipo teletransporte → flecha "NEXT" → siguiente categoría), en orden `base → wheels → steering → seats → engines → propulsion → brakes → bodies → suspension → accessories` (salta las categorías que el container no trajo). Elegir un tipo de rueda llena las 4 esquinas automáticamente. Al terminar muestra "BUILD COMPLETE." — no hay a dónde ir todavía (no existe Test/Race).
- **Primer uso real del sistema de sockets**: `prefabs/parts/base/base_wooden_floor.tscn` tiene 12 `Marker3D` nombrados igual que el diagrama de sockets de más abajo (`ENGINE_SOCKET`, `WHEEL_SOCKET_FRONT_LEFT`, etc. — ver el prefab para las posiciones exactas). `scripts/construction/VehicleSockets.gd` mapea cada categoría al/los socket(s) donde parentear su pieza (`scripts/construction/PartAttacher.gd` hace el attach real, compartido entre el Garage y el vehículo manejable). Toda futura pieza de `base` con asset real necesita estos mismos 12 markers para que el wizard funcione con ella.
- **El último paso del wizard dice FINISH** (en vez de "NEXT ->") y arma un vehículo **manejable de verdad**: `scripts/vehicle/VehicleBuilder.gd` construye en runtime un `Vehicle`/`Wheel` del addon `gevp` (RigidBody3D + 4 RayCast3D) a partir de las piezas elegidas, usando los mismos sockets del base para ubicar las ruedas, y lo suelta en `scenes/race/RaceTest.tscn` (instancia `scenes/world/TestTrack.tscn` en su `SpawnPoint`, cámara y HUD reusados de Fase 1). Simplificación deliberada: solo el radio de rueda sale de la pieza elegida — el resto de las stats de `Vehicle` (motor, steering, drivetrain) quedan en los defaults de fábrica de `gevp`; conectar `PartDefinition.engine_power/grip/etc.` de verdad es trabajo futuro, no de este pase.
- `scripts/ui/DebugHUD.gd` tipa su referencia de vehículo como `RigidBody3D` (no `VehicleBody3D`) a propósito, para servir tanto al controller de Fase 1 (`VehicleBody3D extends RigidBody3D`) como al `Vehicle` de `gevp`.
- **Capa de datos de piezas (arranque mínimo de Fase 2)**: `scripts/construction/{PartCategories,PartDefinition,ContainerDefinition,ContainerPoolGenerator}.gd`. ~39 `PartDefinition` placeholder en `data/parts/<categoría>/` (sin modelo/`visual_scene` todavía) y **100 `ContainerDefinition` balanceados** ya generados en `data/containers/pool/` (scores 23.4–27.75, media 25.46 — dentro de la banda ±10% buscada). Ver [PARTS_CATALOG.md](PARTS_CATALOG.md) (sección "pool de piezas por partida") y [ASSET_PIPELINE.md](ASSET_PIPELINE.md).
- **Autoload `MatchState`** (`scripts/core/MatchState.gd`) — guarda `containers_in_play` (los 8 sorteados) y `player_container` (el elegido). Ojo: los scripts de UI lo referencian vía `get_node("/root/MatchState")` en vez del identificador global `MatchState` directo — en esta sesión, agregar el autoload a través de la tool MCP `autoload_manage` no refrescó el análisis estático de GDScript del editor ya abierto (seguía tirando "Identifier not found: MatchState" aunque el autoload estaba bien registrado en `project.godot`). `get_node()` evita depender de eso. Si en una sesión futura con el editor recién abierto el identificador global `MatchState` sí resuelve bien, se puede simplificar a la forma directa.
- Carpetas de `assets/`, `data/`, `prefabs/parts/` ya creadas (vacías salvo lo de arriba, con `.gitkeep`) siguiendo la taxonomía de categorías de arriba, listas para recibir assets.

Esto corresponde a trabajo temprano en curso de la **Fase 1 — Vehicle Prototype** (física del vehículo) con un adelanto puntual y acotado de **Fase 2 — Build System** (containers + datos de piezas mínimos), ver contexto completo en el plan `elegant-skipping-pixel` si hace falta.

## Roadmap / fases

1. **Vehicle prototype** — vehículo manejable, ruedas, motor, cámara, pista de prueba básica con rampas/colisiones. Objetivo: comprobar que la física de manejo es divertida.
2. **Build system** — taller, inventario de piezas, drag & drop, sockets, auto-attach, quitar/reemplazar piezas, preview.
3. **Physics/damage** — masa, estabilidad, daño, piezas y ruedas desprendibles/destructibles, vuelcos.
4. **Game loop** — Build 5:00 → Test 1:00 → Modify 1:00 → Race → Resultados, todo conectado end to end.
5. **Multiplayer** — host/client, lobby, sync de jugadores y vehículos, sync de fases de partida, sync de carrera, resultados.
6. **Dedicated server** — servidor headless de Godot, manejo de conexión/desconexión, deployment básico.
7. **Polish** — UI, VFX, audio, animaciones, efectos de cámara, partículas, menús.

No saltar a una fase posterior antes de que la actual esté demostrablemente funcionando y sea divertida. No construir monetización, marketplace real, ranking global, matchmaking, chat de voz, ni cientos de piezas/pistas antes de que el core loop (fases 1–4) funcione.

## Convenciones de código

- GDScript, Godot 4.x, scripts modulares y legibles. Comentar solo cuando el *por qué* no sea obvio.
- Evitar: scripts gigantes que hacen de todo, singletons innecesarios, dependencias circulares, lógica duplicada, valores mágicos, hardcodear piezas específicas en el código de gameplay (las piezas deben seguir siendo data-driven).
- Usar señales de Godot cuando tenga sentido.
- Las herramientas de debug (detrás de un flag de debug) deberían soportar: mostrar sockets, mostrar colisiones/centro de masa, mostrar velocidad/stats, resetear vehículo, agregar piezas rápido, saltar fases de partida, cambiar timers.
- Mantener tests mínimos pero presentes para: creación de vehículo, colocación de piezas, compatibilidad de sockets, eliminación de piezas, cálculo de stats, daño, desprendimiento de ruedas, transición de fases de partida, sync de multiplayer.

## Cómo espero que trabajemos

Al implementar una fase: explicar qué se construyó, cómo probarlo manualmente, señalar problemas conocidos, y proponer el siguiente paso — no solo decir "listo". No avanzar a multiplayer/backend complejo antes de que el core loop offline esté probado como divertido. Cuando una decisión de diseño no esté especificada, elegir la opción más simple que un dev indie solo pueda mantener.
