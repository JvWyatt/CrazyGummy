extends RefCounted
## Biblioteca única de iconos de la interfaz. Todos comparten el mismo lenguaje que
## las ilustraciones de las tiendas (gelatina translúcida, luz suave, sin contorno):
## se generaron con PixelLab a partir de ellas (ver tools/asset_pipeline/icons_spec.md).
## Las herramientas y las gomitas no tienen icono propio: se usa su ilustración de la
## tienda (CollectionArt), de modo que icono y producto son siempre la misma imagen.
const ART: Script = preload("res://src/ui/theme/collection_art.gd")
const ROOT: String = "res://assets/ui/icons/"
const LIBRARY_ICONS := {
	# Recursos y estadísticas
	"money": preload("res://assets/ui/icons/resources/coin.png"),
	"time": preload("res://assets/ui/icons/resources/time.png"),
	"luck": preload("res://assets/ui/icons/resources/luck.png"),
	"energy": preload("res://assets/ui/icons/resources/heart.png"),   # Resistencia y familia Aguante
	"power": preload("res://assets/ui/icons/resources/glove.png"),    # Potencia y familia Fuerza
	"rate": preload("res://assets/ui/icons/resources/cube.png"),      # Ritmo (cubos por segundo)
	"prestige": preload("res://assets/ui/icons/resources/star.png"),
	"bag": preload("res://assets/ui/icons/resources/bag.png"),        # Negocio
	"streak_flame": preload("res://assets/ui/icons/resources/streak_flame.png"),
	# Navegación y botones
	"settings": preload("res://assets/ui/icons/nav/gear.png"),
	"stats": preload("res://assets/ui/icons/nav/info.png"),
	"pause": preload("res://assets/ui/icons/nav/pause.png"),
	"lock": preload("res://assets/ui/icons/nav/lock.png"),
	"progress": preload("res://assets/ui/icons/nav/progress.png"),
	"card": preload("res://assets/ui/icons/nav/cards.png"),
	"achievement": preload("res://assets/ui/icons/nav/trophy.png"),
	# Tienda
	"tab_cart": preload("res://assets/ui/icons/shop/tab_cart.png"),
	"tab_upgrade": preload("res://assets/ui/icons/shop/tab_upgrade.png"),
	"tab_recipe": preload("res://assets/ui/icons/shop/tab_recipe.png"),
	"tab_workshop": preload("res://assets/ui/icons/shop/tab_workshop.png"),
	"tag": preload("res://assets/ui/icons/shop/offer_tag.png"),
	"perk_case": preload("res://assets/ui/icons/shop/perk_case.png"),
	"perk_crit": preload("res://assets/ui/icons/shop/perk_crit.png"),
	"offer_coffee": preload("res://assets/ui/icons/shop/offer_coffee.png"),
	"offer_tips": preload("res://assets/ui/icons/shop/offer_tips.png"),
	"offer_sugar": preload("res://assets/ui/icons/shop/offer_sugar.png"),
	"offer_mitt": preload("res://assets/ui/icons/shop/offer_mitt.png"),
	"offer_magnet": preload("res://assets/ui/icons/shop/offer_magnet.png"),
	"offer_shield": preload("res://assets/ui/icons/shop/offer_shield.png"),
	"offer_scroll": preload("res://assets/ui/icons/shop/offer_scroll.png"),
	"offer_amulet": preload("res://assets/ui/icons/shop/offer_amulet.png"),
	"offer_handshake": preload("res://assets/ui/icons/shop/offer_handshake.png"),
	"offer_pot": preload("res://assets/ui/icons/shop/offer_pot.png"),
	# Recompensas
	"medal_bronze": preload("res://assets/ui/icons/rewards/medal_bronze.png"),
	"medal_silver": preload("res://assets/ui/icons/rewards/medal_silver.png"),
	"medal_gold": preload("res://assets/ui/icons/rewards/medal_gold.png"),
	"medal_platinum": preload("res://assets/ui/icons/rewards/medal_platinum.png"),
	"special_bell": preload("res://assets/ui/icons/rewards/special_bell.png"),
	"prize": preload("res://assets/ui/icons/rewards/prize_gift.png"),
}

static func texture(key: String) -> Texture2D:
	if LIBRARY_ICONS.has(key):
		return LIBRARY_ICONS[key]
	# "recipe" = la gomita básica; las herramientas y recetas usan su ilustración de tienda.
	if key == "recipe":
		return ART.texture_for("bear_classic")
	return ART.texture_for(key)

static func for_title(title: String) -> String:
	if "Suerte" in title or "Jackpot" in title or "Fortuna" in title or "dorada" in title:
		return "luck"
	if "Potencia" in title or "Maestría" in title or "crítico" in title:
		return "power"
	if "Resistencia" in title or "Experiencia" in title or "golpe" in title:
		return "energy"
	if "Ritmo" in title:
		return "rate"
	if "Ganancias" in title or "Negociación" in title or "Proveedor" in title or "Recompensa" in title:
		return "money"
	if "comodines" in title or "Comodines" in title:
		return "card"
	if "Gomitas" in title or "Dureza" in title:
		return "recipe"
	return "progress"

static func replace_label(label: Label, key: String) -> void:
	var icon := label.get_node_or_null("GummyIcon") as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = "GummyIcon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		label.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.text = ""
	label.custom_minimum_size = Vector2(32, 32)
	icon.texture = texture(key)
