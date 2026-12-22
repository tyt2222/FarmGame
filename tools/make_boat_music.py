"""Gera o tema de quando se navega (game/assets/ocean.ogg): barcarola em 6/8, uma remada por compasso, tocada com gravacoes
de instrumentos (sampler.py).

Uso: python tools/make_boat_music.py <pasta do VSCO-2-CE>
Forma: entrada, A (flauta), B (clarinete), luar em Si bemol (violoncelo, com o tema da ilha), A (violinos), B e A com todos, saida.
"""
import os
import sys
from concurrent.futures import ThreadPoolExecutor

import numpy as np

from sampler import SR, Instrument, Studio

ROOT = sys.argv[1]
EIGHTH = 0.30          # um compasso (6 colcheias) dura 1,8 s, como uma remada

# acorde: baixo (MIDI) e quatro notas da harmonia
G, D_Fs, Em, C, G_B, Am7, Dsus, Cm6, D7, G_D = (43, (62, 67, 71, 74)), (42, (62, 66, 69, 74)), (40, (64, 67, 71, 76)), (36, (64, 67, 72, 74)), (35, (62, 67, 71, 74)), (33, (64, 67, 69, 72)), (38, (62, 67, 69, 74)), (36, (63, 67, 69, 72)), (38, (60, 66, 69, 74)), (38, (62, 67, 71, 74))
D, B7, D_C, Bm7 = (38, (62, 66, 69, 74)), (35, (63, 66, 69, 71)), (36, (62, 66, 69, 74)), (35, (62, 66, 69, 71))
Bb, F_A, Gm7, Eb, Bb_D, Cm7, F, Ebm6 = (34, (62, 65, 70, 74)), (33, (60, 65, 69, 72)), (43, (62, 65, 70, 74)), (39, (63, 67, 70, 75)), (38, (62, 65, 70, 74)), (36, (63, 67, 70, 72)), (41, (60, 65, 69, 72)), (39, (63, 66, 70, 72))

# melodia por compasso: (colcheia, nota, duracao em colcheias)
WAVES = ([G, C, G, Dsus], [[], [], [], [(5, 74, 1)]])
A = ([G, D_Fs, Em, C, G_B, C, Am7, Dsus, G, D_Fs, Em, C, G_B, Cm6, D7, G], [
    [(0, 79, 3), (3, 83, 2), (5, 81, 1)], [(0, 81, 3), (3, 78, 2), (5, 74, 1)], [(0, 79, 3), (3, 76, 2), (5, 74, 1)], [(0, 76, 6)],
    [(0, 74, 2), (2, 76, 1), (3, 79, 2), (5, 81, 1)], [(0, 84, 3), (3, 83, 2), (5, 79, 1)], [(0, 81, 3), (3, 79, 2), (5, 76, 1)], [(0, 81, 5), (5, 74, 1)],
    [(0, 79, 3), (3, 83, 2), (5, 81, 1)], [(0, 86, 3), (3, 81, 3)], [(0, 83, 3), (3, 79, 2), (5, 78, 1)], [(0, 76, 3), (3, 79, 3)],
    [(0, 83, 2), (2, 81, 1), (3, 79, 2), (5, 81, 1)], [(0, 79, 3), (3, 75, 3)], [(0, 74, 2), (2, 76, 1), (3, 78, 2), (5, 81, 1)], [(0, 79, 6)]])
B = ([Em, C, G, D, Em, C, Am7, B7, C, D_C, Bm7, Em, Am7, Cm6, G_D, D7], [      # mar aberto
    [(0, 83, 5), (5, 81, 1)], [(0, 79, 3), (3, 76, 3)], [(0, 79, 2), (2, 81, 1), (3, 83, 3)], [(0, 81, 6)],
    [(0, 83, 3), (3, 86, 2), (5, 83, 1)], [(0, 84, 3), (3, 79, 3)], [(0, 81, 2), (2, 79, 1), (3, 76, 3)], [(0, 78, 3), (3, 75, 3)],
    [(0, 76, 2), (2, 79, 1), (3, 84, 3)], [(0, 81, 2), (2, 78, 1), (3, 86, 3)], [(0, 83, 3), (3, 78, 3)], [(0, 79, 6)],
    [(0, 81, 2), (2, 79, 1), (3, 76, 2), (5, 72, 1)], [(0, 75, 3), (3, 79, 3)], [(0, 83, 3), (3, 79, 3)], [(0, 81, 5), (5, 74, 1)]])
