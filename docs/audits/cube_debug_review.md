# Revisión de compras, cubo → gomita, movimiento y Debug

Estado: 7 de octubre de 2026. Cambios limitados a la solicitud de revisión.

## Compras

`CollectionCard` tenía el botón en el reverso, bajo un velo de bloqueo dibujado
después de él. El botón ahora es `Column/ActionButton`, dentro de la tarjeta y
fuera de la cara que gira. Siempre muestra `$precio`, `DISPONIBLE`,
`EN USO`, `EQUIPAR` o `BLOQUEADO`, con disabled calculado por la tienda real.
El velo solo cubre el frente; no intercepta/oculta datos ni botones del reverso.
No cambian precios, descuentos, compras en cadena ni cobros.

## Auditoría de las 20 recetas

La variante de `RecipeVisualLibrary` se resuelve para ambos modelos, con copias
materiales locales y coordenadas normalizadas al AABB de cada mesh. Los colores
runtime y su selección aleatoria siguen compartidos. La gomita adapta la misma
distribución a su geometría, sin asignar un color identificador por receta.

| Tier / ID | Cubo | Variante compartida final | Resultado de la revisión |
|---|---|---|---|
| 1 `bear_classic` | 1 Clásico | Liso | Ya coherente en un tono; conserva el acabado original de la gomita y el cubo lo acompaña |
| 2 `ring` | 1 Clásico | Horizontal bicolor | Gomita adaptada: antes salía de un solo tono |
| 3 `ring_premium` | 1 Clásico | Vertical bicolor | También incoherente: su acabado satinado anterior no incluía la división del cubo; se conserva el cubo |
| 4 `worm` | 2 Ondulado | Liso | Gomita lisa conservada; cubo trasladado a familia 2 como se pidió |
| 5 `worm_premium` | 2 Ondulado | Centro contrastante con azúcar parcial | Ambos adaptados al centro azucarado solicitado |
| 6 `bottle` | 2 Ondulado | Horizontal azucarado | Gomita adaptada a división y azúcar del cubo |
| 7 `bottle_premium` | 2 Ondulado | Vertical azucarado | Gomita adaptada a división vertical y cobertura del cubo |
| 8 `heart` | 2 Ondulado | Extremos azucarados | Ambos adaptados para no duplicar la nueva variante central del Gusano Premium |
| 9 `heart_premium` | 3 Facetado | Horizontal bicolor | Gradiente anterior sustituido por la división del cubo |
| 10 `fish` | 3 Facetado | Horizontal azucarado | Conserva lenguaje azucarado; añade la distribución del cubo |
| 11 `fish_premium` | 3 Facetado | Vertical azucarado | Bicolor previo no equivalía a división vertical con azúcar; gomita adaptada |
| 12 `crocodile` | 3 Facetado | Banda con azúcar parcial | Gomita adaptada; la banda sigue su eje longitudinal Z, no su delgada altura |
| 13 `crocodile_premium` | 4 Relieve | Horizontal azucarado | Azúcar conservada, división traducida al eje longitudinal de la gomita |
| 14 `shark` | 4 Relieve | Vertical azucarado | Marmoleado previo incoherente; gomita adaptada al cubo |
| 15 `shark_premium` | 4 Relieve | Banda con azúcar parcial | Nácar previo incoherente; gomita adaptada al cubo |
| 16 `dragon` | 4 Relieve | Extremos azucarados | Gomita adaptada a extremos/cobertura del cubo |
| 17 `dragon_premium` | 5 Corona | Horizontal azucarado | Azúcar conservada; distribución horizontal equivalente |
| 18 `unicorn` | 5 Corona | Vertical azucarado | Gomita adaptada a división y cobertura del cubo |
| 19 `unicorn_premium` | 5 Corona | Banda con azúcar parcial | Vetas previas incoherentes; gomita adaptada al cubo |
| 20 `bear_crown` | 6 Corona + | Extremos azucarados | Gomita adaptada a extremos/cobertura del cubo |

Los seis GLB existentes permanecen; solo cambia la asignación solicitada del
Gusano normal. Los GLB 5/6 idénticos siguen siendo una sola familia a efectos de
unicidad. La familia 2 necesita ahora cinco lecturas: liso, centro azucarado,
horizontal azucarado, vertical azucarado y extremos azucarados. El catálogo
reutiliza las variantes existentes, sin nuevos meshes o shaders por receta.
Las variantes doradas mantienen el oro opaco en ambos modelos.

## Movimiento

- Se libera el modelo al producir la gomita, sin esperar al fade del sprite
  lógico. `block_destroyed` continúa emitiéndose una única vez y no duplica pago.
- `Ballistic` conserva velocidad X/Y, gravedad, paredes, escape y origen actual.
- Se transfiere el basis del cubo y su velocidad angular, en vez de reiniciar la
  orientación frontal y sustituir el giro por un balanceo desconectado.
- Sin giro previo, no se inventa giro. Con giro previo, continúa en los tres ejes.
- Gusano y Gusano Premium usan flexión procedural local de vértices, aplicada
  solo al producto liberado. Cocodrilos y tiburones tienen flexión menor; el resto
  conserva la base común. No se añaden cuerpos blandos ni simulación cara.
- El oro usa el shader existente: las formas flexibles doradas reciben un
  squash/stretch local ligero manteniendo su material.

