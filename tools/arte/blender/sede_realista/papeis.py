from cena_mov import *
def lerpv(a, b, w): return np.asarray(a, float) * (1 - w) + np.asarray(b, float) * w
def ang(a, b, w): return a + ((b - a + math.pi) % (2 * math.pi) - math.pi) * w
def jogando(e, t, rumo=0., base=POSTO, s=0.):
    """Sentado jogando: tudo periódico em 4 s, para repetir sem emenda."""
    w = 2 * math.pi / 4; p = sentado(e, .565, .02, abre=.17); br = .010 * math.sin(w * t * 1); inc = .012 * math.sin(w * t + s) ; p["R"]["spine01"] = X(.17 + br + inc) @ Y(.015 * math.sin(w * t + 1)); p["R"]["neck01"] = X(.13 + inc); p["R"]["neck03"] = X(.06); p["R"]["head"] = X(.02 + .02 * math.sin(2 * w * t + s)) @ Z(.05 * math.sin(w * t + 2 + s)) ; return p
def ergue(e, p, mx=math.radians(17), k=.12):
    """Segura a inclinação do tronco: a captura foi feita em banco baixo e dobra demais."""
    d = p["R"]["spine01"] @ [0, 0, 1.]; th = math.atan2(-d[1], d[2])
    if th > mx:
        g = X(-(th - mx) * (1 - k)); g2 = X(-(th - mx) * (1 - k) * .5); R = dict(p["R"])
        for n in R:
            if n.startswith(("spine", "clav", "upperarm", "lowerarm", "wrist")): R[n] = g @ R[n]
        for n, q in (("neck01", .62), ("neck03", .30), ("head", .08)): R[n] = X(-(th - mx) * (1 - k) * q) @ R[n]
        R["root"] = g2 @ R["root"]; R["spine05"] = g2.T @ g2 @ R["spine05"]; return dict(p, R=R)
    return p
