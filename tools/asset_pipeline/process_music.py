#!/usr/bin/env python3
"""Pistas de música de ElevenLabs -> OGG Vorbis en bucle sin costura.

Uso: process_music.py <carpeta_raw con music_<id>.mp3> <carpeta_salida/music>

Bucle: se mezcla el final de la pista con su principio (fundido de potencia
constante) y la pista resultante empieza donde continuaría el final, de modo
que al volver al inicio no hay salto. Se nivela a LOUDNESS LUFS con un techo de
pico de -1,5 dBFS. Requiere ffmpeg (FFMPEG o imageio-ffmpeg), numpy y pyloudnorm.
"""
import os, subprocess, sys
import numpy as np
import pyloudnorm as pn

SR = 44100
LOOP_FADE = 3.0
LOUDNESS = -19.0
CEILING = 10 ** (-1.5 / 20.0)
TRACKS = ["menu_music", "game_music", "bonus_music", "market_music"]
# Ambientes: bucles cortos, más bajos que la música (-30 LUFS), fundido de 1,5 s.
AMBIENTS = ["ambient_menu", "ambient_game"]
AMBIENT_LOUDNESS = -30.0


def ffmpeg() -> str:
    if os.environ.get("FFMPEG"):
        return os.environ["FFMPEG"]
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def decode(path: str) -> np.ndarray:
    raw = subprocess.run([ffmpeg(), "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


def make_loop(x: np.ndarray, fade: float = LOOP_FADE) -> np.ndarray:
    n = int(fade * SR)
    head, body, tail = x[:n], x[n:-n], x[-n:]
    t = np.linspace(0, np.pi / 2, n)[:, None]
    blend = tail * np.cos(t) + head * np.sin(t)
    return np.concatenate([blend, body])


def level(x: np.ndarray, target: float = LOUDNESS) -> np.ndarray:
    loudness = pn.Meter(SR).integrated_loudness(x)
    x = x * 10 ** ((target - loudness) / 20.0)
    peak = float(np.max(np.abs(x)))
    return x * min(1.0, CEILING / peak)


def encode(x: np.ndarray, path: str) -> None:
    pcm = x.astype("<f4").tobytes()
    subprocess.run([ffmpeg(), "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "5", path], input=pcm, check=True)


def main(raw_dir: str, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    ambient_dir = os.path.join(os.path.dirname(out_dir.rstrip("/")), "ambient")
    os.makedirs(ambient_dir, exist_ok=True)
    for name in AMBIENTS:
        source = os.path.join(raw_dir, "amb_%s.mp3" % name)
        if os.path.exists(source):
            x = level(make_loop(decode(source), 1.5), AMBIENT_LOUDNESS)
            encode(x, os.path.join(ambient_dir, name + ".ogg"))
            print("%-14s %.1fs" % (name, len(x) / SR))
    for name in TRACKS:
        source = os.path.join(raw_dir, "music_%s.mp3" % name.replace("_music", ""))
        if not os.path.exists(source):
            print("SIN GENERAR:", name)
            continue
        x = level(make_loop(decode(source)))
        encode(x, os.path.join(out_dir, name + ".ogg"))
        print("%-14s %.1fs  %.1f LUFS" % (name, len(x) / SR, pn.Meter(SR).integrated_loudness(x)))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
