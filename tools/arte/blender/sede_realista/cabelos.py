"""Cabelos em fios (Cycles): cacheado, bagunçado, rabo, curto, degradê e social."""
import bpy, numpy as np, math
from scipy.spatial import cKDTree
def suave(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def un(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
LINHA = ([0, 25, 45, 62, 74, 84, 92, 104, 120, 140, 160, 180], [.060, .059, .050, .032, .004, -.014, .014, .018, .000, -.040, -.062, -.066])
LINHA_F = ([0, 25, 42, 54, 63, 78, 87, 100, 108, 120, 140, 160, 180], [.060, .055, .040, .018, -.010, -.030, .006, .002, -.030, -.055, -.072, -.080, -.082])   # cabelo preso: desce na têmpora e contorna a orelha
EST = {
 #            fios  comp(topo,lado,nuca)     cacho(raio,voltas) mecha  levanta  desordem raio_fio
 "cacheado": (26000, (.052, .020, .016), (.0060, 3.6), 520, .80, .30, .00016),
 "baguncado": (24000, (.085, .048, .036), (.0040, 1.0), 300, .60, .38, .00015),
 "rabo": (30000, (.150, .150, .150), (.0008, .6), 260, .06, .05, .00015),
 "curto": (24000, (.030, .010, .008), (.0010, .5), 380, .85, .28, .00016),
 "degrade": (30000, (.014, .004, .003), (.0022, 3.0), 900, 1.0, .25, .00016),
 "raspado": (26000, (.0035, .0028, .0024), (.0002, .3), 900, 1.0, .20, .00015),
 "black": (34000, (.058, .052, .046), (.0042, 5.0), 1500, 1.0, .22, .00015),
 "solto": (30000, (.36, .34, .30), (.0045, 2.2), 420, .06, .07, .00016),
 "chanel": (30000, (.215, .165, .12), (.0012, .6), 420, .06, .05, .00016),
 "social": (30000, (.044, .016, .012), (.0008, .4), 1600, .30, .12, .00015)}
def faz(p):
    est = p.q["cabelo"]; N, comp, (rc, vol), nm, lev, des, rf = EST[est]; g = np.random.default_rng(abs(hash(p.id)) % 999 if 0 else sum(map(ord, p.id))); V, NR = p.Vc, p.Nc
    ol = (p.J["l-eye"] + p.J["r-eye"]) / 2; topo = p.topo; c = np.array([0, ol[1] + .098, ol[2] + .035]); p.cab_c = c
    def az(P): return np.degrees(np.arctan2(np.abs(P[:, 0]), -(P[:, 1] - c[1])))
    def nivel(P): return P[:, 2] - ol[2] - np.interp(az(P), *(LINHA_F if est == "rabo" else LINHA))
    F = np.array([list(f.vertices) for f in p.cor_o.data.polygons]); T = np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]]); ce = V[T].mean(1); T = T[(nivel(ce) > -.012) & (ce[:, 2] > ol[2] - (.105 if est == "rabo" else .085)) & (np.abs(ce[:, 0]) < .098)]
    if est == "rabo": pass
    a = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1); k = g.choice(len(T), int(N * 1.6), p=a / a.sum()); u = g.random((len(k), 2)); u = np.where(u.sum(1, keepdims=True) > 1, 1 - u, u); w = np.c_[1 - u.sum(1), u]
    R = (V[T[k]] * w[..., None]).sum(1); n = un((NR[T[k]] * w[..., None]).sum(1)); nv = nivel(R) + g.normal(0, .0025 if est != "rabo" else .0045, len(R)); orelha = (np.abs(R[:, 0]) > .074 * 1.0) & (n[:, 0] * np.sign(R[:, 0]) < .4) & (R[:, 2] < ol[2] + .02); ok = (nv > 0) & ~orelha; R, n, nv = R[ok][:N], n[ok][:N], nv[ok][:N]; M = len(R)
    alt = suave(ol[2] + .035, ol[2] + .085, R[:, 2]); tras = suave(95, 150, az(R)); L = comp[0] * alt + (1 - alt) * (comp[1] * (1 - tras) + comp[2] * tras); L *= g.uniform(.78, 1.08, M) * (.45 + .55 * suave(0, .018, nv)); S = 14 if rc < .002 else 22; S = 5 if est == "raspado" else S
    mt = g.choice(M, nm, replace=False); cl = cKDTree(R[mt]).query(R)[1]; fas = g.uniform(0, 2 * math.pi, nm)[cl] + g.normal(0, .35, M); sg = g.choice([-1, 1], nm)[cl]
    # direção do penteado
    x = R[:, 0]; fr = np.array([0, -1., 0]); lado = np.stack([np.sign(x + .02), 0 * x, 0 * x], 1)
    if est == "cacheado": fl = un(R - c) * .8 + lado * .25 + fr * .35 * suave(.02, -.09, R[:, 1:2] - c[1])
    elif est == "baguncado": fl = lado * .55 + fr * .50 + np.array([.35, 0, 0]) * alt[:, None]
    elif est in ("black", "raspado"): fl = un(R - c)
    elif est in ("solto", "chanel"): sx = np.sign(x + (.018 if est == "solto" else -.022)); fl = np.stack([sx * .62, .42 - .25 * suave(.0, .06, np.abs(x)), -.35 + 0 * x], 1)
    elif est == "curto": fl = fr * .55 + np.array([0, 0, .5]) * alt[:, None] + (1 - alt[:, None]) * np.array([0, .3, -.7])
    elif est == "degrade": fl = n * 1.
    elif est == "social": fl = np.array([.85, .30, .05]) * alt[:, None] * np.where(x > -.03, 1, -.8)[:, None] + (1 - alt[:, None]) * np.array([0, .65, -.55])
    else: rabo = np.array([0, c[1] + .098, ol[2] + .045]); fl = rabo - R
    fl = un(fl + g.normal(0, des, (M, 3)) * .6 + (g.normal(0, des, (nm, 3)))[cl])
    kd = cKDTree(V[V[:, 2] > ol[2] - .20]); VV, NN = V[V[:, 2] > ol[2] - .20], NR[V[:, 2] > ol[2] - .20]; P = np.zeros((M, S, 3)); P[:, 0] = R - n * .001; q = R.copy(); d = n.copy(); camada = .0012 + g.random(M) * (.006 if est != "rabo" else .0035)
    if est == "rabo":
        cai = g.random(M) ** .5; Lr = np.linalg.norm(rabo - R, axis=1); fim = .20 * g.uniform(.75, 1.05, M); off = g.normal(0, 1, (M, 3)) * [.011, .009, .009]; tot = Lr + fim
        for j in range(1, S):
            t = j / (S - 1) * tot / Lr; ft = np.minimum(t, 1)[:, None]; A = R + (rabo - R) * ft; ex = np.maximum(0, t - 1) * Lr; y = ex / .22; A = A + np.stack([0 * y, .030 * np.sin(np.minimum(y * 2.2, 1.57)) + .008 * y, .012 * np.sin(np.minimum(y * 5, 3.14)) - .205 * np.maximum(y - .06, 0)], 1); esp = np.where(t < 1, .25 + .0 * t, .35 + 1.1 * np.sin(np.clip(y, 0, 1) * 2.4)) * suave(.75, 1.0, t); A = A + off * esp[:, None]
            dd, i = kd.query(A); h = ((A - VV[i]) * NN[i]).sum(1); A = A + NN[i] * np.maximum(0, camada + .002 - h)[:, None] * (t < 1.02)[:, None]; P[:, j] = A
    else:
        longo = est in ("solto", "chanel"); u_cai = np.random.default_rng(3).random(nm)[cl]
        if longo: Vt = p.V[p.gr["body"]]; kd2 = cKDTree(Vt); Nt = np.zeros_like(Vt); Nt[:] = 0; bm_n = p.Nc; kd2 = cKDTree(V); S = 34; P = np.zeros((M, S, 3)); P[:, 0] = R - n * .001
        for j in range(1, S) if longo else ():   # cai pelo próprio peso, contornando a cabeça e os ombros vestidos
            t = j / (S - 1); s_ = t * L; b = suave(0, .014, s_)[:, None]; g_ = suave(.004, .060, s_)[:, None]; d = un(n * (1 - b) + fl * b * (1 - g_) + np.array([0, 0, -1.]) * g_ * 1.8); q = q + d * (L / (S - 1))[:, None]
            dd, i = kd2.query(q); h = ((q - V[i]) * NR[i]).sum(1); fol = camada * 1.2 + .020 * suave(ol[2] - .17, ol[2] - .21, q[:, 2]); q = q + NR[i] * (np.clip(fol - h, 0, .02) * (dd < .08))[:, None]
            livre = .069 * suave(ol[2] + .085, ol[2] + .030, q[:, 2]) * suave(c[1] - .005, c[1] - .040, q[:, 1]) * (.86 + .28 * u_cai); falta = np.maximum(livre - q[:, 0] * sx, 0); q[:, 0] += sx * falta * .55; q[:, 1] += falta * .25   # abre o rosto
            q[:, 0] -= np.sign(q[:, 0]) * np.maximum(np.abs(q[:, 0]) - .078, 0) * .10 * (q[:, 2] > ol[2] - .16)   # encosta no rosto em vez de armar
            P[:, j] = q
        for j in range(1, S) if not longo else ():
            t = j / (S - 1); b = suave(0, 1 - lev * .55, t); d = un(n * (1 - b * (1 - lev * .45)) + fl * (b * .95 + .12) + np.array([0, 0, -1.]) * t * (.55 if rc > .002 else .35) * (1 - .6 * lev)); q = q + d * (L / (S - 1))[:, None]; dd, i = kd.query(q); h = ((q - VV[i]) * NN[i]).sum(1); q = q + NN[i] * np.maximum(0, camada - h)[:, None]; P[:, j] = q
    t = np.linspace(0, 1, S)[None, :, None]; cen = P[mt][cl] - R[mt][cl][:, None] + (R[mt][cl] * .35 + R * .65)[:, None]; jm = dict(cacheado=.80, baguncado=.62, rabo=.0, curto=.55, degrade=.55, social=.22, raspado=.2, black=.45, solto=.30, chanel=.22)[est]; P = P * (1 - jm * t ** 1.2) + cen * jm * t ** 1.2
    if rc:
        dv = un(np.gradient(P, axis=1)); e1 = un(np.cross(dv, [0.3, .2, 1.])); e2 = np.cross(dv, e1); th = fas[:, None] + sg[:, None] * t[..., 0] * vol * 2 * math.pi * g.uniform(.85, 1.15, nm)[cl][:, None]; am = rc * suave(0, .25, t[..., 0]) * g.uniform(.6, 1.25, nm)[cl][:, None]; P = P + e1 * (np.cos(th) * am)[..., None] + e2 * (np.sin(th) * am)[..., None]
    P += np.cumsum(g.normal(0, 1, P.shape), 1) * .00035 * t; h = bpy.data.hair_curves.new(p.id + "_cabelo"); h.add_curves([S] * M); h.position_data.foreach_set("vector", P.astype(np.float32).reshape(-1)); ra = h.attributes.get("radius") or h.attributes.new("radius", "FLOAT", "POINT"); ra.data.foreach_set("value", np.broadcast_to(rf * 1.5 * (1 - .75 * np.linspace(0, 1, S) ** 2), (M, S)).astype(np.float32).reshape(-1))
    o = bpy.data.objects.new(p.id + "_cabelo", h); bpy.context.collection.objects.link(o); m = bpy.data.materials.new(p.id + "_cabelo"); m.use_nodes = True; nt = m.node_tree; nt.nodes.remove(nt.nodes["Principled BSDF"]); b = nt.nodes.new("ShaderNodeBsdfHairPrincipled"); b.model = "CHIANG"; b.parametrization = "COLOR"; b.inputs["Color"].default_value = (*p.q["cor"], 1); b.inputs["Roughness"].default_value = .5; b.inputs["Radial Roughness"].default_value = .6; b.inputs["Random Roughness"].default_value = .2; [setattr(x, "default_value", .25) for x in b.inputs if x.name == "Random Color"]
    nt.links.new(b.outputs[0], [x for x in nt.nodes if x.type == "OUTPUT_MATERIAL"][0].inputs[0]); h.materials.append(m); p.fios = o; p.cola(o)
    # couro cabeludo mais escuro sob o cabelo
    r = p.cor_o.data.attributes.new("raspado", "FLOAT", "POINT"); r.data.foreach_set("value", (suave(-.004, .010, nivel(V)) * (V[:, 2] > ol[2] - (.105 if est == "rabo" else .09)) * (np.abs(V[:, 0]) < .1) * .85 * (np.abs(V[:, 0]) < .079)).astype(np.float32))
    if est == "rabo":   # o retrato traz fios soltos na testa: perto da linha do cabelo vale a pele lisa
        fr_ = p.cor_o.data.attributes["frente"]; v_ = np.empty(len(V), np.float32); fr_.data.foreach_get("value", v_); fr_.data.foreach_set("value", (v_ * (1 - suave(-.024, -.010, nivel(V)))).astype(np.float32))
