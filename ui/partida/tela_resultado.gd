extends Control

signal rever_partida_pedido
signal voltar_sede_pedido

const Tema = preload("res://ui/temas/tema_draft.gd")
const Efeito = preload("res://ui/partida/efeito_resultado.gd")
const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const Placar = preload("res://ui/partida/placar_transmissao.gd")
const Superior = preload("res://ui/partida/placar_superior.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const VidaVisual = preload("res://ui/telas/tela_vida_clube.gd")
const COR_FUNDO: Color = Color("#06101b")
const COR_DERROTA: Color = Color("#f19a97")

var _paisagem: TextureRect
var _efeito: Efeito
var _coluna: VBoxContainer
var _area_brasao: Control
var _titulo: Label
var _titulo_e_vencedor: VBoxContainer
var _resumo: PanelContainer
var _metricas: GridContainer
var _acoes: HFlowContainer
var _ver_placar: Button
var _cobertura: ColorRect
var _placar: Placar
var _tempo_final: String
var _tempo: float
var _duracao: float
var _venceu: bool
var _time_do_jogador: int
var _animar: bool
var _acoes_liberadas: bool = true
var _partida: Dictionary
var _coletiva: Button
var _vida_visual: VidaVisual


func preparar(partida: Dictionary, animar: bool) -> void:
	_partida = partida
	_animar = animar
	_time_do_jogador = 0 if partida.get("lado_jogador", "azul") == "azul" else 1
	_venceu = bool(partida.get("venceu", int(partida["vencedor"]) == _time_do_jogador))
	_duracao = Efeito.DURACAO_VITORIA if _venceu else Efeito.DURACAO_DERROTA
	_tempo_final = "%02d:%02d" % [floori(float(partida["duracao"]) / 60.0), int(partida["duracao"]) % 60]
	var fundo: ColorRect = ColorRect.new()
	fundo.color = COR_FUNDO
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pasta: String = Efeito.PASTA_VITORIA if _venceu else Efeito.PASTA_DERROTA
	_paisagem = _imagem(Texturas.carregar(pasta + "paisagem.webp"))
	_paisagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(_paisagem)
	_paisagem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sombras: GradientTexture2D = GradientTexture2D.new()
	sombras.width = 4
	sombras.height = 192
	sombras.fill_to = Vector2.DOWN
	sombras.gradient = Gradient.new()
	sombras.gradient.offsets = PackedFloat32Array([0.0, 0.27, 0.56, 0.79, 1.0])
	sombras.gradient.colors = PackedColorArray([Color("#06111e72"), Color("#06111e1a"),
		Color("#05101c62"), Color("#050e1cc3"), Color("#030912f5")])
	var sombra: TextureRect = _imagem(sombras)
	add_child(sombra)
	sombra.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_efeito = Efeito.new()
	add_child(_efeito)
	_efeito.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar_conteudo(partida)
	_efeito.preparar(_area_brasao, _venceu)
	_montar_placar(partida)
	resized.connect(_dimensionar)
	_dimensionar()
	hide()
	set_process(false)


func entrar() -> void:
	_exibir_placar(false)
	_atualizar_coletiva()
	show()
	_rever_animacao()


func sair() -> void:
	_exibir_placar(false)
	set_process(false)
	hide()


func _montar_conteudo(partida: Dictionary) -> void:
	var margem: MarginContainer = MarginContainer.new()
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 20)
	add_child(margem)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pagina: VBoxContainer = VBoxContainer.new()
	pagina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(pagina)
	var cabecalho: HBoxContainer = HBoxContainer.new()
	cabecalho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagina.add_child(cabecalho)
	var marca: VBoxContainer = VBoxContainer.new()
	marca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marca.add_theme_constant_override("separation", 1)
	cabecalho.add_child(marca)
	marca.add_child(Tema.texto("CRYSTAL LEGENDS", 17))
	marca.add_child(Tema.texto("Caldeira Glacial", 13, Tema.SUAVE))
	var duracao: Label = Tema.texto("Duração  %s" % _tempo_final, 15, Tema.SUAVE)
	cabecalho.add_child(duracao)
	var centro: CenterContainer = CenterContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pagina.add_child(centro)
	_coluna = VBoxContainer.new()
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coluna.add_theme_constant_override("separation", 9)
	centro.add_child(_coluna)
	_area_brasao = Control.new()
	_area_brasao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coluna.add_child(_area_brasao)
	var vencedor: int = partida["vencedor"]
	_titulo_e_vencedor = VBoxContainer.new()
	_titulo_e_vencedor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo_e_vencedor.add_theme_constant_override("separation", 2)
	_coluna.add_child(_titulo_e_vencedor)
	var titulo: String = "VITÓRIA" if _venceu else "DERROTA"
	var cor: Color = Color("#e5f7ff") if _venceu else COR_DERROTA
	_titulo = _texto_central(titulo, 96, cor)
	_titulo.add_theme_color_override("font_shadow_color", Color("#061421"))
	_titulo.add_theme_constant_override("shadow_offset_y", 3)
	_titulo_e_vencedor.add_child(_titulo)
	var vencedor_nome: Label = _texto_central("%s venceu a partida" % partida["times"][vencedor]["nome"], 23, Tema.TEXTO)
	vencedor_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titulo_e_vencedor.add_child(vencedor_nome)
	_resumo = _montar_resumo(partida, vencedor)
	_coluna.add_child(_resumo)
	_acoes = HFlowContainer.new()
	_acoes.alignment = FlowContainer.ALIGNMENT_CENTER
	_acoes.add_theme_constant_override("h_separation", 8)
	_coluna.add_child(_acoes)
	_acoes.add_child(Tema.botao("Rever animação", _rever_animacao))
	_ver_placar = Tema.botao("Ver placar  ›", _exibir_placar.bind(true), true)
	_acoes.add_child(_ver_placar)
	if not partida.get("notas", {}).is_empty():
		_acoes.add_child(Tema.botao("Notas e destaque", _abrir_vida.bind("notas")))
	_coletiva = Tema.botao("Coletiva de imprensa", _abrir_vida.bind("coletiva"))
	_acoes.add_child(_coletiva)
	_acoes.add_child(Tema.botao("Rever partida", rever_partida_pedido.emit))
	_acoes.add_child(Tema.botao("Voltar à sede", voltar_sede_pedido.emit))


