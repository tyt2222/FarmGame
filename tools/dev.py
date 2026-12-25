"""Uma porta so para gerar modelos, testar, fotografar e abrir o jogo. Rode da raiz do projeto.

  python tools/dev.py modelo casas/cecily [barco ...]   gera no Blender, confere so as pecas novas desde o ultimo commit e importa no Godot
  python tools/dev.py fundo [A B C]                      os naufragios de tools/houses/wreck.py dentro d'agua: build/testes/fundo_*.png
  python tools/dev.py prop [jarro fogao ...]            so os props da oficina (tools/houses/oficina.py), todas as versoes numa folha: build/testes/props.png
  python tools/dev.py conferir casas [--tudo]           so confere (--tudo lista tambem os defeitos ja aceitos)
  python tools/dev.py aceitar casas/cecily              os defeitos de agora passam a ser os conhecidos
  python tools/dev.py testar [casas farol ...] [--fotos]  joga sozinho os testes de game/tests, varios ao mesmo tempo
  python tools/dev.py foto casas/cecily ["x,y,z>x,y,z>fov" ...]   fotos numa folha so: build/testes/<lugar>.png
  python tools/dev.py folha poses/peixe [x_ robalo ...]   junta as fotos que um teste tirou (x_: so as com defeito)
  python tools/dev.py importar                          so a importacao do Godot
  python tools/dev.py abrir                             abre o jogo de verdade, para quem vai jogar
  python tools/dev.py tudo                              texturas, todos os modelos e importacao

Testes e fotos rodam numa area de trabalho invisivel do Windows, sem som e com um save separado: nada aparece na tela.
"""
import concurrent.futures as cf
import ctypes as C
import json, os, re, shutil, subprocess, sys, threading, time
from ctypes import wintypes as W

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")
GODOT = os.environ.get("GODOT", os.path.join(ROOT, "..", "SpriteClaude", "Godot_v4.7.2-stable_win64.exe"))
OUT = os.path.join(ROOT, "build", "testes")
KNOWN = os.path.join(ROOT, "tools", "known_defects.json")
HOMES = ["marina", "jonah", "rook", "barlow", "cecily", "ben", "lia", "toby", "bea", "tess", "otto", "lorraine", "helen", "ignatius", "jo", "abel"]
# modelo: (script, glb, opcoes do check_model.py)
MODELS = {
    "personagens": ("build_characters.py", None, []),
    "barco": ("build_boat.py", "boat", []),
    "traineira/barco": ("build_trawler.py", "trawler", []),
    "traineira/quarto": ("build_trawler.py", "trawler_room", []),
    "traineira/quarto_novo": ("build_trawler.py", "trawler_room_new", []),
    "traineira/moveis": ("build_trawler.py", "cabin_furniture", ["--apart", "cama_", "--apart", "mesa_", "--apart", "cadeira_", "--apart", "pendulo_", "--apart", "hora_", "--apart", "minuto_"]),
    "traineira/correio": ("build_trawler.py", "mailboat", []),
    "pesca": ("build_fishing.py", "fishing", ["--variants", "peixe_", "--apart", "bau"]),
    "praia": ("build_shore.py", "shore", []),
    "arvores": ("build_trees.py", None, []),      # sem conferir: folha encostada em folha nao e defeito
    "menu": ("build_menu.py", "menu", ["--apart", "letra_"]),
    "estaleiro": ("build_town.py", "town", []),
    "mercado": ("build_market.py", "market", []),
    "vila": ("build_village.py", "village", ["--variants", "fonte,poste,banco,canteiro,cerca,mourao,mureta,pilar,portal,seta,bandeirinhas,carroca,varal,horta"]),
    "farol": ("build_lighthouse.py", "lighthouse", ["--apart", "int_"]),
    "mochila": ("build_backpack.py", "backpack", []),
    "tapetes": ("build_rugs.py", "rugs", ["--variants", ""]),
    "sucata": ("build_salvage.py", "salvage", ["--variants", ""]),
    "bau": ("build_trunk.py", "trunk", []),
    "vara": ("build_rod.py", "rod", ["--variants", ""]),
    "caminho": ("build_path.py", "path", ["--apart", "correio"]),
}
for _h in HOMES:
    MODELS["casas/" + _h] = ("build_houses.py", "houses/" + _h, ["--apart", _h + "_int_", "--apart", _h + "_sotao_"])
# erros que o Godot sempre da ao fechar, sem relacao com o jogo
POSES = ["poses/" + g for g in ("oficio", "peixe-mulher", "peixe-homem", "vara-mulher", "vara-homem", "gancho", "barco", "clipes")]   # o verificador de animacao, um grupo por processo
NOISE = ("ObjectDB instances", "resources still in use", "leaked at exit", "RID allocations")


