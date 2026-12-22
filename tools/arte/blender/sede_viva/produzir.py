"""Renderiza o fundo e os recortes animados. Saída: /home/claude/sede/cru/*.npz (linear, 4 grupos)."""
import sys, time, os, shutil, json; sys.path.insert(0, "/home/claude/sede")
import sala, render, anim, bpy, numpy as np
from bpy_extras.object_utils import world_to_camera_view as proj
from mathutils import Vector
LX, LY = 2560, 1440
CRU = "/home/claude/sede/cru"; os.makedirs(CRU, exist_ok=True); t0 = time.time()
cena, m = sala.montar(); P = sala.elenco(m); sala.congelar(P)
for mt in bpy.data.materials:
    if mt.name.startswith(("jan", "lamp_fraca", "led_fraco", "tela", "nbe", "tabt", "ceu", "predio")): mt.cycles.emission_sampling = "NONE"
S = "/tmp/exrp"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S); render.preparar(cena, LX, LY, 96, S)
r = cena.render; cam = cena.camera; bpy.context.view_layer.update()
def tela(v): q = proj(cena, cam, Vector(v)); return q.x * LX, (1 - q.y) * LY
def borda(b):
    x0, y0, x1, y1 = b; r.use_border = r.use_crop_to_border = True
    r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = x0 / LX, x1 / LX, 1 - y1 / LY, 1 - y0 / LY
def dispara(): bpy.ops.render.render(); return render.ler(S)
def guarda(n, k): np.savez(f"{CRU}/{n}.npz", **{g: v.astype(np.float16) for g, v in k.items()})
def base():
    for i in range(5): P[i].posar(anim.jogando(i, 0))
    anim.tecnico(P[5], 0)
# pontos úteis para a interface
info = {"tam": [LX, LY], "cab": [tela(p.origem + p.r["cab"] + [0, 0, .25]) for p in P], "corpo": [tela(p.origem + p.r["peito"]) for p in P],
        "mon": [tela((1.80, y, 1.23)) for y in sala.PY], "quadro": tela((2.28, sala.W, 1.62)), "vitrine": tela((7.05, sala.W - .3, 1.5)), "mesa": tela((4.75, 4.75, .8)), "gestor": tela((7.45, 1.5, .8)), "cafe": tela((5.1, sala.W - .3, .85)), "bandeira": tela((.1, 4.59, 1.9)), "recortes": {}}
def caixa_de(p, f, n):
    xs, ys = [], []
    for q in range(0, n, 2):
        f(q / n)
        for o, *_ in p.partes:
            c = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", c); c = c.reshape(-1, 3)[::97]
            for v in c: a = tela(v); xs.append(a[0]); ys.append(a[1])
        for o in p.cab[:1]:
            for v in o.bound_box: a = tela(o.matrix_world @ Vector(v)); xs.append(a[0]); ys.append(a[1])
    f2 = lambda v, c: int(c(v / 4)) * 4
    return [f2(min(xs) - 24, np.floor), f2(min(ys) - 30, np.floor), f2(max(xs) + 24, np.ceil), f2(max(ys) + 16, np.ceil)]
fila = []
base()
b = caixa_de(P[5], lambda q: anim.tecnico(P[5], q), 40); fila.append(("tec", 5, 40, b))
for c, (f, n) in anim.CLIPES.items():
    for i in range(5): base(); fila.append((c, i, n, caixa_de(P[i], lambda q, i=i, f=f: P[i].posar(f(i, q)), n)))
for c, i, n, b in fila: info["recortes"][f"{c}{i}"] = {"n": n, "caixa": b}
json.dump(info, open(f"{CRU}/info.json", "w")); print("fila", [(c, i, n, b[2] - b[0], b[3] - b[1]) for c, i, n, b in fila], flush=True)
if os.environ.get("TESTE"):
    base(); cena.cycles.samples = 40; borda([420, 480, 1420, 980]); guarda("teste", dispara()); sys.exit()
if not os.path.exists(f"{CRU}/fundo.npz"):
    base(); r.use_border = False; guarda("fundo", dispara()); print("fundo", time.time() - t0, flush=True)
cena.cycles.samples = 32
ordem = sorted(fila, key=lambda x: ["joga", "tec", "festa", "cansa"].index(x[0]))
for c, i, n, b in ordem:
    if os.path.exists(f"{CRU}/{c}{i}.npz"): continue
    base(); borda(b); q = []; a = time.time()
    for k in range(n):
        if c == "tec": anim.tecnico(P[5], k / n)
        else: P[i].posar(anim.CLIPES[c][0](i, k / n))
        q.append(dispara())
    guarda(f"{c}{i}", {g: np.stack([x[g] for x in q]) for g in render.GRUPOS}); print(c, i, n, "%.1f s/quadro" % ((time.time() - a) / n), "total", int(time.time() - t0), flush=True)
if not os.path.exists(f"{CRU}/vazio.npz"):   # sala sem ninguém: qualquer pessoa pode sentar em qualquer cadeira
    for p in P:
        for o in [x[0] for x in p.partes] + list(p.cab) + ([p.tablet, p.tela_tab] if hasattr(p, "tablet") else []): o.hide_render = True
    cena.cycles.samples = 96; r.use_border = False; guarda("vazio", dispara()); print("vazio", time.time() - t0, flush=True)
print("FIM", time.time() - t0, flush=True)
