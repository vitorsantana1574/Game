"""Grava os quadros de cada pessoa em grupos de luz, na escala 1,5 (cena de 3840 × 2160). Continua de onde parou.
uso: grava.py vazio | jogador | tecnico | posto0..3 [parte n]"""
import sys, os, shutil, numpy as np, json, time
import cenario as c, bpy
sys.path.insert(0, "/home/claude/sede"); import render
from bpy_extras.object_utils import world_to_camera_view as w2c
from mathutils import Vector
papel = sys.argv[1]; parte, partes = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1); E = 1.25; LX, LY = 3200, 1800; O = f"quadros/{papel}"; os.makedirs(O, exist_ok=True); F = 24
LISTA = {"jogador": list(range(0, 96, 2)) + list(range(96, 570)) + list(range(570, 792, 2)), "tecnico": list(range(0, 206, 2)) + list(range(206, 396)) + list(range(396, 792, 2))}
cena, m, viv, ob = c.monta([] if papel in ("vazio", "extras") else [papel]); S = f"/tmp/exg_{papel}{parte}"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S)
render.preparar(cena, LX, LY, 10, S); r = cena.render; cy = cena.cycles; cy.use_adaptive_sampling = False; cy.samples = 10 if papel not in ("vazio", "extras") else 64; cy.diffuse_bounces = 1; cy.glossy_bounces = 1; cy.max_bounces = 3; cy.transmission_bounces = 2
for x in bpy.data.materials:
    if x.node_tree:
        for n in x.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED" and not n.inputs["Subsurface Weight"].is_linked: n.inputs["Subsurface Weight"].default_value = 0
def some(L, x=True): [setattr(o, "hide_render", x) for o in L]
def tira(caixa):
    x0, y0, x1, y1 = caixa; r.use_border = r.use_crop_to_border = True; r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = (x0 + .01) / LX, (x1 + .01) / LX, 1 - (y1 - .01) / LY, 1 - (y0 - .01) / LY; bpy.ops.render.render(); return render.ler(S)
def guarda(arq, R, caixa): np.savez(arq, dia=R["dia"].astype(np.float16), quente=(R["lamp"] + R["tela"]).astype(np.float16), led=R["led"].astype(np.float16), alfa=np.clip(R["alfa"][..., 0], 0, 1).astype(np.float16), caixa=np.array(caixa))
def limites(P, mx=20, my=16):
    u = np.array([w2c(cena, cena.camera, Vector(p.tolist()))[:2] for p in P]); X = u[:, 0] * LX; Y = (1 - u[:, 1]) * LY; f = lambda v, q: int(q * np.floor(v / q)); return [max(0, f(X.min() - mx, 4)), max(0, f(Y.min() - my, 4)), min(LX, f(X.max() + mx, 4) + 4), min(LY, f(Y.max() + my, 4) + 4)]
moveis = ob["cadeira"] + ob["caneca"] + ob["tablet"]
if papel in ("vazio", "extras"):
    if papel == "vazio": some(moveis); r.use_border = False; bpy.ops.render.render(); guarda("quadros/vazio.npz", render.ler(S), [0, 0, LX, LY])
    else:
        ex = np.load("cache/jogador.npz")["ext"]; some(ob["tablet"]); c.poe_objetos(ob, ex[200], None); some(ob["caneca"]); C = [o.matrix_world @ v.co for o in ob["cadeira"] for v in o.data.vertices[:][::23]]; cx = limites(np.array([list(p) for p in C]), 40, 40); guarda("quadros/cadeira.npz", tira(cx), cx)
        some(ob["caneca"], False); some(ob["cadeira"]); c.poe_objetos(ob, ex[0], None); C = [o.matrix_world @ v.co for o in ob["caneca"] for v in o.data.vertices[:][::5]]; cx = limites(np.array([list(p) for p in C]), 24, 24); guarda("quadros/caneca.npz", tira(cx), cx)
    if papel == "extras":
        CB = {}
        for p in ("jogador", "tecnico", "posto0", "posto1", "posto2", "posto3"):
            z = np.load(f"cache/{p}.npz"); k = [n for n in z.files if "olho" in n]; o = (z[k[0]].mean(1) + z[k[1]].mean(1)) / 2 + z["cab"][:, :3, :3] @ np.array([0, .05, .07]); u = np.array([w2c(cena, cena.camera, Vector(x.tolist()))[:2] for x in o]); CB[p] = [[round(float(x * 2560), 1), round(float((1 - y) * 1440), 1)] for x, y in u]
        json.dump(CB, open("cabecas.json", "w"))
    print("FIM"); sys.exit()
v = viv[papel]; L = LISTA.get(papel) or list(range(96, 192, 2)); L = L[parte::partes]; t0 = time.time(); k = 0
if papel.startswith("posto"): some(moveis)
elif papel == "tecnico": some(ob["cadeira"] + ob["caneca"])
else: some(ob["tablet"])
for q in L:
    arq = f"{O}/{q:04d}.npz"
    if os.path.exists(arq): continue
    v.poe(q); ex = v.d["ext"][q]; c.poe_objetos(ob, ex if papel == "jogador" else None, ex if papel == "tecnico" else None); bpy.context.view_layer.update(); P = [v.d[o.name][q][::11] for o in v.obs]; P[0] = np.concatenate([P[0], v.d["cab"][q][:3, 3][None] * 0 + P[1].mean(0)[None] + [0, 0, .17]])
    t = q / F
    if papel == "jogador" and t < 7.0: P.append(np.array([list(o.matrix_world @ x.co) for o in ob["cadeira"] for x in o.data.vertices[:][::61]]))
    if papel == "jogador" and t >= 11.0: P.append(ex[:3][None] + [0, 0, .04])
    if papel == "tecnico": P.append(ex[9:12][None] + np.array([[.12, .1, 0], [-.12, -.1, 0], [.12, -.1, 0], [-.12, .1, 0]]))
    cx = limites(np.concatenate(P)); guarda(arq + ".tmp.npz", tira(cx), cx); os.rename(arq + ".tmp.npz", arq); k += 1
    if k % 10 == 0 or k == 1: print(papel, q, cx, "%.2f s/quadro" % ((time.time() - t0) / k), flush=True)
print("FIM", flush=True)
