"""Soft, slightly dramatic underscore, synthesised from scratch with NumPy (no samples, no rights questions).

Usage: python3 music.py <seconds> <out.wav>
66 BPM in A minor: a lone felt piano for "born without a name", a string pad and a low cello
under the candidates, a slow swell into "a name is how you're seen", and a resolve to C major
that rings out under the end card.
"""
import sys, wave
import numpy as np

SR = 44100
BEAT = 60 / 66
BAR = 4 * BEAT
rng = np.random.default_rng(26)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def piano(freq, dur, amp):
    """A felt piano: soft attack, a few decaying partials."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    tone = np.zeros(n)
    for k, (a, d) in enumerate([(1.0, 2.2), (0.35, 1.1), (0.12, 0.6), (0.05, 0.3)], start=1):
        tone += a * np.sin(2 * np.pi * freq * k * t) * np.exp(-t / d)
    attack = np.clip(t / 0.012, 0, 1)
    return amp * tone * attack


def pad(freqs, dur, amp, attack=1.6, release=1.6):
    """A string pad: steady sines with a soft octave, fading slowly in and out (no vibrato or detune, which wobble)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    tone = np.zeros(n)
    for f in freqs:
        phase = rng.uniform(0, 2 * np.pi)
        tone += np.sin(2 * np.pi * f * t + phase) + 0.2 * np.sin(4 * np.pi * f * t + phase)
    shape = np.minimum(np.clip(t / attack, 0, 1), np.clip((dur - t) / release, 0, 1)) ** 2
    return amp * tone * shape / len(freqs)


def add(buf, sig, start):
    i = int(start * SR)
    j = min(len(buf), i + len(sig))
    if j > i:
        buf[i:j] += sig[: j - i]


def reverb(x):
    """A small room from four feedback combs, mixed in quietly."""
    wet = np.zeros_like(x)
    for delay, gain in [(0.0297, 0.78), (0.0371, 0.76), (0.0411, 0.74), (0.0437, 0.72)]:
        d = int(delay * SR)
        y = x.copy()
        for i in range(d, len(y), d):
            y[i : i + d] += gain * y[i - d : i][: len(y[i : i + d])]
        wet += y
    return x + 0.12 * wet / 4


def main(seconds, out):
    n = int(seconds * SR)
    buf = np.zeros(n + SR * 4)

    # Chords: root note for the cello, pad voicing, and the piano arpeggio.
    chords = [
        (45, [57, 60, 64], [69, 72, 76, 72]),  # Am
        (45, [57, 60, 64], [69, 72, 76, 79]),  # Am
        (41, [53, 57, 60], [65, 69, 72, 69]),  # F
        (48, [55, 60, 64], [67, 72, 76, 72]),  # C
        (43, [55, 59, 62], [67, 71, 74, 79]),  # G
        (45, [57, 60, 64], [69, 72, 76, 81]),  # Am
        (41, [53, 57, 60, 65], [65, 69, 72, 77]),  # F, swelling
        (43, [55, 59, 62, 67], [67, 71, 74, 79]),  # G, swelling
        (48, [55, 60, 64, 67], [72, 76, 79, 84]),  # C, the resolve
    ]
    for bar, (root, voicing, arp) in enumerate(chords):
        start = bar * BAR
        if start >= seconds:
            break
        last = bar == len(chords) - 1
        dur = seconds - start + 3 if last else BAR + 1.2
        # The piano is alone for the first two bars, then plays under everything.
        for i, note in enumerate(arp):
            add(buf, piano(midi(note), 3.5, 0.16 if bar < 2 else 0.12), start + i * BEAT)
        if last:
            add(buf, piano(midi(60), 6, 0.1), start)
        if bar >= 2:
            # The pad and cello swell over the last three bars.
            swell = 1.0 + 0.6 * max(0, bar - 5)
            add(buf, pad([midi(v) for v in voicing], dur, 0.22 * swell), start - 0.4)
            add(buf, pad([midi(root)], dur, 0.28 * swell, attack=1.0), start - 0.2)

    # A soft low drum at the turn into the candidates and at the swell.
    for at in (2 * BAR, 6 * BAR):
        t = np.arange(int(2.5 * SR)) / SR
        boom = np.sin(2 * np.pi * (55 * np.exp(-t / 0.4) + 38) * t) * np.exp(-t / 0.9)
        add(buf, 0.25 * boom, at)

    mix = reverb(buf)[:n]
    fade = int(2.5 * SR)
    mix[-fade:] *= np.linspace(1, 0, fade) ** 2
    mix *= 0.5 / np.max(np.abs(mix))  # Peak at -6 dB; the voice is mixed over it later.
    pcm = (mix * 32767).astype(np.int16)
    with wave.open(out, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


if __name__ == "__main__":
    main(float(sys.argv[1]), sys.argv[2])
