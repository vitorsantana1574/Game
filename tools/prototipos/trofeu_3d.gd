extends SceneTree
## Protótipo: troféus em 3D em tempo real, no renderizador Compatibility (o mesmo da versão de navegador).
## Modelos montados em código (perfil girado), só para avaliar luz, metal, cristal e giro.
## Os modelos finais viriam do Blender (.glb).
## Uso: xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 \
##        -s res://tools/prototipos/trofeu_3d.gd -- /pasta/de/saida [nacional|regional]

const FPS: int = 30

var _pasta: String
var _qual: String = "nacional"
var _pivo: Node3D
var _cristal: Node3D
var _luz_cristal: OmniLight3D
var _brilhos: CPUParticles3D
var _titulo: Label
var _subtitulo: Label
var _premio: Label
var _faixa: ColorRect


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_pasta = args[0] if args.size() > 0 else "/tmp/trofeu_3d"
	if args.size() > 1:
		_qual = args[1]
	DirAccess.make_dir_recursive_absolute(_pasta)
	_executar.call_deferred()


func _executar() -> void:
	root.size = Vector2i(1280, 720)
	_montar_cena()
	if OS.get_environment("UNICO") != "":
		# Um quadro só, com fundo transparente (para montar em maquetes).
		root.transparent_bg = true
		for c: Node in root.get_children():
			if c is CanvasLayer:
				c.visible = false
		var t: float = float(OS.get_environment("UNICO"))
		for i: int in range(int(t * FPS) + 1):
			_animar(float(i) / FPS)
		await process_frame
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/unico.png" % _pasta)
		quit()
		return
	var total: int = int(OS.get_environment("QUADROS")) if OS.get_environment("QUADROS") != "" else FPS * (7 if _qual == "nacional" else 5)
	for quadro: int in range(total):
		_animar(float(quadro) / FPS)
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png("%s/q_%04d.png" % [_pasta, quadro])
	quit()


# ---------------------------------------------------------------- cena

func _montar_cena() -> void:
	var mundo: Node3D = Node3D.new()
	root.add_child(mundo)

	var ambiente: Environment = Environment.new()
	var ceu: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	# O céu só ilumina e reflete no metal (faixa clara no horizonte, como um estúdio); o fundo vem da camada 2D.
	ceu.sky_top_color = Color(0.06, 0.12, 0.25)
	ceu.sky_horizon_color = Color(0.85, 0.92, 1.0)
	ceu.ground_horizon_color = Color(0.35, 0.5, 0.75)
	ceu.ground_bottom_color = Color(0.02, 0.03, 0.06)
	ceu.sky_curve = 0.25
	ceu.ground_curve = 0.1
	ceu.sun_angle_max = 20.0
	var sky: Sky = Sky.new()
	sky.sky_material = ceu
	ambiente.background_mode = Environment.BG_CLEAR_COLOR if OS.get_environment("UNICO") != "" else Environment.BG_CANVAS
	ambiente.sky = sky
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	ambiente.ambient_light_energy = 0.45
	ambiente.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_exposure = 1.05
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.9
	ambiente.glow_bloom = 0.08
	ambiente.glow_hdr_threshold = 0.9
	var we: WorldEnvironment = WorldEnvironment.new()
	we.environment = ambiente
	mundo.add_child(we)

	var camera: Camera3D = Camera3D.new()
	camera.fov = 32.0
	camera.position = Vector3(-1.1, 1.45, 6.4)
	mundo.add_child(camera)
	camera.look_at(Vector3(-1.1, 1.15, 0.0))
	_montar_fundo()

	var chave: DirectionalLight3D = DirectionalLight3D.new()
	chave.rotation_degrees = Vector3(-35, 35, 0)
	chave.light_energy = 1.6
	chave.light_color = Color(1.0, 0.95, 0.88)
	chave.shadow_enabled = true
	mundo.add_child(chave)
	for dados: Array in [[Vector3(-2.2, 2.4, -1.5), Color(0.35, 0.6, 1.0), 6.0], [Vector3(2.2, 1.6, -1.2), Color(0.5, 0.75, 1.0), 5.0], [Vector3(0, 0.4, 2.5), Color(1, 1, 1), 1.2]]:
		var luz: OmniLight3D = OmniLight3D.new()
		luz.position = dados[0]
		luz.light_color = dados[1]
		luz.light_energy = dados[2]
		luz.omni_range = 7.0
		mundo.add_child(luz)

	# Pedestal.
	var pedestal: MeshInstance3D = MeshInstance3D.new()
	var cil: CylinderMesh = CylinderMesh.new()
	cil.top_radius = 0.62
	cil.bottom_radius = 0.66
	cil.height = 0.4
	cil.radial_segments = 48
	pedestal.mesh = cil
	pedestal.position = Vector3(0, -0.2, 0)
	pedestal.material_override = _material(Color(0.05, 0.08, 0.14), 0.3, 0.35)
	mundo.add_child(pedestal)
	var aro: MeshInstance3D = MeshInstance3D.new()
	var toro: TorusMesh = TorusMesh.new()
	toro.inner_radius = 0.61
	toro.outer_radius = 0.635
	toro.rings = 64
	aro.mesh = toro
	aro.material_override = _emissivo(Color(0.35, 0.65, 1.0), 3.0)
	mundo.add_child(aro)

	_pivo = Node3D.new()
	_pivo.scale = Vector3.ONE * 1.3
	mundo.add_child(_pivo)
	if _qual == "nacional":
		_montar_nacional()
	else:
		_montar_regional()

	_brilhos = CPUParticles3D.new()
	_brilhos.amount = 90
	_brilhos.lifetime = 2.6
	_brilhos.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_brilhos.emission_sphere_radius = 1.1
	_brilhos.position = Vector3(0, 1.5, 0)
	_brilhos.direction = Vector3.UP
	_brilhos.spread = 30.0
	_brilhos.gravity = Vector3(0, 0.05, 0)
	_brilhos.initial_velocity_min = 0.05
	_brilhos.initial_velocity_max = 0.2
	_brilhos.scale_amount_min = 0.5
	_brilhos.scale_amount_max = 1.2
	var ponto: SphereMesh = SphereMesh.new()
	ponto.radius = 0.008
	ponto.height = 0.016
	ponto.material = _emissivo(Color(0.6, 0.85, 1.0) if _qual == "nacional" else Color(1.0, 0.85, 0.5), 6.0)
	_brilhos.mesh = ponto
	_brilhos.emitting = false
	mundo.add_child(_brilhos)

	_montar_texto()


