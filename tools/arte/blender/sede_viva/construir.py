"""Junta fonte + dados + endereços das imagens. Uso: construir.py local | construir.py blobs.json"""
import json, sys, re, os
W = "/home/claude/sede"; modo = sys.argv[1]
d = json.load(open(f"{W}/web/sede.json")); p = json.load(open(f"{W}/pontos.json")); d["pontos"].update(janela=p["janela"], chao_sol=p["chao_sol"])
r = lambda o: round(o, 1) if isinstance(o, float) else [r(x) for x in o] if isinstance(o, list) else {k: r(v) for k, v in o.items()} if isinstance(o, dict) else o
nomes = [f"fundo_{x}" for x in ("dia", "quente", "led")] + [f"{c}{5 if c == 'tec' else i}_{x}" for c in d["clipes"] for i in range(len(d["clipes"][c]["pessoas"])) for x in ("cor", "luz")] + ["poster"]
b = {n: f"web/{n}.webp" for n in nomes + ["rostos", "bustos"]} if modo == "local" else json.load(open(modo))
dest = f"{W}/teste" if modo == "local" else f"{W}/project"; os.makedirs(dest, exist_ok=True)
if modo == "local" and not os.path.exists(f"{dest}/web"): os.symlink(f"{W}/web", f"{dest}/web")
for f in ("Sede_Viva", "Sede_Agenda"):
    s = open(f"{W}/fonte/{f}.html").read()
    s = s.replace("@@dados@@", json.dumps(r(d), separators=(",", ":"))).replace("@@urls@@", json.dumps({n: b[n] for n in nomes}, separators=(",", ":"))).replace("@@poster@@", b["poster"]).replace("@@rostos@@", b["rostos"]).replace("@@bustos@@", b["bustos"])
    assert "@@" not in s; open(f"{dest}/{f}.dc.html", "w").write(s)
print("ok", dest)