func _montar_resumo(partida: Dictionary, vencedor: int) -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	var fundo: Color = Color("#102232ef") if _venceu else Color("#16222ded")
	var borda: Color = Color("#648b9d") if _venceu else Color("#67757e")
	painel.add_theme_stylebox_override("panel", Tema.caixa(fundo, borda, 11))
	var corpo: VBoxContainer = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 6)
	painel.add_child(corpo)
	var placar: Dictionary = partida["placar"]
	var esquerda: int = vencedor if _venceu else _time_do_jogador
	var direita: int = 1 - esquerda
	var times: Array = partida["times"]
	var fila: HBoxContainer = HBoxContainer.new()
	corpo.add_child(fila)
	fila.add_child(_identificar_time(times[esquerda]["nome"], esquerda, HORIZONTAL_ALIGNMENT_LEFT))
	var abates: HBoxContainer = HBoxContainer.new()
	fila.add_child(abates)
	abates.add_child(_texto_central(str(placar["abates"][esquerda]), 38, Mapa.CORES[esquerda]))
	abates.add_child(_texto_central("–", 22, Tema.SUAVE))
	abates.add_child(_texto_central(str(placar["abates"][direita]), 38, Mapa.CORES[direita]))
	abates.accessibility_name = "%d abates a %d" % [placar["abates"][esquerda], placar["abates"][direita]]
	fila.add_child(_identificar_time(times[direita]["nome"], direita, HORIZONTAL_ALIGNMENT_RIGHT))
	corpo.add_child(HSeparator.new())
	_metricas = GridContainer.new()
	_metricas.columns = 4
	_metricas.add_theme_constant_override("h_separation", 5)
	_metricas.add_theme_constant_override("v_separation", 5)
	corpo.add_child(_metricas)
	for dado: Array in [["torres", "torre", "Torres derrubadas"], ["hydra", "hydra", "Hydras"],
		["cerbero", "cerbero", "Cérberos"], ["ouro", "ouro", "Ouro"]]:
		var valores: Array = placar.get(dado[0], [0, 0])
		var descricao: String = "%s – %s" % [Superior.formatar_ouro(valores[esquerda]), Superior.formatar_ouro(valores[direita])]
		_metricas.add_child(_metrica(dado[1], dado[2], descricao))
	return painel


func _montar_placar(partida: Dictionary) -> void:
	_cobertura = ColorRect.new()
	_cobertura.color = Color("#040a14de")
	add_child(_cobertura)
	_cobertura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_placar = Placar.new()
	_cobertura.add_child(_placar)
	_placar.preparar(partida, "Placar final")
	_placar.marcar_tempo(_tempo_final)
	var fichas: Array[Dictionary] = []
	for jogador: Dictionary in partida["jogadores"]:
		var ficha: Dictionary = jogador.duplicate()
		ficha["itens"] = jogador.get("itens", []).size()
		fichas.append(ficha)
	_placar.atualizar({"campeoes": fichas})
	_placar.fechar_pedido.connect(_exibir_placar.bind(false))
	_cobertura.hide()


func _rever_animacao() -> void:
	_tempo = 0.0 if _animar else _duracao
	_animacao(_tempo)
	set_process(_animar)


func _process(delta: float) -> void:
	_tempo = minf(_tempo + delta, _duracao)
	_animacao(_tempo)
	if _tempo >= _duracao:
		set_process(false)


