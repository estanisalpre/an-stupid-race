# Asset Pipeline — cómo entra una pieza nueva al juego

Esto documenta la convención de carpetas para piezas (parts), pensada para que bajar assets sueltos de internet (Kenney, Sketchfab, itch.io, etc.) no termine en desorden. Ver [PARTS_CATALOG.md](PARTS_CATALOG.md) para la lista de categorías y piezas.

## Las 3 capas

Una pieza jugable se arma en 3 capas separadas. Cada una vive en su propia carpeta, con la categoría (`wheels`, `engines`, `base`, etc.) como subcarpeta común a las tres:

```
assets/models/parts/<categoría>/<part_id>/   ← 1. asset crudo (mesh + texturas propias)
data/parts/<categoría>/<part_id>.tres        ← 2. PartDefinition (stats + metadata)
prefabs/parts/<categoría>/<part_id>.tscn     ← 3. escena instanciable (mesh + colisión)
```

`<categoría>` es una de: `base`, `wheels`, `steering`, `seats`, `engines`, `propulsion`, `brakes`, `bodies`, `suspension`, `accessories`.

`<part_id>` es snake_case, estable, y es el mismo id que usa el `PartDefinition.id` — ej. `wheel_small`, `banana_steering`, `mystery_engine`, `office_chair`.

### 1. Asset crudo — `assets/models/parts/<categoría>/<part_id>/`

Acá va exactamente lo que bajás: el modelo (`.glb`/`.gltf`/`.fbx`/`.obj`) y sus texturas propias, sin tocar. Una carpeta por pieza evita que dos packs distintos pisen archivos con el mismo nombre (`texture.png`, `material.mtl`, etc.).

Si una textura es realmente compartida entre piezas (ej. un material "metal genérico" reusado), esa sí puede vivir en `assets/textures/` o `assets/materials/` en vez de duplicarse — pero por default, asumí que es propia de la pieza y la dejás junto al modelo.

### 2. PartDefinition — `data/parts/<categoría>/<part_id>.tres`

El recurso de datos (`Resource` de Godot, script `PartDefinition` en `scripts/construction/`). Acá van las stats: `id`, `display_name`, `category`, `mass`, `durability`, `engine_power`, `torque`, `grip`, `drag`, `size`, `attachment_types`, `rarity`, y el texto de personalidad (ej. `flavor_text`). Referencia a la escena de la capa 3 vía `visual_scene` (o `prefab_scene`).

Ningún gameplay code debería hardcodear valores de una pieza específica — todo sale de este `.tres`.

### 3. Prefab instanciable — `prefabs/parts/<categoría>/<part_id>.tscn`

La escena que realmente se instancia en el vehículo: el `MeshInstance3D` del modelo (instanciado desde la capa 1) y, si corresponde, su `CollisionShape3D`.

No hace falta agregar `Marker3D` de sockets: la colocación en el Garage es libre (ver "Sistema de construcción / colocación libre" en CLAUDE.md), no por sockets fijos. Para una pieza nueva de categoría `base`, lo que sí hay que ajustar en su `PartDefinition` (capa 2) es `base_footprint` (tamaño XZ del área donde se puede soltar piezas) y `base_surface_height` (altura donde quedan paradas) para que calcen con el modelo. `prefabs/parts/base/base_wooden_floor.tscn` todavía tiene 12 `Marker3D` de un sistema de sockets anterior — quedaron ahí sin uso, no hace falta replicarlos en bases nuevas.

## Pasos para agregar una pieza nueva

1. Elegí la categoría y el `part_id` (snake_case, coherente con lo ya existente).
2. Bajá el asset a `assets/models/parts/<categoría>/<part_id>/`.
3. Creá el prefab en `prefabs/parts/<categoría>/<part_id>.tscn`: instanciá el modelo, agregale colisión.
4. Creá el `.tres` en `data/parts/<categoría>/<part_id>.tres` con las stats y el `flavor_text`, apuntando al prefab del paso 3. Si la pieza es de categoría `base`, ajustá también `base_footprint`/`base_surface_height` para que calcen con el modelo.
5. Listo — el sistema de inventario/taller (Fase 2) descubre piezas escaneando `data/parts/`, no hace falta tocar código de gameplay.

## Otras carpetas de `assets/`

- `assets/textures/` — texturas compartidas entre piezas o usadas por el mundo (pistas, UI), no propias de una sola pieza.
- `assets/materials/` — `StandardMaterial3D`/shaders reusables.
- `assets/audio/engines/` — loops de sonido de motor, uno por familia de motor si hace falta variarlo.
- `assets/audio/sfx/` — golpes, explosiones, desprendimientos, UI.
- `assets/audio/music/` — música de menú/carrera.
- `assets/ui/` — íconos, fuentes, sprites de UI (incluye ícono por pieza si querés mostrarlo en el inventario del taller).
