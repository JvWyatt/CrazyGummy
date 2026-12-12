#!/usr/bin/env python3
"""Genera el icono de la aplicación a partir del render del oso con martillo.

Fuente (no se modifica): assets/ui/branding/icon.png (RGBA, es también el logo del menú).
Salida: assets/ui/branding/launcher/
  icon_main.png                512x512  Icono principal / de escritorio / Android heredado (opaco).
  adaptive_foreground.png      432x432  Sujeto con sombra y halo; transparente; dentro de la zona segura.
  adaptive_background.png      432x432  Fondo violeta caramelo con brillos y burbujas (opaco).
  adaptive_monochrome.png      432x432  Silueta con relieve para iconos temáticos de Android 13+.
  (la hoja de comprobación se guarda aparte en tools/asset_pipeline/app_icon_preview.png)

La paleta sale de assets/materials/ui/candy_backdrop.gdshader (violeta, rosa y turquesa del menú).
Uso: python3 tools/asset_pipeline/build_app_icon.py   (requiere Pillow y numpy)
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/ui/branding/icon.png"
OUT = ROOT / "assets/ui/branding/launcher"

VIOLET_CENTER = (112, 52, 184)
VIOLET_EDGE = (26, 10, 62)
PINK = (255, 92, 154)
TEAL = (51, 217, 204)

ADAPTIVE = 432
MAIN = 512
SAFE_RADIUS = 0.305  # fracción del lado: la máscara más ancha de Android recorta a 72/108 de diámetro


def subject() -> Image.Image:
    im = Image.open(SOURCE).convert("RGBA")
    return im.crop(im.split()[3].getbbox())


def glow(size: int, center: tuple[float, float], radius: float) -> np.ndarray:
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32) / size
    d = np.sqrt((xs - center[0]) ** 2 + (ys - center[1]) ** 2) / radius
    return (np.clip(1.0 - d, 0.0, 1.0) ** 2)[..., None]


def background(size: int) -> Image.Image:
    base = np.zeros((size, size, 3), np.float32)
    ys, xs = np.mgrid[0:size, 0:size].astype(np.float32) / size
    d = np.clip(np.sqrt((xs - 0.5) ** 2 + (ys - 0.42) ** 2) / 0.75, 0.0, 1.0)[..., None]
    base[:] = np.array(VIOLET_CENTER, np.float32) * (1 - d) + np.array(VIOLET_EDGE, np.float32) * d
    for center, radius, color, strength in [((0.5, 0.52), 0.46, PINK, 0.55), ((0.88, 0.92), 0.55, TEAL, 0.42), ((0.08, 0.06), 0.45, (150, 90, 230), 0.35)]:
        alpha = glow(size, center, radius) * strength
        base = base * (1 - alpha) + np.array(color, np.float32) * alpha
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert("RGBA")
    # Burbujas suaves de caramelo en la periferia (sin detalle cerca del centro).
    bubbles = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(bubbles)
    for x, y, r, a in [(0.12, 0.2, 0.075, 70), (0.9, 0.16, 0.055, 60), (0.07, 0.72, 0.05, 55), (0.93, 0.6, 0.085, 50),
                       (0.2, 0.93, 0.07, 55), (0.78, 0.04, 0.04, 70), (0.55, 0.97, 0.045, 50), (0.3, 0.06, 0.035, 60)]:
        cx, cy, rr = x * size, y * size, r * size
        draw.ellipse((cx - rr, cy - rr, cx + rr, cy + rr), fill=(255, 255, 255, a), outline=(255, 255, 255, min(255, a * 2)), width=max(1, size // 200))
    bubbles = bubbles.filter(ImageFilter.GaussianBlur(size / 300))
    return Image.alpha_composite(img, bubbles)


def fit_scale(alpha: np.ndarray, canvas: int, radius_fraction: float) -> tuple[float, tuple[float, float]]:
    """Mayor escala con la que todos los píxeles opacos caben en un círculo centrado."""
    ys, xs = np.nonzero(alpha > 24)
    pts = np.stack([xs, ys], 1).astype(np.float32)
    best = None
    for dx in np.linspace(-0.08, 0.08, 17):
        for dy in np.linspace(-0.08, 0.08, 17):
            c = np.array([alpha.shape[1] * (0.5 + dx), alpha.shape[0] * (0.5 + dy)], np.float32)
            r = np.sqrt(((pts - c) ** 2).sum(1)).max()
            if best is None or r < best[0]:
                best = (r, c)
    r, c = best
    return canvas * radius_fraction / r, (float(c[0]), float(c[1]))


def place(sub: Image.Image, canvas: int, scale: float, center: tuple[float, float], lift: float = 0.0) -> Image.Image:
    resized = sub.resize((round(sub.width * scale), round(sub.height * scale)), Image.LANCZOS)
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    ox = round(canvas / 2 - center[0] * scale)
    oy = round(canvas / 2 - center[1] * scale - lift * canvas)
    out.paste(resized, (ox, oy), resized)
    return out


def with_depth(layer: Image.Image, size: int) -> Image.Image:
    """Añade halo cálido y sombra de contacto para separar el sujeto del fondo."""
    alpha = layer.split()[3]
    halo = alpha.filter(ImageFilter.MaxFilter(max(3, size // 90) | 1)).filter(ImageFilter.GaussianBlur(size / 38))
    halo_layer = Image.new("RGBA", layer.size, (255, 196, 214, 0))
    halo_layer.putalpha(halo.point(lambda v: int(v * 0.55)))
    shadow = alpha.filter(ImageFilter.GaussianBlur(size / 55))
    shadow_layer = Image.new("RGBA", layer.size, (18, 4, 40, 0))
    shadow_layer.putalpha(shadow.point(lambda v: int(v * 0.5)))
    shadow_layer = shadow_layer.transform(layer.size, Image.AFFINE, (1, 0, 0, 0, 1, -size * 0.022))
    out = Image.alpha_composite(halo_layer, shadow_layer)
    return Image.alpha_composite(out, layer)


def monochrome(fg_subject: Image.Image) -> Image.Image:
    """Silueta blanca; el brillo del render modula el alfa para conservar corona, bandas y orejas."""
    arr = np.asarray(fg_subject, np.float32) / 255.0
    luma = arr[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)
    alpha = arr[..., 3] * np.clip(0.38 + 1.05 * luma, 0.0, 1.0)
    rgba = np.zeros(arr.shape, np.float32)
    rgba[..., :3] = 1.0
    rgba[..., 3] = alpha
    return Image.fromarray((rgba * 255).astype(np.uint8), "RGBA")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sub = subject()
    alpha = np.asarray(sub.split()[3])
    # --- Adaptativo: sujeto dentro de la zona segura.
    scale, center = fit_scale(alpha, ADAPTIVE, SAFE_RADIUS)
    fg_subject = place(sub, ADAPTIVE, scale, center)
    fg = with_depth(fg_subject, ADAPTIVE)
    fg.save(OUT / "adaptive_foreground.png")
    bg_adaptive = background(ADAPTIVE)
    bg_adaptive.convert("RGB").save(OUT / "adaptive_background.png")
    monochrome(fg_subject).save(OUT / "adaptive_monochrome.png")
    # --- Principal: sujeto más grande (el icono completo se enmascara por el lanzador).
    scale_m, center_m = fit_scale(alpha, MAIN, 0.43)
    main_subject = place(sub, MAIN, scale_m, center_m)
    main_icon = Image.alpha_composite(background(MAIN), with_depth(main_subject, MAIN))
    main_icon.convert("RGB").save(OUT / "icon_main.png")
    write_preview(main_icon, fg, bg_adaptive)


def write_preview(main_icon: Image.Image, fg: Image.Image, bg: Image.Image) -> None:
    composed = Image.alpha_composite(bg, fg)
    sheet = Image.new("RGB", (1180, 420), (236, 236, 240))
    x = 10
    for img, size in [(main_icon, 256), (composed, 256)]:
        sheet.paste(img.convert("RGB").resize((size, size), Image.LANCZOS), (x, 10))
        x += size + 10
    # Lo que ve el usuario: el lanzador muestra el tercio central (72 de 108 dp) bajo una máscara.
    visible = composed.crop((ADAPTIVE // 6, ADAPTIVE // 6, ADAPTIVE * 5 // 6, ADAPTIVE * 5 // 6)).resize((320, 320), Image.LANCZOS)
    for shape in ("circle", "round"):
        mask = Image.new("L", (320, 320), 0)
        d = ImageDraw.Draw(mask)
        if shape == "circle":
            d.ellipse((0, 0, 319, 319), fill=255)
        else:
            d.rounded_rectangle((0, 0, 319, 319), radius=96, fill=255)
        masked = Image.new("RGBA", (320, 320), (0, 0, 0, 0))
        masked.paste(visible, (0, 0), mask)
        small = masked.resize((160, 160), Image.LANCZOS)
        sheet.paste(small, (x, 10), small)
        x += 170
    mono = Image.open(OUT / "adaptive_monochrome.png")
    tile = Image.new("RGBA", (ADAPTIVE, ADAPTIVE), (60, 70, 110, 255))
    tile.alpha_composite(mono)
    sheet.paste(tile.convert("RGB").resize((160, 160), Image.LANCZOS), (x, 10))
    y = 280
    x = 10
    for size in (96, 72, 48, 36, 29):
        sheet.paste(main_icon.convert("RGB").resize((size, size), Image.LANCZOS), (x, y))
        x += size + 14
    sheet.save(ROOT / "tools/asset_pipeline/app_icon_preview.png")


if __name__ == "__main__":
    main()
