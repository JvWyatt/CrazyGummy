# Ayudas táctiles de las tiendas

## Alcance y decisión

Se mantienen distribución, arte, precios y reglas. Una ayuda flotante explica los
iconos al soltar un toque corto; no se añaden párrafos permanentes a las tiendas.
No se usa el tooltip automático de escritorio: por sí solo no resuelve el toque
en móvil. Se reutilizan la escena `card_tooltip.tscn` y el Theme del juego.

`ShopIconHelp` separa la consulta de la compra. Un velo invisible intercepta el
gesto de cierre, incluso encima de COMPRAR, PRODUCIR, EQUIPAR o ELEGIR. Otro toque
cierra la ayuda; también se puede cerrar con la acción `ui_cancel`. No caduca
mientras se está leyendo. Desplazar la lista, cambiar de pestaña, ocultar la tienda
o redimensionar la pantalla la cierra. La animación de apertura puede moverla con
su icono sin perder el texto.

## Inventario cubierto

| Superficie | Iconos consultables | Fuente semántica |
|---|---|---|
| Mercado / Ofertas | Arte de las 67 ofertas y todas sus fichas de efectos, incluidas contrapartidas y días libres | `ShopOffers`, `ShopHelpText.effect` |
| Mercado / Mejoras | Arte de las 5 mejoras; fichas de impacto antes/después; cinco tramos y rombo de especialización | Definiciones y vista previa real de `StatsManager` |
| Especializaciones | Los 30 tipos, tanto elegidos como ofrecidos en la fila y en el selector | `UpgradeSpecializations`, rango elegido y descripción del efecto |
| Mercado / Recetas | Arte de las 20 recetas, dureza/recompensa base y cada rasgo | `RecipeTraits`, datos de receta y textos específicos para rasgos |
| Mercado / Taller | Arte de las 10 herramientas, su rasgo y ficha de potencia | `ToolData` |
| Prestigio | Iconos de las 5 mejoras repetibles y 8 ventajas | `PrestigeUpgradeData` y explicación del atributo; permanencia explícita |

Las recetas y herramientas bloqueadas conservan la silueta y no revelan sus
beneficios. Navegación, monedas y botones de compra ya tienen texto; no se les
asigna una consulta que sustituya su acción.

El significado se asocia al efecto y al contexto, no únicamente al dibujo.
Ejemplos: el icono de dureza en Mejoras explica **golpes necesarios**, mientras que
en Recetas explica **dureza base**; el icono de resistencia puede indicar reserva
máxima o recuperación al romper un cubo. Se conservan las fracciones de
probabilidad (p. ej., +0,5 puntos), sin redondearlas a +1 o cero.

## Verificación

`tests/ui/test_shop_icon_help.gd` recorre los catálogos completos y envía eventos
`InputEventScreenTouch` y ratón emulado a un `SubViewport` con las tiendas reales.
Para cada ayuda comprueba:

- Descripción no vacía e informativa y apertura mediante toque.
- Texto dentro de la pantalla, sin líneas recortadas y sin tapar su icono.
- Cierre encima de un botón sin compra ni cambio de niveles, recetas o herramienta.
- Saldo, reputación y elecciones intactos.

También recorre representantes de todos los puestos en 720×960, 720×1280,
720×1600 y 960×1280, comprueba arrastre desde iconos y una compra real por toque
después de cerrar las ayudas. Con `-- --capture` guarda capturas renderizadas en
`/tmp/opencode/shop_help_*.png`.

```bash
python3 tools/validation/run_checks.py --godot /ruta/a/godot \
  --output /tmp/opencode/shop-help-checks --timeout 600 \
  test_shop_icon_help test_ui_layout test_touch_interaction test_collection_art \
  test_shop_stats test_shop_flow test_run_upgrades test_typography test_internal_names
```

La cobertura es automatizada y de escritorio renderizado. **No certifica pruebas
en teléfono físico**, tacto percibido ni safe area real del dispositivo.

### Resultado final

- **9/9 regresiones dirigidas correctas.** Logs en [`shop_icon_help/evidence/`](shop_icon_help/evidence/).
- **405 consultas individuales, 3.245 comprobaciones y 0 fallos** en la prueba nueva,
  incluyendo repeticiones representativas en las cuatro resoluciones. El log
  `test_shop_icon_help.log` enumera cada icono, su texto y el resultado.
- **20 capturas renderizadas** (cinco superficies × cuatro resoluciones), generadas
  con `tools/captures/capture_shop_help.gd`; se conservan ocho evidencias seleccionadas
  en [`shop_icon_help/captures/`](shop_icon_help/captures/), incluida la vista conjunta.
- Revisadas las cinco superficies: texto legible, contraste alto, sin recortar la
  descripción ni tapar el icono consultado. La ayuda puede cubrir temporalmente
  otras filas; su velo evita activar las acciones subyacentes.
- `git diff --check` correcto. No se modifican precios, balance, guardados ni lógica
  de compra. Se conserva el diseño de las tiendas.
- El motor emite avisos `ObjectDB/resources` al cerrar los arneses; las pruebas no
  certifican ausencia de fugas. No hay errores de script ni de shader en los logs.

![Ayudas de las cinco superficies](shop_icon_help/captures/shop_help_overview.png)
