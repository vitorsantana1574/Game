"""Retratos em alta dos cinco titulares e do técnico (fundo transparente), para a ficha e a agenda."""
import sys, os, shutil; sys.path.insert(0, "/home/claude/sede")
import sala, render, anim, bpy, numpy as np
from mathutils import Vector
import cv2
N = int(os.environ.get("N", 480)); AM = int(os.environ.get("AM", 64)); so = os.environ.get("SO")
cena, m = sala.montar(); P = sala.elenco(m); sala.congelar(P)
S = "/tmp/exrr"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S); render.preparar(cena, N, N, AM, S)
for i in range(5): P[i].posar(anim.jogando(i, 0))
anim.tecnico(P[5], 0); bpy.context.view_layer.update()
cam = cena.camera; cam.data.type = "PERSP"; cam.data.lens = 85; cam.data.sensor_width = 36; cam.data.shift_x = cam.data.shift_y = 0; cam.data.clip_start = .05; cam.data.dof.use_dof = False
def luz(n, tam, w, cor):
    d = bpy.data.lights.new(n, "AREA"); d.size = tam; d.energy = w; d.color = cor; o = bpy.data.objects.new(n, d); cena.collection.objects.link(o); o.lightgroup = "lamp"; o.visible_camera = False; return o
A, B, C = luz("chave", .9, 17, (1, .90, .80)), luz("contra", .5, 30, (.75, .9, 1)), luz("enche", 1.4, 6, (.8, .9, 1))
meus = [{x[0].name for x in p.partes} | {o.name for o in p.cab} for p in P]
def olha(o, de, para): o.location = de; o.rotation_euler = (para - de).to_track_quat("-Z", "Y").to_euler()
for i, p in enumerate(P):
    if so and str(i) not in so.split(","): continue
    for o in cena.objects:
        if o.type == "MESH": o.visible_camera = o.name in meus[i]
    c = [o for o in p.cab][0]; bb = [c.matrix_world @ Vector(v) for v in c.bound_box]; ce = sum(bb, Vector()) / 8
    fr = (c.matrix_world.to_3x3() @ Vector((1, 0, 0))).normalized(); fr.z = 0; fr.normalize(); la = Vector((-fr.y, fr.x, 0)); up = Vector((0, 0, 1))
    alvo = ce - up * .07 + fr * .02
    olha(cam, alvo + fr * 1.55 - la * .62 + up * .06, alvo)
    olha(A, ce + fr * 1.1 + la * .9 + up * .8, ce); olha(B, ce - fr * .9 - la * .8 + up * .7, ce); olha(C, ce + fr * 1.3 - la * 1.2, ce)
    bpy.ops.render.render(); r = render.ler(S); a = np.clip(r["alfa"][..., :1], 0, 1)
    x = r["dia"] * .25 + r["lamp"] + r["led"] * np.array((.07, .95, .42)) * .5 + r["tela"] * .5
    y = np.clip(render.tom(x, float(os.environ.get("EXP", 1))), 0, 1); y = np.where(a > .003, y, 0)
    cv2.imwrite(f"/home/claude/sede/cru/retrato{i}.png", (np.concatenate([y[..., ::-1], a], 2) * 255).astype("uint8")); print("retrato", i, flush=True)
