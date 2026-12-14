# Contenido integral — ofertas y días especiales

Auditoría: 12 de diciembre de 2026. Alcance exclusivo: `ShopOffers`, `DayOrders`
y `tests/gameplay/test_content_pools.gd`. No se añaden assets ni efectos nuevos.

## Resultado

- **64 ofertas:** 32 ayudas para el próximo día y 32 especialidades del negocio.
  Se conservan los trece IDs originales, precios y efectos. `amuleto` conserva
  excepcionalmente sus dos beneficios originales sin contrapartida.
- **24 jornadas especiales**, cada cinco días como antes. Se conservan los cinco
  IDs originales y sus reglas; diecinueve reglas nuevas combinan 2–3 ejes.
- Iconos existentes asignados por ID, no por azar ni por texto traducido. Varias
  combinaciones comparten ilustración coherente. `find()` devuelve `icon_key`;
  `icon_key(id)` sigue siendo compatible con la UI actual.
- No hay ofertas con la misma combinación exacta de efectos ni días idénticos.
  La prueba exige además al menos 45 perfiles de ejes distintos entre ofertas:
  el tamaño no depende de repetir una sola mejora con distintas magnitudes.

## Familias mecánicas

| Duración | Decisiones ofrecidas |
|---|---|
| Próximo día | Resistencia/tiempo, dureza/ritmo, ganancias/ritmo, doradas/tiempo, intervalo de obstáculos, protección de resistencia, reducción de meta, seguro de cumplimiento y combinaciones con un coste de ritmo, tiempo o dureza. |
| Negocio | Potencia/crítico frente a consumo o ritmo; resistencia frente a ritmo/coste; ganancias frente a meta/dureza; recompensa mínima frente a máxima; Jackpot frecuencia frente a premio; descuentos frente a producción; racha/protección frente a meta; doradas frente a dureza. |
| Jornada especial | Ventanas cortas, maratón, cubos duros o blandos, variación de ritmo, resistencia, obstáculos, doradas y cuota. No se modifica el temporizador fijo de los días ordinarios. |

Las ofertas nuevas diarias no superan +30% de ganancias, +25% de ritmo,
+20% de resistencia ni +2 p.p. de doradas por compra; las ofertas originales
mantienen sus cifras. Las especialidades nuevas tienen contrapartidas y bonificaciones
moderadas. La reputación especial se fija en **2 extra**, únicamente en días
especiales, en vez de crecer sin límite con el número del día. No se añaden premios
de cartas ni nuevas entregas periódicas desde estos catálogos.

## Contrato de efectos existente

Las ayudas siguen usando `Dictionary[String, float]`. Los consumidores diarios
existentes reciben exclusivamente:

| Clave | Consumidor |
|---|---|
| `energy_max`, `money`, `hardness`, `launch`, `golden` | Getters finales de StatsManager. |
| `obstacle_interval` | Intervalo de lanzamiento del obstáculo en StatsManager. |
| `time` | Duración de ronda en GameManager. |
| `target` | Cálculo de meta del día en GameManager. |
| `candy_free` | Consumo de protección del día en GameManager; **no** preserva racha. |
| `insurance` | Comprobación de cumplimiento al cerrar el día en GameManager. |

Las especialidades conservan `Array[[effect_type, value]]`, consumido por
`StatsManager.apply_run_effect()`. Solo se usan efectos ya implementados:
`damage`, `energy_max`, `money`, `jackpot`, `jackpot_multiplier`, `crit_chance`,
`launch_rate`, `reward_min`, `reward_max`, `block_hardness`, `energy_cost`,
`tool_price`, `recipe_price`, `upgrade_price`, `order_target`,
`golden_gummy_chance`, `all_prices`, `streak_bonus`, `candy_break_chance`.
No se propone ninguna clave adicional ni se crea contenido inerte.

## API compatible y puntos de integración

```gdscript
ShopOffers.find(id) # copia profunda con metadatos
ShopOffers.kind_of(id) # boost o specialty, semántica anterior
ShopOffers.icon_key(id)
ShopOffers.tags_for(id) # daily/business + claves mecánicas
ShopOffers.is_available(id, day = 0, owned = {}, required_tags = [])
ShopOffers.roll(count, rng, excluded, day = 0, owned = {}, required_tags = [])
```

