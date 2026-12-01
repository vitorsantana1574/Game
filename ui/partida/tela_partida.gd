extends Control

const Tema = preload("res://ui/temas/tema_draft.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const Reproducao = preload("res://ui/partida/reproducao_partida.gd")
const PainelNarracao = preload("res://ui/partida/painel_narracao.gd")
const PlacarTransmissao = preload("res://ui/partida/placar_transmissao.gd")
const GraficoOuro = preload("res://ui/partida/grafico_ouro.gd")
const PlacarSuperior = preload("res://ui/partida/placar_superior.gd")
const LancesTransmissao = preload("res://ui/partida/lances_transmissao.gd")
const TelaVitoria = preload("res://ui/partida/tela_vitoria.gd")
const SEDE: String = "res://ui/telas/sede_carreira.tscn"
const GRAUS: Array[float] = [1.0, 1.0, 2.0, 4.0]

var _partida: Dictionary
var _reproducao: Reproducao = Reproducao.new()
var _mapa: Mapa
var _corpo: BoxContainer
var _normal: VBoxContainer
var _margens: MarginContainer
var _campo: Control
var _bancada: PanelContainer
var _painel_direito: VBoxContainer
var _placar_superior: PlacarSuperior
var _lances: LancesTransmissao
var _botao_placar: Button
var _tempo_atual: Label
var _narracao: PainelNarracao
var _placar_individual: PlacarTransmissao
var _grafico_ouro: GraficoOuro
var _vantagem: Label
var _quadro_painel: int = -1
var _resultado: ScrollContainer
var _vitoria: TelaVitoria
var _cortina: ColorRect
var _transicao: Tween
var _hora: String
var _ficha_inspecionada: Label
var _ritmo: OptionButton
var _progresso: HSlider
var _pausa: Button
var _pausado: bool
var _fim: bool
var _fim_em: float = 1.55


func _ready() -> void:
	_partida = Jogo.ultima_partida
	if _partida.is_empty():
		_voltar()
		return
	theme = Tema.criar()
	_montar()
	resized.connect(_dimensionar)
	_dimensionar()
	_recomecar()


func _montar() -> void:
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Color("#0c151e")
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margens = MarginContainer.new()
	for lado: String in ["top", "bottom", "left", "right"]:
		_margens.add_theme_constant_override("margin_" + lado, 18)
	add_child(_margens)
	_margens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pagina: VBoxContainer = VBoxContainer.new()
	pagina.add_theme_constant_override("separation", 12)
	_margens.add_child(pagina)
	var topo: HBoxContainer = HBoxContainer.new()
	pagina.add_child(topo)
	var voltar: Button = Tema.botao("←", _voltar)
	voltar.accessibility_name = "Voltar à sede"
	voltar.tooltip_text = "Voltar à sede"
	topo.add_child(voltar)
	var titulo: Label = Tema.texto("Caldeira Glacial", 31)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	if _partida.get("treino", false):
		topo.add_child(Tema.texto("Partida de treino", 16, Tema.SUAVE))
	_normal = VBoxContainer.new()
	_normal.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_normal.add_theme_constant_override("separation", 10)
	pagina.add_child(_normal)
	_placar_superior = PlacarSuperior.new()
	_normal.add_child(_placar_superior)
	_placar_superior.montar(_partida["times"])
	_campo = Control.new()
	_campo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_campo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_normal.add_child(_campo)
	_corpo = BoxContainer.new()
	_corpo.add_theme_constant_override("separation", 14)
	_campo.add_child(_corpo)
	_corpo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_campo.resized.connect(_dimensionar_placar)
	_mapa = Mapa.new()
	var prefs: ConfigFile = ConfigFile.new()
	if prefs.load("user://preferencias_apresentacao.cfg") == OK:
		_mapa.animar = bool(prefs.get_value("abertura", "animacao", true))
	_montar_bancada()
	_corpo.add_child(_mapa)
	_montar_painel_direito()
	_placar_individual = PlacarTransmissao.new()
	_campo.add_child(_placar_individual)
	_placar_individual.preparar(_partida)
	_placar_individual.fechar_pedido.connect(_alternar_placar)
	_placar_individual.hide()
	_montar_controles()
	_resultado = ScrollContainer.new()
	_resultado.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_resultado.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pagina.add_child(_resultado)

	var time_do_jogador: int = 0 if _partida.get("lado_jogador", "azul") == "azul" else 1
	if _partida.get("venceu", int(_partida["vencedor"]) == time_do_jogador):
		_vitoria = TelaVitoria.new()
		add_child(_vitoria)
		_vitoria.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_vitoria.preparar(_partida, _mapa.animar)
		_vitoria.rever_partida_pedido.connect(_recomecar)
		_vitoria.voltar_sede_pedido.connect(_voltar)
		_cortina = ColorRect.new()
		_cortina.color = Color("#06101b00")
		add_child(_cortina)
		_cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_cortina.hide()


func _montar_bancada() -> void:
	_bancada = PanelContainer.new()
	_bancada.add_theme_stylebox_override("panel", Tema.caixa(Color("#102129"), Color("#34505a"), 10))
	_corpo.add_child(_bancada)
	var coluna: VBoxContainer = VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 8)
	_bancada.add_child(coluna)
	coluna.add_child(Tema.texto("Narração", 20))
	_narracao = PainelNarracao.new()
	_narracao.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(_narracao)
	_ficha_inspecionada = Tema.texto("", 15, Tema.SUAVE)
	_ficha_inspecionada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ficha_inspecionada.hide()
	coluna.add_child(_ficha_inspecionada)
	_mapa.ficha_alterada.connect(_atualizar_ficha_inspecionada)


