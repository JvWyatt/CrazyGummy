#!/usr/bin/env python3
"""Ejecuta regresiones Godot con guardados aislados y conserva logs por prueba."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=shutil.which("godot") or shutil.which("godot4"))
    parser.add_argument("--output", type=Path, default=Path("/tmp/opencode/crazy-gummy-checks"))
    parser.add_argument("--timeout", type=int, default=180, help="Segundos máximos por prueba.")
    parser.add_argument("tests", nargs="*", help="Nombres de prueba; por defecto todas.")
    args = parser.parse_args()
    if not args.godot:
        parser.error("Indica el ejecutable con --godot.")
    tests = sorted((ROOT / "tests").rglob("test_*.gd"))
    if args.tests:
        selected = {Path(name).stem for name in args.tests}
        tests = [test for test in tests if test.stem in selected]
        missing = selected - {test.stem for test in tests}
        if missing:
            parser.error("Pruebas desconocidas: " + ", ".join(sorted(missing)))
    args.output = args.output.resolve()
    args.output.mkdir(parents=True, exist_ok=True)
    failed = []
    for test in tests:
        environment = dict(os.environ, XDG_DATA_HOME=str(args.output / test.stem / "user_data"))
        command = [args.godot, "--headless", "--path", str(ROOT), "--audio-driver", "Dummy",
                   "--script", str(test.relative_to(ROOT))]
        try:
            result = subprocess.run(command, env=environment, capture_output=True, text=True, timeout=args.timeout)
            output = result.stdout + result.stderr
            # Godot puede cerrar con código 0 tras errores de script o shader.
            success = result.returncode == 0 and not any(marker in output for marker in (
                "SCRIPT ERROR:", "SHADER ERROR:", "Shader compilation failed", "Parse Error:"))
        except subprocess.TimeoutExpired as error:
            # Conservar diagnóstico parcial: str(error) perdía errores previos al timeout.
            def as_text(value):
                return value.decode(errors="replace") if isinstance(value, bytes) else (value or "")
            output = as_text(error.stdout) + as_text(error.stderr) + "\n" + str(error)
            success = False
        (args.output / (test.stem + ".log")).write_text(output)
        summaries = [line for line in output.splitlines() if "comprobaciones" in line or "checks" in line]
        print(f"{'PASS' if success else 'FAIL'} {test.relative_to(ROOT)}: "
              + (" | ".join(summaries) if summaries else f"log: {test.stem}.log"), flush=True)
        if not success:
            failed.append(test.stem)
    print(f"Resultado: {len(tests) - len(failed)}/{len(tests)} pruebas correctas. Logs: {args.output}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
