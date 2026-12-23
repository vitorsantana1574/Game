"""Pessoa realista completa: corpo ajustado ao retrato, pele, olhos, cabelo em fios, roupa de tecido e tênis."""
import bpy, numpy as np, json, math, os, cv2, bmesh, gente
from mathutils import Vector, Matrix
from mathutils.kdtree import KDTree
D = "/home/claude/real"; ELENCO = {q["id"]: q for q in json.load(open(f"{D}/elenco.json"))}
def mat(nome, cor=(.5, .5, .5), rug=.6, **k):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*cor, 1); b.inputs["Roughness"].default_value = rug
    for a, v in k.items(): b.inputs[a.replace("_", " ")].default_value = v
    return m
def no(m, t, **k):
    n = m.node_tree.nodes.new(t)
    for a, v in k.items(): setattr(n, a, v)
    return n
def liga(m, a, b): m.node_tree.links.new(a, b)
def mistura(m, f, a, b):
    x = no(m, "ShaderNodeMix", data_type="RGBA"); 
    for s, v in ((0, f), (6, a), (7, b)):
        if hasattr(v, "is_output"): liga(m, v, x.inputs[s])
        else: x.inputs[s].default_value = v if s == 0 else (*v[:3], 1)
    return x.outputs[2]
def imagem(cam, dado=False):
    i = bpy.data.images.load(cam, check_existing=False); i.colorspace_settings.name = "Non-Color" if dado else "sRGB"; return i
def suave(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def sub(o, idx, nome):
    """Nova malha só com os vértices idx, mantendo grupos de peso."""
    n = o.copy(); n.data = o.data.copy(); n.name = nome; bpy.context.collection.objects.link(n); s = np.zeros(len(o.data.vertices), bool); s[idx] = 1
    bm = bmesh.new(); bm.from_mesh(n.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not s[v.index]], context="VERTS"); bm.to_mesh(n.data); bm.free(); n.data.materials.clear(); n.modifiers.clear(); return n
def poe(o, V): o.data.vertices.foreach_set("co", np.asarray(V, np.float32).reshape(-1)); o.data.update()
def vizinhos(o):
    e = np.array([list(x.vertices) for x in o.data.edges]); return np.concatenate([e, e[:, ::-1]])
def alisa(V, E, n, f=.5, fixo=None):
    for _ in range(n):
        s = np.zeros_like(V); c = np.zeros(len(V)); np.add.at(s, E[:, 0], V[E[:, 1]]); np.add.at(c, E[:, 0], 1); N = V + f * (s / np.maximum(c, 1)[:, None] - V); V = N if fixo is None else np.where(fixo[:, None], V, N)
    return V
def normais(o): o.data.update(); n = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("normal", n); return n.reshape(-1, 3)
def borda(o):
    bm = bmesh.new(); bm.from_mesh(o.data); r = np.array([v.index for v in bm.verts if v.is_boundary]); bm.free(); return r

def self_ilhas(bm):
    vis, R = set(), []
    for v in bm.verts:
        if v in vis: continue
        p, q = [v], {v}
        while p:
            a = p.pop()
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in q: q.add(b); p.append(b)
        vis |= q; R.append(q)
    return R