func _montar_painel_direito() -> void:
	_painel_direito = VBoxContainer.new()
	_painel_direito.custom_minimum_size.x = 245
	_painel_direito.add_theme_constant_override("separation", 10)
	_corpo.add_child(_painel_direito)
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.caixa(Color("#102129"), Color("#34505a"), 10))
	_painel_direito.add_child(painel)
	var ouro: VBoxContainer = VBoxContainer.new()
	painel.add_child(ouro)
	ouro.add_child(Tema.texto("Diferença de ouro", 18))
	_vantagem = Tema.texto("", 15)
	_vantagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ouro.add_child(_vantagem)
	_grafico_ouro = GraficoOuro.new()
	_grafico_ouro.custom_minimum_size.y = 104
	ouro.add_child(_grafico_ouro)
	_grafico_ouro.preparar(_partida)
	var legenda: Label = Tema.texto("H  Hydra · C  Cérbero · G  Guardião", 11, Tema.SUAVE)
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ouro.add_child(legenda)
	_lances = LancesTransmissao.new()
	_painel_direito.add_child(_lances)
	_lances.preparar(_partida["eventos"])
	_lances.ir_para.connect(_reposicionar)


func _montar_controles() -> void:
	var linha: HBoxContainer = HBoxContainer.new()
	_normal.add_child(linha)
	_tempo_atual = Tema.texto("00:00", 13, Tema.SUAVE)
	linha.add_child(_tempo_atual)
	_progresso = HSlider.new()
	_progresso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progresso.max_value = maxf(1.0, float(_partida["duracao"]))
	_progresso.step = 1.0
	_progresso.accessibility_name = "Posição no replay"
	_progresso.value_changed.connect(_reposicionar)
	linha.add_child(_progresso)
	linha.add_child(Tema.texto(_formatar_tempo(int(_partida["duracao"])), 13, Tema.SUAVE))
	var acoes: HBoxContainer = HBoxContainer.new()
	_normal.add_child(acoes)
	var esquerda: HFlowContainer = HFlowContainer.new()
	esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acoes.add_child(esquerda)
	var inicio: Button = Tema.botao("⏮", _reposicionar.bind(0))
	inicio.tooltip_text = "Voltar ao início"
	inicio.accessibility_name = inicio.tooltip_text
	esquerda.add_child(inicio)
	_pausa = Tema.botao("Pausar", _alternar_pausa)
	esquerda.add_child(_pausa)
	_ritmo = OptionButton.new()
	_ritmo.accessibility_name = "Modo de exibição"
	for modo: String in ["Melhores momentos", "1×", "2×", "4×"]:
		_ritmo.add_item(modo)
	esquerda.add_child(_ritmo)
	_botao_placar = Tema.botao("↑  Placar  ·  TAB", _alternar_placar, true)
	_botao_placar.accessibility_name = "Abrir placar individual"
	acoes.add_child(_botao_placar)
	var direita: HFlowContainer = HFlowContainer.new()
	direita.alignment = FlowContainer.ALIGNMENT_END
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acoes.add_child(direita)
	_marcador(direita, "Aproximar", _mapa.animar, func(ativo: bool) -> void:
		_mapa.aproximar = ativo)
	direita.add_child(Tema.botao("Ver resultado", _mostrar_resultado))


