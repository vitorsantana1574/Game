"""Abate do Cérbero: leva o golpe, desaba no chão, carboniza de dentro para fora (faixa
incandescente, sem chamas soltas), solta cinza e brasa fina, esfarela num monte de cinzas que
esfria e some, deixando a arena vazia (igual à placa de espera do mapa).

Uso (na raiz do projeto):  python3 tools/arte/animar_cerbero_abate.py [--previa] [--salvar]
Gera assets/animacoes/caldeira/cerbero_abate_*.webp (a máscara é a mesma do surgimento).
"""
from __future__ import annotations

import math
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

import animacao_comum as ac
import animar_cerbero as base

ESCALA = base.ESCALA
FPS = 30
DURACAO = 4.0
CENTRO = (150, 128)


def posar(t):
    """Alças na pose do abate (pixels da arte em escala 1)."""
    golpe = ac.pulso(t, 0.12, 0.28)                       # tranco para trás
    cai = ac.mola(ac.faixa(t, 0.32, 1.05), amortecimento=5.0, frequencia=1.6)
    cabeca_cai = [ac.mola(ac.faixa(t, 0.40 + 0.08 * k, 1.15 + 0.08 * k), 5.0, 1.5) for k in range(3)]
    dor = ac.suave(ac.faixa(t, 0.02, 0.18)) * (1 - ac.suave(ac.faixa(t, 0.3, 0.6)))
    chao = 216.0
    recuo = -base.DIRECAO * 7.0 * golpe

    def corpo(p):
        x, y = p
        y = chao - (chao - y) * (1 - 0.24 * cai)           # achata contra o chão
        y += 14.0 * cai
        return np.array([x, y], np.float32) + recuo

    alcas = [corpo(p) for p in base.CORPO.values()]
    pernas = {"pata_esq": np.array([-16.0, 2.0]), "pata_dir": np.array([12.0, 0.0])}
    for nome, p in base.PATAS.items():
        alcas.append(corpo(p) + pernas[nome] * cai)
    for k, cab in enumerate(base.CABECAS.values()):
        pivo = corpo(cab["pescoco"])
        angulo = -0.30 * dor + 0.42 * cabeca_cai[k]
        ca, sa = math.cos(angulo), math.sin(angulo)
        desce = np.array([-3.0, 22.0]) * cabeca_cai[k]
        for parte, p in cab.items():
            if parte == "pescoco":
                alcas.append(pivo)
                continue
            q = corpo(p) - pivo
            q = np.array([q[0] * ca - q[1] * sa, q[0] * sa + q[1] * ca])
            q = pivo + q + desce
            if parte == "mandibula":
                q = q + np.array([0.3, 1.0]) * 5.0 * dor
            alcas.append(q)
    return np.array(alcas, np.float32)


