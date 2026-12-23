"""Onde a sala muda com a cor do clube (parede, friso, bandeira, pufe)."""
import sys, os, shutil, numpy as np, cv2
import cenario as c, bpy
sys.path.insert(0, "/home/claude/sede"); import render, OpenEXR
cena, m, viv, ob = c.monta([]); [setattr(o, "hide_render", True) for L in ob.values() for o in L]; S = "/tmp/exc"; shutil.rmtree(S, ignore_errors=True); os.makedirs(S); render.preparar(cena, 4096, 2304, 12, S); cena.cycles.max_bounces = 0; cena.view_layers[0].cycles.denoising_store_passes = False; ng = cena.compositing_node_group
for n in list(ng.nodes):
    if n.bl_idname == "CompositorNodeDenoise" or (n.bl_idname == "CompositorNodeOutputFile" and not n.file_name.startswith("alfa")): ng.nodes.remove(n)
e = bpy.data.materials.new("cheio"); e.use_nodes = True; nt = e.node_tree; nt.nodes.clear(); o = nt.nodes.new("ShaderNodeOutputMaterial"); q = nt.nodes.new("ShaderNodeEmission"); nt.links.new(q.outputs[0], o.inputs[0]); k = 0
for o in cena.objects:
    if o.type not in ("MESH", "CURVE") or not o.active_material: continue
    nm = o.active_material.name.split(".")[0]
    if nm.startswith(("vidro", "cristal")): o.hide_render = True
    elif nm in ("parede", "friso", "bandeira", "puff"): o.data.materials.clear(); o.data.materials.append(e); k += 1
    else: o.is_holdout = True
bpy.ops.render.render(); a = OpenEXR.File(f"{S}/alfa_a.exr").channels()["RGB"].pixels.astype(np.float32)[..., 0]; cv2.imwrite("quadros/clube.png", (np.clip(a, 0, 1) * 255).astype(np.uint8)); print("FIM", k, a.mean())
