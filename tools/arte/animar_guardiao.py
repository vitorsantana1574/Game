"""Queda e volta dos Guardiões das bases.

Queda: o golpe acende rachaduras na cor do time, a armadura estoura em placas que giram,
quicam e se espalham ao pé do cristal (poeira e faíscas); a lança fica fincada no chão.
Volta: os destroços acendem, sobem e voltam cada um ao seu lugar, as emendas brilham,
um lampejo fecha a armadura e o último quadro é igual à arte do mapa.

Uso (na raiz do projeto):  python3 tools/arte/animar_guardiao.py [--previa] [--salvar]
Gera assets/animacoes/caldeira/guardiao_azul.webp e guardiao_coral.webp (lidos por
ui/partida/guardiao_visual.gd: 10 colunas, queda nos quadros 0..54, volta em 55..127).
"""
from __future__ import annotations

import math
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree

import animacao_comum as ac

ESCALA = 2
FPS = 30
QUEDA = 1.8
RETORNO = 2.4
COLUNAS = 10
# Recorte no mapa (pixels da arte de 1450 px) e contorno da armadura (sem a lança) dentro dele.
GUARDIOES = {
    "azul": {
        "regiao": (50, 1110, 166, 201),
        "contorno": [(106, 76), (114, 72), (124, 77), (128, 90), (133, 100), (134, 120), (131, 145), (128, 160),
                     (120, 170), (100, 172), (88, 166), (82, 150), (80, 130), (84, 114), (96, 106), (103, 98), (104, 86)],
        "cor": (0.47, 0.89, 1.0),
        # Anéis do piso em volta do cristal: centro no mapa, achatamento e quanto suavizar os anéis
        # refeitos no lugar da armadura.
        "aneis": ((130, 1234), 0.7, 0.2),
    },
    "coral": {
        "regiao": (1255, 44, 106, 181),
        "contorno": [(38, 72), (46, 66), (56, 72), (60, 86), (72, 92), (80, 105), (82, 130), (78, 155), (68, 168),
                     (50, 174), (30, 172), (24, 160), (25, 135), (27, 108), (30, 88), (36, 80)],
        "cor": (1.0, 0.6, 0.48),
        "aneis": ((1330, 142), 0.6, 0.7),
    },
}