def pick(names):
    out = []
    for n in names:
        found = [m for m in MODELS if m == n or m.startswith(n + "/")]
        if not found:
            sys.exit("Modelo desconhecido: %s. Existem: %s" % (n, ", ".join(MODELS)))
        out += found
    return out


def run(cmd, limit=300):
    try:
        r = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=limit)
        return r.returncode, r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        return 1, "Error: passou de %d s" % limit


# ------------------------------------------------------------------ modelos
def build(name):
    t = time.time()
    script, _, _ = MODELS[name]
    extra = ["--", name.split("/")[1]] if "/" in name else []
    code, log = run([BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", "tools/" + script] + extra)
    ok = code == 0 and "EXPORT_OK" in log
    print("%-7s %s (%.0f s)" % ("GEROU" if ok else "FALHOU", name, time.time() - t), flush=True)
    if not ok:
        print("\n".join(l for l in log.splitlines() if re.search(r"Error|line \d|Traceback", l)))
    return ok


def before(glb):
    """O modelo como estava no ultimo commit, para conferir so o que mudou; None se ele ainda nao existia."""
    r = subprocess.run(["git", "show", "HEAD:game/assets/%s.glb" % glb], cwd=ROOT, capture_output=True)
    path = os.path.join(ROOT, "build", "antes_do_commit", glb.replace("/", "_") + ".glb")
    if r.returncode != 0:
        return None
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(r.stdout)
    return path


def defects(name, fresh=False):
    _, glb, flags = MODELS[name]
    old = before(glb) if fresh else None
    if old:
        flags = flags + ["--since", old]
    code, log = run([BLENDER, "-b", "--factory-startup", "-P", "tools/check_model.py", "--", "game/assets/%s.glb" % glb] + flags)
    if "CHECK_TOTAL" not in log:
        return None, log
    return [l for l in log.splitlines() if l.startswith(("ZFIGHT", "FRESTA"))], log


def identity(line):
    """O mesmo defeito continua o mesmo se o ponto andar um pouco: tipo e pecas, e o ponto a parte."""
    p = [float(x) for x in re.search(r"em \(([^)]*)\)", line).group(1).split(",")]
    return re.sub(r"em \(.*", "", line).strip(), p


def check(names, accept=False, everything=False, fresh=False):
    names = [n for n in names if MODELS[n][1]]
    known = json.load(open(KNOWN, encoding="utf-8")) if os.path.exists(KNOWN) else {}
    clean = True
    with cf.ThreadPoolExecutor(4) as pool:
        for name, (found, log) in zip(names, pool.map(lambda n: defects(n, fresh), names)):
            if found is None:
                print("FALHOU  conferir %s\n%s" % (name, log[-1500:]))
                clean = False
                continue
            old = [identity(l) for l in known.get(name, [])]
            new = []
            for line in found:
                kind, p = identity(line)
                match = next((o for o in old if o[0] == kind and max(abs(a - b) for a, b in zip(o[1], p)) < .06), None)
                if match:
                    old.remove(match)
                else:
                    new.append(line)
            pieces = sum(int(n) for n in re.findall(r"em (\d+) lugar", log))
            print("CONFERIU %s: %d novo(s), %d conhecido(s)%s" % (name, len(new), len(found) - len(new), ", olhando so %d lugar(es) mexido(s)" % pieces if fresh else ""))
            if not accept:
                for line in found if everything else new:
                    print("  " + line)
                clean = clean and not new
            known[name] = found
    if accept:
        with open(KNOWN, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(known, fh, indent=1, sort_keys=True)
    return clean


def bring_in():
    code, log = run([GODOT, "--headless", "--path", "game", "--import"], 180)
    bad = [l for l in log.splitlines() if "ERROR" in l and not any(n in l for n in NOISE)]
    print("IMPORTOU" if not bad and code == 0 else "FALHOU importar\n" + "\n".join(bad[:10] or [log[-600:]]))
    return code == 0 and not bad


# ------------------------------------------------------------------ jogo escondido
class Startup(C.Structure):
    _fields_ = [("cb", W.DWORD), ("r1", W.LPWSTR), ("desktop", W.LPWSTR), ("title", W.LPWSTR)] + [(n, W.DWORD) for n in (
        "x", "y", "xs", "ys", "xc", "yc", "fill", "flags")] + [("show", W.WORD), ("cb2", W.WORD), ("r2", C.c_void_p),
        ("stdin", W.HANDLE), ("stdout", W.HANDLE), ("stderr", W.HANDLE)]


class Process(C.Structure):
    _fields_ = [("process", W.HANDLE), ("thread", W.HANDLE), ("pid", W.DWORD), ("tid", W.DWORD)]


_LOCK, _DESK = threading.Lock(), []


def hidden(cmd, limit):
    """Roda numa area de trabalho que ninguem ve: a placa de video desenha de verdade, mas sem janela nem roubar o foco."""
    user, kernel = C.WinDLL("user32", use_last_error=True), C.WinDLL("kernel32", use_last_error=True)
    user.CreateDesktopW.restype = W.HANDLE
    user.CreateDesktopW.argtypes = [W.LPCWSTR, C.c_void_p, C.c_void_p, W.DWORD, W.DWORD, C.c_void_p]
    kernel.WaitForSingleObject.argtypes = [W.HANDLE, W.DWORD]
    kernel.TerminateProcess.argtypes = [W.HANDLE, W.UINT]
    kernel.CloseHandle.argtypes = [W.HANDLE]
    kernel.GetExitCodeProcess.argtypes = [W.HANDLE, C.POINTER(W.DWORD)]
    name = "saltwick_%d" % os.getpid()
    with _LOCK:   # uma area por execucao, dividida por todos os testes; o Windows a apaga quando este programa termina
        if not _DESK:
            desk = user.CreateDesktopW(name, None, None, 0, 0x10000000, None)
            if not desk:
                raise C.WinError(C.get_last_error())
            _DESK.append(desk)
    start, made = Startup(), Process()
    start.cb, start.desktop = C.sizeof(start), name
    line = C.create_unicode_buffer(subprocess.list2cmdline(cmd))
    if not kernel.CreateProcessW(None, line, None, None, False, 0x08000000, None, ROOT, C.byref(start), C.byref(made)):
        raise C.WinError(C.get_last_error())
    if kernel.WaitForSingleObject(made.process, int(limit * 1000)) != 0:
        kernel.TerminateProcess(made.process, 1)
        kernel.WaitForSingleObject(made.process, 5000)
    code = W.DWORD()
    kernel.GetExitCodeProcess(made.process, C.byref(code))
    kernel.CloseHandle(made.process)
    kernel.CloseHandle(made.thread)
    return code.value


def play(test, args=(), draw=False, limit=120):
    """Um teste; sem draw o jogo roda sem desenhar, bem mais depressa. Devolve (passou, segundos, linhas que interessam,
    pasta das fotos, conferencias)."""
    t = time.time()
    folder = os.path.join(OUT, re.sub(r"\W+", "_", "_".join([test, *args[:1]])))
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(folder)
    log = os.path.join(folder, "log.txt")
    code = hidden([os.path.abspath(GODOT), "--path", os.path.join(ROOT, "game"), "--audio-driver", "Dummy", "--fixed-fps", "60",
                   "--disable-vsync", "--resolution", "1280x720", "--windowed", "--log-file", log, *([] if draw else ["--headless"]),
                   "-s", "res://tests/run.gd", "--", test, folder.replace("\\", "/"), *args], limit)
    text = open(log, encoding="utf-8", errors="replace").read() if os.path.exists(log) else ""
    lines = text.splitlines()
    errors = [i for i, l in enumerate(lines) if "ERROR:" in l and not any(n in l for n in NOISE)]
    told = [l for l in lines if l.startswith("FALHOU")]
    seen = {}   # o mesmo erro no mesmo lugar conta uma vez so
    for i in errors:
        place = next((l.strip() for l in lines[i + 1:i + 6] if "res://" in l), "")
        seen.setdefault((lines[i][:18], place), []).append(lines[i][:220])
    for (_, place), same in seen.items():
        told.append("%s  %s  (%d vezes)" % (same[0], place, len(same)))
    broken = [l for l in told if "Parse Error" in l and "depended" not in l]
    told = broken[:3] or told      # erro de escrita: o resto e consequencia dele
    end = re.search(r"^FIM (\d+) (\d+)", text, re.M)
    if not end:
        told.append("nao terminou em %d s; log em %s" % (limit, log))
    ok = code == 0 and bool(end) and not errors
    return ok, time.time() - t, told, folder, end.group(1) if end else "0"


def private_save():
    os.environ["APPDATA"] = os.path.join(OUT, "appdata")   # user:// dos testes: o save de quem joga nao e tocado
    os.makedirs(os.environ["APPDATA"], exist_ok=True)


def tests(names):
    private_save()
    draw = "--fotos" in names
    names = [n for n in names if n != "--fotos"]
    every = sorted(f[5:-3] for f in os.listdir(os.path.join(ROOT, "game", "tests")) if re.match(r"test_\w+\.gd$", f) and f != "test_fotos.gd")
    for n in names:
        if n.split("/")[0] not in every:
            sys.exit("Teste desconhecido: %s. Existem: %s" % (n, ", ".join(every)))
    names = names or [n for n in every if n not in ("fps", "custo")]
    names = [m for n in names for m in (POSES if n == "poses" else [n])]
    good = True
    with cf.ThreadPoolExecutor(3) as pool:
        jobs = {pool.submit(play, n.split("/")[0], n.split("/")[1:], draw, 240 if n.startswith("poses") else 120): n for n in names}
        for job in cf.as_completed(jobs):
            ok, took, told, _, count = job.result()
            good = good and ok
            print("%-7s %s: %s conferencias (%.0f s)" % ("PASSOU" if ok else "FALHOU", jobs[job], count, took), flush=True)
            for l in told:
                print("   " + l)
    return good


def sheet(folder, words):
    """Junta as fotos de um teste numa so: folha poses/peixe [palavras que o nome deve ter]. So as com defeito: x_."""
    from PIL import Image
    path = os.path.join(OUT, re.sub(r"\W+", "_", folder))
    shots = sorted(f for f in os.listdir(path) if f.endswith(".png") and f != "folha.png" and (not words or any(w in f for w in words)))[:42]
    if not shots:
        sys.exit("Nenhuma foto em " + path)
    cols, w = min(6, len(shots)), 330
    out = Image.new("RGB", (w * cols, w * -(-len(shots) // cols)))
    for i, f in enumerate(shots):
        m = Image.open(os.path.join(path, f)).convert("RGB")
        x, half = m.width // 2, m.height // 2
        out.paste(m.crop((x - half, 0, x + half, m.height)).resize((w, w)), (i % cols * w, i // cols * w))
    out.save(os.path.join(path, "folha.png"))
    print("FOLHA   %s: %s" % (os.path.join(path, "folha.png"), ", ".join(f[:-4] for f in shots)))
    return True


def photos(place, views):
    private_save()
    ok, took, told, folder, _ = play("fotos", [place, *views], True)
    for l in told:
        print("   " + l)
    from PIL import Image
    shots = sorted(f for f in os.listdir(folder) if f.endswith(".png"))
    if shots:
        cols = 1 if len(shots) == 1 else 2 if len(shots) <= 4 else 3
        w = 1920 // cols if cols > 1 else 1280
        h = w * 9 // 16
        sheet = Image.new("RGB", (w * cols, h * ((len(shots) + cols - 1) // cols)))
        for i, f in enumerate(shots):
            sheet.paste(Image.open(os.path.join(folder, f)).convert("RGB").resize((w, h)), (i % cols * w, i // cols * h))
        path = os.path.join(OUT, place.replace("/", "_") + ".png")
        sheet.save(path)
        print("FOTOS   %s (%.0f s): %s" % (path, took, ", ".join(f[:-4] for f in shots)))
    return ok


def main(argv):
    if not argv:
        sys.exit(__doc__)
    what, rest = argv[0], argv[1:]
    if what in ("modelo", "tudo"):
        for script in ("make_textures.py", "make_surfaces.py", "make_prints.py") if what == "tudo" else ():
            if run([sys.executable, "tools/" + script])[0] != 0:
                sys.exit("FALHOU " + script)
        names = pick(rest) if what == "modelo" else list(MODELS)
        with cf.ThreadPoolExecutor(4) as pool:
            if not all(list(pool.map(build, names))):
                return False
        with cf.ThreadPoolExecutor(2) as pool:   # o Godot importa enquanto o Blender confere
            done = pool.submit(bring_in)
            clean = check(names, fresh=what == "modelo")
            return done.result() and clean
    if what == "prop":
        t = time.time()
        code, log = run([BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", "tools/props.py", "--"] + rest)
        print("\n".join(l for l in log.splitlines() if re.match(r"ZFIGHT|FRESTA|PROPS_OK|.*Error|  File .*tools", l)))
        print("FOTOS   build/testes/props.png (%.0f s)" % (time.time() - t))
        return code == 0 and "PROPS_OK" in log
    if what == "fundo":
        code, log = run([BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "-P", "tools/seabed_preview.py", "--"] + rest)
        print("\n".join(l for l in log.splitlines() if re.match(r"ZFIGHT|FRESTA|NAUFRAGIO|FUNDO_OK|.*Error|  File .*tools", l)))
        print("FOTOS   build/testes/fundo_*.png")
        return code == 0 and "FUNDO_OK" in log
    if what in ("conferir", "aceitar"):
        flags = [r for r in rest if r.startswith("--")]
        return check(pick([r for r in rest if not r.startswith("--")] or list(MODELS)), what == "aceitar", "--tudo" in flags)
    if what == "testar":
        return tests(rest)
    if what == "foto":
        return photos(rest[0], rest[1:])
    if what == "folha":
        return sheet(rest[0], rest[1:])
    if what == "importar":
        return bring_in()
    if what == "abrir":
        subprocess.Popen([GODOT, "--path", "game"], cwd=ROOT)
        return True
    sys.exit(__doc__)


if __name__ == "__main__":
    sys.exit(0 if main(sys.argv[1:]) else 1)
