"""Gera a trilha da ilha (game/assets/music.ogg), composta aqui e tocada com gravacoes de instrumentos (sampler.py).

Uso: python tools/make_island_music.py <pasta do VSCO-2-CE>. As caudas dao a volta para o comeco: o loop nao tem emenda.
Forma: entrada, A (piano), A (flauta), B (clarinete), A (flauta e contracanto), C em Fa (violoncelo), B (flauta), A A (todos), saida.
"""
import glob
import os
import subprocess
import sys

import numpy as np

from sampler import SR, Instrument, read

ROOT = sys.argv[1]
BEAT = 60 / 80
BAR = 4 * BEAT
rng = np.random.default_rng(4)

# acorde: baixo (MIDI) e as notas da harmonia, de C4 para cima
D, A_Cs, Bm7, D7, Gmaj, Gm6, D_Fs = (38, (62, 66, 69, 76)), (37, (61, 64, 69, 76)), (35, (62, 66, 69, 74)), (38, (60, 66, 69, 74)), (43, (62, 67, 71, 74)), (43, (62, 64, 70, 74)), (42, (62, 66, 69, 74))
Em7, Asus, A7, Fsm7, G_D, Cmaj, D_A = (40, (62, 64, 67, 71)), (33, (62, 64, 67, 71)), (33, (61, 64, 67, 73)), (42, (61, 64, 69, 73)), (38, (62, 67, 71, 74)), (36, (64, 67, 71, 74)), (33, (62, 66, 69, 74))
F, C_E, Dm7, Bb, F_A, Eh, A7b = (41, (60, 65, 69, 72)), (40, (60, 64, 67, 72)), (38, (60, 65, 69, 72)), (34, (62, 65, 70, 74)), (33, (60, 65, 69, 72)), (40, (62, 67, 70, 74)), (33, (61, 64, 67, 73))

# partes: (acordes, melodia por compasso: (tempo, nota, duracao em tempos)); acorde em par divide o compasso
OPEN = ([D, G_D, D, Asus], [[], [], [], [(2, 69, .5), (2.5, 71, .5), (3, 74, .5), (3.5, 76, .5)]])
A1 = ([D, A_Cs, Bm7, Gmaj, D_Fs, Em7, Asus, A7], [
    [(0, 78, 1.5), (1.5, 76, .5), (2, 74, 1), (3, 69, 1)], [(0, 76, 3), (3, 73, 1)],
    [(0, 74, 1.5), (1.5, 76, .5), (2, 78, 1), (3, 81, 1)], [(0, 79, 1), (1, 78, 1), (2, 74, 2)],
    [(0, 78, 1.5), (1.5, 79, .5), (2, 81, 1), (3, 86, 1)], [(0, 83, 2.5), (2.5, 81, .5), (3, 79, 1)],
    [(0, 78, 1), (1, 76, 3)], [(2, 69, .5), (2.5, 71, .5), (3, 74, .5), (3.5, 76, .5)]])
A2 = ([D, A_Cs, Bm7, D7, Gmaj, Gm6, (D_A, A7), D], [
    *A1[1][:3], [(0, 84, 1.5), (1.5, 83, .5), (2, 81, 2)],
    [(0, 83, 1.5), (1.5, 81, .5), (2, 79, 1), (3, 74, 1)], [(0, 82, 2), (2, 81, 1), (3, 79, 1)],
    [(0, 78, 1.5), (1.5, 74, .5), (2, 76, 1.5), (3.5, 73, .5)], [(0, 74, 3)]])
B1 = ([Bm7, Fsm7, Gmaj, D_Fs, Em7, Fsm7, Gmaj, (Asus, A7)], [
    [(0, 74, .5), (.5, 78, .5), (1, 83, 1.5), (2.5, 81, .5), (3, 78, 1)], [(0, 81, 2), (2, 76, 1), (3, 78, .5), (3.5, 76, .5)],
    [(0, 74, .5), (.5, 79, .5), (1, 83, 1.5), (2.5, 81, .5), (3, 79, 1)], [(0, 81, 3)],
    [(0, 79, 1), (1, 78, .5), (1.5, 76, 1.5), (3, 71, 1)], [(0, 81, 1), (1, 79, .5), (1.5, 78, 1.5), (3, 73, 1)],
    [(0, 83, 1), (1, 81, .5), (1.5, 79, 1), (2.5, 81, .5), (3, 83, 1)], [(0, 81, 2), (2, 69, .5), (2.5, 71, .5), (3, 74, .5), (3.5, 76, .5)]])
