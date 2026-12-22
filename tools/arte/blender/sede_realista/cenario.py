"""Sala da sede com as pessoas realistas. Cadeiras da conversa afastadas da mesa, cadeira do último posto separada (ela gira)."""
import sys, math, numpy as np, os, json
sys.path.insert(0, "/home/claude/sede"); sys.path.insert(0, "/home/claude/real")
import bpy
from mathutils import Matrix, Vector
import pessoa, gente, papeis
src = open("/home/claude/sede/sala.py").read()
a = "((tx - .60, ty + .92, -math.pi / 2), (tx + .60, ty + .92, -math.pi / 2), (tx - .62, ty - .92, math.pi / 2 + .12), (tx + .58, ty - .95, math.pi / 2 - .18), (tx + 1.52, ty + .02, math.pi))"; assert a in src
CJ, CT = papeis.CAD_J, papeis.CAD_T
src = src.replace(a, f"(({CJ[0][0]}, {CJ[0][1]}, {CJ[1]}), ({CT[0][0]}, {CT[0][1]}, {CT[1]}), (tx + .78, ty + .90, -math.pi / 2), (tx - .30, ty - .92, math.pi / 2 + .12), (tx + .75, ty - .92, math.pi / 2 - .10), (tx + 1.52, ty + .02, math.pi))")
a = '    torno("cc", cn, (ax - .55, ay - .15, .855), m["branco"])\n'; assert a in src; src = src.replace(a, "")
a = '    torno("can", ['; assert a in src; i = src.index(a); j = src.index("\n", i); src = src[:i] + "    pass" + src[j:]
sala = type(sys)("sala_real"); exec(compile(src, "sala_real.py", "exec"), sala.__dict__); sys.modules["sala_real"] = sala
YS = [.86, 2.30, 3.74, 5.18, 6.62]
class Vivo:
    """Pessoa cuja malha vem do cache da simulação."""
    def __init__(s, papel, suf=""):
        s.papel = papel; q = json.load(open("/home/claude/real/quem.json")); antes = set(bpy.data.objects); s.g = g = pessoa.Gente(q[papel]); s.z = np.load(f"/home/claude/real/cache/{papel}{suf}.npz"); s.d = {k: s.z[k] for k in s.z.files}; s.n = len(s.d["cab"]); s.obs = []; V, J = g.V[g.gr["body"]], g.J; V = g.Vc
        # tira a pele que a roupa cobre
        S, El = J["l-shoulder"], J["l-elbow"]; q = np.where((np.abs(V[:, 0]) > S[0] - .01), ((np.abs(V[:, 0:1]) * [1, 0, 0] + V * [0, 1, 1] - S) @ (El - S)) / ((El - S) @ (El - S)), 0); perna = (V[:, 2] < J["l-upper-leg"][2] + .16) & (np.abs(V[:, 0]) < .30); q = np.where(perna, 0, q); pc = J["neck"]; plano = (V - pc) @ np.array([0, -.5, .866]); an = J["l-ankle"][2]
        cob = (plano < -.028) & (q < .34) & ((np.abs(V[:, 0]) < .30) | (q < .34)) & (V[:, 2] > an + .10) & ~((q > .34)); cob &= ~((V[:, 2] < J["l-upper-leg"][2] + .15) & (np.abs(V[:, 0]) > .30)); s.fica = np.where(~cob)[0]
        import bmesh
        for o in [o for o in g.obj if o is not g.fios]:
            o.parent = None; o.matrix_world = Matrix(); [o.modifiers.remove(m) for m in list(o.modifiers) if m.type in ("ARMATURE", "CLOTH", "COLLISION")]
            for m in o.modifiers: m.show_viewport = True
            if o is g.cor_o:
                k = np.zeros(len(o.data.vertices), bool); k[s.fica] = 1; bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not k[v.index]], context="VERTS"); bm.to_mesh(o.data); bm.free(); s.d[o.name] = s.d[o.name][:, s.fica]
            if o is g.calca:   # cós escondido pela camisa
                z = gente.verts(o)[:, 2]; k = z < g.barra + (.13 if papel == "tecnico" else .085); bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not k[v.index]], context="VERTS"); bm.to_mesh(o.data); bm.free(); s.d[o.name] = s.d[o.name][:, k]
            s.obs.append(o)
        g.fios.parent = None; g.fios.matrix_world = Matrix(); s.fios = g.fios
        for o in [g.rig, g.base]: bpy.data.objects.remove(o)
    @property
    def todos(s): return s.obs + [s.fios]
    def poe(s, i):
        i = int(i) % s.n
        for o in s.obs: o.data.vertices.foreach_set("co", s.d[o.name][i].reshape(-1)); o.data.update()
        s.fios.matrix_world = Matrix(s.d["cab"][i].tolist())
