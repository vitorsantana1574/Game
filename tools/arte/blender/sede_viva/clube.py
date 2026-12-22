"""Mapa de quem aparece na frente em cada pixel, na pose de base (0 a 5; 255 = ninguém). Usado para recortar uma pessoa sem levar a vizinha."""
import sys, os, shutil; sys.path.insert(0, "/home/claude/sede")
import sala, render, anim, bpy, numpy as np
cena, m = sala.montar(); P = sala.elenco(m); sala.congelar(P)
for i in range(5): P[i].posar(anim.jogando(i, 0))
anim.tecnico(P[5], 0)
S = "/tmp/exrq"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S); render.preparar(cena, 2560, 1440, 12, S); cena.cycles.max_bounces = 0
import json, time, cv2
ng = cena.compositing_node_group
for n in list(ng.nodes):
    if n.bl_idname == "CompositorNodeDenoise" or (n.bl_idname == "CompositorNodeOutputFile" and not n.file_name.startswith("alfa")): ng.nodes.remove(n)
cena.view_layers[0].cycles.denoising_store_passes = False
import OpenEXR
from mathutils import Vector
r = cena.render; LX, LY = 2560, 1440; info = json.load(open("/home/claude/sede/cru/info.json")); saida = {}; t0 = time.time(); cena.cycles.samples = 4; cena.cycles.use_adaptive_sampling = False
grupos = [[x[0] for x in p.partes] + list(p.cab) + ([p.tablet, p.tela_tab] if hasattr(p, "tablet") else []) for p in P]

def fura(nome, atributo=None, inverte=False):   # material que só aparece onde é cor do clube
    mt = bpy.data.materials.new(nome); mt.use_nodes = True; n = mt.node_tree; n.nodes.clear(); o = n.nodes.new("ShaderNodeOutputMaterial"); h = n.nodes.new("ShaderNodeHoldout"); e = n.nodes.new("ShaderNodeEmission")
    x = n.nodes.new("ShaderNodeMixShader"); n.links.new(h.outputs[0], x.inputs[1]); n.links.new(e.outputs[0], x.inputs[2]); n.links.new(x.outputs[0], o.inputs[0]); x.inputs[0].default_value = 1
    if atributo:
        a = n.nodes.new("ShaderNodeAttribute"); a.attribute_name = atributo; m2 = n.nodes.new("ShaderNodeMath"); m2.operation = "SUBTRACT" if inverte else "MULTIPLY"
        if inverte: m2.inputs[0].default_value = 1; n.links.new(a.outputs["Fac"], m2.inputs[1])
        else: n.links.new(a.outputs["Fac"], m2.inputs[0]); m2.inputs[1].default_value = 1
        n.links.new(m2.outputs[0], x.inputs[0])
    return mt
CHEIO, SEM, SO = fura("cheio"), fura("semfaixa", "faixa", True), fura("sofaixa", "faixa")
VIDRO = [o for o in cena.objects if o.type == "MESH" and o.active_material and o.active_material.name.startswith(("vidro", "cristal"))]
for o in VIDRO: o.hide_render = True
dono = {o.name: i for i, g in enumerate(grupos) for o in g}
for o in cena.objects:
    if o.type not in ("MESH", "CURVE") or not o.active_material: continue
    nm = o.active_material.name.split(".")[0]
    if o.name not in dono and nm in ("parede", "friso", "bandeira", "puff"): o.data.materials.clear(); o.data.materials.append(CHEIO)
    elif nm == "roupa" and dono.get(o.name) in (0, 2, 4): o.data.materials.clear(); o.data.materials.append(SEM)
    elif nm == "roupa" and dono.get(o.name) == 3: o.data.materials.clear(); o.data.materials.append(SO)
    else: o.is_holdout = True
def tira():
    bpy.ops.render.render(); return OpenEXR.File(f"{S}/alfa_a.exr").channels()["RGB"].pixels.astype(np.float32)[..., 0]
for g in grupos:
    for o in g: o.hide_render = True
r.use_border = False; cena.cycles.samples = 16; f = tira(); cv2.imwrite("/home/claude/sede/cru/clube_fundo.png", (np.clip(f, 0, 1) * 255).astype(np.uint8)); cena.cycles.samples = 6; print("sala", f.mean(), flush=True)
for nome, q in info["recortes"].items():
    i = int(nome[-1]); c = nome[:-1]
    if i not in (0, 2, 3, 4): continue
    x0, y0, x1, y1 = q["caixa"]; h, w = y1 - y0, x1 - x0
    for k, g in enumerate(grupos):
        for o in g: o.hide_render = k != i
    r.use_border = r.use_crop_to_border = True; r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = x0 / LX, x1 / LX, 1 - y1 / LY, 1 - y0 / LY; L = []
    for k in range(q["n"]):
        P[i].posar(anim.CLIPES[c][0](i, k / q["n"])); a = tira(); b = np.zeros((h, w), np.float32); b[h - a.shape[0]:, :a.shape[1]] = a; L.append((np.clip(b, 0, 1) * 255).astype(np.uint8))
    saida[nome] = np.stack(L); print(nome, saida[nome].mean().round(1), int(time.time() - t0), flush=True)
np.savez_compressed("/home/claude/sede/cru/clube.npz", **saida); print("FIM")
