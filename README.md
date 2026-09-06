# AN STUPID RACE

**Build stupid. Race anyway.**

Juego multijugador caótico de construcción y carreras de vehículos, hecho en **Godot 4.3** (GDScript). Los jugadores tienen 5 minutos para construir el vehículo más ridículo posible, 1 minuto para probarlo, 1 minuto para arreglarlo desesperadamente, y después corren con la decisión de ingeniería que hayan tomado.

## La idea

No es un simulador realista de vehículos. Es una máquina para generar momentos graciosos entre amigos ("SE ME SALIÓ UNA RUEDA", "¿CÓMO GANASTE CON ESO?"). Diversión por encima de realismo, caos por encima de ejecución perfecta.

## El taller: armado artesanal, "todo pega con todo"

El sistema de construcción es artesanal, no de piezas terminadas por categoría — más parecido a un juego de armar puentes cruzado con demolition derby:

- **Cualquier pieza pega con cualquier otra**, en cualquier punto de contacto. No hay sockets ni footprint de base fijo.
- **No hay una pieza "base" única**: la plataforma del vehículo es lo que el jugador arme con lo que le tocó — tablas, una alfombra, un mueble, lo que sea.
- **Las ruedas son rueda + freno**, ensambladas a mano por el jugador. Sin freno pegado, esa rueda nunca frena. Con un freno demasiado fuerte, puede dañar o desarmar piezas cercanas al frenar brusco.
- **El motor llega ya armado** del container — es la única pieza que no se construye a mano.
- **La carrocería es elección libre** según lo que traiga el container.
- Los **containers** funcionan como antes: se sortean 8 de un pool de ~100, el jugador elige uno a ciegas contra el reloj — lo que cambia es que ahora entregan materiales crudos en vez de piezas terminadas por categoría.

El desafío deja de ser "elegir buenas piezas" y pasa a ser "armar algo que aguante": correr, frenar, chocar, y potencialmente perder piezas en el camino — gana el último vehículo que sigue siendo funcional.

> Este rediseño del sistema de construcción está documentado como dirección de diseño; la implementación en código todavía usa el modelo anterior (piezas terminadas por categoría). Ver [CLAUDE.md](CLAUDE.md) para el detalle y el estado real de cada fase.

## Core game loop

```
LOBBY → BUILD (5 min) → TEST (1 min) → MODIFY (1 min) → LOCK → RACE → RESULTADOS → siguiente ronda
```

Los resultados no son solo 1ro/2do/3ro — incluyen premios graciosos (Most Stupid Vehicle, Biggest Explosion, Lost a Wheel, Longest Jump, Worst Engineering, Best Banana, etc).

## Documentación

- [CLAUDE.md](CLAUDE.md) — filosofía de diseño, sistema de construcción en detalle, roadmap de fases, estado real de la implementación.
- [PARTS_CATALOG.md](PARTS_CATALOG.md) — catálogo completo de piezas e ideas a largo plazo.
- [ASSET_PIPELINE.md](ASSET_PIPELINE.md) — flujo para agregar un asset nuevo al juego.
- [CREDITS.md](CREDITS.md) — créditos de assets/addons de terceros.

## Estado del proyecto

Desarrollo temprano — **Fase 1 (Vehicle Prototype)** en curso, con un adelanto acotado de **Fase 2 (Build System)**: containers y datos de piezas mínimos ya existen, pero todavía sobre el modelo de construcción anterior. No hay multiplayer, backend, ni monetización — eso es trabajo de fases posteriores, y no arranca hasta que el loop offline esté probado como divertido.
