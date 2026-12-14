#!/usr/bin/env python3
"""Música de Crazy Gummy: composiciones escritas a mano y renderizadas con un sintetizador propio.

Uso: compose_music.py <carpeta_salida> [id ...]      p. ej.  compose_music.py assets/audio/music
Requiere numpy, scipy y soundfile (con soporte OGG Vorbis).

IDENTIDAD MUSICAL
  Paleta de la confitería: marimba, glockenspiel, caja de música, piano eléctrico suave, bajo pulsado,
  pads cálidos, madera y shaker, pops de burbuja. Es la misma familia tímbrica que los efectos
  (marimba/celesta/kalimba, burbujas, madera), de modo que música y SFX conviven sin pelearse.
  - Menús: lentos, armonía de séptimas, sin batería marcada, mucha reverberación.
  - Partida: «arcade dulce». Ritmo constante y saltarín (bajo sincopado, kick suave, palmada, shaker),
    melodías pegadizas en registro medio y un toque de onda cuadrada suavizada. Dejan espacio a los efectos.
  - Bonus: la más festiva y rápida. Mercado: ligera y juguetona.

FORMA
  Cada tema tiene dos frases de 8 compases (A y B) con su armonía y melodía ESCRITAS abajo. Una «forma»
  las ordena en secciones (intro, A, A con doble de glockenspiel, B, puente, B final) variando las capas:
  la partida crece y respira en lugar de repetir lo mismo.

NOTACIÓN
  Melodía: compases separados por «|»; cada nota «grado[+-]*:duración» con duración en semicorcheas
  (16 por compás) y «r:n» para silencios; «b»/«#» delante del grado altera medio tono. El grado 1 es la
  tónica en `lead_base` (nota MIDI); «+» sube una octava y «-» la baja.
  Acordes: «grado:calidad» (maj, min, maj7, min7, dom7, six, sus4, min9, add9), uno por compás; con
  «a,b» se reparten medio compás cada uno.

El resultado es determinista (semillas fijas), con un número entero de compases y colas envueltas al
inicio, de modo que el bucle no tiene salto. El nivel se iguala a −20,5 dB RMS.
"""
import re
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

SR = 44100
SCALES = {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10]}
CHORDS = {
    "maj": [0, 4, 7], "min": [0, 3, 7], "maj7": [0, 4, 7, 11], "min7": [0, 3, 7, 10],
    "dom7": [0, 4, 7, 10], "six": [0, 4, 7, 9], "sus4": [0, 5, 7], "min9": [0, 3, 7, 10, 14],
    "add9": [0, 4, 7, 14],
}
TARGET_RMS_DB = -20.5
PEAK_CEILING = 10 ** (-3.0 / 20)


def hz(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


# --------------------------------------------------------------------------------------------
# Notación
# --------------------------------------------------------------------------------------------
NOTE = re.compile(r"^([b#]?)([1-7])([+-]*):(\d+)$")


def parse_melody(text, scale, base):
    """-> lista de compases; cada compás: [(paso16, duración16, midi|None)]."""
    bars = []
    for bar_text in text.split("|"):
        pos, bar = 0, []
        for token in bar_text.split():
            if token.startswith("r:"):
                length = int(token[2:])
                pos += length
                continue
            match = NOTE.match(token)
            if not match:
                raise ValueError("Nota no válida: %r" % token)
            acc, degree, octaves, length = match.groups()
            midi = base + scale[int(degree) - 1] + {"b": -1, "#": 1, "": 0}[acc]
            midi += 12 * (octaves.count("+") - octaves.count("-"))
            bar.append((pos, int(length), midi))
            pos += int(length)
        if pos != 16:
            raise ValueError("El compás %r suma %d pasos, no 16" % (bar_text.strip(), pos))
        bars.append(bar)
    return bars


def parse_chords(text, scale, base):
    """-> lista de compases; cada compás: [(paso inicio, raíz_pc, intervalos)]."""
    bars = []
    for bar_text in text.split():
        parts = bar_text.split(",")
        bar = []
        for index, part in enumerate(parts):
            degree, quality = part.split(":")
            root_pc = (base + scale[int(degree) - 1]) % 12
            bar.append((index * 16 // len(parts), root_pc, CHORDS[quality]))
        bars.append(bar)
    return bars


# --------------------------------------------------------------------------------------------
# Búfer circular y utilidades
# --------------------------------------------------------------------------------------------
class Bus:
    def __init__(self, samples):
        self.n = samples
        self.data = np.zeros((samples, 2))

    def add(self, sig, start, pan=0.0, gain=1.0):
        start %= self.n
        left = np.cos((pan + 1) * np.pi / 4) * gain
        right = np.sin((pan + 1) * np.pi / 4) * gain
        pos = 0
        while pos < len(sig):
            take = min(len(sig) - pos, self.n - start)
            chunk = sig[pos:pos + take]
            self.data[start:start + take, 0] += chunk * left
            self.data[start:start + take, 1] += chunk * right
            pos += take
            start = 0


def lowpass1(sig, cutoff):
    a = 1 - np.exp(-2 * np.pi * cutoff / SR)
    return lfilter([a], [1, -(1 - a)], sig)


def fade_out(sig, seconds):
    n = min(len(sig), int(seconds * SR))
    if n > 0:
        sig = sig.copy()
        sig[-n:] *= np.linspace(1, 0, n)
    return sig


# --------------------------------------------------------------------------------------------
# Instrumentos
# --------------------------------------------------------------------------------------------
def marimba(f, dur):
    n = int((dur + 0.25) * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * f * t) * np.exp(-t * 6.5)
           + 0.38 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 24)
           + 0.12 * np.sin(2 * np.pi * f * 9.2 * t) * np.exp(-t * 55))
    sig *= np.minimum(1, t / 0.002)
    return fade_out(sig[:int((dur + 0.18) * SR)], 0.08) * 0.8


def glock(f, dur, decay=3.2):
    n = int((dur + 0.6) * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * f * t) + 0.32 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 6)
           + 0.18 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 14)) * np.exp(-t * decay)
    return sig * np.minimum(1, t / 0.002) * 0.55