B2 = ([Bm7, Fsm7, Gmaj, D_Fs, Em7, Cmaj, Gm6, A7], [
    *B1[1][:5], [(0, 83, 1), (1, 79, .5), (1.5, 76, 2.5)],
    [(0, 74, 1), (1, 76, .5), (1.5, 79, .5), (2, 82, 2)], [(0, 81, 2), (2, 69, .5), (2.5, 71, .5), (3, 74, .5), (3.5, 76, .5)]])
C1 = ([F, C_E, Dm7, Bb, F_A, Bb, Eh, A7b], [     # o mesmo desenho do A, em Fa e uma oitava abaixo
    [(0, 69, 1.5), (1.5, 67, .5), (2, 65, 1), (3, 60, 1)], [(0, 67, 3), (3, 64, 1)],
    [(0, 65, 1.5), (1.5, 67, .5), (2, 69, 1), (3, 72, 1)], [(0, 70, 1), (1, 69, 1), (2, 65, 2)],
    [(0, 69, 1.5), (1.5, 70, .5), (2, 72, 2)], [(0, 74, 3), (3, 72, 1)],
    [(0, 70, 2), (2, 67, 1), (3, 64, 1)], [(0, 69, 2)]])
END = ([D, G_D, D, Asus], [[], [], [(0, 81, 1), (1, 78, 1), (2, 76, 2)], []])
PARTS = [("open", OPEN), ("piano", A1), ("flute", A2), ("clarinet", B1), ("both", A2), ("cello", C1), ("rise", B2), ("full", A1), ("last", A2), ("end", END)]

BARS = sum(len(p[0]) for _, p in PARTS)
N = int(round(BARS * BAR * SR))


def inst(folder, pattern, octave, **k):
    return Instrument(os.path.join(ROOT, *folder.split("/")), pattern, octave, **k)


piano = inst("Keys/Upright Nr1", "_pp_", 1)
harp = inst("Strings/Harp", ".", 1)
flute = inst("Woodwinds/Flute/susvib", ".", 2, decay=False, skip=.02)
clarinet = inst("Woodwinds/Clarinet/susLong", "_v1_", 2, decay=False, skip=.02)
cello = inst("Strings/Cello Section/susvib", ".", 2, decay=False, skip=.05)
viola = inst("Strings/Viola Section/susvib", ".", 2, decay=False, skip=.05)
violin = inst("Strings/Violin Section/susVib", ".", 2, decay=False, skip=.05)
bass = inst("Strings/Solo Contrabass/Pizz", "_v1_", 2)
pluck = inst("Strings/Viola Section/pizz", ".", 2)
glock = inst("Percussion/Glock", ".", 2)
shakes = []
for f in sorted(glob.glob(os.path.join(ROOT, "VSCO 1 Percussion", "varWood", "Camo's Shaker", "*.wav"))):
    x = read(f)
    i = int(np.argmax(np.abs(x).max(1) > np.abs(x).max() * .1))
    x = x[max(0, i - 200):i + int(.25 * SR)]
    x = np.tanh(x / np.sqrt(np.mean(x ** 2)) * .7)       # sem as pontas, que viram estalo
    shakes.append(x / np.sqrt(np.mean(x ** 2)) * .1 * np.linspace(1, 0, len(x))[:, None] ** .5)

BUS = {k: np.zeros((N, 2)) for k in ("piano", "harp", "wind", "strings", "bass", "perc")}


def put(bus, y, beat, gain, pan=0.0, human=.007):
    """beat: tempo desde o comeco. pan: -1 esquerda, 1 direita, sem apagar o outro lado da gravacao."""
    i = (int((beat * BEAT + rng.normal(0, human)) * SR) + np.arange(len(y))) % N
    side = np.array([1 - max(0, pan) * .8, 1 + min(0, pan) * .8])
    mid = y.mean(1, keepdims=True)
    np.add.at(BUS[bus], i, (y * (1 - abs(pan) * .5) + mid * abs(pan) * .5) * side * gain)


def shape(bar, of):
    """Respiracao da frase: cresce ate o quinto compasso e solta."""
    return .88 + .16 * np.sin(np.pi * min(1, (bar + .5) / of) ** 1.15)


def halves(ch):
    return [(0, 2, ch[0]), (2, 2, ch[1])] if isinstance(ch[0], tuple) else [(0, 4, ch)]