func _dimensionar() -> void:
	if _placar_individual == null:
		return
	_corpo.vertical = size.x < 810.0 or size.x < size.y
	var painel: float = 338.0
	_bancada.custom_minimum_size = Vector2(0.0, 285.0) if _corpo.vertical else Vector2(painel, 0.0)
	_painel_direito.visible = not _corpo.vertical and size.x >= 1170.0
	_corpo.move_child(_mapa, 0 if _corpo.vertical else 1)
	_campo.custom_minimum_size.y = 570.0 if _corpo.vertical else 270.0
	var margem: int = clampi(floori(size.x * 0.016), 12, 34)
	for lado: String in ["left", "right"]:
		_margens.add_theme_constant_override("margin_" + lado, margem)
	_placar_superior.dimensionar(size.x - 2.0 * margem)
	_dimensionar_placar()


func _dimensionar_placar() -> void:
	if _placar_individual == null:
		return
	var esquerda: float = 0.0 if _corpo.vertical else _bancada.custom_minimum_size.x + 14.0
	var largura: float = maxf(0.0, _campo.size.x - esquerda)
	var altura: float = minf(_campo.size.y, 382.0 if largura >= 1060.0 else 480.0)
	_placar_individual.dimensionar(largura)
	_placar_individual.position = Vector2(esquerda, _campo.size.y - altura)
	_placar_individual.size = Vector2(largura, altura)


func _input(evento: InputEvent) -> void:
	var tecla: InputEventKey = evento as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or _fim or _botao_placar == null:
		return
	if tecla.keycode == KEY_TAB and not (tecla.shift_pressed or tecla.ctrl_pressed or tecla.alt_pressed or tecla.meta_pressed):
		get_viewport().set_input_as_handled()
		_alternar_placar()
	elif tecla.keycode == KEY_ESCAPE and _placar_individual.visible:
		get_viewport().set_input_as_handled()
		_exibir_placar(false)


func _alternar_placar() -> void:
	_exibir_placar(not _placar_individual.visible)


func _exibir_placar(abrir: bool) -> void:
	var foco: Control = get_viewport().gui_get_focus_owner()
	_placar_individual.visible = abrir
	_botao_placar.text = "↓  Placar  ·  TAB" if abrir else "↑  Placar  ·  TAB"
	_botao_placar.accessibility_name = "Fechar placar individual" if abrir else "Abrir placar individual"
	if abrir:
		_dimensionar_placar()
	elif foco != null and _placar_individual.is_ancestor_of(foco):
		_botao_placar.grab_focus()


func _recomecar() -> void:
	if _vitoria != null:
		if _transicao != null:
			_transicao.kill()
		_cortina.hide()
		_vitoria.sair()
	_margens.show()
	_preparar_reproducao()
	_pausado = false
	_pausa.text = "Pausar"
	_progresso.set_value_no_signal(0.0)
	_marcar_tempo(0)
	_placar_individual.reiniciar()
	_exibir_placar(false)
	_quadro_painel = -1
	_grafico_ouro.atualizar(0.0)
	_ficha_inspecionada.hide()
	_atualizar_placar()
	_resultado.hide()
	_normal.show()
	_fim = false
	_fim_em = 1.55
	_mapa.atualizar(_reproducao.fichas_no_mapa(), 0.0, 0.0)


func _preparar_reproducao() -> void:
	_mapa.inicializar(Jogo.mapa_partida())
	_reproducao.preparar(_partida, _mapa)
	for id: String in _reproducao.epicos:
		_mapa.espera_epico(id, _reproducao.epicos[id]["primeiro"])
	_narracao.reiniciar(_mapa.animar)


