# Auditoría del sistema de tiendas y economía de Crazy Gummy

**Fecha:** 11 de diciembre de 2026
**Alcance:** tienda normal (mercado entre días: OFERTAS DE HOY, Mejoras, Recetas, Taller), tienda de prestigio, economía, balance y seis alternativas de renovación.
**Fuente de verdad:** el working tree actual. La documentación antigua (`docs/INFORME_GLOBAL.md`) se considera desfasada cuando contradice el código.
**Restricción:** auditoría de solo lectura. No se han modificado lógica, balance, UI ni recursos. Las alternativas de la sección 8 son propuestas, no comportamiento actual, y no se ha elegido ninguna.

---

## 1. Resumen ejecutivo

| Tema | Estado verificado |
|---|---|
| Ofertas por mercado | **3** base; **4** con `perk_carreta`. **No existe configuración de cinco ofertas.** |
| Rotación de ofertas | No hay bolsa, lote, historial ni agotamiento. La tanda se regenera desde constantes en cada reroll. |
| Reserva | Guarda un único ID. Permanece en la partida y reaparece en el mercado siguiente, con precio recalculado. |
| Reroll de ofertas | `max(2, ceil(meta_siguiente × 0,15)) × 2^n`; con `perk_regateo`, el primero es gratis en cada mercado. |
| Reroll de cartas | `max(3, ceil(meta_siguiente × 0,25)) × 2^n`; con `perk_baraja`, el primero es gratis cada día. |
| Mejoras temporales | 5 mejoras, coste `3 × 1,5^n`, infinitas. Se pierden al terminar el negocio. |
| Recetas | 20; cadena estricta; 3 huecos activos (4 con `perk_recetario`). |
| Herramientas | 10; cadena estricta; compra equipa automáticamente. |
| Ventas o reembolsos | **No existen.** El dinero solo se gasta. |
| Prestigio | 5 mejoras repetibles (coste base 1 ⭐) y 7 ventajas de una sola compra (10–40 ⭐). |
| Logros | 54; recompensa total de 400 ⭐. |
| Reputación diaria | 1 ⭐ + extra de día especial (`2 + día/10`). El bonus de cartas es **0**: ninguna carta tiene efecto `prestige`. |
| Persistencia | JSON v3 con progreso permanente y una única instantánea `active_run`. |

Hallazgos de mayor impacto (detalle en §9):

1. **Ofertas compradas reaparecen tras varios rerolls.** El reroll solo excluye la tanda actual, no el historial de compras del mercado.
2. **La reserva no caduca** pese a que la UI dice «vuelva mañana».
3. **Curva de metas muy acelerada**: ≈1,0 × 10²⁰ en el día 100; la fórmula sale del rango de `float64` alrededor del día 496.
4. **Probabilidades sin tope superior** (crítico, Jackpot, doradas).
5. **Documentación global desfasada** (tres pestañas, mejoras a $5, 121 logros).
6. **Riesgo de integración**: parte del sistema de tiendas (`ShopOffers`, `DayOrders`, `ShopRow`, `Cosmetics`, `RecipeTraits`, siete `.tres` de perks) está **sin versionar** en git.

---

## 2. Flujo real de la tienda

```mermaid
flowchart TD
    A[PLAYING: ronda] -->|meta alcanzada al terminar ronda| B[ORDER_CLEARED_CARD_SELECT]
    A -->|meta no alcanzada| Z[Negocio fallido]
    B --> C[CardSelectionModal: paga el impuesto automáticamente]
    C -->|elige 1 de 3 cartas, o 4 con perk_mano| D[RunUpgradeModal: MERCADO]
    D -->|ABRIR DÍA N+1| E[advance_to_next_order]
    E --> A
    D -->|DATOS| D
    D -->|GUARDAR Y SALIR| F[Menú con active_run]
```

Notas verificadas:

- El mercado **no cambia `GameState`**; sigue en `ORDER_CLEARED_CARD_SELECT`. `RUN_UPGRADES_OPEN` y `STATS_OPEN` existen en el enum pero no se asignan.
  Referencia: `src/services/game_manager.gd:58-65`, `src/app/main.gd:345-352`.
