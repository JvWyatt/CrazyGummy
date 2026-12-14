# Mejoras visuales v0.5 — cierre, terrón, comodines, estadísticas y tienda de mejoras

Solo presentación: no cambian mecánicas, cálculos, precios ni progresión.

| Área | Cambio | Dónde |
|---|---|---|
| Botones de cierre | X de 40 px, blanca con contorno, sobre el botón rojo (el tema tipográfico pisaba el tamaño con 22 px) | `typography_theme.gd`, `gummy_design_system.gd`, `ui_theme.gd` |
| Terrón de azúcar | Icono nuevo: cubo de caramelo ámbar translúcido con granos de azúcar; nombre «Terrón de azúcar» | `assets/ui/icons/shop/offer_sugar.png` |
| Tarjetas de comodín | Cada elemento en su franja: rareza (píldora), medallón, nombre (2 líneas), efecto, descripción (3 líneas) y progreso; el texto se ajusta a su caja | `joker_card.gd` |
| «Elige un comodín» | Una sola línea (la etiqueta ya no se encoge dentro de su fila) | `card_selection_modal.tscn` |
| Galería de comodines | 3 columnas de 184 px en lugar de 4 fijas que se cortaban | `cards_modal.tscn/.gd` |
| Estadísticas | Resumen del negocio + secciones Golpes, Economía y Suerte; cada dato con insignia, icono propio, etiqueta y valor | `stats_modal.gd`, `stat_tile.gd` |
| Iconos nuevos | 9 de estadísticas, generados con las mismas referencias de las tiendas (ver `tools/asset_pipeline/icons_spec.md`) | `assets/ui/icons/stats/` |
| Tienda de mejoras | Cinco filas en una columna con el mismo lenguaje que Ofertas/Recetas/Taller; sin marco interior en las pestañas | `run_upgrade_row.gd`, `run_upgrade_modal.gd` |

Datos de la franja «Este negocio» (ya existían en el juego): día actual, gomitas producidas y racha actual.
Capturas de revisión: `tools/captures/capture_ui_v2.gd` (argumentos: alto y ancho) y `capture_joker_cards.gd`.
