import sys, json; sys.path.insert(0, "/home/claude/sede")
import bpy, math
from bpy_extras.object_utils import world_to_camera_view as proj
from mathutils import Vector
import sala
s = bpy.context.scene; bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
src = open("/home/claude/sede/sala.py").read(); i = src.index('    cd = D.cameras.new("cam")'); j = src.index("    return cena, m")
exec("\n".join(l[4:] for l in src[i:j].split("\n")), {"D": bpy.data, "Vector": Vector, "math": math, "cena": s})
s.render.resolution_x, s.render.resolution_y = 2560, 1440; bpy.context.view_layer.update()
def t(v): q = proj(s, s.camera, Vector(v)); return [round(q.x * 2560, 1), round((1 - q.y) * 1440, 1)]
W = sala.W; d = Vector((-.30, -1.0, -.50)); out = {}
j0 = [(4.10, W, 2.36), (6.10, W, 2.36), (6.10, W, .92), (4.10, W, .92)]
out["janela"] = [t(v) for v in j0]; out["chao_sol"] = [t(Vector(v) + d * ((v[2]) / .50)) for v in j0]
out["piso"] = [t(v) for v in ((0, 0, 0), (0, W, 0), (sala.L, W, 0), (sala.L, 0, 0))]
print(json.dumps(out)); json.dump(out, open("/home/claude/sede/pontos.json", "w"))