class Jogador:
    def __init__(s, e):
        s.e = e; s.a = Ator(e); s.m = Montador(e, .05); s.a.anda(0); cx = POSTO; s.st1 = np.array([.90, 7.03]); s.copa = np.array([4.60, 7.06]); s.copa2 = np.array([4.62, 7.14]); s.rc = -math.radians(52)
        s.senta_r = CAD_J[1]; s.st3 = CAD_J[0] + dirz(s.senta_r) * .37; ini = par(cx + dirz(0) * .43, 0, .12); s.pes = Pes(e, ini); P = s.pes; q = par(cx + dirz(math.pi / 2) * .36, math.pi / 2, .115); P.dur = .34; P.pousa("L", 4.62, *q["L"]); P.pousa("R", 5.02, *q["R"]); s.pe_q = q
        f = par(s.copa, math.radians(88), .10); s.c1 = planeja(P, [s.st1, (.99, 7.38), (1.55, 7.58), (2.6, 7.60), (3.6, 7.42), (4.22, 7.03), s.copa], 6.35, 10.35, f, "R")
        P.dur = .36; g1 = par(s.copa2, math.radians(35), .10); g2 = par(s.copa2, math.radians(-20), .10); g3 = par(s.copa2, s.rc, .125); P.pousa("R", 12.15, *g1["R"]); P.pousa("L", 12.55, *g2["L"]); P.pousa("R", 12.95, *g3["R"]); P.pousa("L", 13.3, *g3["L"])
        fs = par(s.st3, s.senta_r, .11); s.c2 = planeja(P, [s.copa2, (4.90, 6.74), (4.98, 6.25), (4.80, 5.80), (4.42, 5.60), s.st3], 18.2, 20.75, fs, "L"); s.fs = fs
    def corpo_anda(s, c, t, rumo_ini, rumo_fim):
        A = s.a.anda(c["fase"](t)); l = float(c["curso"](t)); p, r = c["f"](min(l, c["comp"])); return A, p, r
    def em(s, t):
        e = s.e; a = s.a; T = t; cad = 0.; prop = {}; olhar = None; maos = {}; ded = {}; fala = 0.
        de_pe = lambda tt=1.0: a.pose("79_41", .25 + .12 * math.sin(tt * .7)); sent = lambda: jogando(e, t)
        kb = {"L": ([1.375, POSTO[1] + .205, .838], [1, -.10, -.12]), "R": ([1.345 + .010 * ruido(t * 2.2, 1), POSTO[1] - .275 + .016 * ruido(t * 2.0, 4), .818], [1, .10, -.10])}
        per = lambda q: 1
        if t < 4.:   # movimento do mouse periódico
            w = 2 * math.pi / 4; kb["R"] = ([1.345 + .010 * math.sin(3 * w * t) + .006 * math.sin(5 * w * t + 1), POSTO[1] - .275 + .018 * math.sin(2 * w * t + .5) + .010 * math.sin(5 * w * t), .818], [1, .10, -.10])
        wm = 1 - sv(3.95, 4.45, t)
        if t < 5.25:   # joga e gira
            p = sent(); g = sv(4.25, 5.2, t); rumo = g * math.pi / 2; cad = rumo; xy = POSTO + dirz(rumo) * .02; prop["cadeira"] = cad
            for l in "LR": maos[l] = (np.array(kb[l][0]) * 1., 1., mao(e, l, kb[l][1], [0, .25 if l == "L" else -.25, 1] if l == "R" else [0, -.9 if 0 else -.55, 1]))
            if wm < 1:
                n = np.array([-math.sin(rumo), math.cos(rumo)])
                for l, sg in (("L", 1), ("R", -1)): co = np.array([*(xy + dirz(rumo) * .33 + n * .15 * sg), .665]); maos[l] = (lerpv(kb[l][0], co, 1 - wm) + np.array([0, 0, .05 * math.sin(math.pi * (1 - wm))]), 1., slerp(maos[l][2], mao(e, l, [*dirz(rumo), -.25], [*(-n * sg), .25]), 1 - wm))
            ded = {"L": dedos(e, "L", "teclado", t if t < 4 else 4, 1, wm), "R": dedos(e, "R", "mouse", t if t < 4 else 4, 3, .35 * wm)}
        elif t < 6.6:   # levanta (captura 113_15)
            rumo = math.pi / 2; prop["cadeira"] = rumo; tm = 4.45 + (t - 5.25) * 1.12; B = ergue(e, a.pose("113_15", tm)); w = sv(5.25, 5.65, t); p = mescla(jogando(e, t), B, w); up = np.clip((B["z"] - .56) / (e.quadril - .60), 0, 1); u = sv(.02, .95, up); xy = lerpv(POSTO + dirz(rumo) * .02, s.st1, u); p["z"] = .565 * (1 - sv(0, 1, up)) + max(B["z"], .565) * sv(0, 1, up); n = np.array([-1., 0]); wk = 1 - sv(5.35, 5.95, t)
            for l, sg in (("L", 1), ("R", -1)): co = np.array([*(POSTO + dirz(rumo) * .35 + n * .15 * sg), .665]); maos[l] = (co, wk, mao(e, l, [*dirz(rumo), -.25], [*(-n * sg), .25]))
            q = sv(6.2, 6.6, t); 
            if q > 0: A, _, _ = s.corpo_anda(s.c1, t, 0, 0); p = mescla(p, A, q)
            ded = {l: dedos(e, l, "solta") for l in "LR"}
        elif t < 10.75:
            A, xy, r = s.corpo_anda(s.c1, t, 0, 0); p = A; q = sv(9.95, 10.6, t); p = mescla(p, de_pe(t), q); rumo = ang(ang(math.pi / 2, r, sv(6.45, 7.0, t)), math.radians(88), sv(9.8, 10.5, t)); prop["cadeira"] = math.pi / 2; ded = {l: dedos(e, l, "solta") for l in "LR"}; olhar = (np.array([*LX_CAF, .95]), .75 * sv(9.3, 10.3, t))
        elif t < 18.2:
            prop["cadeira"] = math.pi / 2; g = sv(11.95, 13.25, t); rumo = ang(math.radians(88), s.rc, g); rumo = math.radians(88) + (s.rc - math.radians(88)) * g; xy = lerpv(s.copa, s.copa2, g) + .010 * np.array([ruido(t * .8, 1), ruido(t * .8, 5)]) * sv(10.75, 11.5, t) * (1 - sv(17.7, 18.2, t))
            C = a.pose("79_41", np.interp(t, [10.75, 12.6, 13.4, 17.6, 18.2], [.25, .6, 1.9, 6.6, 7.6])); p = mescla(de_pe(t), C, sv(12.7, 13.4, t) * (1 - sv(17.6, 18.2, t))); p["R"]["spine03"] = X(.10 * sv(10.75, 11.3, t) * (1 - sv(11.7, 12.3, t))) @ p["R"]["spine03"]; olhar = (np.array([*LX_CAF, .95]), .75 * (1 - sv(11.7, 12.3, t))) if t < 12.3 else (np.array([5.6, 3.4, 1.35 + .1 * ruido(t, 2)]), .55 * sv(12.8, 13.8, t) * (1 - s.gole(t)) * (1 - sv(17.6, 18.2, t)))
            ded = {"L": dedos(e, "L", "solta"), "R": dedos(e, "R", lerpv(CURL["aberta"], CURL["caneca"], sv(11.25, 11.6, t)))}
            if t < 11.0: ded["R"] = dedos(e, "R", lerpv(CURL["solta"], CURL["aberta"], sv(10.75, 11.0, t)))
        elif t < 21.05:
            prop["cadeira"] = math.pi / 2; A, xy, r = s.corpo_anda(s.c2, t, 0, 0); q = 1 - sv(18.2, 18.6, t); q2 = sv(20.35, 20.95, t); p = mescla(mescla(A, de_pe(t), q), de_pe(t), q2); rumo = ang(ang(s.rc, r, sv(18.2, 18.8, t)), s.senta_r, sv(20.15, 20.95, t)); ded = {"L": dedos(e, "L", "solta"), "R": dedos(e, "R", "caneca")}; olhar = (np.array([3.05, 4.9, 1.2]), .5 * sv(19.6, 20.6, t))
        else:
            prop["cadeira"] = math.pi / 2; rumo = s.senta_r + .03 * ruido(t * .6, 3) * sv(23, 24, t); se = CAD_J[0] + dirz(s.senta_r) * .03; tm = 1.50 + (t - 21.05) * 1.02; tm = min(tm, 3.1); B = ergue(e, a.pose("113_15", tm)); dn = np.clip((B["z"] - .56) / (e.quadril - .60), 0, 1); u = sv(.05, .98, 1 - dn); p = mescla(de_pe(t), B, sv(21.05, 21.5, t)); xy = lerpv(s.st3, se, u); zq = .575; p["z"] = zq * sv(0, 1, 1 - dn) + max(p["z"], zq) * (1 - sv(0, 1, 1 - dn))
            K = a.pose("86_15", s.t86(t)); w = sv(22.45, 23.3, t); K["z"] = zq + .006 * ruido(t, 0); bs = sentado(e, zq, .13, abre=.20); K = ergue(e, K, math.radians(4), .1); 
            for n in ("root", "upperleg01.L", "upperleg01.R"): K["R"][n] = bs["R"][n]
            for n, k in (("spine05", .6), ("spine03", .6), ("spine01", .5)): K["R"][n] = slerp(K["R"][n], bs["R"][n], k)
            p = mescla(p, K, w); ded = {"L": dedos(e, "L", lerpv(CURL["solta"], CURL["aberta"], .5 + .5 * ruido(t, 8)), t, 2, .25), "R": dedos(e, "R", lerpv(CURL["caneca"], lerpv(CURL["solta"], CURL["aberta"], .5 + .5 * ruido(t, 5)), sv(23.35, 23.8, t)), t, 6, .25 * sv(24, 25, t))}; olhar = (np.array([2.98, 4.85, 1.20]), .72 * sv(21.9, 22.9, t) * (.88 + .12 * ruido(t * .8, 2))); fala = s.voz(t)
        # mão com a caneca
        cn = CANECA_MESA; n = np.array([-math.sin(rumo), math.cos(rumo)]); u2 = dirz(rumo); caf = np.array([*LX_CAF, .855])
        if 10.75 <= t < 24.4:
            up = np.array([0, 0, 1.]); dv = lerpv(np.array([*u2, .1]), np.array([*n, .1]), .55)
            fora = np.array([.10, -.105, 0])
            if t < 12.0:
                w = sv(10.75, 11.35, t); d = np.array([-.25, 1., -.05]); alvo = caf + [.040 + .06 * (1 - w), -.095 - .05 * (1 - w), .045 + .05 * math.sin(math.pi * w)]; alto = sv(11.6, 12.0, t); al2 = np.array([*(xy + u2 * .31 - n * .10), 1.12]); alvo = lerpv(alvo, al2, alto); d = lerpv(d, dv, alto); maos["R"] = (alvo, w, mao(e, "R", d, up))
            elif t < 21.05: w = 1.; g = s.gole(t); base = np.array([*(xy + u2 * .31 - n * .10), 1.12 + .015 * ruido(t, 1)]); s.boca = g; maos["R"] = (base, 1., mao(e, "R", dv, up)); prop["gole"] = g
            else:
                me = cn + np.array([.0, .0, .045]); dm = np.array([-.62, -.75, -.05]); w = sv(21.4, 22.3, t); av = math.sin(math.pi * np.clip((t - 21.05) / 1.65, 0, 1)); se = np.array([*(xy + u2 * (.31 + .17 * av) - n * (.10 + .10 * av)), 1.0 + .12 * np.clip((p["z"] - .60) / .33, 0, 1) + .02 * av]); q = sv(22.35, 23.15, t); al = lerpv(se, me - mv.un(dm) * .095 + np.array([.03, -.02, .0]), q) + np.array([0, 0, .06 * math.sin(math.pi * q)]); maos["R"] = (al, 1 - sv(23.6, 24.4, t), mao(e, "R", lerpv(dv, dm, q), up))
        pes = {l: s.pes.em(l, t) for l in "LR"}; G, P = s.m.quadro(p, rumo, xy, pes, maos, ded, olhar, fala)
        if prop.get("gole", 0) > 0:   # leva a borda da caneca à boca
            g = prop["gole"]; i = e.i; hd = i["head"]; bo = P[hd] + G[hd] @ (e.boca - e.H[hd]); fr = mv.un(G[hd] @ np.array([0, -1., 0])); ti = math.radians(48) * g ** 2; up = mv.un(np.array([0, 0, 1.]) * math.cos(ti) - fr * math.sin(ti)); d = mv.un(np.cross(up, fr) * -1 * -1 + fr * .25); lado = np.cross(np.array([0, 0, 1.]), fr); d = mv.un(lado * .9 + fr * .35); cc = bo + fr * .040 - up * .050; Rm = mao(e, "R", d, up); al = cc - (pega_rel(e, "R", Rm)); m0 = maos["R"]; maos["R"] = (lerpv(m0[0], al, g), 1., slerp(m0[2], Rm, g)); G, P = s.m.quadro(p, rumo, xy, pes, maos, ded, olhar, fala)
        if 11.5 <= t < 23.45: c, up, d, pal = pega(e, "R", G, P); prop["caneca"] = (c - up * .040, up, d)
        elif t < 11.5: prop["caneca"] = (np.array([*LX_CAF, .855]), np.array([0, 0, 1.]), np.array([0, 1., 0]))
        else: prop["caneca"] = (cn, np.array([0, 0, 1.]), np.array([-.6, -.7, 0]))
        return e.loc, G, P, prop
    def gole(s, t): return sum(sv(a, a + .75, t) * (1 - sv(b - .6, b, t)) for a, b in ((13.5, 15.5), (16.0, 17.6)))
    def t86(s, t): u = (t - 22.4) % 40; return 15. + u
    def voz(s, t): on = 1. if (24.2 < t < 28.2 or 30.6 < t < 32.4) else 0.; return on * .07 * max(0, .45 + .55 * math.sin(t * 17) * math.sin(t * 6.1 + 1))