- El botón `CloseButton` del mercado está oculto (`visible = false`, `run_upgrade_modal.tscn:64-65`). Atrás de Android y Escape no cierran el mercado (`main.gd:189`, `main.gd:206`).
- El handler oculto de cierre llama a `_on_continue_pressed()`, es decir, avanzaría de día si se activara por código. Es una ruta latente.
  Referencia: `run_upgrade_modal.gd:431-432`.
- Al día 100, primero aparecen los créditos; «Continuar» reanuda el flujo normal de carta y mercado (`main.gd:330-340`).

### Las cuatro pestañas

| Pestaña (etiqueta) | Nodo interno | Contenido | Regla de compra |
|---|---|---|---|
| OFERTAS DE HOY | `Ofertas` | 3–4 ofertas, reroll, reserva | Compra por fila; COMPRADO bloquea la fila |
| Mejoras | `Mejoras` | 5 mejoras run | Compra repetible |
| Recetas | `Recetas` | 20 recetas | Solo la siguiente en cadena |
| Taller | `Herramientas` | 10 herramientas | Solo la siguiente en cadena; compra equipa |

Referencias: `run_upgrade_modal.gd:62-64`, `run_upgrade_modal.tscn:95-157`.

---

## 3. Monedas

| Magnitud | Naturaleza | Persistencia | Referencia |
|---|---|---|---|
| `run_money` | Saldo gastable del negocio | Solo la partida; en la instantánea | `game_manager.gd:77` |
| `order_progress` | Dinero generado en el día; no es un saldo | Se reinicia cada día | `game_manager.gd:72` |
| `prestige_points` | Reputación ⭐, moneda de prestigio | Permanente (JSON) | `save_manager.gd:143-163` |
| `total_reputation_earned` | Estadística histórica | Permanente | `save_manager.gd:152` |

Solo `run_money` se gasta en el mercado; `spend_run_money()` es la única vía de gasto (`game_manager.gd:554-559`). El impuesto se descuenta con el mismo mecanismo al abrir la selección de carta (`card_selection_modal.gd:62-67`). Si no se puede pagar, el negocio termina (`main.gd:97`).

Advertencia de UI: en la pantalla de resumen, «Ganancia» muestra `run_money` completo, que incluye dinero de días anteriores, no el beneficio del día (`card_selection_modal.gd:71`).

---

## 4. Ofertas de hoy

### 4.1 Generación

Catálogo en `src/models/catalogs/shop_offers.gd`.

- **7 boosts** de un día (efecto para el día siguiente).
- **6 especialidades** de todo el negocio (cada una con una contrapartida).
- **5 ofertas de mejora** (`upgrade:damage`, etc.), que compran un nivel con 40 % de descuento.

Composición de una tanda (`ShopOffers.roll`, líneas 64–82):

- Hueco 1: siempre un **boost**.
- Hueco 2: siempre una **inversión** (especialidad o mejora).
- Huecos 3 y 4: 50/50 entre boost e inversión.
- Sin duplicados dentro de la tanda; si el pool se agota, se permite repetir como fallback (inalcanzable con los pools actuales en la práctica).

Número de ofertas (`game_manager.gd:99`, `271-272`):

```
get_offer_count() = BASE_OFFERS (3) + (1 si perk_carreta)
```

La reserva **no suma** un hueco: ocupa el primero y sustituye a una oferta generada (`game_manager.gd:285-288`).

### 4.2 Precios

| Tipo | Fórmula | Referencia |
|---|---|---|
| Boost / especialidad | `max(2, ceil(T_{N+1} × factor))` | `game_manager.gd:292-296` |
| Oferta de mejora | `snap(coste_mejora_actual × 0,6; 0,1)` | `game_manager.gd:293-294` |
| Reroll de ofertas | `max(2, ceil(T_{N+1} × 0,15)) × 2^pagados` | `game_manager.gd:298-302` |
| Reroll de cartas | `max(3, ceil(T_{N+1} × 0,25)) × 2^pagados` | `game_manager.gd:339-343` |

`T_{N+1}` es la meta del día siguiente. Los descuentos de comodines **no** afectan a boosts, especialidades ni rerolls de ofertas, salvo a través de la meta (`get_order_target_multiplier`, con suelo 0,6).

Con `perk_regateo`, el primer reroll del mercado es gratis; el contador `shop_rerolls` se reinicia en `prepare_shop()`, así que el beneficio aplica **en cada mercado**.

### 4.3 Catálogo de ofertas

**Boosts (solo el día siguiente)**

