"""Abate da Hydra: leva o golpe, o gelo sobe da água e a congela inteira, racha com luz fria,
estilhaça em placas de gelo que caem e afundam na poça (respingos e anéis), sobra névoa
e lascas boiando que derretem, e termina na poça vazia (igual à placa de espera do mapa).

Uso (na raiz do projeto):  python3 tools/arte/animar_hydra_abate.py [--previa] [--salvar]
Gera assets/animacoes/caldeira/hydra_abate_*.webp (a máscara é a mesma do surgimento).
"""
from __future__ import annotations

import math
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree

import animacao_comum as ac
import animar_hydra as base

ESCALA = base.ESCALA
FPS = 30
DURACAO = 4.1
CONGELA = (0.35, 1.35)      # o gelo sobe da água até a ponta das cristas
RACHA = (1.45, 1.95)        # rachaduras acendem a partir do golpe
ESTOURA = 2.0               # estilhaça
IMPACTO = (178, 150)        # onde as rachaduras começam (peito, entre os pescoços)


def posar(t):
    """Alças: tranco do golpe, cabeças erguem num grito e travam quando o gelo chega."""
    golpe = ac.pulso(t, 0.1, 0.22)
    grito = ac.suave(ac.faixa(t, 0.15, 0.75))
    trava = ac.faixa(t, 0.9, 1.3)          # depois disso a pose congela
    tremor = math.sin(t * 38) * 0.8 * (1 - trava) * ac.faixa(t, 0.1, 0.3)
    alcas = []
    for nome, p in base.CORPO.items():
        q = np.array(p, np.float32)
        if nome.startswith("cauda"):
            peso = {"cauda_base": 0.3, "cauda_meio": 0.6, "cauda_curva": 0.9, "cauda_ponta": 1.0}[nome]
            q = q + np.array([4.0, -6.0]) * peso * grito
        alcas.append(q + np.array([-4.0, -2.0]) * golpe)
    for k, (nome, cab) in enumerate(base.CABECAS.items()):
        pivo = np.array(cab["pescoco_baixo"], np.float32)
        angulo = -0.22 * grito - 0.10 * golpe + (0.03 * k)
        direcao = base.DIRECAO_FOCINHO[nome] / np.linalg.norm(base.DIRECAO_FOCINHO[nome])
        translado = -direcao * 10.0 * golpe + np.array([0, -8.0]) * grito + np.array([tremor, 0])
        boca = 6.5 * grito
        for parte, p in cab.items():
            q = np.array(p, np.float32) - pivo
            peso = 0.0 if parte == "pescoco_baixo" else (0.5 if parte == "pescoco" else 1.0)
            c2, s2 = math.cos(angulo * peso), math.sin(angulo * peso)
            q = pivo + np.array([q[0] * c2 - q[1] * s2, q[0] * s2 + q[1] * c2]) + translado * peso
            if parte == "mandibula":
                q = q + np.array([0.25, 1.0]) / math.hypot(0.25, 1.0) * boca
            alcas.append(q)
    return np.array(alcas, np.float32)


