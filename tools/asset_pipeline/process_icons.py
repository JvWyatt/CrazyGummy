#!/usr/bin/env python3
"""Variantes de PixelLab -> iconos finales del juego (assets/ui/icons/<categoría>/).

Uso: process_icons.py <carpeta con c_<id>_<n>.png> <carpeta de salida>

Receta de generación (ver icons_spec.md): create_image_pro_from_style, 128 px,
cuatro imágenes de referencia de las tiendas (oso, pez, hacha y martillo gomosos),
siempre las mismas. Cada llamada devuelve cuatro variantes; SELECTION guarda la
elegida. Aquí se recorta, se centra y se normaliza el tamaño visual para que todos
los iconos pesen igual en pantalla, y se derivan las medallas por cambio de tono.
Requiere Pillow.
"""
import colorsys, os, sys
from PIL import Image

CANVAS = 128
FILL = 116  # lado máximo del dibujo dentro del lienzo

# id -> (categoría, variante elegida)
SELECTION = {
    # recursos y estadísticas
    "ticket": ("resources", 0),
    "coin": ("resources", 0), "time": ("resources", 0), "luck": ("resources", 0),
    "heart": ("resources", 0), "glove": ("resources", 1), "rate": ("resources", 0),
    "star": ("resources", 0), "bag": ("resources", 2), "streak_flame": ("resources", 3),
    # navegación y botones
    "gear": ("nav", 0), "info": ("nav", 0), "pause": ("nav", 0), "lock": ("nav", 0),
    "progress": ("nav", 0), "cards": ("nav", 0), "trophy": ("nav", 0),
    # tienda
    "tab_cart": ("shop", 0), "tab_upgrade": ("shop", 0), "tab_recipe": ("shop", 0), "tab_workshop": ("shop", 0),
    "offer_coffee": ("shop", 0), "offer_tips": ("shop", 0), "offer_sugar": ("shop", 1), "offer_mitt": ("shop", 0),
    "offer_magnet": ("shop", 0), "offer_shield": ("shop", 0), "offer_scroll": ("shop", 0), "offer_amulet": ("shop", 0),
    "offer_handshake": ("shop", 0), "offer_pot": ("shop", 0), "offer_tag": ("shop", 0),
    "perk_case": ("shop", 0), "perk_crit": ("shop", 0),
    # estadísticas (v0.5)
    "stat_energy_cost": ("stats", 0), "stat_crit_power": ("stats", 0), "stat_hardness": ("stats", 0),
    "stat_reward_min": ("stats", 0), "stat_reward_max": ("stats", 2), "stat_jackpot": ("stats", 2),
    "stat_jackpot_prize": ("stats", 3), "stat_golden": ("stats", 0), "stat_candy_break": ("stats", 0),
    # hitos de las mejoras (v0.5): el nombre es el ID de la opción; en raw se llaman c_<código>_<n>.png
    "damage_3a": ("upgrades", 0),
    "damage_3b": ("upgrades", 1),
    "damage_3c": ("upgrades", 0),
    "damage_3d": ("upgrades", 2),
    "damage_3e": ("upgrades", 1),
    "damage_6a": ("upgrades", 0),
    "damage_6b": ("upgrades", 3),
    "damage_6c": ("upgrades", 0),
    "damage_6d": ("upgrades", 0),
    "damage_6e": ("upgrades", 2),
    "damage_m10": ("upgrades", 1),
    "energy_max_3a": ("upgrades", 0),
    "energy_max_3b": ("upgrades", 0),
    "energy_max_3c": ("upgrades", 0),
    "energy_max_3d": ("upgrades", 0),
    "energy_max_3e": ("upgrades", 2),
    "energy_max_6a": ("upgrades", 0),
    "energy_max_6b": ("upgrades", 0),
    "energy_max_6c": ("upgrades", 0),
    "energy_max_6d": ("upgrades", 0),
    "energy_max_6e": ("upgrades", 1),
    "energy_max_m10": ("upgrades", 0),
    "luck_3a": ("upgrades", 2),
    "luck_3b": ("upgrades", 0),
    "luck_3c": ("upgrades", 0),
    "luck_3d": ("upgrades", 1),
    "luck_3e": ("upgrades", 0),
    "luck_6a": ("upgrades", 1),
    "luck_6b": ("upgrades", 1),
    "luck_6c": ("upgrades", 0),
    "luck_6d": ("upgrades", 0),
    "luck_6e": ("upgrades", 0),
    "luck_m10": ("upgrades", 1),
    "money_3a": ("upgrades", 0),
    "money_3b": ("upgrades", 0),
    "money_3c": ("upgrades", 0),
    "money_3d": ("upgrades", 2),
    "money_3e": ("upgrades", 0),
    "money_6a": ("upgrades", 0),
    "money_6b": ("upgrades", 0),
    "money_6c": ("upgrades", 0),
    "money_6d": ("upgrades", 0),
    "money_6e": ("upgrades", 0),
    "money_m10": ("upgrades", 0),
    "launch_rate_3a": ("upgrades", 0),
    "launch_rate_3b": ("upgrades", 0),
    "launch_rate_3c": ("upgrades", 0),
    "launch_rate_3d": ("upgrades", 0),
    "launch_rate_3e": ("upgrades", 0),
    "launch_rate_6a": ("upgrades", 0),
    "launch_rate_6b": ("upgrades", 0),
    "launch_rate_6c": ("upgrades", 0),
    "launch_rate_6d": ("upgrades", 0),
    "launch_rate_6e": ("upgrades", 0),
    "launch_rate_m10": ("upgrades", 0),
    # recompensas
    "medal": ("rewards", 0), "special_bell": ("rewards", 0), "prize_gift": ("rewards", 0),
}

MEDALS = {  # nombre: (cambio de tono, saturación, brillo)
    "medal_gold": (0.0, 1.0, 1.0),
    "medal_silver": (0.0, 0.08, 1.0),
    "medal_bronze": (-0.02, 0.85, 0.72),
    "medal_platinum": (0.47, 0.75, 1.05),
}


def normalize(im: Image.Image) -> Image.Image:
    im = im.convert("RGBA")
    box = im.getbbox()
    if box is None:
        return Image.new("RGBA", (CANVAS, CANVAS))
    im = im.crop(box)
    scale = FILL / max(im.size)
    im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    out = Image.new("RGBA", (CANVAS, CANVAS), (0, 0, 0, 0))
    out.paste(im, ((CANVAS - im.width) // 2, (CANVAS - im.height) // 2), im)
    return out


def tint(im: Image.Image, hue: float, sat: float, val: float) -> Image.Image:
    out = im.copy()
    px = out.load()
    for y in range(out.height):
        for x in range(out.width):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            nr, ng, nb = colorsys.hsv_to_rgb((h + hue) % 1.0, min(1.0, s * sat), min(1.0, v * val))
            px[x, y] = (int(nr * 255), int(ng * 255), int(nb * 255), a)
    return out


def main(raw: str, out: str) -> None:
    for name, (category, variant) in SELECTION.items():
        source = os.path.join(raw, "c_%s_%d.png" % (name, variant))
        icon = normalize(Image.open(source))
        if name == "medal":
            for medal, (hue, sat, val) in MEDALS.items():
                target = os.path.join(out, "rewards", medal + ".png")
                os.makedirs(os.path.dirname(target), exist_ok=True)
                tint(icon, hue, sat, val).save(target)
                print("rewards/%-18s (derivada de medal)" % medal)
            continue
        target = os.path.join(out, category, name + ".png")
        os.makedirs(os.path.dirname(target), exist_ok=True)
        icon.save(target)
        print("%s/%s" % (category, name))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
