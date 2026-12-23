"""Guarda a pose de repouso (corpo e roupas) de cada pessoa, para prender o pano na parte certa do corpo."""
import bpy, json, numpy as np, pessoa, gente, os
for i in sorted(set(json.load(open("quem.json")).values())):
    if os.path.exists(f"cache/repouso_{i}.npz"): continue
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    pessoa.Gente.cabelo = lambda s: None; g = pessoa.Gente(i); np.savez(f"cache/repouso_{i}.npz", corpo=g.Vc, calca=gente.verts(g.calca), camisa=gente.verts(g.camisa), e_calca=[list(e.vertices) for e in g.calca.data.edges], e_camisa=[list(e.vertices) for e in g.camisa.data.edges], virilha=g.J["l-upper-leg"][2] - .06, ombro=g.J["l-shoulder"], cotovelo=g.J["l-elbow"], pulso=g.J["l-wrist"] if "l-wrist" in g.J else g.J["l-hand"], dedo=g.J["l-finger-3-1"]); print("repouso", i, len(g.Vc), flush=True)