def ruido_valor(forma, escala, semente):
    rng = np.random.default_rng(semente)
    h, w = forma
    pequeno = rng.uniform(0, 1, (h // escala + 2, w // escala + 2)).astype(np.float32)
    return nd.zoom(pequeno, escala, order=3)[:h, :w]


def congelar(camada, quanto, frente, geada, brilho):
    """Pinta o bicho de gelo onde 'quanto' = 1, com a frente branca onde o gelo está chegando."""
    alfa = camada[..., 3]
    rgb = camada[..., :3] / np.maximum(alfa[..., None], 1e-4)
    lum = rgb @ np.array([0.3, 0.55, 0.15], np.float32)
    detalhe = lum - ac.desfocar(lum, 2.0 * ESCALA)
    # Gelo translúcido: escurece e azula as sombras, guarda o desenho e só as arestas brilham.
    sombra = np.clip((0.82 - lum) / 0.5, 0, 1)[..., None]
    gelo = rgb * 0.5 + np.array([0.36, 0.66, 0.84]) * 0.42
    gelo = gelo * (1 - 0.45 * sombra) + np.array([0.06, 0.24, 0.42]) * 0.45 * sombra
    gelo += (1.6 * detalhe)[..., None] * np.array([0.9, 1.0, 1.0])
    gelo += np.array([0.35, 0.4, 0.42]) * (np.clip((geada - 0.7) / 0.3, 0, 1) ** 2 * 0.5)[..., None]
    gelo = np.clip(gelo, 0, 0.97)
    q = quanto[..., None]
    rgb = rgb * (1 - q) + gelo * q
    rgb += np.array([0.75, 0.92, 1.0]) * (frente * 0.55)[..., None]
    rgb += np.array([0.65, 0.9, 1.0]) * (brilho * quanto)[..., None]
    return np.concatenate([rgb * alfa[..., None], alfa[..., None]], -1)


def gerar():
    final_img, vazio_img = base.recortes()
    w0, h0 = final_img.size
    W, H = w0 * ESCALA, h0 * ESCALA
    mascara, poca = base.mascaras(final_img, vazio_img)
    grande = lambda m: np.clip(np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((W, H), Image.LANCZOS)) / 255.0, 0, 1).astype(np.float32)
    mascara, poca = grande(mascara), grande(poca)
    final = ac.para_float(final_img.resize((W, H), Image.LANCZOS))
    vazio = ac.para_float(vazio_img.resize((W, H), Image.LANCZOS))
    oval = vazio[..., 3].copy()
    opaco = vazio[..., :3] / np.maximum(vazio[..., 3:4], 1e-4)
    media = (opaco * (oval[..., None] > 0.99)).sum((0, 1)) / max(1, (oval > 0.99).sum())
    vazio = np.concatenate([np.where(oval[..., None] > 0.02, opaco, media[None, None, :]), np.ones_like(oval)[..., None]], -1).astype(np.float32)
    final = np.concatenate([final[..., :3] / np.maximum(final[..., 3:4], 1e-4), np.ones_like(oval)[..., None]], -1).astype(np.float32)
    bicho = ac.com_alfa(final, mascara)
    deformador = ac.Deformador(bicho, base.descanso() * ESCALA, alfa=1.5, passo=2)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    relevo = ruido_valor((H, W), 14 * ESCALA, 11)
    geada = ruido_valor((H, W), 2 * ESCALA, 12)
    cristal = ruido_valor((H, W), 1 * ESCALA + 1, 13)
    linha = base.LINHA_DAGUA * ESCALA
    # O gelo sobe da água: ordem pela altura (de baixo para cima), com bordas irregulares.
    topo = 40 * ESCALA
    ordem = (linha - yy) / (linha - topo) + 0.12 * (relevo - 0.5)
    # Placas do estilhaço (Voronoi), menores perto do golpe.
    rng = np.random.default_rng(41)
    ix, iy = IMPACTO[0] * ESCALA, IMPACTO[1] * ESCALA
    pontos = []
    while len(pontos) < 230:
        x, y = rng.uniform(0, W), rng.uniform(0, H)
        d = math.hypot(x - ix, (y - iy) / 0.8) / (120 * ESCALA)
        if rng.uniform() < 1.15 - 0.75 * min(1, d):
            pontos.append((x, y))
    pontos = np.array(pontos)
    dist, idx = cKDTree(pontos).query(np.column_stack([xx.ravel(), yy.ravel()]), k=2)
    placa = idx[:, 0].reshape(H, W)
    borda = (dist[:, 1] - dist[:, 0]).reshape(H, W)
    linha_placa = np.exp(-(borda / (0.9 * ESCALA)) ** 2)
    # As rachaduras acendem por ordem de distância até o golpe.
    dist_impacto = np.sqrt((xx - ix) ** 2 + ((yy - iy) / 0.8) ** 2) / (150 * ESCALA) + 0.1 * (relevo - 0.5)
    lascas, gotas, neblina, aneis, faiscas = [], [], [], [], []
    quadros = []
    n = int(DURACAO * FPS)
    dt = 1.0 / FPS
    congelada = None
    for i in range(n):
        t = i / FPS
        rq = np.random.default_rng(9000 + i)
        # --- água -------------------------------------------------------------------------
        fundo = vazio.copy()
        # Geada sobre a poça perto do corpo enquanto ela congela; derrete depois.
        crosta = poca * np.exp(-(((xx - base.BASE[0] * ESCALA) / (85 * ESCALA)) ** 2 + ((yy - base.BASE[1] * ESCALA) / (34 * ESCALA)) ** 2))
        crosta = np.clip(crosta * 1.6 - 0.25 + 0.4 * (relevo - 0.5), 0, 1) * ac.suave(ac.faixa(t, 0.4, 1.3)) * (1 - ac.suave(ac.faixa(t, 2.0, 3.2)))
        fundo[..., :3] = fundo[..., :3] * (1 - crosta[..., None] * 0.6) + np.array([0.82, 0.93, 1.0]) * (crosta * 0.6 * (0.8 + 0.2 * geada))[..., None]
        luz_aneis = np.zeros((H, W), np.float32)
        refracao = np.zeros((H, W), np.float32)
        vivos = []
        for a in aneis:
            idade = t - a[0]
            vida = 1.4 * a[3]
            if idade > vida:
                continue
            vivos.append(a)
            raio = (4 + 70 * ac.sair(idade / vida, 1.8) * a[3]) * ESCALA
            d = np.sqrt((xx - a[1]) ** 2 + ((yy - a[2]) / 0.55) ** 2)
            anel = np.exp(-((d - raio) / (2.8 * ESCALA)) ** 2) * (1 - idade / vida) * min(1, a[3])
            luz_aneis += anel
            refracao += anel * a[3]
        aneis = vivos
        if refracao.max() > 0.01:
            desloca = refracao * poca * 2.0 * ESCALA
            nova = np.empty_like(fundo)
            for canal in range(4):
                nova[..., canal] = nd.map_coordinates(fundo[..., canal], [yy - desloca, xx], order=1, mode="nearest")
            fundo = nova
        fundo = ac.luz(fundo, (0.75, 0.95, 1.0), luz_aneis * poca * 0.45)
        cena = fundo
        # --- Hydra inteira (até estourar) ----------------------------------------------------
        if t < ESTOURA:
            camada = deformador.deformar(posar(t) * ESCALA)
            k = ac.suave(ac.faixa(t, *CONGELA))
            alcance = -0.15 + 1.35 * k
            quanto = np.clip((alcance - ordem) / 0.08, 0, 1)
            frente = np.exp(-((ordem - alcance) / 0.035) ** 2) * (0 < k < 0.999)
            r = ac.faixa(t, *RACHA)
            racha = linha_placa * np.clip((r * 1.3 - dist_impacto) / 0.12, 0, 1)
            brilho = racha * (0.7 + 0.2 * math.sin(t * 30)) + 0.35 * np.clip((cristal - 0.86) / 0.06, 0, 1) * quanto * (0.5 + 0.5 * math.sin(t * 7 + 2))
            camada = congelar(camada, quanto, frente, geada, brilho)
            # Rachadura escura no meio da luz (corte no gelo).
            camada[..., :3] *= (1 - 0.35 * racha * np.exp(-(borda / (0.4 * ESCALA)) ** 2))[..., None]
            # Um instante antes de estourar, o gelo pulsa.
            camada = ac.luz(camada, (0.7, 0.95, 1.0), np.full((H, W), 0.22 * ac.pulso(t, ESTOURA - 0.05, 0.12), np.float32))
            cena = ac.sobre(cena, camada)
            congelada = camada
            if 0.4 < t < 1.4:
                ys_f, xs_f = np.nonzero((frente > 0.5) & (camada[..., 3] > 0.5))
                for _ in range(min(len(xs_f), rq.poisson(5))):
                    j = rq.integers(len(xs_f))
                    faiscas.append([xs_f[j], ys_f[j], t, rq.uniform(0.3, 0.6)])
        # --- estilhaço: cria as placas a partir do último quadro inteiro --------------------
        if t >= ESTOURA and not lascas and congelada is not None:
            alfa = congelada[..., 3]
            rotulos = np.where(alfa > 0.05, placa, -1)
            for q in np.unique(rotulos):
                if q < 0:
                    continue
                ys, xs = np.nonzero(rotulos == q)
                if len(xs) < 12:
                    continue
                y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
                pedaco = congelada[y0:y1, x0:x1].copy()
                pedaco *= (rotulos[y0:y1, x0:x1] == q)[..., None]
                # Borda clara de gelo partido em cada placa.
                a = pedaco[..., 3]
                aresta = np.clip(a - nd.grey_erosion(a, size=(3, 3)), 0, 1)
                pedaco[..., :3] += np.array([0.6, 0.85, 0.95]) * (aresta * a)[..., None] * 0.5
                cx, cy = xs.mean(), ys.mean()
                dx, dy = cx - ix, (cy - iy) / 0.8
                d = max(1.0, math.hypot(dx, dy))
                forca = rng.uniform(45, 110) * ESCALA * (1.25 - 0.6 * min(1, d / (130 * ESCALA)))
                vx = dx / d * forca + rng.normal(0, 10) * ESCALA
                vy = dy / d * forca * 0.6 - rng.uniform(40, 110) * ESCALA
                # Chão em perspectiva: cada placa cai até um pouco abaixo de onde estava.
                chao = cy + rng.uniform(25, 70) * ESCALA
                if not (linha - 40 * ESCALA) <= chao <= (base.BASE[1] + 30) * ESCALA:
                    chao = rng.uniform(base.LINHA_DAGUA - 40, base.BASE[1] + 30) * ESCALA
                lascas.append({"img": pedaco, "x": float(x0), "y": float(y0), "cx": cx - x0, "cy": cy - y0,
                               "vx": vx, "vy": vy, "chao": chao, "pousou": -1.0, "giro": rng.normal(0, 2.5)})
            aneis.append([t, base.BASE[0] * ESCALA, base.BASE[1] * ESCALA, 1.4])
            for _ in range(26):
                neblina.append([ix + rq.normal(0, 30 * ESCALA), iy + rq.normal(0, 25 * ESCALA), t, rq.uniform(1.0, 1.7),
                                rq.normal(0, 18) * ESCALA, -rq.uniform(5, 25) * ESCALA, 6 * ESCALA, rq.uniform(20, 34) * ESCALA])
            for _ in range(60):
                a = rq.uniform(0, 2 * math.pi)
                v = rq.uniform(60, 200) * ESCALA
                faiscas.append([ix + rq.normal(0, 20 * ESCALA), iy + rq.normal(0, 20 * ESCALA), t, rq.uniform(0.3, 0.7), math.cos(a) * v, math.sin(a) * v * 0.7 - 50 * ESCALA])
        # --- placas voando, caindo e afundando --------------------------------------------
        g = 520.0 * ESCALA
        for lasca in lascas:
            if lasca["pousou"] < 0:
                lasca["vy"] += g * dt
                lasca["x"] += lasca["vx"] * dt
                lasca["y"] += lasca["vy"] * dt
                if lasca["y"] + lasca["cy"] >= lasca["chao"] and lasca["vy"] > 0:
                    lasca["pousou"] = t
                    px, py = lasca["x"] + lasca["cx"], lasca["chao"]
                    na_agua = poca[int(min(H - 1, py)), int(np.clip(px, 0, W - 1))] > 0.5
                    lasca["agua"] = na_agua
                    if na_agua:
                        if rq.uniform() < 0.45:
                            aneis.append([t, px, py, rq.uniform(0.35, 0.6)])
                        for _ in range(4):
                            a = rq.uniform(-math.pi, 0)
                            v = rq.uniform(30, 90) * ESCALA
                            gotas.append([px, py, t, rq.uniform(0.35, 0.6), math.cos(a) * v * 0.6, math.sin(a) * v, rq.uniform(0.7, 1.3) * ESCALA])
                    else:
                        lasca["vx"] *= 0.25
            else:
                lasca["x"] += lasca["vx"] * dt
                lasca["vx"] *= 0.85
            idade = t - lasca["pousou"] if lasca["pousou"] >= 0 else 0.0
            img = lasca["img"]
            if lasca["pousou"] >= 0:
                if lasca.get("agua"):
                    # Afunda: escurece, azula e some de baixo para cima.
                    k = np.clip(idade / 0.55, 0, 1)
                    img = img * (1 - 0.85 * k)
                    img[..., :3] = img[..., :3] * (1 - 0.4 * k) + np.array([0.05, 0.3, 0.42]) * img[..., 3:4] * 0.4 * k
                else:
                    k = np.clip(idade / 1.1, 0, 1)
                    img = img * (1 - k)
            if img[..., 3].max() < 0.01:
                continue
            # Placa encolhe um pouco enquanto gira (dá volume sem rotacionar o bitmap).
            esc = 1.0 - 0.18 * abs(math.sin(lasca["giro"] * (t - ESTOURA)))
            if esc < 0.99:
                img = nd.zoom(img, (esc, 1.0, 1), order=1)
            x0, y0 = int(round(lasca["x"])), int(round(lasca["y"] + (lasca["img"].shape[0] - img.shape[0]) / 2))
            h_, w_ = img.shape[:2]
            ax0, ay0, ax1, ay1 = max(0, x0), max(0, y0), min(W, x0 + w_), min(H, y0 + h_)
            if ax0 >= ax1 or ay0 >= ay1:
                continue
            parte = img[ay0 - y0:ay1 - y0, ax0 - x0:ax1 - x0]
            cena[ay0:ay1, ax0:ax1] = parte + cena[ay0:ay1, ax0:ax1] * (1 - parte[..., 3:4])
        # Lascas miúdas boiando e derretendo depois que tudo assentou.
        if 2.5 < t < 3.2 and rq.uniform() < 0.7:
            for _ in range(2):
                bx = base.BASE[0] * ESCALA + rq.normal(0, 40 * ESCALA)
                by = base.BASE[1] * ESCALA + rq.normal(0, 12 * ESCALA)
                if poca[int(np.clip(by, 0, H - 1)), int(np.clip(bx, 0, W - 1))] > 0.5:
                    gotas.append([bx, by, t, rq.uniform(0.8, 1.2), rq.normal(0, 3) * ESCALA, 0.0, rq.uniform(1.0, 1.8) * ESCALA, 1])
        # --- partículas -------------------------------------------------------------------
        vivas = []
        for p in faiscas:
            idade = (t - p[2]) / p[3]
            if idade >= 1:
                continue
            vivas.append(p)
            s = t - p[2]
            x = p[0] + (p[4] * s if len(p) > 4 else 0)
            y = p[1] + (p[5] * s + 0.5 * 300 * ESCALA * s * s if len(p) > 4 else 0)
            c = 0.6 + 0.4 * math.sin(t * 40 + p[0])
            ac.mancha(cena, x, y, 1.6 * ESCALA, (0.8, 0.95, 1.0), (1 - idade) * c * 0.8, nitidez=2.4, aditiva=True)
            ac.mancha(cena, x, y, 0.6 * ESCALA, (1, 1, 1), (1 - idade) * c, nitidez=2.8, aditiva=True)
        faiscas = vivas
        vivas = []
        for gt in gotas:
            idade = (t - gt[2]) / gt[3]
            if idade >= 1:
                continue
            vivas.append(gt)
            s = t - gt[2]
            if len(gt) > 7:      # lasca boiando
                ac.mancha(cena, gt[0] + gt[4] * s, gt[1], gt[6], (0.88, 0.96, 1.0), 0.75 * (1 - idade), nitidez=2.4)
                continue
            x = gt[0] + gt[4] * s
            y = gt[1] + gt[5] * s + 0.5 * 420 * ESCALA * s * s
            ac.mancha(cena, x, y, gt[6] * 1.4, (0.75, 0.92, 1.0), 0.7 * (1 - idade), nitidez=2.2)
            ac.mancha(cena, x, y - 0.4 * gt[6], gt[6] * 0.5, (1, 1, 1), 0.8 * (1 - idade), nitidez=2.5, aditiva=True)
        gotas = vivas
        if 0.5 < t < 1.6 and rq.uniform() < 0.6:
            neblina.append([rq.uniform(120, 260) * ESCALA, rq.uniform(150, 235) * ESCALA, t, rq.uniform(1.0, 1.5), rq.normal(0, 6) * ESCALA, -rq.uniform(4, 12) * ESCALA, 6 * ESCALA, rq.uniform(16, 26) * ESCALA])
        vivas = []
        for p in neblina:
            idade = (t - p[2]) / p[3]
            if idade >= 1:
                continue
            vivas.append(p)
            s = t - p[2]
            x = p[0] + p[4] * s * (1 - idade * 0.5)
            y = p[1] + p[5] * s * (1 - idade * 0.5)
            r = p[6] + (p[7] - p[6]) * ac.sair(idade, 2)
            ac.mancha(cena, x, y, r, (0.86, 0.95, 1.0), 0.22 * (1 - idade) ** 1.4 * min(1, idade * 6), nitidez=1.1)
        neblina = vivas
        # Lampejo do golpe, tremor no golpe e no estouro.
        if t < 0.3:
            cena = ac.luz(cena, (1.0, 1.0, 1.0), mascara * 0.5 * ac.pulso(t, 0.06, 0.12))
        forca = 1.8 * math.exp(-t * 9) + 2.6 * math.exp(-max(0, t - ESTOURA) * 6) * (t >= ESTOURA) + 0.7 * ac.faixa(t, RACHA[0], ESTOURA) * (t < ESTOURA)
        dx, dy = rq.normal(0, 1, 2) * forca * ESCALA
        cena = nd.shift(cena, (dy, dx, 0), order=1, mode="nearest")
        inicio = ac.suave(ac.faixa(t, 0.0, 0.15))
        cena = final * (1 - inicio) + cena * inicio
        fim = ac.mais_suave(ac.faixa(t, 3.75, 4.08))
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
        ac.salvar_gif(vistos, "/tmp/anim/hydra_abate.gif", FPS)
        for i, q in enumerate(vistos):
            q.save(f"/tmp/anim/hydra_abate_{i:03d}.png")
    if "--salvar" in sys.argv:
        print(ac.empacotar(quadros, quadros[0].size, 5, 55, "assets/animacoes/caldeira/hydra_abate"))
    print(len(quadros), "quadros", quadros[0].size)