| ID | Nombre | Factor | Efecto |
|---|---|---:|---|
| `cafe` | Café doble | 0,35 | +35 % resistencia máxima |
| `propinas` | Frasco de propinas | 0,40 | +40 % ganancias |
| `azucar` | Azúcar glas | 0,35 | Cubos −25 % dureza |
| `reloj` | Reloj de arena | 0,25 | +15 s de ronda |
| `guante` | Guante de cocina | 0,20 | Los 2 primeros caramelos no restan resistencia |
| `iman` | Imán dorado | 0,45 | +6 p. p. doradas |
| `seguro` | Seguro de pedido | 0,30 | Basta el 70 % de la meta |

**Especialidades (todo el negocio, con contrapartida)**

| ID | Factor | Efecto | Contrapartida |
|---|---:|---|---|
| `receta_secreta` | 1,20 | +25 % ganancias | Cubos +10 % dureza |
| `turno_doble` | 0,90 | +25 % ritmo | Cada golpe +10 % coste |
| `guantes_pesados` | 1,10 | +25 % potencia | −10 % resistencia máxima |
| `cocina_lenta` | 0,90 | +25 % resistencia | −10 % ritmo |
| `amuleto` | 1,10 | +4 p. p. Jackpot, +0,5× premio | — |
| `socio` | 0,70 | +35 % ganancias | Meta +15 % |

Referencia: `shop_offers.gd:11-28`. Las especialidades se aplican con `apply_run_effect` (`game_manager.gd:333-334`) y se acumulan si se repiten.

**Recuento real del catálogo:** 7 + 6 + 5 = **18 IDs**; pool de inversiones = 11.

### 4.4 Reserva

- Solo una reserva a la vez (`reserved_offer: String`).
- Reservar es gratuito y no bloquea precio.
- Comprar la reservada la libera.
- Un reroll conserva la reserva en primera posición (`_roll_offers`, líneas 285–288).
- `reserved_offer` **no se limpia al cambiar de día**: solo al comprarla, des-reservarla o iniciar otra partida (`game_manager.gd:314-316`, `383-392`).

Línea temporal confirmada:

| Momento | Resultado |
|---|---|
| Mercado N: reserva R | R visible y comprable |
| Mercado N: compra R | Se compra y la reserva se borra |
| Día N+1 jugado | R sigue reservada (no se borra) |
| Mercado N+1 | R aparece primera, con precio recalculado a la meta de N+2 |

Texto de UI afectado: «Cambian en cada mercado. Reserva una para que vuelva mañana.» (`run_upgrade_modal.gd:151`). El código la conserva hasta que se compre, no solo «mañana».

### 4.5 Reroll: repetición

`ShopOffers.roll` recibe `excluded` = IDs de la tanda visible. Por tanto:

- Una oferta **comprada** sale de la tanda visible; en el siguiente reroll deja de estar excluida y puede volver a sortearse **como nueva fila sin comprar** (`sold = false` al regenerarse).
- No hay memoria de ofertas compradas ni de ofertas vistas en el mercado.

Esto permite comprar la misma especialidad varias veces a lo largo de un mercado (con rerolls). Es un comportamiento de implementación, no una mecánica explícitamente diseñada; debe confirmarse en diseño.

---

## 5. Mejoras temporales (mercado run)

Fuente de datos: `data/run_upgrades/*.tres` (`base_cost = 3`, `cost_mult = 1.5` en las cinco).

Precio de compra: `snap(3 × 1,5^nivel × factor_precio_mejoras; 0,01)` (`stats_manager.gd:508-513`).

| Nivel | Coste acumulado de la secuencia (sin descuentos) |
|---:|---:|
| 0 | $3,00 |
| 1 | $4,50 |
| 2 | $6,75 |
| 3 | $10,13 |
| 4 | $15,19 |
| 5 | $22,78 |
| 10 | $172,27 |

| Mejora | Efecto por nivel | Referencia |
|---|---|---|
| Potencia (`damage`) | Multiplica la potencia por `(potencia+salto)/potencia`; salto plano +1 si la potencia actual < 10, si no +10 % | `stats_manager.gd:518-523`, `balance.run_damage_bonus_per_level = 0.1`, `damage_pity_floor = 10` |
| Resistencia (`energy_max`) | ×1,05 máxima | `stats_manager.gd:364-368` |
| Golpe de Suerte (`luck`) | +1 p. p. Jackpot y +0,2 p. p. doradas | `stats_manager.gd:400-408`, `balance.run_luck_golden_per_level = 0.002` |
| Negociación (`money`) | ×1,05 ganancias | `stats_manager.gd:385-391` |
| Ritmo (`launch_rate`) | ×1,08 cubos/s y ×1,03 ganancias | `stats_manager.gd:390-391`, `492-494` |

