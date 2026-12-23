"""Depois da conversa: levanta da mesa, caminha de volta, vira na frente da cadeira, senta e gira para o computador."""
from papeis import *
FIM_ANDA = 6.95; SENTA = 8.35; DUR_V = 10.65
class Volta:
    def __init__(s, e):
        s.e = e; s.J = Jogador(e); s.a = s.J.a; s.m = s.J.m; J = s.J; s.r = CAD_J[1]; s.st3 = J.st3; ini = par(s.st3, s.r, .11); s.pes = P = Pes(e, ini); s.fim = np.array([1.02, 7.30]); rf = math.radians(200); s.rf = rf
        s.c = planeja(P, [s.st3, (4.42, 5.60), (4.80, 5.82), (4.97, 6.28), (4.62, 6.86), (3.9, 7.30), (2.9, 7.56), (1.9, 7.58), s.fim], 1.35, FIM_ANDA, par(s.fim, rf, .10), "R")
        # vira no lugar até dar as costas para a cadeira
        P.dur = .32; m = lambda k: lerpv(s.fim, J.st1, k); r = lambda k: rf + (math.pi / 2 - rf) * k; q1, q2, q3 = par(m(.4), r(.45), .10), par(m(.75), r(.85), .11), J.pe_q
        P.pousa("R", 7.38, *q1["R"]); P.pousa("L", 7.68, *q2["L"]); P.pousa("R", 7.98, *q3["R"]); P.pousa("L", 8.28, *q3["L"])
    def em(s, t):
        e = s.e; a = s.a; J = s.J
        if t >= SENTA: L, G, P, pr = J.em(max(6.30 - (t - SENTA), 4.0)); pr["caneca"] = (CANECA_MESA + [0, 0, 0], np.array([0, 0, 1.]), np.array([-.6, -.7, 0])); return L, G, P, pr
        de_pe = lambda: a.pose("79_41", .25 + .12 * math.sin(t * .7)); prop = {"cadeira": math.pi / 2, "caneca": (CANECA_MESA + [0, 0, 0], np.array([0, 0, 1.]), np.array([-.6, -.7, 0]))}; maos = {}; olhar = None; ded = {l: dedos(e, l, "solta") for l in "LR"}
        if t < 1.40:
            rumo = s.r; se = CAD_J[0] + dirz(rumo) * .03; B = ergue(e, a.pose("113_15", 4.45 + t * 1.12)); w = sv(0, .4, t); sen = sentado(e, .580, .10, abre=.22); p = mescla(sen, B, w); up = np.clip((B["z"] - .56) / (e.quadril - .60), 0, 1); xy = lerpv(se, s.st3, sv(.02, .95, up)); p["z"] = .580 * (1 - sv(0, 1, up)) + max(B["z"], .580) * sv(0, 1, up); n = np.array([-math.sin(rumo), math.cos(rumo)]); wk = 1 - sv(.15, .75, t)
            for l, sg in (("L", 1), ("R", -1)): co = np.array([*(se + dirz(rumo) * .35 + n * .15 * sg), .680]); maos[l] = (co, wk, mao(e, l, [*dirz(rumo), -.25], [*(-n * sg), .25]))
            q = sv(1.0, 1.40, t); olhar = (np.array([2.98, 4.85, 1.45]), .6 * (1 - sv(.5, 1.2, t)))
            if q > 0: p = mescla(p, a.anda(s.c["fase"](t)), q)
        elif t < FIM_ANDA + .15:
            A = a.anda(s.c["fase"](t)); xy, r = s.c["f"](min(float(s.c["curso"](t)), s.c["comp"])); p = mescla(A, de_pe(), sv(FIM_ANDA - .45, FIM_ANDA + .05, t)); rumo = ang(ang(s.r, r, sv(1.40, 2.1, t)), s.rf, sv(FIM_ANDA - .7, FIM_ANDA, t)); olhar = (np.array([1.35, 6.62, 1.15]), .5 * sv(4.6, 5.6, t))
        else:
            g = sv(FIM_ANDA + .15, 8.22, t); rumo = s.rf + (math.pi / 2 - s.rf) * g; xy = lerpv(s.fim, J.st1, sv(FIM_ANDA + .1, 8.2, t)); p = de_pe(); olhar = (np.array([1.35, 6.62, 1.0]), .5 * (1 - sv(7.2, 7.8, t)))
        pes = {l: s.pes.em(l, t) for l in "LR"}; G, P = s.m.quadro(p, rumo, xy, pes, maos, ded, olhar, 0.); return e.loc, G, P, prop