func _montar_nacional() -> void:
	var prata: StandardMaterial3D = _material(Color(0.92, 0.94, 0.98), 1.0, 0.14)
	var pedra: StandardMaterial3D = _material(Color(0.06, 0.08, 0.12), 0.2, 0.3)
	# Base octogonal em dois degraus.
	_peca(_prisma(0.48, 0.12, 8), pedra, Vector3(0, 0.06, 0))
	_peca(_prisma(0.40, 0.08, 8), prata, Vector3(0, 0.16, 0))
	# Haste girada.
	_peca(_torno([Vector2(0.0, 0.2), Vector2(0.16, 0.2), Vector2(0.10, 0.28), Vector2(0.06, 0.45), Vector2(0.07, 0.70), Vector2(0.13, 0.78), Vector2(0.0, 0.80)], 40), prata, Vector3.ZERO)
	# Três lâminas que sobem abrindo, como pétalas de metal.
	for i: int in range(3):
		var lamina: MeshInstance3D = _peca(_lamina(), prata, Vector3.ZERO)
		lamina.rotation_degrees = Vector3(0, i * 120.0 + 30.0, 0)
	# Aro que segura o cristal.
	var aro: MeshInstance3D = MeshInstance3D.new()
	var toro: TorusMesh = TorusMesh.new()
	toro.inner_radius = 0.33
	toro.outer_radius = 0.355
	toro.rings = 64
	aro.mesh = toro
	aro.material_override = prata
	aro.rotation_degrees = Vector3(90, 0, 0)
	aro.position = Vector3(0, 1.45, 0)
	_pivo.add_child(aro)
	# Cristal flutuante.
	_cristal = Node3D.new()
	_cristal.position = Vector3(0, 1.45, 0)
	_pivo.add_child(_cristal)
	var vidro: StandardMaterial3D = StandardMaterial3D.new()
	vidro.albedo_color = Color(0.30, 0.55, 1.0, 0.78)
	vidro.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vidro.metallic = 0.4
	vidro.roughness = 0.04
	vidro.emission_enabled = true
	vidro.emission = Color(0.15, 0.40, 1.0)
	vidro.emission_energy_multiplier = 1.6
	vidro.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lado: float in [1.0, -1.0]:
		var ponta: MeshInstance3D = MeshInstance3D.new()
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.2
		cone.height = 0.34 if lado > 0 else 0.26
		cone.radial_segments = 6
		cone.rings = 1
		ponta.mesh = cone
		ponta.material_override = vidro
		ponta.position = Vector3(0, lado * cone.height * 0.5, 0)
		if lado < 0:
			ponta.rotation_degrees = Vector3(180, 0, 0)
		_cristal.add_child(ponta)
	_luz_cristal = OmniLight3D.new()
	_luz_cristal.light_color = Color(0.4, 0.65, 1.0)
	_luz_cristal.omni_range = 2.2
	_cristal.add_child(_luz_cristal)


