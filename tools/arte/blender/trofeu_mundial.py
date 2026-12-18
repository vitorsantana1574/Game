"""Troféu do Mundial ("Prisma Mundial") modelado e renderizado no Blender 5 (bpy).
Uso: python3 trofeu_mundial.py <saida.png> [largura] [altura] [amostras] [angulo_graus]
Prisma de cristal iridescente com dispersão, braços de ouro, anel com seis gemas (as seis regiões)
e base de obsidiana. Fundo transparente para compor sobre a interface."""
import bpy, bmesh, math, sys
from mathutils import Vector, Matrix

saida = sys.argv[1] if len(sys.argv) > 1 else "/tmp/trofeu.png"
L = int(sys.argv[2]) if len(sys.argv) > 2 else 900
A = int(sys.argv[3]) if len(sys.argv) > 3 else 1200
AMOSTRAS = int(sys.argv[4]) if len(sys.argv) > 4 else 128
ANGULO = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene

# --- Materiais -------------------------------------------------------------------------------
def principled(nome, **k):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    for chave, valor in k.items():
        if chave in b.inputs:
            b.inputs[chave].default_value = valor
    return m

ouro = principled("Ouro", **{"Base Color": (1.0, 0.72, 0.32, 1), "Metallic": 1.0, "Roughness": 0.18})
platina = principled("Platina", **{"Base Color": (0.86, 0.88, 0.95, 1), "Metallic": 1.0, "Roughness": 0.12})
obsidiana = principled("Obsidiana", **{"Base Color": (0.012, 0.01, 0.025, 1), "Metallic": 0.2, "Roughness": 0.08,
                                        "Coat Weight": 1.0, "Coat Roughness": 0.03})
cristal = principled("Cristal", **{"Base Color": (0.93, 0.92, 1.0, 1), "Roughness": 0.0, "IOR": 1.62,
                                    "Transmission Weight": 1.0, "Thin Film Thickness": 360.0, "Thin Film IOR": 1.7,
                                    "Dispersion": 1.0})
nucleo = bpy.data.materials.new("Nucleo")
nucleo.use_nodes = True
nt = nucleo.node_tree
nt.nodes.clear()
em = nt.nodes.new("ShaderNodeEmission")
em.inputs["Color"].default_value = (0.62, 0.40, 1.0, 1)
em.inputs["Strength"].default_value = 8.0
out = nt.nodes.new("ShaderNodeOutputMaterial")
nt.links.new(em.outputs[0], out.inputs[0])
linha = bpy.data.materials.new("LinhaCiano")
linha.use_nodes = True
ln = linha.node_tree
ln.nodes.clear()
e2 = ln.nodes.new("ShaderNodeEmission")
e2.inputs["Color"].default_value = (0.25, 0.85, 1.0, 1)
e2.inputs["Strength"].default_value = 6.0
o2 = ln.nodes.new("ShaderNodeOutputMaterial")
ln.links.new(e2.outputs[0], o2.inputs[0])

CORES_REGIOES = [(0.98, 0.78, 0.30), (0.18, 0.64, 0.48), (0.56, 0.72, 0.85), (0.64, 0.14, 0.17), (0.25, 0.71, 0.69), (1.0, 0.50, 0.42)]
gemas = []
for i, c in enumerate(CORES_REGIOES):
    gemas.append(principled("Gema%d" % i, **{"Base Color": (c[0], c[1], c[2], 1), "Roughness": 0.02, "IOR": 1.76,
                                              "Transmission Weight": 0.85, "Emission Color": (c[0], c[1], c[2], 1),
                                              "Emission Strength": 1.6}))

def objeto(nome, malha, material, pai=None):
    obj = bpy.data.objects.new(nome, malha)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(material)
    if pai:
        obj.parent = pai
    return obj

raiz = bpy.data.objects.new("Trofeu", None)
bpy.context.collection.objects.link(raiz)

def suavizar(obj, angulo=30):
    for p in obj.data.polygons:
        p.use_smooth = True
    mod = obj.modifiers.new("chanfro", "BEVEL")
    mod.width = 0.016
    mod.segments = 6
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(angulo)
    obj.modifiers.new("normais", "WEIGHTED_NORMAL")

# --- Base: dois degraus octogonais de obsidiana com filetes de ouro e uma linha de luz ---------
def prisma_oct(raio, altura, z, nome, material, lados=8, raio_topo=None):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=lados, radius1=raio,
                          radius2=raio_topo if raio_topo else raio, depth=altura)
    bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(math.pi / lados, 3, "Z"))
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, z + altura / 2))
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    obj = objeto(nome, me, material, raiz)
    suavizar(obj)
    return obj