func _animacao(tempo: float) -> void:
	_efeito.exibir(tempo)
	var avanco: float = Efeito.fase(tempo, 0.0, _duracao)
	var liberar: bool
	if _venceu:
		_paisagem.scale = Vector2.ONE * (1.045 - 0.02 * avanco)
		_titulo_e_vencedor.modulate.a = Efeito.fase(tempo, 0.67, 1.4)
		_resumo.modulate.a = Efeito.fase(tempo, 1.11, 1.7)
		_acoes.modulate.a = Efeito.fase(tempo, 1.39, 1.92)
		liberar = tempo >= 1.54
	else:
		_paisagem.scale = Vector2.ONE * (1.016 + 0.026 * avanco)
		var brilho: float = 1.0 - 0.12 * Efeito.fase(tempo, 0.7, 1.7)
		_paisagem.self_modulate = Color(brilho, brilho, brilho)
		_titulo_e_vencedor.modulate.a = Efeito.fase(tempo, 1.15, 1.79)
		_resumo.modulate.a = Efeito.fase(tempo, 1.6, 2.18)
		_acoes.modulate.a = Efeito.fase(tempo, 1.94, 2.45)
		liberar = tempo >= 2.18
	if liberar != _acoes_liberadas:
		_acoes_liberadas = liberar
		for botao: Button in _acoes.get_children():
			botao.disabled = not liberar


func _dimensionar() -> void:
	var largura: float = size.x
	var altura: float = size.y
	_coluna.custom_minimum_size.x = clampf(largura - 42.0, 280.0, 740.0)
	_area_brasao.custom_minimum_size.y = clampf(altura * 0.35, 142.0, 365.0)
	_paisagem.pivot_offset = Vector2(largura * 0.5, altura * 0.45)
	_titulo.add_theme_font_size_override("font_size", roundi(clampf(minf(largura * 0.12, altura * 0.09), 37.0, 96.0)))
	_metricas.columns = 2 if largura < 660.0 else 4
	var largura_placar: float = clampf(largura - 38.0, 285.0, 1340.0)
	var altura_placar: float = minf(altura - 30.0, 460.0 if largura_placar >= 1060.0 else 580.0)
	_placar.dimensionar(largura_placar)
	_placar.size = Vector2(largura_placar, altura_placar)
	_placar.position = (size - _placar.size) * 0.5


func _exibir_placar(abrir: bool) -> void:
	_cobertura.visible = abrir
	if abrir:
		_placar.reiniciar()
	elif is_visible_in_tree() and _ver_placar.is_visible_in_tree():
		_ver_placar.grab_focus()


func _atualizar_coletiva() -> void:
	_coletiva.visible = _partida.get("oficial", false) and not Jogo.coletiva().is_empty()


func _abrir_vida(modo: String) -> void:
	if is_instance_valid(_vida_visual):
		_fechar_vida()
	_coluna.hide()
	_vida_visual = VidaVisual.new()
	_vida_visual.name = "VidaDoClube"
	_vida_visual.modo = modo
	_vida_visual.partida = _partida
	_vida_visual.voltar.connect(_fechar_vida)
	_vida_visual.abrir_coletiva.connect(_abrir_vida.bind("coletiva"))
	add_child(_vida_visual)
	_vida_visual.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _fechar_vida() -> void:
	_vida_visual.hide()
	_vida_visual.queue_free()
	_vida_visual = null
	_atualizar_coletiva()
	_coluna.show()
	_ver_placar.grab_focus()


func _input(evento: InputEvent) -> void:
	var tecla: InputEventKey = evento as InputEventKey
	if tecla != null and tecla.pressed and tecla.keycode == KEY_ESCAPE and _cobertura.is_visible_in_tree():
		get_viewport().set_input_as_handled()
		_exibir_placar(false)


static func _nome_time(nome: String, time: int, alinhamento: HorizontalAlignment) -> Label:
	var rotulo: Label = Tema.texto(nome, 21, Mapa.CORES[time])
	rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rotulo.horizontal_alignment = alinhamento
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rotulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rotulo.tooltip_text = nome
	rotulo.mouse_filter = Control.MOUSE_FILTER_PASS
	return rotulo


func _identificar_time(nome: String, time: int, alinhamento: HorizontalAlignment) -> Control:
	var rotulo: Label = _nome_time(nome, time, alinhamento)
	if _venceu:
		return rotulo
	var bloco: VBoxContainer = VBoxContainer.new()
	bloco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bloco.add_theme_constant_override("separation", 1)
	bloco.add_child(rotulo)
	var papel: String = "Sua equipe" if time == _time_do_jogador else "Equipe vencedora"
	var descricao: Label = Tema.texto(papel, 11, Tema.SUAVE)
	descricao.horizontal_alignment = alinhamento
	bloco.add_child(descricao)
	return bloco


static func _metrica(icone: String, titulo: String, valor: String) -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	painel.add_theme_stylebox_override("panel", Tema.caixa(Color("#0d1a26"), Color("#334b58"), 5))
	var fila: HBoxContainer = HBoxContainer.new()
	painel.add_child(fila)
	fila.add_child(Superior.icone(icone, 23))
	var textos: VBoxContainer = VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	fila.add_child(textos)
	textos.add_child(Tema.texto(valor, 13))
	textos.add_child(Tema.texto(titulo, 11, Tema.SUAVE))
	return painel


static func _imagem(textura: Texture2D) -> TextureRect:
	var imagem: TextureRect = TextureRect.new()
	imagem.texture = textura
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return imagem


static func _texto_central(texto: String, fonte: int, cor: Color) -> Label:
	var rotulo: Label = Tema.texto(texto, fonte, cor)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return rotulo
