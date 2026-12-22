"""Mapa de quem aparece na frente em cada pixel, na pose de base (0 a 5; 255 = ninguém). Usado para recortar uma pessoa sem levar a vizinha."""
import sys, os, shutil; sys.path.insert(0, "/home/claude/sede")
import sala, render, anim, bpy, numpy as np
cena, m = sala.montar(); P = sala.elenco(m); sala.congelar(P)
for i in range(5): P[i].posar(anim.jogando(i, 0))
anim.tecnico(P[5], 0)
S = "/tmp/exrq"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S); render.preparar(cena, 2560, 1440, 12, S); cena.cycles.max_bounces = 0
CORES = [(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0), (0, 1, 1), (1, 0, 1)]; meus = set()
for i, p in enumerate(P):
    e = sala.emis(f"id{i}", CORES[i], 1)
    for o in [x[0] for x in p.partes] + list(p.cab) + ([p.tablet, p.tela_tab] if hasattr(p, "tablet") else []):
        o.data = o.data.copy() if o.data.users > 1 else o.data; o.data.materials.clear(); o.data.materials.append(e); o.lightgroup = "dia"; meus.add(o.name)
for o in cena.objects:
    if o.name not in meus: o.hide_render = True
bpy.ops.render.render(); r = render.ler(S); d = r["dia"]; a = r["alfa"][..., 0]
q = np.stack([np.abs(d - np.array(c)).sum(-1) for c in CORES], -1).argmin(-1).astype(np.uint8); q[a < .35] = 255
np.save("/home/claude/sede/cru/quem.npy", q); print("quem", [(q == i).sum() for i in range(6)])
