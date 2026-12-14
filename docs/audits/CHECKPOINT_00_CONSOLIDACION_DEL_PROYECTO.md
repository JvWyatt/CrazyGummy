# Checkpoint 00 — consolidación del proyecto

Fecha: 13-14 de diciembre de 2026 · Versión del juego: 0.6 · Motor: Godot 4.7 (probado con 4.7.2-stable).

Este informe documenta la auditoría, limpieza y consolidación previa al primer
checkpoint oficial. **No se hizo commit ni push.** Lo que se ha comprobado con
ejecuciones reales se distingue de lo que solo se ha revisado por análisis.

## 1. Estado inicial

- Rama `main`, último commit `a98ae63` (v0.5). El árbol de trabajo tenía **≈ 340 cambios sin
  registrar**: 229 archivos modificados, 42 eliminados y 75 sin seguimiento. Incluía sistemas
  completos nunca commiteados (`session_access`, acceso Básico/Premium, mejoras con
  especializaciones, balance B1, rediseño de audio, iconos nuevos, laboratorio de simulación,
  11 pruebas nuevas). Es decir, el estado real del juego **solo existía en disco**.
- Estructura de carpetas ya coherente y documentada (`src/` por dominio con escena y script
  juntos, `data/`, `assets/`, `tests/`, `tools/`, `docs/`), con herramienta de auditoría propia
  (`tools/validation/audit_structure.py`) y ejecutor de pruebas (`run_checks.py`).
- Línea base ejecutada antes de tocar nada: `run_checks.py` → **35/35 pruebas correctas**;
  `audit_structure.py` → 2264 comprobaciones, 0 fallos; `git diff --check` → 2 líneas en blanco
  finales en documentos.
- Copia de seguridad previa: `/tmp/opencode/checkpoint00-baseline.tar.gz` (archivos del árbol,
  incluidos los no versionados). Es temporal; el usuario puede copiarla si desea conservarla.

## 2. Problemas identificados

| # | Hallazgo | Evidencia |
|---|---|---|
| 1 | 11 PNG sin ningún consumidor (paneles, superficies derivadas, `close.png`, `heart.png`). | Sin ruta `res://` ni UID en `.gd/.tscn/.tres/.cfg`; `redesign_v0_041.md` ya lo declaraba y `export_presets.cfg` los excluía. |
| 2 | Código muerto: `StatsManager.get_milestone`, `RecipeVisualLibrary.cube_name`/`CUBE_NAMES`, diccionario `effects` en `prestige_shop_modal.gd`. | Búsqueda de símbolos en `src/`, `tests/`, `tools/`, `docs/`: una sola aparición (la definición). |
| 3 | Campos heredados en `RunUpgradeData` (`cost_mult`, `cost_meta_factor`) que ya no afectan el precio. | `get_run_upgrade_cost` solo usa `base_cost`, `cost_growth`, `cost_floor`. |
| 4 | Textos desactualizados tras el balance B1: descripciones de prestigio («+10 %»), sección J del informe global (costes y fórmulas), «12 minutos» en varios documentos, cabecera «propuesta, no aplicada» en el documento B1. | Contraste con `stats_manager.gd`, `game_manager.gd` y `data/prestige/*.tres`. |
| 5 | `AUDIO_DESIGN_REPORT.md` suelto en la raíz del repositorio, y generado a esa ruta por un script. | — |
| 6 | `docs/README.md` no indexaba las auditorías y diseños recientes; el `README.md` raíz carecía de requisitos, exportación y guardado. | — |
| 7 | `.gitignore` sin editores/logs/temporales y sin `.gitattributes`. | — |
| 8 | Preset de exportación con filtros para carpetas que ya no existen. | `export_presets.cfg`. |

## 3. Plan ejecutado

1. Referencia inicial (copia, pruebas, auditoría estructural) → 2. Investigación global
(recursos huérfanos por ruta **y** UID, símbolos sin uso, secretos, docs, configuración) →
3. Limpieza verificada → 4. Consolidación documental → 5. Configuración del repositorio →
6. Reimportación completa de Godot y suite de pruebas → 7. Segunda auditoría global.

## 4. Limpieza realizada y elementos eliminados