class Gente:
    def __init__(s, ident, clube=(.020, .150, .085)):
        q = ELENCO[ident]; s.id = ident; s.q = q; g = q["rosto"][0]; s.mulher = g == "f"; R = np.load(f"{D}/rostos_ajuste.npz"); B = np.load(f"{D}/base_{g}.npz"); s.tom = json.load(open(f"{D}/tom_{ident}.json")); s.clube = clube
        c = dict(q["corpo"]); b = gente.cria(1. if g == "m" else 0., raca=(.2, .6, .2), prop=.7, peito=.35, **c); b.name = ident; V = gente.verts(b); gr = {k[7:].replace("_", "-") if 0 else k: B[k] for k in B.files if k not in ("V", "F")}
        # cabeça do retrato + corpo escolhido, emendados no pescoço
        H = B["V"] + R[f"{ident}_delta"]; topo = B["V"][B["body"], 2].max(); eixo = B["helper_l_eye"]; dz = (V[eixo] - B["V"][eixo]).mean(0) + (B["V"][B["helper_r_eye"]].mean(0) * 0); dz = ((V - B["V"])[np.r_[B["helper_l_eye"], B["helper_r_eye"]]]).mean(0)
        w = suave(topo - .30, topo - .235, B["V"][:, 2]) * (np.abs(B["V"][:, 0]) < .13); V = V * (1 - w[:, None]) + (H + dz) * w[:, None]; poe(b, V); s.V = V; s.gr = gr
        s.J = {n[6:]: V[gente.grupo(b, n)].mean(0) for n in [x.name for x in b.vertex_groups] if n.startswith("joint-")}
        Hs, _ = gente.liga(); s.rig = Hs.add_builtin_rig(b, "default"); s.rig.name = ident + "_rig"; s.base = b
        s.mats(); s.corpo(R[f"{ident}_uv"]); s.olhos(); s.roupa(); s.tenis(); s.cabelo(); s.base.hide_render = True; s.base.hide_viewport = True
    # ---------------------------------------------------------------- materiais
    def mats(s):
        t = np.array(s.tom); t = t * .86 + t.mean() * .14; p = s.m_pele = mat(s.id + "_pele", t, .46, Subsurface_Weight=.10, Subsurface_Scale=.006, Specular_IOR_Level=.42); b = p.node_tree.nodes["Principled BSDF"]; b.inputs["Subsurface Radius"].default_value = (1, .35, .2)
        uv = no(p, "ShaderNodeUVMap", uv_map="rosto"); im = no(p, "ShaderNodeTexImage", image=imagem(f"{D}/tex_{s.id}.png"), extension="EXTEND"); liga(p, uv.outputs[0], im.inputs[0])
        a = no(p, "ShaderNodeAttribute", attribute_name="frente"); k = no(p, "ShaderNodeMath", operation="MULTIPLY"); liga(p, a.outputs["Fac"], k.inputs[0]); liga(p, im.outputs[1], k.inputs[1])
        n1 = no(p, "ShaderNodeTexNoise"); n1.inputs["Scale"].default_value = 14; n1.inputs["Detail"].default_value = 6; co = no(p, "ShaderNodeAttribute", attribute_name="repouso"); liga(p, co.outputs["Vector"], n1.inputs["Vector"])
        base = mistura(p, n1.outputs["Fac"], t * [.90, .84, .82], np.minimum(t * [1.08, 1.12, 1.12], 1)); ver = no(p, "ShaderNodeAttribute", attribute_name="corado"); base = mistura(p, ver.outputs["Fac"], base, t * [1.0, .72, .70]); cc = no(p, "ShaderNodeAttribute", attribute_name="raspado")
        cor = mistura(p, k.outputs[0], base, im.outputs[0]); cor = mistura(p, cc.outputs["Fac"], cor, tuple(np.array(s.q["cor"]) * .6 + t * .22)); liga(p, cor, b.inputs["Base Color"])
        n2 = no(p, "ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 420; liga(p, co.outputs["Vector"], n2.inputs["Vector"]); bu = no(p, "ShaderNodeBump"); bu.inputs["Strength"].default_value = .10; bu.inputs["Distance"].default_value = .001; liga(p, n2.outputs["Fac"], bu.inputs["Height"]); liga(p, bu.outputs[0], b.inputs["Normal"])
        tec = s.q.get("roupa") == "tecnico"; s.cam = (.030, .034, .040) if tec else (.60, .59, .55); s.det = tuple(s.clube)
    def tecido(s, nome, cor, arq=None, det=None, trama=900, rug=.88):
        m = mat(nome, cor, rug, Sheen_Weight=.12, Sheen_Roughness=.5, Specular_IOR_Level=.25); b = m.node_tree.nodes["Principled BSDF"]; uv = no(m, "ShaderNodeUVMap", uv_map="molde"); co = no(m, "ShaderNodeAttribute", attribute_name="repouso")
        n = no(m, "ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 9; n.inputs["Detail"].default_value = 5; liga(m, co.outputs["Vector"], n.inputs["Vector"]); c = mistura(m, n.outputs["Fac"], tuple(np.array(cor) * .90), tuple(np.minimum(np.array(cor) * 1.08, 1)))
        if arq:
            im = no(m, "ShaderNodeTexImage", image=imagem(arq, True)); liga(m, uv.outputs[0], im.inputs[0]); se = no(m, "ShaderNodeSeparateColor"); liga(m, im.outputs[0], se.inputs[0]); c = mistura(m, se.outputs[0], c, det); c = mistura(m, se.outputs[1], c, (.012, .013, .014)); c = mistura(m, se.outputs[2], c, tuple(np.array(cor) * .45))
        liga(m, c, b.inputs["Base Color"]); n2 = no(m, "ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = trama; liga(m, co.outputs["Vector"], n2.inputs["Vector"]); bu = no(m, "ShaderNodeBump"); bu.inputs["Strength"].default_value = .16; bu.inputs["Distance"].default_value = .0012; liga(m, n2.outputs["Fac"], bu.inputs["Height"]); liga(m, bu.outputs[0], b.inputs["Normal"]); return m
    def atr(s, o, nome, v, tipo="FLOAT"):
        a = o.data.attributes.new(nome, tipo, "POINT"); a.data.foreach_set("vector" if tipo == "FLOAT_VECTOR" else "value", np.asarray(v, np.float32).reshape(-1))
    def uvmap(s, o, nome, P):
        u = o.data.uv_layers.new(name=nome); li = np.empty(len(o.data.loops), np.int32); o.data.loops.foreach_get("vertex_index", li); u.data.foreach_set("uv", np.asarray(P, np.float32)[li].reshape(-1))
    def veste_rig(s, o, sub1=1):
        a = o.modifiers.new("rig", "ARMATURE"); a.object = s.rig; a.use_deform_preserve_volume = True; o.parent = s.rig
        if sub1: q = o.modifiers.new("sub", "SUBSURF"); q.levels = 0; q.render_levels = sub1
        o.data.shade_smooth(); s.obj = getattr(s, "obj", []) + [o]; o.lightgroup = "dia" if False else ""
    # ---------------------------------------------------------------- corpo
    def corpo(s, uv):
        i = s.gr["body"]; i = i[s.V[i, 2] > s.J["l-ankle"][2] + .015]; o = sub(s.base, i, s.id + "_corpo"); V = s.V[i]; s.cor_o = o; N = normais(o); s.uvmap(o, "rosto", np.stack([uv[i, 0], 1 - uv[i, 1]], 1)); topo = V[:, 2].max(); cab = suave(topo - .30, topo - .25, V[:, 2]) * (np.abs(V[:, 0]) < .12)
        s.atr(o, "frente", suave(.12, .50, -N[:, 1]) * cab); s.atr(o, "repouso", V, "FLOAT_VECTOR"); s.topo = topo
        def perto(p, r): return np.exp(-((V - p) ** 2).sum(1) / r ** 2)
        co = sum(perto(s.J[f"{l}-finger-{k}-{j}"], .013) for l in "lr" for k in range(1, 6) for j in (2, 4)) * .8 + sum(perto(s.J[f"{l}-elbow"], .035) for l in "lr") * .5
        ore = (np.abs(V[:, 0]) > np.abs(V[(V[:, 2] > topo - .13), 0]).max() * .98) * cab * .55; s.atr(o, "corado", np.clip(co + ore, 0, .8)); o.data.materials.append(s.m_pele); s.veste_rig(o, 1); s.Vc = V; s.Nc = N; s.rasp = o
    def olhos(s):
        for l in "lr":
            v = s.V[s.gr[f"helper_{l}_eye"]]; c = (v.max(0) + v.min(0)) / 2; r = (v.max(0) - v.min(0))[[0, 2]].mean() / 2; bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=24, radius=r, location=(0, 0, 0)); o = bpy.context.object; o.name = f"{s.id}_olho_{l}"
            o.data.transform(Matrix.Rotation(math.pi / 2, 4, "X")); P = gente.verts(o); a = np.linalg.norm(P[:, [0, 2]], axis=1) / r; fr = P[:, 1] < 0; P[fr, 1] -= (np.clip(.50 - a[fr], 0, 1) ** 1.2) * r * .22; poe(o, P + c); s.atr(o, "raio", np.where(fr, a, 2))
            m = mat(f"{s.id}_olho", (.72, .68, .65), .08, Coat_Weight=1.0, Coat_Roughness=.03); at = no(m, "ShaderNodeAttribute", attribute_name="raio"); rp = no(m, "ShaderNodeValToRGB"); e = rp.color_ramp; e.elements[0].position = .17; e.elements[0].color = (.003, .003, .003, 1); e.elements[1].position = .20; e.elements[1].color = (.040, .018, .009, 1)
            for p, k in ((.38, (.085, .040, .018, 1)), (.45, (.018, .010, .007, 1)), (.51, (.62, .56, .53, 1)), (.9, (.55, .42, .38, 1))): x = e.elements.new(p); x.color = k
            liga(m, at.outputs["Fac"], rp.inputs[0]); liga(m, rp.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); o.data.materials.append(m); g = o.vertex_groups.new(name="head"); g.add(list(range(len(P))), 1, "REPLACE"); s.veste_rig(o, 0)
    # ---------------------------------------------------------------- roupa
    def pinta(s, arq):
        """Molde da camisa visto de frente (esquerda) e de costas (direita). R = cor do clube, G = emblema, B = costura."""
        n = 2048; im = np.zeros((n, 2 * n, 3), np.uint8); J = s.J; S = J["l-shoulder"]; E = J["l-elbow"]; zg = J["neck"][2]; f = lambda x, z, b: [int(((x if b else x) / 1.3 + .5) * n) + (n if b else 0), int((1 - (z - .70) / 1.0) * n)]; ds = S - E; u = (E - S)[[0, 2]]; u = u / np.linalg.norm(u); fim = .50
        tec = s.q.get("roupa") == "tecnico"
        for b in (0, 1):
            for sx in (1, -1):
                P = lambda x, z: f(sx * x, z, b); ax, az = S[0], S[2]; por = lambda t, h: (ax + (E[0] - ax) * t - u[1] * h, az + (E[2] - az) * t + u[0] * h * 1)
                if not tec:
                    k = [(.0, zg + .10), (.030, zg - .030), (.075, zg - .062), (ax - .035, az - .040), (ax + .012, az - .028)] + [por(t, -.004) for t in (.25, .45, .75)] + [por(.8, .30), (.34, zg + .30), (.0, zg + .30)]; cv2.fillPoly(im, [np.array([P(*q) for q in k])], (255, 0, 0), cv2.LINE_AA)
                for a, l, c in ((fim - .055, .035, (255, 0, 0)),): cv2.line(im, P(*por(a, -.080)), P(*por(a, .16)), c if not tec else (0, 0, 120), int(.030 / 1.3 * n) if not tec else 3, cv2.LINE_AA)
                cv2.line(im, P(*por(fim - .085, -.080)), P(*por(fim - .085, .16)), (0, 0, 90), 2, cv2.LINE_AA)
            # emblema: losango da Aurora
            cx, cz, h = (.075, J["l-shoulder"][2] - .085, .021) if not b else (0, zg - .105, .046)
            for q, c in ((1, (0, 255, 0) if not tec else (255, 0, 0)), (.66, (0, 0, 0)), (.38, (0, 255, 0) if not tec else (255, 0, 0))): cv2.fillPoly(im, [np.array([f(cx + a * h * q, cz + d * h * 1.4 * q, b) for a, d in ((0, 1), (.72, 0), (0, -1), (-.72, 0))])], c, cv2.LINE_AA)
        cv2.imwrite(arq, im[..., ::-1])
    def cola(s, o):
        """Prende um objeto rígido ao osso da cabeça."""
        o.parent = s.rig; o.parent_type = "BONE"; o.parent_bone = "head"; bpy.context.view_layer.update(); b = s.rig.data.bones["head"]; o.matrix_parent_inverse = (s.rig.matrix_world @ b.matrix_local @ Matrix.Translation((0, b.length, 0))).inverted(); s.obj.append(o)
    def molde(s, o, V, N):
        """Frente e costas decididas por face, para a emenda não atravessar o desenho."""
        u = o.data.uv_layers.new(name="molde"); n = len(o.data.loops); li = np.empty(n, np.int32); o.data.loops.foreach_get("vertex_index", li); ini = np.array([p.loop_start for p in o.data.polygons]); tot = np.array([p.loop_total for p in o.data.polygons]); f = np.repeat(np.arange(len(ini)), tot); m = np.zeros(len(ini)); np.add.at(m, f, N[li, 1]); b = (m > 0)[f]
        u.data.foreach_set("uv", np.stack([(V[li, 0] / 1.3 + .5) * .5 + b * .5, (V[li, 2] - .70) / 1.0], 1).astype(np.float32).reshape(-1))
    def peca(s, nome, idx, cortes, alis):
        """Parte do molde do corpo, cortada por planos: (ponto, normal, filtro) tira o lado para onde a normal aponta."""
        o = sub(s.base, idx, f"{s.id}_{nome}"); bm = bmesh.new(); bm.from_mesh(o.data)
        for co, nn, f in cortes:
            bm.verts.index_update(); bm.faces.index_update()
            fa = [q for q in bm.faces if f(q.calc_center_median())]; ge = fa + sorted({e for q in fa for e in q.edges}, key=lambda x: tuple(sorted(v.index for v in x.verts))) + sorted({v for q in fa for v in q.verts}, key=lambda v: v.index)
            bmesh.ops.bisect_plane(bm, geom=ge, plane_co=Vector(co), plane_no=Vector(nn), clear_outer=True, dist=.004)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=.0015); ilha = max(self_ilhas(bm), key=len); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v not in ilha], context="VERTS"); bm.to_mesh(o.data); bm.free()
        m = o.modifiers.new("d", "SUBSURF"); m.levels = 1; m.boundary_smooth = "PRESERVE_CORNERS"; bpy.context.view_layer.objects.active = o; bpy.ops.object.select_all(action="DESELECT"); o.hide_viewport = False; o.select_set(True); bpy.ops.object.modifier_apply(modifier="d")
        V = gente.verts(o).copy(); E = vizinhos(o); fx = np.zeros(len(V), bool); fx[borda(o)] = 1; V = alisa(V, E, alis, .5, fx); poe(o, V); N = normais(o).copy(); return o, V, N, E, fx
    def roupa(s):
        i = s.gr["helper_tights"]; V = s.V[i]; J = s.J; quad = J["l-upper-leg"][2]; cint = quad + .075; S, El = J["l-shoulder"], J["l-elbow"]; t = lambda P: ((np.abs(P[:, 0:1]) * [1, 0, 0] + P * [0, 1, 1] - S) @ (El - S)) / ((El - S) @ (El - S)); arq = f"{D}/molde_{s.id}.png"; s.pinta(arq)
        braco = lambda P: (np.abs(P[:, 0]) > S[0] - .01) & (P[:, 2] > quad - .3) & (~np.bool_(s.mulher) | (P[:, 2] > El[2] - .03) | (np.abs(P[:, 0]) > .26))   # nas mulheres o quadril é mais largo que o ombro: não é braço
        # calça
        an0 = J["l-ankle"][2]; k = i[(V[:, 2] < cint + .11) & ~((np.abs(V[:, 0]) > .24) & (V[:, 2] > quad - .25))]; tudo = lambda c: True
        o, P, N, E, fx = s.peca("calca", k, [((0, 0, cint + .03), (0, 0, 1), tudo), ((0, 0, an0 - .012), (0, 0, -1), tudo)], 3); an = J["l-ankle"][2]; jo = J["l-knee"][2]; z = P[:, 2]
        fol = .012 + .006 * suave(cint, quad - .05, z) + .012 * suave(quad - .1, jo, z) + .006 * suave(jo, jo - .2, z) - .014 * suave(an + .11, an + .03, z); N2 = alisa(N, E, 4); N2 /= np.linalg.norm(N2, axis=1)[:, None]; P2 = alisa(P + N2 * fol[:, None], E, 3, .5, fx); s.atr(o, "repouso", P2, "FLOAT_VECTOR"); poe(o, P2); s.molde(o, P2, N); o.data.materials.append(s.tecido(s.id + "_calca", (.030, .032, .036) if s.q.get("roupa") != "tecnico" else (.075, .062, .048), None)); s.calca = o; pin = suave(cint - .03, cint + .02, z) * .95 + suave(an + .05, an, z) * .8 + .16; s.pino(o, pin); s.veste_rig(o, 1)
        # camisa
        fim = .50; bar = quad - .080 if not s.mulher else V[(np.abs(V[:, 0]) < .012) & (V[:, 2] < quad + .06) & (V[:, 2] > quad - .2), 2].min() + .055; k = i[(V[:, 2] > bar - .12) & (np.where(braco(V), t(V), 0) < fim + .4) & ~((np.abs(V[:, 0]) > .26) & (V[:, 2] < El[2] - .04))]; pc = J["neck"]; ud = (El - S) / np.linalg.norm(El - S); pt = S + (El - S) * fim
        cortes = [((0, 0, bar), (0, 0, -1), lambda c: abs(c.x) < .26 and c.z < quad + .12)] + [((x * pt[0], pt[1], pt[2]), (x * ud[0], ud[1], ud[2]), (lambda c, x=x: c.x * x > S[0] + .02 and (not s.mulher or c.z > El[2] - .06))) for x in (1, -1)] + ([((0, pc[1], pc[2] - .010), (0, -.50, .866), lambda c: abs(c.x) < .125 and c.z > S[2] - .03)] if not s.mulher else [((0, pc[1], pc[2] - .012), (0, -.36, .933), lambda c: abs(c.x) < .150 and c.z > S[2] - .05)])
        o, P, N, E, fx = s.peca("camisa", k, cortes, 6)
        q = np.where(braco(P), t(P), 0); z = P[:, 2]; fol = .011 + .020 * suave(S[2] - .10, quad + .10, z) + .016 * suave(.10, fim, q) + .015 * (1 - suave(quad - .02, quad + .16, z)) * (np.abs(P[:, 0]) < .3) + (0 if not s.mulher else .004); N2 = alisa(N, E, 6); N2 /= np.linalg.norm(N2, axis=1)[:, None]; P2 = P + N2 * fol[:, None]
        cx = np.abs(P2[:, 0]) < S[0] - .02; P2 = alisa(P2, E, 5, .5, fx); bb = np.array([v for v in borda(o) if P[v, 2] < bar + .05 and abs(P[v, 0]) < .3]); P2[bb, 2] = bar; fb = fx.copy(); P2 = alisa(P2, E, 3, .4, fb)
        if s.mulher:   # gola sem dentes: alisa só o contorno
            gb = np.zeros(len(P2), bool); gb[[v for v in borda(o) if P2[v, 2] > J["neck"][2] - .12 and abs(P2[v, 0]) < .16]] = 1; Eb = E[gb[E[:, 0]] & gb[E[:, 1]]]; P2 = alisa(P2, Eb, 16, .5, ~gb); P2 = alisa(P2, E, 2, .4, fb)
        s.atr(o, "repouso", P2, "FLOAT_VECTOR"); poe(o, P2); s.molde(o, P2, N); o.data.materials.append(s.tecido(s.id + "_camisa", s.cam, arq, s.det)); s.camisa = o; s.barra = bar
        ombro = suave(S[2] - .06, S[2] + .01, P2[:, 2]) * (1 - suave(.0, .12, q)); s.pino(o, np.clip(ombro * .75 + .22 * (1 - suave(S[2] - .12, quad + .05, z) * .55), 0, 1)); s.veste_rig(o, 1)
        for x in (s.calca, s.camisa): so = x.modifiers.new("esp", "SOLIDIFY"); so.thickness = .0022; so.offset = 1
        # gola
        g = o.data; b = [v for v in borda(o) if P2[v, 2] > J["neck"][2] - .12 and abs(P2[v, 0]) < .13]; A = P2[b]; c = A.mean(0); an = np.argsort(np.arctan2(A[:, 1] - c[1], A[:, 0] - c[0])); A = A[an]; n = len(A); A = np.array([(A[(k - 1) % n] + 2 * A[k] + A[(k + 1) % n]) / 4 for k in range(n)]); m = 10; vs, fs = [], []
        for k in range(n):
            r = (A[k] - c) * [1, 1, 0]; r /= np.linalg.norm(r)
            for j in range(m): h = 2 * math.pi * j / m; vs.append(A[k] + r * math.cos(h) * .0035 + np.array([0, 0, 1]) * math.sin(h) * .0085 - r * .002); fs.append((k * m + j, k * m + (j + 1) % m, ((k + 1) % n) * m + (j + 1) % m, ((k + 1) % n) * m + j))
        me = bpy.data.meshes.new("gola"); me.from_pydata(vs, [], fs); go = bpy.data.objects.new(s.id + "_gola", me); bpy.context.collection.objects.link(go); s.atr(go, "repouso", vs, "FLOAT_VECTOR"); go.data.materials.append(s.tecido(s.id + "_gola", s.det if s.q.get("roupa") != "tecnico" else tuple(np.array(s.cam) * .8))); s.copia_peso(go, np.array(vs)); s.veste_rig(go, 1)
    def pino(s, o, w):
        g = o.vertex_groups.new(name="pino"); [g.add([i], float(x), "REPLACE") for i, x in enumerate(w)]
    def copia_peso(s, o, P):
        if not hasattr(s, "kd"):
            s.kd = KDTree(len(s.Vc)); [s.kd.insert(v, i) for i, v in enumerate(s.Vc)]; s.kd.balance(); s.nomes = {g.index: g.name for g in s.cor_o.vertex_groups}; s.oss = set(b.name for b in s.rig.data.bones)
        for i, p in enumerate(P):
            for co, j, d in s.kd.find_n(p, 3):
                for g in s.cor_o.data.vertices[j].groups:
                    n = s.nomes[g.group]
                    if n in s.oss: (o.vertex_groups.get(n) or o.vertex_groups.new(name=n)).add([i], g.weight / 3, "ADD")
    # ---------------------------------------------------------------- tênis
    def tenis(s):
        from skimage import measure
        cab = mat(s.id + "_tenis", (.085, .088, .092), .8); sola = mat(s.id + "_sola", (.62, .61, .58), .55)
        for l in "lr":
            Vb = s.V[s.gr["body"]]; sel = Vb[(np.sign(Vb[:, 0]) == (1 if l == "l" else -1)) & (Vb[:, 2] < s.J["l-ankle"][2] + .03) & (np.abs(Vb[:, 0]) < .4)]; pe = sel[sel[:, 2] < s.J["l-ankle"][2] - .01]; m0, m1 = pe.min(0), pe.max(0); eix = pe[:, :2] - pe[:, :2].mean(0); d = np.linalg.svd(eix, full_matrices=False)[2][0]; d = d if d[1] < 0 else -d; la = np.array([-d[1], d[0]]); c = pe[:, :2].mean(0); a = (pe[:, :2] - c) @ d; b = (pe[:, :2] - c) @ la; comp = a.max() - a.min(); a0, a1 = a.min(), a.max(); lg = b.max() - b.min()
            h = .0045; G = np.stack(np.meshgrid(np.arange(-comp * .62, comp * .62, h), np.arange(-.085, .085, h), np.arange(-.03, .15, h), indexing="ij"), -1); u = (G[..., 0] - a0) / comp; y = G[..., 1]; z = G[..., 2]
            larg = np.interp(u, [-.08, 0, .12, .35, .62, .8, .93, 1.04, 1.1], [0, .024, .034, .033, .043, .045, .036, .012, 0]) * (lg / .092); meio = np.interp(u, [0, .35, .7, 1.], [0, -.003, 0, .004]); alt = np.interp(u, [-.08, 0, .1, .28, .42, .6, .8, .95, 1.08], [.07, .104, .108, .106, .094, .074, .060, .050, .024]); base = m0[2] - .018; zz = z
            so = np.maximum(np.maximum(np.abs(y - meio) - larg - .005, -(zz)), zz - np.interp(u, [0, .5, 1], [.030, .024, .026])); so = np.maximum(so, np.maximum(-.035 - u, u - 1.075) * comp)
            co = np.sqrt(np.clip(1 - (np.clip(zz - .012, 0, 1) / np.maximum(alt - .008, .01)) ** 2.6, 0, 1)); up = np.maximum(np.maximum(np.abs(y - meio) - (larg + .001) * (.42 + .58 * co), zz - alt), .015 - zz); up = np.maximum(up, np.maximum(-.02 - u, u - 1.05) * comp)
            for n, f, mt in (("sola", so, sola), ("cab", up, cab)):
                import scipy.ndimage as nd
                v, fa, _, _ = measure.marching_cubes(nd.gaussian_filter(f, 1.3 if n == "cab" else .9), 0, spacing=(h, h, h)); v += [-comp * .62, -.085, -.03]; P = np.stack([c[0] + v[:, 0] * d[0] + v[:, 1] * la[0], c[1] + v[:, 0] * d[1] + v[:, 1] * la[1], v[:, 2] + base], 1); me = bpy.data.meshes.new(n); me.from_pydata(P.tolist(), [], fa[:, ::-1].tolist()); o = bpy.data.objects.new(f"{s.id}_{n}_{l}", me); bpy.context.collection.objects.link(o); o.data.materials.append(mt); L = l.upper(); ud = (v[:, 0] - a0) / comp; w = suave(.66, .80, ud)
                g1, g2 = o.vertex_groups.new(name=f"foot.{L}"), o.vertex_groups.new(name=f"toe2-1.{L}")
                for i, x in enumerate(w): g1.add([i], float(1 - x), "REPLACE"); g2.add([i], float(x), "REPLACE")
                s.veste_rig(o, 0)
        s.solado = m0[2] - .018
    # ---------------------------------------------------------------- cabelo
    def cabelo(s):
        import cabelos; cabelos.faz(s)