def ruido_valor(forma, escala, semente):
    rng = np.random.default_rng(semente)
    h, w = forma
    pequeno = rng.uniform(0, 1, (h // escala + 2, w // escala + 2)).astype(np.float32)
    return nd.zoom(pequeno, escala, order=3)[:h, :w]


def voronoi(forma, celula, semente):
    """Placas de Voronoi: índice da placa e distância até a borda (para rachaduras)."""
    from scipy.spatial import cKDTree
    h, w = forma
    rng = np.random.default_rng(semente)
    n = int(w * h / (celula * celula))
    pontos = np.column_stack([rng.uniform(0, w, n), rng.uniform(0, h, n)])
    yy, xx = np.mgrid[0:h, 0:w]
    d, idx = cKDTree(pontos).query(np.column_stack([xx.ravel(), yy.ravel()]), k=2)
    borda = (d[:, 1] - d[:, 0]).reshape(h, w)
    return idx[:, 0].reshape(h, w), borda, pontos


def gerar():
    final_img, vazio_img = base.recortes()
    w0, h0 = final_img.size
    W, H = w0 * ESCALA, h0 * ESCALA
    final = ac.para_float(final_img.resize((W, H), Image.LANCZOS))
    vazio = ac.para_float(vazio_img.resize((W, H), Image.LANCZOS))
    oval = vazio[..., 3].copy()
    opaco = vazio[..., :3] / np.maximum(vazio[..., 3:4], 1e-4)
    media = (opaco * (oval[..., None] > 0.99)).sum((0, 1)) / max(1, (oval > 0.99).sum())
    vazio = np.concatenate([np.where(oval[..., None] > 0.02, opaco, media[None, None, :]), np.ones_like(oval)[..., None]], -1).astype(np.float32)
    final = np.concatenate([final[..., :3], np.ones_like(oval)[..., None]], -1).astype(np.float32)
    mascara = base.mascara_do_cerbero(final_img, vazio_img)
    mascara = np.clip(np.asarray(Image.fromarray((mascara * 255).astype(np.uint8)).resize((W, H), Image.LANCZOS)) / 255.0, 0, 1).astype(np.float32)
    bicho = ac.com_alfa(final, mascara)
    deformador = ac.Deformador(bicho, base.descanso() * ESCALA, alfa=1.5, passo=2)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    grao = ruido_valor((H, W), 6 * ESCALA, 3)
    relevo = ruido_valor((H, W), 18 * ESCALA, 4)
    fino = ruido_valor((H, W), 2 * ESCALA, 5)
    placa, borda_placa, sementes = voronoi((H, W), 7 * ESCALA, 9)
    rachadura = np.exp(-(borda_placa / (1.1 * ESCALA)) ** 2)           # linhas finas entre placas
    rng = np.random.default_rng(31)
    tom_placa = rng.uniform(-0.06, 0.06, len(sementes)).astype(np.float32)[placa]
    cx, cy = CENTRO[0] * ESCALA, CENTRO[1] * ESCALA
    raio = 120.0 * ESCALA
    ordem = np.sqrt((xx - cx) ** 2 + ((yy - cy) / 0.8) ** 2) / raio + 0.14 * (relevo - 0.5) + 0.05 * (grao - 0.5)
    # Ordem do esfarelar: de cima para baixo, placa a placa (com sorteio para não ficar uma linha).
    sorteio = rng.uniform(0, 1, len(sementes)).astype(np.float32)
    vez_placa = np.clip((sementes[:, 1] / H - 0.12) / 0.75, 0, 1) * 0.8 + sorteio * 0.2
    vez = vez_placa[placa]
    cinzas, brasas, fumaca, poeira = [], [], [], []
    quadros = []
    n = int(DURACAO * FPS)
    dt = 1.0 / FPS
    caidas = set()
    monte = np.zeros((H, W), np.float32)
    for i in range(n):
        t = i / FPS
        rq = np.random.default_rng(7000 + i)
        camada = deformador.deformar(posar(t) * ESCALA)
        alfa_bicho = camada[..., 3].copy()
        rgb = camada[..., :3] / np.maximum(alfa_bicho[..., None], 1e-4)
        lum = rgb @ np.array([0.3, 0.55, 0.15], np.float32)
        if i == 0:
            dentro = lum[alfa_bicho > 0.6]
            lum_baixo, lum_alto = np.percentile(dentro, 5), np.percentile(dentro, 95)
        # --- carbonização: frente incandescente que anda do centro para fora ---------------------
        k = ac.suave(ac.faixa(t, 0.85, 2.2))
        distancia = ordem - (-0.25 + 1.55 * k)
        carvao = 1 - np.clip((distancia + 0.035) / 0.11, 0, 1)
        frente = np.exp(-((distancia + 0.01) / 0.03) ** 2) * (0 < k < 0.999)
        # Carvão guarda o relevo do desenho (mais contraste) e ganha placas; depois vira cinza clara.
        cinza = ac.suave(ac.faixa(t, 2.0, 2.55))
        sombreado = np.clip((lum - lum_baixo) / (lum_alto - lum_baixo), 0, 1)
        detalhe = lum - ac.desfocar(lum, 2.5 * ESCALA)
        contorno = np.clip(1 - ac.desfocar(alfa_bicho, 1.5 * ESCALA) * 1.6, 0, 1) * alfa_bicho
        escuro = 0.035 + 0.30 * sombreado ** 1.3 + 0.9 * detalhe + tom_placa * 0.4 - 0.04 * rachadura - 0.05 * contorno
        claro = 0.30 + 0.28 * sombreado + 0.9 * detalhe + tom_placa * 0.6 - 0.06 * rachadura - 0.08 * contorno
        valor = escuro * (1 - cinza) + claro * cinza
        carvao_cor = np.stack([valor * 1.04, valor * 0.98, valor * 0.95], -1)
        # Rachaduras entre as placas ainda em brasa: acendem logo atrás da frente e esfriam.
        atras = np.clip(-distancia / 0.35, 0, 1)
        calor = rachadura * carvao * np.exp(-atras * 2.2) * (1 - cinza) * (0.75 + 0.25 * math.sin(t * 9 + 0.7))
        rgb = rgb * (1 - carvao[..., None]) + carvao_cor * carvao[..., None]
        rgb += np.array([1.0, 0.36, 0.06]) * (frente * (0.55 + 0.45 * relevo))[..., None]
        rgb += np.array([1.0, 0.55, 0.15]) * (calor * 1.1)[..., None]
        # Pontos de brasa na superfície apagando.
        pontos = np.clip((fino - 0.84) / 0.08, 0, 1) * carvao * (1 - cinza) * (1 - atras * 0.7)
        rgb += np.array([0.95, 0.4, 0.08]) * pontos[..., None] * 0.6
        # --- esfarelar: placas caem de cima para baixo e viram pó -----------------------------
        e = ac.faixa(t, 2.35, 3.55)
        idade = np.clip((e * 1.3 - vez) / 0.3, 0, 1)                  # 0 inteira, 1 sumiu
        queda = (idade ** 2) * 16 * ESCALA
        if e > 0:
            mx, my = xx, yy - queda
            rgb = np.stack([nd.map_coordinates(rgb[..., c], [my, mx], order=1, mode="nearest") for c in range(3)], -1)
            alfa_src = nd.map_coordinates(alfa_bicho, [my, mx], order=1, mode="constant")
            alfa_novo = alfa_src * (1 - np.clip((idade - 0.6) / 0.4, 0, 1))
            # Cada placa que se solta vira um punhado de cinza caindo e engorda o monte no chão.
            novas = np.nonzero((vez_placa < e * 1.3 - 0.05))[0]
            for q in novas:
                if q in caidas:
                    continue
                caidas.add(q)
                sx, sy = sementes[q]
                if alfa_bicho[int(min(sy, H - 1)), int(min(sx, W - 1))] < 0.4:
                    continue
                for _ in range(2):
                    cinzas.append([sx + rq.normal(0, 3), sy, t, rq.uniform(0.5, 0.9), rq.normal(0, 4) * ESCALA, rq.uniform(10, 30) * ESCALA, rq.uniform(0.8, 1.5) * ESCALA, rq.uniform(0, 6.28), 1])
                if rq.uniform() < 0.25:
                    poeira.append([sx, sy, t, rq.uniform(0.6, 1.0), 2 * ESCALA, rq.uniform(6, 11) * ESCALA, 0.28, rq.normal(0, 6) * ESCALA, -rq.uniform(4, 10) * ESCALA])
                chao = min(H - 1, sy + rq.uniform(8, 22) * ESCALA)
                r = rq.uniform(5, 9) * ESCALA
                y0, y1 = int(max(0, chao - 3 * r)), int(min(H, chao + 3 * r))
                x0, x1 = int(max(0, sx - 3 * r)), int(min(W, sx + 3 * r))
                gy, gx = np.mgrid[y0:y1, x0:x1]
                monte[y0:y1, x0:x1] += 0.3 * np.exp(-(((gx - sx) / r) ** 2 + ((gy - chao) / (r * 0.45)) ** 2))
        else:
            alfa_novo = alfa_bicho
        camada = np.concatenate([rgb * alfa_novo[..., None], alfa_novo[..., None]], -1)
        # --- chão ----------------------------------------------------------------------------
        inicio = ac.suave(ac.faixa(t, 0.0, 0.18))
        cena = vazio.copy()
        chamusca = ac.desfocar(alfa_bicho, 7 * ESCALA) * 0.3 * ac.faixa(t, 1.0, 1.8) * (1 - ac.mais_suave(ac.faixa(t, 3.2, 3.8)))
        cena[..., :3] *= (1 - chamusca)[..., None]
        sombra = ac.desfocar(nd.shift(alfa_novo, (5 * ESCALA, 3 * ESCALA), order=1), 3 * ESCALA) * 0.3
        cena[..., :3] *= (1 - sombra)[..., None]
        if monte.any():
            m = np.clip(ac.desfocar(monte, 1.2 * ESCALA), 0, 0.85) * (1 - ac.mais_suave(ac.faixa(t, 3.45, 3.95)))
            cor_monte = (0.36 + 0.16 * grao + 0.1 * fino)[..., None] * np.array([1.04, 0.99, 0.96])
            cena[..., :3] = cena[..., :3] * (1 - m[..., None]) + cor_monte * m[..., None]
        cena = ac.sobre(cena, camada)
        cena = ac.luz(cena, (1.0, 0.85, 0.7), alfa_bicho * 0.45 * ac.pulso(t, 0.06, 0.12))
        # --- partículas ------------------------------------------------------------------------
        if abs(t - 1.0) < dt / 2:
            for _ in range(22):
                a = rq.uniform(0, 2 * math.pi)
                poeira.append([cx + math.cos(a) * 70 * ESCALA * rq.uniform(0.4, 1), cy + 45 * ESCALA + math.sin(a) * 28 * ESCALA, t,
                               rq.uniform(0.8, 1.3), 6 * ESCALA, rq.uniform(14, 24) * ESCALA, rq.uniform(0.35, 0.55), math.cos(a) * 22 * ESCALA, -6 * ESCALA])
        ys_b, xs_b = np.nonzero((frente > 0.4) & (alfa_bicho > 0.5))
        if len(xs_b) and t < 2.3:
            for _ in range(rq.poisson(5)):
                j = rq.integers(len(xs_b))
                brasas.append([xs_b[j], ys_b[j], t, rq.uniform(0.5, 1.1), rq.normal(0, 6) * ESCALA, -rq.uniform(18, 40) * ESCALA, rq.uniform(0.6, 1.2) * ESCALA])
        ys_c, xs_c = np.nonzero((carvao > 0.6) & (alfa_novo > 0.5))
        if len(xs_c) and 1.1 < t < 3.5:
            for _ in range(rq.poisson(5)):
                j = rq.integers(len(xs_c))
                cinzas.append([xs_c[j], ys_c[j], t, rq.uniform(1.0, 1.8), rq.normal(0, 5) * ESCALA, -rq.uniform(10, 26) * ESCALA, rq.uniform(0.6, 1.3) * ESCALA, rq.uniform(0, 6.28), 0])
            if rq.uniform() < 0.6 and t < 2.7:
                j = rq.integers(len(xs_c))
                fumaca.append([xs_c[j], ys_c[j], t, rq.uniform(1.2, 1.8), rq.normal(0, 4) * ESCALA, -rq.uniform(12, 22) * ESCALA, 5 * ESCALA, rq.uniform(16, 26) * ESCALA])
        for lista, desenhar in ((fumaca, "fumaca"), (poeira, "poeira"), (cinzas, "cinza"), (brasas, "brasa")):
            vivas = []
            for p in lista:
                idade_p = (t - p[2]) / p[3]
                if idade_p >= 1:
                    continue
                vivas.append(p)
                s = t - p[2]
                if desenhar == "cinza":
                    x = p[0] + p[4] * s + math.sin(s * 4 + p[7]) * 3 * ESCALA * (1 - p[8])
                    y = p[1] + p[5] * s + (60 * ESCALA * s * s if p[8] else 0)
                    tom = 0.5 if p[8] else 0.42
                    ac.mancha(cena, x, y, p[6], (tom, tom * 0.96, tom * 0.94), 0.8 * (1 - idade_p ** 2), nitidez=2.4)
                elif desenhar == "brasa":
                    x = p[0] + p[4] * s
                    y = p[1] + p[5] * s
                    c = 0.6 + 0.4 * math.sin(t * 37 + p[0])
                    ac.mancha(cena, x, y, p[6] * 1.5, (1.0, 0.5, 0.12), (1 - idade_p) * c * 0.8, nitidez=2.0, aditiva=True)
                    ac.mancha(cena, x, y, p[6] * 0.5, (1.0, 0.9, 0.6), (1 - idade_p) * c, nitidez=2.6, aditiva=True)
                elif desenhar == "fumaca":
                    x = p[0] + p[4] * s
                    y = p[1] + p[5] * s
                    r = p[6] + (p[7] - p[6]) * ac.sair(idade_p, 2)
                    ac.mancha(cena, x, y, r, (0.22, 0.20, 0.20), 0.24 * (1 - idade_p) ** 1.3 * min(1, idade_p * 5), nitidez=1.1)
                else:
                    x = p[0] + p[7] * s * (1 - idade_p * 0.5)
                    y = p[1] + p[8] * s * (1 - idade_p * 0.5)
                    r = p[4] + (p[5] - p[4]) * ac.sair(idade_p, 2)
                    ac.mancha(cena, x, y, r, (0.62, 0.52, 0.46), p[6] * (1 - idade_p) ** 1.6 * min(1, idade_p * 6), nitidez=1.1)
            lista[:] = vivas
        forca = 2.2 * math.exp(-t * 9) + 1.8 * math.exp(-max(0, t - 0.98) * 8) * (t >= 0.96)
        dx, dy = rq.normal(0, 1, 2) * forca * ESCALA
        cena = nd.shift(cena, (dy, dx, 0), order=1, mode="nearest")
        cena = final * (1 - inicio) + cena * inicio
        fim = ac.mais_suave(ac.faixa(t, 3.78, 3.98))
        cena = cena * (1 - fim) + vazio * fim
        cena = np.clip(cena, 0, 1)
        cena[..., 3] = 1.0
        quadros.append(ac.para_imagem(cena).convert("RGB").resize((w0, h0), Image.LANCZOS))
        if i % 15 == 0:
            print(f"  quadro {i}/{n}", flush=True)
    quadros.append(ac.para_imagem(vazio).convert("RGB").resize((w0, h0), Image.LANCZOS))
    return quadros, np.asarray(vazio_img)[..., 3].astype(np.float32) / 255


if __name__ == "__main__":
    quadros, mascara_saida = gerar()
    if "--previa" in sys.argv:
        m = Image.fromarray((mascara_saida * 255).astype(np.uint8))
        vistos = [Image.merge("RGBA", (*q.split(), m)) for q in quadros]
        ac.salvar_gif(vistos, "/tmp/anim/cerbero_abate.gif", FPS)
        for i, q in enumerate(vistos):
            q.save(f"/tmp/anim/cerbero_abate_{i:03d}.png")
    if "--salvar" in sys.argv:
        print(ac.empacotar(quadros, quadros[0].size, 6, 78, "assets/animacoes/caldeira/cerbero_abate"))
    print(len(quadros), "quadros", quadros[0].size)
