"""Animações da sede. Cada função recebe t (0 a 1) e devolve a pose; os ciclos fecham sem salto."""
import math, random
import numpy as np
from mathutils import Matrix, Vector
S, C, TAU = math.sin, math.cos, 2 * math.pi

def suave(x): x = min(max(x, 0), 1); return x * x * x * (x * (6 * x - 15) + 10)
def pulso(t, a, b, c, d): return suave((t - a) / (b - a)) * (1 - suave((t - c) / (d - c)))
def mola(x):  # passa um pouco do alvo e assenta
    x = min(max(x, 0), 1); return 1 - math.exp(-6.5 * x) * C(9.5 * x) * (1 - x) if x > 0 else 0.0
def passos(t, n, seed):   # gestos curtos de mouse: parte rápido, assenta, espera; fecha o ciclo
    rng = random.Random(seed); p = [(rng.uniform(-1, 1), rng.uniform(-1, 1)) for _ in range(n)]
    i = int(t * n) % n; f = suave(min((t * n - int(t * n)) / .45, 1)); a, b = p[i], p[(i + 1) % n]
    return a[0] + (b[0] - a[0]) * f, a[1] + (b[1] - a[1]) * f

def jogando(i, t):
    f = t * TAU; o = i * 1.3
    mx, my = passos((t + i * .13) % 1, 7 + i % 3, i + 3)
    ded = lambda s: [-.013 * max(0, S(f * n + s + k)) ** 3 for k, n in enumerate((7, 9, 6, 8))]
    foco = [6, 9, 5, 7, 4][i]
    return dict(resp=.006 * S(f + o), inclina=foco + 1.6 * S(f + o + .6) + .8 * S(2 * f + o), lado=1.3 * S(f + o * 2), torce=2.2 * S(f + o + 1),
                cab_baixa=-foco * .7 + 3.5 * S(2 * f + o) * .6 + 2 * pulso((t + i * .21) % 1, .3, .36, .44, .54), cab_gira=5.5 * S(f + o * 1.7) + 3 * mx * .6, cab_lado=2.5 * S(f + o * .7 + 2),
                ombros=.004 * S(2 * f + o), dmao_d=(.020 * my, .034 * mx, .0), dmao_e=(.006 * S(3 * f + o), .007 * S(4 * f + o), .004 * max(0, S(8 * f + o))),
                dedos_e=ded(o), dedos_d=[-.012 * max(0, S(f * 5 + o)) ** 6, 0, -.010 * max(0, S(f * 3 + o + 2)) ** 8, 0])

def cansado(i, t):
    f = t * TAU; o = i * .9
    coch = pulso(t, .12, .52, .56, .66)          # cabeceia devagar e acorda num susto
    susto = pulso(t, .56, .60, .64, .80)
    k = dict(resp=.012 * S(2 * f + o), inclina=15 + 3.5 * coch - 5 * susto, lado=3 * S(f + o), torce=-3, ombros=-.022 + .018 * susto, cab_baixa=8 + 24 * coch - 10 * susto, cab_lado=7 * (1 if i % 2 else -1) + 2 * S(f),
             cab_gira=3 * S(f + o), frente=.02)
    if i % 2:   # apoia o rosto na mão
        k.update(mao_e=(.235 + .02 * coch, .070, 1.105 - .055 * coch + .02 * susto), polo_e=(.55, .55, -1.0), rmao_e=np.array(Matrix.Rotation(-1.25, 3, "Y")).tolist(), cab_lado=9, dmao_d=(-.03, .05, 0))
    else:       # as duas mãos largadas na mesa
        k.update(dmao_e=(-.02, .02, 0), dmao_d=(-.035, .06, 0))
    return k

