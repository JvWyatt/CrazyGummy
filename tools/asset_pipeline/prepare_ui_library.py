"""Normaliza solo las superficies elegidas para 9-slice, sin modificar originales.

Ejecutar desde cualquier carpeta: python3 tools/asset_pipeline/prepare_ui_library.py
Requiere Pillow. Los PNG generados se incluyen en el proyecto.
"""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / "assets/ui/surfaces/source"
TARGET = ROOT / "assets/ui/surfaces"
SURFACES = [
    "lavender_button_bar", "cyan_round_panel", "red_button_bar",
    "yellow_button_bar", "gray_button_bar", "dark_oval_panel",
]


def main():
    TARGET.mkdir(parents=True, exist_ok=True)
    for name in SURFACES:
        with Image.open(SOURCE / f"{name}.png") as source:
            image = source.convert("RGBA")
            height = 48
            width = round(image.width * height / image.height)
            image.resize((width, height), Image.Resampling.LANCZOS).save(TARGET / f"{name}.png")


if __name__ == "__main__":
    main()
