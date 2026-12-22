"""Coreografia completa do teste. gera(esq, papel) → lista de quadros: rotações, posições, objetos na mão, cadeira."""
import numpy as np, math
from roteiro import *
LX_CAF = (4.55, 7.53); POSTO = np.array([.92, 6.62]); CAD_J = (np.array([4.20, 5.98]), math.radians(-86)); CAD_T = (np.array([2.93, 4.78]), math.radians(14)); CANECA_MESA = np.array([4.02, 5.17, .763])
DUR = 33.0
def dirz(a): return np.array([math.cos(a), math.sin(a)])
class Pes:
    """Plano de passos: cada pé fica parado entre um pouso e o próximo."""
    def __init__(s, e, ini): s.e = e; s.p = {l: [(-9., np.array(q[0], float), q[1])] for l, q in ini.items()}; i = e.i; s.dur = .40; s.calc = {l: dict(tor=e.H[i[f"foot.{l}"]], bola=e.H[i[f"toe2-1.{l}"]] * [1, 1, 0]) for l in "LR"}
    def pousa(s, l, t, xy, yaw): s.p[l].append((t, np.array(xy, float), yaw))
    def em(s, l, t):
        Q = s.p[l]; k = max(i for i, q in enumerate(Q) if q[0] <= t + 1e-9); a = Q[k]; prox = Q[k + 1] if k + 1 < len(Q) else None; c = s.calc[l]; tor = c["tor"]; frente = np.linalg.norm(c["bola"][:2] - tor[:2]); alt = tor[2]
        def amp(p, q): return np.clip(np.linalg.norm(q[1] - p[1]) / .95, .12, 1.)
        def base(xy, yaw, th):   # torno a partir do pé plantado, girando no calcanhar (th>0) ou na ponta (th<0)
            f = np.array([math.cos(yaw), math.sin(yaw), 0]); piv = f * (frente if th < 0 else -.055); v = np.array([0, 0, alt]) - piv; w = v @ f; z = v[2]; return np.array([*xy, 0]) + piv + f * (w * math.cos(th) - z * math.sin(th)) + np.array([0, 0, w * math.sin(th) + z * math.cos(th)])
        def stance(t, a, q0, prox):
            th = 0.
            if q0 is not None: th += math.radians(17) * amp(q0, a) * (1 - sv(0, .13, t - a[0]))
            if prox is not None: li = prox[0] - s.dur; th -= math.radians(42) * amp(a, prox) * sv(li - .26, li + .02, t)
            return th
        q0 = Q[k - 1] if k else None
        if prox is None or t < prox[0] - s.dur: th = stance(t, a, q0, prox); return base(a[1], a[2], th), a[2], th
        li = prox[0] - s.dur; u = (t - li) / s.dur; A = amp(a, prox); th0 = stance(li, a, q0, prox); P0 = base(a[1], a[2], th0); th1 = math.radians(17) * A; P1 = base(prox[1], prox[2], th1); w = sv(-.12, 1.0, u) if u > 0 else 0; w0 = sv(-.12, 1., 0); w = (w - w0) / (1 - w0); dy = (prox[2] - a[2] + math.pi) % (2 * math.pi) - math.pi; th = np.interp(u, [0, .22, .62, .88, 1], [th0, th0 * 1.12, math.radians(2) * A, th1 * 1.05, th1]); P = P0 * (1 - w) + P1 * w; P[2] = P0[2] * (1 - sv(0, .75, u)) + P1[2] * sv(0, .75, u) + (.022 + .035 * A) * math.sin(math.pi * u) ** 1.3; return P, a[2] + dy * w, th
def planeja(pes, P, t0, t1, fim, prim="R", larg=.085, passo=.62):
    """Caminhada por P entre t0 e t1; o último par de passos cai em `fim` = {L: (xy, yaw), R: ...}. Devolve curso do quadril e fase."""
    comp, f = caminho(P); n = max(2, int(round(comp / passo))) + 1; cad = (t1 - t0) / (n + .3); T = t1 - t0; ac = min(.45, .28 * T)
    def curso(t):
        u = np.clip(t - t0, 0, T); v = comp / (T - ac); return np.where(u < ac, v * u * u / (2 * ac), np.where(u > T - ac, comp - v * (T - u) ** 2 / (2 * ac), v * (u - ac / 2)))
    pes.dur = min(.44, cad * .80); ordem = [prim, "L" if prim == "R" else "R"]
    for k in range(n + 1):
        l = ordem[k % 2]; tl = t0 + cad * (k + .8 if k else .85)
        if k >= n - 1: xy, yaw = fim[l]
        else: q = min(comp, float(curso(tl)) + passo * .46); p, r = f(q); s = 1 if l == "L" else -1; xy = p + np.array([-math.sin(r), math.cos(r)]) * larg * s; yaw = r + s * .10
        pes.pousa(l, min(tl, t1 + .12), xy, yaw)
    fase0 = 0. if prim == "R" else .5
    return dict(f=f, curso=curso, cad=cad, fase=lambda t: fase0 + (t - t0) / (2 * cad) - .02, comp=comp, t0=t0, t1=t1)
