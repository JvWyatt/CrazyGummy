# Crazy Gummy — integración 3D definitiva

Rutas actualizadas: 9 de octubre de 2026. Mapa vigente:
[Organización de archivos](file_organization.md). Arquitectura general y balance:
[`docs/INFORME_GLOBAL.md`](../INFORME_GLOBAL.md).

## Cierre y registro del negocio

Todas las salidas pasan por `GameManager.end_run()`; `end_run_failed()` delega
en ese mismo cierre con motivo de derrota. Se registra una sola vez el último
día realmente completado y la producción, sin conceder reputación duplicada.
Salir desde créditos también cierra la run y muestra resultados antes del menú.

Completar `win_day` (100) marca el negocio como **exitoso**: salir o perder
después mantiene ese resultado. Antes de completar esa meta, la salida voluntaria
se muestra como **NEGOCIO FINALIZADO** y la derrota como **NEGOCIO EN QUIEBRA**.
Los créditos aparecen solo al completar el día100; continuar mantiene la run
y los días posteriores usan su resumen real. No cambia el esquema de guardado.
Regresión: `tests/gameplay/test_run_completion.gd`, **67 comprobaciones, 0 fallos**:
salida de créditos, continuidad al101, salida tras125, derrota antes/después100,
impuesto impagable tras victoria, persistencia y protección contra doble cierre.

## Sistema activo

`BlockSpawner` → `GummyBlock` → `Projectile3DWorld` → `Projectile3D` →
`GummyVisual.setup(radius, appearance, golden, recipe_id)`.
`src/models/visuals/recipe_visual_library.gd` centraliza los 7 cubos nuevos, 20 recetas
con 16 geometrías de gomitas compartidas
y el Caramelo Duro con referencias
`preload` explícitas, incluidas como dependencias de exportación.

El cubo se instancia en `Cube/Model` y la gomita en `Product/Model`. Al golpear,
se deforma el padre visual; al destruir, desaparece el cubo y se revela el producto
con el movimiento `Ballistic` heredado. Los modelos se centran y escalan mediante
transformaciones, sin modificar vértices. Los cocodrilos tienen giro Y de 90°
para mostrar el perfil de su geometría longitudinal al eje Z.

## Mapeo implementado

Gomitas: **`assets/models/gummies/`**. Cubos:
**`assets/models/cubes/`**. Orden de `RecipeDatabase` / `data/catalogs/game_catalog.tres`.

| Tier | ID canónico | GLB de gomita | GLB de cubo |
|---:|---|---|---|
| 1 | `bear_classic` | `gummy_01_bear.glb` | `cube_01_classic.glb` · V1 |
| 2 | `ring` | `gummy_02_ring.glb` | `cube_01_classic.glb` · V2 |
| 3 | `ring_premium` | `gummy_03_ring_premium.glb` | `cube_01_classic.glb` · V4 |
| 4 | `worm` | `gummy_04_worm.glb` | `cube_02_wavy.glb` · V1 |
| 5 | `worm_premium` | `gummy_04_worm.glb` (compartido) | `cube_02_wavy.glb` · V2 |
| 6 | `bottle` | `gummy_06_bottle.glb` | `cube_03_faceted.glb` · V3 |
| 7 | `bottle_premium` | `gummy_06_bottle.glb` (compartido) | `cube_03_faceted.glb` · V4 |
| 8 | `heart` | `gummy_08_heart.glb` | `cube_03_faceted.glb` · V1 |
| 9 | `heart_premium` | `gummy_09_heart_premium.glb` | `cube_03_faceted.glb` · V2 |
| 10 | `fish` | `gummy_10_fish.glb` | `cube_04_relief.glb` · V1 |
| 11 | `fish_premium` | `gummy_10_fish.glb` (compartido) | `cube_04_relief.glb` · V4 |
| 12 | `crocodile` | `gummy_12_crocodile.glb` | `cube_05_crown.glb` · V1 |
| 13 | `crocodile_premium` | `gummy_12_crocodile.glb` (compartido) | `cube_05_crown.glb` · V4 |
| 14 | `shark` | `gummy_14_shark.glb` | `cube_05_crown.glb` · V2 |
| 15 | `shark_premium` | `gummy_15_shark_premium.glb` | `cube_05_crown.glb` · V3 |
| 16 | `dragon` | `gummy_16_dragon.glb` | `cube_06_crown_exclusive.glb` · V1 |
| 17 | `dragon_premium` | `gummy_17_dragon_premium.glb` | `cube_06_crown_exclusive.glb` · V3 |
| 18 | `unicorn` | `gummy_18_unicorn.glb` | `cube_06_crown_exclusive.glb` · V2 |
| 19 | `unicorn_premium` | `gummy_19_unicorn_premium.glb` | `cube_06_crown_exclusive.glb` · V4 |
| 20 | `bear_crown` | `gummy_20_bear_crown.glb` | **`cube_07_crown_exclusive.glb` · exclusivo** |

