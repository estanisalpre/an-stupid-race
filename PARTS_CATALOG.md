# Parts Catalog — AN STUPID RACE

Este documento es la referencia de diseño de **todas las categorías de piezas** que el juego debería soportar a largo plazo. Es la visión completa del sistema de construcción — no el scope del MVP. Para qué subconjunto construir primero, ver la sección "Piezas del MVP" en [CLAUDE.md](CLAUDE.md).

Carpetas en disco: cada categoría de acá abajo tiene su propia carpeta espejo en `assets/models/parts/<categoría>/`, `data/parts/<categoría>/` y `prefabs/parts/<categoría>/`. Ver [ASSET_PIPELINE.md](ASSET_PIPELINE.md) para cómo se agrega una pieza nueva paso a paso.

## Principio central

Cada pieza tiene dos cosas, no solo una:

1. **Stats mecánicas** (peso, estabilidad, agarre, potencia, etc.) — lo que afecta la física.
2. **Personalidad** — una línea de texto con voz propia, autoconsciente, que el jugador lee en el taller.

No queremos que esto se sienta como una hoja de Excel. Una banana como carrocería no necesita 6 stats justificando por qué es mala — necesita una frase:

> 🍌 **BANANA** — "It's a banana. We don't know why it works as a body either."

> 🚽 **TOILET** — "You know what? We're not asking questions."

> 🪑 **OFFICE CHAIR** — "Ergonomically designed. Aerodynamically... not so much."

> 🚀 **ROCKET** — "Fast."

> 🛑 **NO BRAKES** — "Good luck."

## Componentes obligatorios vs. secundarios

**Obligatorios** — determinan si el vehículo *funciona* en absoluto. Si falta uno, el resultado debería ser gracioso y notorio ("¿POR QUÉ NO FRENA?"), no un vehículo que simplemente no se puede armar.

1. Base / plataforma (chassis)
2. Ruedas
3. Dirección
4. Asiento
5. Motor
6. Propulsión (salida trasera)
7. Frenos

**Secundarios** — cambian el comportamiento y el look, pero un vehículo sin ellos sigue siendo un vehículo (aunque feo, o volador, o ambos).

8. Carrocería
9. Suspensión
10. Accesorios

## Sockets correspondientes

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

`BRAKE_SOCKET` y `SUSPENSION_SOCKET` son módulos globales (afectan las 4 ruedas por igual) para mantener esto simple — no hace falta un freno distinto por rueda. Se puede refinar a per-wheel más adelante si el gameplay lo pide.

---

## 1. 🛞 Ruedas — `wheels`

Mantener simple: 3 tamaños, cada uno con un trade-off claro.

| Pieza | Aceleración | Velocidad máx. | Agarre | Estabilidad | Paso sobre obstáculos | Peso |
|---|---|---|---|---|---|---|
| Small Wheel | ++ | − | − | − | − | − |
| Medium Wheel | = | = | = | = | = | = |
| Big Wheel | − | = | + | + | ++ | + |

## 2. 🏗️ Base / Plataforma — `base`

Acá sí conviene variar mucho — es lo que más define la silueta y el chiste del vehículo.

Wooden Floor · Metal Floor · Surfboard · Skateboard · Tricycle · 4-Wheel Platform · 6-Wheel Platform · Shopping Cart · Bed · Door · Pallet · Bathtub · Wheelbarrow · Barrel · Bench · Table · Sofa · Penny Board · Canoe · Industrial Platform

Ejemplos de personalidad/trade-off:
- **Surfboard** — larguísima y extremadamente inestable.
- **Shopping Cart** — "Perfectly reasonable." Peso medio, estabilidad baja, ruedas pequeñas incorporadas que empiezan a vibrar a velocidad.
- **Bathtub** — estabilidad alta, aerodinámica horrible.
- **Wheelbarrow** — una sola rueda adelante; gira increíble, se cae apenas frenás fuerte.

## 3. 🎮 Dirección — `steering`

Car Steering Wheel · Kart Wheel · Bicycle Handlebar · Motorcycle Handlebar · Joystick · Arcade Lever · Skateboard Bar · Boat Wheel · Shopping Cart Bar · Millstone Wheel · Frying Pan · Broomstick · Pirate Ship Helm · Tricycle Bar · Game Controller · Tiny Toy Wheel · Giant Wheel · Excavator Lever · Rope Handle · Banana 🍌

- **Banana Steering** — Precision: ⭐ · Style: ⭐⭐⭐⭐⭐

## 4. 🪑 Asiento — `seats`

Kart Seat · Car Seat · Motorcycle Seat · Office Chair · Dining Chair · Armchair · Sofa · Stool · Bench · Toilet 🚽 · Hammock · Bicycle Seat · Tractor Seat · Folding Chair · Gaming Chair · Beach Chair · Crate · Bucket · Small Bathtub · Baby Chair · (Giant Chair — el personaje queda visiblemente ridículo arriba)

## 5. 🔥 Motor — `engines`