def pega_rel(e, l, Rm):
    i = e.i; H = e.H; w = i[f"wrist.{l}"]; k = Rm @ (H[i[f"finger3-1.{l}"]] - H[w]); pal = -Rm @ e.palma[l]; return k + pal * .046 + mv.un(k) * .018
class Tecnico:
    def __init__(s, e):
        s.e = e; s.a = Ator(e); s.m = Montador(e, .06); s.a.anda(0); s.p0 = np.array([2.72, 7.00]); s.r0 = math.radians(-72); s.rs = CAD_T[1]; s.st = CAD_T[0] + dirz(s.rs) * .37; s.pes = Pes(e, par(s.p0, s.r0, .125)); f = par(s.st, s.rs, .115); s.c = planeja(s.pes, [s.p0, (2.74, 6.45), (2.66, 5.75), (2.90, 5.22), s.st], 9.4, 12.2, f, "L")
    def em(s, t):
        e = s.e; a = s.a; prop = {}; maos = {}; olhar = None; fala = 0.; de_pe = lambda: a.pose("79_41", .25 + .12 * math.sin(t * .6)); w8 = 2 * math.pi / 4
        if t < 12.75:
            if t < 9.4: xy = s.p0 + .012 * np.array([math.sin(w8 * t), math.cos(w8 * t)]) * (1 - sv(9, 9.4, t)); rumo = s.r0 + .05 * math.sin(w8 * t); p = de_pe()
            else: A = a.anda(s.c["fase"](t)); xy, r = s.c["f"](min(float(s.c["curso"](t)), s.c["comp"])); p = mescla(mescla(A, de_pe(), 1 - sv(9.4, 9.8, t)), de_pe(), sv(11.8, 12.4, t)); rumo = ang(ang(s.r0, r, sv(9.4, 9.9, t)), s.rs, sv(11.5, 12.35, t))
            alv = np.array([1.0, 6.2, 1.15]) if (t % 8) < 4.6 or t > 9 else None; lk = .5 * (sv(1.2, 2, t) * (1 - sv(3.4, 4.2, t)) + sv(5.2, 6, t) * (1 - sv(8.4, 9.2, t))); olhar = (np.array([1.0, 5.4, 1.15]), lk)
            if lk < .05: p["R"]["head"] = X(.22) @ p["R"]["head"]
        else:
            rumo = s.rs + .03 * ruido(t * .5, 7) * sv(15, 16, t); se = CAD_T[0] + dirz(s.rs) * .03; tm = min(1.50 + (t - 12.75) * 1.0, 3.1); B = ergue(e, a.pose("113_15", tm)); dn = np.clip((B["z"] - .56) / (e.quadril - .60), 0, 1); u = sv(.05, .98, 1 - dn); p = mescla(de_pe(), B, sv(12.75, 13.2, t)); xy = lerpv(s.st, se, u); zq = .580; p["z"] = zq * sv(0, 1, 1 - dn) + max(p["z"], zq) * (1 - sv(0, 1, 1 - dn)); K = a.pose("86_15", 20.0 + ((t - 14.2) * .55 if t < 24 else 5.4 + (t - 24) * .86)); K["z"] = zq + .006 * ruido(t, 3); bs = sentado(e, zq, .13, abre=.24); K = ergue(e, K, math.radians(4), .1)
            for n in ("root", "upperleg01.L", "upperleg01.R"): K["R"][n] = bs["R"][n]
            for n, k in (("spine05", .6), ("spine03", .6), ("spine01", .55)): K["R"][n] = slerp(K["R"][n], bs["R"][n], k)
            sos = mescla(bs, K, sv(23.5, 24.5, t)); p = mescla(p, sos, sv(14.1, 15.0, t)); ol = lerpv([3.72, 4.78, .85], [4.18, 5.85, 1.22], sv(18.6, 19.6, t)); olhar = (ol, .78 * sv(13.9, 14.9, t)); fala = .07 * max(0, .45 + .55 * math.sin(t * 16) * math.sin(t * 5.3)) if 28.3 < t < 30.6 or 22.6 < t < 24 else 0.
            if 24 < t < 28.3: p["R"]["head"] = X(.07 * max(0, math.sin((t - 24) * 5.2)) * (1 if (t % 2.4) < 1.2 else .15)) @ p["R"]["head"]
        n = np.array([-math.sin(rumo), math.cos(rumo)]); u2 = dirz(rumo); mesa = np.array([3.74, 4.80, .772]); pes = {l: s.pes.em(l, t) for l in "LR"}
        tb = sv(14.6, 15.5, t); h = .30 if t < 12.75 else .30; c0 = np.array([*(xy + u2 * .32 + n * .02), max(p["z"] + .27, .86) if t > 12.75 else 1.16 + .006 * ruido(t, 2)]); inc = math.radians(52) * (1 - tb); c = lerpv(c0, mesa, tb) + np.array([0, 0, .05 * math.sin(math.pi * tb)]); pl = mv.un(np.array([*(-u2 * math.sin(inc)), math.cos(inc)])); fr = mv.un(np.cross(np.array([*(-n), 0]), pl)); fr = fr if fr @ np.array([*u2, 0]) > 0 else -fr
        if t < 16.4:
            sol = 1 - sv(15.55, 16.4, t); ml = c + np.array([*n, 0]) * .105 - pl * .035 - fr * .075; maos["L"] = (ml, sol, mao(e, "L", mv.un(fr * .75 - np.array([*n, 0]) * .55), mv.un(np.array([*n, 0]) * .6 + pl * .7)))
            toque = .012 * abs(math.sin(t * 5.2)) * (1 if (t % 4) < 2.2 else 0); mr = c - np.array([*n, 0]) * .03 + pl * (.055 + toque) - fr * .15 + np.array([*n, 0]) * .03 * math.sin(2 * w8 * t); wr = (1 - sv(8.6, 9.3, t)) * .97 if t < 12 else sv(14.4, 15.0, t) * (1 - sv(15.55, 16.4, t)); 
            if t > 14.2: mr = c - np.array([*n, 0]) * .125 - pl * .02 - fr * .07 + pl * .04
            maos["R"] = (mr, wr, mao(e, "R", mv.un(fr * .9 + np.array([*n, 0]) * .35 - pl * .30), mv.un(np.array([*n, 0]) * .8 + pl * .55)))
        elif t < 24.5:   # mãos juntas sobre a mesa, ouvindo
            w = sv(16.4, 17.3, t) * (1 - sv(23.6, 24.5, t))
            for l, sg in (("L", 1), ("R", -1)): al = np.array([*(xy + u2 * (.47 + .01 * ruido(t, 4)) + n * .055 * sg), .815]); maos[l] = (al, w, mao(e, l, [*(u2 * .5 - n * .8 * sg), -.05], [*(u2 * .2), 1]))
        ded = {"L": dedos(e, "L", lerpv(CURL["tablet"], CURL["solta"], sv(15.5, 16.2, t)), t, 1, .15 * sv(16, 17, t)), "R": dedos(e, "R", lerpv([8, 8, 34, 48, 50], CURL["solta"], sv(8.6, 9.3, t) if t < 12 else 1.), t, 4, .15 * sv(16, 17, t))}
        G, P = s.m.quadro(p, rumo, xy, pes, maos, ded, olhar, fala); prop["tablet"] = (c, pl, fr); return e.loc, G, P, prop
