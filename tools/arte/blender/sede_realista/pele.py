"""Textura do rosto: tira a luz da foto, completa as bordas e devolve o tom de pele médio."""
import numpy as np, cv2, json
MR = np.load("marcos.npz"); OVAL = [10,338,297,332,284,251,389,356,454,323,361,288,397,365,379,378,400,377,152,148,176,149,150,136,172,58,132,93,234,127,162,21,54,103,67,109]
for q in json.load(open("elenco.json")):
    im = cv2.imread(f"ret_{q['rosto']}.png").astype(np.float32) / 255; L = MR[q["rosto"]][:, :2]; lin = im ** 2.2
    o = L[OVAL]; c = o.mean(0); alto = o[:, 1].max() - o[:, 1].min(); m = np.zeros(im.shape[:2], np.float32)
    cv2.fillPoly(m, [np.round(c + (o - c) * .95).astype(np.int32)], 1); cv2.ellipse(m, (int(c[0]), int(L[10, 1] + alto * .10)), (int(alto * .37), int(alto * .32)), 0, 180, 360, 1, -1)   # testa e couro cabeludo
    dentro = m > .5; por = np.zeros_like(m)
    for i in (50, 280, 151, 9, 205, 425, 117, 346): cv2.circle(por, tuple(np.round(L[i]).astype(int)), 22, 1, -1)
    tom = np.median(lin[por > .5], 0)
    # luz de baixa frequência (só dentro do rosto): iguala lado claro e escuro sem apagar o relevo fino
    lum = lin.mean(-1); s = alto * .12; b = cv2.GaussianBlur(lum * m, (0, 0), s) / np.maximum(cv2.GaussianBlur(m, (0, 0), s), 1e-3); g = np.clip(tom.mean() / np.maximum(b, 1e-3), .6, 1.9) ** .85
    t = lin * g[..., None]; som = cv2.GaussianBlur(cv2.erode(m, np.ones((25, 25))), (0, 0), 16)
    t = np.clip(t * som[..., None] + tom * (1 - som[..., None]), 0, 1); a = som
    cv2.imwrite(f"tex_{q['id']}.png", (np.dstack([t ** (1 / 2.2), a]) * 255).astype(np.uint8)); q["tom"] = [float(x) for x in tom[::-1]]; print(q["id"], [round(x, 3) for x in q["tom"]])
    json.dump(None, open("/dev/null", "w")); open(f"tom_{q['id']}.json", "w").write(json.dumps(q["tom"]))
cv2.imwrite("/tmp/m.png", np.hstack([cv2.resize(cv2.imread(f"tex_{n}.png")[:, :, :3][100:1000, 200:1072], (320, 330)) for n in ("caju", "bento", "lume", "peds", "alpha", "tec")]))
