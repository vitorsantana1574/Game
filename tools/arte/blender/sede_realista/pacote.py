"""Empacota os quadros gravados: recorte justo, cor + luz, páginas de até 2048 px. A transparência de _cor é o recorte."""
import numpy as np, cv2, os, json, glob, sys
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
Q = "/home/claude/real/quadros"; W = "/home/claude/real/web"; os.makedirs(W, exist_ok=True); G = 2.2; REDUZ = float(os.environ.get("REDUZ", 1.)); ESC = 1.25 * REDUZ
cod = lambda x: np.power(np.clip(x, 0, 4) / 4, 1 / G); u8 = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
vz = np.load(f"{Q}/vazio.npz"); V = {k: vz[k].astype(np.float32) for k in ("dia", "quente", "led")}
ver = lambda g: np.power(np.clip(g["dia"] * .8 + g["quente"] * .6 + g["led"] * .6, 0, 4) / 4, 1 / G)
def junta(g): return [g["dia"], g["quente"], g["led"]]
def carrega(f):
    z = np.load(f); x0, y0, x1, y1 = z["caixa"]; g = {k: z[k].astype(np.float32) for k in ("dia", "quente", "led")}; h, w = g["dia"].shape[:2]; B = {k: V[k][y0:y0 + h, x0:x0 + w] for k in V}; return g, B, int(x0), int(y0)
PROJ = np.load("/home/claude/real/cache/proj.npy"); CORPO = {}
def silhueta(f, x0, y0, h, w):
    """A malha da pessoa projetada na câmera: diz onde ela está mesmo quando a roupa escura some no fundo escuro."""
    nome = os.path.basename(os.path.dirname(f)); q = int(os.path.basename(f)[:4]); P = np.concatenate([v[q] for v in CORPO[nome]]); u = np.c_[P, np.ones(len(P))] @ PROJ.T; X, Y = u[:, 0] / u[:, 2] - x0, u[:, 1] / u[:, 2] - y0; m = np.zeros((h, w), np.uint8); X, Y = np.round(X).astype(int), np.round(Y).astype(int); k = (X >= 0) & (X < w) & (Y >= 0) & (Y < h); m[Y[k], X[k]] = 1
    return cv2.morphologyEx(m, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
GRUPOS = [(1.6, 0, 0), (0, 1.3, 0), (0, 0, 1.3)]
def mudou(g, B):
    r = 0
    for p in GRUPOS: c = lambda q: cod(sum(q[k] * x for k, x in zip(("dia", "quente", "led"), p) if x)); r = np.maximum(r, cv2.GaussianBlur(np.abs(c(g) - c(B)), (0, 0), 1.8).max(-1))
    return r
def recorte(f, limiar=.030):
    g, B, x0, y0 = carrega(f); a, b = ver(g), ver(B); d = cv2.GaussianBlur(np.abs(a - b).max(-1), (0, 0), 1.6); h, w = d.shape; tampa = lambda m, n: cv2.morphologyEx(m, cv2.MORPH_CLOSE, np.ones((n, n), np.uint8))
    m = (d > limiar).astype(np.uint8); m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)))
    if limiar < .02: c, _ = cv2.findContours(tampa(m, 25), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); cv2.drawContours(m, c, -1, 1, -1)
    else:
        s = silhueta(f, x0, y0, h, w); e = mudou(g, B); ys = np.where(s.any(1))[0]; topo = s.copy(); topo[(int(ys[0]) + 70 if len(ys) else 0):] = 0; perto = cv2.dilate(topo, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (31, 31))) | cv2.dilate(s, np.ones((7, 7), np.uint8)); m |= ((e > .026) & (perto > 0)).astype(np.uint8); m |= tampa(((e > .010) & (s > 0)).astype(np.uint8), 15) & s
    n, r, st, _ = cv2.connectedComponentsWithStats(m); m = np.isin(r, [i for i in range(1, n) if st[i, 4] > 140]).astype(np.uint8)
    m = cv2.GaussianBlur(cv2.dilate(m, np.ones((5, 5), np.uint8)).astype(np.float32), (0, 0), 2.2); X, Y = np.arange(w)[None], np.arange(h)[:, None]; m *= np.clip(np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)) / 6, 0, 1)
    ys, xs = np.where(m > .02); 
    if not len(ys): ys, xs = np.array([0, 8]), np.array([0, 8])
    c = int(1 / REDUZ * 2); y1, y2, x1, x2 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1; g = {k: v[y1:y2, x1:x2] for k, v in g.items()}; m = m[y1:y2, x1:x2]; x0 += x1; y0 += y1
    if REDUZ != 1: hh, ww = round(m.shape[0] * REDUZ), round(m.shape[1] * REDUZ); g = {k: cv2.resize(v, (ww, hh), interpolation=cv2.INTER_AREA) for k, v in g.items()}; m = cv2.resize(m, (ww, hh), interpolation=cv2.INTER_AREA)
    s = g["dia"] * .7 + g["quente"] + g["led"] * 1.2 + 1e-4; ch = s / s.max(-1, keepdims=True); dd = (ch * ch).sum(-1); l = np.stack([(g[k] * ch).sum(-1) / dd for k in ("dia", "quente", "led")], -1); return u8(np.power(ch, 1 / G)), u8(cod(l)), u8(m), x0 * REDUZ, y0 * REDUZ