## Debug existente ampliado

Se conserva `PrestigeDebugPanel.tscn` y su script; no hay otro menú ni autoload.
El componente usa `DebugSession.gd` como adaptador a los sistemas reales. Al
iniciar una prueba, la misma instancia se mueve al CanvasLayer `Main/Modals`
para seguir accesible sobre gameplay y tiendas. Secciones:

| Sección | Controles |
|---|---|
| Jugador | Receta inicial real, herramienta inicial real, iniciar prueba, dinero/prestigio establecer/sumar/restar |
| Stats | Campos numéricos reales de BalanceData y entradas de StatsManager; probabilidades 0–1, crítico, multiplicadores, resistencia, ritmo, etc. |
| Mejoras | Nivel, base real cuando existe, incremento por nivel, base_cost, cost_mult y mínimo de potencia |
| Prestigio | Nivel, base real cuando existe, efecto por nivel, cost y prestige_price_growth (compartido por las cinco mejoras) |
| Recetas | Seleccionar, desbloquear, bloquear si queda otra disponible, generar cubo/gomita y editar HP/recompensas/precio/radio base temporal |
| Herramientas | Seleccionar, desbloquear, bloquear si no equipada, equipar/probar, editar damage y price reales |
| Gameplay | Dinero, resistencia actual, reloj, meta, progreso, racha, HP vivos/1 HP, Caramelo Duro y rotura, pausa/reanudar |
| Eventos RNG | Próximo crítico/dorado/Jackpot, Bonus, comodín concreto y elección de cartas de una rareza |
| Audio | IDs reales del catálogo, pistas de menú/juego y detener reproducción; silencio si faltan archivos |

No existe una asociación obligatoria receta → herramienta en el juego; la prueba
elige ambos catálogos reales y respeta sus stats. La prueba inicia con una única
receta seleccionada para facilitar la inspección. La progresión normal comienza
como siempre cuando no hay sandbox.

Las herramientas solo tienen potencia y precio: crítico y multiplicador crítico
son globales; no se inventan velocidad o crítico por herramienta. Las mejoras
de ganancias tienen base constante en la fórmula existente, no un nuevo campo
inventado. Jackpot/Bonus/racha usan sus probabilidades y valores derivados reales.
El nivel de potencia se reconstruye mediante `buy_run_upgrade`, conservando su
mínimo dependiente del daño, sin duplicar la fórmula en Debug.

### Temporalidad y restauración

- Modificar balance, niveles, recetas, herramientas o iniciar prueba crea un
  sandbox: duplica recursos y captura SaveManager, stats y estado de GameManager.
- Durante el sandbox, las APIs reales siguen funcionando, pero no escriben al
  disco. Esto incluye compras, comodines, logros y «Guardar y salir» de prueba.
- «Restaurar» por campo repone el valor original; «Restaurar todo / salir»
  reinstala recursos/estado originales, limpia objetivos y vuelve al menú.
- El control original de añadir Prestigio sigue usando el guardado real fuera
  del sandbox, como en la tarea anterior. Dentro de la prueba queda aislado.
- Los eventos forzados se consumen una sola vez mediante un adaptador opcional
  por grupo, sin modificar probabilidades normales. El grupo solo existe en
  sandbox; ausente, la tirada normal se mantiene.

### Retirada antes de publicar

Todo está marcado `TEMP DEBUG — REMOVE BEFORE RELEASE`:

1. Retirar instancia `PrestigeDebugPanel` y ext_resource `temp_debug` de MainMenu.
2. Retirar `src/ui/debug/prestige_debug_panel.tscn`, los dos scripts de
   `src/ui/debug/` y sus UID.
3. Retirar los bloques opcionales de ese marcador en SaveManager.save_to_disk,
   SwipeController (crítico) y GummyBlock (dorado/Jackpot).

Estos son los únicos puntos de integración temporal fuera del componente.
No se cambia esquema de guardado, IDs, fórmulas o catálogos persistentes.

## Verificación

- `test_revision_debug_physics.gd`: 101 comprobaciones, 0 fallos; sandbox,
  restauración, recursos originales intactos, dinero/prestigio grandes, niveles,
  efectos, precios, eventos de una sola tirada, compras y 16 escenarios de
  movimiento (cuatro formas × sin/con giro × velocidad vertical/lateral alta).
- `test_gummy_materials.gd`: 600 checks headless / 620 con comparación gráfica,
  0 fallos; identidad de las 20 parejas y unicidad dentro de familia.
- `test_collection_art.gd`: 1269 headless /1290 renderizadas, 0 fallos;
  cuatro resoluciones, botones, precio, tarjetas comprables/bloqueadas y toque.
- `test_gummy_visual.gd`: 75/0. `test_definitive_3d.gd`: 247/0.
- `test_debug_prestige_audio.gd`: 115 headless /117 renderizadas, 0 fallos.
- Tiendas 114/0, selección de comodín 15/0, toque 35/0, cierre de negocio 67/0.

Capturas de las 20 parejas con ambos tonos iguales:
`/tmp/opencode/gummy_20_same_colors.png`. Panel ampliado:
`/tmp/opencode/prestige_debug_720x960.png` y `prestige_debug_720x1280.png`.
Validación de escritorio Compatibility; no prueba física Android en esta tarea.
