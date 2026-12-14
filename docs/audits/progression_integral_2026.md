# Progresión integral — 2026-12-12

## Decisión temprana para integrar en GameManager

`StatsManager.get_base_order_target(day)` será la única fórmula base. GameManager
debe multiplicarla por sus modificadores de cartas/pedido y limitar el resultado
a `StatsManager.balance.numeric_limit`. No volver a aplicar la rampa cuadrática.

Propuesta inicial de laboratorio: día 1 = 0; días 2–100 =
`10 * exp(log(1.12) * (day - 2))`; después de 100 multiplicar la meta base del
100 por `(1 + (day - 100) / 50)^2`. Calcular en logaritmos y saturar a 1e12,
sin convertir días extremos a enteros intermedios. Campos del Resource:
`order_target_growth=1.12`, `order_target_ramp=0`, `endless_target_scale=50`,
`endless_target_power=2`, `numeric_limit=1e12`.

Esta curva es una hipótesis para contrastar con el simulador, NO un balance
aprobado por playtest. La versión final y resultados se añadirán abajo.

## Alcance de este bloque

Maestría continua tras nivel 10, sin nuevas elecciones; recursos existentes y
getters reales como fuente única; límites finitos y rendimientos decrecientes
de prestigio sin borrar niveles guardados. No se modifica GameManager, guardado,
UI, catálogos ni pruebas ajenas. La compra permanente conjunta/atómica queda a
cargo del integrador; este bloque no reemplaza su implementación actual.

## Resultado de calibración (proxy, no playtest)

Valores aplicados en `data/config/game_balance.tres`: `order_target_growth = 1.24`,
`mastery_cost_growth = 1.12`. Con 1,12 el perfil «competente» completaba el día 120 a la
primera partida en 100% de campañas; con 1,24 la primera partida llega al día 84–92 y
el día 100 aparece entre la 2.ª y la 4.ª partida (1 semilla, 4 partidas; ver
`tools/simulation/README.md`). El perfil «principiante» del proxy no pasa del día 1 porque
el modelo es más torpe que un jugador real: **no es evidencia de que el juego sea imposible
para principiantes**; hace falta playtest real. El perfil «experto» no se concluyó (la
ejecución excedió el tiempo). No se afirma que el juego esté equilibrado.
