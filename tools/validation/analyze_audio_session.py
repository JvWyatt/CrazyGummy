#!/usr/bin/env python3
"""Mide la mezcla de una sesión grabada con record_audio_session.gd.

Uso: analyze_audio_session.py <mix.avi> <session_log.txt>
Imprime, para cada evento, su pico y su RMS (en la ventana en que suena) y la diferencia en dB
frente al lecho de música + ambiente de su sección. Sirve para comprobar que ningún sonido
tape la música ni sea molesto. Requiere ffmpeg (imageio-ffmpeg), numpy y soundfile.
"""
import subprocess, sys
import numpy as np
import soundfile as sf


def ffmpeg() -> str:
    import imageio_ffmpeg
    return imageio_ffmpeg.get_ffmpeg_exe()


def main(avi: str, log: str) -> None:
    subprocess.run([ffmpeg(), "-v", "error", "-y", "-i", avi, "-vn", "-ac", "1", "-ar", "44100", "/tmp/mix_analysis.wav"], check=True)
    data, sr = sf.read("/tmp/mix_analysis.wav")
    events = [(float(a), b) for a, b in (line.split(" ", 1) for line in open(log).read().splitlines() if line.strip())]

    def rms_db(a: float, b: float) -> float:
        seg = data[int(a * sr): int(b * sr)]
        return 20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9) if len(seg) else -99.0

    bed = {}
    for i, (t, name) in enumerate(events):
        if name.startswith("bed_"):
            end = events[i + 1][0] if i + 1 < len(events) else t + 5
            bed[name] = rms_db(t + 3.0, min(end, t + 5.0)) if name == "bed_menu" else rms_db(t + 2.5, t + 5.5)
    print("Lecho  menú: %.1f dB RMS   partida: %.1f dB RMS" % (bed.get("bed_menu", -99), bed.get("bed_game", -99)))
    print("%-18s %7s %7s %9s  %s" % ("evento", "pico", "rms", "vs lecho", "(medias de las tomas aisladas; rango entre variantes)"))
    section = "bed_menu"
    rows: dict[str, list[tuple[float, float]]] = {}
    isolated = False
    for i, (t, name) in enumerate(events):
        if name.startswith("bed_"):
            section = name
            continue
        if name == "calib":
            isolated = True
            continue
        if name == "calib_end":
            isolated = False
            continue
        if name == "end":
            break
        nxt = events[i + 1][0] if i + 1 < len(events) else t + 1
        if not isolated and name in ("block_launch", "stroke", "gummy_hit", "gummy_break", "coin_reward") :
            continue  # las ráfagas se miden en la calibración
        seg = data[int(t * sr): int(min(nxt, t + 1.0) * sr)]
        k = int(np.argmax(np.abs(seg)))
        core = seg[max(0, k - int(0.04 * sr)): k + int(0.12 * sr)]
        rms = 20 * np.log10(np.sqrt(np.mean(core ** 2)) + 1e-9)
        peak = 20 * np.log10(np.max(np.abs(seg)) + 1e-9)
        rows.setdefault(name, []).append((peak, rms - bed[section]))
    for name, vals in rows.items():
        peaks = [v[0] for v in vals]
        diffs = [v[1] for v in vals]
        rng = "" if len(vals) < 2 else "  [%+.1f a %+.1f]" % (min(diffs), max(diffs))
        print("%-18s %6.1f %7s %+8.1f%s" % (name, max(peaks), "", float(np.mean(diffs)), rng))
    print("Pico máximo de toda la sesión: %.1f dBFS" % (20 * np.log10(np.max(np.abs(data)) + 1e-9)))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
