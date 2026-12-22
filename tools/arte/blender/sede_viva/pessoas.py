"""Pessoas da sede: corpo esculpido por campos de distância (sem quina), com esqueleto e IK próprios.
Cada parte (roupa, pele, calça, cabelo) é uma malha; `posar` recalcula os vértices quadro a quadro."""
import bpy, math, random
import numpy as np
from mathutils import Vector, Matrix
from skimage.measure import marching_cubes

# ------------------------------------------------------------------ campos de distância
def cone(p, a, b, r1, r2):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    return np.linalg.norm(p - (a + t[..., None] * ab), axis=-1) - (r1 + (r2 - r1) * t)

def elip(p, c, r):
    r = np.asarray(r, float)
    q = (p - np.asarray(c, float)) / r
    k = np.linalg.norm(q, axis=-1)
    return (k - 1.0) * r.min() * 0.9 + (k - 1.0) * (r.mean() - r.min()) * 0.4

def uniao(ds, k):
    d = ds[0]
    for e in ds[1:]:
        h = np.clip(0.5 + 0.5 * (e - d) / k, 0, 1)
        d = e * (1 - h) + d * h - k * h * (1 - h)
    return d

def onda(p, f, s):
    q = p * f
    return (np.sin(q[..., 0] * 1.3 + s + 1.7 * np.sin(q[..., 2] * .9 + s)) * np.sin(q[..., 1] * 1.1 + 2 * s + np.sin(q[..., 0])) *
            np.sin(q[..., 2] * 1.7 + s * 3 + 1.2 * np.sin(q[..., 1] * 1.2)))

def esculpir(campo, mn, mx, passo):
    mn, mx = np.array(mn, float), np.array(mx, float)
    n = np.ceil((mx - mn) / passo).astype(int) + 1
    eixos = [mn[i] + np.arange(n[i]) * passo for i in range(3)]
    p = np.stack(np.meshgrid(*eixos, indexing="ij"), -1)
    v, f, _, _ = marching_cubes(campo(p), 0.0, spacing=(passo,) * 3)
    return v + mn, f

def malha(nome, v, f, mat):
    me = bpy.data.meshes.new(nome)
    me.from_pydata(v.tolist(), [], f[:, ::-1].tolist())
    me.materials.append(mat)
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    me.update()
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    return o

