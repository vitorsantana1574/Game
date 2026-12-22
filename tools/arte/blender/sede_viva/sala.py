"""Sala da sede: paredes, móveis, luzes em quatro grupos (dia, lamp, led, tela) e câmera isométrica."""
import bpy, bmesh, math, random
import numpy as np
from mathutils import Vector, Matrix
from pessoas import Pessoa

L, W, H = 9.0, 7.95, 2.75            # x (parede direita), y (parede esquerda), altura
PY = [0.86, 2.30, 3.74, 5.18, 6.62]  # y de cada posto, da frente para o fundo
PX = 0.92
D = bpy.data

def novo_mat(nome, cor=(.5, .5, .5), rug=.5, metal=0, **k):
    m = D.materials.new(nome); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*cor, 1); b.inputs["Roughness"].default_value = rug; b.inputs["Metallic"].default_value = metal
    for a, v in k.items():
        b.inputs[a.replace("_", " ")].default_value = v
    return m

def emis(nome, cor, f):
    m = D.materials.new(nome); m.use_nodes = True; n = m.node_tree; n.nodes.clear()
    e = n.nodes.new("ShaderNodeEmission"); e.inputs[0].default_value = (*cor, 1); e.inputs[1].default_value = f
    o = n.nodes.new("ShaderNodeOutputMaterial"); n.links.new(e.outputs[0], o.inputs[0])
    return m

def textura(m, tipo, escala, c1, c2, esticar=(1, 1, 1), relevo=0.0, rug=None, detalhe=8, dist=0, dist_relevo=.01):
    """Mistura procedural de duas cores com relevo e rugosidade variando juntos."""
    n = m.node_tree; b = n.nodes["Principled BSDF"]
    co = n.nodes.new("ShaderNodeTexCoord"); mp = n.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = esticar
    n.links.new(co.outputs["Object"], mp.inputs[0])
    t = n.nodes.new("ShaderNodeTexNoise"); t.inputs["Scale"].default_value = escala; t.inputs["Detail"].default_value = detalhe; t.inputs["Distortion"].default_value = dist
    t.inputs["Roughness"].default_value = .62
    n.links.new(mp.outputs[0], t.inputs["Vector"])
    r = n.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .32; r.color_ramp.elements[1].position = .68
    r.color_ramp.elements[0].color = (*c1, 1); r.color_ramp.elements[1].color = (*c2, 1)
    n.links.new(t.outputs[0], r.inputs[0]); n.links.new(r.outputs[0], b.inputs["Base Color"])
    if rug:
        q = n.nodes.new("ShaderNodeMapRange"); q.inputs["To Min"].default_value, q.inputs["To Max"].default_value = rug
        q.inputs["From Min"].default_value = .3; q.inputs["From Max"].default_value = .7
        n.links.new(t.outputs[0], q.inputs[0]); n.links.new(q.outputs[0], b.inputs["Roughness"])
    if relevo:
        bp = n.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = relevo; bp.inputs["Distance"].default_value = dist_relevo
        n.links.new(t.outputs[0], bp.inputs["Height"]); n.links.new(bp.outputs[0], b.inputs["Normal"])
    return m

def _obj(nome, me, mat, pos, rot=(0, 0, 0)):
    me.materials.append(mat); o = D.objects.new(nome, me); o.location = pos; o.rotation_euler = rot
    bpy.context.scene.collection.objects.link(o); return o

def caixa(nome, centro, tam, mat, chanfro=.012, seg=4, rot=0, pai=None):
    """Caixa de cantos arredondados, criada direto na malha (sem operadores, que ficam lentos com muitos objetos)."""
    x, y, z = (t / 2 for t in tam)
    vs = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    fs = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = D.meshes.new(nome); me.from_pydata(vs, [], fs); o = _obj(nome, me, mat, centro, (0, 0, rot))
    if chanfro:
        me.polygons.foreach_set("use_smooth", [True] * 6)
        b = o.modifiers.new("b", "BEVEL"); b.width = min(chanfro, min(tam) * .45); b.segments = seg; o.modifiers.new("n", "WEIGHTED_NORMAL")
    return o

def cil(nome, centro, raio, alt, mat, rot=(0, 0, 0), v=64, chanfro=.004, raio2=None):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=v, radius1=raio, radius2=raio if raio2 is None else raio2, depth=alt)
    for f in bm.faces: f.smooth = True
    me = D.meshes.new(nome); bm.to_mesh(me); bm.free(); o = _obj(nome, me, mat, centro, rot)
    if chanfro: b = o.modifiers.new("b", "BEVEL"); b.width = chanfro; b.segments = 3; b.limit_method = "ANGLE"
    o.modifiers.new("n", "WEIGHTED_NORMAL"); return o