MOON = ([Bb, F_A, Gm7, Eb, Bb_D, Eb, Cm7, F, Bb, F_A, Gm7, Eb, Cm7, Ebm6, Dsus, D7], [     # o tema da ilha, visto de longe
    [(0, 62, 3), (3, 60, 1), (4, 58, 1), (5, 53, 1)], [(0, 60, 6)], [(0, 58, 3), (3, 60, 1), (4, 62, 1), (5, 65, 1)], [(0, 63, 2), (2, 62, 1), (3, 58, 3)],
    [(0, 62, 3), (3, 63, 1), (4, 65, 1), (5, 70, 1)], [(0, 67, 6)], [(0, 63, 3), (3, 62, 1), (4, 60, 2)], [(0, 60, 3), (3, 57, 3)],
    [(0, 62, 3), (3, 60, 1), (4, 58, 1), (5, 53, 1)], [(0, 60, 6)], [(0, 58, 3), (3, 60, 1), (4, 62, 1), (5, 65, 1)], [(0, 67, 3), (3, 65, 3)],
    [(0, 63, 3), (3, 67, 3)], [(0, 66, 6)], [(0, 67, 6)], [(0, 66, 5)]])
CALM = ([G, C, G, Dsus], [[], [(0, 83, 3), (3, 79, 3)], [], []])
PARTS = [("open", WAVES), ("flute", A), ("clarinet", B), ("moon", MOON), ("violins", A), ("sea", B), ("full", A), ("end", CALM)]

STRINGS = {"open": .07, "flute": .10, "clarinet": .11, "moon": .08, "violins": .14, "sea": .19, "full": .17, "end": .09}


def inst(folder, pattern, octave, **k):
    return Instrument(os.path.join(ROOT, *folder.split("/")), pattern, octave, **k)


def nearest(last, notes):
    """A nota do acorde mais perto da anterior, para as vozes andarem pouco."""
    return min((n + o for n in notes for o in (-12, 0, 12)), key=lambda n: abs(n - last) + .01 * n)