Notas:

- La UI usa su propio texto calculado (`run_upgrade_modal.gd:224-263`), no `RunUpgradeData.desc`. La descripción `desc` de los `.tres` puede quedar desincronizada sin que el jugador la vea.
- La mejora de Potencia tiene un salto plano de +1 por debajo de 10 (incremento real), por lo que el primer nivel con Puños (5) sube a 6.

---

## 6. Recetas y herramientas

### 6.1 Recetas (20, `unlock_order` 1–20)

| # | Receta | Precio | Dureza base | Recompensa base | Rasgo (`RecipeTraits`) |
|---:|---|---:|---:|---|---|
| 1 | Osito | $0 | 20 | $0,10–1 | — |
| 2 | Aro | $75 | 38 | $1–2 | Racha +1 |
| 3 | Aro + | $113 | 72 | $2–4 | Racha +2 |
| 4 | Gusano | $169 | 137 | $4–8 | +0,3 s al romper |
| 5 | Gusano + | $253 | 261 | $8–16 | +0,5 s al romper |
| 6 | Botella | $380 | 495 | $16–32 | Salpica 25 % |
| 7 | Botella + | $570 | 941 | $32–64 | Salpica 40 % |
| 8 | Corazón | $854 | 1.788 | $64–128 | Recupera 0,5 resistencia |
| 9 | Corazón + | $1.281 | 3.397 | $128–256 | Recupera 0,8 |
| 10 | Pez | $1.922 | 6.454 | $256–512 | +5 p. p. Jackpot |
| 11 | Pez + | $2.883 | 12.262 | $512–1.024 | +8 p. p. Jackpot |
| 12 | Cocodrilo | $4.325 | 23.298 | $1.024–2.048 | +20 % recompensa |
| 13 | Cocodrilo + | $6.487 | 44.266 | $2.048–4.096 | +35 % recompensa |
| 14 | Tiburón | $9.731 | 84.106 | $4.096–8.192 | −15 % dureza |
| 15 | Tiburón + | $14.596 | 159.801 | $8.192–16.384 | −25 % dureza |
| 16 | Dragón | $21.895 | 303.623 | $16.384–32.768 | Salpica 50 % |
| 17 | Dragón + | $32.842 | 576.883 | $32.768–65.536 | Salpica 70 % |
| 18 | Unicornio | $49.263 | 1.096.077 | $65.536–131.072 | +3 p. p. dorada |
| 19 | Unicornio + | $73.895 | 2.082.547 | $131.072–262.144 | +5 p. p. dorada |
| 20 | Osito Corona | $110.842 | 3.956.839 | $262.144–524.288 | +40 % recompensa, +5 p. p. Jackpot |

Fuentes: `data/recipes/*.tres`, `src/models/catalogs/recipe_traits.gd:7-19`.

Reglas:

- Compra estricta en cadena: solo la primera no desbloqueada es comprable (`game_manager.gd:578-585`).
- La receta comprada entra en producción; si no caben, sale la de menor `unlock_order` (`game_manager.gd:367-375`).
- Solo las recetas activas participan en el lanzamiento, de forma uniforme (`block_spawner.gd:151-155`).
- `RecipeTraits` tiene variante normal y premium por familia (`*_premium`); los IDs premium son recetas distintas con sus propios precios.

### 6.2 Herramientas (10)

| # | Herramienta | Precio | Potencia | Rasgo |
|---:|---|---:|---:|---|
| 1 | Puños | $0 | 5 | Sin rasgo |
| 2 | Cuchillo | $100 | 10 | Alcance ×1,35 |
| 3 | Hachuela | $550 | 15 | +15 p. p. crítico |
| 4 | Martillo | $3.025 | 20 | Salpicadura 35 % |
| 5 | Mazo | $16.638 | 25 | Coste de resistencia ×0,75 |
| 6 | Hacha Trituradora | $91.506 | 35 | 40 % romper caramelo sin penalización |
| 7 | Triturador | $503.284 | 50 | +0,7 resistencia al romper |
| 8 | Martillo Hidráulico | $2.767.063 | 70 | Primer golpe ×2 |
| 9 | Gummy Crusher | $15.218.847 | 95 | Cadena al cubo más cercano |
| 10 | Crazy Hammer | $83.703.658 | 130 | Alcance ×1,25 y salpicadura 50 % |

