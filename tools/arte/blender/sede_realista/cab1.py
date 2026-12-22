import bpy, numpy as np, gente, mathutils
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
for nome, g in (("m", 1.0), ("f", 0.0)):
    b = gente.cria(g, .5, .5, .5, .5, .6, (0.2, .6, .2)); b.name = nome
    V = gente.verts(b); F = np.array([list(p.vertices) for p in b.data.polygons if len(p.vertices) == 4]); gr = {k: gente.grupo(b, k) for k in ("body", "helper-l-eye", "helper-r-eye", "helper-tights", "helper-hair", "helper-l-eyelashes-1", "helper-l-eyelashes-2", "helper-r-eyelashes-1", "helper-r-eyelashes-2")}
    np.savez(f"base_{nome}.npz", V=V, F=F, **{k.replace("-", "_"): v for k, v in gr.items()})
    print(nome, V.shape, F.shape, {k: len(v) for k, v in gr.items()}, "olho", V[gr["helper-l-eye"]].mean(0), V[gr["body"]].max(0))
    # cabeça com olhos, câmera de retrato
    sk = bpy.data.materials.new("p"); sk.use_nodes = True; sk.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.62, .40, .30, 1); sk.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .5
    b.modifiers.clear(); vivo = set(gr["body"]) | set(gr["helper-l-eye"]) | set(gr["helper-r-eye"])
    import bmesh; bm = bmesh.new(); bm.from_mesh(b.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in vivo or V[v.index, 2] < 1.2], context="VERTS"); bm.to_mesh(b.data); bm.free()
    b.data.materials.clear(); b.data.materials.append(sk); b.data.shade_smooth()
    b.modifiers.new("s", "SUBSURF").render_levels = 1
    E = [V[gr[f"helper-{l}-eye"]].mean(0) for l in "lr"]; ex = []
    for e in E:
        for r, dy, c in ((.0062, -.0085, (.05, .025, .012)), (.0030, -.0118, (0, 0, 0))):
            bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=e + [0, dy, 0]); o = bpy.context.object; m = bpy.data.materials.new("i"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1); o.data.materials.append(m); ex.append(o)
    c = np.mean(E, 0); cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); cam.location = (0, c[1] - 1.8, c[2] - .015); cam.rotation_euler = (np.pi / 2, 0, 0); cam.data.lens = 36 / .42 * 1.8; s = bpy.context.scene; s.camera = cam
    ls = []
    for loc, e in (((.6, c[1] - 1.5, c[2] + .7), 14), ((-.7, c[1] - 1.4, c[2] + .3), 9)):
        l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy = e; l.data.size = .8; l.location = loc; l.rotation_euler = (mathutils.Vector(c) - l.location).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(l); ls.append(l)
    s.world = s.world or bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (.25, .25, .25, 1)
    s.render.engine = "CYCLES"; s.cycles.samples = 24; s.cycles.use_denoising = True; s.render.resolution_x = s.render.resolution_y = 1000; s.view_settings.view_transform = "Standard"; s.render.filepath = f"/home/claude/real/cab_{nome}.png"; bpy.ops.render.render(write_still=True)
    np.save(f"cam_{nome}.npy", np.array([*cam.location, .42 / 1.8]))
    for o in [b, cam, *ls, *ex]: bpy.data.objects.remove(o)