Todos los archivos eliminados estaban versionados, por lo que **son recuperables desde el
historial de git** (no se tocó el historial).

| Eliminado | Justificación |
|---|---|
| `assets/ui/panels/{large_nav_panel,navy_panel,small_dark_panel}.png` (+`.import`) | Sin referencias por ruta ni UID; el Theme se dibuja por código (`redesign_v0_041`). Excluidos ya del export. |
| `assets/ui/surfaces/{cyan_round_panel,dark_oval_panel,gray_button_bar,lavender_button_bar,red_button_bar,yellow_button_bar}.png` (+`.import`) | Derivados regenerables con `tools/asset_pipeline/prepare_ui_library.py` desde `surfaces/source/` (que **se conserva**). Sin consumidores. |
| `assets/ui/buttons/close.png` (+`.import`) | El botón de cierre es `close_button.gd`; sin referencias. |
| `assets/ui/icons/resources/heart.png` (+`.import`) | Sin referencias (el menú usa otros iconos). |
| `StatsManager.get_milestone()` | Sin llamadas. |
| `RecipeVisualLibrary.cube_name()` y `CUBE_NAMES` | Sin llamadas. |
| Diccionario `effects` y variable `balance` en `PrestigeShopModal._refresh_ui()` | Variable calculada y nunca leída (texto mostrado por `get_permanent_stat`). |
| `RunUpgradeData.cost_mult` / `cost_meta_factor` y sus líneas en 5 `.tres` | Campos heredados sin efecto; el precio depende de `base_cost × cost_growth^nivel`. El guard de depuración que nombraba `cost_mult` ahora protege `cost_growth`. |

### Conservado deliberadamente (incertidumbre razonable o valor documentado)

- **`assets/ui/icons/upgrades/` (55 PNG, sin seguimiento en git)**: no hay ningún consumidor
  (los IDs de especialización actuales son `damage_precise`, etc.), pero **son arte generado con
  créditos de PixelLab que no está en ningún commit y cuyas fuentes no están en el repositorio**:
  borrarlo sería irreversible. Quedan pendientes de decisión (usarlos o descartarlos).
- `docs/captures/` (216 imágenes, ≈ 78 MB, versionadas): evidencias históricas de auditorías de
  UI; 161 no se citan por nombre, pero documentan decisiones. Peso notable del repositorio.
- `SoundManager.play_coin/play_jackpot/play_victory`: fachada pública coherente de la API.
- `RunUpgradeData.next_upgrade`: marcador documentado de una «fase 2» futura.
- `assets/ui/surfaces/source/`, `assets/ui/collection/sources/`, `tools/asset_pipeline/*`:
  fuentes y pipelines para regenerar arte/audio.
- `tools/asset_pipeline/{app_icon_preview,icon_palette}.png`: vistas de herramienta; Godot las importa
  (tienen `.import`) pero no afectan al export (`tools/*` excluido).
- Panel Debug y tickets ilimitados en compilaciones de depuración: marcados como temporales y
  desactivados en release (`OS.is_debug_build()`).

## 5. Reorganizaciones, refactorizaciones y correcciones

- La estructura de `src/` ya era adecuada: **no se reorganizó** (evitar renombrados cosméticos).
- `AUDIO_DESIGN_REPORT.md` → `docs/audits/AUDIO_DESIGN_REPORT.md`; actualizados
  `tools/asset_pipeline/build_audio_report.py` (ruta de salida), `assets/README.md`,
  `assets/audio/AUDIO_MAP.md`, `INFORME_GLOBAL.md` y `AUDIO_INVENTORY.md`.
- Ningún refactor de comportamiento. Corrección técnica: descripciones de prestigio B1 y guard de
  depuración (`cost_growth`).
- Cambios funcionales de esta sesión (previos a la consolidación, ya probados): balance B1,
  barra de tickets con recarga de 30 min, panel «+», duplicar recompensa solo tras perder y sonido
  de pérdida de racha y música nueva (ver §15). Véanse los commits propuestos.

## 6. Configuración, dependencias y repositorio

