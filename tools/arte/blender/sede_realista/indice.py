"""Junta o índice das fitas e as fichas dos corpos em fitas.json."""
import json, os, glob, numpy as np
from pacote import PASTA, proj
E = {q["id"]: q for q in json.load(open("elenco.json"))}; Q = json.load(open("quem.json")); F = {os.path.basename(f)[5:-5]: json.load(open(f)) for f in glob.glob("web2/fita_*.json")}; YS = [.86, 2.30, 3.74, 5.18, 6.62]
P = {}
for fita, i in Q.items():
    if fita not in F: continue
    d = P.setdefault(i, dict(sexo="feminino" if E[i]["rosto"][0] == "f" else "masculino", tom=[round(x, 4) for x in json.load(open(f"tom_{i}.json"))], cabelo=E[i]["cor"], estilo=E[i]["cabelo"], tecnico=E[i].get("roupa") == "tecnico"))
    if fita.startswith("posto"): d["senta"] = fita; d["cadeira"] = int(fita[5:]) % 4
    elif fita.startswith("volta"): d["volta"] = fita
    else: d["cena"] = fita
v = json.load(open("/home/claude/sede/sede.json")) if os.path.exists("/home/claude/sede/sede.json") else {}
s = open("/home/claude/sede/teste/Sede_Realista.dc.html").read(); pontos = json.JSONDecoder().raw_decode(s[s.index("const D = ") + 10:])[0]["pontos"]
json.dump(dict(escala=1.6, fitas=F, pessoas=P, cadeiras=[proj([.92, y, .9]) for y in YS], cabecas=[proj([1.0, y, 1.33]) for y in YS], bandeiras=[[proj([.092, y + d, z]) for d, z in ((-.46, 2.54), (.46, 2.54), (.46, 1.14), (0, .98), (-.46, 1.14))] for y in (1.57, 4.59)], pontos={k: pontos[k] for k in ("quadro", "vitrine", "mesa", "gestor", "cafe", "bandeira", "janela", "chao_sol")}), open(f"{PASTA}/fitas.json", "w"), separators=(",", ":"))
print({k: {a: b for a, b in p.items() if a in ("senta", "cena", "volta", "cadeira")} for k, p in P.items()}, os.path.getsize(f"{PASTA}/fitas.json"))
for f in glob.glob(f"{PASTA}/*.webp.import"):
    if not os.path.exists(f[:-7]): os.remove(f)
for f in glob.glob(f"{PASTA}/*.webp"): open(f + ".import", "w").write('[remap]\n\nimporter="keep"\n')   # vão no pacote sem recodificar
