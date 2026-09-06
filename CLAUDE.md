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

- **Build**: drag & drop de piezas sobre el placeholder de la base; cada pieza queda exactamente donde el jugador la suelta (verde = válido, rojo = fuera del área o pisando otra pieza), no en una posición predefinida.
- **Test**: 1 min en una pista chica para descubrir si el vehículo realmente funciona.
- **Modify**: 1 min de cambios de emergencia de vuelta en el taller.
- **Lock**: el vehículo queda congelado, no se puede editar más durante la carrera.
- **Race**: pista arcade llena de obstáculos y caos; se espera daño, pérdida de piezas, vuelcos, explosiones.
- **Resultados**: no solo 1ro/2do/3ro — incluir premios graciosos (Most Stupid Vehicle, Biggest Explosion, Lost a Wheel, Longest Jump, Worst Engineering, Best Banana, etc).

## Sistema de construcción — artesanal, "todo pega con todo" (REDISEÑO, ver estado de implementación más abajo)

Cambio de paradigma respecto al sistema viejo (pieza terminada por categoría, footprint de base fijo, una sola pieza activa por categoría): ahora el jugador es un artesano que arma su vehículo desde materiales crudos, más parecido a un juego de construir puentes (tipo Poly Bridge) cruzado con demolition derby — armás tu estructura y la física decide si aguanta correr, frenar y chocar.

- **Todo pega con todo.** No hay sockets, no hay footprint de base predefinido, no hay "una pieza por categoría". Cualquier pieza se puede pegar a cualquier otra en cualquier punto de contacto. La categoría de una pieza ya no restringe con qué se puede combinar — es pegamento universal.
- **Ya no existe una categoría `base` con footprint fijo.** Qué es "la base" del vehículo lo decide el jugador con lo que le tocó: tablas puestas una al lado de la otra, una alfombra, un mueble, lo que sea. El container ya no entrega una pieza base terminada — entrega materiales crudos y arma vos la plataforma.
- **Las ruedas son un sub-ensamble: rueda + freno.** No vienen con freno integrado — si no le pegás un freno a una rueda, esa rueda nunca frena. Si el freno es demasiado fuerte, frena tan brusco que puede dañar o desarmar piezas cercanas. Frenar fuerte en las 4 ruedas deja de ser gratis: es una decisión de diseño con costo.
- **El motor sigue siendo una pieza única, ya armada.** No se construye desde sub-partes, llega completo del container. Es la excepción deliberada — no todo tiene que armarse a mano, solo lo que aporta el desafío de ingeniería (plataforma, ruedas+freno, y a futuro asiento/dirección).
- **La carrocería sigue siendo elección libre según lo que traiga el container** — no hay una lista fija de "bodies" predefinidos, es lo que te tocó y cómo decidiste pegarlo.
- El desafío central pasa de "elegí buenas piezas" a "armá algo que aguante": el vehículo tiene que poder correr, frenar, chocar, y potencialmente desarmarse en el choque — gana el último que sigue siendo funcional. Una plataforma mal armada, 3 ruedas en vez de 4, un freno mal puesto: todo eso tiene que fallar de forma visible y graciosa, nunca en silencio.
- **Los containers siguen funcionando igual que antes**: pool ciego, se sortean 8 de ~100, el jugador elige 1 a ciegas con timer. Lo que cambia es el contenido — en vez de una pieza terminada por categoría obligatoria, el container entrega una mezcla de materiales crudos (tablas, ruedas, frenos) y algunas piezas ya armadas (motor).
- Los tiempos del loop no cambian: **5 minutos de build**, igual que hoy.
- Las piezas siguen siendo **data-driven** (`PartDefinition` como `Resource`/`.tres`), no hardcodeadas en código de gameplay — esto no cambia con el rediseño, solo cambia qué información necesita guardar cada `PartDefinition` (puntos/reglas de pegado en vez de footprint + categoría exclusiva). Ver [ASSET_PIPELINE.md](ASSET_PIPELINE.md) para el convenio de carpetas (pendiente de actualizar al nuevo modelo).
- Cada pieza sigue teniendo su línea de **personalidad** (texto con voz propia) — no solo stats. Ver [PARTS_CATALOG.md](PARTS_CATALOG.md).

### Categorías (dirección tentativa, todavía no cerrada del todo)