func _montar_regional() -> void:
	var ouro: StandardMaterial3D = _material(Color(1.0, 0.74, 0.34), 1.0, 0.22)
	var pedra: StandardMaterial3D = _material(Color(0.05, 0.09, 0.07), 0.2, 0.3)
	_peca(_prisma(0.42, 0.14, 8), pedra, Vector3(0, 0.07, 0))
	_peca(_torno([Vector2(0.0, 0.14), Vector2(0.30, 0.14), Vector2(0.26, 0.2), Vector2(0.12, 0.26), Vector2(0.07, 0.42), Vector2(0.06, 0.62), Vector2(0.12, 0.70), Vector2(0.30, 0.78), Vector2(0.44, 0.95), Vector2(0.52, 1.20), Vector2(0.55, 1.36), Vector2(0.52, 1.37), Vector2(0.48, 1.22), Vector2(0.40, 1.0), Vector2(0.24, 0.84), Vector2(0.0, 0.80)], 56), ouro, Vector3.ZERO)
	for lado: float in [1.0, -1.0]:
		var alca: MeshInstance3D = MeshInstance3D.new()
		var toro: TorusMesh = TorusMesh.new()
		toro.inner_radius = 0.17
		toro.outer_radius = 0.22
		toro.rings = 32
		toro.ring_segments = 12
		alca.mesh = toro
		alca.material_override = ouro
		alca.rotation_degrees = Vector3(90, 0, 0)
		alca.position = Vector3(lado * 0.56, 1.08, 0)
		_pivo.add_child(alca)
	_cristal = Node3D.new()
	_cristal.position = Vector3(0, 1.5, 0)
	_pivo.add_child(_cristal)
	var joia: StandardMaterial3D = _material(Color(0.2, 0.85, 0.55), 0.3, 0.05)
	joia.emission_enabled = true
	joia.emission = Color(0.1, 0.7, 0.4)
	joia.emission_energy_multiplier = 1.2
	for lado: float in [1.0, -1.0]:
		var ponta: MeshInstance3D = MeshInstance3D.new()
		var cone: CylinderMesh = CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.1
		cone.height = 0.16
		cone.radial_segments = 6
		ponta.mesh = cone
		ponta.material_override = joia
		ponta.position = Vector3(0, lado * 0.08, 0)
		if lado < 0:
			ponta.rotation_degrees = Vector3(180, 0, 0)
		_cristal.add_child(ponta)
	_luz_cristal = OmniLight3D.new()
	_luz_cristal.light_color = Color(1.0, 0.85, 0.55)
	_luz_cristal.omni_range = 2.0
	_cristal.add_child(_luz_cristal)


func _montar_fundo() -> void:
	var fundo: CanvasLayer = CanvasLayer.new()
	fundo.layer = -1
	root.add_child(fundo)
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.10, 0.22, 0.45) if _qual == "nacional" else Color(0.16, 0.20, 0.30))
	grad.set_color(1, Color(0.01, 0.02, 0.06))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.67, 0.42)
	tex.fill_to = Vector2(1.25, 1.05)
	tex.width = 960
	tex.height = 540
	var r: TextureRect = TextureRect.new()
	r.texture = tex
	r.size = Vector2(1920, 1080)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.add_child(r)


func _montar_texto() -> void:
	var camada: CanvasLayer = CanvasLayer.new()
	root.add_child(camada)
	_faixa = ColorRect.new()
	_faixa.position = Vector2(120, 408)
	_faixa.size = Vector2(5, 190)
	_faixa.color = Color(0.45, 0.72, 1.0) if _qual == "nacional" else Color(1.0, 0.78, 0.4)
	camada.add_child(_faixa)
	_titulo = _rotulo(camada, "LIGA NACIONAL" if _qual == "nacional" else "LIGA REGIONAL", 34, Vector2(148, 400), Color(0.62, 0.8, 1.0) if _qual == "nacional" else Color(1.0, 0.84, 0.55))
	_subtitulo = _rotulo(camada, "Campeã do ano 1", 84, Vector2(144, 446), Color(1, 1, 1))
	_premio = _rotulo(camada, "Vale Rift Beta  ·  R$ 40.000" if _qual == "nacional" else "Vale Rift Beta  ·  R$ 15.000", 32, Vector2(148, 560), Color(0.8, 0.86, 0.95))


func _rotulo(pai: Node, texto: String, tamanho: int, pos: Vector2, cor: Color) -> Label:
	var r: Label = Label.new()
	r.text = texto
	r.position = pos
	r.add_theme_font_size_override("font_size", tamanho)
	r.add_theme_color_override("font_color", cor)
	r.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	r.add_theme_constant_override("shadow_offset_y", 2)
	pai.add_child(r)
	return r


