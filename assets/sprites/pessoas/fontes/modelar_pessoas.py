"""Renderiza as partes dos retratos da sede. Execute com Blender 4.3 em background."""
import math
import os
import random
from pathlib import Path

import bpy
from mathutils import Vector

saida = Path(os.environ["RETRATOS_SAIDA"])
saida.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
cena.render.engine = "CYCLES"
cena.cycles.samples = 36
cena.cycles.use_denoising = False
cena.render.threads_mode = "FIXED"
cena.render.threads = 4
cena.render.resolution_x = 240
cena.render.resolution_y = 240
cena.render.resolution_percentage = 100
cena.render.image_settings.file_format = "PNG"
cena.render.image_settings.color_mode = "RGBA"
cena.render.film_transparent = True
cena.view_settings.view_transform = "AgX"
cena.world = bpy.data.worlds.new("Luz ambiente")
cena.world.use_nodes = True
fundo = cena.world.node_tree.nodes.get("Background")
fundo.inputs[0].default_value = (0.34, 0.47, 0.69, 1.0)
fundo.inputs[1].default_value = 0.40


def material(nome, cor, aspereza=0.46, metal=0.0):
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*cor, 1)
    shader.inputs["Roughness"].default_value = aspereza
    shader.inputs["Metallic"].default_value = metal
    return mat


pele = material("Pele neutra", (0.60, 0.59, 0.56))
pele.node_tree.nodes["Principled BSDF"].inputs["Subsurface Weight"].default_value = 0.09
labios = material("Lábios", (0.45, 0.365, 0.345), 0.51)
cavidade = material("Cavidades", (0.105, 0.068, 0.063), 0.58)
branco = material("Esclera", (0.56, 0.52, 0.47), 0.27)
iris = material("Íris", (0.074, 0.046, 0.029), 0.35)
pupila = material("Pupila", (0.014, 0.014, 0.016), 0.27)
grafite = material("Moletom de e-sports", (0.018, 0.027, 0.051), 0.76)
ombros = material("Malha dos ombros", (0.034, 0.052, 0.085), 0.80)
camisa = material("Camiseta", (0.045, 0.055, 0.072), 0.89)
friso = material("Friso da jaqueta", (0.075, 0.31, 0.38), 0.48)
ziper = material("Zíper de níquel", (0.20, 0.27, 0.34), 0.27, 0.55)
fio = material("Cabelo neutro", (0.50, 0.50, 0.50), 0.52)
armacao = material("Armação de metal", (0.055, 0.072, 0.095), 0.26, 0.72)
mascara = bpy.data.materials.new("Máscara de pele")
mascara.use_nodes = True
nodos = mascara.node_tree.nodes
nodos.clear()
saida_mat = nodos.new("ShaderNodeOutputMaterial")
emissao = nodos.new("ShaderNodeEmission")
emissao.inputs["Color"].default_value = (1, 1, 1, 1)
mascara.node_tree.links.new(emissao.outputs["Emission"], saida_mat.inputs["Surface"])

bpy.ops.object.camera_add(location=(3.35, -9.4, 4.30))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, -0.025, 2.32)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 2.47
cena.camera = camera

for nome, posicao, energia, tamanho, cor in (
    ("Principal", (-3.5, -4.8, 6.5), 290, 3.6, (1.0, 0.89, 0.76)),
    ("Preenchimento", (4.5, -5, 3.6), 175, 3.0, (0.76, 0.87, 1.0)),
    ("Recorte", (0.4, 3.7, 5.0), 430, 2.6, (0.51, 0.75, 1.0)),
):
    dados = bpy.data.lights.new(nome, "AREA")
    dados.energy, dados.shape, dados.size, dados.color = energia, "DISK", tamanho, cor
    luz = bpy.data.objects.new(nome, dados)
    cena.collection.objects.link(luz)
    luz.location = posicao
    luz.rotation_euler = (Vector((0, 0, 2.45)) - luz.location).to_track_quat("-Z", "Y").to_euler()

fixos = set(cena.objects)


def polir(obj, mat):
    obj.data.materials.append(mat)
    if obj.type == "MESH":
        for face in obj.data.polygons:
            face.use_smooth = True
    return obj


def esfera(nome, pos, escala, mat, segmentos=24, aneis=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segmentos, ring_count=aneis, location=pos)
    obj = bpy.context.object
    obj.name = nome
    obj.scale = escala
    return polir(obj, mat)


