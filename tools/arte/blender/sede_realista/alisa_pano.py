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
def afasta(v, corpo, r):
    """O antebraço e a mão não entram na simulação das mulheres (prendiam a camiseta): aqui o pano é que cede para o lado do tronco."""
    B, P = r["corpo"], r["camisa"]; esp = np.array([-1, 1, 1]); t = np.where((np.abs(P[:, 0]) < r["ombro"][0] + .06) & (P[:, 2] < r["ombro"][2] - .13))[0]; q = np.where((np.abs(B[:, 0]) < .12) & (B[:, 2] < r["ombro"][2] - .15) & (B[:, 2] > r["virilha"] + .05))[0]; n = 0
    for lado in (np.ones(3), esp):
        an = [np.argsort(np.linalg.norm(B - r[k] * lado, axis=1))[:40] for k in ("cotovelo", "pulso", "dedo")]
        for f in range(len(v)):
            J = [corpo[f][a].mean(0) for a in an]; ei = corpo[f][q].mean(0)
            for (a, b), (ra, rb) in (((J[0], J[1]), (.044, .031)), ((J[1], J[2]), (.031, .034))):
                x = v[f][t]; d = b - a; s = np.clip((x - a) @ d / (d @ d), -.1, 1.15); c = a + s[:, None] * d; ra_ = ra + (rb - ra) * np.clip(s, 0, 1) + .005; u = ei - c; u[:, 2] = 0; u /= np.linalg.norm(u, axis=1)[:, None]; w = x - c; h = (w * u).sum(1); pe = np.linalg.norm(w - h[:, None] * u, axis=1); alvo = np.sqrt(np.maximum(ra_ ** 2 - pe ** 2, 0)); m = (pe < ra_) & (h < alvo) & (h > -.07); x[m] += (np.minimum(alvo - h, .035)[:, None] * u)[m]; v[f][t] = x; n += m.sum()
    print("   camiseta cedeu ao braço em %.1f pontos por quadro" % (n / len(v))); return v
def barra(v, r):
    """Tira as pontas da barra: alisa ao longo do contorno e nas duas fileiras de cima."""
    P, E = r["camisa"], r["e_camisa"]; z0 = P[:, 2].min(); perto = (P[:, 2] < z0 + .030) & (np.abs(P[:, 0]) < .3); cont = P[:, 2] < z0 + .009; cont &= np.bincount(E.reshape(-1), minlength=len(P)) <= 3; E2 = np.concatenate([E, E[:, ::-1]]); Ec = E2[cont[E2[:, 0]] & cont[E2[:, 1]]]; Ef = E2[perto[E2[:, 0]]]
    def passo(x, L, f): s = np.zeros_like(x); c = np.zeros(x.shape[1]); np.add.at(c, L[:, 0], 1); np.add.at(s.transpose(1, 0, 2), L[:, 0], x.transpose(1, 0, 2)[L[:, 1]]); k = c > 0; y = x.copy(); y[:, k] = x[:, k] * (1 - f) + s[:, k] / c[k][None, :, None] * f; return y
    for _ in range(8): v = passo(v, Ec, .5)
    for _ in range(3): y = passo(v, Ef, .4); y[:, cont] = v[:, cont]; v = y
    return v
QUEM = json.load(open("quem.json"))
MULHER = lambda p: QUEM[p.split("_")[0]] in ("lume", "iris", "nina", "zuri", "teca")
for papel in sys.argv[1:]:
    a = f"cache/{papel}.npz"; b = f"cache/{papel}_bruto.npz"
    if not os.path.exists(b): shutil.copy(a, b)
    z = dict(np.load(b)); corpo = z[[k for k in z if k.endswith("_corpo")][0]].astype(np.float64); ciclo = papel.startswith("posto")
    for nome, med, sig in (("calca", 7, 1.25), ("camisa", 3, .75)):
        k = [x for x in z if x.endswith("_" + nome)][0]; v = z[k].astype(np.float64); r = np.load(f'cache/repouso_{QUEM[papel.split('_')[0]]}.npz'); bruto = v.copy(); v = contem(v, r, nome)
        if nome == "camisa" and MULHER(papel): v = barra(afasta(v, corpo, r), r)
        C, R = rig(corpo, r, nome); o = np.einsum("fva,fvba->fvb", v - C, R); s = np.empty_like(o)
        m = median_filter(o, size=(med, 1, 1), mode="nearest"); salto = np.linalg.norm(o - m, axis=2, keepdims=True); w = np.clip((salto - .004) / .010, 0, 1); s = o * (1 - w) + m * w; s = gaussian_filter1d(s, sig, axis=0, mode="nearest"); novo = C + np.einsum("fvb,fvba->fva", s, R)
        ac = lambda q: np.percentile(np.linalg.norm(q[2:] - 2 * q[1:-1] + q[:-2], axis=2) * 1000, 99, axis=1); novo = contem(novo, r, nome, vezes=8); A, B = ac(bruto), ac(novo); print(papel, nome, "aceleração p99 (mm/q²): máx %.0f -> %.0f, mediana %.1f -> %.1f, deslocou até %.0f mm (p99,9 %.0f)" % (A.max(), B.max(), np.median(A), np.median(B), np.linalg.norm(novo - bruto, axis=2).max() * 1000, np.percentile(np.linalg.norm(novo - bruto, axis=2), 99.9) * 1000), flush=True); z[k] = novo.astype(np.float32)
    np.savez(a, **z)