Las fuentes `g1–g20`, `c1–c6`, `o1–o2` se renombraron conservando los bytes,
verificado con SHA-256. Los pares 4/5, 6/7, 10/11 y 12/13 contienen geometría
idéntica; cada par comparte ahora un único archivo, conservando IDs y acabados
individuales. Las demás
variantes Premium conservan su GLB propio.

Los seis cubos sustituidos y los wrappers de preview sin consumidores se han
eliminado. Crown es el séptimo modelo, ahora llamado
`cube_07_crown_exclusive.glb`, y solo se asigna al tier 20.

## Caramelo Duro

- Entero: `assets/models/obstacles/obstacle_hard_candy.glb`.
- Rotura: cinco copias pequeñas del modelo entero, sin asset roto separado.

El spawner conserva radio, frecuencia, trayectoria y penalización. Su espejo usa
el GLB entero y oculta el dibujo 2D. `Obstacle.candy_broken` notifica al espejo
antes de eliminar el objeto lógico. Las cinco copias del modelo normal se
dispersan, giran, caen y se liberan al escapar. Dinero y racha mantienen su lógica.
Todas usan el acabado previo `ui/effects/hardened_candy.tres`.

## Materiales y provisionales

`materials/palette.tres` aporta el recurso de color base por `unlock_order`.
`RecipeVisualLibrary` resuelve V1/V2/V3/V4 de la tabla. Cubo y gomita comparten
acabado y los mismos ocho colores aleatorios mediante copias locales de material.
Crown conserva el tratamiento final exclusivo y el estado dorado de recompensa
mantiene su oro opaco independiente. La textura
JPEG embebida original del osito se extrajo como dependencia de importación de
Godot; el material de gameplay sigue siendo el existente.

Los wrappers `cubes/cube.tscn` / `gummies/bear.tscn` apuntan ahora a los definitivos
del tier 1. `GummyVisual.tscn` ya no instancia los modelos provisionales.
`Projectile3D` ya no contiene el cargador histórico de esferas/mitades generadas.
`assets/models/gummy/cubo.glb` y `osito.glb` quedaron aislados en
`Papelera/assets/models/gummy/` (ver siguiente sección).

## Tarjetas de Recetas/Herramientas y de colección

Capa visual de las tarjetas "más arte y menos overlay", con contrato claro
frente/reverso:

- `src/ui/components/collection_card.tscn`: **frente puramente visual** — la
  ilustración/emoji oficial en un área cuadrada, sin nombre, descripción,
  estadísticas, precio ni ningún texto informativo. El estado visual (velo +
  `POR DESCUBRIR`) sí va en el frente. El **reverso** concentra toda la
  información con jerarquía: nombre, datos, descripción opcional y el **botón de
  acción (precio/comprar/equipar/estado)** como última fila de la cara girada.
- `src/ui/components/collection_card.gd`: `set_locked(locked, hint, revealable)` —
  las **comprables** (cadena desbloqueada) voltean veladas para mostrar su
  precio y botón; las **bloqueadas de cadena** no voltean (el velo no revela
  contenido futuro). El toque gira la tarjeta; el arrastre no.
- Frente sin texto: el nombre ya no se superpone al arte; el rol tipográfico
  (`Body` recetas / `CardTitle` herramientas) se conserva en el reverso.
- Regresión: `tests/ui/test_collection_art.gd`, **1269 comprobaciones, 0 fallos**
  (frente sin texto, arte cuadrado y dominante, acción en el reverso, comprable
  voltea con precio, bloqueada de cadena no voltea, toque/arrastre).

## Formato global de números

Todo valor numérico visible para el jugador se muestra con **máximo 1 decimal,
sin excepciones** (`UiTheme.format_stat` es el único formateador; `format_money`
añade sufijos K/M/B/T/Qa/Qi/Sx/Sp y también usa un decimal). La antigua
excepción de precisión 2/3 decimal de Jackpot (`format_jackpot`) se eliminó;
todos sus usos pasaron a `format_stat`. El redondeo es solo de presentación:
los cálculos internos conservan su precisión real. Conteos enteros (días,
gomitas, logros, tiempo en segundos) se mantienen sin decimales.

## Saneamiento y Papelera

Retirada de legacy y de código muerto, sin tocar gameplay. Regla: antes de
mover un recurso se auditan referencias (`res://` en `.gd/.tscn/.tres/.cfg`),
escenas, preloads, strings, tests y `project.godot`.

- **`Papelera/`** (con `.gdignore`): cuarentena de 213 archivos, preservando la
  ruta original y con manifiesto en `Papelera/README_PAPELERA.md`. Godot la
  ignora por completo; nada de allí es `res://` válido.
- **Legado Crazy Fruit restaurado y aislado:** `assets/fruits/` (21),
  `data/fruits/` (20), `data/knives/` (10), scripts `Fruit*/KnifeData/JuiceSplash`,
  5 escenas `Fruit*`, `assets/card/{Joker2,back}.png`. El sistema activo usa
  `GummyBlock`/recetas con IDs canónicos; `SaveMigration` aísla los aliases.