prisma_oct(1.05, 0.26, 0.0, "Base1", obsidiana, raio_topo=0.98)
prisma_oct(1.0, 0.035, 0.26, "Filete1", ouro)
prisma_oct(0.82, 0.30, 0.295, "Base2", obsidiana, raio_topo=0.74)
prisma_oct(0.76, 0.03, 0.595, "Filete2", ouro)
prisma_oct(1.062, 0.014, 0.075, "LinhaLuz", linha, raio_topo=1.062)  # filete de luz ciano na base
prisma_oct(0.42, 0.10, 0.625, "Pedestal", platina, raio_topo=0.30)

# --- Braços: três lâminas de ouro que sobem torcendo e abraçam o cristal ------------------------
def lamina(fase, torcao):
    bm = bmesh.new()
    passos = 72
    anel_ant = None
    for s in range(passos + 1):
        t = s / passos
        z = 0.70 + t * 1.62
        r = 0.27 + 0.50 * math.sin(math.pi * 0.62 * t) + 0.08 * t
        ang = fase + t * torcao
        largura = 0.22 * (1.0 - 0.7 * t) + 0.025
        espessura = 0.035 * (1.0 - 0.5 * t) + 0.008
        centro = Vector((r * math.cos(ang), r * math.sin(ang), z))
        radial = Vector((math.cos(ang), math.sin(ang), 0))
        tang = Vector((-math.sin(ang), math.cos(ang), 0))
        pts = [centro + tang * largura / 2 + radial * espessura / 2, centro - tang * largura / 2 + radial * espessura / 2,
               centro - tang * largura / 2 - radial * espessura / 2, centro + tang * largura / 2 - radial * espessura / 2]
        anel = [bm.verts.new(p) for p in pts]
        if anel_ant:
            for k in range(4):
                bm.faces.new((anel_ant[k], anel_ant[(k + 1) % 4], anel[(k + 1) % 4], anel[k]))
        else:
            bm.faces.new(anel[::-1])
        anel_ant = anel
    bm.faces.new(anel_ant)
    me = bpy.data.meshes.new("Lamina")
    bm.to_mesh(me)
    bm.free()
    obj = objeto("Lamina", me, ouro, raiz)
    sub = obj.modifiers.new("sub", "SUBSURF")
    sub.levels = 3
    sub.render_levels = 3
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj

# Duas lâminas laterais em espelho e uma atrás: nada cruza a frente do cristal (a câmera olha de -Y).
for fase, torcao in ((-14.0, 0.55), (194.0, -0.55), (90.0, 0.0)):
    lamina(math.radians(fase), torcao)