def preparar(nome):
    dados = GUARDIOES[nome]
    x, y, w, h = dados["regiao"]
    mapa = Image.open(os.path.join(ac.RAIZ, "assets/sprites/mapa/caldeira_glacial.webp")).convert("RGB")
    recorte = np.asarray(mapa.crop((x, y, x + w, y + h)))
    # Máscara da armadura (1x) e chão sem ela (inpaint).
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).polygon(dados["contorno"], fill=255)
    armadura = np.asarray(m) > 127
    buraco = nd.binary_dilation(armadura, iterations=3)
    chao = piso_sem_armadura(np.asarray(mapa).astype(np.float32), recorte.astype(np.float32), buraco, (x, y), dados["aneis"])
    W, H = w * ESCALA, h * ESCALA
    grande = lambda a: np.asarray(Image.fromarray(a.astype(np.uint8)).resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    rec2 = grande(recorte)
    chao2 = grande(chao)
    arm2 = ac.desfocar(grande(armadura.astype(np.uint8) * 255), 0.6)
    remendo = np.clip(ac.desfocar(grande(nd.binary_dilation(armadura, iterations=5).astype(np.uint8) * 255), 1.2) * 1.2, 0, 1)
    return dados, (w, h), rec2, chao2, arm2, remendo


def piso_sem_armadura(mapa, recorte, buraco, canto, aneis):
    """Tapa o lugar da armadura com o piso refeito pelos anéis em volta do cristal: a cor de
    cada anel vem do piso visível perto dali (mesmo raio, ângulos vizinhos). Depois acerta a
    luz pela borda (diferença espalhada para dentro), sem emenda visível."""
    (cx, cy), achatado, contraste = aneis
    hsv = np.asarray(Image.fromarray(mapa.astype(np.uint8)).convert("HSV")).astype(np.float32)
    raio_max = 160
    h, w = buraco.shape
    x0, y0 = min(int(cx - raio_max), canto[0]), min(int(cy - raio_max * achatado), canto[1])
    x1, y1 = max(int(cx + raio_max), canto[0] + w), max(int(cy + raio_max * achatado), canto[1] + h)
    x0, y0 = max(0, x0), max(0, y0)
    x1, y1 = min(mapa.shape[1], x1), min(mapa.shape[0], y1)
    regiao = mapa[y0:y1, x0:x1]
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    r = np.sqrt((xx - cx) ** 2 + ((yy - cy) / achatado) ** 2)
    ang = np.arctan2((yy - cy) / achatado, xx - cx)
    tampa = np.zeros((y1 - y0, x1 - x0), bool)
    tampa[canto[1] - y0:canto[1] - y0 + h, canto[0] - x0:canto[0] - x0 + w] = nd.binary_dilation(buraco, iterations=4)
    livre = ~tampa & ~((hsv[y0:y1, x0:x1, 1] > 110) & (hsv[y0:y1, x0:x1, 2] > 190))   # fora o cristal aceso
    ang_buraco = math.atan2(np.mean(np.nonzero(tampa)[0] + y0 - cy) / achatado, np.mean(np.nonzero(tampa)[1] + x0 - cx))
    perto = np.abs(np.angle(np.exp(1j * (ang - ang_buraco)))) < math.radians(75)
    usar = livre & perto
    usar &= r < raio_max
    faixa = np.clip(r.astype(int), 0, raio_max)
    perfil = np.zeros((raio_max + 1, 3), np.float32)
    amplo = livre & (r < raio_max)
    cont = np.zeros(raio_max + 1, int)
    for k in range(raio_max + 1):
        no_anel = faixa == k
        escolha = usar & no_anel
        if escolha.sum() < 15:          # perto do cristal o setor some atrás da armadura: abre o leque
            escolha = amplo & no_anel
        cont[k] = escolha.sum()
        if cont[k] >= 3:
            perfil[k] = np.median(regiao[escolha], axis=0)
    vazio = cont < 3
    for c in range(3):
        perfil[vazio, c] = np.interp(np.nonzero(vazio)[0], np.nonzero(~vazio)[0], perfil[~vazio, c])
    perfil = nd.uniform_filter1d(perfil, 2, axis=0)
    perfil = perfil * (1 - contraste) + nd.gaussian_filter1d(perfil, 6, axis=0) * contraste
    ly, lx = np.mgrid[0:h, 0:w].astype(np.float32)
    rr = np.sqrt((lx + canto[0] - cx) ** 2 + ((ly + canto[1] - cy) / achatado) ** 2)
    i0 = np.clip(np.floor(rr).astype(int), 0, raio_max - 1)
    f = (rr - i0)[..., None]
    amostra = perfil[i0] * (1 - f) + perfil[i0 + 1] * f
    rng = np.random.default_rng(3)
    amostra += (nd.gaussian_filter(rng.normal(0, 1, (h, w)), 0.7) * 4)[..., None]
    diferenca = np.clip(recorte - amostra + 128, 0, 255).astype(np.uint8)
    diferenca = cv2.inpaint(diferenca, buraco.astype(np.uint8) * 255, 5, cv2.INPAINT_TELEA).astype(np.float32) - 128
    diferenca = cv2.GaussianBlur(diferenca, (0, 0), 2.5)
    # Só perto da borda: no meio do buraco valem os anéis refeitos.
    dentro = nd.distance_transform_edt(buraco)
    tapado = np.clip(amostra + diferenca * np.exp(-dentro / 5.0)[..., None], 0, 255)
    suave = np.clip(ac.desfocar(buraco.astype(np.float32), 1.0) * 1.5, 0, 1)[..., None]
    return tapado * suave + recorte * (1 - suave)


class Peca:
    pass


def fatiar(rec2, arm2, rng):
    """Placas de Voronoi da armadura (imagens RGBA premultiplicadas, com a borda clara de corte)."""
    H, W = arm2.shape
    ys, xs = np.nonzero(arm2 > 0.5)
    n = 26
    escolha = rng.choice(len(xs), n, replace=False)
    pontos = np.column_stack([xs[escolha], ys[escolha]]).astype(np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    dist, idx = cKDTree(pontos).query(np.column_stack([xx.ravel(), yy.ravel()]), k=2)
    rotulo = idx[:, 0].reshape(H, W)
    borda = (dist[:, 1] - dist[:, 0]).reshape(H, W)
    pecas = []
    for q in range(n):
        celula = (rotulo == q) & (arm2 > 0.02)
        if celula.sum() < 20:
            continue
        py, px = np.nonzero(celula)
        y0, y1, x0, x1 = py.min(), py.max() + 1, px.min(), px.max() + 1
        a = arm2[y0:y1, x0:x1] * celula[y0:y1, x0:x1]
        img = np.concatenate([rec2[y0:y1, x0:x1] * a[..., None], a[..., None]], -1)
        aresta = np.clip(a - nd.grey_erosion(a, size=(3, 3)), 0, 1)
        p = Peca()
        p.img = img
        p.aresta = aresta
        p.x0, p.y0 = float(px.mean()), float(py.mean())
        p.ox, p.oy = p.x0 - x0, p.y0 - y0
        pecas.append(p)
    return pecas, np.exp(-(borda / (0.8 * ESCALA)) ** 2) * (arm2 > 0.3)


def girar(img, angulo, centro):
    """Gira a placa (premultiplicada) em volta do seu centro de massa; devolve imagem e novo centro."""
    if abs(angulo) < 1e-3:
        return img, centro
    h, w = img.shape[:2]
    lado = int(math.ceil(math.hypot(w, h))) + 2
    tela = np.zeros((lado, lado, 4), np.float32)
    ox, oy = (lado - w) // 2, (lado - h) // 2
    tela[oy:oy + h, ox:ox + w] = img
    cx, cy = centro[0] + ox, centro[1] + oy
    M = cv2.getRotationMatrix2D((cx, cy), math.degrees(angulo), 1.0)
    saida = cv2.warpAffine(tela, M, (lado, lado), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
    return saida, (cx, cy)


def colar(cena, img, x, y):
    h, w = img.shape[:2]
    H, W = cena.shape[:2]
    x0, y0 = int(round(x)), int(round(y))
    ax0, ay0, ax1, ay1 = max(0, x0), max(0, y0), min(W, x0 + w), min(H, y0 + h)
    if ax0 >= ax1 or ay0 >= ay1:
        return
    parte = img[ay0 - y0:ay1 - y0, ax0 - x0:ax1 - x0]
    cena[ay0:ay1, ax0:ax1] = parte + cena[ay0:ay1, ax0:ax1] * (1 - parte[..., 3:4])


def simular(pecas, tamanho, rng, pe):
    """Física da queda: uma pose (x, y, ângulo) por quadro para cada placa, a partir do estouro."""
    W, H = tamanho
    cx = np.mean([p.x0 for p in pecas])
    cy = np.mean([p.y0 for p in pecas])
    n = int(round((QUEDA - 0.45) * FPS)) + 2
    passos = 4
    dt = 1.0 / FPS / passos
    g = 900.0 * ESCALA
    for p in pecas:
        dx, dy = p.x0 - cx, p.y0 - cy
        d = max(1.0, math.hypot(dx, dy))
        forca = rng.uniform(35, 85) * ESCALA
        vx = dx / d * forca + rng.normal(0, 12) * ESCALA
        vy = -rng.uniform(50, 130) * ESCALA * (0.5 + 0.5 * (1 - p.y0 / (pe * ESCALA)))
        w = rng.normal(0, 7)
        x, y, a = p.x0, p.y0, 0.0
        chao = min(H - 14 * ESCALA, (pe + rng.uniform(-14, 3)) * ESCALA)
        raio = 0.35 * min(p.img.shape[:2])
        poses = []
        for i in range(n):
            for _ in range(passos):
                vy += g * dt
                x += vx * dt
                y += vy * dt
                a += w * dt
                if y + raio > chao and vy > 0:
                    y = chao - raio
                    vy = -vy * 0.28
                    vx *= 0.55
                    w *= 0.45
                    if abs(vy) < 30 * ESCALA:
                        vy = 0.0
                        vx *= 0.8
                margem = 6 * ESCALA
                if x < margem or x > W - margem:
                    x = float(np.clip(x, margem, W - margem))
                    vx = -vx * 0.4
            poses.append((x, y, a))
        p.poses = poses
        p.repouso = poses[-1]


def gerar(nome):
    rng = np.random.default_rng(5 if nome == "azul" else 6)
    dados, (w, h), rec2, chao2, arm2, remendo = preparar(nome)
    H, W = arm2.shape
    cor = np.array(dados["cor"], np.float32)
    pecas, rachas = fatiar(rec2, arm2, rng)
    ys, xs = np.nonzero(arm2 > 0.5)
    pe = ys.max() / ESCALA
    centro = (xs.mean(), ys.mean() - 10 * ESCALA)
    simular(pecas, (W, H), rng, pe)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    dist_golpe = np.sqrt((xx - centro[0]) ** 2 + (yy - centro[1]) ** 2) / (60 * ESCALA)
    fundo = np.concatenate([chao2 * remendo[..., None], remendo[..., None]], -1)
    inteiro = np.concatenate([rec2 * arm2[..., None], arm2[..., None]], -1)
    original = np.concatenate([rec2 * remendo[..., None], remendo[..., None]], -1)
    quadros = []
    poeira, faiscas = [], []

    def particulas(cena, t):
        for lista, tipo in ((poeira, "poeira"), (faiscas, "faisca")):
            vivas = []
            for p in lista:
                idade = (t - p[2]) / p[3]
                if idade >= 1 or idade < 0:
                    if idade < 0:
                        vivas.append(p)
                    continue
                vivas.append(p)
                s = t - p[2]
                if tipo == "poeira":
                    x = p[0] + p[6] * s * (1 - idade * 0.5)
                    y = p[1] + p[7] * s * (1 - idade * 0.5)
                    r = p[4] + (p[5] - p[4]) * ac.sair(idade, 2)
                    ac.mancha(cena, x, y, r, (0.75, 0.76, 0.8), 0.32 * (1 - idade) ** 1.6 * min(1, idade * 6), nitidez=1.1)
                else:
                    x = p[0] + p[4] * s
                    y = p[1] + p[5] * s + (0.5 * 500 * ESCALA * s * s if p[6] else 0)
                    c = 0.6 + 0.4 * math.sin(t * 40 + p[0])
                    ac.mancha(cena, x, y, 1.6 * ESCALA, tuple(cor), (1 - idade) * c * 0.8, nitidez=2.4, aditiva=True)
                    ac.mancha(cena, x, y, 0.6 * ESCALA, (1, 1, 1), (1 - idade) * c, nitidez=2.8, aditiva=True)
            lista[:] = vivas

    def desenhar_pecas(cena, poses, brilho):
        ordem = sorted(range(len(pecas)), key=lambda k: poses[k][1])
        for k in ordem:
            p = pecas[k]
            x, y, a = poses[k]
            img = p.img.copy()
            if brilho > 0:
                img[..., :3] += cor * (p.aresta * brilho)[..., None] * img[..., 3:4] * 0.9
            img, (ocx, ocy) = girar(img, a, (p.ox, p.oy))
            colar(cena, img, x - ocx, y - ocy)

    # --- queda ---------------------------------------------------------------------------
    n = int(round(QUEDA * FPS))
    estouro = 0.45
    for i in range(n + 1):
        t = i / FPS
        rq = np.random.default_rng(100 + i)
        cena = fundo.copy()
        if t < estouro:
            r = ac.faixa(t, 0.08, estouro)
            linhas = rachas * np.clip((r * 1.4 - dist_golpe) / 0.2, 0, 1)
            corpo = inteiro.copy()
            corpo[..., :3] += cor * (linhas * (0.8 + 0.2 * math.sin(t * 40)))[..., None] * corpo[..., 3:4]
            corpo = ac.luz(corpo, (1, 1, 1), np.full((H, W), 0.6 * ac.pulso(t, 0.05, 0.1), np.float32))
            treme = rq.normal(0, 1, 2) * ESCALA * (1.2 * math.exp(-t * 14) + 0.8 * r)
            corpo = nd.shift(corpo, (treme[1], treme[0], 0), order=1)
            cena = ac.sobre(cena, corpo)
        else:
            j = min(int(round((t - estouro) * FPS)), len(pecas[0].poses) - 1)
            if abs(t - estouro) < 0.5 / FPS:
                for _ in range(40):
                    a = rq.uniform(0, 2 * math.pi)
                    v = rq.uniform(40, 140) * ESCALA
                    faiscas.append([centro[0], centro[1], t, rq.uniform(0.3, 0.7), math.cos(a) * v, math.sin(a) * v - 40 * ESCALA, 1])
            if abs(t - (estouro + 0.18)) < 0.5 / FPS:
                for _ in range(16):
                    a = rq.uniform(0, 2 * math.pi)
                    poeira.append([centro[0] + math.cos(a) * 20 * ESCALA, pe * ESCALA - 4 * ESCALA + math.sin(a) * 6 * ESCALA, t,
                                   rq.uniform(0.7, 1.1), 4 * ESCALA, rq.uniform(10, 18) * ESCALA, math.cos(a) * 22 * ESCALA, -6 * ESCALA])
            brilho = 1 - ac.faixa(t, estouro, estouro + 0.9)
            desenhar_pecas(cena, [p.poses[j] for p in pecas], brilho)
        particulas(cena, t)
        quadros.append(cena)
    fim_queda = len(quadros) - 1
    # --- volta ---------------------------------------------------------------------------
    poeira.clear()
    faiscas.clear()
    repouso = [p.repouso for p in pecas]
    atrasos = rng.uniform(0, 0.45, len(pecas))
    n = int(round(RETORNO * FPS))
    for i in range(1, n + 1):
        t = i / FPS
        rq = np.random.default_rng(500 + i)
        cena = fundo.copy()
        acende = ac.suave(ac.faixa(t, 0.0, 0.5))
        if t < 1.95:
            poses = []
            for k, p in enumerate(pecas):
                s = ac.mais_suave(ac.faixa(t, 0.55 + atrasos[k], 1.45 + atrasos[k] * 0.5))
                rx, ry, ra = repouso[k]
                treme = 0.6 * ESCALA * math.sin(t * 50 + k) * acende * (1 - s) * (s < 0.01)
                x = rx + (p.x0 - rx) * s + treme
                y = ry + (p.y0 - ry) * s - 16 * ESCALA * math.sin(math.pi * s)
                a = ra * (1 - s)
                poses.append((x, y, a))
                if 0.01 < s < 0.9 and rq.uniform() < 0.25:
                    faiscas.append([x, y, t, rq.uniform(0.3, 0.6), rq.normal(0, 8) * ESCALA, -rq.uniform(10, 30) * ESCALA, 0])
            emendas = ac.faixa(t, 1.45, 1.8)
            desenhar_pecas(cena, poses, acende * (1 - 0.5 * emendas))
            if emendas > 0:
                cena = ac.sobre(cena, np.concatenate([cor * (rachas * emendas * 0.9)[..., None], (rachas * emendas * 0.9)[..., None]], -1))
            if i % 3 == 0 and t < 0.9:
                for p_, (rx, ry, _) in zip(pecas, repouso):
                    if rq.uniform() < 0.15:
                        faiscas.append([rx, ry, t, rq.uniform(0.4, 0.8), rq.normal(0, 5) * ESCALA, -rq.uniform(15, 35) * ESCALA, 0])
        else:
            corpo = inteiro.copy()
            emenda = 1 - ac.faixa(t, 1.95, 2.25)
            corpo[..., :3] += cor * (rachas * emenda)[..., None] * corpo[..., 3:4]
            corpo = ac.luz(corpo, tuple(0.5 + 0.5 * cor), np.full((H, W), 0.4 * ac.pulso(t, 1.98, 0.14), np.float32))
            cena = ac.sobre(cena, corpo)
            if abs(t - 1.97) < 0.5 / FPS:
                for _ in range(30):
                    a = rq.uniform(0, 2 * math.pi)
                    v = rq.uniform(30, 90) * ESCALA
                    faiscas.append([centro[0], centro[1], t, rq.uniform(0.3, 0.6), math.cos(a) * v, math.sin(a) * v, 0])
        particulas(cena, t)
        fim = ac.mais_suave(ac.faixa(t, 2.15, 2.38))
        cena = cena * (1 - fim) + original * fim
        quadros.append(cena)
    quadros[-1] = original
    quadros[0] = original
    imagens = [ac.para_imagem(np.clip(q, 0, 1)).resize((w, h), Image.LANCZOS) for q in quadros]
    return imagens, fim_queda


if __name__ == "__main__":
    for nome in GUARDIOES:
        quadros, fim_queda = gerar(nome)
        print(nome, len(quadros), "quadros; fim da queda:", fim_queda, quadros[0].size)
        if "--previa" in sys.argv:
            os.makedirs("/tmp/anim", exist_ok=True)
            ac.salvar_gif(quadros, f"/tmp/anim/guardiao_{nome}.gif", FPS)
            for i, q in enumerate(quadros):
                q.save(f"/tmp/anim/guardiao_{nome}_{i:03d}.png")
        if "--salvar" in sys.argv:
            caminhos = ac.empacotar(quadros, quadros[0].size, COLUNAS, len(quadros), f"assets/animacoes/caldeira/guardiao_{nome}", qualidade=80, qualidade_alfa=90)
            for c in caminhos:
                os.replace(c, c.replace(f"guardiao_{nome}_0.webp", f"guardiao_{nome}.webp"))
