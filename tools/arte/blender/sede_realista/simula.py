"""Anima e simula o tecido de uma pessoa. Grava as malhas quadro a quadro (sem subdivisão) em cache/<nome>.npz.
uso: simula.py <papel> [t0 t1]   papel: jogador | tecnico | posto0..posto3"""
import bpy, sys, numpy as np, time, os, math, json
import pessoa, gente, movim as mv, papeis, suaviza, roteiro as r
from mathutils import Matrix
papel = sys.argv[1]; FPS = r.FPS; SUB = 1
QUEM = json.load(open("quem.json")); ident = QUEM[papel]
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
G = pessoa.Gente(ident); rig = G.rig; e = mv.Esq(rig); e.boca = G.J["mouth"] + np.array([0, -.026, 0]); s = bpy.context.scene; s.render.fps = FPS
if papel in ("jogador", "jogadora"): A = suaviza.Suave(papeis.Jogador(e), suaviza.TROCAS["jogador"]); em = A.em; T0, T1 = 0., papeis.DUR; pre = 0
elif papel in ("tecnico", "tecnica"): A = suaviza.Suave(papeis.Tecnico(e), suaviza.TROCAS["tecnico"]); em = A.em; T0, T1 = 0., papeis.DUR; pre = 0
elif papel in ("volta", "voltaa"): import volta; A = suaviza.Suave(volta.Volta(e), suaviza.TROCAS["volta"], t1=volta.DUR_V); em = A.em; T0, T1 = 0., volta.DUR_V; pre = 0
else:
    k = int(papel[-1]); A = papeis.Jogador(e); base = np.array([.92, [.86, 2.30, 3.74, 5.18][k % 4]]); dy = np.array([0, base[1] - papeis.POSTO[1], 0])
    def em(t):
        L, Gx, P, pr = A.em((t + k * 1.1) % 4.); return L, Gx, P + dy, pr
    T0, T1, pre = 0., 8., 0
if len(sys.argv) > 3: T0, T1 = float(sys.argv[2]), float(sys.argv[3])
n = int(round((T1 - T0) * FPS)); PRE = 44; PROVA = [float(x) for x in os.environ["PROVA"].split(",")] if "PROVA" in os.environ else None
# colisores: corpo para a calça; corpo com o quadril mais largo (já de calça) para a camisa
G.base.hide_viewport = False; COL = {}
for nm, folga in (("calca", 0.), ("camisa", .013)):
    cm = pessoa.sub(G.base, G.gr["body"][(G.V[G.gr["body"], 2] < G.J["neck"][2] + .03) & (np.abs(G.V[G.gr["body"], 0]) < (.46 if not G.mulher else G.J["l-elbow"][0] - .015))], "colisor_" + nm); v = gente.verts(cm).copy(); nn = pessoa.normais(cm).copy(); nn = pessoa.alisa(nn, pessoa.vizinhos(cm), 6); nn /= np.linalg.norm(nn, axis=1)[:, None]; w = 1 - pessoa.suave(G.J["l-upper-leg"][2] + .10, G.J["l-upper-leg"][2] + .19, v[:, 2]); pessoa.poe(cm, v + nn * (folga * w * (np.abs(v[:, 0]) < .3))[:, None]); a = cm.modifiers.new("rig", "ARMATURE"); a.object = rig; cm.parent = rig; cm.modifiers.new("col", "COLLISION"); q = cm.collision; q.thickness_outer = .0035; q.thickness_inner = .02; q.cloth_friction = 6 if not G.mulher else 2; q.damping = .4; c = bpy.data.collections.new("c_" + nm); c.objects.link(cm); COL[nm] = c; s.collection.children.link(c) if 0 else None
