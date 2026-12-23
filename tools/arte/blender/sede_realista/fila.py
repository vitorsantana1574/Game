"""Fila de trabalhos: dois por vez, cada um espera os arquivos de que depende."""
import subprocess, time, os
P9 = [f"posto{i}" for i in range(9)]; J = []
def j(nome, cmd, pede, faz): J.append(dict(n=nome, c=cmd, p=pede, f=faz, h=None, ok=False))
C = lambda p: f"cache/{p}.ok"
j("extras", "python3 grava.py extras", [C("jogador")], "quadros/extras.ok"); j("vazio", "python3 grava.py vazio", [C("jogador")], "quadros/vazio.ok")
for p in ("jogador", "tecnico"): j("g_" + p, f"python3 grava.py {p}", [C(p)], f"quadros/{p}.ok")
for p in P9[:4]: j("g_" + p, f"python3 grava.py {p}", [C(p)], f"quadros/{p}.ok")
for p in P9[4:]: j("s_" + p, f"python3 simula.py {p} && python3 alisa_pano.py {p}", [C("jogador")], C(p)); j("g_" + p, f"python3 grava.py {p}", [C(p)], f"quadros/{p}.ok")
j("clube", "python3 clube_real.py", ["quadros/vazio.ok"], "quadros/clube.ok"); j("camera", "python3 camera.py", ["quadros/vazio.ok"], "cache/camera.ok")
j("s_volta", "python3 simula.py volta && python3 alisa_pano.py volta", ["quadros/vazio.ok"], C("volta")); j("g_volta", "python3 grava.py volta", [C("volta")], "quadros/volta.ok")
for p in ("tecnica", "jogadora"): j("s_" + p, f"python3 simula.py {p} && python3 alisa_pano.py {p}", ["quadros/vazio.ok"], C(p))
for p in ("tecnica", "jogadora"): j("g_" + p, f"python3 grava.py {p}", [C(p)], f"quadros/{p}.ok")
for p in ("voltaa",): j("s_" + p, f"python3 simula.py {p} && python3 alisa_pano.py {p}", ["quadros/vazio.ok"], C(p)); j("g_" + p, f"python3 grava.py {p}", [C(p)], f"quadros/{p}.ok")
for x in J: x["ok"] = os.path.exists(x["f"])
while not all(x["ok"] for x in J):
    for x in J:
        if x["h"] and x["h"].poll() is not None:
            r = x["h"].returncode; x["h"] = None; t = open(f"log_{x['n']}.txt").read(); bom = r == 0 and ("FIM" in t or x["n"] == "camera"); x["ok"] = bom; print(time.strftime("%H:%M"), x["n"], "ok" if bom else "FALHOU", flush=True)
            if bom: open(x["f"], "w").close()
            else: x["tent"] = x.get("tent", 0) + 1
    fora = sum(1 for x in J if x["h"]); fora += len(subprocess.run("pgrep -f 'simula.py (jogador|tecnico)$'", shell=True, capture_output=True, text=True).stdout.split()) - 0 if os.path.exists("primeiras") else 0
    for x in J:
        if fora >= 2: break
        if not x["ok"] and not x["h"] and x.get("tent", 0) < 2 and all(os.path.exists(q) for q in x["p"]): x["h"] = subprocess.Popen(x["c"], shell=True, stdout=open(f"log_{x['n']}.txt", "w"), stderr=subprocess.STDOUT); fora += 1; print(time.strftime("%H:%M"), x["n"], "começou", flush=True)
    time.sleep(3)
print("FILA PRONTA", flush=True)
