"""Retratos dos seis personagens (fundo transparente) para a ficha."""
import bpy, sys, numpy as np, math, pessoa
from mathutils import Vector
s = bpy.context.scene
for ident in (sys.argv[1:] or ["alpha", "bento", "lume", "peds", "caju", "tec"]):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    p = pessoa.Gente(ident); c = p.cab_c; pb = p.rig.pose.bones
    for l, g in (("L", 1), ("R", -1)): b = pb["upperarm01." + l]; b.rotation_mode = "XYZ"
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); s.camera = cam; al = Vector((0, c[1] - .02, c[2] - .075)); cam.location = al + Vector((-.62, -1.75, .10)); cam.rotation_euler = (al - cam.location).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 36 / .60 * (al - cam.location).length
    for loc, e, t, k in (((-1.1, -1.5, 2.6), 34, .9, (1, .93, .86)), ((1.4, -1.0, 1.9), 14, 1.2, (.8, .95, 1)), ((.8, 1.2, 2.3), 60, .7, (.72, 1, .90)), ((-1.2, .9, 2.0), 30, .6, (.8, .95, 1))): l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy = e; l.data.size = t; l.data.color = k; l.location = Vector(loc) + Vector((0, c[1], c[2] - 1.6)); l.rotation_euler = (Vector(c) - l.location).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(l)
    s.world = s.world or bpy.data.worlds.new("w"); s.world.use_nodes = True; s.world.node_tree.nodes["Background"].inputs[0].default_value = (.05, .07, .07, 1)
    s.render.engine = "CYCLES"; s.cycles.samples = int(__import__("os").environ.get("AM", 72)); s.cycles.use_denoising = True; s.render.film_transparent = True; s.render.resolution_x = s.render.resolution_y = 600; s.render.image_settings.color_mode = "RGBA"; s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Medium High Contrast"; s.render.filepath = f"/home/claude/real/busto_{ident}.png"; bpy.ops.render.render(write_still=True); print("busto", ident, flush=True)
