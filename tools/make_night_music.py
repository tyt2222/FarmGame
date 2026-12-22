"""Gera a musica da noite na vila (night.ogg) e a da taverna (tavern.ogg) em game/assets, tocadas com gravacoes de instrumentos
(sampler.py), e o toque de quando se pega um peixe (sfx/coleta0.ogg).

Uso: python tools/make_night_music.py <pasta do VSCO-2-CE> [noite taverna coleta]
Noite: piano sozinho, violoncelo, flauta com as cordas, saida. Taverna: danca em 6/8, A A B B C C A B.
"""
import os
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

from sampler import Instrument, Studio

ROOT = sys.argv[1]
WHAT = sys.argv[2:] or ["noite", "taverna", "coleta"]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets")

LONG = dict(decay=False, skip=.04)
KINDS = {
    "piano": ("Keys/Upright Nr1", "_pp_", 1, {}), "harp": ("Strings/Harp", ".", 1, {}), "flute": ("Woodwinds/Flute/susvib", ".", 2, LONG),
    "clarinet": ("Woodwinds/Clarinet/susLong", "_v1_", 2, LONG), "cello": ("Strings/Cello Section/susvib", ".", 2, LONG),
    "viola": ("Strings/Viola Section/susvib", ".", 2, LONG), "violin": ("Strings/Violin Section/susVib", ".", 2, LONG),
    "bass": ("Strings/Solo Contrabass/Pizz", "_v1_", 2, {}), "pluck": ("Strings/Viola Section/pizz", ".", 2, {}), "glock": ("Percussion/Glock", ".", 2, {}),
    # na melodia os arcos ja comecam com o som cheio
    "violins": ("Strings/Violin Section/susVib", ".", 2, dict(decay=False, skip=.8)), "cellos": ("Strings/Cello Section/susvib", ".", 2, dict(decay=False, skip=.5))}


def band(*names):
    with ThreadPoolExecutor(5) as pool:
        return list(pool.map(lambda k: Instrument(os.path.join(ROOT, *KINDS[k][0].split("/")), KINDS[k][1], KINDS[k][2], **KINDS[k][3]), names))


def nearest(last, notes):
    return min((n + o for n in notes for o in (-12, 0, 12)), key=lambda n: abs(n - last) + .01 * n)


def voices(pad, notes):
    """As quatro vozes andam o menos possivel de um acorde ao outro."""
    new = []
    for last in pad: new.append(nearest(last, [n for n in notes if all((n - m) % 12 for m in new)] or notes))
    return sorted(n + 12 if n < 50 else n - 12 if n > 76 else n for n in new)


# acorde: baixo (MIDI) e quatro notas da harmonia
G, G7M, Em, C7M, D, Bm, Am, Dsus, C, D7, F = (43, (62, 67, 71, 74)), (43, (62, 66, 71, 74)), (40, (62, 66, 67, 71)), (36, (64, 67, 71, 74)), (38, (62, 66, 69, 74)), (35, (62, 66, 69, 71)), (33, (64, 67, 69, 72)), (38, (62, 67, 69, 74)), (36, (64, 67, 72, 76)), (38, (60, 66, 69, 74)), (41, (60, 65, 69, 72))