def tubo(pts, raio, mat, ciclo=False, ordem=3):
    cu = D.curves.new("t", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = raio; cu.bevel_resolution = 5; cu.use_fill_caps = True; cu.resolution_u = 12
    sp = cu.splines.new("NURBS"); sp.points.add(len(pts) - 1); sp.use_endpoint_u = not ciclo; sp.use_cyclic_u = ciclo; sp.order_u = ordem
    for i, q in enumerate(pts): sp.points[i].co = (*q, 1)
    o = D.objects.new("t", cu); o.data.materials.append(mat); bpy.context.scene.collection.objects.link(o); return o

def torno(nome, perfil, centro, mat, v=64):
    bm = bmesh.new(); aneis = []
    for r, z in perfil: aneis.append([bm.verts.new((r * math.cos(2 * math.pi * i / v), r * math.sin(2 * math.pi * i / v), z)) for i in range(v)])
    for a, b in zip(aneis, aneis[1:]):
        for i in range(v): bm.faces.new((a[i], a[(i + 1) % v], b[(i + 1) % v], b[i]))
    bm.faces.new(aneis[0][::-1]); bm.faces.new(aneis[-1])
    me = D.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = D.objects.new(nome, me); o.location = centro; o.data.materials.append(mat); bpy.context.scene.collection.objects.link(o)
    for p in me.polygons: p.use_smooth = True
    o.modifiers.new("n", "WEIGHTED_NORMAL"); return o

def grupo(o, g): o.lightgroup = g; return o

def luz_area(nome, pos, alvo, tam, w, cor, g, forma="RECTANGLE", tam2=None, abre=math.pi):
    l = D.lights.new(nome, "AREA"); l.shape = forma; l.size = tam; l.size_y = tam2 or tam; l.energy = w; l.color = cor; l.spread = abre
    o = D.objects.new(nome, l); o.location = pos; o.rotation_euler = (Vector(alvo) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o); o.lightgroup = g; o.visible_camera = False; return o

def losango(centro, esc, raio, mat, eixo="x"):
    pts = [(0, 1), (.62, 0), (0, -1), (-.62, 0)]
    out = []
    for i in range(4):
        a, b = pts[i], pts[(i + 1) % 4]
        for t in (0.04, .35, .65, .96): out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    f = (lambda u, v: (centro[0], centro[1] + u * esc, centro[2] + v * esc)) if eixo == "x" else (lambda u, v: (centro[0] + u * esc, centro[1], centro[2] + v * esc))
    return tubo([f(*q) for q in out], raio, mat, True, 3)

def materiais():
    m = {}
    m["piso"] = textura(novo_mat("piso", rug=.35), "n", .9, (.085, .083, .080), (.165, .158, .150), relevo=.12, rug=(.22, .48), detalhe=12, dist=.6)
    m["laje"] = textura(novo_mat("laje", rug=.8), "n", 6, (.07, .07, .07), (.13, .125, .12), relevo=.5)
    m["parede"] = textura(novo_mat("parede", rug=.75), "n", 2.2, (.030, .066, .052), (.042, .088, .070), relevo=.25, detalhe=10)
    m["friso"] = novo_mat("friso", (.020, .042, .034), .5)
    m["ripa"] = textura(novo_mat("ripa", rug=.5), "n", 5, (.055, .032, .018), (.115, .066, .034), (9, 9, .7), .3, (.38, .6), dist=1.2)
    m["feltro"] = novo_mat("feltro", (.010, .012, .012), .95)
    m["madeira"] = textura(novo_mat("madeira", rug=.4), "n", 3.2, (.10, .048, .022), (.26, .135, .062), (9, .7, 9), .22, (.28, .5), dist=1.6)
    m["madeira2"] = textura(novo_mat("madeira2", rug=.4), "n", 3.2, (.085, .042, .020), (.22, .115, .055), (.7, 9, 9), .22, (.28, .5), dist=1.6)
    m["preto"] = novo_mat("preto", (.016, .017, .019), .38)
    m["borracha"] = novo_mat("borracha", (.022, .023, .025), .85)
    m["aco"] = novo_mat("aco", (.10, .105, .11), .32, 1)
    m["latao"] = novo_mat("latao", (.80, .52, .22), .24, 1)
    m["ouro"] = novo_mat("ouro", (1.0, .66, .24), .16, 1)
    m["couro"] = textura(novo_mat("couro", rug=.45), "n", 60, (.020, .020, .022), (.038, .037, .038), relevo=.35, rug=(.36, .55))
    m["couro2"] = textura(novo_mat("couro2", rug=.45), "n", 60, (.075, .038, .020), (.13, .066, .034), relevo=.3, rug=(.36, .55))
    m["tecido"] = textura(novo_mat("tecido", rug=.95), "n", 90, (.045, .050, .054), (.080, .088, .094), relevo=.6)
    m["tapete"] = textura(novo_mat("tapete", rug=1), "n", 70, (.020, .034, .030), (.050, .072, .064), relevo=.9, dist_relevo=.02)
    m["papel"] = novo_mat("papel", (.72, .68, .58), .85)
    m["quadro"] = textura(novo_mat("quadro", rug=.6), "n", 5, (.018, .022, .024), (.030, .036, .038), rug=(.45, .7))
    m["giz"] = novo_mat("giz", (.62, .66, .64), .9)
    m["branco"] = novo_mat("branco", (.70, .72, .72), .35)
    m["vaso"] = textura(novo_mat("vaso", rug=.8), "n", 14, (.24, .22, .20), (.38, .35, .31), relevo=.3)
    m["terra"] = novo_mat("terra", (.03, .018, .01), 1)
    m["folha"] = textura(novo_mat("folha", rug=.38, Subsurface_Weight=.12), "n", 9, (.020, .085, .028), (.055, .18, .050))
    m["vidro"] = novo_mat("vidro", (1, 1, 1), .02, 0, Transmission_Weight=1.0, IOR=1.25)
    m["cristal"] = novo_mat("cristal", (.85, .95, 1), .03, 0, Transmission_Weight=.85, IOR=1.6)
    m["lata1"] = novo_mat("lata1", (.05, .45, .30), .25, .7); m["lata2"] = novo_mat("lata2", (.75, .16, .10), .25, .7)
    # luzes visíveis
    m["led"] = emis("led", (1, 1, 1), 9); m["led_fraco"] = emis("led_fraco", (1, 1, 1), 3.2)
    m["lamp"] = emis("lamp", (1, .62, .30), 14); m["lamp_fraca"] = emis("lamp_fraca", (1, .66, .36), 5)
    m["ceu"] = emis("ceu", (.55, .74, 1), 1.0)
    n = m["ceu"].node_tree; e = [x for x in n.nodes if x.type == "EMISSION"][0]
    c = n.nodes.new("ShaderNodeTexCoord"); s = n.nodes.new("ShaderNodeSeparateXYZ"); r = n.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].color = (1, .86, .66, 1); r.color_ramp.elements[1].color = (.36, .60, 1, 1); r.color_ramp.elements[1].position = .8
    n.links.new(c.outputs["Generated"], s.inputs[0]); n.links.new(s.outputs[2], r.inputs[0]); n.links.new(r.outputs[0], e.inputs[0]); e.inputs[1].default_value = 5
    return m

def tinta(mat, atributo, cor, forca):
    """Pinta por cima da cor base onde o atributo do vértice manda (lábio, corado, faixa do uniforme)."""
    n = mat.node_tree; b = n.nodes["Principled BSDF"].inputs["Base Color"]; a = n.nodes.new("ShaderNodeAttribute"); a.attribute_name = atributo
    k = n.nodes.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = forca; n.links.new(a.outputs["Fac"], k.inputs[0])
    x = n.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; n.links.new(k.outputs[0], x.inputs[0]); n.links.new(b.links[0].from_socket, x.inputs[6]); x.inputs[7].default_value = (*cor, 1); n.links.new(x.outputs[2], b)

