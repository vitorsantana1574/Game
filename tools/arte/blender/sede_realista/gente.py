"""Corpo humano realista a partir do MakeHuman (CC0): malha, alvos de forma e esqueleto."""
import sys, os, gzip, glob, json, numpy as np
ALVOS = "/tmp/mpfb/src/mpfb/data/targets"
def liga():
    import bpy
    if 'bl_ext.user_default.mpfb' not in bpy.context.preferences.addons: bpy.ops.preferences.addon_enable(module='bl_ext.user_default.mpfb')
    import logging
    from bl_ext.user_default.mpfb.services.humanservice import HumanService as H
    from bl_ext.user_default.mpfb.services.targetservice import TargetService as T
    return H, T
def alvo(rel, n=19158):
    d = np.zeros((n, 3), np.float32)
    for l in gzip.open(f"{ALVOS}/{rel}.target.gz", "rt"):
        q = l.split()
        if len(q) == 4 and q[0][0] != "#": d[int(q[0])] = [float(q[1]), -float(q[3]), float(q[2])]
    return d * .1
def pares(pastas=("head", "cheek", "chin", "nose", "eyes", "mouth", "forehead", "ears", "eyebrows", "neck")):
    """Alvos do rosto com o lado esquerdo e o direito amarrados."""
    R = {}
    for p in pastas:
        for f in sorted(glob.glob(f"{ALVOS}/{p}/*.target.gz")):
            n = os.path.basename(f)[:-10]
            if n.startswith("r-"): continue
            q = [f"{p}/{n}"] + ([f"{p}/r-{n[2:]}"] if n.startswith("l-") else [])
            if all(os.path.exists(f"{ALVOS}/{x}.target.gz") for x in q): R[f"{p}/{n}"] = q
    return R
def cria(genero, idade=.5, musculo=.5, peso=.5, altura=.5, prop=.6, raca=(0, 1, 0), peito=.5):
    import bpy
    H, T = liga()
    d = dict(gender=genero, age=idade, muscle=musculo, weight=peso, proportions=prop, height=altura, cupsize=peito, firmness=.6, race=dict(asian=raca[0], caucasian=raca[1], african=raca[2]))
    b = H.create_human(macro_detail_dict=d, feet_on_ground=True, scale=.1, detailed_helpers=True); T.bake_targets(b); return b
def verts(o):
    v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", v); return v.reshape(-1, 3)
def grupo(o, nome):
    i = o.vertex_groups[nome].index; return np.array([v.index for v in o.data.vertices if any(g.group == i and g.weight > .1 for g in v.groups)])