Referencias: `data/tools/*.tres`, `src/models/resources/tool_data.gd`. Compra en cadena (`game_manager.gd:587-594`); compra equipa automáticamente (`run_upgrade_modal.gd:393-394`); reequipar es gratis. No hay venta ni desequipar.

Nota: `perk_kit` deja el Cuchillo desbloqueado y equipado al inicio (`game_manager.gd:411-413`), por lo que la siguiente comprable es la Hachuela.

---

## 7. Tienda de prestigio, perks y reputación

### 7.1 Mejoras permanentes repetibles

| ID | Nombre | Rama | Coste base | Efecto por nivel |
|---|---|---|---:|---|
| `experience` | Maestría | Fuerza | 1 ⭐ | Potencia ×1,10 |
| `expert_hand` | Experiencia | Fuerza | 1 ⭐ | Resistencia ×1,10 |
| `good_provider` | Buen Proveedor | Negocio | 1 ⭐ | Ganancias ×1,10 |
| `good_fortune` | Buena Fortuna | Suerte | 1 ⭐ | +1 p. p. Jackpot (aditivo) |
| `launch_speed` | Ritmo Veloz | Negocio | 1 ⭐ | Ritmo ×1,10 |

Precio: `snap(1 × 1,5^nivel; 0,01)`, sin máximo (`stats_manager.gd:688-694`). Requisito de rama: el de cada ventaja, contando niveles de mejoras repetibles de la rama (`get_branch_levels`, `stats_manager.gd:703-709`).

Coste acumulado de niveles (secuencia redondeada): 8 niveles de Fuerza ≈ 16,26 ⭐; 12 de Negocio ≈ 41,56 ⭐; 5 de Suerte ≈ 13,19 ⭐.

### 7.2 Ventajas de una sola compra (7)

| ID | Nombre | Rama | Coste | Requisito de rama | Efecto |
|---|---|---|---:|---:|---|
| `perk_kit` | Maletín inicial | Fuerza | 12 | 3 | Empieza con Cuchillo |
| `perk_crit` | Ojo experto | Fuerza | 25 | 8 | +5 p. p. crítico permanente |
| `perk_regateo` | Regateo | Negocio | 10 | 3 | Primer reroll de ofertas gratis por mercado |
| `perk_carreta` | Ofertas ampliadas | Negocio | 25 | 8 | 4.ª oferta del mercado |
| `perk_recetario` | Recetario amplio | Negocio | 40 | 12 | 4.º hueco de receta |
| `perk_baraja` | Baraja marcada | Suerte | 12 | 2 | Primer reroll de cartas gratis por día |
| `perk_mano` | Mano extra | Suerte | 30 | 5 | 4.ª carta para elegir |

Total de ventajas: 154 ⭐. Referencias: `data/prestige/perk_*.tres`, `stats_manager.gd:717-729`.

### 7.3 Reputación

- Diaria: `1 + card_prestige_bonus + extra_especial`. `extra_especial = 2 + floor(día/10)` solo en días múltiplos de 5 (`day_orders.gd:31-32`).
- `card_prestige_bonus` es **siempre 0** en el catálogo actual: ninguna de las 108 cartas usa el efecto `prestige` (`card_database.gd`).
- Ejemplos: día 5 → 3 ⭐; día 10 → 4 ⭐; día 20 → 5 ⭐.
- Logros: 54 definiciones, recompensas 2/5/12/25 ⭐ según nivel, total 400 ⭐ (`achievement_manager.gd:55-110`; `achievement_manager.gd:229`).
- Riesgo: la reputación se suma al completar el día y se guarda inmediatamente (`game_manager.gd:633-647`, `save_manager.gd:149-154`). El snapshot `active_run` puede conservar un estado previo a esa suma si la app se interrumpe antes de un nuevo guardado (ver §9).

---

## 8. Economía y curvas

### 8.1 Meta diaria