def mats_pessoa(m, pele, roupa, cabelo, calca, destaque, tenis=(.55, .56, .58), iris=(.085, .040, .018)):
    p = dict(m)
    p["pele"] = textura(novo_mat("pele", pele, .46, 0, Specular_IOR_Level=.35), "n", 26, tuple(c * .88 for c in pele), tuple(min(1, c * 1.08) for c in pele), rug=(.40, .55))
    tinta(p["pele"], "cora", (min(1, pele[0] * 1.12), pele[1] * .62, pele[2] * .60), .75); tinta(p["pele"], "labio", (pele[0] * .86, pele[1] * .42, pele[2] * .46), .85); tinta(p["pele"], "risca", (pele[0] * .22, pele[1] * .10, pele[2] * .10), .9)
    p["roupa"] = textura(novo_mat("roupa", roupa, .88, 0, Sheen_Weight=.03), "n", 130, tuple(c * .85 for c in roupa), tuple(c * 1.12 for c in roupa), relevo=.25)
    p["calca"] = textura(novo_mat("calca", calca, .9), "n", 120, tuple(c * .8 for c in calca), tuple(c * 1.15 for c in calca), relevo=.3)
    p["cabelo"] = novo_mat("cabelo", cabelo, .58, 0, Sheen_Weight=.1); p["tenis"] = novo_mat("tenis", tenis, .55)
    tinta(p["roupa"], "faixa", tuple(c * .85 for c in destaque) if max(destaque) > 0 else roupa, .95)
    p["olho"] = novo_mat("olho", (.82, .82, .81), .12); p["iris"] = novo_mat("iris", iris, .10); p["pupila"] = novo_mat("pupila", (.006, .005, .005), .06)
    p["destaque"] = novo_mat("destaque", destaque, .8)
    return p

def cadeira(m, x, y, giro=0.0, destaque=None):
    """Cadeira gamer: concha, abas, almofadas, braços, estrela de cinco pés."""
    antes = set(D.objects)
    from pessoas import esculpir, malha, cone, elip, uniao
    def rb(p, c, h, r):   # caixa arredondada
        q = np.abs(p - np.array(c)) - np.array(h) + r
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    def encosto(p):
        q = p.copy(); q[..., 0] += .20 * np.clip(p[..., 2] - .52, 0, 1)
        z = q[..., 2]
        larg = .235 - .05 * np.clip((z - .95) / .3, 0, 1) + .012 * np.sin(z * 9)
        q[..., 1] = q[..., 1] * .235 / larg
        d = rb(q, (-.235, 0, .90), (.045, .235, .44), .044)
        abas = uniao([rb(q, (-.185, s * .215, .78), (.065, .035, .24), .034) for s in (1, -1)], .02)
        return uniao([d, abas], .05)
    def assento(p):
        return uniao([rb(p, (.03, 0, .425), (.255, .245, .055), .05)] + [rb(p, (.03, s * .235, .455), (.23, .04, .055), .038) for s in (1, -1)], .03)
    v, f = esculpir(encosto, (-.55, -.32, .38), (.02, .32, 1.42), .012); malha("enc", v, f, m["couro"])
    v, f = esculpir(assento, (-.3, -.34, .33), (.36, .34, .56), .012); malha("ass", v, f, m["couro"])
    v, f = esculpir(lambda p: rb(p, (-.262, 0, 1.19), (.045, .12, .065), .042), (-.4, -.2, 1.05), (-.1, .2, 1.35), .01); malha("alm", v, f, destaque or m["couro"])
    for s in (1, -1):
        tubo([(-.19, s * .20, .62), (-.24, s * .21, .85), (-.30, s * .19, 1.08), (-.33, s * .165, 1.26)], .006, destaque or m["led"])
        caixa("bra", (.04, s * .33, .665), (.27, .075, .035), m["borracha"], .016)
        tubo([(.03, s * .33, .65), (.02, s * .325, .5), (0, s * .26, .40)], .016, m["preto"])
    cil("pist", (0, 0, .26), .028, .26, m["aco"]); cil("cubo", (0, 0, .11), .05, .07, m["preto"])
    for i in range(5):
        a = i * 2 * math.pi / 5 + .3
        tubo([(0, 0, .12), (.16 * math.cos(a), .16 * math.sin(a), .105), (.31 * math.cos(a), .31 * math.sin(a), .075)], .021, m["preto"])
        cil("rod", (.31 * math.cos(a), .31 * math.sin(a), .032), .032, .045, m["borracha"], (math.pi / 2, 0, a + .8), 32)
    novos = [o for o in D.objects if o not in antes]
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(giro, 4, "Z")
    bpy.context.view_layer.update()
    for o in novos: o.matrix_world = M @ o.matrix_world
    return novos

def poltrona(m, x, y, giro, mat="tecido"):
    antes = set(D.objects)
    from pessoas import esculpir, malha, uniao
    def rb(p, c, h, r):
        q = np.abs(p - np.array(c)) - np.array(h) + r
        return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
    def f(p):
        q = p.copy(); q[..., 0] += .16 * np.clip(p[..., 2] - .45, 0, 1)
        ang = q[..., 0] + .35 * q[..., 1] ** 2 * -1
        casca = rb(np.stack([ang + .24, q[..., 1], q[..., 2]], -1), (0, 0, .66), (.045, .27, .25), .045)
        br = uniao([rb(q, (.0, s * .265, .54), (.21, .035, .11), .034) for s in (1, -1)], .01)
        return uniao([casca, br, rb(p, (.0, 0, .435), (.24, .24, .065), .055)], .035)
    v, t = esculpir(f, (-.45, -.38, .32), (.32, .38, .98), .013); malha("polt", v, t, m[mat])
    for a, b in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
        tubo([(a * .17, b * .19, .39), (a * .23, b * .25, .01)], .011, m["aco"])
    M = Matrix.Translation((x, y, 0)) @ Matrix.Rotation(giro, 4, "Z"); bpy.context.view_layer.update()
    for o in [o for o in D.objects if o not in antes]: o.matrix_world = M @ o.matrix_world

