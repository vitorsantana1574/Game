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
    if o.name not in meus: o.is_holdout = True   # móvel na frente recorta a pessoa
import json, time
ng = cena.compositing_node_group
for n in list(ng.nodes):
    if n.bl_idname == "CompositorNodeDenoise" or (n.bl_idname == "CompositorNodeOutputFile" and not n.file_name.startswith("alfa")): ng.nodes.remove(n)
cena.view_layers[0].cycles.denoising_store_passes = False
import OpenEXR
from mathutils import Vector
r = cena.render; LX, LY = 2560, 1440; info = json.load(open("/home/claude/sede/cru/info.json")); saida = {}; t0 = time.time(); cena.cycles.samples = 4; cena.cycles.use_adaptive_sampling = False
grupos = [[x[0] for x in p.partes] + list(p.cab) + ([p.tablet, p.tela_tab] if hasattr(p, "tablet") else []) for p in P]
for nome, q in info["recortes"].items():
    i = int(nome[-1]); c = nome[:-1]; x0, y0, x1, y1 = q["caixa"]; h, w = y1 - y0, x1 - x0
    for k, g in enumerate(grupos):
        for o in g: o.hide_render = k != i
    r.use_border = r.use_crop_to_border = True; r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = x0 / LX, x1 / LX, 1 - y1 / LY, 1 - y0 / LY
    u = np.zeros((h, w), np.float32)
    for k in range(0, q["n"], 2):
        if c == "tec": anim.tecnico(P[5], k / q["n"])
        else: P[i].posar(anim.CLIPES[c][0](i, k / q["n"]))
        bpy.ops.render.render(); a = OpenEXR.File(f"{S}/alfa_a.exr").channels()["RGB"].pixels.astype(np.float32)[..., 0]; b = np.zeros((h, w), np.float32); b[h - a.shape[0]:, :a.shape[1]] = a; u = np.maximum(u, b)
    saida[nome] = (u > .3).astype(np.uint8); print(nome, int(time.time() - t0), flush=True)
np.savez_compressed("/home/claude/sede/cru/silhueta.npz", **saida); print("FIM")