- **Assets provisionales/sin uso:** `assets/models/gummy/*` (cubo/osito GLB),
  `assets/ui/{backgrounds,icons,panels}`, 15 variantes Roboto + Cartoonic,
  `Icon.svg` (17 MB), `icon_app.png`, materiales viejos de gummy/sugar.
- **Código muerto retirado:** `CardFlipWidget.height_for`, `COLOR_CARD_BG`,
  `COLOR_TEXT_DIM`, `_front_panel`/`_back_panel`/`_front_art`;
  `StreakRing.show_multiplier()`+`multiplier_hold` (el aviso del multiplicador lo
  pinta HUD/MultiplierFlyLabel); `ResponsiveGrid.refresh()`;
  `CollectionCard.recipe_texture()`; `AchievementManager.CATEGORY_ICONS`+`get_category_label()`;
  `UiTheme.apply_modal_panel()` y `UiTheme.COLOR_BG`.
- **Conservado a propósito:** señales públicas sin conectores
  (`SaveManager.data_loaded`/`data_saved`, `GameManager.run_tool_equipped`),
  `BlockSpriteFallback` (opt-out 2D con rutas opcionales protegidas por
  `ResourceLoader.exists`) y `SoundManager` (rutas de música protegidas).
- `tests/architecture/test_internal_names.gd` ahora audita también `assets/ui` y
  `assets/fonts`; se actualizó al retirar `assets/provisional` y al reescribir
  las rutas del respaldo 2D como directorio opcional.

## Validación ejecutada

### Variedad de tamaños y nombres breves

Todos los cubos y caramelos comparten la base del clásico (diámetro visual 90 px) y varían uniformemente entre 0,5× y 1,5× (45–135 px). Los parámetros están expuestos en `BlockSpawner`; colisión y modelo siguen el tamaño seleccionado. Los nombres visibles eliminan «Cubo Gummy» y «Gummy Premium»: «Clásico +», «Aro +», «Osito», etc. Las herramientas básicas también usan nombres breves.

### Guardar y continuar

El esquema v3 de `user://crazy_gummy_save.json` incluye `active_run`, separado del progreso permanente. «Guardar y salir» en Pausa y Mercado conserva día, saldo, resistencia, reloj, racha, mejoras, comodines, desbloqueos y contadores. «Continuar» restaura la ronda o el Mercado. Nueva partida exige confirmar si existe una partida guardada; perder o finalizar invalida esa instantánea. Los objetos físicos en vuelo se regeneran al continuar.

Validación de esta funcionalidad: `test_run_save.gd` (58 comprobaciones), `test_save_compatibility.gd` (278) y suite completa de 17 pruebas sin fallos. El layout con Continuar visible pasó en 720×960, 720×1280, 720×1600 y 960×1280 (6258 comprobaciones; 6393 con capturas).

Godot **4.7.2**, **Compatibility/OpenGL**, guardado aislado en `/tmp/opencode`:

| Prueba | Comprobaciones | Fallos |
|---|---:|---:|
| `test_definitive_3d.gd` — Main/spawner reales, 20 tiers normales/dorados, producción, Caramelo Duro entero/roto y liberación | 245 | 0 |
| `test_gummy_materials.gd` — geometrías definitivas y parámetros de materiales | 349 | 0 |
| `test_gummy_visual.gd` — impacto, revelado, partículas, movimiento, RNG y recompensas | 73 | 0 |
| `test_shop_stats.gd` — fórmulas y precios de tiendas | 114 | 0 |
| `test_collection_art.gd` — frente visual puro, reverso con acción y volteo comprable | 1269 | 0 |
| `test_internal_names.gd` — nomenclatura activa y referencias estáticas | 19644 | 0 |

Arranque directo de Main renderizado con `--quit-after 120`, sin errores.
`git diff --check` pasó. La auditoría de huellas confirma datos y materiales
intactos; el único archivo cambiado de su lista de gameplay es `GummyBlock.gd`,
por el label que ahora muestra la variante de cubo asignada.
Para repetir las capturas del sistema activo:

```bash
XDG_DATA_HOME=/tmp/opencode/cg-final-assets godot --path . --audio-driver Dummy --script tests/visuals/test_definitive_3d.gd -- --capture
```

Evidencia: `/tmp/opencode/definitive_tier_01_cube.png` hasta
`definitive_tier_20_cube.png`, sus correspondientes `_gummy.png`,
`definitive_tier_20_gold.png`, `definitive_hard_candy.png` y
`definitive_hard_candy_broken.png`. Posiciones detenidas solo en el fixture para
inspeccionar las formas dentro del Main real.
La lámina `/tmp/opencode/gummy_20_materials.png` muestra las veinte parejas
sin partículas superpuestas y fue inspeccionada visualmente, junto con las
capturas del cubo exclusivo, osito corona dorado y ambos estados del caramelo.
