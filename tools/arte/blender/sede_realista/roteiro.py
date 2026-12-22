"""Roteiro do teste: jogador joga → gira a cadeira → levanta → anda até a copa → pega e bebe café → senta na mesa → conversa com o técnico."""
import numpy as np, math
from scipy.spatial.transform import Rotation as Ro, Slerp
from scipy.ndimage import gaussian_filter1d as gau
import movim as mv
FPS = 24; Z = lambda a: Ro.from_euler("z", a).as_matrix(); X = lambda a: Ro.from_euler("x", a).as_matrix(); Y = lambda a: Ro.from_euler("y", a).as_matrix()
def sv(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * t * (t * (6 * t - 15) + 10)
def slerp(A, B, w):
    if w <= 0: return A
    if w >= 1: return B
    return A @ Ro.from_rotvec(Ro.from_matrix(A.T @ B).as_rotvec() * w).as_matrix()
PASSADA = {}
class Ator:
    def __init__(s, esq, tenis=.0):
        s.e = esq; s.B = {}; s.quad = [] ; s.solo = tenis
    def cap(s, nome):
        if nome not in s.B:
            b = mv.Bvh(nome); esc = s.e.quadril / (b.P[0, b["Hips"], 2] - b.P[0, [b["LeftFoot"], b["RightFoot"]], 2].mean() + 0) * (s.e.quadril - s.e.torn) / s.e.quadril; R = s.e.retarget(b); s.B[nome] = (b, R, esc)
        return s.B[nome]
    def pose(s, nome, t, frente=True):
        """Pose da captura no instante t (s): rotações com o rumo do quadril removido, altura do quadril e rumo."""
        b, R, esc = s.cap(nome); k = np.clip(t * b.fps + 1, 1, b.n - 1.001); i = int(k); f = k - i; G = {n: slerp(r[i], r[min(i + 1, b.n - 1)], f) for n, r in R.items()}; p = b.P[i, 0] * (1 - f) + b.P[min(i + 1, b.n - 1), 0] * f; fr = G["root"] @ [0, -1, 0]; ru = math.atan2(fr[1], fr[0]) + math.pi / 2; M = Z(-ru); return dict(R={n: M @ g for n, g in G.items()}, z=(p[2] - b.P[0, [b["LeftFoot"], b["RightFoot"]], 2].mean()) * esc + s.e.torn, xy=p[:2] * esc, ru=ru)
    def anda(s, fase, nome="16_16"):
        """Ciclo de caminhada fechado: fase 0..1."""
        if nome not in PASSADA:
            b = mv.Bvh(nome); d = b.P[:, b["LeftFoot"]] - b.P[:, b["RightFoot"]]; v = b.P[-1, 0] - b.P[1, 0]; v = v[:2] / np.linalg.norm(v[:2]); q = gau(d[:, :2] @ v, 4); pk = [i for i in range(30, b.n - 30) if q[i] == q[max(0, i - 25):i + 26].max() and q[i] > 0]; PASSADA[nome] = (pk, b.n)
        pk = PASSADA[nome][0]; b, R, esc = s.cap(nome); a, c = pk[-2], pk[-1]; T = (c - a) / b.fps; s.ciclo = T; s.passo = np.linalg.norm(b.P[c, 0, :2] - b.P[a, 0, :2]) * esc; f = fase % 1; A = s.pose(nome, (a - 1) / b.fps + f * T); w = sv(.82, 1, f)
        if w > 0: C = s.pose(nome, (a - 1) / b.fps + (f - 1) * T); A = mescla(A, C, w)
        return A
def mescla(A, B, w): return dict(R={n: slerp(A["R"][n], B["R"][n], w) for n in A["R"]}, z=A["z"] * (1 - w) + B["z"] * w)
def caminho(P, n=400):
    """Curva suave pelos pontos; devolve posição e rumo por comprimento."""
    from scipy.interpolate import CubicSpline
    P = np.array(P, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; c = CubicSpline(d, P, bc_type="natural"); u = np.linspace(0, d[-1], n); q = c(u); L = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; dq = c(u, 1); r = np.unwrap(np.arctan2(dq[:, 1], dq[:, 0])); return L[-1], lambda l: (np.array([np.interp(l, L, q[:, 0]), np.interp(l, L, q[:, 1])]), np.interp(l, L, gau(r, n * .06 / max(L[-1], .5))))
def sentado(e, alt=.50, recosta=0., t=0., abre=.13):
    """Pose sentada de base: rosto para -y."""
    R = {"root": X(-.10 - recosta)}; sp = .05 + recosta; R["spine05"] = X(-.06 - recosta); R["spine03"] = X(.03 - recosta * .7); R["spine01"] = X(.12 - recosta * .4); R["neck01"] = X(.16); R["neck03"] = X(.10); R["head"] = X(.04)
    for l, x in (("L", 1), ("R", -1)):
        i = e.i; dq = e.H[i["lowerleg01." + l]] - e.H[i["upperleg01." + l]]; dc = e.H[i["foot." + l]] - e.H[i["lowerleg01." + l]]; R["upperleg01." + l] = mv.entre(dq, [x * abre, -1, -.05]) @ np.eye(3); R["lowerleg01." + l] = mv.entre(dc, [x * .02, -.02, -1]); R["foot." + l] = Z(x * .12); R["clavicle." + l] = np.eye(3)
        da = e.H[i["lowerarm01." + l]] - e.H[i["upperarm01." + l]]; R["upperarm01." + l] = mv.entre(da, [x * .16, -.20, -1]); df = e.H[i["wrist." + l]] - e.H[i["lowerarm01." + l]]; R["lowerarm01." + l] = mv.entre(df, [-x * .12, -1, -.10]); R["wrist." + l] = R["lowerarm01." + l]
    return dict(R=R, z=alt)
