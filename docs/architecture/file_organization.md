# Organización de archivos

Unificación y limpieza del 9 de octubre de 2026 sobre el estado local del proyecto.
Este mapa prevalece sobre rutas cortas o nombres de archivo de los snapshots
históricos. Los identificadores de clases, autoloads, señales, nodos, recetas y
guardados conservan su identidad.

## Estructura

```text
CrazyGummy/
├── project.godot                 # Configuración y siete autoloads
├── export_presets.cfg            # Preset Android e identidad de instalación
├── default_bus_layout.tres       # Ubicación convencional de buses Godot
├── assets/
│   ├── audio/                    # Música y SFX por contexto; AUDIO_MAP.md
│   ├── models/                   # cubes/, gummies/, obstacles/: geometría única
│   ├── materials/                # gummy/, sugar/, gold/, obstacles/ y paleta
│   ├── effects/                  # Recursos de fragmentos
│   └── ui/                       # Todos los gráficos de interfaz
│       ├── branding/             # Logo, icono de app y fondo adaptable
│       ├── backgrounds/          # Un fondo compartido por menú y juego
│       ├── cards/                # Frente y reverso de comodines
│       ├── collection/           # PNG por ID y sources/{recipes,tools}/
│       ├── fonts/                # display/, roboto/, emoji/ y licencias
│       ├── icons/                # PNG semánticos y atlases/ vectoriales
│       └── surfaces/source/      # Originales del kit de superficies (sin consumidores)
├── data/
│   ├── catalogs/game_catalog.tres
│   ├── config/game_balance.tres
│   ├── recipes/                  # Recursos con IDs canónicos
│   ├── tools/
│   ├── run_upgrades/
│   └── prestige/
├── src/
│   ├── app/                      # main.gd y main.tscn juntos
│   ├── services/                 # Siete autoloads, orden original + SessionAccess (lo instancia Main, no es autoload)
│   ├── audio/                    # Catálogo y enlaces de feedback
│   ├── game/                     # entities/, spawning/, input/, visuals/,
│   │                             # effects/, motion/: scripts y escenas juntos
│   ├── models/                   # resources/, catalogs/, visuals/, persistence/
│   └── ui/                       # screens/, hud/, modals/, components/,
│                                 # debug/, layout/, theme/ (Theme único incluido)
├── tests/                        # architecture/, gameplay/, integration/,
│                                 # persistence/, ui/, visuals/
├── tools/                        # asset_pipeline/, audits/, captures/, validation/
└── docs/                         # Informe, arquitectura, diseño, auditorías y capturas
```

## Convenciones

- Archivos GDScript y escenas: `snake_case`, por ejemplo `gummy_block.gd` y
  `gummy_block.tscn`. Clases `PascalCase`, por ejemplo `GummyBlock`, y servicios
  públicos `SaveManager`/`GameManager` conservados.
- Carpetas técnicas en inglés, sin espacios ni acentos; textos de juego en español.
- Cada escena y su script están en la misma carpeta de `src/`. Los recursos
  gráficos UI están solo en `assets/ui/`. No recrear árboles `scripts/`,
  `scenes/`, `themes/`, `assets/crazy_gummy/` ni bibliotecas UI paralelas.
- Cada archivo reside en su dominio. Pantallas completas en `screens/`, ventanas
  en `modals/`, elementos reutilizables en `components/`, ajustes de distribución
  en `layout/` y presentación compartida en `theme/`.
- Un traslado incluye `.uid` y `.import`. Las referencias explícitas se actualizan
  en scripts, escenas, Resources, configuración, herramientas, pruebas y docs.
- Recursos compartidos del catálogo siguen siendo referencias explícitas para
  exportación; no se reemplazan por escaneos de carpetas.
- Un archivo binario idéntico se comparte desde el catálogo; las identidades,
  materiales, precios y volúmenes por evento siguen siendo independientes.
- La caché `.godot/` se regenera localmente y no pertenece al repositorio. Las
  capturas documentales se excluyen de la importación con `docs/.gdignore`.

## Modelos y arte fuente

Los siete cubos activos antes llamados `1.glb`–`6.glb` y
`cube crown_exclusive.glb` están ahora en `assets/models/cubes/`,
con los nombres `cube_01_classic.glb`, `cube_02_wavy.glb`, `cube_03_faceted.glb`,
`cube_04_relief.glb`, `cube_05_crown.glb`, `cube_06_crown_exclusive.glb` y
`cube_07_crown_exclusive.glb`. Se conserva el orden de `RecipeVisualLibrary.CUBES`
y su asignación a las veinte recetas; no se sustituyen las geometrías por los
GLB anteriores de nombres similares. Los seis cubos sustituidos sin consumidores
se han eliminado, junto con sus importaciones.