def posto(m, y, cor_tela, i):
    """Mesa de um jogador: tampo, painel frontal com o losango aceso, monitor, teclado, mouse e objetos."""
    x0, x1 = 1.24, 2.00
    caixa("tampo", ((x0 + x1) / 2, y, .735), (x1 - x0, 1.38, .045), m["madeira2"], .010)
    caixa("painel", (x1 - .035, y, .50), (.03, 1.32, .40), m["preto"], .008)
    for s in (1, -1):
        caixa("pe", (1.62, y + s * .665, .36), (.66, .035, .71), m["aco"], .006)
        grupo(caixa("led", (x1 - .014, y + s * .635, .50), (.012, .012, .36), m["led"], .004), "led")
    grupo(losango((x1 - .012, y, .50), .13, .0075, m["led"]), "led")
    grupo(caixa("ledmesa", (x1 + .004, y, .708), (.008, 1.34, .008), m["led_fraco"], 0), "led")
    # monitor (tela virada para o jogador) e braço
    mx = 1.76
    caixa("mon", (mx, y, 1.045), (.028, .640, .370), m["preto"], .012)
    caixa("moncost", (mx + .026, y, 1.03), (.035, .30, .20), m["preto"], .014)
    grupo(losango((mx + .046, y, 1.04), .048, .0035, m["led"]), "led")
    t = emis("tela%d" % i, cor_tela, 7.0)
    grupo(caixa("tela", (mx - .0155, y, 1.045), (.002, .610, .340), t, 0), "tela")
    caixa("haste", (mx + .02, y, .88), (.035, .05, .26), m["aco"], .008); cil("pe_mon", (mx - .02, y, .762), .11, .010, m["aco"])
    # teclado, mousepad, mouse
    caixa("pad", (1.41, y - .10, .7605), (.31, .86, .005), m["borracha"], .002)
    caixa("tec", (1.40, y + .14, .772), (.135, .38, .018), m["preto"], .006)
    for a in range(5):
        for b in range(13):
            caixa("k", (1.352 + a * .024, y - .028 + b * .028, .785), (.019, .023, .009), m["borracha"] if (a * 7 + b * 3 + i) % 11 else m["branco"], .003, 2)
    grupo(caixa("glowtec", (1.40, y + .14, .7805), (.128, .372, .003), m["led_fraco"], 0), "led")
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1, location=(1.40, y - .27, .765)); o = bpy.context.object
    o.scale = (.058, .032, .030); bpy.ops.object.shade_smooth(); o.data.materials.append(m["preto"])
    rng = random.Random(i * 13 + 5)
    # objetos de cada um: caneca, lata, celular, fone, planta, action figure
    if i in (0, 3): cil("lata", (1.60, y + .50, .82), .030, .12, m["lata1" if i == 0 else "lata2"], v=48, chanfro=.008)
    if i in (0,): cil("lata", (1.50, y + .60, .775), .030, .12, m["lata1"], (math.pi / 2, 0, .5), v=48, chanfro=.008)
    if i in (1, 4):
        torno("caneca", [(.034, 0), (.038, .004), (.038, .088), (.034, .090), (.033, .012), (.001, .010)], (1.56, y + .52, .758), m["branco"])
        tubo([(1.56, y + .555, .83), (1.56, y + .59, .82), (1.56, y + .59, .79), (1.56, y + .555, .78)], .006, m["branco"])
    if i in (2,):
        torno("vasinho", [(.035, 0), (.045, .06), (.040, .06), (.030, .05)], (1.66, y + .52, .758), m["vaso"])
        for k in range(22):
            a = rng.uniform(0, 6.28); r = rng.uniform(.02, .07)
            tubo([(1.66, y + .52, .81), (1.66 + r * .5 * math.cos(a), y + .52 + r * .5 * math.sin(a), .86), (1.66 + r * math.cos(a), y + .52 + r * math.sin(a), .87 + rng.uniform(0, .04))], .004, m["folha"])
    if i in (1, 3): caixa("cel", (1.52, y - .56, .762), (.145, .070, .008), m["preto"], .006, rot=.3)
    if i in (4,): 
        for k in range(3): caixa("livro", (1.60, y - .60, .772 + k * .026), (.20, .14, .024), m[("couro2", "papel", "friso")[k]], .004, rot=.1 * k)
    # gabinete no chão
    caixa("pc", (1.62, y + .52, .27), (.44, .20, .44), m["preto"], .014)
    grupo(caixa("pcl", (1.62, y + .415, .27), (.36, .006, .36), m["led_fraco"], .002), "led")

