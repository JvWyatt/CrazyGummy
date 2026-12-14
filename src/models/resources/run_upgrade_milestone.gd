class_name RunUpgradeMilestone
extends Resource
# ============================================================================
# RunUpgradeMilestone: una opción de una mejora del mercado. Se edita en los .tres de
# res://data/run_upgrades/. La lógica de juego NO lee números del código: consulta
# StatsManager.has_milestone(id) y StatsManager.milestone_sum(clave), que salen de `effects`.
#
# Cada mejora tiene un POOL de opciones por nivel de elección (RunUpgradeData.choice_levels, 3 y 6):
# en cada partida se ofrecen unas pocas al azar (según la semilla de la partida) y el jugador
# elige una. El nivel 10 (Maestría) es un único hito común que se activa solo.
# ============================================================================

## Nivel en el que se ofrece (3 o 6) o se activa (10, Maestría).
@export var level: int = 3
## ID estable (p. ej. "damage_a3"). Es lo que consulta la lógica de juego y lo que se guarda.
@export var id: String = ""
@export var title: String = ""
## Texto visible: fuente única de verdad para la interfaz.
@export var desc: String = ""
@export var icon: Texture2D
## Parámetros numéricos del hito (balance). Claves que entiende StatsManager:
## damage, energy_cost, energy_max, launch_rate, golden, jackpot, jackpot_mult, money,
## reward, build_price (aditivos sobre 1.0 o sobre la probabilidad), y contadores/umbrales
## específicos (burst_every, impulse, second_wind_*, free_hits, ...).
@export var effects: Dictionary = {}
