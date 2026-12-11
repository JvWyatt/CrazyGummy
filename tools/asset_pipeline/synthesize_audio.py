#!/usr/bin/env python3
"""Sintetiza los cues propios de Crazy Gummy (sin material externo).

Identidad: marimba de azúcar (parciales 1, 4 y 10) y pops de gelatina.
Escala de do mayor pentatónica para que los cues no choquen entre sí.
Salida: WAV PCM 16 bits, 44,1 kHz. Regenerable: es determinista.
"""

from pathlib import Path
import wave

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "gameplay"


def time(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def marimba(freq: float, seconds: float, decay: float = 14.0) -> np.ndarray:
    t = time(seconds)
    tone = (np.sin(2 * np.pi * freq * t) * np.exp(-decay * t)
            + 0.28 * np.sin(2 * np.pi * freq * 3.99 * t) * np.exp(-decay * 3.0 * t)
            + 0.07 * np.sin(2 * np.pi * freq * 9.9 * t) * np.exp(-decay * 7.0 * t))
    return tone * np.minimum(t / 0.003, 1.0)


def pop(start: float, end: float, seconds: float, decay: float = 28.0) -> np.ndarray:
    t = time(seconds)
    freq = end + (start - end) * np.exp(-t * 38.0)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return np.sin(phase) * np.exp(-decay * t) * np.minimum(t / 0.002, 1.0)


def mix(parts: list, seconds: float) -> np.ndarray:
    """Cada parte es (inicio en segundos, señal, ganancia)."""
    out = np.zeros(int(seconds * RATE))
    for start, signal, gain in parts:
        first = int(start * RATE)
        count = min(len(signal), len(out) - first)
        out[first:first + count] += signal[:count] * gain
    return out


def save(name: str, signal: np.ndarray, peak: float) -> None:
    signal = signal / max(np.abs(signal).max(), 1e-9) * peak
    fade = int(0.008 * RATE)
    signal[-fade:] *= np.linspace(1.0, 0.0, fade)
    with wave.open(str(OUT / name), "wb") as target:
        target.setnchannels(1)
        target.setsampwidth(2)
        target.setframerate(RATE)
        target.writeframes((signal * 32767).astype("<i2").tobytes())
    print(f"{name}: {len(signal) / RATE:.2f}s")


def main() -> None:
    # Aviso corto (sustituye en juego al bucle de 10 s): dos notas descendentes.
    save("warning_short.wav", mix([(0.0, marimba(880.0, 0.18, 16), 1.0),
                                   (0.13, marimba(659.25, 0.3, 12), 0.9)], 0.45), 0.55)
    # Cuenta atrás final: bloque de madera dulce, muy breve.
    save("countdown_tick.wav", mix([(0.0, marimba(1318.5, 0.12, 38), 1.0),
                                    (0.0, pop(900.0, 520.0, 0.08, 55), 0.5)], 0.14), 0.5)
    # Inicio de día: arpegio ascendente C-E-G-C.
    notes = [523.25, 659.25, 783.99, 1046.5]
    save("day_start.wav", mix([(i * 0.075, marimba(f, 0.5, 9), 0.7 + 0.1 * i)
                               for i, f in enumerate(notes)], 0.75), 0.55)
    # Combo: pop + destello; el motor sube el tono según el tamaño del combo.
    save("combo.wav", mix([(0.0, pop(320.0, 760.0, 0.16, 20), 1.0),
                           (0.045, marimba(1046.5, 0.28, 15), 0.7),
                           (0.095, marimba(1567.98, 0.28, 17), 0.5)], 0.42), 0.6)


if __name__ == "__main__":
    main()
