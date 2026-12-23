"""Grava os quadros de cada pessoa em grupos de luz, na escala 1,6 (cena de 4096 × 2304). Continua de onde parou.
uso: grava.py vazio | jogador | tecnico | posto0..3 [parte n]"""
import sys, os, shutil, numpy as np, json, time
import cenario as c, bpy
sys.path.insert(0, "/home/claude/sede"); import render
from bpy_extras.object_utils import world_to_camera_view as w2c
from mathutils import Vector
papel = sys.argv[1]; parte, partes = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1); E = 1.6; LX, LY = 4096, 2304; O = f"quadros/{papel}"; os.makedirs(O, exist_ok=True); F = 24
BASE = {"volta": "jogador", "voltaa": "jogador", "jogadora": "jogador", "tecnica": "tecnico"}.get(papel, papel)
LISTA = {"jogador": list(range(0, 96, 2)) + list(range(96, 570)) + list(range(570, 792, 2)), "tecnico": list(range(0, 206, 2)) + list(range(206, 396)) + list(range(396, 792, 2))}
cena, m, viv, ob = c.monta([] if papel in ("vazio", "extras") else [papel]); S = f"/tmp/exg_{papel}{parte}"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S)
render.preparar(cena, LX, LY, 10, S); r = cena.render; cy = cena.cycles; cy.use_adaptive_sampling = False; cy.samples = int(os.environ.get('AM', 8)) if papel not in ("vazio", "extras") else 32; cy.diffuse_bounces = 1; cy.glossy_bounces = 1; cy.max_bounces = 3; cy.transmission_bounces = 2
# máscara de pele e cabelo, para o jogo trocar o tom de cada pessoa
vl = cena.view_layers[0]; av = vl.aovs.add(); av.name = "mascara"; av.type = "VALUE"
for x in bpy.data.materials:
    k = 1. if x.name.split(".")[0].endswith("_pele") else -1. if x.name.split(".")[0].endswith("_cabelo") else 0.
    if x.node_tree and k: o = x.node_tree.nodes.new("ShaderNodeOutputAOV"); o.aov_name = "mascara"; o.inputs["Value"].default_value = k
ng = cena.compositing_node_group; rl = [n for n in ng.nodes if n.bl_idname == "CompositorNodeRLayers"][0]; fo = ng.nodes.new("CompositorNodeOutputFile"); fo.directory = S; fo.file_name = "masc_"; fo.format.media_type = "IMAGE"; fo.format.file_format = "OPEN_EXR"; fo.format.color_mode = "RGB"; fo.format.color_depth = "16"; fo.file_output_items.new("RGBA", "a"); ng.links.new(rl.outputs["mascara"], fo.inputs[0])
def masc(): import OpenEXR; return OpenEXR.File(f"{S}/masc_a.exr").channels()["RGB"].pixels.astype(np.float32)[..., 0]
for x in bpy.data.materials:
    if x.node_tree:
        for n in x.node_tree.nodes:
            if n.type == "BSDF_PRINCIPLED" and not n.inputs["Subsurface Weight"].is_linked: n.inputs["Subsurface Weight"].default_value = 0
def some(L, x=True): [setattr(o, "hide_render", x) for o in L]
def tira(caixa):
    x0, y0, x1, y1 = caixa; r.use_border = r.use_crop_to_border = True; r.border_min_x, r.border_max_x, r.border_min_y, r.border_max_y = (x0 + .01) / LX, (x1 + .01) / LX, 1 - (y1 - .01) / LY, 1 - (y0 - .01) / LY; bpy.ops.render.render(); return render.ler(S)
def guarda(arq, R, caixa): np.savez(arq, dia=R["dia"].astype(np.float16), quente=(R["lamp"] + R["tela"]).astype(np.float16), led=R["led"].astype(np.float16), alfa=np.clip(R["alfa"][..., 0], 0, 1).astype(np.float16), masc=np.clip(masc(), -1, 1).astype(np.float16), caixa=np.array(caixa))
def limites(P, mx=20, my=16):
    u = np.array([w2c(cena, cena.camera, Vector(p.tolist()))[:2] for p in P]); X = u[:, 0] * LX; Y = (1 - u[:, 1]) * LY; f = lambda v, q: int(q * np.floor(v / q)); return [max(0, f(X.min() - mx, 4)), max(0, f(Y.min() - my, 4)), min(LX, f(X.max() + mx, 4) + 4), min(LY, f(Y.max() + my, 4) + 4)]
