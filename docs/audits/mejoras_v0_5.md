# Mejoras del mercado v0.5 — niveles con tope, hitos y bifurcación

Rediseño de la pestaña **Mejoras** (`RunUpgradeModal`). Las mejoras dejan de ser cinco botones
con niveles infinitos y pasan a ser el sitio donde se **construye el estilo del negocio**.

## Cuatro pilares

1. **Tope de 10 niveles y hitos** en los niveles 3, 6 y 10 (efectos nuevos, no solo porcentajes).
2. **Bifurcación exclusiva en el nivel 3:** camino A o B; el otro queda cerrado toda la partida.
3. **Vista previa en números del juego** («Gusano: 12 → 11 golpes»), calculada por
   `StatsManager.preview_run_upgrade(id)` sin tocar el estado.
4. **Precio ligado a la meta del día siguiente:**
   `max(cost_floor, ceil(T_{N+1} × cost_meta_factor × cost_growth^n)) × descuento de cartas`, entero.
   Nivel 0 ≈ 6 % de la meta, nivel 9 ≈ 64 %; los diez niveles cuestan ≈ 2,6 metas.

Además se retiraron de Ofertas las cinco ofertas `upgrade:*`.

## Dónde vive cada cosa

| Qué | Archivo |
|---|---|
| Datos de cada mejora y sus 5 hitos (con todos los números) | `data/run_upgrades/*.tres` |
| Recurso de hito | `src/models/resources/run_upgrade_milestone.gd` |
| Campos de mejora (`max_level`, `cost_*`, `fork_level`, `milestones`, `next_upgrade`) | `src/models/resources/run_upgrade_data.gd` |
| Hitos activos, contadores por ronda, precio, compra, vista previa, migración | `src/services/stats_manager.gd` |
| Compra con cobro, Segundo aire, Monopolio, Doble o nada, interés, Cliente fiel | `src/services/game_manager.gd` |
| Golpes (Ráfaga, Impulso, Incansable, Rompehuesos) | `src/game/input/swipe_controller.gd` |
| Roturas (Trébol, Línea dorada, Doble o nada) y lanzamientos (Lote premium) | `src/game/entities/gummy_block.gd`, `src/game/spawning/block_spawner.gd` |
| Tarjetas, barra de nivel y selector de camino | `src/ui/modals/run_upgrade_modal.gd`, `src/ui/components/run_upgrade_bar.gd` |
| Pruebas | `tests/gameplay/test_run_upgrades.gd` (115 comprobaciones) |

La lógica de juego pregunta `StatsManager.has_milestone(id)` o suma un parámetro con
`milestone_sum(clave)`; ninguna cifra de hito está escrita en el código.

## Reglas que conviene recordar

- **Sin camino elegido no hay hitos:** una mejora en el nivel 3 o más sin camino (partidas antiguas)
  no activa ninguno hasta elegirlo; el mercado muestra el selector gratis y obligatorio.
- **Migración:** niveles > 10 se recortan a 10 (sin reembolso, queda en el log); campos nuevos ausentes
  usan valor neutro; una stat escalar ausente ya no invalida la partida.
- **Probabilidades** (crítico, Jackpot, doradas) se limitan a 0–100 % al calcularse y al mostrarse.
- **Contadores por ronda** (Ráfaga, Segundo aire, Fiebre dorada, Incansable, Línea dorada, Lote premium,
  Impulso) se reinician al empezar cada día; Cliente fiel sobrevive entre días. Todo se guarda con la partida.

## Fase 2 (preparada, no implementada)

- **Evolución:** `RunUpgradeData.next_upgrade` (vacío).
- **Combos entre mejoras:** `StatsManager._combo_milestone_ids()` se suma a `get_run_upgrade_milestone_ids()`.

## Actualización: pool de opciones por nivel y menos texto

- Cada mejora ofrece, en los niveles 3 y 6, **3 opciones al azar de un pool de 5** (semilla de la partida, determinista dentro de la partida y distinta entre partidas). El nivel 10 es una Maestría común. Sustituye al antiguo camino A/B.
- 55 iconos en `assets/ui/icons/upgrades/<id>.png` (id de la opción). Estado guardado: `run_upgrade_choices`; las partidas antiguas quedan con la elección pendiente y gratuita.
- Selector: tarjetas con icono grande, nombre y fichas de cifras (`EffectChips`). Sin frases.
- Menos texto: Ofertas, Recetas, Taller y Mejoras usan fichas (icono + cifra verde/roja); se quitaron los textos de introducción.
