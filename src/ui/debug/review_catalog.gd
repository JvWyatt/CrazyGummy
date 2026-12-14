extends RefCounted
## Inventario ejecutable: cada entrada abre componentes reales, no réplicas visuales.

static func entries(section: String = "all") -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for pair: Array in [
		["menu", "Menú", "Básico"], ["menu_premium", "Menú", "Premium"],
		["settings", "Ajustes", "Menú"], ["reset", "Confirmación", "Reiniciar progreso"],
		["new_run", "Confirmación", "Reemplazar negocio"], ["tutorial", "Tutorial", "Cómo jugar"],
		["game", "Gameplay", "Día 1"], ["pause", "Pausa", "Negocio activo"],
		["pause_settings", "Ajustes", "Pausa"], ["quit", "Confirmación", "Salir del negocio"],
		["stats", "Datos", "Estadísticas reales"], ["bonus", "HUD", "Bonus y confeti"],
		["credits", "Victoria", "Día 100 · continuar disponible"],
		["post100", "Gameplay", "Día 101"],
		["progress", "Progreso", "Récord 100"], ["prestige", "Prestigio", "Árbol y compras"],
		["achievements_empty", "Logros", "Sin desbloqueos"], ["achievements", "Logros", "Cadenas completas"],
		["cards_empty", "Comodines", "Colección vacía"], ["cards", "Comodines", "Colección completa"],
		["active_cards", "Comodines", "Activos y familias"],
		["premium", "Acceso", "Activación simulada"], ["premium_confirm", "Acceso", "Confirmar sin cobro"],
		["ad", "Anuncio", "Completar / cerrar / fallo"], ["ad_offline", "Anuncio", "Sin conexión"],
		["ad_unavailable", "Anuncio", "No disponible"],
		["result_failed", "Resultados", "Derrota · duplicación Básico"],
		["result_premium", "Resultados", "Derrota · beneficio Premium"],
		["result_success", "Resultados", "Negocio exitoso"],
		["result_quit", "Resultados", "Salida voluntaria"],
		["result_energy", "Resultados", "Sin resistencia"], ["result_tax", "Resultados", "Impuesto impagable"],
		["result_claimed", "Resultados", "Recompensa ya duplicada"],
		["toast", "Notificación", "Logro desbloqueado"],
		["candy", "Obstáculo", "Terrón y rotura"],
	]:
		rows.append({"id": pair[0], "name": pair[1], "variant": pair[2]})
	for count: int in range(6):
		rows.append({"id": "tickets:%d" % count, "name": "Tiquetes", "variant": "%d/5 · indicador y gestión" % count})
	rows.append({"id": "tickets_partial", "name": "Tiquetes", "variant": "2/5 · regeneración 50%"})
	for tab: int in range(4):
		for funded: bool in [false, true]:
			rows.append({"id": "market:%d:%d" % [tab, int(funded)], "name": "Mercado", "variant": "%s · %s" % [["Ofertas", "Mejoras", "Recetas", "Herramientas"][tab], "con saldo" if funded else "sin saldo"]})
	for rarity: String in CardDatabase.RARITIES:
		rows.append({"id": "rarity:" + rarity, "name": "Elección de comodín", "variant": rarity})
	for order: Dictionary in DayOrders.ORDERS:
		rows.append({"id": "event:" + order.id, "name": "Pedido especial", "variant": order.name})
	for id: String in RecipeDatabase.get_sorted_recipe_ids():
		rows.append({"id": "recipe:" + id, "name": "Cubo y gomita", "variant": RecipeDatabase.get_recipe_data(id).display_name})
		rows.append({"id": "golden:" + id, "name": "Cubo dorado", "variant": RecipeDatabase.get_recipe_data(id).display_name})
	for id: String in StatsManager.get_sorted_tool_ids():
		rows.append({"id": "tool:" + id, "name": "Herramienta", "variant": StatsManager.tools_db[id].name})
	for card: Dictionary in CardDatabase.ALL_CARDS:
		rows.append({"id": "card:" + card.id, "name": "Comodín", "variant": card.title})
	for id: String in StatsManager.run_upgrade_definitions:
		rows.append({"id": "fork:" + id, "name": "Especialización", "variant": StatsManager.run_upgrade_definitions[id].name})
	for offer: Dictionary in ShopOffers.BOOSTS + ShopOffers.SPECIALTIES + ShopOffers.HOLIDAYS:
		rows.append({"id": "offer:" + str(offer.id), "name": "Oferta", "variant": str(offer.name)})
	for id: String in preload("res://src/audio/audio_catalog.gd").SOUNDS:
		rows.append({"id": "audio:" + id, "name": "Audio real", "variant": id})
	if section == "audio":
		return rows.filter(func(row: Dictionary) -> bool: return str(row.id).begins_with("audio:"))
	if section == "screens":
		return rows.filter(func(row: Dictionary) -> bool: return not str(row.id).begins_with("audio:"))
	return rows