t_ini = time.time(); moveis = ob["cadeira"] + ob["caneca"] + ob["tablet"]
if papel in ("vazio", "extras"):
    if papel == "vazio":   # em seis partes com sobreposição: cabe na memória e não deixa emenda
        some(moveis); K = ("dia", "quente", "led", "alfa", "masc"); T = {k: np.zeros((LY, LX) + ((3,) if k in K[:3] else ()), np.float32) for k in K}; PE = np.zeros((LY, LX), np.float32); B = 48; os.makedirs("quadros/partes", exist_ok=True)
        for j in range(2):
            for i in range(3):
                x0, x1, y0, y1 = max(0, i * LX // 3 // 4 * 4 - B), min(LX, (i + 1) * LX // 3 // 4 * 4 + B), max(0, j * LY // 2 - B), min(LY, (j + 1) * LY // 2 + B); arq = f"quadros/partes/v{j}{i}.npz"
                if not os.path.exists(arq): guarda(arq + ".tmp.npz", tira([x0, y0, x1, y1]), [x0, y0, x1, y1]); os.rename(arq + ".tmp.npz", arq); print("parte", j, i, "%.0fs" % (time.time() - t_ini), flush=True)
                z = np.load(arq); h, w = z["dia"].shape[:2]; yy, xx = np.arange(h)[:, None], np.arange(w)[None]; p = np.minimum(np.minimum(xx + (999 if x0 == 0 else 1), (w - xx) + (999 if x1 == LX else 0)), np.minimum(yy + (999 if y0 == 0 else 1), (h - yy) + (999 if y1 == LY else 0))); p = np.clip(p / (2 * B), .001, 1).astype(np.float32)
                for k in K: T[k][y0:y1, x0:x1] += z[k].astype(np.float32) * (p[..., None] if k in K[:3] else p)
                PE[y0:y1, x0:x1] += p
        np.savez("quadros/vazio.npz", caixa=np.array([0, 0, LX, LY]), **{k: (v / (PE[..., None] if v.ndim == 3 else PE)).astype(np.float16) for k, v in T.items()})
    else:
        ex = np.load("cache/jogador.npz")["ext"]; some(ob["tablet"]); c.poe_objetos(ob, ex[200], None); some(ob["caneca"]); C = [o.matrix_world @ v.co for o in ob["cadeira"] for v in o.data.vertices[:][::23]]; cx = limites(np.array([list(p) for p in C]), 40, 40); guarda("quadros/cadeira.npz", tira(cx), cx)
        c.poe_objetos(ob, ex[0], None); C = [o.matrix_world @ v.co for o in ob["cadeira"] for v in o.data.vertices[:][::23]]; cx = limites(np.array([list(p) for p in C]), 40, 40); guarda("quadros/cadeira_reta.npz", tira(cx), cx)
        some(ob["caneca"], False); some(ob["cadeira"]); c.poe_objetos(ob, ex[0], None); C = [o.matrix_world @ v.co for o in ob["caneca"] for v in o.data.vertices[:][::5]]; cx = limites(np.array([list(p) for p in C]), 24, 24); guarda("quadros/caneca.npz", tira(cx), cx)
    if papel == "extras": c.poe_objetos(ob, ex[640], None); C = [o.matrix_world @ v.co for o in ob["caneca"] for v in o.data.vertices[:][::5]]; cx = limites(np.array([list(p) for p in C]), 24, 24); guarda("quadros/caneca_mesa.npz", tira(cx), cx)
    print("FIM"); sys.exit()
v = viv[papel]; L = [int(x) for x in os.environ["SO"].split(",")] if "SO" in os.environ else (list(range(255)) if papel.startswith("volta") else LISTA.get(BASE)) or list(range(96, 192, 2)); L = L[parte::partes]; t0 = time.time(); k = 0
if papel.startswith("posto"): some(moveis)
elif BASE == "tecnico": some(ob["cadeira"] + ob["caneca"])
else: some(ob["tablet"] + (ob["caneca"] if papel.startswith("volta") else []))
for q in L:
    arq = f"{O}/{q:04d}.npz"
    if os.path.exists(arq): continue
    v.poe(q); ex = v.d["ext"][q]; c.poe_objetos(ob, ex if BASE == "jogador" else None, ex if BASE == "tecnico" else None); bpy.context.view_layer.update(); P = [v.d[o.name][q][::11] for o in v.obs]; P[0] = np.concatenate([P[0], v.d["cab"][q][:3, 3][None] * 0 + P[1].mean(0)[None] + [0, 0, .17]])
    t = q / F
    if BASE == "jogador" and (t > 7.9 if papel.startswith("volta") else t < 7.0): P.append(np.array([list(o.matrix_world @ x.co) for o in ob["cadeira"] for x in o.data.vertices[:][::61]]))
    if BASE == "jogador" and t >= 11.0 and not papel.startswith("volta"): P.append(ex[:3][None] + [0, 0, .04])
    if BASE == "tecnico": P.append(ex[9:12][None] + np.array([[.12, .1, 0], [-.12, -.1, 0], [.12, -.1, 0], [-.12, .1, 0]]))
    cx = limites(np.concatenate(P)); guarda(arq + ".tmp.npz", tira(cx), cx); os.rename(arq + ".tmp.npz", arq); k += 1
    if k % 10 == 0 or k == 1: print(papel, q, cx, "%.2f s/quadro" % ((time.time() - t0) / k), flush=True)
print("FIM", flush=True)
