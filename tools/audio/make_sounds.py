"""Synthesizes the game's three sounds from scratch (no samples, no licences).

    python3 tools/audio/make_sounds.py

writes assets/audio/shoot.wav, hurt.wav, hit_zombie.wav, hit_wall.wav and
music.wav (mono, 16-bit, 22.05 kHz).
Only the standard library is used. Change the numbers, run it again, and the
next build picks the new files up.
"""

import math
import pathlib
import random
import struct
import wave

RATE = 22050
OUT = pathlib.Path(__file__).resolve().parents[2] / 'assets/audio'


def tau(freq, t):
    return 2 * math.pi * freq * t


def save(name, samples, peak=0.85):
    """Scales to `peak` and writes 16-bit mono."""
    top = max(abs(s) for s in samples) or 1.0
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / name), 'wb') as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b''.join(
            struct.pack('<h', int(s / top * peak * 32767)) for s in samples))
    print(f'wrote {name}: {len(samples) / RATE:.2f} s')


def lowpass(samples, amount):
    """One-pole low-pass: smaller `amount` is darker."""
    out, last = [], 0.0
    for s in samples:
        last += amount * (s - last)
        out.append(last)
    return out


def shoot():
    """A short gunshot: a noise crack plus a falling thump."""
    rng = random.Random(1)
    n = int(RATE * 0.22)
    crack = lowpass([rng.uniform(-1, 1) for _ in range(n)], 0.55)
    out = []
    for i in range(n):
        t = i / RATE
        thump = math.sin(tau(190 * math.exp(-t * 16) + 55, t))
        out.append(crack[i] * math.exp(-t * 30) * 0.9
                   + thump * math.exp(-t * 20) * 0.8)
    return out


def hurt():
    """A zombie bite: a wet crunch and a short, falling growl."""
    rng = random.Random(2)
    n = int(RATE * 0.45)
    out = []
    crunch = lowpass([rng.uniform(-1, 1) for _ in range(n)], 0.25)
    for i in range(n):
        t = i / RATE
        freq = 150 * math.exp(-t * 2.2) + 55
        # A rough, buzzy tone: a square-ish wave with a wobble.
        growl = math.tanh(3 * math.sin(tau(freq, t)
                                       + 0.8 * math.sin(tau(31, t))))
        # Two quick chomps in the noise.
        chomp = (math.exp(-((t - 0.02) ** 2) * 5000)
                 + 0.8 * math.exp(-((t - 0.13) ** 2) * 3000))
        out.append(growl * math.exp(-t * 7) * 0.6
                   + crunch[i] * chomp * 1.4)
    return out


def hit_zombie():
    """A bullet landing in a zombie: a short, wet thud."""
    rng = random.Random(3)
    n = int(RATE * 0.2)
    splat = lowpass([rng.uniform(-1, 1) for _ in range(n)], 0.18)
    out = []
    for i in range(n):
        t = i / RATE
        thud = math.sin(tau(130 * math.exp(-t * 18) + 45, t))
        out.append(thud * math.exp(-t * 17) * 0.9
                   + splat[i] * math.exp(-t * 28) * 1.6)
    return out


def hit_wall():
    """A bullet hitting a wall: a metallic ping that drops as it rings."""
    rng = random.Random(4)
    n = int(RATE * 0.3)
    out = []
    for i in range(n):
        t = i / RATE
        drop = 1 - 0.12 * min(1.0, t * 6)
        ring = sum(amount * math.sin(tau(freq * drop, t))
                   for freq, amount in ((1250, 1.0), (1870, 0.6),
                                        (2790, 0.35)))
        click = rng.uniform(-1, 1) * math.exp(-t * 400)
        out.append(ring * math.exp(-t * 16) * 0.5 + click * 0.9)
    return out


def note(freq):
    return 440.0 * 2 ** ((freq - 69) / 12)


def music():
    """A 16 s loop in A minor: a drone, a slow bass pulse, a heartbeat and
    a few cold bell notes. Everything wraps around the end, so it loops."""
    bpm = 90
    beat = 60 / bpm
    bars = 6
    total = int(RATE * beat * 4 * bars)
    mix = [0.0] * total
    rng = random.Random(7)

    def add(start_time, samples, gain=1.0):
        start = int(start_time * RATE)
        for i, s in enumerate(samples):
            mix[(start + i) % total] += s * gain  # wraps: seamless loop

    def tone(freq, length, attack=0.02, decay=3.0, harmonics=(1.0,)):
        n = int(RATE * length)
        out = []
        for i in range(n):
            t = i / RATE
            env = min(1.0, t / attack) * math.exp(-t * decay)
            out.append(env * sum(
                h * math.sin(tau(freq * (k + 1), t))
                for k, h in enumerate(harmonics)))
        return out

    # Chord roots per bar (MIDI): Am, Am, F, G, Am, E.
    roots = [45, 45, 41, 43, 45, 40]
    chords = [(0, 3, 7), (0, 3, 7), (0, 4, 7), (0, 4, 7), (0, 3, 7), (0, 4, 7)]
    for bar, (root, chord) in enumerate(zip(roots, chords)):
        bar_start = bar * beat * 4
        # Pad: a slow swell on the chord, the whole bar.
        for interval in chord:
            freq = note(root + 12 + interval)
            n = int(RATE * beat * 4.4)
            pad = []
            for i in range(n):
                t = i / RATE
                swell = math.sin(math.pi * min(1.0, t / (beat * 4.4)))
                wobble = 1 + 0.004 * math.sin(tau(0.3 + interval * 0.05, t))
                pad.append(swell * 0.5 * (
                    math.sin(tau(freq * wobble, t))
                    + 0.5 * math.sin(tau(freq * 1.004, t))))
            add(bar_start, pad, 0.22)
        # Bass: a pulse on every half beat, an octave jump on the last.
        for step in range(8):
            octave = 12 if step == 7 else 0
            add(bar_start + step * beat / 2,
                tone(note(root - 12 + octave), beat * 0.5, 0.01, 6.0,
                     (1.0, 0.4, 0.2)), 0.55)
        # Heartbeat: two soft thumps on beats 1 and 3.
        for beat_index in (0, 2):
            for offset, gain in ((0.0, 1.0), (0.22, 0.6)):
                n = int(RATE * 0.25)
                thump = [math.sin(tau(95 * math.exp(-i / RATE * 14) + 38,
                                      i / RATE))
                         * math.exp(-i / RATE * 16) for i in range(n)]
                add(bar_start + (beat_index + offset) * beat, thump,
                    0.7 * gain)
        # Cold bells: a few notes of the A minor pentatonic scale.
        scale = [69, 72, 74, 76, 79, 81]
        for _ in range(3):
            when = bar_start + rng.choice((0.5, 1.5, 2.5, 3.0, 3.5)) * beat
            add(when, tone(note(rng.choice(scale)), 2.0, 0.005, 2.2,
                           (1.0, 0.0, 0.3)), 0.16)
    # Warm it up a little so it sits behind the effects.
    return lowpass(mix, 0.6)


if __name__ == '__main__':
    save('shoot.wav', shoot())
    save('hurt.wav', hurt())
    save('hit_zombie.wav', hit_zombie())
    save('hit_wall.wav', hit_wall())
    save('music.wav', music(), peak=0.8)
