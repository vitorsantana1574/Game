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

# Globo holográfico: casca de vidro que brilha só na borda, malha fina de latitude e longitude,
# continentes em pontos de luz e três anéis orbitais. Muitos polígonos para nada parecer facetado.
CENTRO = Vector((0, 9.0, 7.4))
RAIO = 3.9

def borda_brilhante(nome, cor, forca, potencia, alfa):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n = m.node_tree.nodes
    l = m.node_tree.links
    n.clear()
    sai = n.new("ShaderNodeOutputMaterial")
    em = n.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = (*cor, 1)
    em.inputs["Strength"].default_value = forca
    tr = n.new("ShaderNodeBsdfTransparent")
    mix = n.new("ShaderNodeMixShader")
    camada = n.new("ShaderNodeLayerWeight")
    camada.inputs["Blend"].default_value = 0.35
    pot = n.new("ShaderNodeMath")
    pot.operation = "POWER"
    pot.inputs[1].default_value = potencia
    mult = n.new("ShaderNodeMath")
    mult.operation = "MULTIPLY"
    mult.inputs[1].default_value = alfa
    l.new(camada.outputs["Facing"], pot.inputs[0])
    l.new(pot.outputs[0], mult.inputs[0])
    l.new(mult.outputs[0], mix.inputs[0])
    l.new(tr.outputs[0], mix.inputs[1])
    l.new(em.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], sai.inputs[0])
    return m

# Casca: esfera lisa, borda violeta.
bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=64, radius=RAIO, location=CENTRO)
casca = bpy.context.active_object
bpy.ops.object.shade_smooth()
ligar(casca, borda_brilhante("Casca", (0.46, 0.30, 1.0), 2.4, 3.5, 0.95))

# Malha de latitude e longitude: arame fino sobre uma esfera de 48 x 24.
bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=RAIO * 1.004, location=CENTRO)
grade = bpy.context.active_object
arame = grade.modifiers.new("arame", "WIREFRAME")
arame.thickness = 0.008
arame.use_replace = True
ligar(grade, emissao("Grade", (0.42, 0.50, 1.0), 1.2, alfa=0.32))

# Continentes: pontos numa esfera de Fibonacci, mantidos onde o ruído passa do limiar.
from mathutils import noise
pontos_terra = emissao("Terra", (1.0, 0.74, 0.36), 3.2)
pontos_mar = emissao("Mar", (0.40, 0.65, 1.0), 0.8, alfa=0.45)
bm_t = bmesh.new()
bm_m = bmesh.new()
N = 5200
ouro_ang = math.pi * (3 - math.sqrt(5))
for i in range(N):
    y = 1 - 2 * (i + 0.5) / N
    r = math.sqrt(1 - y * y)
    th = ouro_ang * i
    d = Vector((r * math.cos(th), y, r * math.sin(th)))
    # Gira para o "norte" ficar para cima (Z).
    d = Vector((d.x, d.z, d.y))
    v = noise.noise(d * 1.7 + Vector((3.1, 0.7, 5.3))) + 0.45 * noise.noise(d * 4.2)
    p = CENTRO + d * (RAIO * 1.01)
    if v > 0.12:
        bmesh.ops.create_icosphere(bm_t, subdivisions=1, radius=0.034, matrix=Matrix.Translation(p))
    elif i % 3 == 0:
        bmesh.ops.create_icosphere(bm_m, subdivisions=1, radius=0.014, matrix=Matrix.Translation(p))
for bm, nome, mat in ((bm_t, "Terra", pontos_terra), (bm_m, "Mar", pontos_mar)):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(nome, me)
    bpy.context.collection.objects.link(ob)
    ligar(ob, mat)

# Anéis orbitais finos, cada um com nós de luz; as seis gemas das regiões no anel dourado.
CORES_REG = [(0.25, 0.76, 0.56), (0.61, 0.78, 0.91), (0.91, 0.38, 0.42), (0.90, 0.75, 0.29), (1.0, 0.54, 0.45), (0.28, 0.82, 0.54)]
for k, (raio, inc, giro, cor, forca, gemas) in enumerate([
        (RAIO * 1.30, 74, 14, (1.0, 0.76, 0.40), 6.0, True),
        (RAIO * 1.18, 62, -38, (0.45, 0.80, 1.0), 3.5, False),
        (RAIO * 1.42, 84, 62, (0.62, 0.45, 1.0), 3.0, False)]):
    rot = Matrix.Rotation(math.radians(giro), 4, "Z") @ Matrix.Rotation(math.radians(inc), 4, "X")
    bpy.ops.mesh.primitive_torus_add(major_radius=raio, minor_radius=0.016, major_segments=384, minor_segments=12, location=CENTRO)
    anel = bpy.context.active_object
    anel.rotation_euler = rot.to_euler()
    ligar(anel, emissao("Orbita%d" % k, cor, forca))
    nos = 6 if gemas else 3
    for j in range(nos):
        a = 2 * math.pi * j / nos + k
        pos = CENTRO + rot @ Vector((raio * math.cos(a), raio * math.sin(a), 0))
        bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.11 if gemas else 0.06, location=pos)
        no = bpy.context.active_object
        bpy.ops.object.shade_smooth()
        ligar(no, emissao("No%d_%d" % (k, j), CORES_REG[j] if gemas else cor, 14.0 if gemas else 8.0))

# Halo atrás do globo: disco que some do centro para fora, virado para a câmera.
bpy.ops.mesh.primitive_circle_add(vertices=128, radius=RAIO * 2.3, fill_type="TRIFAN", location=CENTRO + Vector((0, 2.5, 0)))
halo = bpy.context.active_object
halo.rotation_euler = (math.radians(90), 0, 0)
mh = bpy.data.materials.new("Halo")
mh.use_nodes = True
hn = mh.node_tree.nodes
hl = mh.node_tree.links
hn.clear()
o = hn.new("ShaderNodeOutputMaterial")
e = hn.new("ShaderNodeEmission")
e.inputs["Color"].default_value = (0.42, 0.26, 0.95, 1)
e.inputs["Strength"].default_value = 0.9
t = hn.new("ShaderNodeBsdfTransparent")
mx = hn.new("ShaderNodeMixShader")
gc = hn.new("ShaderNodeTexCoord")
grad = hn.new("ShaderNodeTexGradient")
grad.gradient_type = "SPHERICAL"
mp = hn.new("ShaderNodeMapping")
mp.inputs["Scale"].default_value = (0.5, 0.5, 0.5)
pw = hn.new("ShaderNodeMath")
pw.operation = "POWER"
pw.inputs[1].default_value = 2.5
mu = hn.new("ShaderNodeMath")
mu.operation = "MULTIPLY"
mu.inputs[1].default_value = 0.55
hl.new(gc.outputs["Object"], mp.inputs[0])
hl.new(mp.outputs[0], grad.inputs[0])
hl.new(grad.outputs["Fac"], pw.inputs[0])
hl.new(pw.outputs[0], mu.inputs[0])
hl.new(mu.outputs[0], mx.inputs[0])
hl.new(t.outputs[0], mx.inputs[1])
hl.new(e.outputs[0], mx.inputs[2])
hl.new(mx.outputs[0], o.inputs[0])
ligar(halo, mh)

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
feixe(Vector((0, 0, 0.6)), Vector((0, 1.5, 40)), 1.2, 3.6, (1.0, 0.72, 0.38), 1.0, 0.06)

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