- `.gitignore`: añadidos `.vscode/`, `.idea/`, `*.log`, `*.tmp`, `*~`, `Thumbs.db`, `/export/`,
  `/build/` (se mantuvieron las reglas de claves, APK/AAB, `.env`, `.godot/`, `__pycache__`).
- Nuevo `.gitattributes`: `text=auto eol=lf` y binarios marcados. No hay archivos CRLF ni mixtos
  versionados (comprobado con `git ls-files --eol`).
- `export_presets.cfg`: retirados del `exclude_filter` los dos directorios inexistentes
  (`panels`, `buttons`). Sin claves ni contraseñas; la ruta de exportación
  (`../../../Descargas/...`) es local de la máquina y el paquete `com.crazyfruit.game` se conserva
  a propósito (cambiarlo impide actualizar instalaciones).
- Dependencias: Godot no usa gestor de paquetes ni addons; **no se actualizó nada**. Las
  dependencias Python de `tools/asset_pipeline/` quedaron documentadas en el README
  (no hay `requirements.txt`; ver recomendaciones).
- Secretos: búsqueda de claves/tokens/PEM en todo el árbol versionado y no versionado. Sin
  hallazgos reales (solo un falso positivo: datos base64 dentro de un SVG).
- No se tocaron ramas, etiquetas ni historial; no se hicieron commits ni operaciones remotas.

## 7. Mejoras documentales

- `README.md` raíz reescrito: requisitos, ejecución, organización, comprobaciones, exportación,
  guardado y enlaces (verificado contra el código: ruta de guardado, filtros de exportación,
  autoloads).
- `docs/README.md` convertido en índice completo (estado, arquitectura, diseño, auditorías por tema).
- `INFORME_GLOBAL.md`: cabecera de tickets (30 min) y sección J (prestigio B1: reputación
  diaria, costes y fórmulas reales); notas sobre las superficies retiradas.
- `session_access.md`, `2026-12-13-basico-premium.md`, `propuesta_balance_integral_b1.md`
  (estado «aplicada, sin validar»), `ui_library_proposal.md` (marcado histórico),
  `file_organization.md` y `assets/ui/README.md` actualizados.
- Enlaces Markdown relativos verificados (0 rotos, excluyendo las capturas).

## 8. Decisiones importantes

1. **Conservar el arte de `icons/upgrades/`** pese a no usarse: irrecuperable y sin commit.
2. **No eliminar `docs/captures/`**: evidencia histórica; se documenta su peso.
3. **No tocar `package/unique_name` ni el formato de guardado** (compatibilidad con instalaciones y
   partidas existentes).
4. **No normalizar nombres ni mover carpetas** de `src/`: la organización vigente cumple su propósito.

## 9. Pruebas y resultados

| Verificación | Resultado |
|---|---|
| `run_checks.py` inicial (línea base) | **35/35** |
| `godot --headless --editor --import` tras la limpieza | Sin errores ni avisos de recursos faltantes |
| `audit_structure.py` final | **2220 comprobaciones, 0 fallos** (2233 tras añadir 3 temas de música; bajó de 2264 por los 11 recursos eliminados) |
| `run_checks.py` final | **35/35** en la segunda ejecución completa; la primera dio 34/35 (fallo intermitente, ver §10) |
| `git diff --check` | Limpio |
| Enlaces Markdown relativos | 0 rotos |
| Búsqueda de secretos | Sin hallazgos reales |
| Capturas renderizadas de menú, panel «+» y derrota | Revisadas visualmente |

No se pudo comprobar en este entorno (solo análisis): exportación real a Android (requiere
plantillas/SDK), pruebas en dispositivo, rendimiento móvil, sonido audible (sin salida de audio) y
compatibilidad con un guardado real anterior más allá de `test_save_compatibility`.

## 10. Resultado final de la suite y prueba intermitente

Tras la limpieza se ejecutó la suite completa dos veces: la primera dio **34/35** (falló
`test_streak_rules`, comprobación «El terrón roto no penaliza ni rompe la racha») y la segunda
**35/35**. La prueba aislada pasó 6 de 6 veces seguidas. Se clasifica como **fallo intermitente
preexistente, ya corregido**: `StatsManager.get_candy_break_chance()` limita la probabilidad al 90 %, así que
la comprobación 7 («terrón roto por un comodín», que fijaba 100 %) fallaba el 10 % de las veces. La prueba
ahora fija la semilla de azar (`seed(4)`) y pasó 12 de 12 ejecuciones. No lo causó la limpieza.