```
T(1) = 0
T(N) = 10 × 1,3^(N-2) × exp(0,0025 × max(0, N-15)²) × multiplicador_meta × modificador_pedido
```

Referencias: `game_manager.gd:228-240`, `game_balance.tres:19-22`.

| Día | Meta base | Crecimiento vs. anterior |
|---:|---:|---:|
| 2 | $10,00 | — |
| 5 | $21,97 | ×1,30 |
| 10 | $81,57 | ×1,30 |
| 15 | $302,88 | ×1,30 |
| 20 | $1.197,08 | ×1,33 |
| 25 | $5.361,31 | ×1,36 |
| 30 | $27.208,49 | ×1,40 |
| 40 | $1.019.606,31 | ×1,47 |
| 50 | $62.995.243,87 | ×1,54 |
| 60 | $6.416.973.538,87 | ×1,67 |
| 75 | $16.846.708.276.306,93 | ×1,75 |
| 100 | ≈ 1,025 × 10²⁰ | ×1,98 |

Valores verificados con cálculo de solo lectura (salida del script de auditoría). Corregidos respecto a versiones anteriores: el día 100 es ≈1,025 × 10²⁰, no 10²³.

### 8.2 Ingresos

```
premio = recompensa_base × trait_reward × multiplicador_ganancias × multiplicador_racha
```

Referencias: `game_manager.gd:475-485`, `gummy_block.gd:183-197`.

El **Bonus** es `max(0, progreso − meta)`; se emite una sola vez por día (`game_manager.gd:496-498`).

### 8.3 Comparativa de escalas

| Elemento | Crecimiento aproximado |
|---|---|
| Recetas: precio | ≈ ×1,5 |
| Recetas: recompensa máxima | ×2 |
| Recetas: dureza | ≈ ×1,9 |
| Herramientas: precio | ×5,5 (desde Cuchillo) |
| Mejoras temporales | ×1,5 coste; efecto ×1,05–1,08 |
| Prestigio | ×1,5 coste; efecto ×1,10 |
| Meta | ×1,3 hasta día 15; después se acelera |

### 8.4 Límites numéricos

- Receta máxima: $524.288 por cubo. Con 1 cubo/s durante 60 s, el techo bruto sin multiplicadores sería ≈ $31,5 millones en la ronda, antes de comodines, mejoras o racha. La meta del día 50 ya supera ese valor base.
- Con la fórmula actual, la meta sale de `float64` alrededor del día 496. Hasta ahí hay pérdida de exactitud relevante desde ≈ día 60–70.
- No se ha simulado el efecto combinado de multiplicadores: el balance real depende de cuántos cubos se rompan y de la racha, y **no está validado por playtest**.

### 8.5 Probabilidades sin tope

| Probabilidad | Fuentes acumulables | Tope |
|---|---|---|
| Crítico | `card_crit_chance` + herramienta + `perk_crit` | **Ninguno** (`stats_manager.gd:474-475`) |
| Jackpot | base + mejoras + cartas + prestigio + receta | **Ninguno** (`stats_manager.gd:400-403`) |
| Doradas | base + cartas + día + mejoras + receta | **Ninguno** (`stats_manager.gd:407-408`) |

Con cartas Míticas, Legendarias y niveles de Buena Fortuna, la probabilidad efectiva puede superar 100 %; en la práctica se comporta como 100 %, pero la UI la muestra sin límite.

### 8.6 Topes de descuentos

Suelos definidos en `stats_manager.gd:452-455`:

| Efecto | Suelo |
|---|---:|
| Coste por golpe | 0,4 |
| Precio herramienta | 0,5 |
| Precio receta | 0,5 |
| Precio mejora | 0,5 |
| Meta | 0,6 |
| Dureza | 0,5 |

Las cartas `all_prices` aplican los descuentos a herramientas, recetas y mejoras a la vez (`stats_manager.gd:660-663`).

---

## 9. Riesgos priorizados

