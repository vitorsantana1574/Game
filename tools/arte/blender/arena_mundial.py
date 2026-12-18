"""Arena do Mundial: palco escuro com um prisma holográfico gigante, feixes de luz e piso espelhado.
Uso: python3 arena_mundial.py <saida.png> [largura] [altura] [amostras]
Feixes são malhas emissivas com degradê (sem volume), para renderizar rápido na CPU."""
import bpy, bmesh, math, sys, random
from mathutils import Vector, Matrix

saida = sys.argv[1] if len(sys.argv) > 1 else "/tmp/arena.png"
L = int(sys.argv[2]) if len(sys.argv) > 2 else 1920
A = int(sys.argv[3]) if len(sys.argv) > 3 else 1080
AMOSTRAS = int(sys.argv[4]) if len(sys.argv) > 4 else 64
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene

def emissao(nome, cor, forca, gradiente=None, alfa=1.0):
    """gradiente: None (cor chapada) ou 'z' (some para cima, coordenada gerada)."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n = m.node_tree.nodes
    l = m.node_tree.links
    n.clear()
    sai = n.new("ShaderNodeOutputMaterial")
    em = n.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*cor, 1)
    em.inputs["Strength"].default_value = forca
    if gradiente is None and alfa >= 1.0:
        l.new(em.outputs[0], sai.inputs[0])
        return m
    tr = n.new("ShaderNodeBsdfTransparent")
    mix = n.new("ShaderNodeMixShader")
    if gradiente:
        coord = n.new("ShaderNodeTexCoord")
        sep = n.new("ShaderNodeSeparateXYZ")
        rampa = n.new("ShaderNodeValToRGB")
        rampa.color_ramp.elements[0].color = (alfa, alfa, alfa, 1)
        rampa.color_ramp.elements[1].color = (0, 0, 0, 1)
        l.new(coord.outputs["Generated"], sep.inputs[0])
        l.new(sep.outputs[gradiente.upper()], rampa.inputs[0])
        camada = n.new("ShaderNodeLayerWeight")
        camada.inputs["Blend"].default_value = 0.5
        inv = n.new("ShaderNodeMath")
        inv.operation = "SUBTRACT"
        inv.inputs[0].default_value = 1.0
        l.new(camada.outputs["Facing"], inv.inputs[1])
        quad = n.new("ShaderNodeMath")
        quad.operation = "POWER"
        quad.inputs[1].default_value = 3.0
        l.new(inv.outputs[0], quad.inputs[0])
        mult = n.new("ShaderNodeMath")
        mult.operation = "MULTIPLY"
        l.new(rampa.outputs[0], mult.inputs[0])
        l.new(quad.outputs[0], mult.inputs[1])
        l.new(mult.outputs[0], mix.inputs[0])
    else:
        mix.inputs[0].default_value = alfa
    l.new(tr.outputs[0], mix.inputs[1])
    l.new(em.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], sai.inputs[0])
    return m

def principled(nome, **k):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    for chave, valor in k.items():
        b.inputs[chave].default_value = valor
    return m

def ligar(obj, mat):
    obj.data.materials.append(mat)
    return obj

# Piso espelhado escuro com linhas hexagonais de luz.
bpy.ops.mesh.primitive_plane_add(size=80, location=(0, 0, 0))
piso = bpy.context.active_object
mp = principled("Piso", **{"Base Color": (0.006, 0.005, 0.014, 1), "Metallic": 0.6, "Roughness": 0.16})
ligar(piso, mp)

# Anéis hexagonais concêntricos no chão (palco).
for i, (raio, cor, forca) in enumerate([(3.2, (1.0, 0.72, 0.32), 6), (4.6, (0.62, 0.45, 1.0), 4), (7.5, (0.35, 0.80, 1.0), 2.2), (11.5, (0.62, 0.45, 1.0), 1.4)]):
    bpy.ops.mesh.primitive_torus_add(major_radius=raio if i else 2.92, minor_radius=0.025 if i else 0.035, major_segments=6, minor_segments=16,
                                     location=(0, 0, 0.36 if i == 0 else 0.02))
    t = bpy.context.active_object
    t.rotation_euler[2] = math.radians(30)
    ligar(t, emissao("Anel%d" % i, cor, forca))

# Degraus do palco.
for i, (raio, alt) in enumerate([(3.0, 0.35), (2.4, 0.6)]):
    bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=raio, depth=alt, location=(0, 0, alt / 2))
    d = bpy.context.active_object
    d.rotation_euler[2] = math.radians(30)
    ligar(d, principled("Degrau%d" % i, **{"Base Color": (0.01, 0.008, 0.02, 1), "Metallic": 0.4, "Roughness": 0.1}))

# Prisma holográfico gigante: arestas de luz de uma bipirâmide hexagonal, flutuando atrás do palco.
def arestas_bipiramide(centro, raio, alt, nome, mat, espessura=0.05):
    topo = Vector((0, 0, alt)) + centro
    fundo = Vector((0, 0, -alt * 0.75)) + centro
    anel = [centro + Vector((raio * math.cos(2 * math.pi * i / 6), raio * math.sin(2 * math.pi * i / 6), 0)) for i in range(6)]
    segs = []
    for i in range(6):
        segs += [(anel[i], anel[(i + 1) % 6]), (anel[i], topo), (anel[i], fundo)]
    for a, b in segs:
        meio = (a + b) / 2
        d = b - a
        bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=espessura, depth=d.length, location=meio)
        c = bpy.context.active_object
        c.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        ligar(c, mat)
    return topo

arestas_bipiramide(Vector((0, 9.0, 7.2)), 3.4, 4.6, "PrismaGrande", emissao("ArestaPrisma", (0.50, 0.30, 1.0), 4.0), 0.05)
# Faces do prisma: vidro quase invisível que pega reflexo.
bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=3.4, radius2=0, depth=4.6, location=(0, 9.0, 7.2 + 2.3))
ligar(bpy.context.active_object, emissao("FacePrisma", (0.45, 0.32, 0.95), 1.2, alfa=0.18))
bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=3.4, radius2=0, depth=3.45, location=(0, 9.0, 7.2 - 1.725), rotation=(math.pi, 0, 0))
ligar(bpy.context.active_object, emissao("FacePrisma2", (0.30, 0.55, 1.0), 1.0, alfa=0.14))

# Feixes de luz: cones abertos emissivos que somem para cima.
def feixe(base, alvo, raio_base, raio_topo, cor, forca, alfa):
    d = alvo - base
    bpy.ops.mesh.primitive_cone_add(vertices=96, radius1=raio_base, radius2=raio_topo, depth=d.length, end_fill_type="NOTHING",
                                    location=(base + alvo) / 2)
    c = bpy.context.active_object
    c.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    ligar(c, emissao("Feixe", cor, forca, gradiente="z", alfa=alfa))

for lado in (-1, 1):
    for k in range(4):
        x = lado * (6.5 + k * 3.2)
        y = 6 + k * 3.5
        feixe(Vector((x, y, 0.1)), Vector((x * 0.45 - lado * 3, y + 10, 38)), 0.22, 3.2,
              (0.55, 0.35, 1.0) if k % 2 == 0 else (1.0, 0.68, 0.30), 2.2, 0.2)
# Feixe central dourado descendo sobre o palco.
feixe(Vector((0, 0, 0.6)), Vector((0, 1.5, 40)), 1.2, 3.6, (1.0, 0.72, 0.38), 1.4, 0.1)

# Telões laterais e arquibancada: blocos escuros com pontos de luz (público com celulares).
for lado in (-1, 1):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(lado * 17, 14, 6))
    tel = bpy.context.active_object
    tel.scale = (0.2, 7.5, 4.2)
    tel.rotation_euler[2] = math.radians(lado * -28)
    ligar(tel, emissao("Telao", (0.10, 0.06, 0.28), 0.8))
    tel.hide_render = True
pontos = emissao("Publico", (1.0, 0.85, 0.65), 1.4)
bm = bmesh.new()
for i in range(2600):
    ang = random.uniform(math.radians(35), math.radians(145))
    r = random.uniform(19, 30)
    z = 0.6 + (r - 19) * 0.55 + random.uniform(-0.3, 0.3)
    p = Vector((r * math.cos(ang), r * math.sin(ang) - 2, z))
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=random.uniform(0.02, 0.045), matrix=Matrix.Translation(p))
me = bpy.data.meshes.new("Publico")
bm.to_mesh(me)
bm.free()
obj = bpy.data.objects.new("Publico", me)
bpy.context.collection.objects.link(obj)
ligar(obj, pontos)
# Massa escura da arquibancada.
bpy.ops.mesh.primitive_cylinder_add(vertices=256, radius=32, depth=12, end_fill_type="NOTHING", location=(0, -2, 5))
arq = bpy.context.active_object
ligar(arq, principled("Arquibancada", **{"Base Color": (0.008, 0.006, 0.016, 1), "Roughness": 0.9}))
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.flip_normals()
bpy.ops.object.mode_set(mode="OBJECT")

# Partículas de poeira dourada no ar.
po = emissao("Poeira", (1.0, 0.78, 0.45), 3.0)
bm = bmesh.new()
for i in range(260):
    p = Vector((random.uniform(-14, 14), random.uniform(-2, 16), random.uniform(1.5, 14)))
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=random.uniform(0.012, 0.03), matrix=Matrix.Translation(p))
me = bpy.data.meshes.new("Poeira")
bm.to_mesh(me)
bm.free()
obj = bpy.data.objects.new("Poeira", me)
bpy.context.collection.objects.link(obj)
ligar(obj, po)

mundo = bpy.data.worlds.new("Mundo")
cena.world = mundo
mundo.use_nodes = True
mundo.node_tree.nodes["Background"].inputs["Color"].default_value = (0.004, 0.003, 0.01, 1)

cam_dado = bpy.data.cameras.new("Camera")
cam_dado.lens = 28
cam = bpy.data.objects.new("Camera", cam_dado)
bpy.context.collection.objects.link(cam)
cam.location = (0, -19.0, 5.2)
cam.rotation_euler = (Vector((0, 6, 5.6)) - cam.location).to_track_quat("-Z", "Y").to_euler()
cena.camera = cam

cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.samples = AMOSTRAS
cena.cycles.use_denoising = True
cena.cycles.max_bounces = 6
cena.cycles.transparent_max_bounces = 24
cena.render.resolution_x = L
cena.render.resolution_y = A
cena.view_settings.view_transform = "AgX"
cena.view_settings.look = "AgX - High Contrast"
cena.render.image_settings.file_format = "PNG"
cena.render.filepath = saida
bpy.ops.render.render(write_still=True)
print("ok", saida)