- Las llamadas anteriores con tres argumentos siguen funcionando y pueden ver
  todo el catálogo. El día cero desactiva la puerta temporal de forma explícita.
- `find()` incluye `min_day`, `max_stacks`, `tags`, `icon_key`. Por defecto el tope
  recomendado es **1 por ID**. Doce ofertas nuevas se abren en día 5 o 10; el resto
  está disponible desde el principio. No se cambia el significado de `kind`.
- `required_tags` exige todas las etiquetas. Las exclusiones de una tirada anterior
  son blandas como antes; día, etiquetas y topes nunca se relajan para rellenar.
- Siempre que existan candidatos, la tirada empieza con ayuda e inversión. Si se
  agota una duración, rellena con la otra, sin duplicar IDs. Un pool agotado devuelve
  menos resultados, nunca compras inválidas.

**Integración que corresponde a GameManager (fuera de este cambio):**

1. Pasar `current_order + 1` y contadores `owned` a `roll()`; contar ayudas pendientes
   y especialidades adquiridas en el negocio. Guardar los contadores nuevos si
   se añaden, con valor por defecto vacío para snapshots anteriores.
2. Volver a validar `is_available()` antes de cobrar, también al mantener una
   reserva. Una reserva no puede saltarse límites o dejar una fila inválida.
3. Reducir varios seguros con **mínimo de umbrales positivos**, nunca sumarlos;
   p. ej. `0.7` y `0.85` dejan `0.7`. Los otros efectos conservan suma y los límites
   de StatsManager. No retirar compras repetidas de instantáneas antiguas.
4. No interpretar `max_stacks` como aplicado automáticamente por el catálogo:
   es metadato más filtro opcional hasta integrar los puntos anteriores.

## Bolsa determinista de jornadas

`DayOrders.for_day(day, run_seed)` mantiene la firma. Cada ciclo tiene los 24 IDs
una sola vez, barajados con Fisher–Yates mediante un RNG local sembrado por negocio
y ciclo. No se consume el RNG global ni el del mercado. El primer elemento se
intercambia si coincide con el último del ciclo anterior, evitando repeticiones
también en la frontera. Consultar una previsión no avanza ningún estado.

Se devuelve copia profunda para que una vista previa no mutile las reglas.
Los días ordinarios y negativos devuelven `{}` y no conceden reputación especial.
No hay estado de bolsa que guardar. El catálogo nuevo **cambia la asignación de
semilla a jornadas** respecto al selector modular anterior: una previsión guardada
por una versión antigua puede variar al actualizar. No hay un versionado de bolsa
persistente en este alcance; los efectos ya almacenados de una ronda en marcha
deben seguir siendo restaurados por los consumidores, sin recalcularlos.

## Verificación y límites

Motor: Godot **4.7.2**, modo headless, audio Dummy y `XDG_DATA_HOME` aislado.

| Prueba | Resultado |
|---|---|
| `tests/gameplay/test_content_pools.gd` | 3179 comprobaciones, 0 fallos. Contratos, IDs anteriores, iconos reales, diversidad, filtros, topes, independencia de copias, previsiones y cuatro ciclos completos para cinco semillas (incluidos negativos y entero máximo). |
| `tests/gameplay/test_shop_flow.gd` | 62 comprobaciones, 0 fallos. Tanda estable, compra, reserva, reroll, aplicación y caducidad de jornadas, otras mecánicas existentes. |
| `tests/persistence/test_day_checkpoints.gd` | Bloqueada en línea 34: asignación de `Array` sin tipo a `pending_boosts: Array[String]`; timeout tras el error. Archivo fuera del alcance, no modificado. |
| `git diff --check` (archivos del alcance) | Correcto. |

Los dos procesos que completaron notifican instancias/recursos retenidos al salir
(4/2 en contenido, 8/4 en flujo); no se oculta ese diagnóstico del proyecto.
No se realizó APK, prueba Android física, QA visual ni simulación económica de
100 días. Las cifras nuevas moderadas y topes declarados no sustituyen ese playtest.

Repetir la prueba principal:

```bash
XDG_DATA_HOME=/tmp/opencode/content-pools-test godot --headless --path . --audio-driver Dummy --script tests/gameplay/test_content_pools.gd
```
