# Crazy Gummy — propuesta visual con la biblioteca UI

> **Documento histórico.** Los PNG de `panels/` y los derivados de `surfaces/` aquí
> descritos se retiraron en el Checkpoint 00: el Theme se dibuja por código
> (ver [redesign_v0_041](../audits/redesign_v0_041.md)). Se conserva por decisiones y capturas.

## Resultado

Propuesta implementada sobre las pantallas reales: **confitería nocturna con
superficies brillantes**, paneles azul noche, acciones cian, navegación violeta,
prestigio dorado y cierres rojos. El arte existente de recetas, herramientas,
comodines y branding convive con la nueva biblioteca.

![Vista de seis pantallas](../captures/ui_proposal/overview.jpg)

## Selección de recursos

Se seleccionaron **22 de los 77 PNG** de `assets/ui/elements/`.

| Recurso fuente | Uso |
|---|---|
| `navy_panel.png` | Marco compartido de modales y HUD superior |
| `small_dark_panel.png` | Tarjetas de estadísticas y progreso |
| `large_nav_panel.png` | Resumen del día y objetivo de progreso |
| `cyan_round_panel.png` | Acciones principales y relleno de recursos |
| `lavender_button_bar.png` | Navegación secundaria y relleno de tiempo |
| `yellow_button_bar.png` | Compras de prestigio y Bonus |
| `red_button_bar.png` | Acciones de peligro |
| `gray_button_bar.png` | Acciones deshabilitadas |
| `dark_oval_panel.png` | Fondo vacío de barras del HUD |
| `red_close_button.png` | Cierres de modales, área táctil conservada |
| `money_icon.png`, `time_icon.png`, `lightning_icon.png` | Recursos del HUD y estadísticas |
| `lucky_icon.png` | Jackpot, fortuna y probabilidad de dorada |
| `cube_icon.png` | Ritmo y dureza de cubos |
| `gear_settings_button.png`, `blue_info_button.png` | Ajustes y Datos |
| `pause_button.png`, `green_play_button.png` | Pausa y Jugar |
| `trophy_icon.png` | Estrella de reputación: el dibujo manda sobre el nombre del archivo |
| `crown_icon.png` | Trofeo de logros: el archivo contiene un trofeo |
| `lock_button.png` | Símbolo compartido de bloqueo disponible mediante GummyIcons |

Los símbolos de Progreso y Comodines mantienen el atlas existente, ya que la
biblioteca no tiene equivalentes que representen mejor esas funciones.
No se incorporan switches, controles duplicados, rejillas prefabricadas ni paneles
con cierres incrustados. Las barras entregadas parcialmente rellenas no se usan
como imágenes de progreso: los valores siguen dibujándose mediante ProgressBar.

## Integración y acabado

- `GummyDesignSystem.gd` genera estilos sobre el Theme único. Padding, fuentes,
  tipografía, estados hover/pressed/disabled/focus y áreas táctiles se conservan.
- Se normalizaron seis superficies a 48 px de alto para que los cortes 9-slice
  funcionen también en botones de compra. Los originales permanecen intactos.
  `tools/asset_pipeline/prepare_ui_library.py` reproduce los derivados de
  `assets/ui/surfaces/` mediante Pillow.
- `src/ui/theme/game_ui_theme.tres` contiene las referencias explícitas a las texturas
  utilizadas y mantiene su UID. Se repararon referencias locales a una carpeta
  vacía y a los seis iconos antiguos ya retirados.
- Las tarjetas de compra y colección conservan sus bordes modificables por
  disponibilidad, compra, equipamiento y rareza. Su arte continúa siendo el propio
  de cada herramienta, receta o comodín.
- HUD: moneda, reloj y energía son imágenes separadas del texto; la racha queda
  centrada entre dos bloques del mismo ancho. Bonus usa tinta oscura sobre oro,
  sin multiplicar de nuevo el color dorado sobre la textura.
- Los iconos decorativos ignoran input. Los botones de cierre mantienen sus
  conexiones y reciben tooltip «Cerrar». X del mercado continúa avanzando el día.
- No se cambian fórmulas, precios, catálogo, desbloqueos, señales ni guardados.

## Evidencia visual

56 capturas de **14 estados en 4 resoluciones** en
[`ui_proposal/`](../captures/ui_proposal): 720×960, 720×1280, 720×1600 y
960×1280. Se capturó el Main real con fixtures en memoria y guardados aislados
en `/tmp/opencode/`; los importes y objetivos de las imágenes son datos de prueba.
El panel Debug temporal existente sigue visible en las capturas de menú.

Ejemplos a 720×1280:
[Menú](../captures/ui_proposal/Review_Menu_720x1280.png),
[HUD](../captures/ui_proposal/Review_Gameplay_720x1280.png),
[Bonus](../captures/ui_proposal/Review_Bonus_720x1280.png),
[Mercado](../captures/ui_proposal/Review_Market_720x1280.png),
[Herramientas](../captures/ui_proposal/Review_ToolStates_720x1280.png),
[Datos](../captures/ui_proposal/Review_Stats_720x1280.png),
[Prestigio](../captures/ui_proposal/Review_Prestige_720x1280.png),
[Ajustes](../captures/ui_proposal/Review_Settings_720x1280.png).

## Validación (Godot 4.7.2, Compatibility)

| Prueba existente | Comprobaciones | Fallos |
|---|---:|---:|
| `test_ui_layout.gd` | 7478 | 0 |
| `test_touch_interaction.gd` | 35 | 0 |
| `test_card_choice.gd` | 15 | 0 |
| `test_typography.gd` | 97 | 0 |
| `test_shop_stats.gd` | 114 | 0 |
| `test_compact_presentation.gd` | 37 | 0 |

La aserción antigua de telemetría se actualizó para comprobar el centro del
anillo entre Herramienta y Ritmo, en lugar de comparar el borde del anillo con
el margen exterior de Ritmo, que no contemplaba el bloque de herramienta.

Las pruebas de toque, elección y tipografía pasan sus aserciones, aunque el motor
informa al salir de cuatro instancias ObjectDB y dos Resources pendientes. La
prueba de layout, tiendas y la revisión renderizada terminan sin ese diagnóstico.

Revisión Godot completada: Theme centralizado, nodos decorativos sin input,
sin procesos nuevos por frame, recursos compartidos sin mutación por instancia,
rutas de nodos y señales conservadas.