func _reposicionar(destino: float) -> void:
	_preparar_reproducao()
	var animacoes: bool = _mapa.animar
	_mapa.animar = false
	var lances: Array[Dictionary] = _reproducao.avancar(destino, 1.0, false)
	for lance: Dictionary in lances:
		if lance["tipo"] in ["torre", "hydra", "cerbero", "hydra_surge", "cerbero_surge", "guardiao", "guardiao_renasce"]:
			_exibir_lance(lance, true)
	_mapa.animar = animacoes
	_narracao.restaurar(lances)
	_placar_individual.reiniciar()
	_quadro_painel = -1
	_fim_em = 1.55
	_marcar_tempo(floori(_reproducao.segundo))
	_progresso.set_value_no_signal(_reproducao.segundo)
	_atualizar_placar()
	_mapa.atualizar(_reproducao.fichas_no_mapa(), _reproducao.segundo, 0.0)
	_atualizar_ficha_inspecionada()


func _marcar_tempo(segundo: int) -> void:
	var agora: String = _formatar_tempo(segundo)
	if _hora == agora:
		return
	_hora = agora
	_tempo_atual.text = agora
	_placar_superior.marcar_tempo(agora)
	_placar_individual.marcar_tempo(agora)
	_grafico_ouro.atualizar(_reproducao.segundo)
	_lances.atualizar(segundo)


func _process(delta: float) -> void:
	if _mapa == null or _pausado or _fim:
		return
	var lances: Array[Dictionary] = _reproducao.avancar(delta, GRAUS[_ritmo.selected], _ritmo.selected == 0)
	for id: String in _reproducao.surgimentos_a_iniciar(GRAUS[_ritmo.selected]):
		_mapa.surgir(id)
	for lance: Dictionary in lances:
		_exibir_lance(lance)
	_narracao.receber(lances, _ritmo.selected == 0)
	_narracao.atualizar(delta)
	_marcar_tempo(floori(_reproducao.segundo))
	_progresso.set_value_no_signal(_reproducao.segundo)
	_atualizar_placar()
	_mapa.atualizar(_reproducao.fichas_no_mapa(), _reproducao.segundo, delta)
	_atualizar_ficha_inspecionada()
	if _reproducao.segundo >= _reproducao.duracao:
		_fim_em -= delta
		if _fim_em <= 0.0 and not _narracao.lendo():
			_mostrar_resultado()


func _exibir_lance(lance: Dictionary, reconstruir: bool = false) -> void:
	var tipo: String = lance["tipo"]
	var time: int = int(lance.get("time", -1))
	match tipo:
		"torre":
			_mapa.cair_torre(1 - time, lance["rota"], lance["torre"], lance.get("destaque", false))
		"hydra_surge", "cerbero_surge":
			var id: String = tipo.trim_suffix("_surge")
			if _reproducao.iniciar_no_horario(lance):
				_mapa.surgir(id)
		"hydra", "cerbero":
			var renasce_em: float = _reproducao.epicos[tipo]["respawns"].get(lance["indice"], -1)
			_mapa.abater_epico(tipo, renasce_em, lance.get("destaque", false))
			if not reconstruir:
				_mapa.destacar_lance(Mapa.Geometria.EPICOS[tipo], time, tipo)
		"guardiao", "guardiao_renasce":
			var presente: bool = tipo == "guardiao_renasce"
			_mapa.presenca_guardiao(time if presente else 1 - time, presente, lance.get("destaque", false))
		"vitoria":
			if time in [0, 1]:
				_mapa.destacar_lance(Mapa.Geometria.BASES[1 - time]["cristal"], time, tipo)
		"luta", "abate":
			var ponto: Vector2 = _mapa.geometria.projetar(Vector2(lance["x"], lance["y"]))
			if tipo == "abate":
				var alvo: String = lance.get("alvo", "")
				_mapa.abater_ficha(alvo, _reproducao.ficha_de(alvo), ponto, float(lance["t"]))
			if tipo == "luta" or lance.get("contexto") != "luta":
				_mapa.destacar_lance(ponto, time if tipo == "abate" else -1, tipo, lance.get("destaque", false))


func _atualizar_ficha_inspecionada() -> void:
	var ficha: Dictionary = _mapa.ficha_selecionada()
	_ficha_inspecionada.visible = not ficha.is_empty()
	if not ficha.is_empty():
		var texto: String = "%s · %s · Nível %d" % [ficha["nome"], String(ficha["posicao"]).capitalize(), ficha["nivel"]]
		if ficha.get("abatido", false):
			texto += " · Abatido"
		if _ficha_inspecionada.text != texto:
			_ficha_inspecionada.text = texto


