#!/usr/bin/env python3
"""Synthesises every sound in the game (original work, no samples). Run: python3 tools/make_audio.py"""
import os, wave
import numpy as np
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)
T = lambda d: np.arange(int(SR * d)) / SR

def osc(f, kind="sin"):
    """f: array of instantaneous frequency."""
    p = np.cumsum(f) / SR
    if kind == "sin": return np.sin(2 * np.pi * p)
    if kind == "tri": return 2 * np.abs(2 * (p % 1) - 1) - 1
    if kind == "saw": return sum(np.sin(2 * np.pi * p * k) / k for k in range(1, 9)) * 0.6
    if kind == "reed": return sum(np.sin(2 * np.pi * p * k) / k for k in (1, 2, 3, 5, 7)) * 0.5
    return np.sign(np.sin(2 * np.pi * p)) * 0.6
def env(t, a=0.005, d=8.0): return np.minimum(t / a, 1) * np.exp(-t * d)
def noise(t, smooth=1): return np.convolve(rng.uniform(-1, 1, len(t)), np.ones(smooth) / smooth ** 0.5, "same")
def save(name, x, vol=0.85):
    x = np.asarray(x); x = x / max(1e-6, np.abs(x).max()) * vol
    f = min(len(x), 200)
    if not name.startswith("music"): x[-f:] *= np.linspace(1, 0, f)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())

t = T(0.6)
for i, f in enumerate((190, 150, 115)):   # bonk: hollow knock, rubber boing tail, low thump
    save(f"bonk{i}", osc(f * 3.1 + 500 * np.exp(-t * 60)) * env(t, .001, 16) + 1.1 * osc(f * .5 * (1 + 2 * np.exp(-t * 25))) * env(t, .001, 9)
         + .5 * osc(f * 2 * (1 + .25 * np.sin(2 * np.pi * 17 * t) * np.exp(-t * 4))) * env(t, .01, 7) + .5 * noise(t, 3) * env(t, .001, 70))
t = T(.7); save("boing", osc(210 + 260 * t + 90 * np.sin(2 * np.pi * (22 - 14 * t) * t), "tri") * env(t, .003, 5))
t = T(.16); save("squeak", osc(900 + 900 * np.sin(np.pi * t / .16)) * env(t, .01, 10))
t = T(.1); save("pop", osc(300 + 1600 * t / .1) * env(t, .002, 28))
t = T(.45); save("whoosh", noise(t, 5) * np.sin(np.pi * t / .45) ** 2)
t = T(.5); save("slip", osc(1100 - 1700 * t) * env(t, .01, 4))
t = T(.35); save("punch", osc(70 + 260 * np.exp(-t * 30)) * env(t, .001, 11) + .8 * noise(t, 4) * env(t, .001, 40))
t = T(.5); save("bubble", osc(350 + 500 * t + 120 * np.sin(2 * np.pi * 9 * t)) * env(t, .02, 5))
t = T(.6); save("splash", noise(t, 3) * env(t, .02, 7) + .5 * osc(400 * np.exp(-t * 4) + 100) * env(t, .01, 7))
t = T(.05); save("tick", osc(np.full(len(t), 1500.)) * env(t, .001, 80))
t = T(.25); save("warn", osc(np.where((t * 8).astype(int) % 2, 620., 830.), "sq") * .5)
t = T(.9); save("rocket", noise(t, 9) * env(t, .05, 1.5) + .3 * osc(90 + 200 * t, "saw") * env(t, .1, 1))
t = T(.5); save("magnet", osc(110 + 30 * np.sin(2 * np.pi * 24 * t), "saw") * np.sin(np.pi * t / .5))
t = T(.5); save("splat", noise(t, 8) * env(t, .003, 13) + osc(240 * np.exp(-t * 9) + 60) * env(t, .003, 11))
t = T(.5); save("quack", osc(520 - 260 * t + 30 * np.sin(2 * np.pi * 31 * t), "reed") * env(t, .01, 7))
def honk(f, d=.32, k="reed", bend=.06, vib=0): 
    t = T(d); return osc(f * (1 + bend * np.exp(-t * 18) + vib * np.sin(2 * np.pi * 7 * t)), k) * np.minimum(t / .012, 1) * np.minimum((d - t) / .05, 1)
save("goose", np.concatenate([honk(430, .15, bend=-.3), honk(330, .3, bend=.35)]))
gap = np.zeros(900)
horns = [np.concatenate([honk(311), gap, honk(311, .4)]), honk(155, .8, "saw"), np.concatenate([honk(900, .1, "tri", .5), gap, honk(1100, .14, "tri", .6)]),
         np.concatenate([honk(f, .12) for f in (392, 392, 392)] + [honk(523, .4)]), np.concatenate([honk(520, .18, "reed", .5), gap, honk(470, .25, "reed", .5)]),
         np.concatenate([honk(440, .3, "sq", 0), honk(349, .45, "sq", 0)]), honk(620, .9, "sin", .1, .12), np.concatenate([honk(98, .5, "sq", .8), honk(70, .3, "sq", .5)])]