def curva(nome, pontos, espessura, mat, fechada=False, raios=None):
    dados = bpy.data.curves.new(nome, "CURVE")
    dados.dimensions = "3D"
    dados.resolution_u = 9
    dados.bevel_resolution = 3
    dados.bevel_depth = espessura
    linha = dados.splines.new("BEZIER")
    linha.bezier_points.add(len(pontos) - 1)
    for i, (p, pos) in enumerate(zip(linha.bezier_points, pontos)):
        p.co = pos
        if raios:
            p.radius = raios[i]
        p.handle_left_type = p.handle_right_type = "AUTO"
    linha.use_cyclic_u = fechada
    obj = bpy.data.objects.new(nome, dados)
    cena.collection.objects.link(obj)
    return polir(obj, mat)


def aneis(nome, perfis, mat, total=48, nivel=2):
    """Cada anel descreve altura, largura, profundidade e centro no eixo da frente."""
    vertices = []
    for z, rx, ry, cy in perfis:
        for i in range(total):
            angulo = math.tau * i / total
            vertices.append((math.sin(angulo) * rx, math.cos(angulo) * ry + cy, z))
    faces = [tuple(reversed(range(total)))]
    for j in range(len(perfis) - 1):
        for i in range(total):
            atual = j * total + i
            vizinho = j * total + (i + 1) % total
            faces.append((atual, vizinho, vizinho + total, atual + total))
    faces.append(tuple(range(len(vertices) - total, len(vertices))))
    malha = bpy.data.meshes.new(nome)
    malha.from_pydata(vertices, [], faces)
    malha.update()
    obj = bpy.data.objects.new(nome, malha)
    cena.collection.objects.link(obj)
    subdiv = obj.modifiers.new("Superfície", "SUBSURF")
    subdiv.levels = subdiv.render_levels = nivel
    return polir(obj, mat)


def tronco(altura, porte):
    # A cabeça mantém a referência comum para os cinco tipos de sobreposição.
    anteriores = set(cena.objects)
    ombro = 0.82 + porte * 0.10
    meio = 0.61 + porte * 0.085
    base = 1.13 + altura * 0.10
    aneis("Jaqueta", [
        (0.70, meio * 0.94, 0.29, 0.12), (0.78, meio, 0.31, 0.12),
        (base, meio, 0.36, 0.10), (1.56, ombro, 0.38, 0.10),
        (1.81, ombro, 0.33, 0.11), (1.94, ombro * 0.78, 0.25, 0.10),
        (2.05, 0.32, 0.22, 0.07), (2.06, 0.23, 0.18, 0.04),
    ], grafite)
    for lado in (-1, 1):
        manga = esfera("Manga", (lado * (ombro - 0.12), 0.10, 1.46), (0.29, 0.30, 0.53), ombros)
        manga.rotation_euler.y = -lado * 0.23
        curva("Costura do ombro", [(lado * 0.26, -0.12, 2.01),
              (lado * ombro * 0.66, -0.206, 1.94), (lado * ombro * 0.87, -0.203, 1.83),
              (lado * (ombro + 0.04), -0.191, 1.62)], 0.014, friso)
    aneis("Gola da camiseta", [(1.90, 0.26, 0.22, 0.028), (2.04, 0.268, 0.24, 0.032),
         (2.08, 0.246, 0.214, 0.029), (2.08, 0.225, 0.18, 0.027)], camisa)
    curva("Zíper", [(0, -0.251, 1.88), (0, -0.278, 1.55), (0, -0.279, 1.25),
          (0, -0.237, 0.98)], 0.010, ziper)
    esfera("Puxador", (0, -0.277, 1.83), (0.029, 0.014, 0.055), ziper)
    for i in range(3):
        x = 0.33 + i * 0.035
        curva("Bordado do uniforme", [(x, -0.253, 1.66), (x + 0.025, -0.255, 1.70),
              (x + 0.050, -0.251, 1.662)], 0.008, friso)
    deslocamento = altura * 0.105
    for obj in set(cena.objects) - anteriores:
        obj.location.z -= deslocamento
    aneis("Pescoço", [(1.96 - deslocamento, 0.228, 0.174, 0.045), (2.10 - deslocamento * 0.65, 0.182, 0.155, 0.032),
         (2.35, 0.190, 0.170, 0.071), (2.42, 0.218, 0.203, 0.089)], pele)