| Prio | Riesgo | Evidencia | Impacto |
|---|---|---|---|
| **Alta** | Integridad de la reputación al completar el día. La suma se guarda en disco, pero `active_run` se guarda sin la pantalla de selección (`main.gd:189`). Si la app se interrumpe tras completar un día y antes de un guardado nuevo, «Continuar» puede restaurar un estado previo y volver a conceder la reputación. | `game_manager.gd:633-647`; `main.gd:186-192` | Recompensa permanente repetible. **Condicionado** a una interrupción concreta; no reproducido. |
| **Alta** | Ofertas compradas reaparecen tras dos o más rerolls, como filas sin comprar. | `game_manager.gd:282-290`, `304-312` | Permite repetir especialidades y boosts dentro de un mercado. Confirmado por lectura de código. |
| **Alta** | Curva de metas acelerada. Día 100 ≈ 10²⁰; límite de `float64` ≈ día 496. | `game_manager.gd:228-240`; `game_balance.tres:19-22` | Balance no validado; las mejoras de coste fijo quedan muy por detrás de la meta. |
| **Media** | Probabilidades sin tope superior. | `stats_manager.gd:400-408`, `474-475` | Valores mostrados > 100 % posibles. |
| **Media** | La reserva no caduca como dice la UI. | `game_manager.gd:314-316`; `run_upgrade_modal.gd:151` | Expectativa de usuario incorrecta. |
| **Media** | RNG de ofertas no persistido. `_offer_rng` no se guarda; `run_seed` solo gobierna pedidos especiales. Tras restaurar, un reroll no reproduce la secuencia original. | `game_manager.gd:110`, `385-386`, `capture_run_state` | Imposible reproducir una partida por semilla. |
| **Media** | Compatibilidad de `active_run`: `restore_run_stats` exige todos los escalares; si falta uno, se invalida la partida completa. | `stats_manager.gd:262-270` | Partidas antiguas pueden perderse aunque el comentario prometa valores neutros. |
| **Media** | Compatibilidad de logros: 32 de 48 destinos de la migración no existen entre los 54 actuales. | `save_migration.gd:52-67`; `achievement_manager.gd:55-110` | Logros antiguos inertes. |
| **Media** | Integración: archivos críticos sin versionar. | `git status`: `ShopOffers`, `DayOrders`, `ShopRow`, `Cosmetics`, `RecipeTraits`, perks `.tres`, `test_shop_flow.gd` | Un commit parcial puede romper el build. |
| Baja | «Ganancia» en el resumen muestra saldo global. | `card_selection_modal.gd:71` | Confusión de lectura. |
| Baja | Reroll de cartas se calcula con la meta del día siguiente. | `game_manager.gd:339-343` | Puede sorprender, pero es coherente con el resto del precio. |
| Baja | `RunUpgradeData.desc` puede desincronizarse de la UI. | `run_upgrade_modal.gd:224-263` | Solo afecta a datos de fuente secundaria. |
| Baja | `CloseButton` oculto conectado a avanzar de día. | `run_upgrade_modal.gd:431-432` | Ruta latente; no alcanzable hoy. |

### 9.1 Documentación desfasada

| Fuente | Afirmación antigua | Código actual |
|---|---|---|
| `docs/INFORME_GLOBAL.md:98` | Tres pestañas | Cuatro |
| `docs/INFORME_GLOBAL.md:98` | X también empieza el día | X oculto |
| `docs/INFORME_GLOBAL.md:131-132` | `CollectionCard` en recetas y herramientas | `ShopRow` |
| `docs/INFORME_GLOBAL.md:150` | Todas las recetas desbloqueadas entran en el sorteo | Solo las activas (3/4) |
| `docs/INFORME_GLOBAL.md:416` | Mejoras desde $5 | $3 |
| `docs/INFORME_GLOBAL.md:490-503` | Potencia +5 %, Ritmo +5 % | Potencia +10 %, Ritmo +8 % y +3 % ganancias |
| `docs/INFORME_GLOBAL.md:59` | Cinco mejoras permanentes | 5 repetibles + 7 perks |
| `docs/INFORME_GLOBAL.md:689-727` | 121 logros, sin recompensa | 54 logros, 400 ⭐ |
| `docs/audits/redesign_v0_041.md` | Se puede saltar una herramienta | Cadena estricta |
| `docs/audits/ui_audit_global.md:181` | Mercado de tres pestañas | Cuatro |

---

## 10. Seis alternativas de renovación (sin elegir)

Estas alternativas describen cómo podría renovarse la tienda normal. **Ninguna está implementada ni recomendada.** Se comparan con criterios neutrales.

