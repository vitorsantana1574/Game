"""Ajusta o crânio de cada pessoa aos pontos do retrato e grava a textura do rosto projetada (UV frontal)."""
import numpy as np, gente, cv2, json
from scipy.optimize import lsq_linear
from scipy.interpolate import RBFInterpolator
GENTE = json.load(open("elenco.json")); MB = np.load("marcos_base.npz"); MR = np.load("marcos.npz"); saida = {}
ESPELHO = None
P = gente.pares(); PULA = ("ears/", "eyebrows/", "eyes/l-eye-bag", "head/head-trans", "head/head-angle", "neck/", "head/head-back", "head/head-scale-depth", "nose/nose-flaring", "head/head-age", "eyes/l-eye-push")
P = {k: v for k, v in P.items() if not k.startswith(PULA)}
def tri_em(px, V2, T, z):
    a, b, c = V2[T[:, 0]], V2[T[:, 1]], V2[T[:, 2]]; d = (b[:, 1] - c[:, 1]) * (a[:, 0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (a[:, 1] - c[:, 1]); d = np.where(abs(d) < 1e-12, 1e-12, d)
    u = ((b[:, 1] - c[:, 1]) * (px[0] - c[:, 0]) + (c[:, 0] - b[:, 0]) * (px[1] - c[:, 1])) / d; v = ((c[:, 1] - a[:, 1]) * (px[0] - c[:, 0]) + (a[:, 0] - c[:, 0]) * (px[1] - c[:, 1])) / d; w = 1 - u - v
    ok = np.where((u > -.001) & (v > -.001) & (w > -.001))[0]
    if not len(ok): return None
    y = u[ok] * z[T[ok, 0]] + v[ok] * z[T[ok, 1]] + w[ok] * z[T[ok, 2]]; i = ok[np.argmin(y)]; return T[i], np.array([u[i], v[i], w[i]])
for g in "mf":
    B = np.load(f"base_{g}.npz"); V, F = B["V"].astype(float), B["F"]; cam = np.load(f"cam_{g}.npy"); vivo = np.zeros(len(V), bool); vivo[B["body"]] = 1; vivo &= V[:, 2] > V[:, 2][B["body"]].max() - .32
    T = np.concatenate([F[:, [0, 1, 2]], F[:, [0, 2, 3]]]); T = T[vivo[T].all(1)]
    dist = V[:, 1] - cam[1]; pr = np.stack([.5 + (V[:, 0] - cam[0]) / dist / cam[3], .5 - (V[:, 2] - cam[2]) / dist / cam[3]], 1) * 1000
    L = MB[g][:468, :2]; C = [tri_em(p, pr, T, V[:, 1]) for p in L]; bom = np.array([i for i, c in enumerate(C) if c is not None]); I = np.array([C[i][0] for i in bom]); W = np.array([C[i][1] for i in bom]); print(g, len(bom), "pontos na malha")
    X0 = (V[I] * W[..., None]).sum(1); nomes = list(P); D = np.stack([sum(gente.alvo(x) for x in P[k]) for k in nomes]); DL = np.stack([(d[I] * W[..., None]).sum(1) for d in D], 0)   # K,L,3
    olhos = (V[B["helper_l_eye"]].mean(0) + V[B["helper_r_eye"]].mean(0)) / 2
    for q in GENTE:
        if q["rosto"][0] != g: continue
        A = MR[q["rosto"]][bom, :2]; w = np.zeros(len(nomes)); prof = 1.7
        # rotação no plano: olha a linha dos olhos
        e = MR[q["rosto"]][[33, 263], :2]; ang = np.arctan2(e[1, 1] - e[0, 1], e[1, 0] - e[0, 0]); R = np.array([[np.cos(ang), np.sin(ang)], [-np.sin(ang), np.cos(ang)]]); mc = A.mean(0); A = (A - mc) @ R.T
        for it in range(6):
            X = X0 + np.tensordot(w, DL, 1); k = prof / (prof + X[:, 1] - X0[:, 1].min())   # perspectiva fraca
            u = np.stack([X[:, 0] * k, -(X[:, 2] - olhos[2]) * k], 1); um = u.mean(0); am = A.mean(0); s = ((A - am) * (u - um)).sum() / ((u - um) ** 2).sum(); t = am - s * um
            alvo2 = (A - t) / s; r = alvo2 - np.stack([X0[:, 0] * k, -(X0[:, 2] - olhos[2]) * k], 1); M = np.stack([DL[:, :, 0] * k, -DL[:, :, 2] * k], 2).reshape(len(nomes), -1).T
            reg = .0016 * np.eye(len(nomes)) * np.sqrt(len(bom) / 10); w = lsq_linear(np.vstack([M, reg]), np.concatenate([r.reshape(-1), np.zeros(len(nomes))]), (0, .95)).x
        X = X0 + np.tensordot(w, DL, 1); k = prof / (prof + X[:, 1] - X0[:, 1].min()); u = np.stack([X[:, 0] * k, -(X[:, 2] - olhos[2]) * k], 1); res = np.abs(alvo2 - u).mean() * 1000
        NV = V + np.tensordot(w, D, 1); kk = prof / (prof + NV[:, 1] - X0[:, 1].min()); uv = np.stack([NV[:, 0] * kk, -(NV[:, 2] - olhos[2]) * kk], 1)
        sel = np.unique(np.round(u, 5), axis=0, return_index=True)[1]; rb = RBFInterpolator(u[sel], (alvo2 - u)[sel], smoothing=1e-6, neighbors=60, kernel="thin_plate_spline"); perto = vivo & (NV[:, 2] > olhos[2] - .16)
        aj = np.zeros_like(uv); aj[perto] = rb(uv[perto]); lim = np.exp(-np.maximum(0, np.linalg.norm((uv - [0, .02]) / [.075, .095], axis=1) - 1) * 6); aj = np.clip(aj, -.012, .012) * lim[:, None]
        px = ((uv + aj) * s + t) @ R + mc; saida[q["id"]] = dict(delta=(NV - V).astype(np.float32), uv=(px / 1272).astype(np.float32)); print(q["id"], q["rosto"], "erro médio %.2f mm" % res, {nomes[i].split("/")[1]: round(float(w[i]), 2) for i in np.argsort(-w)[:7]})
np.savez("rostos_ajuste.npz", **{f"{a}_{b}": v for a, d in saida.items() for b, v in d.items()})