PERFIL_ROSTO = (
    (2.273, 0.065, 0.095, -0.109), (2.293, 0.155, 0.163, -0.092),
    (2.355, 0.237, 0.254, -0.009), (2.455, 0.302, 0.290, 0.014),
    (2.570, 0.335, 0.306, 0.017), (2.690, 0.357, 0.305, 0.027),
    (2.790, 0.354, 0.307, 0.033), (2.915, 0.344, 0.307, 0.037),
    (3.040, 0.294, 0.275, 0.045), (3.136, 0.180, 0.185, 0.056),
    (3.164, 0.056, 0.065, 0.060),
)


def rosto(porte):
    queixo = 1 + porte * 0.06
    perfis = [(z, rx * queixo if 2.292 < z < 2.58 else rx, ry, cy) for z, rx, ry, cy in PERFIL_ROSTO]
    aneis("Cabeça", perfis, pele, total=64)
    for lado in (-1, 1):
        orelha = esfera("Orelha", (lado * 0.343, 0.009, 2.652), (0.067, 0.087, 0.132), pele)
        orelha.rotation_euler.y = lado * 0.20
        esfera("Concha", (lado * 0.372, -0.059, 2.660), (0.045, 0.028, 0.086), labios)
        esfera("Trago", (lado * 0.348, -0.075, 2.627), (0.024, 0.026, 0.059), pele)
        x = lado * 0.142
        # Os olhos ficam atrás do contorno das pálpebras.
        olho = esfera("Olho", (x, -0.243, 2.731), (0.081, 0.055, 0.034), branco)
        olho.rotation_euler.z = lado * 0.28
        frente = -0.294
        esfera("Íris", (x + 0.009, frente, 2.733), (0.028, 0.010, 0.028), iris)
        esfera("Pupila", (x + 0.009, frente - 0.009, 2.733), (0.014, 0.006, 0.015), pupila)
        curva("Pálpebra superior", [(x - lado * 0.073, -0.282, 2.728),
              (x - lado * 0.036, -0.296, 2.759), (x + lado * 0.019, -0.297, 2.767),
              (x + lado * 0.077, -0.252, 2.739)], 0.013, pele)
        curva("Pálpebra inferior", [(x - lado * 0.075, -0.277, 2.725),
              (x, -0.300, 2.702), (x + lado * 0.072, -0.253, 2.731)], 0.008, labios)
        curva("Sobrancelha", [(x - lado * 0.080, -0.270, 2.820), (x - lado * 0.040, -0.276, 2.836),
              (x + lado * 0.023, -0.270, 2.836), (x + lado * 0.082, -0.235, 2.810)], 0.015, cavidade)
    aneis("Nariz", [(2.573, 0.027, 0.035, -0.304), (2.586, 0.052, 0.058, -0.315),
         (2.619, 0.059, 0.088, -0.317), (2.659, 0.043, 0.066, -0.288),
         (2.744, 0.037, 0.050, -0.268), (2.816, 0.061, 0.025, -0.239)], pele, total=32)
    for lado in (-1, 1):
        esfera("Asa do nariz", (lado * 0.048, -0.325, 2.597), (0.044, 0.057, 0.039), pele)
        esfera("Narina", (lado * 0.044, -0.365, 2.579), (0.017, 0.017, 0.010), cavidade)
    curva("Lábio superior", [(-0.105, -0.281, 2.476), (-0.038, -0.306, 2.491),
          (0, -0.317, 2.484), (0.039, -0.306, 2.491), (0.105, -0.280, 2.476)], 0.016, labios)
    curva("Lábio inferior", [(-0.093, -0.284, 2.470), (-0.038, -0.311, 2.462),
          (0.040, -0.313, 2.463), (0.095, -0.287, 2.470)], 0.018, labios)
    curva("Linha da boca", [(-0.105, -0.285, 2.474), (-0.043, -0.316, 2.472),
          (0, -0.330, 2.471), (0.041, -0.316, 2.473), (0.104, -0.287, 2.475)], 0.005, cavidade)


