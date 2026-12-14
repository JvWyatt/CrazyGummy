#!/usr/bin/env python3
"""Pistas de música de ElevenLabs -> OGG Vorbis en bucle sin costura.

Uso: process_music.py <carpeta_raw con music_<id>__<generación>.mp3> <carpeta_salida/music>

Para cada pista (audio_spec.MUSIC):
  1. estima el tempo de cada toma y elige la más cercana al BPM pedido;
  2. recorta a un número entero de compases (~80 s) para que el bucle caiga en el tiempo;
  3. mezcla el final con el principio (fundido de potencia constante) para que al repetir no haya salto;
  4. nivela a LOUDNESS LUFS con techo de pico de -1,5 dBFS y codifica a OGG Vorbis.
Requiere ffmpeg (FFMPEG o imageio-ffmpeg), numpy, scipy y pyloudnorm.
"""
import glob, json, os, subprocess, sys
import numpy as np
import pyloudnorm as pn

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audio_spec as spec

SR = 44100
LOOP_FADE = 2.0
LOUDNESS = -19.0
CEILING = 10 ** (-1.5 / 20.0)
TARGET_SECONDS = 80.0


def ffmpeg() -> str:
    if os.environ.get("FFMPEG"):
        return os.environ["FFMPEG"]
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def decode(path: str) -> np.ndarray:
    raw = subprocess.run([ffmpeg(), "-v", "error", "-i", path, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()


def estimate_bpm(x: np.ndarray) -> float:
    """Tempo por autocorrelación del flujo espectral (60–140 BPM)."""
    mono = x.mean(1)[: SR * 60]
    hop, win = 512, 1024
    frames = np.lib.stride_tricks.sliding_window_view(mono, win)[::hop] * np.hanning(win)
    spectrum = np.abs(np.fft.rfft(frames, axis=1))
    flux = np.maximum(0.0, np.diff(spectrum, axis=0)).sum(1)
    flux -= flux.mean()
    corr = np.correlate(flux, flux, "full")[len(flux) - 1:]
    fps = SR / hop
    lags = np.arange(int(fps * 60 / 140), int(fps * 60 / 60))
    best = lags[np.argmax(corr[lags])]
    bpm = 60.0 * fps / best
    return float(bpm)


def fold_bpm(bpm: float, target: float) -> float:
    """Resuelve la ambigüedad de doble/medio tempo acercando la estimación al BPM pedido."""
    options = [bpm * f for f in (0.5, 1.0, 2.0)]
    return min(options, key=lambda b: abs(b - target))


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
                    "-c:a", "libvorbis", "-q:a", "4", path], input=pcm, check=True)


def main(raw_dir: str, out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)
    report = {}
    for name, (_prompt, _dur, target_bpm) in spec.MUSIC.items():
        takes = sorted(glob.glob(os.path.join(raw_dir, "music_%s__*.mp3" % name)))
        if not takes:
            print("SIN GENERAR:", name)
            continue
        scored = []
        for path in takes:
            x = decode(path)
            bpm = fold_bpm(estimate_bpm(x), target_bpm)
            scored.append((abs(bpm - target_bpm), bpm, path, x))
        scored.sort(key=lambda item: item[0])
        _gap, bpm, path, x = scored[0]
        bar = 4 * 60.0 / bpm
        bars = max(8, int(round(TARGET_SECONDS / bar)))
        length = min(len(x), int(bars * bar * SR))
        x = level(make_loop(x[:length]))
        encode(x, os.path.join(out_dir, name + ".ogg"))
        report[name] = {"bpm": round(bpm, 1), "target_bpm": target_bpm, "bars": bars, "seconds": round(len(x) / SR, 1),
                        "lufs": round(pn.Meter(SR).integrated_loudness(x), 1), "source": os.path.basename(path)}
        print("%-14s %5.1f bpm (pedido %d) %2d compases %.1fs %.1f LUFS" % (name, bpm, target_bpm, bars, len(x) / SR, report[name]["lufs"]))
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "music_report.json"), "w") as handle:
        json.dump(report, handle, indent=1, sort_keys=True)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
