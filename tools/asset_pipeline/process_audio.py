#!/usr/bin/env python3
"""Convierte las tomas de ElevenLabs en los efectos finales del juego (cozy ASMR).

Uso: process_audio.py <carpeta_raw> <assets/audio>
  <carpeta_raw> contiene <clave>_<n>.mp3 (una por toma generada, ver audio_spec.GEN).

Para cada efecto:
  1. elige las mejores tomas por análisis (las más cálidas: centroide y energía en agudos bajos,
     sin recortes ni colas anormales);
  2. recorta silencios, quita graves inaudibles (<35 Hz) y aplica un paso bajo para la calidez;
  3. iguala el nivel RMS de la parte activa al objetivo de la receta;
  4. limita suavemente los picos (techo -1.5 dBFS) y aplica fundidos para evitar clics.
También reajusta los eventos KEEP (conservados) y borra las variantes sobrantes.
Escribe PCM 16 bits mono 44,1 kHz y un resumen (audio_report.json) con el análisis de cada archivo.
Requiere ffmpeg (imageio-ffmpeg), numpy, scipy y soundfile.
"""
import glob, json, os, subprocess, sys

import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import audio_spec as spec

SR = 44100
CEILING = 0.84  # -1.5 dBFS


def ffmpeg() -> str:
    if os.environ.get("FFMPEG"):
        return os.environ["FFMPEG"]
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def decode(path: str) -> np.ndarray:
    raw = subprocess.run([ffmpeg(), "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def db(x: float) -> float:
    return 20.0 * np.log10(max(x, 1e-9))


def trim(x: np.ndarray, head_db: float = -45.0, tail_db: float = -52.0) -> np.ndarray:
    peak = np.max(np.abs(x))
    if peak < 1e-6:
        return x
    env = np.abs(x) / peak
    idx = np.nonzero(env > 10 ** (head_db / 20))[0]
    start = max(0, idx[0] - int(0.002 * SR))
    idx = np.nonzero(env > 10 ** (tail_db / 20))[0]
    return x[start: idx[-1] + 1]


def active_rms(x: np.ndarray) -> float:
    """RMS de los tramos por encima de -40 dB del pico: no penaliza los silencios internos."""
    peak = np.max(np.abs(x)) + 1e-12
    mask = np.abs(x) > peak * 10 ** (-40 / 20)
    return float(np.sqrt(np.mean(x[mask] ** 2))) if mask.any() else 1e-9


def lowpass(x: np.ndarray, hz: float) -> np.ndarray:
    return sosfilt(butter(4, hz, "low", fs=SR, output="sos"), x)


def highpass(x: np.ndarray, hz: float) -> np.ndarray:
    return sosfilt(butter(2, hz, "high", fs=SR, output="sos"), x)


def soft_limit(x: np.ndarray) -> np.ndarray:
    knee = CEILING * 0.6
    mag = np.abs(x)
    over = mag > knee
    out = x.copy()
    out[over] = np.sign(x[over]) * (knee + (CEILING - knee) * np.tanh((mag[over] - knee) / (CEILING - knee)))
    return out


def fade(x: np.ndarray, out_ms: float) -> np.ndarray:
    n_in = min(len(x) // 4, int(0.003 * SR))
    n_out = min(len(x) // 2, int(out_ms / 1000 * SR))
    if n_in:
        x[:n_in] *= np.linspace(0, 1, n_in)
    if n_out:
        x[-n_out:] *= np.linspace(1, 0, n_out) ** 1.5
    return x


def level_boost(max_len: float) -> float:
    """Las tomas cortas y frecuentes se miden en ventanas muy breves: se compensa para que se oigan
    a un nivel parecido al de la música y el ambiente (ver AUDIO_DESIGN_REPORT.md, «Volúmenes»)."""
    return 7.0 if max_len <= 0.6 else 5.0 if max_len <= 1.0 else 3.0


def finish(x: np.ndarray, rms_db: float, lp: float, max_len: float, hp: float = 35.0, boost: bool = False) -> np.ndarray:
    if boost:
        rms_db += level_boost(max_len)
    x = trim(x)
    x = highpass(x, hp)
    x = lowpass(x, lp)
    x = trim(x, -48.0, -55.0)
    x = x[: int(max_len * SR)]
    gain = 10 ** (rms_db / 20) / active_rms(x)
    x = soft_limit(x * gain)
    return fade(x, 14 if len(x) < 0.5 * SR else min(120.0, 1000.0 * len(x) / SR * 0.15))


def metrics(x: np.ndarray) -> dict:
    spectrum = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    freq = np.fft.rfftfreq(len(x), 1 / SR)
    total = spectrum.sum() + 1e-12
    return {"dur": round(len(x) / SR, 2), "rms": round(db(active_rms(x)), 1), "peak": round(db(np.max(np.abs(x))), 1),
            "centroid": int((spectrum * freq).sum() / total), "hf4k": round(100 * spectrum[freq > 4000].sum() / total, 1)}


def warmth_score(x: np.ndarray, target_len: float) -> float:
    """Menor es mejor: premia graves/medios, castiga agudos, recortes y colas largas."""
    m = metrics(trim(x))
    score = m["centroid"] / 1000.0 + m["hf4k"] / 8.0
    if m["peak"] > -0.3:
        score += 2.0
    if m["dur"] > target_len * 1.8:
        score += 1.5
    if m["dur"] < 0.08:
        score += 3.0
    return score


def load_takes(raw: str, key: str) -> list[np.ndarray]:
    return [decode(p) for p in sorted(glob.glob(os.path.join(raw, "%s_*.mp3" % key)))]


def slow(x: np.ndarray, factor: float) -> np.ndarray:
    """Reproduce la toma más lenta (más grave): factor 0.5 = una octava abajo."""
    from scipy.signal import resample_poly
    from fractions import Fraction
    ratio = Fraction(1 / factor).limit_denominator(8)
    return resample_poly(x, ratio.numerator, ratio.denominator)


def best_takes(raw: str, key: str, count: int, target_len: float) -> list[np.ndarray]:
    takes = load_takes(raw, key)
    if not takes:
        raise SystemExit("faltan tomas de %s en %s" % (key, raw))
    takes.sort(key=lambda t: warmth_score(t, target_len))
    return takes[:count]


def write(out_root: str, folder: str, name: str, x: np.ndarray, report: dict) -> None:
    path = os.path.join(out_root, folder, name + ".wav")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sf.write(path, x.astype(np.float32), SR, subtype="PCM_16")
    report[os.path.join(folder, name + ".wav")] = metrics(x)


def variant_name(event: str, index: int) -> str:
    return event if index == 0 else "%s_%d" % (event, index + 1)


def clean_extra(out_root: str, folder: str, event: str, keep: int) -> None:
    for n in range(keep + 1, 6):
        for ext in (".wav", ".wav.import"):
            path = os.path.join(out_root, folder, "%s_%d%s" % (event, n, ext))
            if os.path.exists(path):
                os.remove(path)


def mix(layers: list[tuple[np.ndarray, float, float]]) -> np.ndarray:
    length = max(int(d * SR) + len(x) for x, d, _ in layers)
    out = np.zeros(length)
    for x, delay, gain in layers:
        x = trim(x)
        x = x / (np.max(np.abs(x)) + 1e-9)
        start = int(delay * SR)
        out[start: start + len(x)] += x * 10 ** (gain / 20)
    return out


def main(raw: str, out_root: str) -> None:
    report: dict = {}
    for event, (folder, keys, variants, rms, lp, max_len) in spec.FINAL.items():
        target = spec.GEN[keys[0]][1]
        for i, take in enumerate(best_takes(raw, keys[0], variants, target)):
            if event in spec.SLOW:
                take = slow(take, spec.SLOW[event])
            write(out_root, folder, variant_name(event, i), finish(take, rms, lp, max_len, boost=True), report)
        clean_extra(out_root, folder, event, variants)
    for event, (folder, rms, lp, layers, max_len, variants) in spec.LAYERED.items():
        firsts = best_takes(raw, layers[0][0], variants, spec.GEN[layers[0][0]][1])
        rest = [(best_takes(raw, k, 1, spec.GEN[k][1])[0], d, g) for k, d, g in layers[1:]]
        for i, first in enumerate(firsts):
            mixed = mix([(first, layers[0][1], layers[0][2])] + rest)
            write(out_root, folder, variant_name(event, i), finish(mixed, rms, lp, max_len), report)
        clean_extra(out_root, folder, event, variants)
    for event, (rms, lp, max_len) in spec.KEEP.items():
        for path in glob.glob(os.path.join(out_root, "*", event + "*.wav")):
            stem = os.path.basename(path)[:-4]
            if stem != event and not stem[len(event):].lstrip("_").isdigit():
                continue
            data, sr = sf.read(path)
            if data.ndim > 1:
                data = data.mean(1)
            if sr != SR:
                raise SystemExit("frecuencia inesperada en " + path)
            folder = os.path.basename(os.path.dirname(path))
            write(out_root, folder, stem, finish(data.astype(np.float64), rms, lp, max_len, 30.0), report)
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio_report.json"), "w") as handle:
        json.dump(report, handle, indent=1, sort_keys=True)
    print("%d archivos procesados" % len(report))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