func _atualizar_placar() -> void:
	var quadro: Dictionary = _reproducao.quadro
	var segundo: int = int(quadro.get("t", 0))
	if _quadro_painel == segundo:
		return
	_quadro_painel = segundo
	_placar_superior.atualizar(quadro)
	var ouro: Array = quadro.get("ouro", [0, 0])
	var diferenca: int = int(ouro[0]) - int(ouro[1])
	if diferenca == 0:
		_vantagem.text = "Ouro empatado"
		_vantagem.add_theme_color_override("font_color", Tema.TEXTO)
	else:
		var time: int = 0 if diferenca > 0 else 1
		_vantagem.text = "%s  +%s" % [_partida["times"][time]["nome"], PlacarSuperior.formatar_ouro(absi(diferenca))]
		_vantagem.add_theme_color_override("font_color", Mapa.CORES[time])
	_placar_individual.atualizar(quadro)


func _alternar_pausa() -> void:
	_pausado = not _pausado
	_pausa.text = "Retomar" if _pausado else "Pausar"


func _mostrar_resultado() -> void:
	if _fim:
		return
	_fim = true
	if _vitoria == null:
		_mostrar_resultado_simples()
		return
	var foco: Control = get_viewport().gui_get_focus_owner()
	if foco != null:
		foco.release_focus()
	if not _mapa.animar:
		_abrir_vitoria()
		return
	_cortina.color.a = 0.0
	_cortina.show()
	_transicao = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_transicao.tween_property(_cortina, "color:a", 1.0, 0.36)
	_transicao.tween_callback(_abrir_vitoria)
	_transicao.tween_property(_cortina, "color:a", 0.0, 0.36)
	_transicao.tween_callback(_cortina.hide)


func _abrir_vitoria() -> void:
	_margens.hide()
	_vitoria.entrar()


func _mostrar_resultado_simples() -> void:
	_normal.hide()
	_resultado.show()
	if _resultado.get_child_count() > 0:
		return
	var corpo: VBoxContainer = VBoxContainer.new()
	corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_theme_constant_override("separation", 10)
	_resultado.add_child(corpo)
	var vencedor: int = _partida["vencedor"]
	var placar: Dictionary = _partida["placar"]
	corpo.add_child(Tema.texto("Vitória de %s" % _partida["times"][vencedor]["nome"], 32, Mapa.CORES[vencedor]))
	corpo.add_child(Tema.texto("%s  ·  %d a %d em abates" % [_formatar_tempo(int(_partida["duracao"])),
		placar["abates"][0], placar["abates"][1]], 18, Tema.SUAVE))
	var botoes: HFlowContainer = HFlowContainer.new()
	corpo.add_child(botoes)
	botoes.add_child(Tema.botao("Rever partida", _recomecar))
	botoes.add_child(Tema.botao("Voltar à sede", _voltar, true))
	for i: int in range(2):
		var painel: PanelContainer = PanelContainer.new()
		painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.PAINEL, Tema.BORDA, 12))
		corpo.add_child(painel)
		var time: VBoxContainer = VBoxContainer.new()
		painel.add_child(time)
		time.add_child(Tema.texto(str(_partida["times"][i]["nome"]), 21, Mapa.CORES[i]))
		for ficha: Dictionary in _partida["jogadores"]:
			if ficha["time"] == i:
				var jogador: Label = Tema.texto("%s · %s     %d/%d/%d    %d CS    %s ouro" % [
					ficha["apelido"], ficha["campeao_nome"], ficha["abates"], ficha["mortes"],
					ficha["assistencias"], ficha["cs"], PlacarSuperior.formatar_ouro(ficha["ouro"])], 17)
				jogador.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				time.add_child(jogador)


func _voltar() -> void:
	get_tree().change_scene_to_file.call_deferred(SEDE)


static func _marcador(pai: Control, titulo: String, selecionado: bool, acao: Callable) -> void:
	var opcao: CheckBox = CheckBox.new()
	opcao.text = titulo
	opcao.button_pressed = selecionado
	opcao.toggled.connect(acao)
	pai.add_child(opcao)


static func _formatar_tempo(segundo: int) -> String:
	return "%02d:%02d" % [floori(segundo / 60.0), segundo % 60]