def sing(who, bus, t0, line, gain, pan=0.0, up=0):
    """Melodia ligada: cada nota passa um pouco por cima da seguinte."""
    for beat, m, d in line:
        long = min(1, d / 1.5)
        y = who.play(m + up, d * BEAT * .98, release=.16 if d < 1 else .30, attack=.035)
        k = len(y)
        if d >= 1.5:                                 # nota longa incha e assenta
            y = y * (.86 + .2 * np.sin(np.pi * np.linspace(0, 1, k) ** .8))[:, None]
        put(bus, y, t0 + beat, gain * (.9 + .14 * long) * (1.04 if beat == 0 else 1), pan, .009)


def keys(who, bus, t0, line, gain, pan=0.0, up=0):
    for beat, m, d in line:
        put(bus, who.play(m + up, d * BEAT + .5, release=.5), t0 + beat, gain * (1.05 if beat in (0, 2) else .92) * rng.uniform(.95, 1.05), pan)


def lead_voice(last, notes):
    """A nota do acorde mais perto da anterior, para as vozes andarem pouco."""
    return min((n + o for n in notes for o in (-12, 0, 12)), key=lambda n: abs(n - last) + .01 * n)


pad = [55, 62, 66, 69]
counter = 66
bar0 = 0
for name, (chords, tune) in PARTS:
    count = len(chords)
    for b, ch in enumerate(chords):
        t0 = (bar0 + b) * 4
        dyn = shape(b, count)
        full = name in ("both", "rise", "full", "last")
        for start, length, (low, notes) in halves(ch):
            t = t0 + start
            # harpa: ondinha de colcheias, sempre aberta
            if name != "cello":
                order = [notes[0] - 12, notes[1], notes[2], notes[3], notes[2] + 0, notes[3], notes[1], notes[2]]
                for s in range(length * 2):
                    if name in ("clarinet",) and s % 2: continue
                    g = (.30 if s % 4 == 0 else .20) * (1.15 if name in ("open", "end") else .85)
                    put("harp", harp.play(order[s % 8], 1.6, release=.8), t + s * .5, g * dyn * rng.uniform(.9, 1.08), -.4 + .06 * (s % 8))
            # piano: acordes quebrados bem baixos; no meio, ele sozinho leva a harmonia
            if name == "cello":
                for s, m in enumerate([low + 12, notes[0], notes[2], notes[3], notes[1] + 12, notes[3], notes[2], notes[0]][:length * 2]):
                    put("piano", piano.play(m, 2.0, release=.7), t + s * .5, (.34 if s == 0 else .22) * dyn * rng.uniform(.92, 1.06), .12)
            elif name not in ("open",):
                left = [(0, low + 12), (0, notes[0] - 0), (1.5, notes[1]), (2.5, notes[2])]
                for beat, m in left:
                    if beat < length: put("piano", piano.play(m, length * BEAT * .9, release=.6), t + beat, (.24 if beat == 0 else .16) * dyn * (.8 if name == "piano" else 1), -.1)
            # contrabaixo dedilhado
            if name not in ("open", "cello", "end") and not (name == "piano" and b < 4):
                put("bass", bass.play(low if low > 33 else low, 1.5 * BEAT, release=.3), t, .60 * dyn)
                if length == 4:
                    fifth = low + 7 if low + 7 <= 47 else low - 5
                    if notes[0] % 12 == 1 and low in (37, 42): fifth = low      # na inversao, repete o baixo
                    if low in (42, 40): fifth = low
                    put("bass", bass.play(fifth, BEAT, release=.25), t + 2.5, .38 * dyn)
            # cordas: quatro vozes que andam por passos
            if name not in ("open", "piano"):
                new = []
                for last in pad:
                    free = [n for n in notes if all((n - m) % 12 for m in new)] or list(notes)
                    new.append(lead_voice(last, free))
                pad = [min(max(n, 50), 78) if 50 <= n <= 78 else n + (12 if n < 50 else -12) for n in new]
                g = {"flute": .10, "clarinet": .09, "both": .15, "cello": .08, "rise": .16, "full": .19, "last": .15, "end": .10}[name] * dyn
                for v, m in enumerate(sorted(pad)):
                    who = (cello, viola, viola, violin)[v]
                    if name == "cello" and v < 2: continue
                    put("strings", who.play(m, length * BEAT, release=.7, attack=.45), t - .12, g, (.45, .2, -.1, -.45)[v], .015)
                if full: put("strings", cello.play(low + 12 if low < 40 else low, length * BEAT, release=.6, attack=.25), t - .06, g * .9, .4)
            # contracanto do clarinete: uma linha lenta por baixo da flauta
            if name in ("both", "rise", "full"):
                counter = lead_voice(counter, [n for n in notes[1:3]])
                counter = counter - 12 if counter > 72 else counter + 12 if counter < 58 else counter
                sing(clarinet, "wind", t, [(0, counter, length)], .15 * dyn, .3)
            # cordas beliscadas nos contratempos
            if name in ("clarinet", "rise"):
                for s in (.5, 1.5, 2.5, 3.5):
                    if s < length:
                        for m in notes[1:3]: put("strings", pluck.play(m, .4, release=.15), t + s, .13 * dyn, .25)
        line = tune[b]
        if name in ("open", "piano"): keys(piano, "piano", t0, line, .56 * dyn, .08)
        if name in ("flute", "both", "rise", "full", "last"): sing(flute, "wind", t0, line, .36 * dyn, -.12)
        if name == "clarinet": sing(clarinet, "wind", t0, line, .40 * dyn, .1, -12)
        if name == "cello": sing(cello, "strings", t0, line, .46 * dyn, .1)
        if name in ("full", "last"): keys(piano, "piano", t0, line, .30 * dyn, .1)
        if name == "end": keys(piano, "piano", t0, line, .40, .08)
        if name in ("rise", "full"):                     # brilho so nas notas do alto
            for beat, m, d in line:
                if d >= 1 and m >= 79: put("perc", glock.play(m + 12 if m < 80 else m, 1.6, release=.6), t0 + beat, .055, .45)
        # chocalho: quase um sopro
        if name in ("clarinet", "both", "rise", "full"):
            for s in range(8):
                put("perc", shakes[int(rng.integers(len(shakes)))], t0 + s * .5 + (.03 if s % 2 else 0), (.15, .07, .11, .07)[s % 4] * rng.uniform(.8, 1.15), -.3, .004)
    bar0 += count