def night():
    pulse = .43
    N1 = ([G7M, Em, C7M, D, Bm, Em, Am, Dsus], [
        [(0, 74, 3), (3, 71, 1), (4, 78, 4)], [(0, 76, 3), (3, 74, 1), (4, 71, 4)], [(0, 72, 2), (2, 74, 2), (4, 79, 4)], [(0, 78, 3), (3, 76, 1), (4, 74, 4)],
        [(0, 74, 3), (3, 71, 1), (4, 78, 4)], [(0, 79, 3), (3, 78, 1), (4, 76, 4)], [(0, 76, 2), (2, 72, 2), (4, 71, 2), (6, 69, 2)], [(0, 69, 7)]])
    N2 = ([C7M, Bm, Am, G7M, C7M, Bm, Am, D7], [
        [(0, 79, 4), (4, 76, 4)], [(0, 78, 6), (6, 74, 2)], [(0, 76, 3), (3, 74, 1), (4, 72, 4)], [(0, 74, 7)],
        [(0, 79, 4), (4, 83, 4)], [(0, 81, 3), (3, 78, 1), (4, 74, 4)], [(0, 72, 2), (2, 74, 2), (4, 76, 4)], [(0, 78, 7)]])
    N3 = (N1[0][:6] + [Am, D7], N1[1][:6] + [[(0, 76, 2), (2, 79, 2), (4, 78, 2), (6, 76, 2)], [(0, 74, 7)]])
    END = ([G7M, C7M, G7M, Dsus], [[(0, 74, 7)], [(0, 76, 4), (4, 79, 4)], [(0, 71, 7)], []])
    parts = [("piano", N1), ("cello", N2), ("flute", N3), ("both", N2), ("end", END)]
    piano, harp, flute, cello, viola, violin, bass, glock, cellos = band("piano", "harp", "flute", "cello", "viola", "violin", "bass", "glock", "cellos")
    st = Studio(pulse, 8 * sum(len(c) for _, (c, _) in parts), 21)
    pad, t0 = [55, 62, 66, 71], 0
    for name, (chords, tune) in parts:
        for b, (low, notes) in enumerate(chords):
            dyn = .88 + .16 * np.sin(np.pi * (b + .5) / len(chords))
            for s, m in enumerate([notes[0] - 12, notes[1], notes[2], notes[3], notes[2], notes[3], notes[1], notes[2]]):
                if name == "piano" and b < 2 or s % 2 and name == "end": continue
                st.put("harp", harp.play(m, 2.4, release=1.0), t0 + s, (.22 if s == 0 else .13) * dyn * st.rng.uniform(.88, 1.1), -.4 + .1 * s)
            st.strike(piano, "piano", t0, [(0, low + 12, 7), (0, notes[1], 7), (4, notes[2], 4)], .17 * dyn, -.1)
            if name in ("cello", "flute", "both"): st.put("bass", bass.play(low, 2.2, release=.6), t0, .36 * dyn)
            pad = voices(pad, notes)
            if name != "piano":
                for v, m in enumerate(pad):
                    y = (cello, viola, viola, violin)[v].play(m, 8 * pulse, release=.9, attack=.8)
                    st.put("strings", y, t0 - .3, {"cello": .07, "flute": .10, "both": .12, "end": .08}[name] * dyn, (.45, .2, -.1, -.45)[v], .015)
            line = tune[b]
            if name in ("piano", "end"): st.strike(piano, "piano", t0, line, .46 * dyn, .08)
            if name in ("cello", "both"): st.sing(cellos, "strings", t0, line, .40 * dyn, .1, -12)
            if name == "flute": st.sing(flute, "wind", t0, line, .30 * dyn, -.12)
            if name == "both": st.strike(piano, "piano", t0, line, .26 * dyn, .08)
            if name in ("flute", "end"):          # as estrelas
                for at, m, d in line:
                    if d >= 4 and at == 4: st.put("perc", glock.play(m + 12 if m < 80 else m, 2.0, release=.8), t0 + at, .035, .45)
            t0 += 8
    st.master(os.path.join(OUT, "night.ogg"), 4.0, -18.6)


