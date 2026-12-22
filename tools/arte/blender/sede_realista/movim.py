"""Capturas de movimento (CMU) → rotações globais por osso, e cinemática do esqueleto MakeHuman em numpy."""
import numpy as np, os
from scipy.spatial.transform import Rotation as Ro, Slerp
D = "/home/claude/real/bvh"; EIX = np.array([[1, 0, 0], [0, 0, -1], [0, 1, 0]], float)   # y para cima → z para cima
class Bvh:
    def __init__(s, nome):
        L = open(f"{D}/{nome}.bvh").read().split("\n"); s.nomes, s.pai, s.off, pil, i, fim = [], [], [], [], 0, False; at = -1
        for i, l in enumerate(L):
            q = l.split()
            if not q: continue
            if q[0] in ("ROOT", "JOINT"): s.nomes.append(q[1]); s.pai.append(pil[-1] if pil else -1); at = len(s.nomes) - 1; fim = False
            elif q[0] == "End": fim = True
            elif q[0] == "{": pil.append(-9 if fim else at)
            elif q[0] == "}": pil.pop(); fim = False
            elif q[0] == "OFFSET" and not fim: s.off.append([float(x) for x in q[1:4]])
            elif q[0] == "MOTION": break
        s.dt = float(L[i + 2].split()[-1]); M = np.array([[float(x) for x in l.split()] for l in L[i + 3:] if l.strip()]); s.fps = 1 / s.dt; s.off = np.array(s.off); n = len(M); s.n = n
        s.G = np.zeros((n, len(s.nomes), 3, 3)); s.P = np.zeros((n, len(s.nomes), 3)); c = 0
        for j, p in enumerate(s.pai):
            if p < 0: s.P[:, j] = M[:, :3]; c = 3
            R = Ro.from_euler("ZYX", M[:, c:c + 3], degrees=True).as_matrix(); c += 3; s.G[:, j] = R if p < 0 else s.G[:, p] @ R
            if p >= 0: s.P[:, j] = s.P[:, p] + np.einsum("nij,j->ni", s.G[:, p], s.off[j])
        s.G = EIX @ s.G @ EIX.T; s.P = s.P @ EIX.T; s.i = {a: k for k, a in enumerate(s.nomes)}; s.offz = s.off @ EIX.T
    def __getitem__(s, k): return s.i[k]
