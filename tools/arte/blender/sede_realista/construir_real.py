"""Monta a maquete com personagens realistas. local → teste; blobs_real.json → canvas."""
import json, sys, os, glob, shutil
W = "/home/claude/real/web"; A = "/home/claude/sede"; F = json.load(open(f"{W}/fitas.json")); P = json.load(open(f"{A}/web/sede.json"))["pontos"]; pj = json.load(open(f"{A}/pontos.json")); P.update({k: pj[k] for k in pj if k not in P})
nomes = sorted(os.path.basename(f)[:-5] for f in glob.glob(f"{W}/*.webp")); cb = json.load(open("/home/claude/real/cabecas.json")); P["cab"] = [cb["posto0"][96], cb["posto1"][96], cb["posto2"][96], cb["posto3"][96], cb["jogador"][0], cb["tecnico"][0]]
D = dict(fitas=F, pontos=P, fim=32.9, conversa=24.6)
G = {"b_fundo": [n for n in nomes if n.startswith(("fundo", "extra"))], "b_postos": [n for n in nomes if n.startswith("posto") and n != "poster"], "b_jogador": [n for n in nomes if n.startswith("jogador")], "b_tecnico": [n for n in nomes if n.startswith("tecnico")]}; I = {}; os.makedirs(f"{W}/blocos", exist_ok=True)
for b_, L in G.items():
    o = 0
    with open(f"{W}/blocos/{b_}.webp", "wb") as f:
        for n in L: d = open(f"{W}/{n}.webp", "rb").read(); f.write(d); I[n] = [b_, o, len(d)]; o += len(d)
soltas = ["poster", "bustos"]
if sys.argv[1] == "local": dst = f"{A}/teste"; os.makedirs(f"{dst}/real", exist_ok=True); [shutil.copy(f"{W}/blocos/{n}.webp", f"{dst}/real/") for n in G]; [shutil.copy(f"{W}/{n}.webp", f"{dst}/real/") for n in soltas]; b = {n: f"real/{n}.webp" for n in [*G, *soltas]}
else: b = json.load(open(sys.argv[1])); dst = f"{A}/project"
s = open(f"{A}/fonte/Sede_Realista.html").read(); u = {"b": {n: b[n] for n in G}, "i": I}
s = s.replace("@@dados@@", json.dumps(D, separators=(",", ":"))).replace("@@urls@@", json.dumps(u, separators=(",", ":"))).replace("@@poster@@", b.get("poster", "")).replace("@@bustos@@", b.get("bustos", "")); open(f"{dst}/Sede_Realista.dc.html", "w").write(s); print("ok", dst, len(s) // 1024, "KB", len(nomes), "imagens")