def paginas(nome, quads, larg=2048, alt=1024):
    P, at, x, y, lin, info = [], [], 0, 0, 0, []
    for q in quads:
        h, w = q[2].shape
        if x + w + 2 > larg: x = 0; y += lin + 2; lin = 0
        if y + h + 2 > alt: P.append(at); at = []; x = y = lin = 0
        at.append((q, x, y)); info.append([len(P), x, y, w, h, round(q[3], 1), round(q[4], 1)]); x += w + 2; lin = max(lin, h)
    P.append(at); T = []
    for n, L in enumerate(P):
        A = max(y + q[2].shape[0] for q, x, y in L) + 2; A = min(alt, (A + 3) // 4 * 4); C, Z = np.zeros((A, larg, 4), np.uint8), np.zeros((A, larg, 3), np.uint8); C[..., :3] = 90
        for q, x, y in L: h, w = q[2].shape; C[y:y + h, x:x + w, :3] = q[0]; C[y:y + h, x:x + w, 3] = q[2]; Z[y:y + h, x:x + w] = q[1]
        Image.fromarray(C).save(f"{W}/{nome}_{n}_cor.webp", quality=84, alpha_quality=80, exact=True, method=4); Image.fromarray(Z).save(f"{W}/{nome}_{n}_luz.webp", quality=84, method=4); T.append([larg, A])
    return info, T
if __name__ == "__main__":
    so = sys.argv[1:] ; D = json.load(open(f"{W}/fitas.json")) if os.path.exists(f"{W}/fitas.json") else {}
    # trechos: [t0, t1, passo, primeiro quadro na fita, quantos]
    TR = {"jogador": [[0, 4, 2, 0, 48], [4, 23.75, 1, 48, 474], [23.75, 33, 2, 522, 111]], "tecnico": [[0, 206 / 24, 2, 0, 103], [206 / 24, 16.5, 1, 103, 190], [16.5, 33, 2, 293, 198]]}
    for nome in ["jogador", "tecnico", "posto0", "posto1", "posto2", "posto3", "extra"]:
        if so and nome not in so: continue
        F = [f"{Q}/cadeira.npz", f"{Q}/caneca.npz"] if nome == "extra" else sorted(glob.glob(f"{Q}/{nome}/????.npz"))
        for f in glob.glob(f"{W}/{nome}_*"): os.remove(f)
        if nome != "extra": z = np.load(f"/home/claude/real/cache/{nome}.npz"); CORPO[nome] = [z[k] for k in z.files if k not in ("cab", "ext")]
        with ThreadPoolExecutor(2) as ex: R = list(ex.map((lambda f: recorte(f, .010)) if nome == "extra" else recorte, F))
        info, T = paginas(nome, R)
        if nome != "extra":
            pap = "jogador" if nome == "jogador" else nome; z = np.load(f"/home/claude/real/cache/{nome}.npz"); cab = z["cab"]; dentro = json.load(open("/home/claude/real/cabecas.json"))[nome]
            for i, f in enumerate(F): info[i] += dentro[int(os.path.basename(f)[:4])]
        D[nome] = {"q": info, "t": T, "p": len(T), "e": ESC, "s": TR.get(nome, [[0, 4, 2, 0, len(info)]])}; print(nome, len(info), len(T), "páginas", sum(os.path.getsize(f) for f in glob.glob(f"{W}/{nome}_*")) // 1024, "KB", flush=True); json.dump(D, open(f"{W}/fitas.json", "w"))