class Falso:   # para o congelar() da sala saber o que não juntar
    def __init__(s, obs): s.partes = [(o,) for o in obs]; s.cab = []; s.base_cab = []
def eixo(c, up, d):
    up = np.asarray(up, float); d = np.asarray(d, float); d = d - up * (d @ up); d /= np.linalg.norm(d); l = np.cross(up, d); M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = d, l, up, c; return Matrix(M.tolist())
def monta(papeis_, suf=""):
    cena, m = sala.montar(); [sala.cadeira(m, .90, y, 0.) for y in YS[:4]]; an = set(bpy.data.objects); sala.cadeira(m, 0, 0, 0.); cad = [o for o in bpy.data.objects if o not in an]
    an = set(bpy.data.objects); sala.torno("caneca_v", [(.030, 0), (.0365, .004), (.0385, .088), (.0355, .090), (.0345, .012), (.001, .010)], (0, 0, 0), m["branco"]); sala.tubo([(.036, 0, .070), (.062, 0, .064), (.064, 0, .034), (.037, 0, .024)], .0055, m["branco"]); sala.cil("cafe", (0, 0, .076), .0345, .002, pessoa.mat("cafe", (.020, .009, .004), .12)); sala.grupo(sala.cil("anel", (0, 0, .020), .0375, .012, pessoa.mat("anel", (.02, .15, .085), .3)), "") ; can = [o for o in bpy.data.objects if o not in an]
    an = set(bpy.data.objects); sala.caixa("tablet", (0, 0, 0), (.245, .175, .009), m["preto"], .008); sala.grupo(sala.caixa("tabt", (0, 0, .0052), (.222, .152, .001), sala.emis("tabt", (.45, .80, 1), 2.0), 0), "tela"); tab = [o for o in bpy.data.objects if o not in an]
    dg = bpy.context.evaluated_depsgraph_get()
    def solto(L):   # aplica curvas e modificadores dos objetos móveis
        R = []
        for o in L:
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg); me.transform(o.matrix_world); n = bpy.data.objects.new(o.name + "_m", me); n.lightgroup = o.lightgroup; cena.collection.objects.link(n); R.append(n); bpy.data.objects.remove(o)
        return R
    cad, can, tab = solto(cad), solto(can), solto(tab); fal = Falso(cad + can + tab); sala.congelar([fal]); viv = {p: Vivo(p, suf) for p in papeis_}
    return cena, m, viv, dict(cadeira=cad, caneca=can, tablet=tab)
def poe_objetos(ob, ej=None, et=None):
    if ej is not None:
        C = eixo(ej[:3], ej[3:6], ej[6:9]); [setattr(o, "matrix_world", C) for o in ob["caneca"]]; M = Matrix.Translation((*papeis.POSTO - [.02, 0], 0)) @ Matrix.Rotation(ej[18], 4, "Z"); [setattr(o, "matrix_world", M) for o in ob["cadeira"]]
    if et is not None: C = eixo(et[9:12], et[12:15], np.cross(et[15:18], et[12:15])); [setattr(o, "matrix_world", C) for o in ob["tablet"]]