def par(xy, yaw, larg=.10, abre=.14, fr=0.): u = dirz(yaw); n = np.array([-u[1], u[0]]); return {l: (np.array(xy) + n * larg * s + u * fr, yaw + s * abre) for l, s in (("L", 1), ("R", -1))}
CURL = {"solta": [18, 24, 30, 34, 38], "teclado": [12, 38, 40, 40, 38], "mouse": [10, 22, 24, 30, 34], "caneca": [34, 58, 62, 62, 60], "tablet": [30, 52, 54, 54, 54], "aberta": [6, 8, 10, 14, 18]}
def dedos(e, l, nome, t=0., sem=0., mexe=0.):
    R = {}
    for f in range(1, 6):
        c = np.array(CURL[nome] if isinstance(nome, str) else nome)[f - 1] + mexe * 9 * math.sin(t * (9 + 2.3 * f) + f * 1.9 + sem) * max(0, math.sin(t * (1.7 + .4 * f) + f))
        for k in range(1, 4): n = f"finger{f}-{k}.{l}"; R[n] = Ro.from_rotvec(e.eixo[n] * math.radians(c * ([.35, .5, .55] if f == 1 else [.85, 1.05, .7])[k - 1])).as_matrix()
    return R
class Montador:
    def __init__(s, e, mex=0.): s.e = e; s.ab = mex
    def quadro(s, p, rumo, xy, pes, maos, ded, olhar=None, fala=0.):
        """p: pose base (rosto em -y); rumo: para onde olha; pes: {l: (torn, yaw, th)}; maos: {l: (alvo, peso, Rmao ou None)}"""
        e = s.e; i = e.i; H = Z(rumo + math.pi / 2); R = {n: H @ g for n, g in p["R"].items()}; e.loc = {}; 
        for l in "LR": e.loc.update(ded[l])
        if fala: e.loc["jaw"] = X(fala)
        for l, sg in (("L", 1), ("R", -1)):
            if s.ab: M = H @ Y(-sg * s.ab) @ H.T; R["upperarm01." + l] = M @ R["upperarm01." + l]; R["lowerarm01." + l] = M @ R["lowerarm01." + l]; R["wrist." + l] = M @ R["wrist." + l]
        if olhar is not None:
            al, w = olhar; raiz = np.array([*xy, p["z"]]); 
            for _ in range(1):
                G, P = e.fk(R, raiz); hd = P[i["head"]] + [0, 0, .08]; d = al - hd; f0 = R["head"] @ [0, -1, 0]; q = Ro.from_matrix(entre_(f0, d)).as_rotvec(); m = np.linalg.norm(q); q = q * min(1, math.radians(52) / max(m, 1e-6)) * w
                for n, k in (("spine01", .12), ("neck01", .40), ("neck03", .70), ("head", 1.0)): R[n] = Ro.from_rotvec(q * k).as_matrix() @ R[n]
                r = Ro.from_rotvec(q * .12).as_matrix()
                for l in "LR":
                    for n in ("clavicle.", "upperarm01.", "lowerarm01.", "wrist."): R[n + l] = r @ R[n + l]
        raiz = np.array([*xy, p["z"] + (e.H[i["root"], 2] - e.quadril)]); 
        # altura: nenhuma perna estica além do que tem
        for _ in range(3):
            G, P = e.fk(R, raiz); falta = 0.
            for l in "LR": h = P[i["upperleg01." + l]]; t = pes[l][0]; dxy = np.linalg.norm((t - h)[:2]); mx = (e.coxa + e.canela) * .992; zmax = t[2] + math.sqrt(max(mx ** 2 - dxy ** 2, .01)); falta = max(falta, h[2] - zmax)
            if falta <= 1e-4: break
            raiz = raiz - [0, 0, falta]
        G, P = e.fk(R, raiz); fr = np.array([*dirz(rumo), 0])
        for l, sg in (("L", 1), ("R", -1)):
            a = P[i["upperleg01." + l]]; t, yaw, th = pes[l]; po = np.array([*dirz(yaw), 0]); polo = (a + t) / 2 + fr * .6 + po * .6 + np.array([0, 0, .25]); k, t2 = mv.ik(a, t, e.coxa, e.canela, polo); d1 = e.H[i["lowerleg01." + l]] - e.H[i["upperleg01." + l]]; d2 = e.H[i["foot." + l]] - e.H[i["lowerleg01." + l]]; Hp = Z(math.atan2(*(fr + po)[[1, 0]]) + math.pi / 2)
            R["upperleg01." + l] = mv.entre(Hp @ d1, k - a) @ Hp; R["lowerleg01." + l] = mv.entre(Hp @ d2, t2 - k) @ Hp
            fd = e.H[i["toe2-1." + l]] - e.H[i["foot." + l]]; y0 = math.atan2(fd[1], fd[0]); Rf = Z(yaw - y0); ex = np.array([-math.sin(yaw), math.cos(yaw), 0]); R["foot." + l] = Ro.from_rotvec(-ex * th).as_matrix() @ Rf
            for d in range(1, 6): R[f"toe{d}-1.{l}"] = R["foot." + l] if th > 0 else Rf
        for l, (alvo, w, Rm) in maos.items():
            if w <= 0: continue
            G, P = e.fk(R, raiz); a = P[i["upperarm01." + l]]; c0 = P[i["lowerarm01." + l]]; m0 = P[i["wrist." + l]]; al = m0 * (1 - w) + np.asarray(alvo) * w; sg = 1 if l == "L" else -1; lado = np.array([-fr[1], fr[0], 0]) * sg; polo = (a + al) / 2 + (c0 - (a + m0) / 2) * (1 - w) * 3 + w * (lado * .35 - np.array([0, 0, .6]) - fr * .15); k, al2 = mv.ik(a, al, e.braco, e.ante, polo)
            R["upperarm01." + l] = mv.entre(c0 - a, k - a) @ R["upperarm01." + l]; dw = mv.entre(m0 - c0, al2 - k); R["lowerarm01." + l] = dw @ R["lowerarm01." + l]; R["wrist." + l] = slerp(dw @ R["wrist." + l], Rm, w) if Rm is not None else dw @ R["wrist." + l]
        # punho gira junto com o antebraço (evita torção de papel de bala)
        for l in "LR":
            A, B = R["lowerarm01." + l], R["wrist." + l]; ax = mv.un(A @ (e.H[i["wrist." + l]] - e.H[i["lowerarm01." + l]])); q = Ro.from_matrix(B @ A.T).as_rotvec(); tw = ax * (q @ ax); R["lowerarm02." + l] = Ro.from_rotvec(tw * .55).as_matrix() @ A
        G, P = e.fk(R, raiz); return G, P
