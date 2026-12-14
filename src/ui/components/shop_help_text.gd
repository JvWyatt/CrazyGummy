class_name ShopHelpText
extends RefCounted
## Semántica del efecto, no del dibujo: varias mejoras comparten icono.

const EFFECTS: Dictionary = {
	"damage": "Potencia: daño de cada golpe. Más potencia permite romper cubos con menos golpes.",
	"energy_max": "Resistencia máxima: reserva para golpear. Más resistencia permite dar más golpes durante el día.",
	"energy_cost": "Coste por golpe: resistencia que gastas al golpear. Reducirlo permite golpear más antes de agotarte.",
	"launch_rate": "Ritmo: cubos que aparecen por segundo. Más ritmo ofrece más oportunidades de producir gomitas.",
	"money": "Ganancias: multiplica el dinero obtenido al producir gomitas. Ayuda a pagar la meta y las compras.",
	"reward": "Recompensa por cubo: aumenta el dinero que recibes al romper un cubo.",
	"golden": "Gomitas doradas: probabilidad de obtener una gomita dorada, que garantiza un Jackpot con premio extra.",
	"jackpot": "Jackpot: probabilidad de recibir un premio monetario multiplicado al producir una gomita.",
	"jackpot_mult": "Premio de Jackpot: multiplicador del dinero ganado cuando consigues un Jackpot; no aumenta su probabilidad.",
	"crit_chance": "Probabilidad de crítico: posibilidad de que un golpe haga daño extra y rompa antes el cubo.",
	"crit_mult": "Potencia crítica: multiplicador de daño de un golpe crítico; no aumenta la probabilidad de crítico.",
	"hardness": "Dureza del cubo: daño necesario para romperlo. Menos dureza permite romperlo con menos golpes.",
	"candy_break": "Romper caramelos duros: probabilidad de destruir el obstáculo sin perder resistencia ni romper la racha.",
	"streak_bonus": "Multiplicador de racha: mejora el dinero que ganas por encadenar gomitas sin golpear obstáculos.",
	"upgrade_price": "Precio de mejoras: modifica lo que pagas por los niveles del Mercado. Un descuento deja más dinero para otras compras.",
	"build_price": "Precio de recetas y herramientas: un descuento permite desbloquearlas gastando menos dinero.",
	"round_time": "Tiempo del día: segundos disponibles para golpear cubos y alcanzar la meta.",
	"interest": "Interés: dinero extra al cerrar el día, calculado sobre tu saldo y limitado por la meta siguiente.",
	"loyal_step": "Fidelidad: bonificación acumulable de ganancias por cumplir las condiciones de esta especialización.",
	"crit_splash": "Salpicadura crítica: parte del daño crítico alcanza al cubo más cercano y ayuda a romper varios cubos.",
	"burst_every": "Golpe especial periódico: activa el beneficio cada cierto número de golpes, según la cifra indicada.",
	"second_wind_heal": "Segundo aire: recupera resistencia al bajar del umbral indicado. Sus usos por día son limitados.",
	"energy_on_break": "Recuperación: devuelve resistencia al romper un cubo para que puedas seguir golpeando.",
	"free_hits": "Golpes gratis: los primeros golpes de cada día no gastan resistencia.",
	"golden_fever_step": "Fiebre dorada: cada dorada aumenta la probabilidad de otra durante el día, hasta el límite de la especialización.",
	"jackpot_repeat": "Repetir Jackpot: posibilidad de repetir un Jackpot y cobrar un premio adicional.",
	"clover_first": "Suerte inicial: aplica el beneficio indicado a los primeros cubos del día.",
	"bonus_mult": "Bonus: aumenta la recompensa por superar la meta diaria.",
	"rush_mult": "Impulso temporal: multiplica el beneficio durante los segundos indicados por la oferta.",
	"skip_days": "Días libres: salta días sin jugarlos. No produce gomitas ni concede reputación por esos días.",
	"candy_free": "Protección: los primeros caramelos duros indicados no restan resistencia ni rompen la racha.",
	"insurance": "Seguro de meta: permite completar el día alcanzando solo la parte de la meta indicada.",
	"order_target": "Meta diaria: dinero necesario para superar el día. Una meta menor facilita completar el negocio.",
	"premium_every": "Producción especial: activa el beneficio de receta cada cierto número de cubos, según la cifra indicada.",
	"golden_line_every": "Serie dorada: activa una aparición dorada periódica según la cifra indicada.",
	"impulse": "Impulso: tras romper un cubo, el siguiente golpe inflige daño extra.",
	"recipe_price": "Precio de recetas: un descuento permite ampliar tu producción gastando menos dinero.",
	"tool_price": "Precio de herramientas: un descuento permite conseguir herramientas gastando menos dinero.",
	"all_prices": "Precios del Mercado: un descuento reduce el coste de las compras afectadas por esta oferta.",
	"reward_min": "Recompensa mínima: el menor premio base posible de un cubo. Aumentarla mejora los premios más pequeños.",
	"reward_max": "Recompensa máxima: el mayor premio base posible de un cubo. Aumentarla permite premios mayores.",
	"obstacle_interval": "Intervalo de caramelos duros: más tiempo entre obstáculos permite golpear cubos con menos interrupciones.",
}
const ALIASES: Dictionary = {"block_hardness": "hardness", "jackpot_multiplier": "jackpot_mult", "time": "round_time", "launch": "launch_rate", "target": "order_target", "candy_break_chance": "candy_break", "golden_gummy_chance": "golden"}
const ICON_EFFECTS: Dictionary = {"power": "damage", "energy": "energy_max", "rate": "launch_rate", "luck": "jackpot", "money": "money", "stat_hardness": "hardness", "stat_energy_cost": "energy_cost", "stat_jackpot": "jackpot", "stat_golden": "golden"}
const RECIPE: Dictionary = {
	"streak": "Racha extra: al romper este cubo suma las unidades extra indicadas a tu racha para alcanzar antes sus multiplicadores.",
	"time": "Tiempo extra: al romper este cubo recuperas segundos para seguir produciendo durante el día.",
	"splash": "Salpicadura: al romper este cubo daña a los vecinos y ayuda a producir varias gomitas.",
	"energy": "Recuperación de resistencia: al romper este cubo recuperas la cantidad indicada para seguir golpeando.",
	"jackpot": "Jackpot de receta: mejora la probabilidad de premio multiplicado de esta receta.",
	"reward": "Premio de receta: este cubo paga una recompensa mayor al romperse.",
	"hardness": "Cubo más blando: esta receta reduce su dureza y necesita menos daño para romperse.",
	"golden": "Dorada de receta: mejora la probabilidad de gomita dorada de esta receta, con su premio especial.",
}
const PERMANENT_EFFECTS: Dictionary = {"experience": "damage", "expert_hand": "energy_max", "good_provider": "money", "good_fortune": "jackpot", "launch_speed": "launch_rate"}

static func effect(key: String) -> String:
	return str(EFFECTS.get(ALIASES.get(key, key), ""))

static func icon(key: String) -> String:
	if key == "luck":
		return effect("jackpot") + "\n" + effect("golden")
	return effect(str(ICON_EFFECTS.get(key, key.trim_prefix("stat_"))))

static func effects_summary(effects: Variant) -> String:
	var lines: PackedStringArray = []
	var keys: Array = effects.keys() if effects is Dictionary else []
	if effects is Array:
		for pair: Array in effects:
			keys.append(str(pair[0]))
	for key: String in keys:
		var text := effect(key)
		if not text.is_empty() and not text in lines:
			lines.append(text)
	return "\n".join(lines)
