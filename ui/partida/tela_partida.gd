extends Control

const Tema = preload("res://ui/temas/tema_draft.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const Reproducao = preload("res://ui/partida/reproducao_partida.gd")
const PainelNarracao = preload("res://ui/partida/painel_narracao.gd")
const PlacarTransmissao = preload("res://ui/partida/placar_transmissao.gd")
const GraficoOuro = preload("res://ui/partida/grafico_ouro.gd")
const METRICAS: Array[String] = ["abates", "torres", "hydra", "cerbero"]
const TITULOS_METRICAS: Array[String] = ["Abates", "Torres", "Hydras", "Cérberos"]
const SEDE: String = "res://ui/telas/sede_carreira.tscn"
const GRAUS: Array[float] = [1.0, 1.0, 2.0, 4.0]

var _partida: Dictionary
var _reproducao: Reproducao = Reproducao.new()
var _mapa: Mapa
var _corpo: BoxContainer
var _normal: VBoxContainer
var _margens: MarginContainer
var _painel_lateral: TabContainer
var _narracao: PainelNarracao
var _placar_individual: PlacarTransmissao
var _grafico_ouro: GraficoOuro
var _vantagem: Label
var _quadro_painel: int = -1
var _resultado: ScrollContainer
var _relogio: Label
var _placares: Array[Label] = []
var _ficha_inspecionada: Label
var _ritmo: OptionButton
var _progresso: ProgressBar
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
	_montar_placar()
	_corpo = BoxContainer.new()
	_corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_theme_constant_override("separation", 14)
	_normal.add_child(_corpo)
	_mapa = Mapa.new()
	var prefs: ConfigFile = ConfigFile.new()
	if prefs.load("user://preferencias_apresentacao.cfg") == OK:
		_mapa.animar = bool(prefs.get_value("abertura", "animacao", true))
	_montar_painel_lateral()
	_corpo.add_child(_mapa)
	_montar_controles()
	_resultado = ScrollContainer.new()
	_resultado.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_resultado.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pagina.add_child(_resultado)


func _montar_placar() -> void:
	var faixa: PanelContainer = PanelContainer.new()
	faixa.add_theme_stylebox_override("panel", Tema.caixa(Color("#14252e"), Color("#3c535c"), 8))
	_normal.add_child(faixa)
	var placar: HBoxContainer = HBoxContainer.new()
	placar.add_theme_constant_override("separation", 10)
	faixa.add_child(placar)
	placar.add_child(_nome_time(0))
	for i: int in range(METRICAS.size()):
		if i == 2:
			_relogio = Tema.texto("00:00", 29, Tema.DOURADO)
			_relogio.custom_minimum_size.x = 92
			_relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			placar.add_child(_relogio)
		var bloco: VBoxContainer = VBoxContainer.new()
		bloco.add_theme_constant_override("separation", 0)
		bloco.custom_minimum_size.x = 84
		placar.add_child(bloco)
		var valores: HBoxContainer = HBoxContainer.new()
		valores.alignment = BoxContainer.ALIGNMENT_CENTER
		for time: int in range(2):
			if time == 1:
				valores.add_child(Tema.texto("·", 19, Tema.SUAVE))
			var rotulo: Label = Tema.texto("0", 21, Mapa.CORES[time])
			_placares.append(rotulo)
			valores.add_child(rotulo)
		bloco.add_child(valores)
		var metrica: Label = Tema.texto(TITULOS_METRICAS[i], 13, Tema.SUAVE)
		metrica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bloco.add_child(metrica)
	placar.add_child(_nome_time(1))


func _nome_time(time: int) -> Label:
	var nome: Label = Tema.texto(str(_partida["times"][time]["nome"]), 21, Mapa.CORES[time])
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if time == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_PASS
	nome.tooltip_text = nome.text
	return nome


func _montar_painel_lateral() -> void:
	_painel_lateral = TabContainer.new()
	_painel_lateral.add_theme_stylebox_override("panel", Tema.caixa(Color("#102129"), Color("#34505a"), 10))
	_painel_lateral.use_hidden_tabs_for_min_size = false
	_corpo.add_child(_painel_lateral)
	_narracao = PainelNarracao.new()
	_narracao.name = "Narração"
	_painel_lateral.add_child(_narracao)
	_placar_individual = PlacarTransmissao.new()
	_placar_individual.name = "Jogadores"
	_painel_lateral.add_child(_placar_individual)
	_placar_individual.preparar(_partida)
	var ouro: VBoxContainer = VBoxContainer.new()
	ouro.name = "Ouro"
	_painel_lateral.add_child(ouro)
	_vantagem = Tema.texto("", 21)
	_vantagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ouro.add_child(_vantagem)
	_grafico_ouro = GraficoOuro.new()
	_grafico_ouro.custom_minimum_size.y = 155
	ouro.add_child(_grafico_ouro)
	_grafico_ouro.preparar(_partida)
	var legenda: Label = Tema.texto("H  Hydra   ·   C  Cérbero   ·   G  Guardião", 13, Tema.SUAVE)
	legenda.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ouro.add_child(legenda)
	_ficha_inspecionada = Tema.texto("", 16, Tema.SUAVE)
	_ficha_inspecionada.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ficha_inspecionada.hide()
	_normal.add_child(_ficha_inspecionada)
	_normal.move_child(_ficha_inspecionada, 1)
	_mapa.ficha_alterada.connect(_atualizar_ficha_inspecionada)


func _montar_controles() -> void:
	_progresso = ProgressBar.new()
	_progresso.show_percentage = false
	_progresso.custom_minimum_size.y = 4.0
	_progresso.max_value = maxf(1.0, float(_partida["duracao"]))
	_progresso.add_theme_stylebox_override("background", Tema.caixa(Color("#213847"), Color.TRANSPARENT, 0))
	_progresso.add_theme_stylebox_override("fill", Tema.caixa(Tema.CIANO, Color.TRANSPARENT, 0))
	_normal.add_child(_progresso)
	var acoes: HFlowContainer = HFlowContainer.new()
	acoes.add_theme_constant_override("h_separation", 10)
	_normal.add_child(acoes)
	_pausa = Tema.botao("Pausar", _alternar_pausa)
	acoes.add_child(_pausa)
	_ritmo = OptionButton.new()
	_ritmo.accessibility_name = "Modo de exibição"
	for modo: String in ["Melhores momentos", "Partida inteira · 1×", "Partida inteira · 2×", "Partida inteira · 4×"]:
		_ritmo.add_item(modo)
	acoes.add_child(_ritmo)
	_marcador(acoes, "Aproximar", _mapa.animar, func(ativo: bool) -> void:
		_mapa.aproximar = ativo)
	acoes.add_child(Tema.botao("Ver resultado", _mostrar_resultado, true))


func _dimensionar() -> void:
	if _corpo == null:
		return
	_corpo.vertical = size.x < 900.0 or size.x < size.y
	var painel: float = 365.0
	_painel_lateral.custom_minimum_size = Vector2(0, 332) if _corpo.vertical else Vector2(painel, 0)
	_painel_lateral.size_flags_vertical = Control.SIZE_FILL if _corpo.vertical else Control.SIZE_EXPAND_FILL
	_corpo.move_child(_mapa, 0 if _corpo.vertical else 1)
	var margem: int = 18 if _corpo.vertical else maxi(18, floori((size.x - size.y - painel + 80.0) * 0.5))
	for lado: String in ["left", "right"]:
		_margens.add_theme_constant_override("margin_" + lado, margem)

func _recomecar() -> void:
	_mapa.inicializar(Jogo.mapa_partida())
	_reproducao.preparar(_partida, _mapa)
	for id: String in _reproducao.epicos:
		_mapa.espera_epico(id, _reproducao.epicos[id]["primeiro"])
	_pausado = false
	_pausa.text = "Pausar"
	_progresso.value = 0.0
	_relogio.text = "00:00"
	_narracao.reiniciar(_mapa.animar)
	_placar_individual.reiniciar()
	_painel_lateral.current_tab = 0
	_quadro_painel = -1
	_grafico_ouro.atualizar(0.0)
	_ficha_inspecionada.hide()
	_atualizar_placar()
	_resultado.hide()
	_normal.show()
	_fim = false
	_fim_em = 1.55
	_mapa.atualizar(_reproducao.fichas_no_mapa(), 0.0, 0.0)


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
	var segundo: int = floori(_reproducao.segundo)
	var agora: String = "%02d:%02d" % [floori(float(segundo) / 60.0), segundo % 60]
	if _relogio.text != agora:
		_relogio.text = agora
		_grafico_ouro.atualizar(_reproducao.segundo)
	_progresso.set_value_no_signal(_reproducao.segundo)
	_atualizar_placar()
	_mapa.atualizar(_reproducao.fichas_no_mapa(), _reproducao.segundo, delta)
	_atualizar_ficha_inspecionada()
	if _reproducao.segundo >= _reproducao.duracao:
		_fim_em -= delta
		if _fim_em <= 0.0 and not _narracao.lendo():
			_mostrar_resultado()


func _exibir_lance(lance: Dictionary) -> void:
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
	for i: int in range(METRICAS.size()):
		var valores: Array = quadro.get(METRICAS[i], [0, 0])
		for time: int in range(2):
			_placares[i * 2 + time].text = str(valores[time])
	var ouro: Array = quadro.get("ouro", [0, 0])
	var diferenca: int = int(ouro[0]) - int(ouro[1])
	if diferenca == 0:
		_vantagem.text = "Ouro empatado"
		_vantagem.add_theme_color_override("font_color", Tema.TEXTO)
	else:
		var time: int = 0 if diferenca > 0 else 1
		_vantagem.text = "%s  +%s" % [_partida["times"][time]["nome"], _separar_milhar(absi(diferenca))]
		_vantagem.add_theme_color_override("font_color", Mapa.CORES[time])
	_placar_individual.atualizar(quadro)


func _alternar_pausa() -> void:
	_pausado = not _pausado
	_pausa.text = "Retomar" if _pausado else "Pausar"


func _mostrar_resultado() -> void:
	_fim = true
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
	corpo.add_child(Tema.texto("%s  ·  %d a %d em abates" % [_relogio_lance({"t": _partida["duracao"]}),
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
					ficha["assistencias"], ficha["cs"], _separar_milhar(ficha["ouro"])], 17)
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


static func _relogio_lance(lance: Dictionary) -> String:
	var segundo: int = int(lance["t"])
	return "%02d:%02d" % [floori(float(segundo) / 60.0), segundo % 60]


static func _separar_milhar(valor: int) -> String:
	if valor < 1000:
		return str(valor)
	return "%s.%03d" % [_separar_milhar(floori(float(valor) / 1000.0)), valor % 1000]
