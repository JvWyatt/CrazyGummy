# Perfiles visuales según los 20 iconos oficiales

**Sustituido por la asignación definitiva de siete cubos y cuatro acabados:**
este documento conserva la revisión anterior. La tabla activa por receta usa
V1/V2/V3/V4 y los archivos de `cubes/nuevos cubos/`; está documentada en
[`../docs/architecture/project_guide.md`](../architecture/project_guide.md).
La biblioteca de nueve perfiles descrita abajo ya no participa en runtime.

**Reasignación posterior:** Crown queda reservado a Osito Corona. Los tiers
16–19 usan ahora Relieve (familia 4). Los perfiles documentados aquí no cambian.
El GLB 5 tiene la misma geometría Crown que el 6, por lo que no puede ser una
quinta familia normal. La prioridad de esta corrección es reasignar sin tocar
acabados, incluso cuando Tiburón/Dragón base comparten ahora forma y acabado liso.

7 de octubre de 2026. Revisión visual posterior; prevalece sobre el catálogo
anterior de bandas/azúcar generalizadas. Se inspeccionaron los veinte PNG
oficiales de `assets/ui/collection/`, sin modificarlos.

## Arquitectura

`recipe_id → CUBE_FAMILIES → CUBE_VARIANTS → PROFILE_DEFAULTS + perfil + parámetros`

Todo reside en `RecipeVisualLibrary.gd`. Nueve perfiles reutilizables:
SMOOTH, TWO_ZONE, BANDED, CENTER_CORE, SUGAR, TWO_ZONE_SUGAR, PARTIAL_SUGAR,
PREMIUM_SEGMENTED, GOLD_FINAL. Un único shader gummy parametrizado; el shader
del estado dorado especial existente continúa independiente.

`GummyVisual` resuelve el mismo perfil y ambos colores runtime para cubo y
producto. Las coordenadas se transforman al espacio del modelo completo y se
normalizan por su AABB común: los ejes importados o las piezas de un GLB no
pueden repetir/desorientar el patrón. La flexión conserva sus coordenadas locales.
El núcleo se traduce a
una silueta de corazón en Corazón Premium; el cubo usa núcleo dentro de un
contorno. Ambos tienen la misma lógica exterior/centro. No se añaden texturas
de patrón, meshes, shaders por receta ni cambios de física.

## Auditoría individual

| Tier / ID canónico | Familia | Perfil | Zonas/acabado en cubo y gomita |
|---|---:|---|---|
| 1 `bear_classic` | 1 | SMOOTH | Una zona, limpio, sin azúcar, brillo base |
| 2 `ring` | 1 | BANDED | Dos tonos, banda amplia, sin azúcar |
| 3 `ring_premium` | 1 | PREMIUM_SEGMENTED | Dos cintas retorcidas, lustre premium y azúcar muy ligera |
| 4 `worm` | 2 | SMOOTH | Una zona, liso y sin azúcar |
| 5 `worm_premium` | 2 | TWO_ZONE_SUGAR | Zona central contrastante; azúcar en toda la superficie, más densa en el centro |
| 6 `bottle` | 2 | TWO_ZONE | Cuerpo/cuello limpio, separación superior al 72%, sin azúcar |
| 7 `bottle_premium` | 2 | TWO_ZONE_SUGAR | Superior/inferior bicolor azucarado |
| 8 `heart` | 3 | SMOOTH | Una zona limpia y translúcida |
| 9 `heart_premium` | 3 | CENTER_CORE | Exterior/núcleo; centro de corazón en la gomita, sin división 50/50 |
| 10 `fish` | 3 | TWO_ZONE | Cuerpo predominante limpio, cola secundaria discreta, sin azúcar |
| 11 `fish_premium` | 3 | TWO_ZONE_SUGAR | Dos regiones amplias de cuerpo/cola, azucaradas |
| 12 `crocodile` | 3 | TWO_ZONE | Lomo superior diferenciado, predominio limpio y sin azúcar |
| 13 `crocodile_premium` | 3 | PARTIAL_SUGAR | Azúcar visible sobre zona superior/lomo, cuerpo limpio |
| 14 `shark` | 4 | SMOOTH | Una zona lisa, sin azúcar |
| 15 `shark_premium` | 4 | TWO_ZONE | Cuerpo/vientre amplios con acabado ligeramente más rico, sin azúcar obligatoria |
| 16 `dragon` | 5 | SMOOTH | Una zona limpia, translúcida y brillante |
| 17 `dragon_premium` | 5 | PREMIUM_SEGMENTED | Placas/segmentos bicolor, combinación de zonas limpias y azúcar parcial |
| 18 `unicorn` (Pony) | 5 | SMOOTH | Una zona satinada suave, sin azúcar; menor especular y acabado lechoso ligero |
| 19 `unicorn_premium` | 5 | PARTIAL_SUGAR | Dos regiones amplias, extremos/crin/cola, lustre perlado y azúcar ligera parcial; no metálico |
| 20 `bear_crown` | 6 | GOLD_FINAL | Acabado final metálico, softbox/reflejos dorados y shimmer sutil |

