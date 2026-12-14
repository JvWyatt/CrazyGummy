class_name RunUpgradeData
extends Resource
# ============================================================================
# RunUpgradeData: datos de UNA mejora del mercado ("Mejoras"). El balance se
# edita VISUALMENTE en los .tres de res://data/run_upgrades/ (un archivo por
# mejora). Cargados por StatsManager (run_upgrade_definitions: String -> RunUpgradeData).
# El id coincide con la clave de StatsManager.run_upgrade_levels.
#
# Cada mejora tiene niveles infinitos; cada 5 niveles la compra ofrece dos especializaciones
# aleatorias de su categoría (ver UpgradeSpecializations). El precio sale de base_cost y
# cost_growth (ver StatsManager.get_run_upgrade_cost), no de la meta del día.
# ============================================================================

@export var id: String = ""
@export var name: String = ""
@export var desc: String = ""
# Coste inicial (nivel 0) del precio.
@export var base_cost: float = 3.0
@export var icon: String = "💥"

## Nivel máximo: al llegar aquí la mejora está en Maestría y no tiene precio.
@export var max_level: int = 10
## Continúa después de Maestría sin nuevas elecciones; max_level se conserva para compatibilidad.
@export var endless_mastery: bool = true
## Cada nivel comprado multiplica el precio por este factor.
@export var cost_growth: float = 1.3
## Precio mínimo antes de descuentos.
@export var cost_floor: float = 3.0
## Fase 2 (no implementada): mejora en la que se transforma al llegar a Maestría.
@export var next_upgrade: String = ""