def entre_(a, b): return mv.entre(a, b)
def mao(e, l, dedo, cima):
    """Rotação do punho: para onde os dedos apontam e para onde fica o lado do polegar."""
    i = e.i; H = e.H; d0 = mv.un(H[i[f"finger3-1.{l}"]] - H[i[f"wrist.{l}"]]); u0 = H[i[f"finger2-1.{l}"]] - H[i[f"finger5-1.{l}"]]; u0 = mv.un(u0 - d0 * (u0 @ d0)); d = mv.un(np.asarray(dedo, float)); u = np.asarray(cima, float); u = mv.un(u - d * (u @ d)); return np.stack([d, u, np.cross(d, u)], 1) @ np.stack([d0, u0, np.cross(d0, u0)], 1).T
def pega(e, l, G, P):
    """Centro da mão fechada e eixo da caneca."""
    i = e.i; w = i[f"wrist.{l}"]; k = P[i[f"finger3-1.{l}"]]; pal = -G[w] @ e.palma[l]; up = G[w] @ (e.H[i[f"finger2-1.{l}"]] - e.H[i[f"finger5-1.{l}"]]); d = mv.un(k - P[w]); up = mv.un(up - d * (up @ d)); return k + pal * .046 + d * .018, up, d, pal
def ruido(t, s, v=1.): return math.sin(t * .9 * v + s) * .5 + math.sin(t * 1.73 * v + s * 2.1) * .3 + math.sin(t * 2.9 * v + s * 3.7) * .2
