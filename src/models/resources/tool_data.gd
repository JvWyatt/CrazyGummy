class_name ToolData
extends Resource
# ============================================================================
# ToolData: datos de UNA herramienta/cuchillo del juego. El balance se edita
# VISUALMENTE en los .tres de res://data/tools/ (un archivo por herramienta).
# Cargados por StatsManager al iniciar (tools_db: String -> ToolData).
# ============================================================================

@export var id: String = ""
@export var name: String = ""
@export var description: String = ""
@export var damage: float = 5.0
# Posición en la cadena de desbloqueo (1 = la primera). Ordena la Herramientas y
# define la herramienta PREVIA requerida (la del unlock_order inmediatamente menor),
# exactamente igual que RecipeData.unlock_order en la Recetas. Sin este campo
# la tienda quedaba en el orden arbitrario de iteración del Dictionary.
@export var unlock_order: int = 1
# Costo para desbloquear durante la partida (ver RunUpgradeModal.gd).
@export var price: int = 0
@export var icon: String = "👊"

# Rasgo: qué hace distinta a esta herramienta. Equipar es una decisión, no solo
# "la de más potencia".
@export_group("Rasgo")
@export var trait_name: String = ""
@export var trait_desc: String = ""
## Multiplica el radio de golpe.
@export_range(1.0, 2.0, 0.05) var reach: float = 1.0
## Probabilidad de crítico adicional.
@export_range(0.0, 1.0, 0.01) var crit_bonus: float = 0.0
## Fracción del daño que reciben los cubos vecinos en cada golpe.
@export_range(0.0, 2.0, 0.05) var splash: float = 0.0
## Daño (fracción) que salta al cubo más cercano al romper uno.
@export_range(0.0, 2.0, 0.05) var chain: float = 0.0
## Multiplica el coste de resistencia por golpe.
@export_range(0.3, 1.0, 0.05) var energy_mult: float = 1.0
## Probabilidad de romper el caramelo duro sin penalización.
@export_range(0.0, 1.0, 0.05) var candy_break: float = 0.0
## Resistencia recuperada al romper un cubo.
@export_range(0.0, 3.0, 0.1) var energy_on_break: float = 0.0
## Multiplicador del primer golpe a cada cubo.
@export_range(1.0, 3.0, 0.1) var first_hit_mult: float = 1.0