# ---------------------------------------------------------------- animação

func _animar(t: float) -> void:
	# Entrada (0 a 1,4 s): o troféu sobe do pedestal e o cristal acende; depois gira devagar.
	var entrada: float = clampf(t / 1.4, 0.0, 1.0)
	var suave: float = 1.0 - pow(1.0 - entrada, 3.0)
	_pivo.position = Vector3(0, lerpf(-1.5, 0.0, suave), 0)
	_pivo.rotation.y = lerpf(-1.2, 0.0, suave) + maxf(t - 1.4, 0.0) * 0.55
	_cristal.position.y = (1.45 if _qual == "nacional" else 1.5) + sin(t * 2.0) * 0.035
	_cristal.rotation.y = -t * 1.1
	var acende: float = clampf((t - 1.0) / 0.8, 0.0, 1.0)
	_luz_cristal.light_energy = acende * (2.5 + sin(t * 3.0) * 0.4)
	_brilhos.emitting = t > 1.2
	# Texto entra deslizando depois do troféu.
	var texto: float = clampf((t - 1.2) / 0.6, 0.0, 1.0)
	var t3: float = 1.0 - pow(1.0 - texto, 3.0)
	for i: int in range(3):
		var r: Label = [_titulo, _subtitulo, _premio][i]
		var atraso: float = clampf((t - 1.2 - i * 0.08) / 0.6, 0.0, 1.0)
		var a: float = 1.0 - pow(1.0 - atraso, 3.0)
		r.modulate.a = a
		r.position.x = (148.0 if i != 1 else 144.0) - (1.0 - a) * 60.0
	_faixa.size.y = 190.0 * t3


# ---------------------------------------------------------------- malhas

func _material(cor: Color, metal: float, rugosidade: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = rugosidade
	m.metallic_specular = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _emissivo(cor: Color, energia: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = energia
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _peca(malha: Mesh, material: Material, pos: Vector3) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = material
	mi.position = pos
	_pivo.add_child(mi)
	return mi


func _prisma(raio: float, altura: float, lados: int) -> Mesh:
	var c: CylinderMesh = CylinderMesh.new()
	c.top_radius = raio * 0.94
	c.bottom_radius = raio
	c.height = altura
	c.radial_segments = lados
	c.rings = 1
	return c


## Gira um perfil (x = raio, y = altura) em volta do eixo vertical, com normais calculadas do perfil.
func _torno(perfil: Array, segmentos: int) -> Mesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normais: Array[Vector2] = []
	for i: int in range(perfil.size()):
		var antes: Vector2 = perfil[maxi(i - 1, 0)]
		var depois: Vector2 = perfil[mini(i + 1, perfil.size() - 1)]
		var tangente: Vector2 = (depois - antes).normalized()
		normais.append(Vector2(tangente.y, -tangente.x))
	for s: int in range(segmentos):
		var a0: float = TAU * s / segmentos
		var a1: float = TAU * (s + 1) / segmentos
		for i: int in range(perfil.size() - 1):
			var p: Array = [perfil[i], perfil[i + 1]]
			var n: Array = [normais[i], normais[i + 1]]
			var quad: Array = [[0, a0], [1, a0], [1, a1], [0, a0], [1, a1], [0, a1]]
			for v: Array in quad:
				var pp: Vector2 = p[v[0]]
				var nn: Vector2 = n[v[0]]
				var ang: float = v[1]
				st.set_normal(Vector3(nn.x * cos(ang), nn.y, nn.x * sin(ang)).normalized())
				st.add_vertex(Vector3(pp.x * cos(ang), pp.y, pp.x * sin(ang)))
	return st.commit()


## Lâmina curva e afilada que sai da haste e abre para cima.
func _lamina() -> Mesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos: int = 24
	var anel: Array = []
	for i: int in range(passos + 1):
		var u: float = float(i) / passos
		var y: float = lerpf(0.65, 1.95, u)
		var raio: float = 0.08 + sin(u * PI * 0.85) * 0.42
		var largura: float = 0.16 * (1.0 - u * 0.92)
		var centro: Vector3 = Vector3(raio, y, 0)
		anel.append([centro + Vector3(0, 0, -largura), centro + Vector3(0.02, 0, 0), centro + Vector3(0, 0, largura)])
	for i: int in range(passos):
		for j: int in range(2):
			var a: Vector3 = anel[i][j]
			var b: Vector3 = anel[i][j + 1]
			var c: Vector3 = anel[i + 1][j + 1]
			var d: Vector3 = anel[i + 1][j]
			var normal: Vector3 = (b - a).cross(d - a).normalized()
			for v: Vector3 in [a, b, c, a, c, d]:
				st.set_normal(normal)
				st.add_vertex(v)
	return st.commit()
