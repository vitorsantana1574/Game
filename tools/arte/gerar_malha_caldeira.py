"""Gera a malha de caminhos da Caldeira Glacial a partir da arte do mapa.

Os caminhos de pedra clara da arte são detectados pela cor e pela textura lisa; a isso se
somam acampamentos, bases, covis dos monstros e os acessos aprovados (escadas e pontes).
Pedaços que ficaram soltos são ligados ao resto pelo trecho mais curto.

Saída: assets/sprites/mapa/caldeira_caminhos.png, 250 x 250 (cada pixel = 4 unidades do tabuleiro).
Branco = dá para andar; o tom de cinza diz quão perto do meio do caminho (preferido pela rota).

Uso (na raiz do projeto):  python3 tools/arte/gerar_malha_caldeira.py [--previa]
"""
from __future__ import annotations

import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

import animacao_comum as ac

LADO = 1000
CELULA = 4

# Pontos da arte (unidades de 0 a 1000), os mesmos de ui/partida/geometria_caldeira.gd.
ACAMPAMENTOS = [(206, 490), (789, 453), (189, 625), (813, 286), (410, 752), (429, 179),
                (457, 685), (523, 262), (270, 572), (714, 362), (549, 771), (576, 169)]
BASES = [((86, 889), (108, 864), (83, 837)), ((944, 86), (893, 111), (929, 65))]
COVIS = {"hydra": ((325, 312), (78, 50)), "cerbero": ((708, 650), (82, 56))}
ACESSOS = [
    [(196, 151), (159, 150), (133, 138), (108, 122)],
    [(433, 458), (449, 478), (468, 492), (500, 502)],
    [(537, 548), (511, 521), (497, 513), (500, 502)],
    [(768, 848), (786, 848), (805, 851), (801, 872)],
    [(94, 858), (129, 821), (155, 804), (177, 786), (207, 790), (249, 802), (283, 797), (310, 783), (343, 779)],
    [(923, 103), (858, 128), (823, 159), (790, 172), (741, 180), (692, 185), (643, 200), (613, 232)],
]
# Rotas que encostam nas bases (as torres e a muralha escondem a pedra na arte).
LIGACOES_BASES = [[(98, 835), (100, 735)], [(130, 872), (235, 862)], [(912, 125), (905, 205)], [(785, 98), (885, 95)]]
# Descidas para os covis (a arte mostra a trilha do Cérbero; a da Hydra desce pela margem de cima).
DESCIDAS = [[(330, 205), (332, 255)], [(655, 760), (690, 715), (705, 690)]]


def caminhos_da_arte() -> np.ndarray:
    m = ac.carregar("assets/sprites/mapa/caldeira_glacial.webp").convert("RGB").resize((LADO, LADO), Image.LANCZOS)
    a = np.asarray(m).astype(np.float32)
    r, b = a[..., 0], a[..., 2]
    v = a.max(-1)
    s = (v - a.min(-1)) / np.maximum(v, 1)
    lum = a.mean(-1)
    var = np.maximum(nd.uniform_filter(lum ** 2, 7) - nd.uniform_filter(lum, 7) ** 2, 0)
    pedra = (v > 140) & (s < 0.16) & (r >= b - 6) & (np.sqrt(var) < 22)
    pedra = nd.binary_closing(nd.binary_opening(pedra, iterations=2), iterations=3)
    rot, n = nd.label(pedra)
    tam = nd.sum(pedra, rot, range(1, n + 1))
    return np.isin(rot, [i + 1 for i, t in enumerate(tam) if t > 800])


def somar_formas(mascara: np.ndarray) -> np.ndarray:
    img = Image.fromarray((mascara * 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for x, y in ACAMPAMENTOS:
        d.ellipse((x - 30, y - 26, x + 30, y + 26), fill=255)
    for fonte, guardiao, cristal in BASES:
        for (x, y), r in ((fonte, 42), (guardiao, 40), (cristal, 30)):
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    for (x, y), (rx, ry) in COVIS.values():
        d.ellipse((x - rx, y - ry, x + rx, y + ry), fill=255)
    for trilha in ACESSOS + DESCIDAS + LIGACOES_BASES:
        d.line(trilha, fill=255, width=16, joint="curve")
    return np.asarray(img) > 0


def ligar_pedacos(mascara: np.ndarray) -> np.ndarray:
    """Liga cada pedaço solto ao maior pelo trecho mais curto (pontes curtas por baixo das torres e afins)."""
    m = mascara.copy()
    while True:
        rot, n = nd.label(m)
        if n <= 1:
            return m
        tam = nd.sum(m, rot, range(1, n + 1))
        principal = int(np.argmax(tam)) + 1
        menor = int(np.argmin(tam)) + 1
        if tam[menor - 1] < 60:
            m[rot == menor] = False   # sujeira
            continue
        dist, (iy, ix) = nd.distance_transform_edt(rot != principal, return_indices=True)
        ys, xs = np.nonzero(rot == menor)
        k = int(np.argmin(dist[ys, xs]))
        a = (int(xs[k]), int(ys[k]))
        b = (int(ix[ys[k], xs[k]]), int(iy[ys[k], xs[k]]))
        img = Image.fromarray((m * 255).astype(np.uint8))
        ImageDraw.Draw(img).line([a, b], fill=255, width=12)
        m = np.asarray(img) > 0


def gerar(previa=False):
    mascara = ligar_pedacos(somar_formas(caminhos_da_arte()))
    # Reduz para a grade de navegação e guarda a distância até a borda (para preferir o meio do caminho).
    # Uma célula é andável se ao menos um terço dela é caminho: trilhas finas não se partem na redução.
    grade = mascara.reshape(LADO // CELULA, CELULA, LADO // CELULA, CELULA).mean((1, 3)) >= 0.34
    grade = nd.binary_closing(grade, iterations=1)
    grade = ligar_pedacos(grade)
    meio = nd.distance_transform_edt(grade)
    tom = np.where(grade, 128 + np.clip(meio, 0, 6) / 6 * 127, 0).astype(np.uint8)
    Image.fromarray(tom, "L").save(f"{ac.RAIZ}/assets/sprites/mapa/caldeira_caminhos.png", optimize=True)
    if previa:
        m = ac.carregar("assets/sprites/mapa/caldeira_glacial.webp").convert("RGB").resize((LADO, LADO))
        arr = (np.asarray(m) * 0.45).astype(np.uint8)
        g = np.kron(grade, np.ones((CELULA, CELULA), bool))
        arr[g] = (arr[g] * 0.3 + np.array([0, 255, 140]) * 0.7).astype(np.uint8)
        Image.fromarray(arr).save("/tmp/nav/malha.png")
    print("células andáveis:", int(grade.sum()), "de", grade.size)


if __name__ == "__main__":
    gerar("--previa" in sys.argv)