Con "todo pega con todo" las categorías dejan de ser slots obligatorios de una sola pieza activa, y pasan a ser más una etiqueta de qué es cada material/pieza:

- **Se arma a mano desde sub-partes**: plataforma/base (lo que sea que uses de piso), ruedas+freno (por rueda), y a futuro asiento y dirección.
- **Ya armado, llega completo del container**: motor.
- **Elección libre según lo que trajo el container**: carrocería.

Falta definir con precisión qué sub-partes tiene un asiento o una dirección armados a mano, y qué pasa con propulsión/accesorios/suspensión en este esquema. Eso (y la actualización completa de [PARTS_CATALOG.md](PARTS_CATALOG.md) y [ASSET_PIPELINE.md](ASSET_PIPELINE.md), que hoy todavía describen el modelo viejo de footprint/categoría-única) queda como trabajo pendiente, no resuelto en esta pasada.

### Piezas del MVP — LISTA VIEJA, a rehacer contra el nuevo modelo

La lista de piezas terminadas por categoría (Basic Floor, Small Kart Chassis, Standard Brakes, etc.) que vivía acá corresponde al sistema viejo de footprint fijo y ya no aplica tal cual — con "todo pega con todo" no hay una pieza "Basic Floor" ni una pieza "Standard Brakes" como bloque cerrado, sino materiales crudos (tablas, rueda, freno) que se combinan libremente. Rehacer esta lista es parte del trabajo pendiente de PARTS_CATALOG.md, no de esta pasada.

### Estado de la implementación de este rediseño

**Esto es la dirección de diseño nueva, todavía NO implementada.** El código actual (`scripts/ui/Garage.gd`, `scripts/construction/VehicleBuilder.gd`, `PartDefinition` con categorías obligatorias + footprint de base) sigue siendo el sistema viejo descripto arriba como reemplazado. No asumir que ya está hecho solo porque quedó documentado acá — cuando se implemente, actualizar tanto esta sección como "Estado actual real" más abajo.

### Pool de piezas por partida (diseño futuro, no MVP)

Cada partida podría entregar un subconjunto aleatorio del catálogo en vez de mostrar todas las piezas siempre — fuerza a improvisar en vez de converger a un build óptimo fijo. Es responsabilidad del futuro `BuildManager` (Fase 2/4). No implementar hasta que el catálogo fijo chico del MVP esté probado como divertido; ver detalle en [PARTS_CATALOG.md](PARTS_CATALOG.md).

## Física

Arcade, no realista. El vehículo debe acelerar, frenar, girar, derrapar, saltar, volcar, recibir daño, perder ruedas, romper piezas. Las stats de las piezas se contraponen entre sí, por ejemplo:

- Motor grande: +potencia +aceleración +velocidad, −estabilidad, +peso
- Rueda chica: +aceleración, −velocidad máxima, −estabilidad
- Rueda gigante: +paso sobre obstáculos +estabilidad, −aceleración, +peso
- Freno fuerte pegado a una rueda: +frenada, −estabilidad de esa rueda, riesgo de dañar/desarmar piezas pegadas cerca por la frenada brusca. Rueda sin freno pegado: nunca frena.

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
- **`Garage` es colocación libre, no un wizard paso-a-paso**: primero se elige la `base` por click (define el placeholder y ancla todo lo demás), después todas las piezas del container elegido aparecen juntas como fichas arrastrables (`scripts/ui/PartDragChip.gd`) — el jugador las suelta donde quiera sobre la base. `scripts/ui/Garage.gd` hace el raycast cámara→plano-a-la-altura-de-apoyo para saber dónde cayó cada drop, chequea colisión circular (`PartDefinition.placement_radius`) contra lo ya colocado, tiñe de verde/rojo en tiempo real (`material_overlay`, no destructivo), y permite volver a agarrar y mover cualquier pieza ya puesta. Categorías no-rueda: una sola pieza activa por categoría (soltar otra reemplaza la anterior). Ruedas: hasta 4, rol delantera/trasera-izq/der inferido por cuadrante, no por socket. FINISH se habilita solo con las categorías obligatorias completas (las 4 ruedas incluidas).
- **`VehicleBuilder.gd`** arma el vehículo **manejable de verdad** a partir de lo que se coloca en el Garage: reconstruye un `Vehicle`/`Wheel` del addon `gevp` (RigidBody3D + 4 RayCast3D) usando las posiciones exactas elegidas (no sockets), y lo suelta en `scenes/race/RaceTest.tscn` (instancia `scenes/world/TestTrack.tscn` en su `SpawnPoint`, cámara y HUD reusados de Fase 1). Simplificación deliberada: solo el radio de rueda sale de la pieza elegida — el resto de las stats de `Vehicle` (motor, steering, drivetrain) quedan en los defaults de fábrica de `gevp`; conectar `PartDefinition.engine_power/grip/etc.` de verdad es trabajo futuro, no de este pase.
- **Los 12 `Marker3D` de `base_wooden_floor.tscn` (`ENGINE_SOCKET`, `WHEEL_SOCKET_FRONT_LEFT`, etc.) ya no los usa ningún script** — quedaron del sistema de sockets fijos, reemplazado por el placeholder + colisión libre de arriba. `VehicleSockets.gd` y `PartAttacher.gd` se borraron. Los markers en el prefab son inofensivos pero ya no hace falta replicarlos en piezas `base` nuevas (ver [ASSET_PIPELINE.md](ASSET_PIPELINE.md) actualizado).
- `scripts/ui/DebugHUD.gd` tipa su referencia de vehículo como `RigidBody3D` (no `VehicleBody3D`) a propósito, para servir tanto al controller de Fase 1 (`VehicleBody3D extends RigidBody3D`) como al `Vehicle` de `gevp`.
- **Capa de datos de piezas (arranque mínimo de Fase 2)**: `scripts/construction/{PartCategories,PartDefinition,ContainerDefinition,ContainerPoolGenerator}.gd`. ~39 `PartDefinition` placeholder en `data/parts/<categoría>/` (sin modelo/`visual_scene` todavía) y **100 `ContainerDefinition` balanceados** ya generados en `data/containers/pool/` (scores 23.4–27.75, media 25.46 — dentro de la banda ±10% buscada). Ver [PARTS_CATALOG.md](PARTS_CATALOG.md) (sección "pool de piezas por partida") y [ASSET_PIPELINE.md](ASSET_PIPELINE.md).
- **Autoload `MatchState`** (`scripts/core/MatchState.gd`) — guarda `containers_in_play` (los 8 sorteados) y `player_container` (el elegido). Ojo: los scripts de UI lo referencian vía `get_node("/root/MatchState")` en vez del identificador global `MatchState` directo — en esta sesión, agregar el autoload a través de la tool MCP `autoload_manage` no refrescó el análisis estático de GDScript del editor ya abierto (seguía tirando "Identifier not found: MatchState" aunque el autoload estaba bien registrado en `project.godot`). `get_node()` evita depender de eso. Si en una sesión futura con el editor recién abierto el identificador global `MatchState` sí resuelve bien, se puede simplificar a la forma directa.
- Carpetas de `assets/`, `data/`, `prefabs/parts/` ya creadas (vacías salvo lo de arriba, con `.gitkeep`) siguiendo la taxonomía de categorías de arriba, listas para recibir assets.

Esto corresponde a trabajo temprano en curso de la **Fase 1 — Vehicle Prototype** (física del vehículo) con un adelanto puntual y acotado de **Fase 2 — Build System** (containers + datos de piezas mínimos), ver contexto completo en el plan `elegant-skipping-pixel` si hace falta.

## Roadmap / fases

1. **Vehicle prototype** — vehículo manejable, ruedas, motor, cámara, pista de prueba básica con rampas/colisiones. Objetivo: comprobar que la física de manejo es divertida.
2. **Build system** — taller, inventario de piezas, drag & drop, pegado universal ("todo pega con todo", ver sección de construcción arriba), quitar/reemplazar piezas, preview.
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
- Mantener tests mínimos pero presentes para: creación de vehículo, colocación de piezas, reglas de pegado pieza-a-pieza ("todo pega con todo"), eliminación de piezas, cálculo de stats, daño, desprendimiento de ruedas/frenos, transición de fases de partida, sync de multiplayer.

## Cómo espero que trabajemos

Al implementar una fase: explicar qué se construyó, cómo probarlo manualmente, señalar problemas conocidos, y proponer el siguiente paso — no solo decir "listo". No avanzar a multiplayer/backend complejo antes de que el core loop offline esté probado como divertido. Cuando una decisión de diseño no esté especificada, elegir la opción más simple que un dev indie solo pueda mantener.