def tavern():
    pulse = .205
    A = ([G, C, G, D, G, Em, D7, G], [
        [(0, 74, 2), (2, 71, 1), (3, 74, 1), (4, 76, 1), (5, 74, 1)], [(0, 72, 2), (2, 76, 1), (3, 79, 3)], [(0, 78, 1), (1, 79, 1), (2, 76, 1), (3, 74, 2), (5, 71, 1)], [(0, 69, 3), (3, 74, 3)],
        [(0, 74, 2), (2, 71, 1), (3, 74, 1), (4, 76, 1), (5, 74, 1)], [(0, 76, 2), (2, 79, 1), (3, 83, 3)], [(0, 81, 1), (1, 79, 1), (2, 76, 1), (3, 74, 1), (4, 76, 1), (5, 78, 1)], [(0, 79, 5)]])
    B = ([Em, D, C, G, Em, C, D7, G], [
        [(0, 83, 2), (2, 79, 1), (3, 76, 2), (5, 79, 1)], [(0, 81, 2), (2, 78, 1), (3, 74, 3)], [(0, 79, 1), (1, 81, 1), (2, 79, 1), (3, 76, 2), (5, 72, 1)], [(0, 74, 5), (5, 76, 1)],
        [(0, 83, 2), (2, 81, 1), (3, 83, 2), (5, 86, 1)], [(0, 84, 2), (2, 83, 1), (3, 79, 3)], [(0, 78, 2), (2, 79, 1), (3, 81, 2), (5, 78, 1)], [(0, 79, 5)]])
    S = ([Am, Em, F, C, Am, Bm, C, D7], [
        [(0, 72, 3), (3, 76, 2), (5, 74, 1)], [(0, 71, 5), (5, 67, 1)], [(0, 69, 2), (2, 72, 1), (3, 77, 3)], [(0, 76, 5), (5, 74, 1)],
        [(0, 72, 2), (2, 74, 1), (3, 76, 2), (5, 79, 1)], [(0, 78, 3), (3, 74, 3)], [(0, 76, 2), (2, 74, 1), (3, 72, 2), (5, 71, 1)], [(0, 69, 3), (3, 74, 2), (5, 76, 1)]])
    parts = [("clarinet", A), ("violins", A), ("violins", B), ("both", B), ("soft", S), ("cellos", S), ("violins", A), ("both", B), ("clarinet", A), ("all", B)]
    piano, harp, flute, clarinet, cello, bass, pluck, violins, cellos = band("piano", "harp", "flute", "clarinet", "cello", "bass", "pluck", "violins", "cellos")
    st = Studio(pulse, 6 * sum(len(c) for _, (c, _) in parts), 33)
    t0 = 0
    for name, (chords, tune) in parts:
        calm = name in ("soft", "cellos")
        for b, (low, notes) in enumerate(chords):
            dyn = (.92 + .12 * np.sin(np.pi * (b + .5) / 8)) * st.rng.uniform(.97, 1.03)
            st.put("bass", bass.play(low, .55, release=.2), t0, .60 * dyn)
            fifth = low + 7 if low + 7 < 48 else low - 5
            st.put("bass", bass.play(fifth if low != 38 or notes[0] != 60 else low, .45, release=.2), t0 + 3, .42 * dyn)
            for s in (2, 5):                       # o "tcha" da danca, beliscado
                for m in notes[:3]: st.put("strings", pluck.play(m, .22, release=.12), t0 + s, (.15 if not calm else .09) * dyn, .25)
            if calm:
                for s, m in enumerate([notes[0] - 12, notes[1], notes[2], notes[3], notes[2], notes[1]]): st.put("harp", harp.play(m, 1.2, release=.5), t0 + s, .17 * dyn, -.35 + .1 * s)
            else:
                st.strike(piano, "piano", t0, [(0, low + 12, 2), (3, notes[0], 2), (3, notes[2], 2)], .22 * dyn, -.2)
            if name in ("both", "all", "cellos"): st.put("strings", cello.play(low + 12 if low < 40 else low, 6 * pulse, release=.3, attack=.15), t0 - .1, .14 * dyn, .4)
            line = tune[b]
            if name in ("violins", "both", "all"): st.sing(violins, "strings", t0, line, .46 * dyn, -.2)
            if name in ("clarinet", "soft"): st.sing(clarinet, "wind", t0, line, .42 * dyn, .12, 0 if name == "clarinet" else 0)
            if name in ("both", "all"): st.sing(clarinet, "wind", t0, line, .20 * dyn, .2, -12)
            if name == "all": st.sing(flute, "wind", t0, line, .22 * dyn, -.05)
            if name == "cellos": st.sing(cellos, "strings", t0, line, .46 * dyn, .1, -12)
            if name in ("clarinet", "cellos"): st.strike(piano, "piano", t0, line, .16 * dyn, .1)
            t0 += 6
    st.master(os.path.join(OUT, "tavern.ogg"), 1.6, -17.8)


def catch():
    """Sobe correndo e abre num acorde claro."""
    harp, glock, flute, violins, cello = band("harp", "glock", "flute", "violins", "cello")
    st = Studio(.095, 40, 5)
    run = [(0, 62, 2), (1, 66, 2), (2, 69, 2), (3, 74, 2), (4, 78, 2)]
    st.strike(harp, "harp", 0, run, .55, -.2)
    st.strike(glock, "perc", 0, [(a, m + 12, d) for a, m, d in run], .10, .2)
    for k, m in enumerate((62, 69, 74, 78, 81)): st.put("harp", harp.play(m, 1.6, release=1.0), 6 + k * .12, .5, -.3 + .15 * k, .001)
    st.put("perc", glock.play(93, 1.6, release=1.0), 6, .16, .1, .001)
    st.put("wind", flute.play(81, 1.0, release=.7, attack=.04), 6, .36, -.1, .001)
    for m in (62, 69, 74, 78): st.put("strings", violins.play(m, .9, release=.8, attack=.05), 6, .15, 0, .001)
    st.put("strings", cello.play(50, .9, release=.8, attack=.05), 6, .2, 0, .001)
    st.master(os.path.join(OUT, "sfx", "coleta0.ogg"), 1.4, -18.0)


for k, f in {"noite": night, "taverna": tavern, "coleta": catch}.items():
    if k in WHAT: f()