# --- Cristal: bipirâmide hexagonal alongada, com núcleo de luz --------------------------------
def bipiramide(raio, alt_meio, alt_ponta_cima, alt_ponta_baixo, z_centro, nome, material, lados=6):
    bm = bmesh.new()
    topo = bm.verts.new((0, 0, z_centro + alt_meio / 2 + alt_ponta_cima))
    fundo = bm.verts.new((0, 0, z_centro - alt_meio / 2 - alt_ponta_baixo))
    cima, baixo = [], []
    for i in range(lados):
        a = 2 * math.pi * i / lados
        cima.append(bm.verts.new((raio * math.cos(a), raio * math.sin(a), z_centro + alt_meio / 2)))
        baixo.append(bm.verts.new((raio * 0.92 * math.cos(a + math.pi / lados), raio * 0.92 * math.sin(a + math.pi / lados), z_centro - alt_meio / 2)))
    for i in range(lados):
        j = (i + 1) % lados
        bm.faces.new((cima[i], cima[j], topo))
        bm.faces.new((baixo[j], baixo[i], fundo))
        bm.faces.new((cima[i], baixo[i], cima[j]))
        bm.faces.new((cima[j], baixo[i], baixo[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    return objeto(nome, me, material, raiz)

c = bipiramide(0.46, 0.62, 0.78, 0.55, 2.35, "Cristal", cristal)
ch = c.modifiers.new("chanfro", "BEVEL")
ch.width = 0.008
ch.segments = 4
bipiramide(0.15, 0.25, 0.30, 0.22, 2.35, "Nucleo", nucleo)

# --- Anel orbital de ouro com seis gemas (as seis regiões) ------------------------------------
bpy.ops.mesh.primitive_torus_add(major_radius=0.86, minor_radius=0.028, major_segments=256, minor_segments=32,
                                 location=(0, 0, 2.35), rotation=(math.radians(72), 0, math.radians(18)))
anel = bpy.context.active_object
anel.data.materials.append(ouro)
anel.parent = raiz
for p in anel.data.polygons:
    p.use_smooth = True
giro = Matrix.Rotation(math.radians(18), 4, "Z") @ Matrix.Rotation(math.radians(72), 4, "X")
for i, mat in enumerate(gemas):
    a = 2 * math.pi * i / 6 + 0.3
    pos = giro @ Vector((0.86 * math.cos(a), 0.86 * math.sin(a), 0)) + Vector((0, 0, 2.35))
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.088, location=pos)
    gema = bpy.context.active_object
    gema.data.materials.append(mat)
    gema.parent = raiz
    bpy.ops.mesh.primitive_torus_add(major_radius=0.092, minor_radius=0.016, major_segments=64, minor_segments=16, location=pos,
                                     rotation=(math.radians(72), 0, math.radians(18) + a))
    engaste = bpy.context.active_object
    engaste.data.materials.append(ouro)
    for p in engaste.data.polygons:
        p.use_smooth = True
    engaste.parent = raiz


raiz.rotation_euler[2] = math.radians(ANGULO)

# --- Luz, mundo e câmera ----------------------------------------------------------------------
mundo = bpy.data.worlds.new("Mundo")
cena.world = mundo
mundo.use_nodes = True
wn = mundo.node_tree
fundo = wn.nodes["Background"]
coord = wn.nodes.new("ShaderNodeTexCoord")
sep = wn.nodes.new("ShaderNodeSeparateXYZ")
rampa = wn.nodes.new("ShaderNodeValToRGB")
rampa.color_ramp.elements[0].color = (0.01, 0.008, 0.03, 1)
rampa.color_ramp.elements[1].position = 0.9
rampa.color_ramp.elements[1].color = (0.35, 0.30, 0.55, 1)
wn.links.new(coord.outputs["Generated"], sep.inputs[0])
wn.links.new(sep.outputs["Z"], rampa.inputs[0])
wn.links.new(rampa.outputs[0], fundo.inputs["Color"])
fundo.inputs["Strength"].default_value = 0.8

def luz(nome, tipo, local, energia, cor, tamanho=1.0, mirar=(0, 0, 2.0)):
    dado = bpy.data.lights.new(nome, tipo)
    dado.energy = energia
    dado.color = cor
    if tipo == "AREA":
        dado.size = tamanho
    obj = bpy.data.objects.new(nome, dado)
    bpy.context.collection.objects.link(obj)
    obj.location = local
    direcao = Vector(mirar) - Vector(local)
    obj.rotation_euler = direcao.to_track_quat("-Z", "Y").to_euler()
    return obj

luz("Chave", "AREA", (3.5, -4.0, 5.0), 900, (1.0, 0.86, 0.68), 2.5)
luz("RecorteVioleta", "AREA", (-3.8, 2.5, 3.5), 900, (0.62, 0.40, 1.0), 2.0)
luz("RecorteCiano", "AREA", (3.6, 3.0, 2.2), 750, (0.30, 0.85, 1.0), 2.0)
luz("Pontual", "POINT", (1.2, -2.0, 3.2), 120, (1.0, 0.95, 0.9))
luz("Preenchimento", "AREA", (-2.5, -5.0, 1.5), 180, (0.85, 0.85, 1.0), 4.0)
luz("Topo", "AREA", (0, 0, 7.0), 300, (1.0, 1.0, 1.0), 3.0, mirar=(0, 0, 0))

# Painéis de luz fora do quadro: reflexos longos no cristal e no ouro.
for i, (x, y) in enumerate([(-2.2, -2.5), (2.4, -2.2)]):
    bpy.ops.mesh.primitive_plane_add(size=1, location=(x, y, 2.6))
    p = bpy.context.active_object
    p.scale = (0.25, 2.2, 1)
    p.rotation_euler = (math.radians(90), 0, math.atan2(y, x) + math.pi / 2)
    m = bpy.data.materials.new("Painel%d" % i)
    m.use_nodes = True
    m.node_tree.nodes.clear()
    e = m.node_tree.nodes.new("ShaderNodeEmission")
    e.inputs["Strength"].default_value = 12.0
    o = m.node_tree.nodes.new("ShaderNodeOutputMaterial")
    m.node_tree.links.new(e.outputs[0], o.inputs[0])
    p.data.materials.append(m)
    p.visible_camera = False

cam_dado = bpy.data.cameras.new("Camera")
cam_dado.lens = 70
cam = bpy.data.objects.new("Camera", cam_dado)
bpy.context.collection.objects.link(cam)
cam.location = (0, -10.4, 1.25)
cam.rotation_euler = (Vector((0, 0, 1.92)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cena.camera = cam

cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = AMOSTRAS
cena.cycles.use_denoising = True
cena.cycles.max_bounces = 12
cena.cycles.transmission_bounces = 12
cena.cycles.glossy_bounces = 8
cena.cycles.caustics_reflective = False
cena.cycles.caustics_refractive = False
cena.render.film_transparent = True
cena.render.resolution_x = L
cena.render.resolution_y = A
cena.render.resolution_percentage = 100
cena.view_settings.view_transform = "AgX"
cena.view_settings.look = "AgX - Medium High Contrast"
cena.render.image_settings.file_format = "PNG"
cena.render.image_settings.color_mode = "RGBA"
cena.render.filepath = saida
bpy.ops.render.render(write_still=True)
print("ok", saida)
