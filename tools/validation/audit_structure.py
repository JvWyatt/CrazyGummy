#!/usr/bin/env python3
"""Audita rutas explícitas, sidecars, UID y parejas escena/script sin usar cachés."""

from collections import defaultdict
import hashlib
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
RESOURCE_SUFFIXES = {".gd", ".tscn", ".tres", ".gdshader", ".glb", ".png", ".svg",
                     ".jpg", ".jpeg", ".ttf", ".ogg", ".wav", ".mp3"}
TEXT_SUFFIXES = {".gd", ".tscn", ".tres", ".gdshader", ".import", ".godot", ".cfg"}
REFERENCES = re.compile(r'["\'](res://[^"\'\n]+)["\']')
SNAKE_CASE = re.compile(r"[a-z][a-z0-9_]*\.(?:gd|tscn|py)")


def main() -> int:
    errors = []
    checks = 0
    owners = defaultdict(list)
    files = [path for path in ROOT.rglob("*") if path.is_file()
             and not any(part in {".git", ".godot", "__pycache__", "docs"}
                         for part in path.relative_to(ROOT).parts)]
    for path in files:
        relative = path.relative_to(ROOT).as_posix()
        if path.suffix in TEXT_SUFFIXES:
            text = path.read_text()
            for address in REFERENCES.findall(text):
                target = Path(address.removeprefix("res://"))
                if target.suffix not in RESOURCE_SUFFIXES or "%" in address:
                    continue
                checks += 1
                if not (ROOT / target).is_file():
                    errors.append(f"Referencia ausente en {relative}: {address}")
            if path.suffix == ".import":
                checks += 1
                source = Path(str(path).removesuffix(".import"))
                expected = "res://" + source.relative_to(ROOT).as_posix()
                if not source.is_file() or f'source_file="{expected}"' not in text:
                    errors.append(f"Importación con origen incorrecto: {relative}")
                uid = re.search(r'^uid="(uid://[^\"]+)"', text, re.MULTILINE)
                if uid:
                    owners[uid[1]].append(relative)
            elif path.suffix in {".tscn", ".tres"}:
                uid = re.search(r'^[^\n]*uid="(uid://[^\"]+)"', text)
                if uid:
                    owners[uid[1]].append(relative)
            if relative.startswith("src/") and path.suffix == ".tscn":
                scripts = re.findall(r'path="res://(src/[^\"]+\.gd)"', text)
                expected = path.with_suffix(".gd").relative_to(ROOT).as_posix()
                if scripts:
                    checks += 1
                    if expected not in scripts:
                        errors.append(f"Escena sin pareja de mismo nombre/dominio: {relative}")
        if path.suffix == ".uid":
            checks += 1
            if not Path(str(path).removesuffix(".uid")).is_file():
                errors.append(f"UID huérfano: {relative}")
            owners[path.read_text().strip()].append(relative)
        if path.suffix in {".gd", ".gdshader"}:
            checks += 1
            if not Path(str(path) + ".uid").is_file():
                errors.append(f"Falta sidecar UID: {relative}")
        if relative.startswith(("src/", "tests/", "tools/")) and path.suffix in {".gd", ".tscn", ".py"}:
            checks += 1
            if not SNAKE_CASE.fullmatch(path.name):
                errors.append(f"Nombre técnico fuera de snake_case: {relative}")
    for uid, paths in owners.items():
        checks += 1
        if len(paths) != 1:
            errors.append(f"UID duplicado {uid}: {', '.join(paths)}")
    content_hashes = defaultdict(list)
    for path in files:
        if path.relative_to(ROOT).parts[0] == "assets" and path.suffix in RESOURCE_SUFFIXES:
            content_hashes[hashlib.sha256(path.read_bytes()).hexdigest()].append(path.relative_to(ROOT).as_posix())
    for paths in content_hashes.values():
        checks += 1
        if len(paths) > 1:
            errors.append("Recurso duplicado exacto: " + ", ".join(paths))
    for obsolete in ["scripts", "scenes", "themes", "android/icons", "assets/crazy_gummy", "assets/fonts", "assets/ui/elements", "assets/ui/library"]:
        checks += 1
        if (ROOT / obsolete).exists():
            errors.append("Jerarquía antigua recreada: " + obsolete)
    for error in errors:
        print(error)
    print(f"Estructura: {checks} comprobaciones, {len(errors)} fallos")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