La familia 2 permanece obligatoria para ambos gusanos. Corazón pasa a familia 3
para reutilizar SMOOTH sin duplicar el Gusano; Cocodrilo Premium comparte la 3
con su base, y Dragón comparte la 5 con Dragón+. Solo se reasignan esas tres
referencias a GLB existentes. El Osito Corona conserva su GLB 6 exclusivo;
los GLB 5/6 tienen geometría idéntica, por lo que la validación de unicidad los
trata como una sola familia.

Dragón y Pony comparten familia y una zona: se distinguen por brillo/translucidez
limpios frente a acabado satinado denso y suave. La firma visual compara
parámetros reales de shader, no nombres, IDs, colores o labels arbitrarios.
La familia 3, con seis recetas, tiene seis lecturas estructurales diferenciadas.

## Colores y acabado final

Se conserva la paleta aleatoria de ocho colores y el RNG visual independiente.
Ningún perfil define `primary_color` o `secondary_color`. Esos valores runtime
son idénticos en cubo y gomita; el shader asegura contraste material incluso
si ambos tonos coinciden. Las zonas lisas nunca usan el secundario para crear
bandas accidentales.

GOLD_FINAL combina el tinte runtime con reflejos dorados y metal/shimmer. Es un
acabado visual, no una asignación fija del color base a `bear_crown`, ni una
activación de `is_golden`. El estado dorado especial de recompensas mantiene
su material opaco y su comportamiento previo. No cambian probabilidades o pagos.
Los perfiles comunes no emiten luz; la reflexión simulada del final usa el mismo
concepto de softbox ligero del oro existente, sin probes ni postprocesado.

## Orientación de los iconos

Los assets se mantienen intactos. `CollectionArt.mirror_x_for` controla solamente
`TextureRect.flip_h` en `CollectionCard.setup`, incluido reset al reutilizar cards:

- Pez: mira a la derecha en el PNG; se voltea a la izquierda.
- Pez Premium: el PNG ya mira a la izquierda; se conserva.
- Dragón+: mira a la derecha; se voltea a la izquierda.
- Los demás iconos y todas las herramientas mantienen su orientación original.

## Validación

- Contrato de los perfiles: 144 comprobaciones, 0 fallos.
- Comparación renderizada de las 20 parejas con ambos tonos idénticos:
  `test_gummy_materials.gd`, 824 comprobaciones, 0 fallos.
- Familias, GLB y comportamiento definitivo: 247/0.
- Colección, imágenes y orientación en cuatro resoluciones: 1389/0 headless,
  1410/0 renderizadas.
- Integración visual: 75/0.

`/tmp/opencode/gummy_20_same_colors.png` muestra todas las parejas bajo la misma
iluminación a distancia de gameplay. El test también admite
`--small-cubes --rotated` para comprobar 45 px y giro. La validación de colores
comprueba que los originales compartidos no se mutan y que el color no depende
de la receta.
