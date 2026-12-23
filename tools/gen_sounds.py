#!/usr/bin/env python3
"""Synthesize Click & Learn's UI sounds into framework/sounds/.

Everything is generated from sine/triangle oscillators and envelopes, so the
sounds can be tweaked here and regenerated without any audio assets:

    python3 tools/gen_sounds.py
"""
import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "framework" / "sounds"


def env(t, attack, decay):
    if t < attack:
        return t / attack
    return math.exp(-(t - attack) / decay)


def tone(freq_fn, dur, attack=0.004, decay=0.08, shape="sine", harmonics=(1.0,)):
    out = []
    phase = 0.0
    n = int(dur * RATE)
    for i in range(n):
        t = i / RATE
        phase += 2 * math.pi * freq_fn(t) / RATE
        v = 0.0
        for k, amp in enumerate(harmonics, start=1):
            if shape == "triangle":
                v += amp * (2 / math.pi) * math.asin(math.sin(k * phase))
            else:
                v += amp * math.sin(k * phase)
        # fade the last 5 ms to avoid clicks
        tail = min(1.0, (n - i) / (0.005 * RATE))
        out.append(v * env(t, attack, decay) * tail)
    return out


def mix(*tracks, offsets=None):
    offsets = offsets or [0.0] * len(tracks)
    length = max(int(o * RATE) + len(t) for t, o in zip(tracks, offsets))
    out = [0.0] * length
    for t, o in zip(tracks, offsets):
        start = int(o * RATE)
        for i, v in enumerate(t):
            out[start + i] += v
    return out


def noise(dur, decay, lowpass=0.2):
    random.seed(7)
    out, prev = [], 0.0
    for i in range(int(dur * RATE)):
        t = i / RATE
        prev += lowpass * (random.uniform(-1, 1) - prev)
        out.append(prev * env(t, 0.002, decay))
    return out


def save(name, samples, gain=0.6):
    peak = max(1e-9, max(abs(s) for s in samples))
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(
            struct.pack("<h", int(32767 * gain * s / peak)) for s in samples))


def note(n):
    """MIDI note number to frequency."""
    return 440.0 * 2 ** ((n - 69) / 12)


bell = (1.0, 0.35, 0.12)

save("pop", tone(lambda t: 950 * math.exp(-t * 30) + 260, 0.09, decay=0.03), 0.55)
save("click", tone(lambda t: 1800, 0.03, attack=0.001, decay=0.006), 0.35)
save("snap", mix(tone(lambda t: 660, 0.12, decay=0.03, harmonics=bell),
                 noise(0.03, 0.008, 0.6)), 0.5)
save("good", mix(tone(lambda t: note(84), 0.35, decay=0.12, harmonics=bell),
                 tone(lambda t: note(88), 0.45, decay=0.16, harmonics=bell),
                 offsets=[0, 0.08]), 0.5)
save("bad", tone(lambda t: 240 - 90 * min(1, t / 0.2), 0.25, attack=0.01,
                 decay=0.09, shape="triangle"), 0.45)
save("levelup", mix(*[tone(lambda t, f=note(n): f, 0.5, decay=0.18, harmonics=bell)
                      for n in (72, 76, 79, 84)],
                    offsets=[0, 0.11, 0.22, 0.33]), 0.5)
save("flip", noise(0.09, 0.03, 0.35), 0.35)
save("plop", tone(lambda t: 420 * math.exp(-t * 14) + 120, 0.16, decay=0.05), 0.5)

# Six pentatonic notes (C D E G A C) for musical activities: note0..note5.
for i, n in enumerate((72, 74, 76, 79, 81, 84)):
    save(f"note{i}", mix(tone(lambda t, f=note(n): f, 0.6, attack=0.006, decay=0.22, harmonics=(1.0, 0.4, 0.15)),
                         tone(lambda t, f=note(n) * 2: f, 0.3, decay=0.08), offsets=[0, 0]), 0.5)

print("wrote", ", ".join(sorted(p.name for p in OUT.glob("*.wav"))))