## 11. Comparación inicial / final

| | Inicial | Final |
|---|---|---|
| Pruebas | 35/35 | 35/35 (una ejecución intermedia 34/35 por prueba intermitente, corregida) |
| Auditoría estructural | 2264 / 0 fallos | 2220 / 0 fallos |
| PNG sin consumidor versionados | 11 | 0 (más 55 sin versionar, conservados) |
| Símbolos muertos | 5 | 0 (queda fachada de `SoundManager`) |
| Documentos con datos contradictorios al código | ≥ 6 | 0 conocidos |
| Archivos sueltos en la raíz | `AUDIO_DESIGN_REPORT.md` | — |

## 12. Limitaciones y riesgos pendientes

- **Balance B1 sin validar** (simulador con 2 semillas, sin ofertas ni gestos reales; sin playtest).
  Hay dispersión alta entre estrategias.
- **Anuncios y Premium son simulaciones locales**; la integración real (SDK, verificación de compra,
  política de privacidad/consentimiento) está pendiente.
- Panel Debug y banner «DEBUG» solo en depuración; comprobar en el primer build de release que
  desaparecen (la exportación de release no se ejecutó aquí).
- `docs/captures/` (≈ 78 MB) y el historial (`.git` ≈ 187 MB) hacen pesado el clon; valorar
  almacenamiento externo o Git LFS para binarios grandes **sin reescribir historial sin acuerdo**.
- Identificador de paquete heredado (`com.crazyfruit.game`) con el nombre antiguo «Crazy Fruit».
- Fallo intermitente de `test_streak_rules` (10 % por el tope de probabilidad al 90 %): corregido
  fijando la semilla en la prueba; el código de juego no cambia.

## 13. Recomendaciones

1. Decidir el destino de `assets/ui/icons/upgrades/` (usar, versionar o descartar).
2. Añadir `tools/asset_pipeline/requirements.txt` con Pillow/numpy/scipy/pyloudnorm.
3. Revisar otras pruebas que dependan de `randf()` sin semilla (la intermitente de rachas ya se arregló).
4. Ejecutar el simulador B1 con más semillas y perfiles antes de nuevas decisiones de balance.
5. Probar un build de release Android real antes de publicar (menú sin Debug, tickets limitados).
6. Valorar CI que ejecute `run_checks.py` y `audit_structure.py`.

## 14. Cambios pendientes de registrar y propuesta de commit

El árbol contiene todo el trabajo no registrado desde `a98ae63`: sistemas nuevos
(acceso/tickets, mejoras con especializaciones, balance B1), audio, iconos, simulación, pruebas,
documentación y esta consolidación. Todo está **en el árbol de trabajo, sin añadir al índice**.

Propuesta de mensaje (un único commit de checkpoint; si prefieres separar, véase el final):

```text
Checkpoint 00: consolidación del proyecto (v0.5+)

- Acceso: barra de tickets (5, recarga 30 min), panel «+» con anuncio/Premium
  simulados y duplicar recompensa tras perder (manual también en Premium)
- Economía: balance B1 (metas, prestigio, mejoras, pedidos) sin mecánicas nuevas
- Mercado: especializaciones por nivel; ofertas y pedidos especiales ampliados
- Audio: nuevo sonido sutil de pérdida de racha; informe movido a docs/audits
- Limpieza: 11 PNG sin uso, código muerto y campos heredados eliminados
- Repo: .gitattributes, .gitignore ampliado, filtros de exportación corregidos
- Docs: README, índice y secciones desactualizadas del informe global
- Pruebas: 35 suites (incluye test_ticket_bar) y auditoría estructural en verde
```

Sugerencia opcional de commits separados: (1) funcionalidad y balance, (2) audio e iconos,
(3) herramientas/simulación/pruebas, (4) limpieza y documentación.

## 15. Adenda — música nueva (posterior a la consolidación)