MAPA = {"root": "Hips", "spine05": "LowerBack", "spine03": "Spine", "spine01": "Spine1", "neck01": "Neck", "neck03": "Neck1", "head": "Head"}
for a, b in (("L", "Left"), ("R", "Right")): MAPA.update({f"clavicle.{a}": b + "Shoulder", f"upperarm01.{a}": b + "Arm", f"lowerarm01.{a}": b + "ForeArm", f"wrist.{a}": b + "Hand", f"upperleg01.{a}": b + "UpLeg", f"lowerleg01.{a}": b + "Leg", f"foot.{a}": b + "Foot"})
def un(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def entre(a, b):
    """Menor rotação que leva a direção a na b."""
    a, b = un(np.asarray(a, float)), un(np.asarray(b, float)); c = np.cross(a, b); d = (a * b).sum(-1)[..., None, None]; K = np.zeros(c.shape[:-1] + (3, 3)); K[..., 0, 1], K[..., 0, 2], K[..., 1, 0], K[..., 1, 2], K[..., 2, 0], K[..., 2, 1] = -c[..., 2], c[..., 1], c[..., 2], -c[..., 0], -c[..., 1], c[..., 0]
    return np.eye(3) + K + K @ K / np.maximum(1 + d, 1e-6)
class Esq:
    """Esqueleto em repouso: cabeça e cauda de cada osso (metros, z para cima, rosto para -y)."""
    def __init__(s, rig):
        B = rig.data.bones; s.nomes = [b.name for b in B]; s.i = {n: k for k, n in enumerate(s.nomes)}; s.pai = [s.i[b.parent.name] if b.parent else -1 for b in B]; s.H = np.array([b.head_local[:] for b in B]); s.T = np.array([b.tail_local[:] for b in B]); s.R0 = np.array([np.array(b.matrix_local)[:3, :3] for b in B])
        s.comp = lambda a, b: np.linalg.norm(s.H[s.i[a]] - s.H[s.i[b]]); s.coxa = s.comp("upperleg01.L", "lowerleg01.L"); s.canela = s.comp("lowerleg01.L", "foot.L"); s.braco = s.comp("upperarm01.L", "lowerarm01.L"); s.ante = s.comp("lowerarm01.L", "wrist.L"); s.quadril = s.H[s.i["upperleg01.L"], 2]; s.torn = s.H[s.i["foot.L"], 2]
        s.dedos()
    def dedos(s):
        """Eixo de dobra de cada falange, medido na mão em repouso."""
        s.eixo = {}
        for l in "LR":
            h = s.H; a = lambda n: h[s.i[f"{n}.{l}"]]; palma = un(np.cross(a("finger2-1") - a("wrist"), a("finger5-1") - a("wrist"))) * (1 if l == "L" else -1)   # aponta para as costas da mão
            s.palma = getattr(s, "palma", {}); s.palma[l] = palma
            for f in range(1, 6):
                for k in range(1, 4):
                    n = f"finger{f}-{k}.{l}"; d = un(s.T[s.i[n]] - h[s.i[n]]); s.eixo[n] = un(np.cross(palma if f > 1 else un(palma * .55 + un(a("finger2-1") - a("finger5-1")) * .8), d))
    def retarget(s, b, q=None):
        """Rotações globais (delta em relação ao repouso) dos ossos mapeados, para os quadros q da captura."""
        q = np.arange(b.n) if q is None else np.asarray(q); R = {}
        for n, o in MAPA.items():
            j = b[o]; G = b.G[q, j]; G0 = b.G[0, j]
            if n[:5] in ("upper", "lower", "wrist") or n.startswith("clav"):
                f = {"upperarm01": "ForeArm", "lowerarm01": "Hand", "wrist": None, "upperleg01": "Leg", "lowerleg01": "Foot", "clavicle": "Arm"}[n[:-2]]; lado = "Left" if n[-1] == "L" else "Right"; k = s.i[n]
                if f: db = b.offz[b[lado + f]]; alv = {"upperarm01": "lowerarm01", "lowerarm01": "wrist", "upperleg01": "lowerleg01", "lowerleg01": "foot", "clavicle": "upperarm01"}[n[:-2]] + n[-2:]; dt = s.H[s.i[alv]] - s.H[k]; C = entre(dt, db)
                else: db = b.offz[b[lado + "Hand"]]; dt = s.T[k] - s.H[k]; dt = s.H[k] - s.H[s.i["lowerarm01" + n[-2:]]]; C = entre(dt, db)
                if n.startswith("clav"): C = np.eye(3)
                R[n] = G @ C
            else: R[n] = G @ G0.T
        return R
    def fk(s, R, raiz):
        """R: {osso: (3,3)} globais; osso sem rotação herda a do pai. Devolve rotações e posições globais."""
        n = len(s.nomes); G = np.zeros((n, 3, 3)); P = np.zeros((n, 3))
        for k in range(n):
            p = s.pai[k]; no = s.nomes[k]; G[k] = R[no] if no in R else (G[p] if p >= 0 else np.eye(3))
            if no in s.loc: G[k] = (G[p] if p >= 0 else np.eye(3)) @ s.loc[no]
            P[k] = raiz if p < 0 else P[p] + G[p] @ (s.H[k] - s.H[p])
        return G, P
    loc = {}
    def aplica(s, rig, G, P):
        """Escreve a pose no Blender."""
        from mathutils import Matrix
        pb = rig.pose.bones
        for k, no in enumerate(s.nomes):
            p = s.pai[k]; L = s.R0[k].T @ (G[p].T if p >= 0 else np.eye(3)) @ G[k] @ s.R0[k]; b = pb[no]; b.rotation_mode = "QUATERNION"; b.rotation_quaternion = Matrix(L.tolist()).to_quaternion()
            if p < 0: b.location = (s.R0[k].T @ (P[k] - s.H[k])).tolist()
def ik(a, alvo, l1, l2, polo):
    """Dois ossos: devolve o ponto do meio e o alcançado."""
    d = alvo - a; n = np.linalg.norm(d); m = np.clip(n, abs(l1 - l2) + 1e-4, (l1 + l2) * .9985); u = d / max(n, 1e-9); alvo = a + u * m; c = (l1 ** 2 + m ** 2 - l2 ** 2) / (2 * m); h = np.sqrt(max(l1 ** 2 - c ** 2, 0)); p = polo - a; p = p - u * (p @ u); p = p / max(np.linalg.norm(p), 1e-9); return a + u * c + p * h, alvo