def couro_cabeludo(nome, altura, volume, fade=False):
    # A linha frontal sobe sobre as sobrancelhas e desce na nuca.
    vertices = [(0, 0.050, 2.787 + altura)]
    n = 48
    for j in range(1, 10):
        t = j / 9
        for i in range(n):
            ar = math.tau * i / n
            fim = 1.10 + (math.cos(ar) + 1.0) * 0.48
            if fade:
                fim -= 0.19
            a = t * fim
            vertices.append((math.sin(ar) * math.sin(a) * (0.356 + volume),
                math.cos(ar) * math.sin(a) * (0.340 + volume) + 0.048,
                math.cos(a) * altura + 2.787))
    faces = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    for j in range(8):
        for i in range(n):
            a = 1 + j * n + i
            b = 1 + j * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    malha = bpy.data.meshes.new(nome)
    malha.from_pydata(vertices, [], faces)
    obj = bpy.data.objects.new(nome, malha)
    cena.collection.objects.link(obj)
    solido = obj.modifiers.new("Espessura dos fios", "SOLIDIFY")
    solido.thickness = 0.015
    return polir(obj, fio)


def cabelo(corte):
    if corte in ("raspado", "degrade"):
        couro_cabeludo("Corte rente", 0.415, 0.015, corte == "degrade")
        if corte == "raspado":
            return
    volume = 0.022
    altura = 0.444
    if corte in ("cacheado", "crespo", "black"):
        volume = {"cacheado": 0.039, "crespo": 0.028, "black": 0.105}[corte]
        altura = {"cacheado": 0.477, "crespo": 0.442, "black": 0.545}[corte]
    couro_cabeludo(corte, altura, volume, corte in ("degrade", "topete"))
    if corte in ("cacheado", "crespo", "black"):
        rng = random.Random(415)
        r = {"cacheado": 0.100, "crespo": 0.060, "black": 0.115}[corte]
        for i in range(70):
            ar = i * 2.39996
            a = 0.10 + 1.39 * math.sqrt(i / 69)
            if math.cos(ar) < -0.22 and a > 1.04:
                continue
            raio = r * rng.uniform(0.73, 1.13)
            esfera("Cacho", (math.sin(ar) * math.sin(a) * (0.324 + volume),
                   math.cos(ar) * math.sin(a) * (0.287 + volume) + 0.047,
                   2.785 + math.cos(a) * (altura - r * .48)),
                   (raio, raio * 0.93, raio * 0.87), fio, 12, 8)
        return
    if corte in ("longo_preso", "longo_solto"):
        if corte == "longo_preso":
            esfera("Coque", (0, 0.395, 2.91), (0.160, 0.175, 0.184), fio)
            curva("Trança", [(0, 0.396, 2.95), (0.011, 0.486, 2.71), (0.07, 0.440, 2.48)], 0.066, fio)
        else:
            for lado in (-1, 1):
                for i in range(4):
                    curva("Mecha longa", [(lado * (0.26 + i * .024), 0.06, 3.04),
                          (lado * (0.35 + i * .025), 0.085 + i * .054, 2.75),
                          (lado * (0.36 + i * .017), 0.024 + i * .064, 2.48),
                          (lado * (0.41 + i * .015), 0.016 + i * .060, 2.25 + i * .035)], 0.054, fio)
    for i in range(12):
        x = -0.27 + i * 0.046
        altura_mecha = {"topete": 0.13, "degrade": 0.058}.get(corte, 0.0)
        queda = 0.010 * math.sin(i * 1.72)
        penteado = 0.116 if corte == "topete" else 0.045
        arco = max(0, 1.0 - (x / .36) ** 2) ** 0.5
        curva("Direção dos fios", [(x, -0.265 * arco, 2.955 + arco * 0.1),
              (x + penteado * 0.4, -0.175, 3.08 + queda + arco * (0.115 + altura_mecha)),
              (x + penteado, 0.038, 3.075 + arco * (0.125 + altura_mecha * 0.48)),
              (x + 0.036, 0.24 * arco, 2.997 + arco * 0.11)],
              0.027 if corte == "topete" else 0.018, fio, raios=(0.45, 1.1, 0.90, 0.33))


def ponto_barba(largura, altura, espessura):
    lateral = abs(largura)
    baixo = 2.286 + 0.30 * lateral ** 1.65
    alto = 2.444 + 0.216 * lateral ** 1.85
    z = baixo + altura * (alto - baixo)
    for baixo, alto in zip(PERFIL_ROSTO, PERFIL_ROSTO[1:]):
        if baixo[0] <= z <= alto[0]:
            t = (z - baixo[0]) / (alto[0] - baixo[0])
            rx, ry, cy = [a + (b - a) * t for a, b in zip(baixo[1:], alto[1:])]
            break
    x = largura * rx * 0.94
    y = cy - ry * math.sqrt(max(0.0, 1.0 - (x / rx) ** 2))
    y -= espessura * math.sin(math.pi * altura) + 0.016
    return (x, y, z)