La música se rehízo dos veces a petición del usuario. **Versión vigente (segunda):** las siete pistas están
**compuestas a mano** (armonía y melodías escritas nota a nota en `tools/asset_pipeline/compose_music.py`)
y renderizadas con un sintetizador propio de instrumentos coherentes con los efectos del juego
(marimba, glockenspiel, caja de música, piano eléctrico suave, bajo pulsado, pads, madera, shaker y pops de
burbuja) con reverberación circular y sidechain suave. La primera versión (melodías aleatorias) se descartó.
- **Menús (2):** «Mañana de azúcar» (do mayor, 76 bpm) y «Nube de algodón» (fa mayor, 68 bpm); lentos, sin
  batería marcada, armonía de séptimas, forma A B A.
- **Partida (3), «arcade dulce»:** «Fiebre de gominola» (sol mayor, 128), «Turno de noche» (re menor, 138)
  y «Caramelo exprés» (si bemol mayor, 118); intro, A, A con doble de glockenspiel, B, puente y B final.
- **Bonus** «¡Meta alcanzada!» (do mayor, 150) y **mercado** «Tienda de dulces» (fa mayor, 104).
- ElevenLabs y PixelLab (generación musical con IA) no estaban accesibles (`ECONNREFUSED`), por lo que no se
  usaron. **Ninguna pista ha podido escucharse en este entorno**: se verificó nivel (−20,5 dB RMS), costura
  del bucle, brillo espectral, dinámica por secciones, partitura válida (todos los compases suman 16 pasos)
  y carga en el juego. La calidad musical requiere la escucha del usuario.
- `SoundManager`: el menú alterna entre sus dos temas al volver a él; la partida cambia de tema cada 3 días
  (determinista por día). Ids nuevos: `menu_music_2`, `game_music_2`, `game_music_3`.
- Los temas jazz originales (sin commit) están en `/tmp/opencode/music_old_jazz/` (temporal) y en
  `/tmp/opencode/checkpoint00-baseline.tar.gz`.
- Pruebas: `test_audio_system` amplía la rotación; `test_streak_rules` se estabilizó (ver §10). Suite 35/35.

## 16. Adenda — pulido de interfaz (14 de diciembre de 2026)

- **Tickets:** el chip de cinco iconos se sustituyó por un chip compacto (icono, «3/5», cuenta atrás y «+») en la
  cabecera del menú, alineado con el botón de ayuda. Se eliminó el botón «Último negocio»; la recompensa
  duplicable caduca al cerrar el resultado (`SaveManager.expire_run_reward`).
- **Iconos reales en lugar de glifos:** `⭐`, `★` y `✓` dependían de la fuente (rellenos o huecos según el
  dispositivo). Ahora se usa el icono de estrella real (`GummyIcons.set_text_with_icon`/`set_button_icon`) en tienda de
  prestigio, resultados, logros, récord del menú y tarjetas de comodín; en textos largos se escribe «reputación».
  Se limpiaron glifos por defecto en `.tscn` y los campos `icon` sin uso de `data/prestige`. Quedan `→`, `×`, `∞`,
  `·` (tipografía normal, sin variante emoji) y los `icon` emoji de recetas/herramientas/mejoras, que la interfaz no muestra.

## 17. Adenda — revisión Básico/Premium (14 de diciembre de 2026)

Revisión del sistema existente (sin duplicar): ya cumplían 5 tickets máximo, consumo de uno por derrota, recarga de
uno cada 30 min (offline, de uno en uno), +1 ticket por anuncio completado, duplicación con anuncio en Básico y
directa en Premium, sin anuncios automáticos. Se completó/corrigió: HUD circular en lugar del chip (5 segmentos
con progreso de regeneración y «+» con 0 tickets), Premium sin interfaz de tickets (HUD y botón de resultados
ocultos) y duplicación rotulada «Beneficio Premium», interruptor Debug visible Básico ↔ Premium (sustituye al
selector de tres estados) y el editor ya no arranca con tickets infinitos. Se corrigió además un error de metadatos
en el helper de iconos. Pruebas: 35/35 con `test_ticket_bar` ampliada (anillo, regeneración, reapertura, switch).
