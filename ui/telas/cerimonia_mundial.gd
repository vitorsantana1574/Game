extends Control
## Cerimônia de campeão do Mundial (maquete Mundial_Campeao, 18/12): arena com o globo, confete caindo,
## troféu girando, campeão, MVP e o que muda no clube. Abre quando a sua equipe vence a final.

signal fechada
signal abrir_mundial

const V = preload("res://ui/componentes/estilo_liga.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const Bandeiras = preload("res://ui/componentes/bandeira_da_carreira.gd")
const Escudo = preload("res://ui/componentes/escudo_mundial.gd")
const OURO_SHADER: Shader = preload("res://ui/componentes/ouro_brilhante.gdshader")
const ArenaPrisma = preload("res://ui/componentes/arena_prisma.gd")
const PADRAO: Texture2D = preload("res://assets/sprites/liga/clubes/bandeira_padrao.webp")

const FUNDO: Color = Color("#07050F")
const PAINEL: Color = Color("#100C22")
const BORDA: Color = Color("#2E2752")
const BORDA_OURO: Color = Color("#6B5220")
const OURO: Color = Color("#F2C46B")
const OURO_CLARO: Color = Color("#FFE2A3")
const PRISMA: Color = Color("#C9BEFF")
const TEXTO: Color = Color("#EEEAFF")
const SUAVE: Color = Color("#B0A8D8")
const PASSOU: Color = Color("#5BE39A")
const CONFETE: Array[Color] = [Color("#F2C46B"), Color("#FFE2A3"), Color("#C9BEFF"), Color("#FFFFFF"), Color("#9FE7FF")]

## Item de `Jogo.historico_mundial()` (o resumo do sinal `mundial_encerrado`).
var resumo: Dictionary
var _leve: bool
var _continuar: Button


func _ready() -> void:
	theme = Tema.criar(true)
	mouse_filter = MOUSE_FILTER_STOP
	_leve = Movimento.reduzido()
	var fundo: ColorRect = ColorRect.new()
	fundo.color = FUNDO
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var arena: ArenaPrisma = ArenaPrisma.new()
	add_child(arena)
	arena.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cobertura([Color(FUNDO, 0.89), Color(FUNDO, 0.56), Color(FUNDO, 0.14),
		Color(FUNDO, 0.55), Color(FUNDO, 0.92)], [0.0, 0.28, 0.51, 0.74, 1.0])
	_confete()
	var margem: MarginContainer = MarginContainer.new()
	for lado: String in ["left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 80)
	for lado: String in ["top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 40)
	add_child(margem)
	margem.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var linha: BoxContainer = V.linha(margem, 30)
	_lado_campeao(linha)
	var palco: Control = Control.new()
	palco.size_flags_horizontal = SIZE_EXPAND_FILL
	palco.mouse_filter = MOUSE_FILTER_IGNORE
	linha.add_child(palco)
	_trofeu(palco)
	_lado_clube(linha)
	_continuar.grab_focus()


func _lado_campeao(pai: Node) -> void:
	var coluna: BoxContainer = V.linha(pai, 16, true)
	coluna.custom_minimum_size.x = 545
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	var ano: int = int(resumo.get("ano", 0))
	V.rotulo(coluna, "MUNDIAL PRISMA  ·  ANO %d" % ano, 16, OURO_CLARO)
	var titulo: Label = V.rotulo(coluna, "CAMPEÃO\nMUNDIAL", 110, Color.WHITE)
	titulo.add_theme_constant_override("line_spacing", -26)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = OURO_SHADER
	material.set_shader_parameter("parado", _leve)
	material.set_shader_parameter("ciclo", 3.5)
	titulo.material = material
	titulo.resized.connect(func() -> void: material.set_shader_parameter("tamanho", titulo.size))
	var campeao: Dictionary = resumo.get("campeao", {})
	var time: BoxContainer = V.linha(coluna, 16)
	var brasao: Texture2D = _brasao()
	if brasao:
		V.imagem(time, brasao, Vector2(88, 88))
	else:
		var escudo: Escudo = Escudo.new()
		escudo.name = "EscudoCampeao"
		escudo.cor = Color.from_string(str(campeao.get("cor", "")), PRISMA)
		escudo.sigla = str(campeao.get("sigla", "?"))
		escudo.custom_minimum_size = Vector2(88, 88)
		escudo.mouse_filter = MOUSE_FILTER_IGNORE
		time.add_child(escudo)
	var nomes: BoxContainer = V.linha(time, 4, true)
	nomes.alignment = BoxContainer.ALIGNMENT_CENTER
	nomes.size_flags_horizontal = SIZE_EXPAND_FILL
	V.texto_longo(nomes, str(campeao.get("nome", "")), 43, TEXTO)
	var sua_equipe: bool = bool(campeao.get("eh_jogador", false))
	var subtitulo: String = _frase_titulo() if sua_equipe else str(resumo.get("campeao_regiao", ""))
	V.texto_longo(nomes, subtitulo, 17, PRISMA)
	var placar: String = _placar_final()
	if not placar.is_empty():
		var caixa: PanelContainer = _painel(coluna, Color(PAINEL, 0.85), BORDA, 14)
		V.texto_longo(caixa, placar, 19, TEXTO)
	if not _leve:
		_entrar(coluna, 0.12)


func _trofeu(palco: Control) -> void:
	var halo: TextureRect = TextureRect.new()
	var luz: GradientTexture2D = GradientTexture2D.new()
	luz.gradient = Gradient.new()
	luz.gradient.colors = PackedColorArray([Color(1.0, 0.86, 0.58, 0.38), Color(0.66, 0.5, 1.0, 0.16), Color(0.4, 0.3, 1.0, 0.0)])
	luz.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	luz.fill = GradientTexture2D.FILL_RADIAL
	luz.fill_from = Vector2(0.5, 0.5)
	luz.fill_to = Vector2(1.0, 0.5)
	halo.texture = luz
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.mouse_filter = MOUSE_FILTER_IGNORE
	palco.add_child(halo)
	halo.anchor_left = 0.5
	halo.anchor_right = 0.5
	halo.anchor_top = 0.5
	halo.anchor_bottom = 0.5
	halo.offset_left = -340.0
	halo.offset_right = 340.0
	halo.offset_top = -340.0
	halo.offset_bottom = 340.0
	halo.pivot_offset = Vector2(340, 340)
	var textura: Texture2D = load("res://assets/sprites/mundial/trofeu_mundial_cerimonia.webp")
	var giro: TextureRect = V.imagem(palco, textura, Vector2.ZERO)
	giro.name = "TrofeuEmAltaResolucao"
	giro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	giro.offset_top = 10.0
	giro.offset_bottom = -10.0
	if _leve:
		return
	var respiro: Tween = halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	respiro.tween_property(halo, "scale", Vector2.ONE * 1.07, 2.25).from(Vector2.ONE * 0.94)
	respiro.parallel().tween_property(halo, "modulate:a", 1.0, 2.25).from(0.65)
	respiro.tween_property(halo, "scale", Vector2.ONE * 0.94, 2.25)
	respiro.parallel().tween_property(halo, "modulate:a", 0.65, 2.25)
	giro.resized.connect(func() -> void: giro.pivot_offset = giro.size * 0.5)
	var balanco: Tween = giro.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	balanco.tween_property(giro, "rotation_degrees", 1.6, 2.4).from(-1.6)
	balanco.tween_property(giro, "rotation_degrees", -1.6, 2.4)
	giro.modulate.a = 0.0
	var duracao: float = 0.72 / Movimento.velocidade()
	var entrada: Tween = Movimento.criar(giro).set_parallel(true)
	entrada.tween_property(giro, "modulate:a", 1.0, duracao)
	entrada.tween_property(giro, "offset_top", 10.0, duracao).from(34.0)
	entrada.tween_property(giro, "offset_bottom", -10.0, duracao).from(14.0)


func _lado_clube(pai: Node) -> void:
	var coluna: BoxContainer = V.linha(pai, 18, true)
	coluna.custom_minimum_size.x = 440
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	var mvp: Dictionary = resumo.get("mvp", {})
	if not mvp.is_empty():
		var cartao: PanelContainer = _painel(coluna, Color("#2A2010"), BORDA_OURO, 22)
		var dados: BoxContainer = V.linha(cartao, 12, true)
		V.rotulo(dados, "MVP DO MUNDIAL", 13, OURO_CLARO)
		var nome: BoxContainer = V.linha(dados, 16)
		var inicial: PanelContainer = _painel(nome, Color("#2B2458"), OURO, 0)
		inicial.custom_minimum_size = Vector2(80, 80)
		var letra: Label = V.rotulo(inicial, str(mvp.get("apelido", "?")).left(1).to_upper(), 40, OURO_CLARO)
		letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var textos: BoxContainer = V.linha(nome, 2, true)
		textos.alignment = BoxContainer.ALIGNMENT_CENTER
		V.rotulo(textos, str(mvp.get("apelido", "")), 36, TEXTO)
		V.rotulo(textos, "%s · %s" % [SistemaClube.nome_posicao(str(mvp.get("posicao", "meio"))).capitalize(), str(mvp.get("time", {}).get("nome", ""))], 14, SUAVE)
		var numeros: BoxContainer = V.linha(dados, 10)
		for item: Array in [[_decimal(mvp.get("nota_media", 0)), "nota média", OURO_CLARO], [str(int(mvp.get("destaques", 0))), "destaques", TEXTO], [str(int(mvp.get("jogos", 0))), "jogos", TEXTO]]:
			var quadro: PanelContainer = _painel(numeros, Color(0, 0, 0, 0.25), Color.TRANSPARENT, 10)
			quadro.size_flags_horizontal = SIZE_EXPAND_FILL
			var pilha: BoxContainer = V.linha(quadro, 0, true)
			var valor: Label = V.rotulo(pilha, item[0], 30, item[2])
			valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var legenda: Label = V.rotulo(pilha, item[1], 12, SUAVE)
			legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if str(resumo.get("seu_resultado", "")) == "campeao":
		var clube: PanelContainer = _painel(coluna, Color(PAINEL, 0.9), BORDA, 22)
		var corpo: BoxContainer = V.linha(clube, 10, true)
		V.rotulo(corpo, "CONQUISTA DO CLUBE", 13, PRISMA)
		var premio: int = int(Jogo.estado_mundial().get("premios", {}).get("campeao", 0))
		_linha(corpo, "Prêmio do Mundial", "+ " + V.moeda(premio), 30)
		var fas: int = int(Jogo.resumo_carreira().get("fas", 0))
		_linha(corpo, "Fãs do clube", V.inteiro(fas), 19)
	var botoes: BoxContainer = V.linha(coluna, 10)
	var ver: Button = _botao(botoes, "Ver o Mundial", func() -> void: abrir_mundial.emit(), false)
	ver.size_flags_horizontal = SIZE_EXPAND_FILL
	_continuar = _botao(coluna, "Continuar", func() -> void: fechada.emit(), true)
	_continuar.name = "ContinuarCerimonia"
	_continuar.custom_minimum_size.y = 54
	if not _leve:
		_entrar(coluna, 0.30)


func _linha(pai: Node, titulo: String, valor: String, tamanho: int) -> void:
	var linha: BoxContainer = V.linha(pai, 10)
	V.rotulo(linha, titulo, 16, TEXTO, true).size_flags_vertical = SIZE_SHRINK_CENTER
	V.rotulo(linha, valor, tamanho, PASSOU)


func _confete() -> void:
	if _leve:
		return
	var imagem: Image = Image.create(5, 10, false, Image.FORMAT_RGBA8)
	imagem.fill(Color.WHITE)
	var cores: Gradient = Gradient.new()
	cores.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	cores.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	cores.colors = PackedColorArray(CONFETE)
	var particulas: CPUParticles2D = CPUParticles2D.new()
	particulas.texture = ImageTexture.create_from_image(imagem)
	particulas.amount = 112
	particulas.lifetime = 5.8
	particulas.one_shot = true
	particulas.explosiveness = 0.38
	particulas.lifetime_randomness = 0.25
	particulas.modulate.a = 0.7
	particulas.emitting = false
	particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particulas.direction = Vector2(0, 1)
	particulas.spread = 25.0
	particulas.gravity = Vector2(0, 40)
	particulas.initial_velocity_min = 60.0
	particulas.initial_velocity_max = 150.0
	particulas.angular_velocity_min = -220.0
	particulas.angular_velocity_max = 220.0
	particulas.angle_min = 0.0
	particulas.angle_max = 360.0
	particulas.scale_amount_min = 0.6
	particulas.scale_amount_max = 1.4
	particulas.color_initial_ramp = cores
	add_child(particulas)
	var ajustar: Callable = func() -> void:
		particulas.position = Vector2(size.x * 0.5, -30)
		particulas.emission_rect_extents = Vector2(size.x * 0.5, 10)
	resized.connect(ajustar)
	ajustar.call_deferred()
	var entrada: Tween = create_tween()
	entrada.tween_callback(func() -> void: particulas.emitting = true).set_delay(0.08)


func _brasao() -> Texture2D:
	var campeao: Dictionary = resumo.get("campeao", {})
	if not campeao.get("eh_jogador", false):
		var textura: Texture2D = V.textura("clubes/%s.webp" % str(campeao.get("id", "")))
		return textura
	var imagem: Image = Bandeiras.decodificar(str(Jogo.resumo_carreira().get("bandeira_png", "")))
	return ImageTexture.create_from_image(imagem) if imagem else PADRAO


func _frase_titulo() -> String:
	var titulos: int = 0
	for edicao: Dictionary in Jogo.historico_mundial():
		if str(edicao.get("seu_resultado", "")) == "campeao":
			titulos += 1
	return "Primeiro título mundial do clube" if titulos <= 1 else "%dº título mundial do clube" % titulos


func _placar_final() -> String:
	var finais: Array = Jogo.estado_mundial().get("mata_mata", {}).get("final", [])
	if finais.is_empty():
		return ""
	var serie: Dictionary = finais[0]
	var campeao_id: String = str(resumo.get("campeao", {}).get("id", ""))
	var nosso: String = "b" if str(serie["b"].get("id", "")) == campeao_id else "a"
	var deles: String = "b" if nosso == "a" else "a"
	return "Final  ·  %s %d–%d %s" % [serie[nosso]["nome"], int(serie["vitorias"][nosso]), int(serie["vitorias"][deles]), serie[deles]["nome"]]


func _entrar(alvo: Control, atraso: float) -> void:
	alvo.modulate.a = 0.0
	var animacao: Tween = Movimento.criar(alvo).set_parallel(true)
	var duracao: float = 0.54 / Movimento.velocidade()
	animacao.tween_property(alvo, "modulate:a", 1.0, duracao).set_delay(atraso)
	alvo.resized.connect(func() -> void: alvo.pivot_offset = alvo.size * 0.5, CONNECT_ONE_SHOT)
	alvo.scale = Vector2.ONE * 0.985
	animacao.tween_property(alvo, "scale", Vector2.ONE, duracao).set_delay(atraso)


func _cobertura(cores: Array[Color], posicoes: Array[float]) -> void:
	var gradiente: GradientTexture2D = GradientTexture2D.new()
	gradiente.gradient = Gradient.new()
	gradiente.gradient.colors = PackedColorArray(cores)
	gradiente.gradient.offsets = PackedFloat32Array(posicoes)
	var cobertura: TextureRect = V.imagem(self, gradiente, Vector2.ZERO)
	cobertura.stretch_mode = TextureRect.STRETCH_SCALE
	cobertura.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _painel(pai: Node, fundo: Color, borda: Color, margem: int) -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	var estilo: StyleBoxFlat = Tema.caixa(fundo, borda, margem, 16)
	estilo.corner_detail = 12
	estilo.shadow_color = Color(0, 0, 0, 0.4)
	estilo.shadow_size = 12
	painel.add_theme_stylebox_override("panel", estilo)
	pai.add_child(painel)
	return painel


func _botao(pai: Node, texto: String, acao: Callable, destaque: bool) -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 44
	botao.add_theme_font_size_override("font_size", 18 if destaque else 16)
	var escuro: Color = Color("#1A1205")
	for chave: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		botao.add_theme_color_override(chave, escuro if destaque else TEXTO)
	var fundo: Color = Color("#E6B860") if destaque else Color("#171233")
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		var estilo: StyleBoxFlat = Tema.caixa(fundo.lightened(0.1) if estado == "hover" else fundo, OURO_CLARO if destaque or estado != "normal" else Color("#4A3F86"), 10, 12)
		estilo.corner_detail = 12
		if destaque:
			estilo.shadow_color = Color(OURO, 0.3)
			estilo.shadow_size = 12
		botao.add_theme_stylebox_override(estado, estilo)
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


static func _decimal(valor: Variant) -> String:
	return ("%.1f" % float(valor)).replace(".", ",")


func _unhandled_key_input(evento: InputEvent) -> void:
	if is_visible_in_tree() and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		fechada.emit()