def main():
    long = dict(decay=False, skip=.04)
    with ThreadPoolExecutor(5) as pool:
        jobs = [pool.submit(inst, *a, **k) for a, k in (
            (("Keys/Upright Nr1", "_pp_", 1), {}), (("Strings/Harp", ".", 1), {}), (("Woodwinds/Flute/susvib", ".", 2), long),
            (("Woodwinds/Clarinet/susLong", "_v1_", 2), long), (("Strings/Cello Section/susvib", ".", 2), long), (("Strings/Viola Section/susvib", ".", 2), long),
            (("Strings/Violin Section/susVib", ".", 2), long), (("Strings/Solo Contrabass/Pizz", "_v1_", 2), {}), (("Percussion/Glock", ".", 2), {}),
            (("Brass/F Horn/sus", "_v1_", 2), long),
            # na melodia, os arcos ja comecam com o som cheio: do inicio eles levam quase 1 s para crescer
            (("Strings/Violin Section/susVib", ".", 2), dict(decay=False, skip=.8)), (("Strings/Viola Section/susvib", ".", 2), dict(decay=False, skip=.6)))]
        piano, harp, flute, clarinet, cello, viola, violin, bass, glock, horn, violins, violas = [j.result() for j in jobs]
    st = Studio(EIGHTH, 6 * sum(len(c) for _, (c, _) in PARTS), 9)
    rng = st.rng
    pad, call = [55, 62, 67, 71], 62
    t0 = 0
    for name, (chords, tune) in PARTS:
        big = name in ("sea", "full")
        for b, (low, notes) in enumerate(chords):
            # cada oito compassos sao uma onda: cresce e quebra
            dyn = .86 + .2 * np.sin(np.pi * ((b % 8) + .5) / 8) ** 1.2
            # harpa: sobe e desce como a agua, mais aberta no mar alto
            wave = [notes[0] - 12, notes[1] - 12, notes[0], notes[2], notes[3], notes[1]]
            if big: wave = [low + 12 if low < 40 else low, notes[1] - 12, notes[0], notes[2], notes[0] + 12, notes[3]]
            for s, m in enumerate(wave):
                st.put("harp", harp.play(m, 1.7, release=.8), t0 + s, (.30, .17, .19, .24, .19, .17)[s] * dyn * (1.2 if name in ("open", "end", "moon") else .95) * rng.uniform(.9, 1.08), -.45 + .15 * s)
            # piano: o impulso da remada no primeiro tempo e a volta no quarto
            if name not in ("open", "end"):
                st.strike(piano, "piano", t0, [(0, low + 12, 5), (0, notes[1], 5)], .20 * dyn, .1)
                st.strike(piano, "piano", t0, [(3, notes[2], 3), (3, notes[0], 3)], .13 * dyn, .1)
            if name not in ("open", "moon", "end"):
                st.put("bass", bass.play(low, 1.1, release=.35), t0, .56 * dyn)
                st.put("bass", bass.play(low + 7 if low in (43, 40, 36, 38, 33) and low + 7 < 48 and notes != B7[1] and low != 38 else low, .7, release=.25), t0 + 3, .30 * dyn)
            # cordas: enchem no meio do compasso, no balanco
            new = []
            for last in pad:
                new.append(nearest(last, [n for n in notes if all((n - m) % 12 for m in new)] or notes))
            pad = [n + 12 if n < 50 else n - 12 if n > 78 else n for n in new]
            for v, m in enumerate(sorted(pad)):
                if name == "moon" and v < 1: continue
                y = (cello, viola, viola, violin)[v].play(m, 6 * EIGHTH, release=.45, attack=.4)
                y = y * (.82 + .28 * np.sin(np.pi * np.linspace(0, 1, len(y))))[:, None]
                st.put("strings", y, t0 - .3, STRINGS[name] * dyn, (.45, .2, -.1, -.45)[v], .015)
            if name in ("violins", "sea", "full"):
                st.put("strings", cello.play(low + 12 if low < 40 else low, 6 * EIGHTH, release=.6, attack=.2), t0 - .1, .17 * dyn, .4)
            # trompa: notas longas ao fundo, o horizonte
            if big or name == "violins" and b >= 8 or name in ("open", "end"):
                call = nearest(call, notes[:3])
                call = call - 12 if call > 67 else call + 12 if call < 53 else call
                y = horn.play(call, 6 * EIGHTH, release=.5, attack=.25)
                st.put("brass", y, t0, (.19 if big else .12) * dyn, .25, .012)
            line = tune[b]
            if name in ("open", "flute", "full"): st.sing(flute, "wind", t0, line, .36 * dyn, -.12)
            if name == "clarinet": st.sing(clarinet, "wind", t0, line, .40 * dyn, .12, -12)
            if name == "moon": st.sing(cello, "strings", t0, line, .46 * dyn, .1)
            if name in ("violins", "sea", "full"): st.sing(violins, "strings", t0, line, (.40 if name == "sea" else .54) * dyn, -.2)
            if name in ("sea", "full"): st.sing(violas if name == "sea" else clarinet, "strings" if name == "sea" else "wind", t0, line, .20 * dyn, .15, -12)
            if name == "end": st.strike(piano, "piano", t0, line, .40, .08)
            if name == "sea": st.sing(flute, "wind", t0, line, .17 * dyn, -.1)
            if big:
                for at, m, d in line:                    # reflexos de sol na agua
                    if d >= 3 and at == 0: st.put("perc", glock.play(m + 12 if m < 80 else m, 1.6, release=.6), t0 + at, .05, .45)
            t0 += 6
    mix = st.master(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "ocean.ogg"), 3.6)
    at = 0
    for name, (c, _) in PARTS:
        n = int(len(c) * 6 * EIGHTH * SR)
        print("  %5.1f s %-9s rms %.1f dB" % (at / SR, name, 20 * np.log10(np.sqrt(np.mean(mix[at:at + n] ** 2)))))
        at += n


if __name__ == "__main__":
    main()
