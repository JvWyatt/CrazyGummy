# Renovación gráfica v0.042 (PixelLab)

## Criterio
Se revisaron todos los gráficos con capturas del juego real. **Se conservan** los iconos
que ya funcionan (moneda, reloj, trébol, trofeo, estrella, ajustes, info, pausa, play, candado,
cubo), las 30 ilustraciones de recetas/herramientas, las cartas, el fondo y los flotantes.
Solo se reemplazó lo que confundía o no existía.

## Problemas detectados y solución
| Problema | Solución |
|---|---|
| Potencia y Resistencia (y las familias Fuerza y Aguante) compartían el mismo rayo | Guante (`glove`) y corazón (`heart`) |
| Pestañas del mercado solo con texto | Iconos `tab_cart`, `tab_upgrade`, `tab_recipe`, `tab_workshop` |
| Ofertas de La Carreta con monedas y relojes repetidos, y una en blanco | 11 iconos propios `offer_*` |
| Logros sin indicador visual del nivel | Medallas bronce, plata, oro y platino (la dorada generada; las otras recoloreadas con script), también en el aviso de logro |
| Ventajas de prestigio todas con el mismo rayo | `perk_case`, `perk_crit`, etiqueta de precio, carrito, libro, cartas |
| Rama Negocio y familia Negocio con una moneda genérica | Bolsa de monedas (`bag`) |
| Iconos de menú Progreso y Comodines planos (atlas SVG) | `menu_progress`, `menu_cards` |
| Racha sin símbolo | Llama (`streak_flame`) en el anillo del HUD |
| Aviso del pedido especial sin icono | Campana (`special_bell`) en el mercado y regalo (`prize`) en el premio |
| Iconos de las tarjetas de mejora demasiado pequeños | Hueco de icono de 28 a 50 px |
Los botones de cerrar ya dibujan su X por código (`CandyStyleBox`, `cross`), no faltaba ninguno.

## Presupuesto PixelLab
Plan de prueba: 40 generaciones, un trabajo a la vez. `create_image_pixflux` y `create_image_pixen`
cuestan 1; Pro Flash 5–9; Pro 10–25. Se usaron **28**:
2 de prueba (guante con Pixen, corazón con Pixflux), 25 iconos y 1 repetición (el maletín salía
casi negro sobre fondo oscuro). Quedan 12. Se descartó `pace` como icono de Ritmo (salió una
caja de regalo) y se reutilizó como premio del pedido especial.

## Método (coherencia visual)
- Modelo `create_image_pixflux`, 64×64, fondo transparente, **paleta forzada** extraída de los
  iconos actuales (`tools/asset_pipeline/icon_palette.png`) y el mismo prompt de estilo.
- `tools/asset_pipeline/process_icons.py`: contorno de 1 px en ciruela oscura (el tono del
  contorno del texto), escala ×2 sin suavizar y derivación de las medallas por cambio de tono.
- Prompts: ver `tools/asset_pipeline/icons_spec.md`.

## Segunda etapa (no hecha)
- Rediseño de las cartas de comodín con ilustración propia por familia y marco por rareza.
- Gemas o sellos de rareza, banners de día y de pedido especial, pantalla de resultados.
- Tabla de iconos para herramientas de HUD (hoy atlas SVG pequeño).
- Unificar el estilo: los iconos nuevos son pixel art con volumen y brillo; los antiguos son
  ilustraciones brillantes. Conviene decidir si se migra todo a pixel art o se mantiene la mezcla.

## Copias de seguridad
`~/Descargas/CrazyGummy_graphics_backup/` (iconos y `gummy_icons.gd` originales; además, git).
