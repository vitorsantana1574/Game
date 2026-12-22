"""Transforma os renders lineares em texturas para o jogo.
Fundo: dia (com transparência), quente (lâmpadas + telas) e led (neutro, tingido na hora com a cor do clube).
Pessoas: atlas de cor (matiz do material) + atlas de luz (R = dia, G = quente, B = led) + máscara do que se mexe."""
import numpy as np, json, os, sys, cv2, glob
from PIL import Image
sys.path.insert(0, "/home/claude/sede")
CRU, WEB = "/home/claude/sede/cru", "/home/claude/sede/web"
TETO = 4.0; G = 2.2
cod = lambda x: np.clip(np.power(np.clip(x, 0, None) / TETO, 1 / G), 0, 1)
u8 = lambda x: (np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)
def tres(z): return z["dia"].astype(np.float32), z["lamp"].astype(np.float32) + z["tela"].astype(np.float32), z["led"].astype(np.float32)
info = json.load(open(f"{CRU}/info.json")); saida = {"tam": info["tam"], "teto": TETO, "gama": G, "clipes": {}, "pontos": {k: v for k, v in info.items() if k not in ("tam", "recortes")}}
cheio = np.load(f"{CRU}/fundo.npz"); C = tres(cheio); solta = os.path.exists(f"{CRU}/vazio.npz") and os.path.exists(f"{CRU}/quem.npy")
fz = np.load(f"{CRU}/vazio.npz") if solta else cheio; F = tres(fz); quem = np.load(f"{CRU}/quem.npy") if solta else None
def alinhar(Q, B):
    """O Blender às vezes corta 1 pixel a menos: acha o encaixe certo pela borda e completa com a sala."""
    h, w = B[0].shape[:2]; a, b = Q[0].shape[1:3]; m = None
    for dy in range(-1, h - a + 2):
        for dx in range(-1, w - b + 2):
            y0, x0, y1, x1 = max(0, dy), max(0, dx), min(h, dy + a), min(w, dx + b); q = Q[1][0][y0 - dy:y1 - dy, x0 - dx:x1 - dx]; f = B[1][y0:y1, x0:x1]; e = np.abs(q - f).sum(-1)
            e = np.minimum(np.concatenate([e[:20].ravel(), e[:, :12].ravel(), e[:, -12:].ravel()]), .25).mean()
            if m is None or e < m[0]: m = (e, dy, dx, y0, x0, y1, x1)
    _, dy, dx, y0, x0, y1, x1 = m; R = []
    for g, f in zip(Q, B): n = np.repeat(f[None], len(g), 0).copy(); n[:, y0:y1, x0:x1] = g[:, y0 - dy:y1 - dy, x0 - dx:x1 - dx]; R.append(n)
    return R, (dy, dx)