def comemora(i, t):
    """Antecipa (encolhe), explode, treme de alegria e volta para o teclado."""
    b = jogando(i, 0.0)
    ant = pulso(t, .0, .10, .12, .22); sobe = mola((t - .13) / .30) * (1 - suave((t - .74) / .24)); treme = S(t * TAU * 5.5) * pulso(t, .28, .36, .66, .78)
    m = lambda a, c, e: tuple(np.array(a) * (1 - e) + np.array(c) * e)
    k = dict(b)
    k.update(inclina=b["inclina"] * (1 - sobe) + 9 * ant - 11 * sobe, sobe=-.012 * ant + .035 * sobe + .012 * abs(treme), cab_baixa=b["cab_baixa"] * (1 - sobe) + 10 * ant - 14 * sobe + 3 * treme, cab_gira=b["cab_gira"] * (1 - sobe) + (12 if i % 2 else -10) * sobe,
             torce=b["torce"] * (1 - sobe) + 5 * treme, ombros=.045 * sobe - .02 * ant, lado=3 * treme)
    e0, d0 = np.array([.36, .15, .785]) + b["dmao_e"], np.array([.36, -.27, .785]) + b["dmao_d"]
    if i in (0, 3): e1, d1 = (.14, .40, 1.56 + .035 * treme), (.20, -.44, 1.52 - .035 * treme)
    elif i == 1: e1, d1 = (.26, .20, 1.00), (.12, -.28, 1.62 + .06 * treme)
    elif i == 2: j = .055 * abs(S(t * TAU * 5)); e1, d1 = (.33, .035 + j, 1.20), (.33, -.035 - j, 1.20)
    else: e1, d1 = (.20, .30, 1.18 + .05 * treme), (.18, -.30, 1.55 - .05 * treme)
    arco = lambda s: np.array([.10 * S(math.pi * min(max(s, 0), 1)), 0, 0])
    k["mao_e"] = tuple(np.array(m(e0, e1, sobe)) + arco(sobe)); k["mao_d"] = tuple(np.array(m(d0, d1, sobe)) + arco(sobe))
    k["dmao_e"] = k["dmao_d"] = (0, 0, -.0)
    g = -1.45 * min(max(sobe, 0), 1.05) * (0.75 if i == 2 else 1)
    R = np.array(Matrix.Rotation(g, 3, "Y")).tolist(); k["rmao_e"] = R if i != 1 else np.array(Matrix.Rotation(-.9 * sobe, 3, "Y")).tolist(); k["rmao_d"] = R
    k["polo_e"], k["polo_d"] = (-.35 + .5 * sobe, .75, -.9 + .5 * sobe), (-.35 + .5 * sobe, -.75, -.9 + .5 * sobe)
    fecha = -.030 * sobe if i != 2 else 0
    k["dedos_e"] = [fecha] * 4; k["dedos_d"] = [fecha] * 4
    return k

def tecnico(P, t):
    f = t * TAU; olha = pulso(t, .22, .34, .66, .80)
    hz = .93
    c = np.array([.33, .02, hz + .17 + .02 * S(f) * .3 - .02 * olha])
    P.posar(dict(resp=.006 * S(f), inclina=3 - 2 * olha, lado=1.6 * S(f + .5), torce=2 * S(f) - 10 * olha, cab_baixa=20 * (1 - olha) - 2 + 1.5 * S(2 * f), cab_gira=-46 * olha + 4 * S(f), sobe=0,
                 mao_e=tuple(c + [-.03, .115, -.015]), mao_d=tuple(c + np.array([.0 - .02 * olha, -.055 + .03 * S(3 * f) * (1 - olha), .035 + .014 * max(0, S(6 * f)) * (1 - olha) - .02 * olha])), polo_e=(-.4, .6, -.9), polo_d=(-.4, -.6, -.9)))
    G = Matrix.Translation(Vector(P.origem)) @ Matrix.Rotation(P.giro, 4, "Z") @ Matrix.Translation(Vector(c)) @ Matrix.Rotation(-.62, 4, "Y")
    P.tablet.matrix_world = G; P.tela_tab.matrix_world = G @ Matrix.Translation((0, 0, .0062))

CLIPES = {"joga": (jogando, 36), "cansa": (cansado, 28), "festa": (comemora, 26)}