| # | Alternativa | Descripción | Ventajas | Inconvenientes | Cambios necesarios |
|---|---|---|---|---|---|
| A | **Catálogo permanente** | Todo lo disponible se ofrece siempre, sin rotación. Las ofertas se convierten en una lista fija por día o desaparecen. | Simple, predecible, sin RNG que auditar | Pierde la variedad que aporta la rotación; el mercado se vuelve monótono | Eliminar `ShopOffers.roll`; ajustar textos «cambian en cada mercado» |
| B | **Inventario rotativo** | Bolsa finita por partida: cada oferta sale una vez; al agotarse, se rellena con reglas explícitas. | Evita repeticiones; hace la rotación medible | Requiere estado persistente de bolsa y de vistas; más tests | Campo nuevo en `active_run`; RNG persistido |
| C | **Ofertas temporales** | Cada oferta caduca en uno o dos mercados; la reserva tiene vida limitada y precio bloqueado. | Crea urgencia; resuelve la ambigüedad de la reserva | Penaliza al jugador que no compra; más texto de UI | Expiración por día; precio guardado al reservar |
| D | **Desbloqueo por nivel** | Las ofertas especiales se desbloquean al alcanzar un día o una cantidad de reputación, no al azar. | Progresión clara; ayuda a la curva tardía | Menos aleatoriedad; más contenido a diseñar | Condiciones en `ShopOffers`; migración de guardados |
| E | **Árbol de habilidades** | La tienda se sustituye por un árbol donde cada nodo desbloquea el siguiente, por rama (como prestigio). | Coherente con el prestigio; decisiones con consecuencias | Reemplaza las ofertas; cambio grande en UI y balance | Nuevo modelo de datos; retirar pestaña Ofertas |
| F | **Híbrido** | Catálogo permanente para mejoras y recetas, con ofertas rotativas (bolsa de B) y reserva con caducidad (C). | Combina estabilidad y variedad | Más complejidad; más superficie de pruebas | Combinación de cambios de A, B y C |

Criterios de comparación:

| Criterio | A | B | C | D | E | F |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Complejidad de implementación | Baja | Media | Media | Media | Alta | Alta |
| Impacto en guardados | Bajo | Medio | Medio | Medio | Alto | Medio |
| Cambio en UI | Bajo | Bajo | Medio | Bajo | Alto | Medio |
| Resuelve repetición de ofertas | Sí | Sí | Parcial | No | Sí | Sí |
| Resuelve ambigüedad de reserva | No | Parcial | Sí | No | No | Sí |
| Riesgo de balance | Bajo | Medio | Medio | Medio | Alto | Medio |

---

## 11. Pruebas

Ejecutadas en la sesión de auditoría:

- `tests/integration/test_audio_system.gd`: 308 comprobaciones, 0 fallos.
- `tests/gameplay/test_shop_flow.gd`: 62 comprobaciones, 0 fallos.

Lo que cubren: estabilidad de la tanda al reabrir, compra sin doble cobro, boost pendiente, reserva durante reroll, pedidos especiales deterministas, slots de recetas, cadenas estrictas, perks, topes de multiplicadores y compatibilidad de instantánea antigua.

Lo que **no** cubren (huecos confirmados por lectura):

- Contrato explícito de número de ofertas (3/4).
- Ausencia de repetición de ofertas compradas en varios rerolls.
- Reproducibilidad del RNG de ofertas.
- Que la reserva reaparezca en el mercado siguiente y no caduque.
- Precio de la reserva al reaparecer.
- Restauración explícita de `sold`, `reserved_offer`, `pending_boosts`, `shop_rerolls`.
- Integridad reputación/guardado al completar el día.
- Probabilidades con tope.

---

## 12. Conclusión

La tienda normal está **conectada y funcional** en sus cuatro pestañas: precios, cadenas, slots, efectos, señales y persistencia responden al código. Sus problemas son de **contrato y diseño**, no de botones sin conectar:

1. No hay cinco ofertas; hay 3, o 4 con `perk_carreta`.
2. No hay rotación finita; las ofertas compradas pueden reaparecer tras rerolls.
3. La reserva no bloquea precio y no caduca como dice la UI.
4. El RNG de ofertas no sobrevive a una restauración.
5. La curva de metas no está validada y se acerca a los límites numéricos.
6. La documentación principal está desfasada.
7. Parte del sistema está sin versionar.

Antes de elegir una de las alternativas de la sección 10, conviene decidir explícitamente: el número de ofertas, si la rotación es finita, y si la reserva es una promesa de precio o solo de presencia.
