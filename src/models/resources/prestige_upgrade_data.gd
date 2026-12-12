class_name PrestigeUpgradeData
extends Resource
# ============================================================================
# PrestigeUpgradeData: datos de UNA mejora permanente de prestigio (comprada
# con reputación). El balance se edita VISUALMENTE en los .tres de
# res://data/prestige/ (un archivo por mejora). Cargados por StatsManager
# (prestige_definitions: String -> PrestigeUpgradeData).
# ============================================================================

@export var id: String = ""
@export var name: String = ""
@export var desc: String = ""
# Costo base del nivel 1 (cada nivel crece ×balance.prestige_price_growth).
@export var cost: float = 1.0
@export var icon: String = "⚔️"

## Rama del árbol: "fuerza", "negocio" o "suerte".
@export var branch: String = "fuerza"
## 0 = niveles infinitos; 1 = ventaja que se compra una vez.
@export var max_level: int = 0
## Niveles de mejora necesarios en su rama para poder comprarla.
@export var required_branch_levels: int = 0
## Posición dentro de la rama.
@export var order: int = 0
