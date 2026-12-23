"""Tira estalos do tecido: mede o pano em relação à perna (ajuste rígido local), filtra no tempo e devolve ao lugar.
uso: alisa_pano.py <papel>...   lê e regrava cache/<papel>.npz (original guardado em cache/<papel>_bruto.npz)"""
import numpy as np, sys, os, shutil, json
from scipy.spatial import cKDTree
from scipy.ndimage import median_filter, gaussian_filter1d
def rig(corpo, r, nome, k=14):
    """Referencial local por vértice do pano: centro e rotação dos k pontos do corpo mais próximos, escolhidos em repouso."""
    B, P = r["corpo"].astype(float), r[nome].astype(float); i = np.empty((len(P), k), int); braco = np.abs(B[:, 0]) > r["ombro"][0] + .02
    if nome == "calca":
        for lado in (1, -1): q = P[:, 0] * lado >= 0; c = np.where(~braco & ((B[:, 0] * lado > -.004) | (B[:, 2] > r["virilha"])) & (B[:, 2] < r["ombro"][2] - .15))[0]; i[q] = c[cKDTree(B[c]).query(P[q], k)[1]]
    else: i = cKDTree(B).query(P, k)[1]
    Q0 = B[i]; A = Q0 - Q0.mean(1, keepdims=True); n = len(corpo); C = np.empty((n, len(i), 3)); R = np.empty((n, len(i), 3, 3))
    for f in range(n):
        Q = corpo[f][i]; c = Q.mean(1, keepdims=True); H = np.einsum("vka,vkb->vab", A, Q - c); U, _, Vt = np.linalg.svd(H + np.eye(3) * 1e-9); d = np.sign(np.linalg.det(np.einsum("vab,vbc->vac", U, Vt))); Vt[:, 2] *= d[:, None]; R[f] = np.einsum("vab,vbc->vac", U, Vt); C[f] = c[:, 0]
    return C, R     # linha: x' = x R
def contem(v, r, nome, maxi=1.22, mini=.55, vezes=24):
    """Agulhas na barra: ponto com fio esticado demais é refeito a partir dos vizinhos; depois nenhum fio passa do limite do tecido."""
    from scipy.sparse import csr_matrix
    E = r["e_" + nome]; P = r[nome].astype(float); n = len(P); L0 = np.maximum(np.linalg.norm(P[E[:, 0]] - P[E[:, 1]], axis=1), .003); m = len(E); D = csr_matrix((np.r_[np.ones(m), -np.ones(m)], (np.r_[np.arange(m), np.arange(m)], np.r_[E[:, 0], E[:, 1]])), (m, n)); Dt = D.T.tocsr(); grau = np.bincount(E.reshape(-1), minlength=n)[:, None].astype(float)
    A = csr_matrix((np.ones(2 * m), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 0]])), (n, n)); antes = depois = 0.; refeitos = 0; solto = grau[:, 0] <= 2; solto |= ((A @ (grau[:, 0] <= 1)) > 0) & (grau[:, 0] <= 3)
    for f in range(len(v)):
        x = v[f]; L = np.linalg.norm(D @ x, axis=1); antes = max(antes, (L / L0).max()); ruim = np.zeros(n)
        for e in E[L > L0 * 1.7]: ruim[e] = 1
        if ruim.any():
            ruim = ((A @ ruim) + ruim > 0); refeitos += ruim.sum()
            for _ in range(60): x[ruim] = ((A @ x) / grau)[ruim]
        for _ in range(vezes):
            d = D @ x; L = np.linalg.norm(d, axis=1); alvo = np.clip(L, L0 * mini, L0 * maxi)
            if np.abs(L - alvo).max() < 3e-4: break
            x = x - (Dt @ (d * ((L - alvo) / np.maximum(L, 1e-9))[:, None])) / grau * .85
        if solto.any():   # ponta presa por um ou dois fios: recolhe
            for _ in range(4): x[solto] = ((A @ x) / grau)[solto]
        depois = max(depois, (np.linalg.norm(D @ x, axis=1) / L0).max()); v[f] = x
    print("   esticamento máximo %.1f -> %.2f (%d pontos refeitos)" % (antes, depois, refeitos), flush=True); return v
QUEM = json.load(open("quem.json"))
for papel in sys.argv[1:]:
    a = f"cache/{papel}.npz"; b = f"cache/{papel}_bruto.npz"
    if not os.path.exists(b): shutil.copy(a, b)
    z = dict(np.load(b)); corpo = z[[k for k in z if k.endswith("_corpo")][0]].astype(np.float64); ciclo = papel.startswith("posto")
    for nome, med, sig in (("calca", 7, 1.25), ("camisa", 3, .75)):
        k = [x for x in z if x.endswith("_" + nome)][0]; v = z[k].astype(np.float64); r = np.load(f'cache/repouso_{QUEM[papel]}.npz'); bruto = v.copy(); v = contem(v, r, nome); C, R = rig(corpo, r, nome); o = np.einsum("fva,fvba->fvb", v - C, R); s = np.empty_like(o)
        m = median_filter(o, size=(med, 1, 1), mode="nearest"); salto = np.linalg.norm(o - m, axis=2, keepdims=True); w = np.clip((salto - .004) / .010, 0, 1); s = o * (1 - w) + m * w; s = gaussian_filter1d(s, sig, axis=0, mode="nearest"); novo = C + np.einsum("fvb,fvba->fva", s, R)
        ac = lambda q: np.percentile(np.linalg.norm(q[2:] - 2 * q[1:-1] + q[:-2], axis=2) * 1000, 99, axis=1); novo = contem(novo, r, nome, vezes=8); A, B = ac(bruto), ac(novo); print(papel, nome, "aceleração p99 (mm/q²): máx %.0f -> %.0f, mediana %.1f -> %.1f, deslocou até %.0f mm (p99,9 %.0f)" % (A.max(), B.max(), np.median(A), np.median(B), np.linalg.norm(novo - bruto, axis=2).max() * 1000, np.percentile(np.linalg.norm(novo - bruto, axis=2), 99.9) * 1000), flush=True); z[k] = novo.astype(np.float32)
    np.savez(a, **z)