def tone(x, lo=0.0, hi=1e9, order=2):
    f = np.fft.rfftfreq(N, 1 / SR)[:, None] + 1e-6
    return np.fft.irfft(np.fft.rfft(x, axis=0) / np.sqrt(1 + (lo / f) ** (2 * order)) / np.sqrt(1 + (f / hi) ** (2 * order)), N, axis=0)


# a sala: reflexos curtos e uma cauda que escurece enquanto some
tail = int(2.8 * SR)
t = np.arange(tail) / SR
ir = np.zeros((N, 2))
for c in range(2):
    air = rng.standard_normal(tail)
    dark = np.convolve(air, np.hanning(24) / np.hanning(24).sum(), "same")
    ir[:tail, c] = (air * np.exp(-t * 7.5) * .35 + dark * 2.2 * np.exp(-t * 2.7)) * np.minimum(1, t / .03)
    for k in range(9): ir[int(rng.uniform(.009, .06) * SR), c] += rng.choice((-1, 1)) * 9 * np.exp(-k / 5)
    ir[:, c] = np.roll(ir[:, c], int(.018 * SR))
ir /= np.sqrt((ir ** 2).sum(0))
SEND = {"piano": .20, "harp": .28, "wind": .30, "strings": .32, "bass": .06, "perc": .25}
CLEAN = {"piano": (70, 7000), "harp": (90, 9000), "wind": (180, 8500), "strings": (110, 7000), "bass": (38, 2200), "perc": (400, 6500)}
dry = np.zeros((N, 2))
send = np.zeros((N, 2))
for k, x in BUS.items():
    x = tone(x, *CLEAN[k])
    dry += x
    send += x * SEND[k]
    print("  %-8s rms %.1f dB" % (k, 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)))
wet = np.fft.irfft(np.fft.rfft(tone(send, 200, 6000), axis=0) * np.fft.rfft(ir, axis=0), N, axis=0)
mix = dry + wet
mix *= 10 ** (-17.2 / 20) / np.sqrt(np.mean(mix ** 2))       # o mesmo volume medio da trilha antiga
peak = np.abs(mix).max()
print("  pico antes do limite %.2f" % peak)
knee = .6
mix = np.where(np.abs(mix) > knee, np.sign(mix) * (knee + (.93 - knee) * np.tanh((np.abs(mix) - knee) / (.93 - knee))), mix)

out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "music.ogg")
subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", out],
               input=mix.astype("<f4").tobytes(), check=True)
at = 0
for name, p in PARTS:
    n = int(len(p[0]) * BAR * SR)
    print("  %5.1f s %-9s rms %.1f dB" % (at / SR, name, 20 * np.log10(np.sqrt(np.mean(mix[at:at + n] ** 2)))))
    at += n
print("OK music.ogg %.1f s, emenda %.4f" % (N / SR, np.abs(mix[0] - mix[-1]).max()))