def barba(estilo):
    inteira = estilo == "cheia"
    if inteira:
        vertices = [ponto_barba(i / 12 - 1, j / 6, 0.075) for j in range(7) for i in range(25)]
        faces = [(j * 25 + i, j * 25 + i + 1, (j + 1) * 25 + i + 1, (j + 1) * 25 + i)
                 for j in range(6) for i in range(24)]
        fios = bpy.data.meshes.new("Volume da barba")
        fios.from_pydata(vertices, [], faces)
        obj = bpy.data.objects.new("Volume da barba", fios)
        cena.collection.objects.link(obj)
        solido = obj.modifiers.new("Espessura", "SOLIDIFY")
        solido.thickness = 0.028
        polir(obj, fio)
    if estilo == "rala":
        rng = random.Random(39)
        for i in range(125):
            largura = rng.uniform(-0.96, 0.96)
            altura = rng.uniform(0, 0.9)
            raio = rng.uniform(0.003, 0.010)
            esfera("Barba curta", ponto_barba(largura, altura, 0.017), (raio, raio * 0.65, raio), fio, 8, 6)
    for lado in (-1, 1):
        curva("Bigode", [(lado * .011, -.315, 2.529), (lado * .060, -.314, 2.519),
              (lado * .111, -.294, 2.489)], .021 if estilo != "rala" else .011, fio,
              raios=(0.60, 1.0, 0.30))
    if estilo == "cavanhaque":
        esfera("Barba no queixo", (0, -.263, 2.369), (.090, .036, .067), fio)


def oculos(estilo):
    for lado in (-1, 1):
        centro = lado * .152
        pontos = []
        for i in range(32):
            a = math.tau * i / 32
            x, z = math.cos(a), math.sin(a)
            if estilo == "retangular":
                x = math.copysign(abs(x) ** .42, x)
                z = math.copysign(abs(z) ** .48, z)
            px = centro + x * .108
            pontos.append((px, -.350 + abs(px) * .17, 2.735 + z * .075))
        curva("Aro", pontos, 0.012, armacao, True)
        curva("Haste", [(lado * .258, -.306, 2.768), (lado * .330, -.242, 2.755),
              (lado * .366, -.013, 2.733), (lado * .365, .043, 2.690)], .011, armacao)
    curva("Ponte", [(-.050, -.343, 2.753), (0, -.357, 2.775), (.050, -.343, 2.753)], .011, armacao)


def render(nome):
    caminho = str(saida / (nome + ".png"))
    if Path(caminho).is_file():
        return
    cena.render.filepath = caminho
    bpy.ops.render.render(write_still=True)


def limpar():
    for obj in set(cena.objects) - fixos:
        bpy.data.objects.remove(obj, do_unlink=True)


def corpo(nome, altura, porte):
    tronco(altura, porte)
    rosto(porte)
    render("corpo_" + nome)
    for obj in set(cena.objects) - fixos:
        if obj.type not in ("CURVE", "MESH"):
            continue
        original = obj.data.materials[0]
        if original in (pele, labios):
            obj.data.materials[0] = mascara
        else:
            obj.is_holdout = True
    render("pele_" + nome)
    limpar()


def acessorio(prefixo, nome, montar):
    tronco(0, 0)
    rosto(0)
    for obj in set(cena.objects) - fixos:
        obj.is_holdout = True
    montar(nome)
    render(prefixo + "_" + nome)
    limpar()


if os.environ.get("RETRATOS_AMOSTRA"):
    corpo("medio_medio", 0, 0)
    for prefixo, nome, montar in (("cabelo", "cacheado", cabelo), ("barba", "rala", barba),
                                 ("oculos", "redondo", oculos)):
        acessorio(prefixo, nome, montar)
else:
    for h, tipo_altura in enumerate(("baixo", "medio", "alto"), start=-1):
        for p, tipo_porte in enumerate(("magro", "medio", "forte"), start=-1):
            corpo(tipo_altura + "_" + tipo_porte, h, p)
    for prefixo, opcoes, montar in (
        ("cabelo", ("raspado", "curto", "degrade", "topete", "cacheado", "crespo", "black", "longo_preso", "longo_solto"), cabelo),
        ("barba", ("rala", "cavanhaque", "cheia"), barba),
        ("oculos", ("redondo", "retangular"), oculos),
    ):
        for opcao in opcoes:
            acessorio(prefixo, opcao, montar)
