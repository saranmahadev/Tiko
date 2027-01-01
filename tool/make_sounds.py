#!/usr/bin/env python3
"""Makes Tiko's sounds. Run from the repository root; output is committed."""

import math
import struct
import wave
from pathlib import Path

RATE = 22050
OUT = Path("android/app/src/main/res/raw")


def note(freq, length, volume=0.3, end=None):
    """A soft sine with a quick attack and a fading tail, gliding to `end`."""
    n = int(RATE * length)
    out, phase = [], 0.0
    for i in range(n):
        f = freq + ((end or freq) - freq) * i / n
        phase += 2 * math.pi * f / RATE
        envelope = min(1.0, i / (RATE * 0.008)) * (1 - i / n) ** 2
        out.append(volume * envelope * math.sin(phase))
    return out



SOUNDS = {
    "add": note(520, 0.14, 0.25, end=760),
    "complete": note(660, 0.09) + note(880, 0.18),
    "all_done": note(660, 0.1) + note(880, 0.1) + note(1175, 0.3),
    "delete": note(300, 0.22, end=170),
    "undo": note(700, 0.14, 0.25, end=480),
    "drop": note(420, 0.05, 0.2),
    "snooze": note(560, 0.1, 0.22) + note(420, 0.14, 0.22),
    "error": note(220, 0.11) + [0.0] * (RATE // 25) + note(196, 0.16),
}


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, samples in SOUNDS.items():
        with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
            f.setnchannels(1)
            f.setsampwidth(2)
            f.setframerate(RATE)
            f.writeframes(
                b"".join(struct.pack("<h", int(s * 32767)) for s in samples)
            )


if __name__ == "__main__":
    main()
