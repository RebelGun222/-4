#!/usr/bin/env python3
"""Generate original, deterministic looping Foley. No external sound sources."""
from array import array
from math import exp, pi, sin
from pathlib import Path
from random import Random
import sys
import wave

RATE = 16000
SECONDS = 10
COUNT = RATE * SECONDS
TAU = 2 * pi
OUT = Path(__file__).resolve().parents[1] / "godot/assets/ambience"


def bed(floor):
    rng = Random(91340 + floor)
    # Prime filters with the tail of the same noise period.
    noise = [rng.uniform(-1, 1) for _ in range(COUNT)]
    low = middle = air = 0.0
    for w in noise[-RATE:]:
        low += 0.005 * (w - low)
        middle += 0.036 * (w - middle)
        air += 0.24 * (w - air)
    specs = [
        [(1.45, 0.32, 320, .20), (3.2, .60, 210, .16), (6.8, .38, 280, .24), (9.15, 1.35, 94, .11)],
        [(0.7, .13, 1200, .24), (2.38, .09, 1680, .20), (4.5, .19, 993, .20), (6.22, .07, 1570, .19), (8.68, .34, 810, .22)],
        [(1.1, .75, 116, .16), (3.7, 1.1, 71, .19), (6.8, .62, 136, .16), (9.47, 1.25, 86, .15)],
    ][floor]
    result = []
    for n,w in enumerate(noise):
        t = n / RATE
        u = TAU * n / COUNT
        low += 0.005 * (w - low)
        middle += 0.036 * (w - middle)
        air += 0.24 * (w - air)
        if floor == 0:
            value = (1.6*low + .63*middle) * (.74 + .20*sin(2*u) + .06*sin(7*u))
        elif floor == 1:
            value = (.95*low + .23*middle + .10*air) * (.72 + .20*sin(u) + .08*sin(5*u))
        else:
            value = (1.52*low + .30*middle + .075*air) * (.71 + .24*sin(3*u) + .05*sin(8*u))
        for at, duration, hz, volume in specs:
            age = (t-at) % SECONDS
            if age >= duration:
                continue
            x = age / duration
            env = min(1.0, x*24) * (1-x)**2
            pitch = TAU*(hz*age - hz*.19*age*x)
            tone = .65*sin(pitch) + .35*sin(pitch*1.79)
            value += volume * env * (tone + .4*(air-middle)*exp(-3*x))
        result.append(value)
    # Periodic waveforms can still have a noise step at the exact wrap. Keep
    # the natural slope by fading only the wrap neighborhood to its common value.
    span = RATE // 40
    common = (result[0] + result[-1]) * .5
    for i in range(span):
        alpha = .5 - .5*sin(pi*.5 + pi*i/span)
        result[i] = common + alpha*(result[i]-common)
        j = COUNT-1-i
        result[j] = common + alpha*(result[j]-common)
    scaling = 10600 / max(map(abs, result))
    return array("h", (round(v*scaling) for v in result))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for floor,name in enumerate(("boardwalk", "salt", "underfloor")):
        samples = bed(floor)
        if sys.byteorder != "little":
            samples.byteswap()
        with wave.open(str(OUT / (name + ".wav")), "wb") as export:
            export.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            export.writeframes(samples.tobytes())


if __name__ == "__main__":
    main()