alfa = np.clip(fz["alfa"][..., :1].astype(np.float32), 0, 1)
Image.fromarray(np.dstack([u8(cod(F[0])), u8(alfa)])).save(f"{WEB}/fundo_dia.webp", quality=95, alpha_quality=100, exact=True, method=6)
CLUBE = np.load(f"{CRU}/clube.npz")   # onde é tecido ou parede da cor do clube: vai no canal de transparência
Image.fromarray(np.dstack([u8(cod(F[1])), cv2.imread(f"{CRU}/clube_fundo.png", 0)])).save(f"{WEB}/fundo_quente.webp", quality=95, alpha_quality=90, exact=True, method=6); Image.fromarray(u8(cod(F[2]))).save(f"{WEB}/fundo_led.webp", quality=94, method=6)
def ver(gs): x = gs[0] * .6 + gs[1] * .9 + gs[2] * .8; return np.power(np.clip(x / (x + .35), 0, 1), 1 / 2.2)
SIL = np.load(f"{CRU}/silhueta.npz") if os.path.exists(f"{CRU}/silhueta.npz") else None
TAM = 2048   # limite de atlas aprovado para o navegador
for f in glob.glob(f"{WEB}/*_cor.webp") + glob.glob(f"{WEB}/*_luz.webp"): os.remove(f)
for clipe, ids in (("joga", range(5)), ("cansa", range(5)), ("festa", range(5)), ("tec", (5,))):
    pes = []
    for i in ids:
        if not os.path.exists(f"{CRU}/{clipe}{i}.npz"): print("falta", clipe, i); break
        r = info["recortes"][f"{clipe}{i}"]; n = r["n"]; x0, y0, x1, y1 = r["caixa"]; w, h = x1 - x0, y1 - y0; Q = tres(np.load(f"{CRU}/{clipe}{i}.npz")); B = [f[y0:y1, x0:x1] for f in F]; K = [f[y0:y1, x0:x1] for f in C]; Q, enc = alinhar(Q, K)
        col = min(range(1, n + 2), key=lambda c: (max(c * w, -(-(n + 1) // c) * h), c)); lin = -(-(n + 1) // col); assert max(col * w, lin * h) <= TAM, (clipe, i, col * w, lin * h)
        COR, LUZ = np.zeros((lin * h, col * w, 4), np.uint8), np.zeros((lin * h, col * w, 3), np.uint8); COR[..., 3] = 0; cl = CLUBE[f"{clipe}{i}"] if f"{clipe}{i}" in CLUBE.files else None
        def muda(base):
            vb = ver(base); d = np.zeros((h, w), np.float32)
            for q in range(n): d = np.maximum(d, cv2.GaussianBlur(np.abs(ver([g[q] for g in Q]) - vb).max(-1), (0, 0), 1.2))
            return d
        M = (muda(K) > .045).astype(np.uint8)
        if solta:
            z = quem[y0:y1, x0:x1]; outra = cv2.dilate(((z != i) & (z != 255)).astype(np.uint8), np.ones((5, 5), np.uint8)); M |= ((muda(B) > .035) & (outra == 0)).astype(np.uint8)
        M = cv2.morphologyEx(M, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)); M = cv2.morphologyEx(M, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)))
        if SIL is not None: M &= cv2.dilate(SIL[f"{clipe}{i}"], cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (9, 9)))   # recorte justo: não leva objeto da mesa
        q_, rot, st, _ = cv2.connectedComponentsWithStats(M); M = np.isin(rot, [j for j in range(1, q_) if st[j, 4] > 60]).astype(np.uint8)
        M = cv2.GaussianBlur(cv2.dilate(M, np.ones((7, 7), np.uint8)).astype(np.float32), (0, 0), 2.0); bd = 5
        X, Y = np.arange(w)[None], np.arange(h)[:, None]; M *= np.clip(np.minimum(np.minimum(X, w - 1 - X), np.minimum(Y, h - 1 - Y)) / bd, 0, 1)
        for k in range(n):
            gs = [g[k] for g in Q]; s = gs[0] * .7 + gs[1] + gs[2] * 1.2 + 1e-4; c = s / s.max(-1, keepdims=True); d = (c * c).sum(-1)
            l = np.stack([(g * c).sum(-1) / d for g in gs], -1); X, Y = (k % col) * w, (k // col) * h
            COR[Y:Y + h, X:X + w, :3] = u8(np.power(c, 1 / G)); COR[Y:Y + h, X:X + w, 3] = 0 if cl is None else cl[k]; LUZ[Y:Y + h, X:X + w] = u8(cod(l))
        X, Y = (n % col) * w, (n // col) * h; COR[Y:Y + h, X:X + w, :3] = u8(M)[..., None]
        Image.fromarray(COR).save(f"{WEB}/{clipe}{i}_cor.webp", quality=88, alpha_quality=80, exact=True, method=5); Image.fromarray(LUZ).save(f"{WEB}/{clipe}{i}_luz.webp", quality=90, method=5)
        pes.append({"caixa": r["caixa"], "col": col, "lin": lin}); print(clipe, i, COR.shape, "encaixe", enc, flush=True)
    else: saida["clipes"][clipe] = {"n": n, "pessoas": pes}
json.dump(saida, open(f"{WEB}/sede.json", "w")); print({f: os.path.getsize(f"{WEB}/{f}") // 1024 for f in sorted(os.listdir(WEB))})
