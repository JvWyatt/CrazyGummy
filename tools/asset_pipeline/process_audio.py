#!/usr/bin/env python3
"""Convierte las tomas de ElevenLabs en los efectos finales del juego.

Uso: process_audio.py <carpeta_raw> <assets/audio>
  <carpeta_raw> contiene <evento>__<id_generación>.mp3 (todas las tomas generadas, ver audio_spec.GEN).

Para cada efecto:
  1. descarta tomas defectuosas (recortes, silencio, colas desproporcionadas);
  2. elige `variantes` tomas con identidad sonora parecida (centroides espectrales cercanos);
  3. recorta silencios, quita graves inaudibles y aplica un paso bajo suave (sin apagar el sonido);
  4. iguala el RMS de la parte activa al objetivo de la receta;
  5. limita suavemente los picos (techo -1,5 dBFS) y aplica fundidos cortos para evitar clics.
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


def trim(x: np.ndarray, head_db: float = -42.0, tail_db: float = -48.0) -> np.ndarray:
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
    n_in = min(len(x) // 4, int(0.003 * SR))   # entrada de 3 ms: conserva el ataque sin chasquido
    n_out = min(len(x) // 2, int(out_ms / 1000 * SR))
    if n_in:
        x[:n_in] *= np.linspace(0, 1, n_in)
    if n_out:
        x[-n_out:] *= np.linspace(1, 0, n_out) ** 1.5
    return x


def finish(x: np.ndarray, rms_db: float, lp: float, max_len: float, hp: float = 40.0) -> np.ndarray:
    x = trim(x)
    x = highpass(x, hp)
    x = lowpass(x, lp)
    x = trim(x, -46.0, -52.0)
    x = x[: int(max_len * SR)]
    gain = 10 ** (rms_db / 20) / active_rms(x)
    x = soft_limit(x * gain)
    return fade(x, 12 if len(x) < 0.5 * SR else min(160.0, 1000.0 * len(x) / SR * 0.12))


def metrics(x: np.ndarray) -> dict:
    spectrum = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2
    freq = np.fft.rfftfreq(len(x), 1 / SR)
    total = spectrum.sum() + 1e-12
    return {"dur": round(len(x) / SR, 2), "rms": round(db(active_rms(x)), 1), "peak": round(db(np.max(np.abs(x))), 1),
            "centroid": int((spectrum * freq).sum() / total), "hf4k": round(100 * spectrum[freq > 4000].sum() / total, 1)}


def usable(x: np.ndarray, max_len: float) -> bool:
    t = trim(x)
    # Se descartan tomas casi mudas o con una cola desproporcionada (los mp3 pueden pasar de 1,0 sin recortar).
    return len(t) > 0.05 * SR and 0.02 < np.max(np.abs(x)) < 1.6 and len(t) / SR < max_len * 3.0 + 0.5


def centroid(x: np.ndarray) -> float:
    return metrics(trim(x))["centroid"]


def choose(takes: list[np.ndarray], count: int, max_len: float, window: tuple = None) -> list[np.ndarray]:
    """Elige `count` tomas con identidad parecida: la combinación con menor dispersión de centroides
    (en octavas), penalizando las tomas fuera de la ventana de brillo esperada (`window` en Hz)."""
    from itertools import combinations
    good = [t for t in takes if usable(t, max_len)] or takes
    centroids = [max(40.0, float(centroid(t))) for t in good]

    def outside(c: float) -> float:
        if window is None:
            return 0.0
        if c < window[0]:
            return float(np.log2(window[0] / c))
        if c > window[1]:
            return float(np.log2(c / window[1]))
        return 0.0

    best, best_score = None, 1e9
    for combo in combinations(range(len(good)), min(count, len(good))):
        logs = [np.log2(centroids[i]) for i in combo]
        score = (max(logs) - min(logs)) + 2.0 * sum(outside(centroids[i]) for i in combo)
        if score < best_score:
            best, best_score = combo, score
    # La primera toma (principal) es la más cercana a la ventana esperada.
    ordered = sorted(best, key=lambda i: outside(centroids[i]))
    return [good[i] for i in ordered]


def load_takes(raw: str, key: str) -> list[np.ndarray]:
    return [decode(p) for p in sorted(glob.glob(os.path.join(raw, "%s__*.mp3" % key)))]


def variant_name(event: str, index: int) -> str:
    return event if index == 0 else "%s_%d" % (event, index + 1)


def main(raw: str, out_root: str) -> None:
    report: dict = {}
    for event, (prompt, _asked, max_len, variants, rms, lp, folder) in spec.GEN.items():
        takes = load_takes(raw, event)
        if not takes:
            raise SystemExit("faltan tomas de %s en %s" % (event, raw))
        # Se elige sobre las tomas ya procesadas: es lo que realmente se oirá en el juego.
        finished = [finish(t, rms, lp, max_len) for t in takes]
        for i, x in enumerate(choose(finished, variants, max_len, spec.CENTROID.get(event))):
            path = os.path.join(out_root, folder, variant_name(event, i) + ".wav")
            os.makedirs(os.path.dirname(path), exist_ok=True)
            sf.write(path, x.astype(np.float32), SR, subtype="PCM_16")
            report[os.path.join(folder, variant_name(event, i) + ".wav")] = metrics(x)
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "audio_report.json"), "w") as handle:
        json.dump(report, handle, indent=1, sort_keys=True)
    print("%d archivos procesados" % len(report))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