for i, h in enumerate(horns): save(f"horn{i}", h, .7)
save("trombone", np.concatenate([honk(f, d, "saw", -.06, .012) for f, d in ((233, .3), (220, .3), (208, .3), (196, .9))]))
t = T(.9); save("scream", osc(520 + 260 * np.sin(np.pi * t / .9) + 45 * np.sin(2 * np.pi * 11 * t), "reed") * np.sin(np.pi * t / .9) ** .5 * (1 + .5 * np.sin(2 * np.pi * 60 * t)))
save("sorry", np.concatenate([honk(f, .22, "reed", .1) for f in (392, 330, 262)]))
save("pickup", np.concatenate([honk(f, .07, "tri", 0) for f in (523, 659, 880)]), .6)
save("bank", np.concatenate([honk(f, .06, "tri", 0) for f in (784, 988, 1319)]), .6)
save("go", np.concatenate([honk(523, .6, "reed", 0) + honk(659, .6, "reed", 0) + honk(784, .6, "reed", 0)]))
save("beep", honk(392, .18, "reed", 0), .6)
save("fanfare", np.concatenate([honk(f, d, "reed", 0) + honk(f * 1.25, d, "reed", 0) for f, d in ((392, .14), (392, .14), (392, .14), (523, .45), (466, .2), (523, .7))]))
t = T(1.6); save("cheer", noise(t, 4) * np.sin(np.pi * t / 1.6) * (1 + .4 * np.sin(2 * np.pi * 5 * t)))
t = T(.7); save("explode", noise(t, 14) * env(t, .002, 6) + osc(50 + 160 * np.exp(-t * 14)) * env(t, .002, 6))

# Fairground waltz: three layers of equal length, so the game can fade them in with the leader's pile.
BEAT = 60 / 184
N = lambda m: 440 * 2 ** ((m - 69) / 12)
prog = [(48, (64, 67, 72)), (43, (62, 67, 71)), (43, (65, 67, 71)), (48, (64, 67, 72)), (45, (64, 69, 72)), (41, (65, 69, 72)), (43, (65, 67, 71)), (48, (64, 67, 72))] * 2
prog[9] = (40, (64, 68, 71)); prog[10] = (45, (64, 69, 72)); prog[13] = (44, (65, 68, 72))
mel = [(76, 1), (79, 1), (84, 1), (83, 2), (79, 1), (77, 1), (81, 1), (79, 1), (76, 3), (81, 1), (80, 1), (81, 1), (84, 2), (81, 1), (79, 1), (77, 1), (74, 1), (72, 3),
       (76, 1), (79, 1), (84, 1), (86, 2), (83, 1), (84, 1), (83, 1), (81, 1), (79, 3), (81, .5), (82, .5), (81, .5), (80, .5), (81, 1), (84, 1), (80, 1), (77, 1), (79, 1), (83, 1), (86, 1), (84, 3)]
L = int(SR * BEAT * 3 * len(prog))
base, lead, mad = np.zeros(L), np.zeros(L), np.zeros(L)
def put(buf, at, x): 
    i = int(at * SR * BEAT); idx = (np.arange(len(x)) + i) % L; np.add.at(buf, idx, x)
def note(f, beats, k, d, vib=0.0):
    t = T(beats * BEAT * .95); return osc(f * (1 + vib * np.sin(2 * np.pi * 6 * t)), k) * np.minimum(t / .008, 1) * np.exp(-t * d) * np.minimum((t[-1] - t) / .02 + .01, 1)
for b, (root, ch) in enumerate(prog):
    put(base, b * 3, note(N(root), 1, "tri", 3) * 1.3)
    for k in (1, 2):
        for c in ch: put(base, b * 3 + k, note(N(c), .6, "reed", 9) * .3)
        tt = T(.06); put(base, b * 3 + k, noise(tt) * env(tt, .001, 60) * .25)
at = 0
for m, d in mel: put(lead, at, note(N(m), d, "reed", 1.2, .008) * .6 + note(N(m + 12), d, "sin", 2, .008) * .25); at += d
for b, (root, ch) in enumerate(prog):
    for k in range(6): put(mad, b * 3 + k * .5, note(N(ch[(0, 1, 2, 1, 2, 1)[k]] + 24), .45, "tri", 9) * .5)
    tt = T(.15); put(mad, b * 3, osc(60 + 120 * np.exp(-tt * 40)) * env(tt, .001, 18))
save("music0", base, .6); save("music1", lead, .55); save("music2", mad, .5)
