"""Grava a matriz da câmera (3 x 4, em pixels de 4096 x 2304) para projetar as malhas sem abrir o Blender."""
import numpy as np, cenario as c
from bpy_extras.object_utils import world_to_camera_view as w2c
from mathutils import Vector
cena, *_ = c.monta([]); r = np.random.default_rng(1); P = r.uniform([-4, -4, 0], [4, 4, 2.5], (60, 3)); u = np.array([w2c(cena, cena.camera, Vector(p.tolist()))[:2] for p in P]); X, Y = u[:, 0] * 4096, (1 - u[:, 1]) * 2304; A = []
for p, x, y in zip(P, X, Y): h = [*p, 1]; A += [[*h, 0, 0, 0, 0, *[-x * q for q in h]], [0, 0, 0, 0, *h, *[-y * q for q in h]]]
M = np.linalg.svd(np.array(A))[2][-1].reshape(3, 4); q = np.c_[P, np.ones(60)] @ M.T; print("erro", np.abs(q[:, :2] / q[:, 2:] - np.c_[X, Y]).max()); np.save("cache/proj.npy", M)
