"""Renderiza as duas armações ortográficas com fundo transparente."""
import math
import sys
from pathlib import Path

import bpy

destino = Path(sys.argv[sys.argv.index("--") + 1])
destino.mkdir(parents=True, exist_ok=True)


def principled(name, color, metallic, roughness):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (*color, 1)
    shader.inputs['Metallic'].default_value = metallic
    shader.inputs['Roughness'].default_value = roughness
    return material


def line(name, points, size, material, cyclic=False):
    curve = bpy.data.curves.new(name, 'CURVE')
    curve.dimensions = '3D'
    curve.bevel_depth = size
    curve.bevel_resolution = 4
    spline = curve.splines.new('POLY')
    spline.points.add(len(points) - 1)
    for p, xyz in zip(spline.points, points):
        p.co = (*xyz, 1.0)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, curve)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def light(name, point, energy, size, rgb):
    from mathutils import Vector
    data = bpy.data.lights.new(name, 'AREA')
    data.energy = energy
    data.size = size
    data.color = rgb
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    obj.location = point
    obj.rotation_euler = (-Vector(point)).to_track_quat('-Z', 'Y').to_euler()


def draw(style):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    frame = principled('Armação', (0.20, 0.14, 0.09) if style == 'redondo' else (0.055, 0.067, 0.075), 0.7 if style == 'redondo' else 0.12, 0.32)
    hinge = principled('Dobradiça', (0.32, 0.28, 0.20), 0.75, 0.34)
    power = 1 if style == 'redondo' else 0.43
    half_width = 0.428 if style == 'redondo' else 0.452
    half_height = 0.316 if style == 'redondo' else 0.263
    thickness = 0.024 if style == 'redondo' else 0.035
    for sign in (-1, 1):
        pts = []
        for i in range(144):
            t = math.tau * i / 144
            c, s = math.cos(t), math.sin(t)
            x = sign * (0.576 + half_width * math.copysign(abs(c) ** power, c))
            y = half_height * math.copysign(abs(s) ** power, s) + 0.024 * c
            pts.append((x, y, -0.115 * abs(x) ** 2))
        line('Aro', pts, thickness, frame, True)
        line('Haste', [(sign * 0.99, 0.115, -0.085), (sign * 1.12, 0.125, -0.17), (sign * 1.21, 0.092, -0.88)], thickness * 0.85, frame)
        line('Pino', [(sign * 0.972, 0.115, -0.055), (sign * 1.015, 0.115, -0.064)], thickness * 0.42, hinge)
    line('Ponte', [(i/160, 0.08 + 0.07 * (1 - (i/26)**2), 0.02) for i in range(-26, 27)], thickness * 0.74, frame)
    light('Frontal', (-2, 1, 4), 175, 3.0, (1, .87, .74))
    light('Contorno frio', (2, 1.25, 2), 130, 2.4, (.67, .91, 1))
    bpy.ops.object.camera_add(location=(0, 0, 5))
    camera = bpy.context.object
    camera.rotation_euler = (0, 0, 0)
    camera.data.type = 'ORTHO'
    camera.data.ortho_scale = 2.55
    scene.camera = camera
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 96
    scene.cycles.use_denoising = False
    scene.render.threads_mode = 'FIXED'
    scene.render.threads = 3
    scene.render.resolution_x = 360
    scene.render.resolution_y = 132
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.filepath = str(destino / f'oculos_{style}.png')
    bpy.ops.render.render(write_still=True)


for option in ('redondo', 'retangular'):
    draw(option)