G.base.hide_viewport = True
def pano(o, tens, dobra, massa, pino, qual):
    c = o.modifiers.new("pano", "CLOTH"); q = c.settings; q.quality = int(os.environ.get('QT', 10)); q.mass = massa; q.tension_stiffness = q.compression_stiffness = tens; q.shear_stiffness = tens * .5; q.bending_stiffness = dobra; q.tension_damping = q.compression_damping = 8; q.shear_damping = 5; q.bending_damping = 2.; q.air_damping = 3.; q.bending_model = "ANGULAR"; q.vertex_group_mass = "pino"; q.pin_stiffness = pino; k = c.collision_settings; k.use_collision = True; k.distance_min = .0035; k.collision_quality = 3; k.use_self_collision = False; k.collection = COL[qual]; c.point_cache.frame_start = 1; c.point_cache.frame_end = PRE + n + 2
    # ordem: rig, pano, resto
    bpy.context.view_layer.objects.active = o
    while o.modifiers.find("pano") > 1: bpy.ops.object.modifier_move_up(modifier="pano")
    for m in o.modifiers:
        if m.type in ("SUBSURF", "SOLIDIFY"): m.show_viewport = False
if not PROVA: pano(G.camisa, 10, .45, .24, .42, "camisa"); pano(G.calca, 15, 1.2, .34, .6, "calca")
s.frame_start, s.frame_end = 1, PRE + n + 2
L0, G0, P0, _ = em(T0); Rz = {nm: G0[k] for k, nm in enumerate(e.nomes)}
def aplica(f):
    if f <= PRE:   # do repouso até a primeira pose
        w = r.sv(2, PRE - 8, f); Gx = np.stack([r.slerp(np.eye(3) if 0 else r.Z(0), g, w) for g in G0]); P = np.zeros_like(P0); raiz = e.H[0] * (1 - w) + P0[0] * w
        for k, p in enumerate(e.pai): P[k] = raiz if p < 0 else P[p] + Gx[p] @ (e.H[k] - e.H[p])
    else: _, Gx, P, pr = em(T0 + (f - PRE - 1) / FPS)
    e.aplica(rig, Gx, P); return Gx, P
objs = [o for o in G.obj if o is not G.fios]; print([o.name for o in objs], flush=True); OUT = {o.name: [] for o in objs}; CAB = []; EXT = []
VIZ = {o.name: pessoa.vizinhos(o) for o in (G.camisa, G.calca)}; BOR = {}
for o in (G.camisa, G.calca): b = np.zeros(len(o.data.vertices), bool); b[pessoa.borda(o)] = 1; BOR[o.name] = b
t0 = time.time(); dg = bpy.context.evaluated_depsgraph_get(); ih = e.i["head"]
if PROVA:
    for m in [m for o in (G.camisa, G.calca) for m in o.modifiers if m.type in ("SUBSURF", "SOLIDIFY")]: m.show_viewport = False
for f in (range(1, PRE + n + 1) if not PROVA else [PRE + 1 + int(round((x - T0) * FPS)) for x in PROVA]):
    Gx, P = aplica(f); s.frame_set(f); dg.update()
    if f <= PRE: continue
    for o in objs:
        v = gente.verts(o.evaluated_get(dg)).astype(np.float32).copy()
        if o in (G.camisa, G.calca): v = pessoa.alisa(v, VIZ[o.name], 2, .45, BOR[o.name]).astype(np.float32)
        OUT[o.name].append(v)
    M = np.eye(4); M[:3, :3] = Gx[ih]; M[:3, 3] = P[ih] - Gx[ih] @ e.H[ih]; CAB.append(M)
    pr = em(T0 + (f - PRE - 1) / FPS)[3]; EXT.append([*(np.concatenate(pr["caneca"]) if "caneca" in pr else np.zeros(9)), *(np.concatenate(pr["tablet"]) if "tablet" in pr else np.zeros(9)), pr.get("cadeira", 0.)])
    if (f - PRE) % 48 == 0: print(f - PRE, n, "%.1fs" % (time.time() - t0), flush=True)
os.makedirs("cache", exist_ok=True); suf = "_prova" if PROVA else "" if len(sys.argv) < 4 else "_teste"; np.savez(f"cache/{papel}{suf}.npz", cab=np.array(CAB), ext=np.array(EXT), **{k: np.array(v) for k, v in OUT.items()}); print("FIM", {k: np.array(v).shape for k, v in OUT.items()})