def musicbox(f, dur):
    n = int((dur + 0.7) * SR)
    t = np.arange(n) / SR
    sig = (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 3 * t) * np.exp(-t * 7)
           + 0.15 * np.sin(2 * np.pi * f * 5 * t) * np.exp(-t * 11)) * np.exp(-t * 2.6)
    return sig * np.minimum(1, t / 0.0015) * 0.55


def epiano(f, dur):
    n = int((dur + 0.5) * SR)
    t = np.arange(n) / SR
    index = 1.6 * np.exp(-t * 3.2) + 0.25
    mod = np.sin(2 * np.pi * f * t) * index
    sig = np.sin(2 * np.pi * f * t + mod) * np.exp(-t * 1.5)
    sig += 0.2 * np.sin(2 * np.pi * f * 4 * t) * np.exp(-t * 9)  # «tine» del Rhodes
    env = np.minimum(1, t / 0.004)
    release = int((dur + 0.15) * SR)
    return fade_out(sig[:release] * env[:release], 0.25) * 0.6


def softsquare(f, dur, vib=0.0035):
    n = int((dur + 0.05) * SR)
    t = np.arange(n) / SR
    ff = f * (1 + vib * np.sin(2 * np.pi * 5.2 * t) * np.minimum(1, t / 0.2))
    phase = np.cumsum(ff) / SR % 1.0
    sig = np.where(phase < 0.5, 1.0, -1.0) * 0.5
    sig = lowpass1(sig, 2600)
    env = np.minimum(1, t / 0.004) * (0.55 + 0.45 * np.exp(-t * 6))
    return fade_out(sig * env, 0.04) * 0.9


def pluckbass(f, dur):
    n = int((dur + 0.05) * SR)
    t = np.arange(n) / SR
    phase = np.cumsum(np.full(n, f)) / SR % 1.0
    tri = 2 * np.abs(2 * phase - 1) - 1
    sig = (0.75 * np.sin(2 * np.pi * f * t) + 0.35 * tri) * (0.35 + 0.65 * np.exp(-t * 7))
    sig *= np.minimum(1, t / 0.004)
    return fade_out(sig, 0.04) * 0.9


def pad(f, dur, attack=0.45, release=0.6):
    n = int((dur + release) * SR)
    t = np.arange(n) / SR
    sig = np.zeros(n)
    for det, ph in ((0.0, 0.0), (0.003, 1.7), (-0.003, 3.1)):
        for h in range(1, 6):
            sig += np.sin(2 * np.pi * f * h * (1 + det) * t + ph * h) / h ** 1.15
    env = np.minimum(1, t / attack)
    cut = int(dur * SR)
    env[cut:] *= np.linspace(1, 0, n - cut)
    return sig / 5 * env


def kick(depth=1.0):
    n = int(0.3 * SR)
    t = np.arange(n) / SR
    f = 46 + 110 * np.exp(-t * 32)
    sig = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 11)
    sig += 0.25 * np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 300)  # clic
    return sig * 0.95 * depth


def clap(rng):
    sig = np.zeros(int(0.2 * SR))
    for offset in (0.0, 0.011, 0.023):
        n = int(0.11 * SR)
        t = np.arange(n) / SR
        noise = np.diff(rng.standard_normal(n), prepend=0)
        start = int(offset * SR)
        sig[start:start + n] += noise * np.exp(-t * 38)
    return lowpass1(sig, 5500) * 0.22


def woodblock():
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 880 * t) + 0.5 * np.sin(2 * np.pi * 1320 * t)) * np.exp(-t * 55) * 0.3