def montar(so_sala=False):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena = bpy.context.scene
    m = materiais()
    # ------------------------------------------------ casca
    caixa("laje", (L / 2, W / 2, -.17), (L + .5, W + .5, .30), m["laje"], .05)
    caixa("piso", (L / 2 + .02, W / 2 - .02, -.012), (L + .10, W + .10, .024), m["piso"], .004)
    for x in (2.75, 2.81): caixa("filete", (x, W / 2, .0015), (.014, W, .004), m["latao"], 0)
    caixa("filete2", (5.90, 2.72, .0015), (6.16, .014, .004), m["latao"], 0)
    e = .22
    caixa("paredeE", (-e / 2, W / 2 + .11, H / 2), (e, W + .44, H), m["parede"], .02)
    # parede direita com janela: x de 4.55 a 6.75, z de .75 a 2.35
    jx0, jx1, jz0, jz1 = 4.10, 6.10, .92, 2.36
    y = W + e / 2
    for c, t in ((((jx0) / 2, y, H / 2), (jx0, e, H)), (((jx1 + L + .2) / 2, y, H / 2), (L + .2 - jx1, e, H)),
                 (((jx0 + jx1) / 2, y, jz0 / 2), (jx1 - jx0 + .02, e, jz0)), (((jx0 + jx1) / 2, y, (H + jz1) / 2), (jx1 - jx0 + .02, e, H - jz1))):
        caixa("paredeD", c, t, m["parede"], 0)
    for a, b in ((.35, .10), (H - .03, .06)):
        pass
    caixa("rodE", (.012, W / 2, .07), (.024, W, .14), m["friso"], .005); caixa("rodD", (L / 2, W - .012, .07), (L, .024, .14), m["friso"], .005)
    caixa("capE", (-e / 2, W / 2 + .11, H + .015), (e + .03, W + .47, .03), m["friso"], .008); caixa("capD", (L / 2 + .1, W + e / 2, H + .015), (L + .24, e + .03, .03), m["friso"], .008)
    # caixilho e vidro
    for x in (jx0, (jx0 + jx1) / 2, jx1): caixa("cx", (x, W + .07, (jz0 + jz1) / 2), (.05, .09, jz1 - jz0 + .05), m["preto"], .008)
    for z in (jz0, jz1, 1.98): caixa("cx", ((jx0 + jx1) / 2, W + .07, z), (jx1 - jx0 + .05, .09, .045), m["preto"], .008)
    caixa("peitoril", ((jx0 + jx1) / 2, W - .05, jz0 - .02), (jx1 - jx0 + .2, .26, .04), m["madeira"], .008)
    # lá fora: um painel de céu logo atrás do vidro, com prédios em camadas e janelinhas que só acendem à noite
    jl, jh = jx1 - jx0, jz1 - jz0
    o = caixa("ceu", ((jx0 + jx1) / 2, W + .95, .35), (jl + 2.2, .01, 3.0), m["ceu"], 0); grupo(o, "dia"); o.visible_shadow = False; o.visible_diffuse = False
    rng = random.Random(4); jan = emis("jan", (1, .70, .38), 2.2)
    for cam_, (yy, c) in enumerate(((W + .90, (.30, .42, .55)), (W + .80, (.13, .20, .27)))):
        pr = emis("predio%d" % cam_, c, 1.6 - cam_ * .5)
        x = jx0 - 1.0
        while x < jx1 + 1.0:
            lar = rng.uniform(.22, .42); topo = rng.uniform(.75, 1.55) - cam_ * .38
            o = grupo(caixa("pred", (x + lar / 2, yy, topo / 2 - .5), (lar, .01, topo + 1.0), pr, 0), "dia"); o.visible_shadow = False; o.visible_diffuse = False
            for i in range(int(lar / .058)):
                for j in range(int((topo + .4) / .078)):
                    if rng.random() < .40: o = grupo(caixa("j", (x + .030 + i * .058, yy - .008, topo - .06 - j * .078), (.026, .004, .036), jan, 0), "lamp"); o.visible_shadow = False
            x += lar + rng.uniform(.0, .05)
    # ------------------------------------------------ parede esquerda: ripas, LED, bandeira
    for a, b in ((.14, 1.02), (2.12, 4.04), (5.14, 7.80)):
        caixa("feltro", (.012, (a + b) / 2, 1.66), (.022, b - a, 1.90), m["feltro"], .004)
        n = int((b - a) / .075)
        for i in range(n + 1): caixa("ripa", (.045, a + .02 + i * (b - a - .04) / n, 1.66), (.050, .036, 1.88), m["ripa"], .006, 3)
        grupo(caixa("ledp", (.030, (a + b) / 2, 2.635), (.03, b - a, .014), m["led"], 0), "led")
        grupo(caixa("ledb", (.030, (a + b) / 2, .690), (.03, b - a, .014), m["led"], 0), "led")
    grupo(caixa("ledc1", (.03, .10, 1.66), (.02, .014, 1.95), m["led_fraco"], 0), "led")
    # bandeira do clube com ondulação de tecido
    for (yb, larg) in ((1.57, .92), (4.59, .92)):
        n, k = 60, 80; vs, fs = [], []
        for i in range(n + 1):
            for j in range(k + 1):
                u, v = i / n, j / k
                xx = .085 + .020 * math.sin(u * 15 + v * 2.2) * (.35 + v) + .010 * math.sin(u * 31 + v * 5)
                ponta = 0.16 * (1 - abs(2 * u - 1)) * v
                vs.append((xx, yb - larg / 2 + larg * u, 2.55 - (1.42 + ponta) * v))
        for i in range(n):
            for j in range(k):
                a = i * (k + 1) + j; fs.append((a, a + 1, a + k + 2, a + k + 1))
        me = D.meshes.new("band"); me.from_pydata(vs, [], fs); mt = D.materials.get("bandeira") or textura(novo_mat("bandeira", rug=.9, Sheen_Weight=.05), "n", 90, (.014, .110, .060), (.022, .150, .085), relevo=.3)
        me.materials.append(mt); o = D.objects.new("band", me); cena.collection.objects.link(o)
        for p in me.polygons: p.use_smooth = True
        o.modifiers.new("s", "SOLIDIFY").thickness = .006
        tubo([(.09, yb - larg / 2 - .07, 2.57), (.09, yb, 2.572), (.09, yb + larg / 2 + .07, 2.57)], .014, m["latao"])
        for s in (1, -1): cil("pt", (.09, yb + s * (larg / 2 + .08), 2.57), .024, .03, m["latao"], (math.pi / 2, 0, 0), 32)
        cl = D.materials.get("bordado") or novo_mat("bordado", (.62, .80, .68), .6, .1)
        losango((.128, yb, 1.90), .33, .016, cl); losango((.128, yb, 1.90), .17, .010, cl)
    # ------------------------------------------------ postos
    cores = [(.16, .75, .62), (.20, .62, .85), (.24, .80, .50), (.55, .50, .95), (.18, .70, .78)]
    for i, y in enumerate(PY): posto(m, y, cores[i], i)
    # ------------------------------------------------ parede direita: quadro, vitrine, planta
    qx = 2.28
    caixa("moldq", (qx, W - .03, 1.62), (2.75, .05, 1.52), m["madeira"], .012); caixa("quadro", (qx, W - .058, 1.62), (2.62, .012, 1.39), m["quadro"], .003)
    for i in range(8): caixa("g", (qx - 1.12 + i * .32, W - .066, 1.53), (.006, .003, 1.05), m["giz"], 0)
    for j in range(5): caixa("g", (qx, W - .066, 1.005 + j * .2625), (2.24, .003, .006), m["giz"], 0)
    caixa("tit", (qx - .62, W - .066, 2.19), (.95, .003, .055), m["giz"], .001)
    rng = random.Random(9); pq = [novo_mat("pq%d" % i, c, .7) for i, c in enumerate([(.10, .50, .34), (.80, .50, .13), (.16, .36, .70), (.68, .20, .16), (.62, .62, .58)])]
    for i in range(7):
        for j in range(4):
            if rng.random() < .78: caixa("ev", (qx - .96 + i * .32, W - .068, 1.14 + j * .2625), (.24, .006, rng.choice([.07, .11])), pq[rng.choice([0, 0, 1, 2, 2, 3, 4])], .004)
    for (x, z, r) in ((3.46, 2.02, .06), (3.47, 1.66, -.05)): caixa("post", (x, W - .070, z), (.20, .006, .22), m["papel"], .002)
    caixa("lumq", (qx, W - .20, 2.50), (1.7, .05, .045), m["latao"], .012)
    for s in (-.6, .6): tubo([(qx + s, W - .02, 2.44), (qx + s, W - .12, 2.52), (qx + s, W - .20, 2.50)], .010, m["latao"])
    grupo(caixa("lumqe", (qx, W - .20, 2.474), (1.62, .032, .006), m["lamp"], 0), "lamp")
    # vitrine
    vx, vy = 7.05, W - .28
    caixa("vb", (vx, vy, .28), (1.30, .48, .52), m["madeira"], .010); caixa("vt", (vx, vy, 2.27), (1.30, .48, .05), m["preto"], .010)
    caixa("vf", (vx, vy + .225, 1.40), (1.26, .02, 1.72), m["friso"], .002)
    for sx in (-1, 1):
        for sy in (-1, 1): caixa("vc", (vx + sx * .635, vy + sy * .225, 1.40), (.028, .028, 1.74), m["latao"], .004)
        grupo(caixa("vl", (vx + sx * .612, vy + .19, 1.40), (.010, .010, 1.68), m["lamp"], 0), "lamp")
    for z in (.56, 1.12, 1.68): caixa("vs", (vx, vy, z), (1.24, .43, .016), m["vidro"], .003); grupo(caixa("vsl", (vx, vy + .205, z + .012), (1.2, .008, .008), m["lamp_fraca"], 0), "lamp")
    taca = [(.075, 0), (.075, .03), (.055, .045), (.022, .06), (.018, .13), (.035, .15), (.085, .21), (.098, .30), (.096, .345), (.090, .345), (.080, .22), (.02, .17)]
    torno("taca", taca, (vx, vy, 1.695), m["ouro"], 96)
    for s in (1, -1): tubo([(vx + s * .092, vy, 2.02), (vx + s * .155, vy, 2.01), (vx + s * .15, vy, 1.93), (vx + s * .075, vy, 1.89)], .009, m["ouro"])
    for (dx, z, esc, mat) in ((-.38, 1.695, .7, "aco"), (.38, 1.695, .7, "latao"), (-.36, 1.135, .85, "latao"), (.02, 1.135, .7, "aco")): torno("t2", [(r * esc, h * esc) for r, h in taca], (vx + dx, vy, z), m[mat], 64)
    caixa("bcr", (vx + .38, vy, 1.16), (.15, .15, .05), m["preto"], .006)
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=.075, radius2=0, depth=.22, location=(vx + .38, vy, 1.40)); bpy.context.object.data.materials.append(m["cristal"])
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=.075, radius2=0, depth=.11, location=(vx + .38, vy, 1.235), rotation=(math.pi, 0, 0)); bpy.context.object.data.materials.append(m["cristal"])
    for i, (dx, c) in enumerate(((-.42, "couro2"), (-.36, "friso"), (-.30, "papel"), (-.23, "couro2"))): caixa("lv", (vx + dx, vy, .70), (.045, .20, .26 - .02 * i), m[c], .005)
    grupo(losango((vx + .15, vy + .10, .76), .15, .008, m["lamp_fraca"], "y"), "lamp")
    # planta grande
    px, py = 8.40, W - .58
    torno("vaso", [(.17, 0), (.20, .02), (.27, .42), (.28, .46), (.25, .46), (.23, .40), (.01, .38)], (px, py, .10), m["vaso"], 96)
    for i in range(3): a = i * 2.1; tubo([(px + .20 * math.cos(a), py + .20 * math.sin(a), .0), (px + .24 * math.cos(a), py + .24 * math.sin(a), .30)], .012, m["latao"])
    cil("terra", (px, py, .50), .235, .02, m["terra"]); rng = random.Random(3)
    for i in range(26):
        a = i * 2.39996; inc = .35 + (i / 26) * 1.0; comp = rng.uniform(.65, 1.0); lar = rng.uniform(.09, .13); n = 14; vs, fs = [], []
        for j in range(n + 1):
            t = j / n; ang = inc * (t ** 1.2) * 1.35; r = comp * (math.sin(ang) * t); z = .5 + comp * 1.25 * t * math.cos(ang * .75); w = lar * math.sin(math.pi * min(1, .03 + max(0, t - .22) / .78)) ** .75 + .006
            for s in (-1, -.5, 0, .5, 1):
                vs.append((px + r * math.cos(a) - s * w * math.sin(a), py + r * math.sin(a) + s * w * math.cos(a), z + abs(s) * w * .35))
        for j in range(n):
            for s in range(4): b = j * 5 + s; fs.append((b, b + 1, b + 6, b + 5))
        me = D.meshes.new("folha"); me.from_pydata(vs, [], fs); me.materials.append(m["folha"]); o = D.objects.new("folha", me); cena.collection.objects.link(o)
        for p in me.polygons: p.use_smooth = True
        o.modifiers.new("s", "SUBSURF").render_levels = 1
    # ------------------------------------------------ mesa de reunião
    tx, ty = 4.75, 4.75
    caixa("tap", (tx, ty, .010), (4.0, 3.0, .020), m["tapete"], .008)
    for a, b, c, d in ((tx, ty - 1.42, 3.86, .025), (tx, ty + 1.42, 3.86, .025), (tx - 1.92, ty, .025, 2.86), (tx + 1.92, ty, .025, 2.86)): caixa("tapb", (a, b, .0215), (c, d, .003), m["latao"], 0)
    caixa("mr", (tx, ty, .735), (2.35, 1.15, .055), m["madeira"], .018)
    for s in (1, -1): caixa("mrp", (tx + s * .95, ty, .36), (.07, .80, .70), m["aco"], .010)
    for x, y, g in ((tx - .60, ty + .92, -math.pi / 2), (tx + .60, ty + .92, -math.pi / 2), (tx - .62, ty - .92, math.pi / 2 + .12), (tx + .58, ty - .95, math.pi / 2 - .18), (tx + 1.52, ty + .02, math.pi)): poltrona(m, x, y, g)
    caixa("nb", (tx - .1, ty + .1, .770), (.34, .24, .014), m["aco"], .006, rot=.12)
    o = caixa("nbt", (tx - .115, ty + .235, .885), (.34, .010, .23), m["aco"], .006, rot=.12); o.rotation_euler.x = -.25
    o = caixa("nbe", (tx - .113, ty + .226, .885), (.315, .003, .205), emis("nbe", (.35, .75, 1), 3.5), 0, rot=.12); o.rotation_euler.x = -.25; grupo(o, "tela")
    for x, y, r in ((tx + .55, ty - .22, .2), (tx + .62, ty - .18, .5), (tx - .72, ty - .25, -.3)): caixa("pap", (x, y, .7655), (.21, .297, .003), m["papel"], 0, rot=r)
    torno("can", [(.036, 0), (.040, .004), (.040, .09), (.036, .092), (.034, .012), (.001, .010)], (tx + .30, ty + .30, .763), m["branco"])
    # ------------------------------------------------ escritório do gestor
    gx, gy = 7.45, 1.50
    caixa("tap2", (gx, gy + .1, .010), (3.0, 2.5, .020), m["tapete"], .008)
    caixa("mg", (gx, gy, .745), (1.95, .85, .05), m["madeira"], .014); caixa("mgf", (gx, gy - .30, .40), (1.80, .03, .56), m["aco"], .008)
    for s in (1, -1): caixa("mgp", (gx + s * .90, gy, .36), (.05, .78, .72), m["madeira2"], .010)
    grupo(losango((gx, gy - .322, .42), .17, .007, m["led"], "y"), "led")
    cadeira(m, gx + .05, gy + .82, -math.pi / 2, m["couro2"])
    torno("lb", [(.085, 0), (.085, .015), (.02, .03), (.01, .035)], (gx - .72, gy + .12, .77), m["latao"])
    tubo([(gx - .72, gy + .12, .79), (gx - .78, gy + .12, 1.05), (gx - .62, gy + .10, 1.24), (gx - .50, gy + .05, 1.22)], .010, m["latao"])
    o = cil("cup", (gx - .48, gy + .04, 1.18), .085, .10, m["latao"], v=48, raio2=.035); grupo(cil("lamb", (gx - .48, gy + .04, 1.135), .055, .012, m["lamp"], v=32), "lamp")
    caixa("livroc", (gx + .10, gy + .02, .785), (.44, .30, .028), m["couro2"], .008, rot=-.08); caixa("pag", (gx + .10, gy + .02, .803), (.40, .27, .012), m["papel"], .004, rot=-.08); caixa("lomb", (gx + .10, gy + .02, .811), (.006, .27, .002), m["friso"], 0, rot=-.08)
    caixa("pasta", (gx - .32, gy - .12, .785), (.30, .22, .035), m["couro"], .010, rot=.2); caixa("porta", (gx + .72, gy + .15, .81), (.09, .09, .09), m["latao"], .006)
    for i in range(4): tubo([(gx + .70 + i * .013, gy + .14 + (i % 2) * .02, .80), (gx + .69 + i * .02, gy + .13 + (i % 2) * .04, .96)], .004, m[("preto", "latao", "couro2", "branco")[i]])
    # aparador sob a janela: frigobar de latinhas, cafeteira, canecas
    ax, ay = (jx0 + jx1) / 2, W - .27
    caixa("apar", (ax, ay, .43), (1.95, .46, .74), m["madeira"], .012); caixa("apt", (ax, ay, .815), (2.02, .50, .035), m["preto"], .010)
    for s_ in (-1, 1): caixa("app", (ax + s_ * .9, ay, .03), (.06, .40, .06), m["aco"], .005)
    caixa("frv", (ax - .60, ay - .232, .43), (.56, .008, .60), m["preto"], .004); grupo(caixa("frl", (ax - .60, ay - .245, .715), (.50, .010, .010), m["led"], 0), "led")
    for a in range(3):
        caixa("frp", (ax - .60, ay - .262, .155 + a * .19), (.50, .05, .008), m["aco"], .002)
        for b in range(7): cil("lt", (ax - .81 + b * .07, ay - .262, .215 + a * .19), .027, .105, m["lata1" if (a * 2 + b) % 3 else "lata2"], v=32)
    for k in range(2): caixa("pt", (ax + .08 + k * .52, ay - .236, .43), (.48, .016, .62), m["madeira2"], .006); caixa("pux", (ax + .08 + k * .52, ay - .25, .68), (.16, .012, .012), m["latao"], .004)
    caixa("caf", (ax - .55, ay + .02, 1.00), (.26, .28, .34), m["aco"], .035); caixa("caf2", (ax - .55, ay - .14, 1.10), (.20, .10, .09), m["preto"], .02); caixa("caf3", (ax - .55, ay - .15, .842), (.20, .14, .02), m["aco"], .006)
    cn = [(.032, 0), (.037, .004), (.038, .075), (.034, .076), (.032, .012), (.001, .010)]
    torno("cc", cn, (ax - .55, ay - .15, .855), m["branco"])
    for k in range(5): torno("cc", cn, (ax - .22 + .095 * (k % 3), ay + .02 + .10 * (k // 3), .834), m["branco"] if k % 2 else m["lata1"])
    caixa("cxp", (ax + .62, ay + .02, .93), (.34, .26, .19), m["madeira2"], .010); caixa("cxe", (ax + .62, ay - .113, .94), (.16, .004, .07), m["papel"], .001)
    # canto de descanso: dois puffs e uma mesinha com controle
    from pessoas import esculpir, malha, elip, uniao, onda
    m["puff"] = textura(novo_mat("puff", rug=.9), "n", 110, (.016, .115, .066), (.026, .165, .095), relevo=.35)
    def puff(p):
        d = uniao([elip(p, (0, 0, .20), (.41, .41, .22)), elip(p, (-.20, 0, .42), (.21, .30, .27))], .20)
        d = -uniao([-d, elip(p, (.10, 0, .56), (.27, .27, .22))], .12)
        gomo = np.abs(np.sin(np.arctan2(p[..., 1], p[..., 0] + .05) * 3)); return d + .012 * np.exp(-(gomo / .10) ** 2) + onda(p, 14, 2) * .004
    for (x, y, mt, g) in ((3.35, .95, "puff", 1.9), (4.75, .80, "tecido", 1.2)):
        v, f = esculpir(puff, (-.55, -.55, -.03), (.55, .55, .8), .012); v[:, 2] = np.maximum(v[:, 2], .004)
        o = malha("puff", v, f, m[mt]); o.location = (x, y, 0); o.rotation_euler.z = g
    cil("mesinha", (4.10, 1.45, .36), .30, .03, m["madeira"], chanfro=.008); cil("mesp", (4.10, 1.45, .18), .022, .34, m["latao"]); cil("mesb", (4.10, 1.45, .012), .19, .02, m["aco"])
    v, f = esculpir(lambda p: uniao([elip(p, (0, 0, .02), (.07, .035, .02))] + [elip(p, (s_ * .06, -.03, .015), (.026, .045, .020)) for s_ in (1, -1)], .02), (-.12, -.12, -.02), (.12, .08, .06), .004)
    o = malha("ctrl", v, f, m["preto"]); o.location = (4.14, 1.40, .375); o.rotation_euler.z = .6
    torno("cc", cn, (4.00, 1.55, .375), m["lata2"])
    # ------------------------------------------------ luzes
    sol = D.lights.new("sol", "SUN"); sol.energy = 5.5; sol.color = (1, .80, .56); sol.angle = .012
    o = D.objects.new("sol", sol); o.rotation_euler = Vector((-.30, -1.0, -.50)).to_track_quat("-Z", "Y").to_euler(); cena.collection.objects.link(o); o.lightgroup = "dia"
    luz_area("janela", (5.1, W + .35, 1.65), (4.8, 3, .5), 1.95, 210, (.70, .84, 1), "dia", tam2=1.4)
    luz_area("ceuaberto", (6.5, -1.5, 7.5), (4.5, 5, .5), 7.0, 520, (.80, .89, 1), "dia")
    luz_area("frente", (13, -5, 5.0), (4, 5, .8), 5.0, 200, (1, .92, .82), "dia")
    # lâmpadas quentes: trilho sobre os postos, quadro, mesa, vitrine e mesa do gestor
    for y in PY: luz_area("spot", (2.15, y - .35, 2.9), (.95, y, .9), .22, 17, (1, .70, .42), "lamp", "DISK", abre=1.5)
    luz_area("lq", (qx, W - .30, 2.46), (qx, W - .02, 1.5), 1.6, 26, (1, .68, .38), "lamp", tam2=.05)
    luz_area("lm", (tx, ty, 2.19), (tx, ty, 0), 1.6, 62, (1, .72, .44), "lamp", tam2=.06, abre=2.3)
    luz_area("lv", (vx, vy - .05, 2.22), (vx, vy, 0), 1.0, 14, (1, .72, .42), "lamp", tam2=.2)
    luz_area("lg", (gx - .47, gy + .03, 1.12), (gx - .25, gy, .7), .10, 13, (1, .66, .34), "lamp", "DISK")
    luz_area("ambq", (7.5, 1.0, 4.6), (5, 4, 0), 3.5, 48, (1, .78, .56), "lamp")
    luz_area("contra", (-2.5, 4, 5.5), (2, 4, .8), 3.0, 45, (.90, .95, 1), "led")
    for y in PY: luz_area("tl", (1.735, y, 1.045), (.9, y, 1.05), .60, 6.0, cores[PY.index(y)], "tela", tam2=.33)
    # mundo
    w = D.worlds.new("w"); cena.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.5, .62, .85, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .10; w.lightgroup = "dia"
    # câmera
    cd = D.cameras.new("cam"); cd.lens = 78.5; cd.sensor_width = 36; cam = D.objects.new("cam", cd); cena.collection.objects.link(cam)
    alvo = Vector((4.44, 3.90, .52)); az, el, dist = math.radians(-45), math.radians(33), 35.0
    cam.location = alvo + Vector((math.cos(el) * math.cos(az), math.cos(el) * math.sin(az), math.sin(el))) * dist
    cam.rotation_euler = (alvo - cam.location).to_track_quat("-Z", "Y").to_euler(); cena.camera = cam
    return cena, m

def elenco(m):
    """Os cinco titulares e o técnico."""
    P = []
    clube, cinza, preto = (.020, .165, .085), (.13, .14, .15), (.018, .020, .024)
    cfg = [
        dict(nome="p0", pele=(.38, .185, .115), roupa=clube, cab=(.012, .009, .008), calca=(.030, .034, .045), cabelo="cacheado", manga="curta", corpo=1.10),
        dict(nome="p1", pele=(.70, .41, .31), roupa=preto, cab=(.070, .034, .016), calca=(.10, .10, .11), cabelo="baguncado", manga="longa", corpo=.96, oculos=True),
        dict(nome="p2", pele=(.68, .385, .285), roupa=clube, cab=(.020, .013, .010), calca=(.024, .026, .032), cabelo="longo", manga="longa", corpo=.92, mulher=True),
        dict(nome="p3", pele=(.76, .47, .37), roupa=(.44, .46, .45), cab=(.26, .13, .045), calca=(.030, .036, .055), cabelo="lateral", manga="curta", corpo=1.02),
        dict(nome="p4", pele=(.185, .085, .052), roupa=clube, cab=(.010, .009, .009), calca=(.12, .11, .10), cabelo="curto", manga="longa", corpo=1.06, bone=True),
    ]
    for i, c in enumerate(cfg):
        mp = mats_pessoa(m, c["pele"], c["roupa"], c["cab"], c["calca"], {3: (.020, .165, .085), 4: (.60, .62, .60)}.get(i, (.62, .74, .67)), iris=[(.07, .03, .015), (.05, .13, .22), (.10, .20, .09), (.06, .16, .16), (.05, .022, .012)][i])
        cadeira(m, PX - .02, PY[i], 0.0, m["led"] if False else None)
        P.append(Pessoa(c["nome"], (PX, PY[i], 0), mp, c["cabelo"], c["manga"], c["corpo"], c.get("mulher", False), True, semente=i + 1, oculos=c.get("oculos", False), bone=c.get("bone", False)))
    mp = mats_pessoa(m, (.55, .33, .22), (.045, .055, .075), (.10, .095, .09), (.050, .045, .040), (.12, .14, .17), (.06, .035, .02))
    t = Pessoa("tec", (2.72, 7.02, 0), mp, "curto", "longa", 1.08, False, False, pe=True, giro=math.radians(-62), semente=9)
    t.tablet = caixa("tablet", (0, 0, 0), (.17, .24, .010), m["preto"], .008); t.tela_tab = grupo(caixa("tabt", (0, 0, 0), (.150, .215, .002), emis("tabt", (.45, .80, 1), 2.2), 0), "tela")
    P.append(t)
    return P

def congelar(P):
    """Aplica modificadores e junta tudo que não se mexe, por material e grupo de luz: a cena sobe muito mais rápido a cada quadro."""
    moveis = set()
    for p in P:
        moveis |= {x[0].name for x in p.partes} | {o.name for o in p.cab}
        if hasattr(p, "tablet"): moveis |= {p.tablet.name, p.tela_tab.name}
    dg = bpy.context.evaluated_depsgraph_get(); balde = {}
    for o in list(D.objects):
        if o.type not in ("MESH", "CURVE"): continue
        if o.name in moveis:
            if o.modifiers or o.type == "CURVE":
                me = D.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg)
                n = D.objects.new(o.name + "_m", me); n.matrix_world = o.matrix_world.copy(); n.lightgroup = o.lightgroup; bpy.context.scene.collection.objects.link(n)
                for p in P: p.cab = [n if c == o else c for c in p.cab]
                if getattr(P[-1], "tablet", None) == o: P[-1].tablet = n
                D.objects.remove(o)
            continue
        e = o.evaluated_get(dg); me = D.meshes.new_from_object(e, depsgraph=dg)
        if not len(me.polygons): D.objects.remove(o); continue
        # textura procedural usa coordenada do objeto: guarda-a como UV-3D antes de juntar
        co = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get("co", co)
        at = me.attributes.new("obj_co", "FLOAT_VECTOR", "POINT"); at.data.foreach_set("vector", co)
        me.transform(o.matrix_world)
        ch = (o.active_material.name, o.lightgroup, o.visible_shadow, o.visible_diffuse); balde.setdefault(ch, []).append(me); D.objects.remove(o)
    for (mat, lg, vs, vd), ms in balde.items():
        obs = []
        for me in ms:
            o = D.objects.new("fixo_" + mat, me); bpy.context.scene.collection.objects.link(o); obs.append(o)
        if len(obs) > 1:
            with bpy.context.temp_override(active_object=obs[0], object=obs[0], selected_objects=obs, selected_editable_objects=obs): bpy.ops.object.join()
        o = obs[0]; o.lightgroup = lg; o.visible_shadow = vs; o.visible_diffuse = vd
        for n in list(D.materials[mat].node_tree.nodes):
            if n.type == "TEX_COORD" and n.outputs["Object"].is_linked:
                a = D.materials[mat].node_tree.nodes.new("ShaderNodeAttribute"); a.attribute_name = "obj_co"
                for l in list(n.outputs["Object"].links): D.materials[mat].node_tree.links.new(a.outputs["Vector"], l.to_socket)
    for p in P: p.base_cab = p.base_cab  # as peças rígidas mantêm a base original