Las veinte recetas usan **16 archivos GLB**. Gusano, Botella, Pez y Cocodrilo
Premium comparten la geometría idéntica de su versión base. `GUMMIES` conserva
las veinte entradas y todos sus IDs/acabados; solo evita almacenar el mismo
binario dos veces.

Los JPEG `A1–A10`/`G1–G20` usan ahora el ID canónico de herramienta/receta como
nombre. Sus bytes no cambian. `tools/asset_pipeline/prepare_collection_art.py`
resuelve `assets/ui/collection/sources/` y produce los PNG de
`assets/ui/collection/`. Los JPEG originales se excluyen de la importación con
`.gdignore`; siguen siendo entradas reales del procesado. Los dos wrappers
de preview del tier 1 se eliminaron al no tener consumidores.

Las superficies UI conservan sus originales en `surfaces/source/`. Los derivados
normalizados (`surfaces/*.png`), `panels/` y `buttons/close.png` se retiraron en el
Checkpoint 00 por no tener ningún consumidor (ni ruta ni UID); `prepare_ui_library.py`
puede regenerar los derivados si algún día se necesitan.

Se elimina el organizador GLB de una migración anterior, ya sin fuentes pendientes
ni consumidores (`organize_definitive_glb.py`). Se retiran las carpetas vacías
que dejan los traslados. Se eliminan además los iconos Android fuera del preset,
55 elementos UI sin consumidores, 29 placeholders de audio reemplazados por
archivos reales, importaciones documentales innecesarias y una captura idéntica.

## Verificación reproducible

```bash
godot --headless --path . --editor --import
python3 tools/validation/run_checks.py --godot godot
python3 tools/validation/audit_structure.py
git diff --check
```

Usar `--godot /ruta/al/ejecutable` si el motor no está en PATH. Las 21 pruebas
existentes se ejecutan con un `XDG_DATA_HOME` propio por prueba. El runner retorna
un código de error si falla una regresión o aparece un error de script.

### Validación de la primera fase (histórica)

La línea base fue 18/21 pruebas correctas. Ya existían dos expectativas visuales
desfasadas en Bonus, 38 expectativas de silencio en Audio pese a los archivos
presentes y un falso positivo de nomenclatura por el UID `uid://cut32j7egtkn5`.
La auditoría de nombres ahora distingue los UID opacos del texto semántico.
Las pruebas de rutas de cubos y carga de pantallas se adaptan a las ubicaciones
nuevas conservando sus comprobaciones de geometría, layout y comportamiento.

El traslado se auditó con huellas SHA-256 del estado local anterior: binarios,
UID, balance, IDs y parámetros conservados. La información detallada de la
validación final se recoge en el informe global.

Resultado de esa fase: **19/21 pruebas correctas, sin nuevas regresiones**. Auditoría
estructural: **1574/0**. Los dos tests de Bonus/Audio conservan exactamente sus
fallos anteriores. Arranque real OpenGL comprobado y prueba de integración 3D
renderizada **260/0**. Comparación: 446 binarios y 90 UID idénticos, 135 archivos
de runtime modificados únicamente para cambiar rutas.

### Unificación final

413 traslados y 423 archivos retirados, incluidos sidecars; aproximadamente
6,8 MiB eliminados. No quedan recursos binarios idénticos bajo `assets/` ni
jerarquías UI antiguas. La auditoría estructural también detecta duplicados y
la recreación de árboles paralelos.

Audio: 29 eventos usan 27 archivos. `button_press` comparte el WAV de `gummy_hit`
y `unlock` el de `achievement`; los volúmenes originales permanecen distintos.
La prueba de Audio se adapta a los archivos reales y comprueba esa independencia.
Resultado: **20/21 pruebas correctas**, Audio **125/0**, estructura **1454/0** e
integración 3D renderizada **260/0**. La prueba de Bonus conserva sus dos fallos
visuales anteriores. Hay 0 assets sin consumidor identificado y 0 duplicados
binarios. Los 90 UID de scripts/shaders se conservan intactos.
Detalle de comprobaciones y resultados finales: `../INFORME_GLOBAL.md`, §Q.
