"""Continuidade do movimento: nas trocas de trecho a pose herda posição e velocidade do trecho anterior (inércia) e um filtro curto tira o resto dos trancos."""
import numpy as np
from scipy.spatial.transform import Rotation as Ro
K = 11.; EPS = 1 / 96
def rv(A, B): return Ro.from_matrix(A @ B.T).as_rotvec()
class Suave:
    def __init__(s, ator, trocas, sig=.95, fps=24, t0=0., t1=33., periodo=None):
        s.a = ator; s.m = ator.m; s.q0 = s.m.quadro; s.m.quadro = s.quadro; s.tr = trocas; s.of = {}; s.cap = None; s.fps = fps; s.sig = sig; s.t0, s.t1, s.per = t0, t1, periodo; s.mem = {}; s.t = 0.; s.puro = False
    def args(s, t):
        s.cap = []; s.puro = True; s.t = t
        try: s.a.em(t)
        finally: A = s.cap[-1]; s.cap = None; s.puro = False
        return A
    def salto(s, tb):
        """Diferença de valor e de velocidade entre os dois lados da troca."""
        if tb in s.of: return s.of[tb]
        a1, a0, b0, b1 = s.args(tb - EPS - 1e-5), s.args(tb - 1e-5), s.args(tb + 1e-5), s.args(tb + EPS + 1e-5); D = {}
        def num(f): va, vb = (f(a0) - f(a1)) / EPS, (f(b1) - f(b0)) / EPS; return f(a0) - f(b0), va - vb
        an = lambda x: (x + np.pi) % (2 * np.pi) - np.pi
        D["xy"] = num(lambda q: np.asarray(q["xy"], float)); D["z"] = num(lambda q: float(q["z"])); D["rumo"] = (an(a0["rumo"] - b0["rumo"]), an(a0["rumo"] - a1["rumo"]) / EPS - an(b1["rumo"] - b0["rumo"]) / EPS); D["R"] = {}
        for n in a0["R"]:
            if n in b0["R"]: D["R"][n] = (rv(a0["R"][n], b0["R"][n]), rv(a0["R"][n], a1["R"][n]) / EPS - rv(b1["R"][n], b0["R"][n]) / EPS)
        D["m"] = {}
        for l in "LR":
            if all(l in q["maos"] and q["maos"][l][1] > .5 for q in (a0, a1, b0, b1)): f = lambda q: np.asarray(q["maos"][l][0], float); D["m"][l] = (*num(f), rv(a0["maos"][l][2], b0["maos"][l][2]))
        s.of[tb] = D; return D
    def quadro(s, p, rumo, xy, pes, maos, ded, olhar=None, fala=0.):
        if s.cap is not None: s.cap.append(dict(R=dict(p["R"]), z=p["z"], xy=np.array(xy, float), rumo=rumo, maos=dict(maos))); return s.q0(p, rumo, xy, pes, maos, ded, olhar, fala)
        R, z, xy, maos = dict(p["R"]), p["z"], np.array(xy, float), dict(maos); t = s.t
        for tb in s.tr:
            u = t - tb
            if not 0 <= u < .9: continue
            e = np.exp(-K * u); g = lambda d: np.asarray(d[0]) * (1 + K * u) * e + np.clip(np.asarray(d[1]), -6, 6) * u * e; D = s.salto(tb); xy = xy + g(D["xy"]); z = z + float(g(D["z"])); rumo = rumo + float(g(D["rumo"]))
            for n, d in D["R"].items():
                if n in R: R[n] = Ro.from_rotvec(g(d)).as_matrix() @ R[n]
            for l, d in D["m"].items():
                if l in maos: al, w, Rm = maos[l]; maos[l] = (np.asarray(al) + g(d), w, Ro.from_rotvec(d[2] * (1 + K * u) * e).as_matrix() @ Rm)
        return s.q0(dict(p, R=R, z=z), rumo, xy, pes, maos, ded, olhar, fala)
    def cru(s, t):
        t = float(np.clip(t, s.t0, s.t1 - 1e-6)) if s.per is None else t % s.per
        k = round(t * s.fps * 64)
        if k not in s.mem:
            [s.salto(tb) for tb in s.tr if 0 <= t - tb < .9]; s.t = t; L, G, P, pr = s.a.em(t); s.mem[k] = (dict(L), G, P, pr)
            if len(s.mem) > 40: s.mem.pop(next(iter(s.mem)))
        return s.mem[k]
    def em(s, t):
        W = np.exp(-.5 * (np.arange(-3, 4) / s.sig) ** 2); W /= W.sum(); Q = [s.cru(t + k / s.fps) for k in range(-3, 4)]; c = Q[3]; G = sum(w * q[1] for w, q in zip(W, Q)); U, _, Vt = np.linalg.svd(G); G = U @ Vt; P = sum(w * q[2] for w, q in zip(W, Q)); pr = {}
        for n, v in c[3].items():
            V = [q[3].get(n, v) for q in Q]
            if isinstance(v, tuple):
                x = [sum(w * np.asarray(q[i], float) for w, q in zip(W, V)) for i in range(len(v))]; x[1:] = [y / max(np.linalg.norm(y), 1e-9) for y in x[1:]]; pr[n] = tuple(x)
            else: pr[n] = float(sum(w * float(q) for w, q in zip(W, V)))
        return c[0], G, P, pr
TROCAS = {"jogador": [5.25, 6.6, 10.75, 12.0, 18.2, 21.05], "tecnico": [9.4, 12.75, 16.4], "volta": [1.4, 7.1, 8.35]}