# ------------------------------------------------------------------ esqueleto
def rot_min(u, v):
    u, v = u / np.linalg.norm(u), v / np.linalg.norm(v)
    c = float(u @ v)
    if c < -0.9999:
        return -np.eye(3)
    w = np.cross(u, v)
    K = np.array([[0, -w[2], w[1]], [w[2], 0, -w[0]], [-w[1], w[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)

def ik(ombro, mao, l1, l2, polo):
    d = mao - ombro
    D = min(np.linalg.norm(d), (l1 + l2) * 0.995)
    u = d / np.linalg.norm(d)
    a = (l1 * l1 - l2 * l2 + D * D) / (2 * D)
    h = math.sqrt(max(l1 * l1 - a * a, 0))
    p = polo - (polo @ u) * u
    p /= np.linalg.norm(p)
    return ombro + u * a + p * h, ombro + u * D

def eul(rx, ry, rz):
    return np.array(Matrix.Rotation(rz, 3, "Z") @ Matrix.Rotation(ry, 3, "Y") @ Matrix.Rotation(rx, 3, "X"))

ESC = 1.09   # cabeça levemente maior que a real, para ler bem de longe
class Pessoa:
    """Sentada na origem, de frente para +X. `origem` leva para a cadeira; `pe` = em pé."""
    def __init__(self, nome, origem, mats, cabelo="curto", manga="longa", corpo=1.0, mulher=False, fone=True, pe=False, giro=0.0, semente=1, oculos=False, bone=False):
        self.nome, self.origem, self.pe, self.giro = nome, np.array(origem, float), pe, giro
        self.fase = semente
        e = corpo
        ls = 0.165 if mulher else 0.185
        hz = 0.93 if pe else 0.56
        self.r = r = {
            "quadril": np.array([0.0, 0, hz]), "peito": np.array([0.02, 0, hz + 0.36]), "pesc": np.array([0.03, 0, hz + 0.50]),
            "cab": np.array([0.05, 0, hz + 0.56]),
        }
        for l, s in (("e", 1), ("d", -1)):
            r["omb_" + l] = np.array([0.02, s * ls, hz + 0.415])
            if pe:
                r["cot_" + l] = np.array([0.04, s * (ls + .07), hz + 0.16])
                r["mao_" + l] = np.array([0.24, s * (ls - .06), hz + 0.10])
                r["coxa_" + l] = np.array([0.0, s * 0.095, hz - 0.02])
                r["joe_" + l] = np.array([0.03, s * 0.11, 0.50])
                r["tor_" + l] = np.array([0.0, s * 0.12, 0.10])
                r["pe_" + l] = np.array([0.14, s * 0.14, 0.045])
            else:
                r["cot_" + l] = np.array([0.10, s * (ls + .09), hz + 0.19])
                r["mao_" + l] = np.array([0.36, s * (0.15 if s > 0 else 0.27), 0.785])
                r["coxa_" + l] = np.array([0.02, s * 0.095, hz])
                r["joe_" + l] = np.array([0.44, s * 0.13, 0.54])
                r["tor_" + l] = np.array([0.40, s * 0.13, 0.10])
                r["pe_" + l] = np.array([0.54, s * 0.15, 0.045])
        self.l1 = np.linalg.norm(r["cot_d"] - r["omb_d"])
        self.l2 = np.linalg.norm(r["mao_d"] - r["cot_d"])
        self.ossos = [("quadril", "peito"), ("peito", "pesc")]
        for l in "ed":
            self.ossos += [("omb_" + l, "cot_" + l), ("cot_" + l, "mao_" + l), ("coxa_" + l, "joe_" + l), ("joe_" + l, "tor_" + l), ("tor_" + l, "pe_" + l)]
        self.partes = []
        g = 0.92 if mulher else 1.0
        cint = 0.80 if mulher else 0.95
        def torso(p):
            ds = [elip(p, r["quadril"] + [0, 0, .03], (0.125 * e, (0.165 if mulher else .155) * e, 0.13)),
                  elip(p, r["quadril"] + [0.01, 0, .20], (0.112 * e, 0.15 * e * cint, 0.17)),
                  elip(p, r["peito"] + [0.005, 0, -.02], (0.125 * e * g, 0.178 * e * g, 0.17)),
                  cone(p, r["omb_e"] + [0, -.02, .0], r["omb_d"] + [0, .02, .0], 0.066 * g, 0.066 * g),
                  cone(p, r["peito"] + [0, 0, .08], r["pesc"] + [0, 0, -.02], 0.10, 0.066)] + [cone(p, r["pesc"] + [-.02, s * .03, -.015], r["omb_" + l] + [-.005, -s * .01, .012], .052, .054 * g) for l, s in (("e", 1), ("d", -1))]
            if mulher:
                ds += [elip(p, r["peito"] + [.075, s * .065, -.03], (.065, .068, .065)) for s in (1, -1)]
            return ds
        def bracos(p, fim=1.0):
            ds = []
            for l in "ed":
                o, c, m = r["omb_" + l], r["cot_" + l], r["mao_" + l]
                ds.append(cone(p, o, c, 0.066 * e * g, 0.050 * e * g))
                if fim > 0:
                    ds.append(cone(p, c, c + (m - c) * fim, 0.052 * e * g, 0.036 * e * g + .006))
            return ds
        longa = manga == "longa"
        def roupa(p):
            d = uniao(torso(p) + bracos(p, 0.90 if longa else 0.0), 0.045)
            if longa:   # capuz caído nas costas
                d = uniao([d, elip(p, r["pesc"] + [-.075, 0, -.02], (.07, .125, .06))], 0.03)
            d = d + onda(p * [1, 1, .55], 38, semente) * 0.0035 + onda(p, 15, semente + 2) * 0.0035
            g0 = p - r["pesc"] - [.004, 0, .014]; aro = np.hypot(g0[..., 0], g0[..., 1]) - .069 * (g if mulher else 1)
            return uniao([d, np.hypot(aro, g0[..., 2] + .34 * g0[..., 0]) - .0105], .006)   # gola
        cx = (-.30, -.42, hz - .16) if not pe else (-.3, -.42, hz - .14)
        self._parte("roupa", roupa, cx, (.46, .42, hz + .62), .0085, mats["roupa"], list(range(0, 4)) + [7, 8], corte_z=None)
        o, v = self.partes[-1][0], self.partes[-1][1]; fx = np.zeros(len(v))
        for l in "ed":   # faixa na manga
            a, b = r["omb_" + l], r["cot_" + l]; u = ((v - a) @ (b - a)) / ((b - a) @ (b - a)); perto = cone(v, a, b, .105, .085) < 0
            fx = np.maximum(fx, np.clip((.085 - np.abs(u - .62)) / .035, 0, 1) * perto * (np.abs(v[:, 1]) > ls - .02))
        g0 = v - r["pesc"] - [.004, 0, .014]
        fx = np.maximum(fx, np.clip((g0[:, 2] + .34 * g0[:, 0] - .001) / .004, 0, 1) * (np.hypot(g0[:, 0], g0[:, 1]) < .092))
        o.data.attributes.new("faixa", "FLOAT", "POINT").data.foreach_set("value", fx.astype(np.float32))
        if not longa:
            self._parte("antebraco", lambda p: uniao([cone(p, r["cot_" + l] * .8 + r["omb_" + l] * .2, r["mao_" + l], .040 * g, .026 * g) for l in "ed"], .005),
                        (-.2, -.42, hz + .02), (.46, .42, hz + .5), .008, mats["pele"], [2, 3, 7, 8])
        def mao(p):
            ds = []
            for l, s in (("e", 1), ("d", -1)):
                m = r["mao_" + l]
                u = np.array([1.0, 0, -.12]); u /= np.linalg.norm(u)
                ds.append(cone(p, m - u * .035, m + u * .05, .026, .030))
                for k in range(4):
                    b = m + u * .062 + np.array([0, (k - 1.5) * .017, 0])
                    ds.append(cone(p, b, b + np.array([.036, (k - 1.5) * .004, -.010 if not pe else -.02]), .0105, .009))
                ds.append(cone(p, m + [0, -s * .025, 0], m + [.045, -s * .045, -.012], .012, .010))
            return uniao(ds, .010)
        mm = np.minimum(r["mao_e"], r["mao_d"]) - .10
        mx = np.maximum(r["mao_e"], r["mao_d"]) + [.17, .10, .08]
        self._parte("maos", mao, mm, mx, .005, mats["pele"], [3, 8])
        def calca(p):
            ds = [elip(p, r["quadril"] + [0, 0, -.02], (.135 * e, .172 * e, .115))]
            for l in "ed":
                ds += [cone(p, r["coxa_" + l], r["joe_" + l], .088 * e, .066 * e), cone(p, r["joe_" + l], r["tor_" + l], .064 * e, .050)]
            return uniao(ds, .035) + onda(p, 30, semente + 5) * .006
        self._parte("calca", calca, (-.22, -.28, .02), (.62, .28, hz + .12), .012, mats["calca"], [0, 4, 5, 9, 10])
        self._parte("tenis", lambda p: uniao([uniao([cone(p, r["tor_" + l] + [-.04, 0, -.045], r["pe_" + l], .045, .042),
                    cone(p, r["tor_" + l], r["tor_" + l] + [0, 0, -.03], .045, .05)], .03) for l in "ed"], .001),
                    (-.2, -.28, -.02), (.72, .28, .2), .009, mats["tenis"], [6, 11])
        # cabeça: gira como peça rígida em volta do pescoço
        c = r["cab"] + [0.0, 0, .105]
        self.c_cab = c
        q = .95 if mulher else 1.0
        OY, OZ = .0315, .012   # centro dos olhos
        ah, al = (.0098, .0165) if mulher else (.0084, .0160)   # abertura das pálpebras
        def boca_z(p): return p[..., 2] - c[2] - 7.0 * (p[..., 1] - 0) ** 2   # cantos levemente para cima
        def cabeca(p):
            y = np.abs(p[..., 1:2])
            ps = np.concatenate([p[..., :1], y, p[..., 2:]], -1)
            pb = np.concatenate([p[..., :2], (boca_z(p) + c[2])[..., None]], -1)
            d = uniao([elip(p, c + [-.012, 0, .035], (.098, .079, .092)), elip(p, c + [.022, 0, -.014], (.071, .064 * q, .078)),
                       elip(p, c + [.026, 0, -.056], (.056, .050 * q, .044))], .035)
            d = uniao([d, cone(p, c + [-.03, 0, -.06], r["pesc"] + [-.01, 0, -.05], .050 * q, .058 * q)], .022)
            d = uniao([d, elip(p, c + [.062, 0, -.089], (.024, .024 * q, .017))], .022)                       # queixo
            d = uniao([d, elip(ps, c + [.058, .040, -.020], (.026, .024, .019))], .024)                         # maçã do rosto
            d = uniao([d, elip(ps, c + [.072, .028, .040], (.017, .030, .011))], .022)      # sobrancelha óssea
            nz = uniao([cone(p, c + [.080, 0, .024], c + [.103, 0, -.016], .0065, .0085), elip(p, c + [.105, 0, -.020], (.0115, .0110 * q, .0100)),
                        elip(ps, c + [.095, .0115 * q, -.0235], (.0100, .0070, .0068))], .007)
            d = uniao([d, nz], .011)
            d = uniao([d, elip(pb, c + [.0755, 0, -.0510], (.0140, .0270, .0034)), elip(pb, c + [.0750, 0, -.0597], (.0142, .0225, .0050))], .006)
            d = -uniao([-d, cone(pb, c + [.0905, 0, -.0555], c + [.0850, .0250, -.0555], .0027, .0018), cone(pb, c + [.0905, 0, -.0555], c + [.0850, -.0250, -.0555], .0027, .0018)], .0025)   # linha da boca
            olho = np.linalg.norm(ps - (c + [.0700, OY, OZ]), axis=-1)
            d = uniao([d, olho - .0188], .007)
            fenda = (np.sqrt(((ps[..., 1] - c[1] - OY) / al) ** 2 + ((ps[..., 2] - c[2] - OZ - .10 * (ps[..., 1] - c[1] - OY)) / ah) ** 2) - 1) * ah
            fenda = np.maximum(fenda, c[0] + .055 - ps[..., 0])
            d = -uniao([-d, fenda], .0018)
            return uniao([d, elip(ps, c + [-.008, .080, .0], (.018, .010, .030))], .006)
        self.cab = []
        v, f = esculpir(cabeca, c - [.12, .10, .22], c + [.125, .10, .14], .0026)
        o = malha(nome + "_cabeca", v, f, mats["pele"]); self.cab.append(o)
        w = v - c; bz = w[:, 2] - 7.0 * w[:, 1] ** 2
        larg = .0265 * np.sqrt(np.clip(1 - (np.abs(bz + .0560) / .0088) ** 2, 0, 1))
        labio = np.clip((larg - np.abs(w[:, 1])) / .0035, 0, 1) * (w[:, 0] > .07); risca = np.clip((.0019 - np.abs(bz + .0555)) / .0012, 0, 1) * np.clip((.0245 - np.abs(w[:, 1])) / .004, 0, 1) * (w[:, 0] > .07)
        g2 = lambda y, z, s: np.exp(-(((np.abs(w[:, 1]) - y) / s) ** 2 + ((w[:, 2] - z) / s) ** 2))
        cora = np.clip((g2(.043, -.024, .020) * .8 + g2(0, -.020, .012) * .7) * (w[:, 0] > .02) + (np.abs(w[:, 1]) > .078) * .6, 0, 1)
        for n, a in (("labio", labio), ("cora", cora), ("risca", risca)): o.data.attributes.new(n, "FLOAT", "POINT").data.foreach_set("value", a.astype(np.float32))
        for s in (1, -1):
            for raio, dx, m in ((.0168, 0, "olho"), (.0092, .0085, "iris"), (.0050, .0134, "pupila")):
                bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=16, radius=raio, location=c + [.0700 + dx, s * OY - s * dx * .06, OZ - dx * .06])
                o = bpy.context.object; o.data.materials.append(mats[m]); bpy.ops.object.shade_smooth(); self.cab.append(o)
            gs = .0062 if not mulher else .0040
            self.cab.append(self._tubo([c + [.0990, s * .012, .0370], c + [.0985, s * .030, .0450 if not mulher else .0470], c + [.0800, s * .054, .0385]], gs * .72, mats["cabelo"]))
            cil = []
            for a in np.linspace(.12, .88, 9):   # contorno da pálpebra de cima
                yy, zz = al * math.cos(math.pi * a), ah * math.sin(math.pi * a)
                cil.append(c + [.0700 + math.sqrt(max(0, .0192 ** 2 - yy ** 2 - zz ** 2)), s * (OY + yy), OZ + zz + .10 * yy])
            self.cab.append(self._tubo(cil, .0022 if mulher else .0013, mats["pupila"]))
        self._cabelo(cabelo, c, mats["cabelo"], semente, bone)
        if fone: self._fone(c, mats)
        if oculos:
            for s in (1, -1):
                bpy.ops.mesh.primitive_torus_add(major_radius=.023, minor_radius=.0025, location=c + [.1015, s * .032, .012], rotation=(0, math.pi / 2, 0))
                o = bpy.context.object; o.data.materials.append(mats["preto"]); self.cab.append(o)
                self.cab.append(self._tubo([c + [.1015, s * .054, .015], c + [.02, s * .084, .015]], .0025, mats["preto"]))
        if bone:
            v, f = esculpir(lambda p: uniao([np.maximum(elip(p, c + [-.012, 0, .045], (.108, .090, .092)), -(p[..., 2] - c[2] - .052)),
                            np.maximum(elip(p, c + [.115, 0, .056], (.075, .070, .010)), -(p[..., 0] - c[0] - .05))], .006), c - [.14, .12, -.02], c + [.22, .12, .16], .005)
            self.cab.append(malha(nome + "_bone", v, f, mats["destaque"]))
        self.base_cab = [np.array(o.matrix_world) if False else o.matrix_basis.copy() for o in self.cab]
        self.posar({})

    def _tubo(self, pts, raio, mat):
        cu = bpy.data.curves.new("tubo", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = raio; cu.bevel_resolution = 4; cu.use_fill_caps = True
        sp = cu.splines.new("NURBS"); sp.points.add(len(pts) - 1); sp.use_endpoint_u = True; sp.order_u = 3
        for i, q in enumerate(pts): sp.points[i].co = (*q, 1)
        o = bpy.data.objects.new("tubo", cu); o.data.materials.append(mat); bpy.context.scene.collection.objects.link(o)
        return o

    def _parte(self, nome, campo, mn, mx, passo, mat, ossos, corte_z=None):
        v, f = esculpir(campo, mn, mx, passo)
        o = malha(self.nome + "_" + nome, v, f, mat)
        ds = []
        for i in ossos:
            a, b = self.r[self.ossos[i][0]], self.r[self.ossos[i][1]]
            ds.append(np.maximum(cone(v, a, b, 0, 0), .004))
        d = np.stack(ds, 1)
        w = d ** -5.0
        w /= w.sum(1, keepdims=True)
        self.partes.append((o, v, w, ossos))

    def _cabelo(self, tipo, c, mat, semente, bone):
        if tipo == "longo":   # liso e solto: massa única com mechas finas em relevo, risca de lado e pontas para dentro
            def liso(p):
                q = p - c
                topo = elip(q, (-.014, 0, .040), (.112, .092, .100))
                cai = uniao([cone(q, (-.050, 0, .02), (-.075, 0, -.21), .088, .070), cone(q, (-.020, .062, .02), (-.030, .078, -.20), .036, .026), cone(q, (-.020, -.062, .02), (-.030, -.078, -.20), .036, .026)], .045)
                franja = elip(q, (.052, -.030, .078), (.052, .062, .032))
                d = uniao([topo, cai, franja], .030)
                rosto = np.maximum(np.maximum(.018 - q[..., 0], q[..., 2] - .062 - .25 * np.abs(q[..., 1] + .02)), np.abs(q[..., 1]) - .066)
                d = -uniao([-d, rosto], .010)
                ang = np.arctan2(q[..., 1], q[..., 0] + .03)
                return d + .0028 * np.sin(ang * 46 + 7 * np.sin(q[..., 2] * 9) + 3 * q[..., 2] * 20) + .0045 * np.sin(ang * 17 + q[..., 2] * 16)
            v, f = esculpir(liso, c - [.20, .15, .32], c + [.14, .15, .17], .0045)
            self.cab.append(malha(self.nome + "_cabelo", v, f, mat)); return
        rng = random.Random(semente * 7 + 1)
        cfg = {"curto": (520, .035, .5, .0045), "baguncado": (620, .070, 1.0, .0055), "longo": (560, .30, .35, .0060), "cacheado": (640, .075, 2.2, .0065),
               "lateral": (560, .065, .4, .0050), "rabo": (460, .05, .2, .0048)}[tipo]
        n, comp, caos, raio = cfg
        cu = bpy.data.curves.new("cabelo", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = raio; cu.bevel_resolution = 1; cu.resolution_u = 4
        k = 0
        while k < n:
            u = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
            if u.z < -.35 or (u.x > .30 and u.z < .52) or (u.x > -.2 and u.z < .05) or (bone and u.z > .25): continue
            k += 1
            q = Vector(c) + Vector((-.012, 0, .035)) + Vector((u.x * .100, u.y * .079, u.z * .094))
            L = comp * rng.uniform(.7, 1.15)
            if tipo == "longo": d = Vector((-.45 if u.x < .2 else .05, u.y * .55, -.1)) + u * .6
            elif tipo == "lateral": d = Vector((.35, -.9 if u.y < .3 else -.3, .25)) + u * .5
            elif tipo == "rabo": d = Vector((-1.2, -u.y * .6, .15)) + u * .1
            else: d = u + Vector((.25, 0, .15))
            sp = cu.splines.new("NURBS"); sp.points.add(4); sp.use_endpoint_u = True; sp.order_u = 3
            p = q - u * .006
            for i in range(5):
                sp.points[i].co = (*p, 1); sp.points[i].radius = (1.15, 1.2, 1.0, .75, .15)[i]
                d = d.normalized() + Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))) * .22 * caos
                if tipo == "longo": d += Vector((0, 0, -.95 * (i > 0)))
                else: d += Vector((0, 0, -.18 * i))
                p = p + d.normalized() * L / 4
                if tipo == "longo":
                    e = p - Vector(c) - Vector((-.012, 0, 0)); h = math.hypot(e.x / .100, e.y / .085)
                    if h < 1.0 and e.z > -.12 : p.x += e.x * (1 / max(h, .3) - 1); p.y += e.y * (1 / max(h, .3) - 1)
        o = bpy.data.objects.new(self.nome + "_cabelo", cu); o.data.materials.append(mat); bpy.context.scene.collection.objects.link(o)
        self.cab.append(o)
        if not bone:
            v, f = esculpir(lambda p: np.maximum(elip(p, c + [-.014, 0, .038], (.102, .081, .095)), np.minimum(.03 - (p[..., 2] - c[2]) + np.clip(p[..., 0] - c[0], -.05, .1) * .62, 1)),
                            c - [.14, .12, .06], c + [.14, .12, .16], .006)
            self.cab.append(malha(self.nome + "_touca", v, f, mat))
        if tipo == "rabo":
            self.cab.append(self._tubo([c + [-.10, 0, .05], c + [-.17, 0, .03], c + [-.19, 0, -.08], c + [-.16, .01, -.20]], .024, mat))

    def _fone(self, c, mats):
        pts = [c + [-.005, math.cos(a) * .100, .012 + math.sin(a) * .128] for a in np.linspace(0, math.pi, 13)]
        self.cab.append(self._tubo(pts, .0095, mats["preto"]))
        for s in (1, -1):
            bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=.040, depth=.034, location=c + [-.004, s * .096, .002], rotation=(math.pi / 2, 0, 0))
            o = bpy.context.object; b = o.modifiers.new("b", "BEVEL"); b.width = .010; b.segments = 4; bpy.ops.object.shade_smooth(); o.data.materials.append(mats["preto"]); self.cab.append(o)
            bpy.ops.mesh.primitive_torus_add(major_radius=.027, minor_radius=.0028, location=c + [-.004, s * .1140, .002], rotation=(math.pi / 2, 0, 0))
            o = bpy.context.object; o.data.materials.append(mats["led"]); self.cab.append(o)
        self.cab.append(self._tubo([c + [.01, .10, -.02], c + [.07, .095, -.065], c + [.105, .045, -.07]], .0035, mats["preto"]))

    # ---- pose: deslocamentos em metros e graus
    def posar(self, k):
        r = {n: v.copy() for n, v in self.r.items()}
        inc, lado, tor = (math.radians(k.get(n, 0)) for n in ("inclina", "lado", "torce"))
        sobe = k.get("sobe", 0)
        base = r["quadril"]
        R1 = eul(lado, inc, tor)
        q1 = base + np.array([k.get("frente", 0), 0, sobe])
        def tr(p, resp=0): return R1 @ (p - base) + q1 + np.array([0, 0, resp])
        resp = k.get("resp", 0)
        for n in ("peito", "pesc", "cab", "omb_e", "omb_d"): r[n] = tr(self.r[n], resp if n != "peito" else resp * .6)
        r["quadril"] = q1
        omb = k.get("ombros", 0)
        for l, s in (("e", 1), ("d", -1)):
            r["omb_" + l] = r["omb_" + l] + np.array([0, 0, omb + k.get("omb_" + l, 0)])
            alvo = np.array(k.get("mao_" + l, self.r["mao_" + l]), float) + np.array(k.get("dmao_" + l, (0, 0, 0)), float)
            polo = np.array(k.get("polo_" + l, (-.35, s * .75, -.9)), float)
            r["cot_" + l], r["mao_" + l] = ik(r["omb_" + l], alvo, self.l1, self.l2, polo)
            r["coxa_" + l] = self.r["coxa_" + l] + np.array([k.get("frente", 0), 0, sobe])
        Ts = []
        for a, b in self.ossos:
            R = R1 if a in ("quadril", "peito") else rot_min(self.r[b] - self.r[a], r[b] - r[a])
            Ts.append((R, self.r[a], r[a]))
        G = np.array(Matrix.Rotation(self.giro, 3, "Z"))
        for o, v, w, ossos in self.partes:
            out = np.zeros_like(v)
            for j, i in enumerate(ossos):
                R, a0, a1 = Ts[i]
                if o.name.endswith("_maos"):   # a mão acompanha o alvo e só herda parte do giro do braço
                    l = "e" if i == 3 else "d"
                    a0, a1 = self.r["mao_" + l], r["mao_" + l]
                    R = np.array(k["rmao_" + l]) if "rmao_" + l in k else np.eye(3)
                    vv = (v - a0)
                    dd = k.get("dedos_" + l)
                    if dd is not None:
                        fr = np.clip((vv[:, 0] - .055) / .04, 0, 1)
                        idx = np.clip(np.round(vv[:, 1] / .017 + 1.5), 0, 3).astype(int)
                        vv = vv + np.stack([0 * fr, 0 * fr, fr * np.array(dd)[idx]], 1)
                    out += w[:, j:j + 1] * (vv @ R.T + a1)
                else:
                    out += w[:, j:j + 1] * ((v - a0) @ R.T + a1)
            out = out @ G.T + self.origem
            o.data.vertices.foreach_set("co", out.astype(np.float32).ravel())
            o.data.update()
        Rc = R1 @ eul(*(math.radians(k.get(n, 0)) for n in ("cab_lado", "cab_baixa", "cab_gira")))
        piv = self.r["cab"] - [0, 0, .02]
        M = np.eye(4); M[:3, :3] = G @ Rc; M[:3, :3] *= ESC; M[:3, 3] = G @ (r["cab"] - [0, 0, .02]) + self.origem - ESC * G @ Rc @ piv
        M = Matrix(M.tolist())
        for o, b in zip(self.cab, self.base_cab): o.matrix_world = M @ b