def hat(rng, open_=False):
    n = int((0.16 if open_ else 0.05) * SR)
    t = np.arange(n) / SR
    noise = np.diff(rng.standard_normal(n), n=2, prepend=[0, 0])
    return lowpass1(noise, 9000) * np.exp(-t * (16 if open_ else 80)) * 0.3


def shaker(rng):
    n = int(0.08 * SR)
    t = np.arange(n) / SR
    noise = lowpass1(np.diff(rng.standard_normal(n), prepend=0), 7000)
    return noise * np.exp(-t * 48) * np.minimum(1, t / 0.01) * 0.2


def bubble(f0):
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    f = f0 * (1 + 1.6 * t / 0.09)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 38) * 0.35


def chime(f):
    return glock(f, 0.3, decay=5.0) * 0.5


# --------------------------------------------------------------------------------------------
# Renderizado
# --------------------------------------------------------------------------------------------
def voice(name, f, dur):
    return {"marimba": marimba, "glock": glock, "musicbox": musicbox, "epiano": epiano,
            "softsquare": softsquare, "pluck": pluckbass}[name](f, dur)


def reverb_ir(rng, seconds, tail_cut):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = rng.standard_normal((n, 2)) * np.exp(-t * (6.9 / seconds))[:, None]
    ir[: int(0.012 * SR)] *= np.linspace(0, 1, int(0.012 * SR))[:, None]
    ir[:, 0] = lowpass1(ir[:, 0], tail_cut)
    ir[:, 1] = lowpass1(ir[:, 1], tail_cut)
    return ir / np.sqrt(np.sum(ir ** 2, axis=0, keepdims=True)) * 0.9


def circular_reverb(bus_data, ir):
    out = np.zeros_like(bus_data)
    n = len(bus_data)
    for ch in (0, 1):
        full = fftconvolve(bus_data[:, ch], ir[:, ch])
        out[:, ch] = full[:n]
        tail = full[n:]
        out[: len(tail), ch] += tail  # la cola vuelve al inicio: bucle sin costura
    return out


def chord_notes(root_pc, intervals, low):
    """Notas del acorde con la raíz en la octava que empieza en `low` (MIDI)."""
    root = low + (root_pc - low) % 12
    return [root + i for i in intervals]