Kart Engine · Motorcycle Engine · Car Engine · Truck Engine · Tractor Engine · Lawnmower Engine · Industrial Engine · Electric Engine · Boat Engine · Plane Engine · Helicopter Engine · Generator Engine · Washing Machine Engine · Vacuum Engine · Fan Engine · Toy Engine · Steam Engine · Rocket Engine · Nuclear Engine ☢️ · **Mystery Engine**

- **Mystery Engine** — no muestra ninguna stat en el taller. Se instala, se prueba, y puede ser increíble o puede explotar. Solo se revela lo que hace durante el TEST PHASE.

## 6. 🚀 Propulsión trasera — `propulsion`

No tiene por qué ser un motor convencional — esta categoría es puro efecto de gameplay + humor.

Normal Exhaust · Dual Exhaust · Truck Exhaust · Turbine · Propeller · Giant Propeller · Fan · Boat Thruster · Small Rocket · Giant Rocket · Fireworks · Inverted Extinguisher · Inverted Vacuum · Hair Dryer · Leaf Blower · Jet · Plane Turbine · Compressed Air Balloon · Confetti Cannon · Industrial Leaf Blower

Ejemplos de comportamiento diferenciado (esto es lo interesante de la categoría):
- **Rocket** — muchísima aceleración, casi imposible doblar mientras empuja.
- **Propeller** — empuje progresivo, más manejable.
- **Balloon** — empuje bajo, pero aligera mucho el vehículo.
- **Fireworks** — empuje impredecible, control: 😂.

## 7. 🛑 Frenos — `brakes`

El freno es opcional. Literalmente. Podés no ponerlo.

Disc Brakes · Drum Brakes · Kart Brakes · Bicycle Brake · Motorcycle Brake · Handbrake · Parachute · Anchor ⚓ · Wood Drag · Shoe Drag · Giant Brush · Ground Bumper · Metal Bucket Drag · Magnetic Brake · Reverse Propeller · Reverse Thruster · Giant Parachute · Character's Foot · Absurd Emergency Brake · **None**

- **None** — en el taller se muestra literalmente `🛑 BRAKES: NONE`. En la carrera: "Good luck."

## 8. 🛡️ Carrocería — `bodies`

Principalmente estética, pero con efecto físico real (peso, aerodinámica, centro de masa).

Cardboard Box · Wooden Box · Metal Box · Barrel · Trash Can · Bathtub · Fridge · Washing Machine · TV · Piano · Sofa · Giant Chair · Banana 🍌 · Watermelon 🍉 · Burger 🍔 · Hot Dog 🌭 · Fish · Dinosaur · Rocket · Another Car (sí, poner un auto entero como carrocería de otro auto)

## 9. 🪶 Suspensión — `suspension`

None · Normal · Sport · Rally · Tractor · Small Springs · Giant Springs · Soft Dampers · Hard Dampers · Hydraulic · Pneumatic · Bicycle Suspension · Motorcycle Suspension · Truck Suspension · Mattress Springs · Elastic Bands · Industrial Springs · Pistons · Trampoline Suspension · **Rope** (técnicamente posible, técnicamente pésimo)

## 10. 🤡 Accesorios — `accessories`

Giant Spoiler · Tiny Spoiler · Balloon · Antenna · Umbrella · Small Flag · Horn · Siren · Fan · Giant Bumper · Front Spike · Magnet · Parachute · Side Rocket · Confetti Launcher · Smoke Machine · Trumpet · Loudspeaker · Plush Cat · Emergency Toilet

---

## El taller: pool de piezas por partida

No todas las piezas deberían estar disponibles siempre. Cada partida entrega un **subconjunto aleatorio** — esto es lo que fuerza a improvisar en vez de converger siempre al mismo build óptimo.

**Ejemplo — Partida 1:**
Big Wheels, Small Wheels, Banana (body), Office Chair (seat), Small Engine, Rocket (propulsion), Bicycle Brake.

**Ejemplo — Partida 2:**
Medium Wheels, Toilet (body), Sofa (body alternativo), Giant Engine, Anchor (brake), Balloon (propulsion), Parachute (brake).

Esto es responsabilidad del futuro `BuildManager` (Fase 2/4): elegir N piezas por categoría de un pool más grande al empezar cada partida, en vez de exponer el catálogo completo siempre. No es una prioridad del MVP inicial (empezar con catálogo fijo y chico), pero hay que diseñar `PartDefinition`/inventario pensando en que esto se agregue sin reescribir el sistema de sockets.

---

## Alcance real vs. esta lista

Esta lista completa es **~200 piezas potenciales**. Eso NO es el objetivo del MVP — sigue valiendo la regla de CLAUDE.md de 20-30 piezas para las fases 1-4. Usar este documento como:

- Banco de ideas al elegir qué agregar después del MVP.
- Guía de naming/categoría al bajar assets (para que la carpeta de cada pieza caiga en el lugar correcto desde el día uno).
- Referencia de tono/humor para las descripciones de piezas.