def render(spec):
    rng = np.random.default_rng(spec["seed"])
    scale = SCALES[spec["mode"]]
    base = spec["lead_base"]
    bpm = spec["bpm"]
    step = 60.0 / bpm / 4
    bar_len = 16 * step
    phrases = {}
    for key in ("A", "B"):
        phrases[key] = {
            "melody": parse_melody(spec["melody_" + key], scale, base),
            "chords": parse_chords(spec["chords_" + key], scale, base),
        }
        assert len(phrases[key]["melody"]) == 8 and len(phrases[key]["chords"]) == 8, key
    # Expande la forma en una lista de compases con sus capas.
    timeline = []
    for name, phrase, first, count, layers in spec["form"]:
        for k in range(count):
            timeline.append((name, phrase, first + k, set(layers.split())))
    bars = len(timeline)
    n = int(round(bars * bar_len * SR))
    buses = {k: Bus(n) for k in ("lead", "glock", "arp", "bass", "pad", "drums", "fx")}
    kicks = []
    ceiling = spec.get("lead_ceiling", 88)

    def at(bar, s16):
        return int(round((bar * 16 + s16) * step * SR))

    def fold(midi):
        while midi > ceiling:
            midi -= 12
        return midi

    for bar, (name, phrase, idx, layers) in enumerate(timeline):
        data = phrases[phrase]
        chord_bar = data["chords"][idx]
        melody_bar = data["melody"][idx]
        # Pad.
        if "pad" in layers:
            for (s16, root_pc, intervals) in chord_bar:
                length = (16 if len(chord_bar) == 1 else 8) * step
                for note in chord_notes(root_pc, intervals, 53)[:4]:
                    buses["pad"].add(pad(hz(note), length * 0.98), at(bar, s16),
                                     rng.uniform(-0.45, 0.45), spec.get("pad_gain", 0.4))
        # Bajo.
        if "bass" in layers:
            pattern = spec["bass_pattern"]
            for (s16, root_pc, intervals) in chord_bar:
                bass_root = 36 + (root_pc - 36) % 12
                half = 0 if len(chord_bar) == 1 else s16
                for (ps, off, ln) in pattern:
                    if len(chord_bar) > 1 and not (half <= ps < half + 8):
                        continue
                    buses["bass"].add(pluckbass(hz(bass_root + off), ln * step), at(bar, ps), 0.0, 0.85)
        # Arpegio.
        if "arp" in layers:
            hop = spec.get("arp_hop", 2)
            order = spec.get("arp_order", [0, 1, 2, 3, 2, 1, 2, 1])
            for (s16, root_pc, intervals) in chord_bar:
                tones = chord_notes(root_pc, intervals, 57)
                tones = tones + [tones[0] + 12, tones[1] + 12]
                span = 16 if len(chord_bar) == 1 else 8
                for k, ps in enumerate(range(s16, s16 + span, hop)):
                    note = tones[order[k % len(order)] % len(tones)] + 12 * spec.get("arp_octave", 0)
                    sig = voice(spec.get("arp_voice", "marimba"), hz(note), hop * step * 0.9)
                    buses["arp"].add(sig, at(bar, ps), -0.5 if k % 2 == 0 else 0.5, spec.get("arp_gain", 0.3))
        # Melodía.
        if "lead" in layers or "glock" in layers:
            for (ps, ln, midi) in melody_bar:
                midi = fold(midi + spec.get("lead_shift", 0))
                dur = ln * step
                if "lead" in layers:
                    for vname, vgain in spec["lead_voices"]:
                        buses["lead"].add(voice(vname, hz(midi), dur), at(bar, ps), 0.05, vgain)
                if "glock" in layers:
                    buses["glock"].add(glock(hz(fold(midi + 12)), dur), at(bar, ps), 0.25, spec.get("glock_gain", 0.3))
        # Percusión.
        if "drums" in layers:
            for ps in spec["kick"]:
                buses["drums"].add(kick(), at(bar, ps), 0.0, spec.get("kick_gain", 0.9))
                kicks.append(at(bar, ps))
            for ps in spec["clap"]:
                buses["drums"].add(clap(rng), at(bar, ps), 0.0, 0.8)
            for ps in range(0, 16, spec.get("hat_hop", 2)):
                accent = 1.0 if ps % 4 == 2 else 0.55
                buses["drums"].add(hat(rng), at(bar, ps), 0.3 if (ps // 2) % 2 else -0.3, accent)
            if "wood" in spec:
                for ps in spec["wood"]:
                    buses["drums"].add(woodblock(), at(bar, ps), 0.35, 0.6)
            # Pops de burbuja al final de cada frase de cuatro compases.
            if idx % 4 == 3:
                notes = [scale[int(rng.integers(len(scale)))] for _ in range(3)]
                for k, semis in enumerate(notes):
                    buses["fx"].add(bubble(hz(base + 12 + semis)), at(bar, 12 + k), rng.uniform(-0.5, 0.5), 0.9)
        if "shaker" in layers:
            for ps in range(0, 16, 2):
                buses["drums"].add(shaker(rng), at(bar, ps + 1 if spec.get("shaker_off") else ps),
                                   0.4 if (ps // 2) % 2 else -0.4, 0.7 if ps % 4 == 0 else 0.45)
        if "chime" in layers:
            for (s16, root_pc, intervals) in chord_bar[:1]:
                note = chord_notes(root_pc, intervals, 72)[int(rng.integers(len(intervals)))]
                buses["fx"].add(chime(hz(note + 12)), at(bar, 0), rng.uniform(-0.7, 0.7), 0.5)

    # Sidechain suave: el kick abre un hueco en pad, arpegio y bajo.
    if kicks and spec.get("sidechain", 0) > 0:
        duck = np.ones(n)
        length = int(0.22 * SR)
        shape = 1 - spec["sidechain"] * np.exp(-np.arange(length) / (0.07 * SR))
        for position in kicks:
            idx = (position + np.arange(length)) % n
            duck[idx] = np.minimum(duck[idx], shape)
        for key in ("pad", "arp", "bass"):
            buses[key].data *= duck[:, None]

    gains = spec["gains"]
    dry = np.zeros((n, 2))
    for key, bus in buses.items():
        dry += bus.data * gains.get(key, 1.0)
    # Reverberación de plato circular sobre melodía, glockenspiel, arpegio, pad y efectos.
    ir = reverb_ir(np.random.default_rng(spec["seed"] + 99), spec.get("reverb_time", 1.4), spec.get("reverb_cut", 5200))
    send = np.zeros((n, 2))
    for key, amount in spec["sends"].items():
        send += buses[key].data * gains.get(key, 1.0) * amount
    wet = circular_reverb(send, ir)
    # Eco ping-pong opcional (circular) para las campanillas de los menús.
    if spec.get("echo_steps"):
        delay = int(step * SR * spec["echo_steps"])
        echo = np.zeros_like(dry)
        source = (buses["lead"].data + buses["glock"].data) * spec.get("echo_gain", 0.25)
        for k in range(1, 5):
            shifted = np.roll(source, k * delay, axis=0)
            echo += (shifted[:, ::-1] if k % 2 else shifted) * (0.5 ** k)
        dry += echo
    return dry + wet


def master(audio, cutoff):
    audio = sosfilt(butter(2, 28, "highpass", fs=SR, output="sos"), audio, axis=0)
    audio = sosfilt(butter(2, cutoff, "lowpass", fs=SR, output="sos"), audio, axis=0)
    audio = np.tanh(audio * 1.1) / np.tanh(1.1)
    audio *= 10 ** (TARGET_RMS_DB / 20) / max(np.sqrt(np.mean(audio ** 2)), 1e-9)
    peak = np.abs(audio).max()
    if peak > PEAK_CEILING:
        audio *= PEAK_CEILING / peak
    return np.ascontiguousarray(audio, dtype=np.float32)


# --------------------------------------------------------------------------------------------
# Obras
# --------------------------------------------------------------------------------------------
GAME_FORM = [
    ("intro", "A", 0, 4, "arp bass pad drums_off"),
    ("A", "A", 0, 8, "lead arp bass drums shaker"),
    ("A2", "A", 0, 8, "lead glock arp bass drums shaker pad"),
    ("B", "B", 0, 8, "lead arp bass drums shaker pad"),
    ("puente", "B", 4, 4, "arp bass pad glock"),
    ("B2", "B", 0, 8, "lead glock arp bass drums shaker pad"),
]
MENU_FORM = [
    ("A", "A", 0, 8, "lead pad arp bass shaker"),
    ("B", "B", 0, 8, "lead glock pad arp bass shaker"),
    ("A2", "A", 0, 8, "lead pad arp bass chime"),
]

TRACKS = {
    # ---------------------------------------------------------------- MENÚ 1: «Mañana de azúcar»
    "menu_music": dict(
        seed=101, mode="major", lead_base=72, bpm=76, lead_ceiling=91,
        chords_A="1:maj7 3:min7 4:maj7 5:six 6:min7 3:min7 4:maj7 5:sus4",
        chords_B="4:maj7 5:six 3:min7 6:min7 4:maj7 1:maj7 2:min7 5:sus4",
        melody_A="3:4 5:4 1+:8 | 7:4 5:4 3:8 | 4:4 6:4 1+:6 6:2 | 5:4 2+:4 7:4 5:4 | "
                 "6:4 1+:4 3+:8 | 7:4 5:4 3:4 5:4 | 4:4 6:4 1+:4 6:4 | 5:6 5:2 2:4 r:4",
        melody_B="6:4 1+:4 3+:8 | 2+:6 1+:2 7:4 5:4 | 3+:4 2+:4 1+:4 7:4 | 6:8 r:4 1+:4 | "
                 "1+:4 3+:4 4+:4 3+:4 | 2+:4 1+:4 7:4 1+:4 | 2+:6 1+:2 6:4 4:4 | 5:8 7:4 2+:4",
        form=MENU_FORM, form_layers=None,
        lead_voices=[("musicbox", 0.9)], glock_gain=0.25,
        bass_pattern=[(0, 0, 14)], arp_voice="glock", arp_hop=2, arp_octave=0, arp_gain=0.25,
        arp_order=[0, 1, 2, 3, 4, 3, 2, 1], pad_gain=0.34,
        gains=dict(lead=0.8, glock=0.8, arp=0.7, bass=0.55, pad=0.8, drums=0.7, fx=0.7),
        sends=dict(lead=0.55, glock=0.7, arp=0.5, pad=0.4, fx=0.8),
        reverb_time=2.2, reverb_cut=4200, echo_steps=3, echo_gain=0.3,
        kick=[], clap=[], sidechain=0.0, hat_hop=2),
    # ------------------------------------------------------------ MENÚ 2: «Nube de algodón»
    "menu_music_2": dict(
        seed=202, mode="major", lead_base=65, bpm=68, lead_ceiling=91,
        chords_A="1:maj7 6:min7 2:min7 5:six 4:maj7 3:min7 2:min7 5:dom7",
        chords_B="4:maj7 5:dom7 3:min7 6:min7 2:min7 5:dom7 1:maj7 1:maj7",
        melody_A="3:4 5:4 1+:4 3+:4 | 1+:6 6:2 5:4 6:4 | 4:4 6:4 4+:8 | 5:6 3:2 5:4 7:4 | "
                 "4:4 6:4 1+:4 3+:4 | 5+:6 3+:2 1+:4 7:4 | 6:4 4:4 2:4 4:4 | 5:8 r:4 7:2 5:2",
        melody_B="6:4 1+:4 3+:4 4+:4 | 5+:6 4+:2 2+:4 7+:4 | 3+:8 1+:4 7:4 | 6:4 1+:4 6:4 5:4 | "
                 "4:4 6:4 2+:4 4+:4 | 5:4 7:4 2+:4 4+:4 | 3+:8 1+:4 5:4 | 1+:12 r:4",
        form=MENU_FORM, form_layers=None,
        lead_voices=[("epiano", 0.95)], glock_gain=0.22,
        bass_pattern=[(0, 0, 14)], arp_voice="epiano", arp_hop=4, arp_octave=0, arp_gain=0.2,
        arp_order=[0, 1, 2, 3], pad_gain=0.38,
        gains=dict(lead=0.8, glock=0.8, arp=0.6, bass=0.55, pad=0.9, drums=0.8, fx=0.7),
        sends=dict(lead=0.5, glock=0.7, arp=0.5, pad=0.4, fx=0.8),
        reverb_time=2.4, reverb_cut=3800, echo_steps=3, echo_gain=0.18,
        kick=[], clap=[], sidechain=0.0, hat_hop=2),
    # ---------------------------------------------------------- PARTIDA 1: «Fiebre de gominola»
    "game_music": dict(
        seed=301, mode="major", lead_base=67, bpm=128, lead_ceiling=88,
        chords_A="1:maj 5:maj 6:min 4:maj 1:maj 3:min 4:maj 5:maj",
        chords_B="6:min 4:maj 1:maj 5:maj 6:min 4:maj 2:min 5:maj",
        melody_A="5:2 1+:2 3+:2 1+:2 5+:4 3+:4 | 5+:4 2+:2 7:2 5:4 r:4 | 3+:2 5+:2 3+:2 1+:2 6:4 r:4 | "
                 "4+:4 6+:2 4+:2 1+:4 r:4 | 5:2 1+:2 3+:2 1+:2 5+:2 3+:2 1+:4 | "
                 "7+:4 5+:2 3+:2 7:4 r:4 | 4+:2 6+:2 4+:2 1+:2 4+:8 | 2+:4 5+:4 7+:4 r:4",
        melody_B="6+:4 3+:2 6+:2 7+:4 6+:4 | 4+:4 1+:2 4+:2 6+:4 4+:4 | 5+:4 3+:4 1+:4 5:4 | "
                 "2+:4 7:2 2+:2 5+:4 r:4 | 6+:2 7+:2 6+:2 3+:2 6+:4 3+:4 | 4+:2 6+:2 4+:2 1+:2 6:4 4:4 | "
                 "2+:4 4+:4 6+:4 4+:4 | 5+:8 3+:2 2+:2 r:4",
        form=GAME_FORM,
        lead_voices=[("marimba", 0.75), ("softsquare", 0.22)], glock_gain=0.28,
        bass_pattern=[(0, 0, 3), (3, 0, 1), (6, 12, 2), (8, 0, 3), (11, 7, 1), (14, 12, 2)],
        arp_voice="marimba", arp_hop=2, arp_octave=0, arp_gain=0.2,
        arp_order=[0, 2, 1, 3, 2, 4, 1, 3], pad_gain=0.3,
        kick=[0, 6, 10], clap=[4, 12], hat_hop=2, kick_gain=0.85, sidechain=0.32,
        gains=dict(lead=0.95, glock=0.8, arp=0.7, bass=0.9, pad=0.7, drums=0.85, fx=0.7),
        sends=dict(lead=0.18, glock=0.4, arp=0.1, pad=0.2, drums=0.05, fx=0.5),
        reverb_time=0.9, reverb_cut=5500),
    # -------------------------------------------------------------- PARTIDA 2: «Turno de noche»
    "game_music_2": dict(
        seed=302, mode="minor", lead_base=62, bpm=138, lead_ceiling=88,
        chords_A="1:min 6:maj 3:maj 7:maj 1:min 4:min 6:maj 5:dom7",
        chords_B="6:maj 7:maj 1:min 1:min 6:maj 7:maj 5:dom7 5:dom7",
        melody_A="5:2 1+:2 3+:2 5+:2 3+:4 1+:4 | 6:2 1+:2 3+:2 1+:2 6+:4 3+:4 | 3+:4 5+:2 7+:2 5+:4 3+:4 | "
                 "7+:4 5+:2 2+:2 7:4 r:4 | 5:2 1+:2 3+:2 5+:2 6+:4 5+:4 | 4+:4 6+:2 4+:2 1+:4 r:4 | "
                 "6+:4 3+:2 1+:2 6:4 r:4 | 5+:4 2+:2 5+:2 4+:2 2+:2 5:4",
        melody_B="1++:4 6+:4 3+:4 6+:4 | 7+:4 5+:2 7+:2 2++:4 7+:4 | 1++:4 5+:2 1++:2 3++:4 1++:4 | "
                 "5+:4 3+:4 1+:8 | 6+:2 1++:2 3++:2 1++:2 6+:4 3+:4 | 7+:2 2++:2 4++:2 2++:2 7+:4 5+:4 | "
                 "5+:4 2++:2 4++:2 2++:4 5+:4 | 5+:8 4+:4 2+:4",
        form=GAME_FORM,
        lead_voices=[("marimba", 0.7), ("softsquare", 0.28)], glock_gain=0.26,
        bass_pattern=[(0, 0, 2), (2, 12, 1), (4, 0, 2), (6, 0, 1), (8, 0, 2), (10, 12, 1), (12, 7, 2), (14, 5, 2)],
        arp_voice="pluck", arp_hop=2, arp_octave=1, arp_gain=0.2,
        arp_order=[0, 1, 2, 1, 3, 2, 1, 2], pad_gain=0.3,
        kick=[0, 3, 8, 11], clap=[4, 12], hat_hop=2, kick_gain=0.85, sidechain=0.3,
        gains=dict(lead=0.95, glock=0.8, arp=0.6, bass=0.9, pad=0.7, drums=0.85, fx=0.7),
        sends=dict(lead=0.2, glock=0.4, arp=0.1, pad=0.2, drums=0.05, fx=0.5),
        reverb_time=0.9, reverb_cut=5000),
    # ---------------------------------------------------------- PARTIDA 3: «Caramelo exprés»
    "game_music_3": dict(
        seed=303, mode="major", lead_base=58, bpm=118, lead_ceiling=88,
        chords_A="1:maj7 4:maj7 3:min7 6:min7 2:min7 5:dom7 1:maj7 5:dom7",
        chords_B="4:maj7 5:dom7 3:min7 6:dom7 2:min7 5:dom7 1:maj7 1:maj7",
        melody_A="r:2 1+:2 3+:2 5+:2 7+:4 5+:2 3+:2 | 4+:2 6+:2 1++:4 6+:2 4+:2 1+:4 | "
                 "3+:4 5+:2 7+:2 2++:4 7+:4 | 6+:2 1++:2 3++:2 1++:2 6+:4 5+:4 | "
                 "2+:2 4+:2 6+:2 4+:2 2+:4 1+:4 | 5+:4 7+:2 2++:2 4++:4 2++:4 | "
                 "1++:2 3++:2 5++:4 3++:4 1++:4 | 5+:4 7+:2 5+:2 2+:4 r:4",
        melody_B="6+:4 4+:2 6+:2 1++:4 6+:4 | 5+:4 2+:2 5+:2 7+:4 2++:4 | 3+:2 5+:2 7+:2 5+:2 3+:4 2+:4 | "
                 "6+:4 3++:2 5++:2 3++:4 1++:4 | 2++:4 6+:2 2++:2 4++:4 2++:4 | 5++:4 4++:2 2++:2 7+:4 5+:4 | "
                 "1++:4 3++:4 5++:4 3++:4 | 1++:8 5+:4 3+:2 1+:2",
        form=GAME_FORM,
        lead_voices=[("marimba", 0.8), ("softsquare", 0.16)], glock_gain=0.3,
        bass_pattern=[(0, 0, 3), (4, 7, 2), (6, 0, 2), (8, 0, 2), (10, 7, 1), (12, 12, 2), (14, 7, 2)],
        arp_voice="epiano", arp_hop=4, arp_octave=0, arp_gain=0.22,
        arp_order=[0, 1, 2, 3], pad_gain=0.32,
        kick=[0, 5, 8, 13], clap=[4, 12], hat_hop=2, kick_gain=0.8, sidechain=0.28, wood=[7, 15],
        gains=dict(lead=0.95, glock=0.8, arp=0.8, bass=0.9, pad=0.7, drums=0.85, fx=0.7),
        sends=dict(lead=0.2, glock=0.4, arp=0.2, pad=0.2, drums=0.05, fx=0.5),
        reverb_time=1.0, reverb_cut=5000),
    # ------------------------------------------------------------ BONUS: «¡Meta alcanzada!»
    "bonus_music": dict(
        seed=401, mode="major", lead_base=72, bpm=150, lead_ceiling=91,
        chords_A="1:maj 5:maj 6:min 4:maj 1:maj 5:maj 4:maj 5:maj",
        chords_B="4:maj 5:maj 3:min 6:min 4:maj 5:maj 1:maj 1:maj",
        melody_A="1:2 3:2 5:2 1+:2 5:2 3:2 1:4 | 5-:2 7-:2 2:2 5:2 2:2 7-:2 5-:4 | 6-:2 1:2 3:2 6:2 3:2 1:2 6-:4 | "
                 "4:2 6:2 1+:2 6:2 4:2 6:2 1+:4 | 3:2 5:2 1+:2 3+:2 1+:2 5:2 3:4 | "
                 "2:2 5:2 7:2 2+:2 7:2 5:2 2:4 | 4:2 6:2 1+:2 6:2 4:2 6:2 4:4 | 5:4 7:4 2+:4 r:4",
        melody_B="1+:4 6:2 1+:2 4+:4 1+:4 | 2+:4 7:2 2+:2 5+:4 2+:4 | 3+:4 7:2 3+:2 5+:4 3+:4 | "
                 "1+:4 6:2 1+:2 3+:8 | 4+:4 1+:2 4+:2 6+:4 4+:4 | 5+:4 2+:2 5+:2 7+:4 5+:4 | "
                 "1++:4 5+:4 3+:4 1+:4 | 1+:12 r:4",
        form=[
            ("intro", "A", 4, 4, "arp bass pad drums_off"),
            ("A", "A", 0, 8, "lead arp bass drums shaker"),
            ("B", "B", 0, 8, "lead glock arp bass drums shaker pad"),
            ("A2", "A", 0, 8, "lead glock arp bass drums shaker pad"),
            ("B2", "B", 0, 8, "lead glock arp bass drums shaker pad"),
        ],
        lead_voices=[("marimba", 0.7), ("softsquare", 0.2)], glock_gain=0.35,
        bass_pattern=[(0, 0, 2), (2, 12, 1), (4, 0, 2), (6, 12, 1), (8, 0, 2), (10, 12, 1), (12, 0, 2), (14, 7, 2)],
        arp_voice="marimba", arp_hop=2, arp_octave=0, arp_gain=0.2,
        arp_order=[0, 2, 1, 3, 2, 4, 3, 1], pad_gain=0.3,
        kick=[0, 4, 8, 12], clap=[4, 12], hat_hop=2, kick_gain=0.8, sidechain=0.3,
        gains=dict(lead=0.95, glock=0.9, arp=0.7, bass=0.9, pad=0.7, drums=0.85, fx=0.8),
        sends=dict(lead=0.2, glock=0.45, arp=0.1, pad=0.2, drums=0.05, fx=0.5),
        reverb_time=1.0, reverb_cut=5500),
    # -------------------------------------------------------------- MERCADO: «Tienda de dulces»
    "market_music": dict(
        seed=501, mode="major", lead_base=65, bpm=104, lead_ceiling=88,
        chords_A="1:maj 6:min 2:min 5:dom7 1:maj 4:maj 2:min7 5:dom7",
        chords_B="4:maj 5:maj 6:min 3:min 4:maj 5:dom7 1:maj 1:maj",
        melody_A="1:2 3:2 5:2 3:2 1+:4 5:4 | 6:2 1+:2 6:2 4:2 6:4 r:4 | 2:2 4:2 6:2 4:2 2+:4 6:4 | "
                 "5:4 7:2 5:2 2:4 r:4 | 3+:2 1+:2 5:2 3:2 1+:4 r:4 | 4:2 6:2 1+:2 6:2 4+:4 1+:4 | "
                 "2+:4 4+:2 2+:2 6:4 4:4 | 5:4 7:4 2+:4 4+:4",
        melody_B="4+:4 1+:2 4+:2 6+:4 4+:4 | 5+:4 2+:2 5+:2 7+:4 5+:4 | 6+:4 3+:2 6+:2 1+:4 6:4 | "
                 "3+:4 1+:2 3+:2 5+:4 3+:4 | 4+:4 6+:2 4+:2 1+:4 4:4 | 5+:4 7:2 5:2 2+:4 4+:4 | "
                 "3+:4 1+:2 5:2 1+:4 3:4 | 1+:8 r:8",
        form=[
            ("A", "A", 0, 8, "lead arp bass drums shaker pad"),
            ("B", "B", 0, 8, "lead glock arp bass drums shaker pad"),
            ("A2", "A", 0, 8, "lead glock arp bass drums shaker pad"),
        ],
        lead_voices=[("marimba", 0.85)], glock_gain=0.25,
        bass_pattern=[(0, 0, 3), (4, 7, 2), (8, 0, 3), (12, 7, 2)],
        arp_voice="pluck", arp_hop=4, arp_octave=1, arp_gain=0.2,
        arp_order=[0, 1, 2, 1], pad_gain=0.28,
        kick=[0, 8], clap=[4, 12], hat_hop=2, kick_gain=0.7, sidechain=0.2, wood=[6, 14],
        gains=dict(lead=0.95, glock=0.8, arp=0.7, bass=0.85, pad=0.7, drums=0.75, fx=0.7),
        sends=dict(lead=0.2, glock=0.4, arp=0.1, pad=0.2, drums=0.05, fx=0.5),
        reverb_time=0.8, reverb_cut=5500),
}


def prepare(spec):
    """Los menús usan la forma de menú; la capa «drums_off» solo señala secciones sin batería."""
    spec = dict(spec)
    spec["form"] = [(n, p, f, c, " ".join(w for w in layers.split() if w != "drums_off"))
                    for (n, p, f, c, layers) in spec["form"]]
    return spec


def write_ogg(path, audio):
    # Escritura por bloques: un único write() de ~60 s provoca un fallo de segmentación en algunas
    # combinaciones de soundfile/libsndfile.
    with sf.SoundFile(str(path), "w", SR, 2, format="OGG", subtype="VORBIS", compression_level=0.55) as handle:
        for start in range(0, len(audio), SR):
            handle.write(audio[start:start + SR])


def main(argv):
    if not argv:
        print(__doc__)
        return 1
    out = Path(argv[0])
    out.mkdir(parents=True, exist_ok=True)
    for name in argv[1:] or list(TRACKS):
        spec = prepare(TRACKS[name])
        calm = name.startswith("menu")
        audio = master(render(spec), 11000 if calm else 9500)
        write_ogg(out / f"{name}.ogg", audio)
        print(f"{name}: {len(audio) / SR:.1f} s, {spec['bpm']} bpm")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
