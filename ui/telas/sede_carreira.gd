extends Control

const Tema = preload("res://ui/temas/estilo.gd")
const Negocio = preload("res://ui/componentes/negocio_clube.gd")
const V = preload("res://ui/componentes/estilo_liga.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const AudioUI = preload("res://ui/componentes/audio_interface.gd")
const Ficha = preload("res://ui/componentes/ficha_ancorada.gd")
const Bandeiras = preload("res://ui/componentes/bandeira_da_carreira.gd")
const BandeiraNaSede = preload("res://ui/componentes/bandeira_na_sede.gd")
const TexturasWebp = preload("res://ui/componentes/texturas_webp.gd")
const Classificacao = preload("res://ui/componentes/classificacao_liga.gd")
const LigaVisual = preload("res://ui/telas/tela_liga.gd")
const MundialVisual = preload("res://ui/telas/tela_mundial.gd")
const CerimoniaMundial = preload("res://ui/telas/cerimonia_mundial.gd")
const AgendaVisual = preload("res://ui/telas/tela_agenda.gd")
const CaixaVisual = preload("res://ui/telas/tela_caixa_entrada.gd")
const VidaVisual = preload("res://ui/telas/tela_vida_clube.gd")
const RetratoPessoa = preload("res://ui/componentes/retrato_pessoa.gd")
const ARTE: String = "res://assets/sprites/sede/aurora.webp"
const MENU: String = "res://ui/telas/tela_inicial.tscn"
const DRAFT: String = "res://ui/telas/tela_draft.tscn"
const ICONE_ESTACAO: Texture2D = preload("res://assets/sprites/icones/sede_estacao.svg")
const ICONES: Dictionary = {
	"equipe": preload("res://assets/sprites/icones/sede_equipe.svg"),
	"calendario": preload("res://assets/sprites/icones/sede_calendario.svg"),
	"tecnico": preload("res://assets/sprites/icones/sede_reuniao.svg"),
	"financas": preload("res://assets/sprites/icones/sede_contas.svg"),
}
const LOCAIS: Dictionary = {"calendario": "Calendário", "tecnico": "Mesa de reunião", "financas": "Livro de contas"}
const POSICOES: Dictionary = {
	"topo": "Topo", "selva": "Selva", "meio": "Meio", "atirador": "Atirador", "suporte": "Suporte",
}
const MARCADORES: Dictionary = {
	"topo": Vector2(0.13, 0.57), "selva": Vector2(0.22, 0.49), "meio": Vector2(0.307, 0.42),
	"atirador": Vector2(0.391, 0.351), "suporte": Vector2(0.472, 0.284),
	"calendario": Vector2(0.673, 0.246), "tecnico": Vector2(0.615, 0.515),
	"financas": Vector2(0.827, 0.706), "equipe": Vector2(0.288, 0.291),
}
const ATRIBUTOS: Dictionary = {
	"farm": "Farm", "micro": "Micro", "macro": "Macro", "resistencia": "Resistência", "mental": "Mental",
}
const ESTADOS: Dictionary = {
	"energia": "Energia", "satisfacao": "Satisfação", "lealdade": "Lealdade", "experiencia": "Experiência",
}
const VERMELHO: Color = Color("#ffa39b")
const AMBAR: Color = Color("#e6c597")
const FUNDO: Color = Tema.SUPERFICIE

var _espaco: Control
var _arte: TextureRect
var _bandeira: BandeiraNaSede
var _cor_uniforme: Color = Color.TRANSPARENT
var _rotulo_equipe: Button
var _topo: PanelContainer
var _rodape: PanelContainer
var _nome: Label
var _data: Label
var _data_compacta: Label
var _janela: Label
var _dinheiro: Button
var _botao_caixa: Button
var _comunidade: Label
var _propostas_patrocinio: Button
var _bootcamp_sede: BoxContainer
var _atualizacao_negocios: bool
var _proximo_jogo: Button
var _botao_salvar: Button
var _botao_menu: Button
var _acoes_rodape: HBoxContainer
var _avanco_rodape: Button
var _evento_rodape: Button
var _botao_mundial: Button
var _turno_sede: int
var _botoes: Dictionary = {}
var _legendas: Dictionary = {}
var _rotulos_estacoes: Dictionary = {}
var _ficha: Ficha
var _aviso: Label
var _tempo_aviso: Timer
var _resumo: Dictionary
var _titulares: Dictionary
var _avisos_dia: PackedStringArray = []
var _alvo: String
var _detalhe: String
var _id_pessoa: String
var _posicao_edicao: String
var _retorno_cancelamento: String
var _volta_perfil: String
var _animar: bool = true
var _fim: bool = false
var _avancando: bool
var _saindo: bool
var _confirmacao: ConfirmationDialog
var _liga_visual: LigaVisual
var _mundial_visual: MundialVisual
var _cerimonia: CerimoniaMundial
var _agenda_visual: AgendaVisual
var _caixa_visual: CaixaVisual
var _vida_visual: VidaVisual
var _animacao_caixa: Tween


func _ready() -> void:
	theme = Tema.criar()
	AudioUI.instalar(get_tree())
	var preferencias: ConfigFile = ConfigFile.new()
	if preferencias.load("user://preferencias_apresentacao.cfg") == OK:
		_animar = bool(preferencias.get_value("abertura", "animacao", true))
	_montar_cena()
	Eventos.caixa_mudou.connect(_atualizar_contador_caixa)
	_atualizar_contador_caixa()
	_ligar_sinais()
	_atualizar_sede()
	_carregar_bandeira()
	resized.connect(_posicionar)
	_topo.resized.connect(_posicionar_area.call_deferred)
	_rodape.resized.connect(_posicionar_area.call_deferred)
	_posicionar()
	if bool(_resumo.get("encerrada", false)):
		_encerrar(_resumo)
	elif _ficha.lateral:
		_abrir("calendario")


func _carregar_bandeira() -> void:
	var png: String = str(_resumo.get("bandeira_png", ""))
	if not png.is_empty():
		_aplicar_bandeira(Bandeiras.decodificar(png))
		return
	var slot: int = int(_resumo.get("slot", -1))
	var saves: Array[Dictionary] = Jogo.listar_saves()
	if slot < 0 or slot >= saves.size():
		return
	png = Bandeiras.ler_legado(slot, saves[slot])
	var imagem: Image = Bandeiras.decodificar(png)
	if imagem == null:
		return
	_aplicar_bandeira(imagem)
	if not bool(_resumo.get("encerrada", false)) and Jogo.definir_bandeira(png)["ok"]:
		Jogo.salvar()


func _aplicar_bandeira(imagem: Image) -> void:
	_bandeira.aplicar(imagem)
	_cor_uniforme = Bandeiras.cor_uniforme(imagem)


func _montar_cena() -> void:
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Tema.FUNDO
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_espaco = Control.new()
	_espaco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_espaco)
	_arte = TextureRect.new()
	_arte.texture = TexturasWebp.carregar(ARTE)
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_espaco.add_child(_arte)
	_bandeira = BandeiraNaSede.new()
	_bandeira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_espaco.add_child(_bandeira)
	for id: String in MARCADORES:
		var rotulo: String = "Equipe" if id == "equipe" else str(POSICOES.get(id, LOCAIS.get(id, "")))
		var botao: Button = _botao(_espaco, "", _abrir.bind(id))
		botao.icon = ICONES.get(id, ICONE_ESTACAO)
		botao.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		botao.add_theme_stylebox_override("normal", Tema.caixa(FUNDO, Tema.BORDA, 6))
		botao.accessibility_name = rotulo
		botao.tooltip_text = rotulo
		_botoes[id] = botao
		if POSICOES.has(id):
			var etiqueta: Label = _texto(_espaco, "", 13, Tema.TEXTO)
			etiqueta.mouse_filter = MOUSE_FILTER_IGNORE
			etiqueta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			etiqueta.add_theme_stylebox_override("normal", Tema.caixa(Tema.ELEVADA, Tema.BORDA, 4))
			_rotulos_estacoes[id] = etiqueta
		if LOCAIS.has(id):
			var legenda: Label = _texto(_espaco, rotulo, 15)
			legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
			legenda.add_theme_stylebox_override("normal", Tema.caixa(FUNDO, Tema.BORDA, 4))
			_legendas[id] = legenda
	_rotulo_equipe = _botao(_espaco, "Equipe", _abrir.bind("equipe"))
	_rotulo_equipe.focus_mode = Control.FOCUS_NONE
	_rotulo_equipe.add_theme_font_size_override("font_size", 16)
	_rotulo_equipe.add_theme_stylebox_override("normal", Tema.caixa(FUNDO, Tema.BORDA, 6))

	_topo = _barra()
	var topo: VBoxContainer = VBoxContainer.new()
	topo.add_theme_constant_override("separation", 4)
	_topo.add_child(topo)
	var cabecalho: HBoxContainer = HBoxContainer.new()
	cabecalho.add_theme_constant_override("separation", 15)
	topo.add_child(cabecalho)
	var identidade: VBoxContainer = VBoxContainer.new()
	identidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(identidade)
	_texto(identidade, "MOBA MANAGER", 14, Tema.VERDE)
	_nome = _texto(identidade, "", 26)
	_nome.theme_type_variation = "TituloPainel"
	_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_comunidade = _texto(identidade, "", 13, Tema.SUAVE)
	_comunidade.mouse_filter = MOUSE_FILTER_PASS
	_comunidade.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_data_compacta = _texto(identidade, "", 15, Tema.SUAVE)
	_data_compacta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_data = _texto(cabecalho, "", 17, Tema.SUAVE)
	_data.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_data.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_botao_caixa = _botao(cabecalho, "Caixa de entrada", _abrir_caixa)
	_botao_caixa.add_theme_font_size_override("font_size", 16)
	_dinheiro = _botao(cabecalho, "", _abrir.bind("dinheiro"))
	_dinheiro.add_theme_color_override("font_color", Tema.VERDE)
	_proximo_jogo = _botao(topo, "", _abrir.bind("calendario"))
	_proximo_jogo.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_proximo_jogo.custom_minimum_size.y = 31.0
	_proximo_jogo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_proximo_jogo.add_theme_font_size_override("font_size", 15)
	_proximo_jogo.hide()
	_propostas_patrocinio = _botao(topo, "Propostas de patrocínio", _abrir_vida.bind("patrocinio"))
	_propostas_patrocinio.name = "PropostasPatrocinioSede"
	_propostas_patrocinio.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_propostas_patrocinio.add_theme_font_size_override("font_size", 14)
	_propostas_patrocinio.hide()

	_rodape = _barra()
	var rodape: HBoxContainer = HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 10)
	_rodape.add_child(rodape)
	_acoes_rodape = HBoxContainer.new()
	_acoes_rodape.add_theme_constant_override("separation", 8)
	rodape.add_child(_acoes_rodape)
	_botao(_acoes_rodape, "Elenco", _abrir.bind("equipe"))
	_botao(_acoes_rodape, "Mercado", _abrir_mercado_sede)
	_botao(_acoes_rodape, "Finanças", _abrir.bind("financas"))
	_botao(_acoes_rodape, "Liga", _abrir_liga)
	_botao_mundial = _botao(_acoes_rodape, "Mundial", _abrir_mundial)
	_janela = _texto(rodape, "", 17, Tema.SUAVE)
	_janela.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_janela.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_botao_salvar = _botao(rodape, "Salvar", _salvar)
	_botao_menu = _botao(rodape, "Menu principal", _pedir_saida)
	_avanco_rodape = _botao(rodape, "Avançar 1 dia", _avancar)
	_evento_rodape = _botao(rodape, "Avançar até o próximo evento", _avancar.bind(true), true)

	_ficha = Ficha.new()
	_espaco.add_child(_ficha)
	_ficha.voltar.connect(_voltar)
	_aviso = _texto(_espaco, "", 18, Color("#ffe5be"))
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso.add_theme_stylebox_override("normal", Tema.aviso(AMBAR))
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso.hide()
	_tempo_aviso = Timer.new()
	_tempo_aviso.one_shot = true
	_tempo_aviso.timeout.connect(_aviso.hide)
	add_child(_tempo_aviso)
	_ficha.visibility_changed.connect(_posicionar_area)


func _barra() -> PanelContainer:
	var barra: PanelContainer = PanelContainer.new()
	barra.add_theme_stylebox_override("panel", Tema.caixa(FUNDO, Tema.BORDA, 9, 0))
	add_child(barra)
	return barra


func _posicionar() -> void:
	var escala: float = maxf(0.1, size.x / 390.0) if size.x < size.y else (
		clampf(size.x / 1450.0, 0.69, 1.7))
	var quadro: Vector2 = size / escala
	for camada: Control in [_espaco, _topo, _rodape]:
		camada.scale = Vector2.ONE * escala
	_data.visible = quadro.x >= 720.0
	_data_compacta.visible = not _data.visible
	var largo: bool = quadro.x >= 850.0
	_acoes_rodape.visible = largo
	_avanco_rodape.visible = largo
	_evento_rodape.visible = largo
	_ficha.lateral = largo
	_janela.add_theme_font_size_override("font_size", 14 if quadro.x < 540.0 else 17)
	_atualizar_rotulo_transferencias()
	for botao: Button in [_dinheiro, _botao_salvar, _botao_menu]:
		botao.add_theme_font_size_override("font_size", 16 if quadro.x < 540.0 else 20)
	_topo.size = Vector2(quadro.x, 109.0 if _proximo_jogo.visible else 81.0)
	_rodape.size = Vector2(quadro.x, 59.0)
	_posicionar_area()


func _posicionar_area() -> void:
	var escala: float = _espaco.scale.x
	var quadro: Vector2 = size / escala
	_rodape.position.y = size.y - _rodape.size.y * escala
	_espaco.position.y = _topo.size.y * escala
	_espaco.size = Vector2(quadro.x, maxf(200.0, quadro.y - _topo.size.y - _rodape.size.y))
	var area_arte: Vector2 = _espaco.size
	if _ficha.visible and _ficha.lateral:
		area_arte.x -= Ficha.largura_lateral(_espaco.size.x) + 16.0
	var largura: float = minf(area_arte.x, area_arte.y * 16.0 / 9.0)
	_arte.size = Vector2(largura, largura * 9.0 / 16.0)
	_arte.position = (area_arte - _arte.size) * Vector2(0.5, 0.5 if quadro.x >= 850.0 else 0.16)
	_bandeira.position = _arte.position
	_bandeira.size = _arte.size
	for id: String in _botoes:
		var botao: Button = _botoes[id]
		var lado: float = 36.0 if id == "equipe" else (42.0 if POSICOES.has(id) else 49.0)
		if quadro.x < 760.0:
			lado = maxf(30.0, minf(lado, _arte.size.x / 14.0))
		botao.custom_minimum_size = Vector2(lado, lado)
		botao.size = Vector2(lado, lado)
		botao.position = _arte.position + _arte.size * MARCADORES[id] - botao.size * 0.5
		if _rotulos_estacoes.has(id):
			var etiqueta: Label = _rotulos_estacoes[id]
			etiqueta.visible = _ficha.lateral and not etiqueta.text.is_empty()
			etiqueta.size = Vector2(minf(170.0, maxf(78.0, _arte.size.x * 0.18)), 25.0)
			etiqueta.position = botao.position + Vector2(lado + 4.0, (lado - etiqueta.size.y) * 0.5)
		if _legendas.has(id):
			var legenda: Label = _legendas[id]
			legenda.visible = quadro.x >= 850.0
			legenda.position = botao.position + Vector2((lado - legenda.size.x) / 2.0, lado + 4.0)
	var equipe: Button = _botoes["equipe"]
	_rotulo_equipe.size = _rotulo_equipe.get_combined_minimum_size()
	_rotulo_equipe.position = equipe.position + Vector2(
		-_rotulo_equipe.size.x - 12.0, (equipe.size.y - _rotulo_equipe.size.y) / 2.0)
	_ficha.size = _espaco.size
	_ficha.reposicionar()
	_aviso.position = Vector2(16.0, 14.0)
	_aviso.size = Vector2(minf(quadro.x - 32.0, 490.0), 0.0)


func _atualizar_sede() -> void:
	var anterior: int = int(_resumo.get("dinheiro", 0))
	var exibia_saldo: bool = not _resumo.is_empty()
	_resumo = Jogo.resumo_carreira()
	_titulares = Jogo.titulares()
	var dia: Dictionary = _resumo.get("data", {})
	_nome.text = str(_resumo.get("nome", ""))
	_atualizar_etiquetas_clube()
	_data_compacta.text = str(dia.get("texto", ""))
	_data.text = "%s  ·  %s" % [_data_compacta.text, dia.get("fase_nome", "")]
	_data.tooltip_text = _data.text
	_data_compacta.tooltip_text = _data_compacta.text
	var atual: int = int(_resumo.get("dinheiro", 0))
	if exibia_saldo and anterior != atual:
		AudioUI.tocar(get_tree(), "entrada" if atual > anterior else "saida")
		if _animar and not Movimento.reduzido():
			if _animacao_caixa and _animacao_caixa.is_running():
				_animacao_caixa.kill()
			_animacao_caixa = Movimento.contar(_dinheiro, anterior, atual, _escrever_saldo)
		else:
			_escrever_saldo(atual)
	elif not _animacao_caixa or not _animacao_caixa.is_running():
		_escrever_saldo(atual)
	_atualizar_rotulo_transferencias()
	var compromisso: Dictionary = Jogo.proximo_compromisso()
	_botao_mundial.visible = not Jogo.estado_mundial().is_empty()
	_atualizar_compromisso(compromisso)
	var dia_de_jogo: bool = _dia_com_jogo(compromisso)
	var agenda: Dictionary = Jogo.agenda()
	var atividades: Dictionary = _nomes_atividades()
	var indice: int = int(agenda.get("dia_da_semana", 0)) * 2 + _turno_sede
	var turnos: Dictionary = {}
	for jogador: Dictionary in agenda.get("jogadores", []):
		turnos[jogador["id"]] = jogador["turnos"][indice]
	for id: String in POSICOES:
		var botao: Button = _botoes[id]
		var titular: Dictionary = Jogo.detalhe_jogador(str(_titulares.get(id, "")))
		botao.tooltip_text = "%s · %s" % [POSICOES[id], titular.get("apelido", "Vaga aberta")]
		var vazio: bool = titular.is_empty()
		var etiqueta: Label = _rotulos_estacoes[id]
		etiqueta.text = ""
		if not vazio:
			var tarefa: String = atividades.get(turnos.get(titular["id"], ""), "Folga")
			if dia_de_jogo:
				tarefa = "Jogo oficial"
			if titular.get("convivencia", {}).get("indisposto", false):
				tarefa = "Indisposto"
			etiqueta.text = "%s · %s" % [titular["apelido"], tarefa]
			botao.tooltip_text = "%s · %s" % [POSICOES[id], etiqueta.text]
		botao.add_theme_color_override("icon_normal_color", AMBAR if vazio else Tema.VERDE)
		botao.add_theme_stylebox_override("normal", Tema.caixa(
			Color("#32291e") if vazio else FUNDO, Color("#a88962") if vazio else Tema.BORDA, 5))
	_posicionar_area()


func _escrever_saldo(valor: int) -> void:
	_dinheiro.text = "Dinheiro   %s" % _reais(valor)


func _atualizar_rotulo_transferencias() -> void:
	var abertas: bool = _janela_aberta()
	var estado: String = "abertas" if abertas else "fechadas"
	var separador: String = "\n" if size.x < size.y else " "
	_janela.text = "Transferências%s%s" % [separador, estado]
	_janela.add_theme_color_override("font_color", Tema.VERDE if abertas else AMBAR)


func _atualizar_compromisso(compromisso: Dictionary) -> void:
	_proximo_jogo.visible = not compromisso.is_empty() and not bool(_resumo.get("encerrada", false))
	if not _proximo_jogo.visible:
		_topo.size.y = 81.0
		return
	var hoje: bool = bool(compromisso.get("hoje", false))
	var adversario: String = compromisso["adversario"]["nome"]
	if compromisso.get("liga") == "mundial":
		adversario = "Mundial · " + adversario
	_proximo_jogo.text = "Jogo de hoje  ·  " + adversario if hoje else (
		"Próximo jogo  ·  %s  ·  %s" % [adversario, _prazo_jogo(compromisso)])
	_proximo_jogo.accessibility_name = _proximo_jogo.text
	_proximo_jogo.tooltip_text = _proximo_jogo.text
	_proximo_jogo.add_theme_color_override("font_color", AMBAR if hoje else Tema.VERDE)
	_topo.size.y = 109.0


func _janela_aberta() -> bool:
	var data_atual: Dictionary = _resumo.get("data", {})
	return bool(data_atual.get("janela_transferencias", false))


func _ligar_sinais() -> void:
	Eventos.dia_avancou.connect(_dia_avancado)
	Eventos.mundial_definido.connect(_mundial_definido)
	Eventos.mundial_fase.connect(_mudanca_mundial)
	Eventos.mundial_encerrado.connect(_mundial_encerrado)
	Eventos.jogo_automatico.connect(_avisar_jogo_automatico)
	Eventos.dinheiro_mudou.connect(func(_valor: int) -> void: _atualizar_sede())
	Eventos.elenco_mudou.connect(_atualizar_sede)
	Eventos.bandeira_mudou.connect(func(png: String) -> void:
		_aplicar_bandeira(Bandeiras.decodificar(png)))
	Eventos.contrato_vencendo.connect(_contrato_vencendo)
	Eventos.candidatos_chegaram.connect(func(candidatos: Array[Dictionary]) -> void:
		_avisos_dia.append("Candidatos a técnico: %d" % candidatos.size()))
	Eventos.verba_recebida.connect(func(valor: int) -> void:
		_avisos_dia.append("Verba da liga · %s" % _reais(valor)))
	Eventos.salarios_pagos.connect(func(valor: int) -> void:
		_avisos_dia.append("Salários pagos · %s" % _reais(valor)))
	Eventos.salarios_atrasados.connect(func(valor: int, _meses: int) -> void:
		_avisos_dia.append("Salários em atraso · %s" % _reais(valor)))
	Eventos.parcela_paga.connect(func(valor: int, _restantes: int) -> void:
		_avisos_dia.append("Parcela paga · %s" % _reais(valor)))
	Eventos.parcela_atrasada.connect(func(valor: int, _parcelas: int) -> void:
		_avisos_dia.append("Parcelas em atraso · %s" % _reais(valor)))
	Eventos.emprestimo_quitado.connect(func() -> void: _avisos_dia.append("Empréstimo quitado."))
	Eventos.falencia.connect(_encerrar)
	Eventos.tecnico_cansado.connect(func(_valor: int) -> void: _agendar_negocios())
	Eventos.tecnico_esgotado.connect(func(_dias: int, _volta: int) -> void: _agendar_negocios())
	Eventos.tecnico_saiu_de_ferias.connect(func(_dias: int, _volta: int) -> void: _agendar_negocios())
	Eventos.tecnico_voltou_das_ferias.connect(func(_forcadas: bool) -> void: _agendar_negocios())
	Eventos.tecnico_voltou_do_treino.connect(func(_atributo: String, _valor: int) -> void: _agendar_negocios())
	Eventos.bootcamp_iniciado.connect(func(_ate: int) -> void: _agendar_negocios())
	Eventos.bootcamp_encerrado.connect(func(_janela_id: String) -> void: _agendar_negocios())
	Eventos.patrocinio_propostas.connect(func(_propostas: Array) -> void: _agendar_negocios())
	Eventos.patrocinio_assinado.connect(func(_contrato: Dictionary) -> void: _agendar_negocios())
	Eventos.patrocinio_encerrado.connect(func(_contrato: Dictionary, _motivo: String) -> void: _agendar_negocios())
	Eventos.evento_novo.connect(func(_convite: Dictionary) -> void: _agendar_negocios())
	Eventos.caixa_mudou.connect(_agendar_negocios)


func _atualizar_etiquetas_clube() -> void:
	var atual: Dictionary = Jogo.resumo_carreira()
	_comunidade.text = "Reputação %d/100  ·  %s" % [int(atual.get("reputacao", 0)), Negocio.fans(int(atual.get("fas", 0)))]
	_comunidade.tooltip_text = _comunidade.text + "\n" + Negocio.DICA_FAS
	var ferias: String = Negocio.ferias(Jogo.tecnico_atual())
	var legenda: Label = _legendas["tecnico"]
	legenda.text = LOCAIS["tecnico"] if ferias.is_empty() else ferias
	legenda.add_theme_color_override("font_color", Tema.TEXTO if ferias.is_empty() else Negocio.AMBAR)
	legenda.size = legenda.get_combined_minimum_size()
	_botoes["tecnico"].tooltip_text = legenda.text
	var propostas: int = Jogo.patrocinio().get("propostas", []).size()
	_propostas_patrocinio.visible = propostas > 0
	_propostas_patrocinio.text = "%d propostas de patrocínio" % propostas


func _agendar_negocios() -> void:
	if not _atualizacao_negocios:
		_atualizacao_negocios = true
		_atualizar_negocios.call_deferred()


func _atualizar_negocios() -> void:
	_atualizacao_negocios = false
	_atualizar_etiquetas_clube()
	_atualizar_contador_caixa()
	if _ficha.visible and _alvo == "tecnico":
		_montar_ficha()
	elif _ficha.visible and _alvo == "calendario" and _detalhe.is_empty() and is_instance_valid(_bootcamp_sede):
		_montar_bootcamp_sede()
	_posicionar_area()


func _montar_bootcamp_sede() -> void:
	for filho: Node in _bootcamp_sede.get_children():
		_bootcamp_sede.remove_child(filho)
		filho.queue_free()
	Negocio.bootcamp(_bootcamp_sede, Jogo.bootcamp(), int(_resumo["dia"]), int(Jogo.resumo_carreira().get("dinheiro", 0)), _iniciar_bootcamp)
	_bootcamp_sede.visible = _bootcamp_sede.get_child_count() > 0
	_ficha.ajustar_altura.call_deferred()


func _iniciar_bootcamp() -> void:
	var resultado: Dictionary = Jogo.iniciar_bootcamp()
	_mostrar_aviso("Bootcamp iniciado. Vai até " + V.dia(int(resultado["ate"])) if resultado["ok"] else Negocio.erro(resultado))
	_montar_bootcamp_sede()


func _contrato_vencendo(pessoa: Dictionary, tipo: String, restantes: int) -> void:
	var nome: String = str(pessoa.get("nome" if tipo == "tecnico" else "apelido", ""))
	var prazo: String = "em %d dias" % restantes if restantes > 1 else ("amanhã" if restantes == 1 else "hoje")
	_avisos_dia.append("Contrato de %s vence %s." % [nome, prazo])


func _dia_avancado(_dados: Dictionary) -> void:
	if not _avancando:
		_atualizar_apos_avanco()


func _atualizar_apos_avanco() -> void:
	_atualizar_sede()
	if _fim:
		return
	if _ficha.visible:
		_montar_ficha()
	if not _avisos_dia.is_empty():
		_mostrar_aviso("\n".join(_avisos_dia))
		_avisos_dia.clear()


func _mostrar_aviso(mensagem: String) -> void:
	_aviso.text = mensagem
	_aviso.size.y = 0.0
	_aviso.show()
	_tempo_aviso.start(5.2)


func _input(evento: InputEvent) -> void:
	if is_instance_valid(_liga_visual) or is_instance_valid(_mundial_visual) or is_instance_valid(_cerimonia) or is_instance_valid(_agenda_visual) or is_instance_valid(_caixa_visual) or is_instance_valid(_vida_visual) or not is_instance_valid(_ficha) or not _ficha.visible or _fim or is_instance_valid(_confirmacao):
		return
	if evento.is_action_pressed("ui_cancel"):
		_voltar()
		get_viewport().set_input_as_handled()
	if not _ficha.lateral and evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		if _ficha.painel.get_global_rect().has_point(evento.position):
			return
		_ficha.esconder()
		for botao: Button in _botoes.values() + [_dinheiro, _rotulo_equipe]:
			if botao.get_global_rect().has_point(evento.position):
				get_viewport().set_input_as_handled()
				return


func _abrir(id: String) -> void:
	if _fim or _saindo:
		return
	_alvo = "financas" if id == "dinheiro" else id
	_detalhe = "dinheiro" if id == "dinheiro" else ""
	_id_pessoa = ""
	_posicao_edicao = ""
	_volta_perfil = ""
	_ficha.abrir_mais_alto = id == "calendario"
	_montar_ficha()
	_ficha.abrir(_dinheiro if id == "dinheiro" else _botoes[id], _animar)
	_ficha.ajustar_altura.call_deferred()


func _navegar(destino: String, pessoa: String = "") -> void:
	if _alvo == "equipe" and _detalhe in ["", "contratos"] and destino in ["perfil", "contrato_jogador"]:
		_volta_perfil = _detalhe
	_detalhe = "" if POSICOES.has(_alvo) and destino == "perfil" else destino
	_id_pessoa = pessoa
	_montar_ficha()
	_ficha.seta.grab_focus()


func _abrir_mercado_sede() -> void:
	_abrir("equipe")
	_navegar("mercado_equipe")


func _voltar() -> void:
	if _fim:
		_ir_menu()
	elif _detalhe.is_empty():
		_ficha.esconder(true)
	else:
		match _detalhe:
			"cancelar_contrato": _navegar(_retorno_cancelamento, _id_pessoa)
			"renovar": _navegar("contrato_jogador", _id_pessoa)
			"contrato_jogador", "campeoes_jogador", "convivencia_jogador":
				_navegar("contratos" if _volta_perfil == "contratos" else "perfil", _id_pessoa)
			"perfil": _navegar(_volta_perfil)
			"comparar": _navegar("escalar")
			"agentes_equipe": _navegar("mercado_equipe")
			"proposta": _navegar("agentes_equipe" if _alvo == "equipe" else "mercado")
			_: _navegar("")


func _montar_ficha() -> void:
	match _alvo:
		"calendario": _calendario()
		"financas": _financas()
		"tecnico": _tecnico()
		"equipe": _equipe()
		_: _estacao()
	var expandir: bool = _detalhe == "convivencia_jogador"
	if _ficha.expandir_altura != expandir:
		_ficha.expandir_altura = expandir
		_ficha.reposicionar()
	_ficha.ajustar_altura.call_deferred()


func _calendario() -> void:
	var compromisso: Dictionary = Jogo.proximo_compromisso()
	if _detalhe == "lado" and _escolhe_lado(compromisso):
		_mostrar_lados(compromisso)
		return
	_detalhe = ""
	var hoje: bool = bool(compromisso.get("hoje", false))
	var semana: int = floori((int(_resumo.get("dia", 1)) - 1) / 7.0) + 1
	var titulo: String = "Jogo de hoje" if hoje else "Semana %d" % semana
	var corpo: VBoxContainer = _ficha.atualizar("Quadro da temporada", titulo, false)
	var jogo: VBoxContainer = _cartao_sede(corpo, "Próximo jogo" if not hoje else "Compromisso da rodada")
	_mostrar_compromisso(jogo, compromisso)
	if not str(compromisso.get("adversario", {}).get("id", "")).is_empty():
		_botao(jogo, "Relatório do olheiro", _abrir_vida.bind("olheiro", compromisso["adversario"]["id"]))
	_botao(jogo, "Abrir Liga", _abrir_liga)
	if _botao_mundial.visible:
		_botao(jogo, "Abrir Mundial", _abrir_mundial)
	var agenda: VBoxContainer = _cartao_sede(corpo, "Agenda de hoje")
	_mostrar_agenda_do_dia(agenda, _dia_com_jogo(compromisso))
	_botao(agenda, "Agenda semanal", _abrir_agenda)
	_bootcamp_sede = V.linha(corpo, 0, true)
	_montar_bootcamp_sede()
	var convites: int = Jogo.eventos_pendentes().size()
	if convites > 0:
		_botao(corpo, "%d convite esperando" % convites if convites == 1 else "%d convites esperando" % convites, _abrir_caixa)
	var prioridades: Array = Jogo.caixa_de_entrada("pedem_resposta", 3)["mensagens"]
	if not prioridades.is_empty():
		var atencao: VBoxContainer = _cartao_sede(corpo, "Pedem sua atenção")
		for item: Dictionary in prioridades:
			var aviso: Button = _botao(atencao, item["titulo"], _abrir_caixa.bind(item["id"]))
			aviso.tooltip_text = aviso.text
			aviso.add_theme_font_size_override("font_size", Tema.LEGENDA)
			aviso.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var liga: Dictionary = Jogo.estado_liga()
	var ultimo: Dictionary = Classificacao.ultimo_resultado(liga)
	if not ultimo.is_empty():
		var texto: Label = _texto(corpo, Classificacao.resumo_jogo(ultimo), 16, Tema.VERDE)
		texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_botao(corpo, "Ver último resultado", _abrir_liga.bind(true))
	corpo.add_child(HSeparator.new())
	_linha(corpo, "Dia de pagamento", _pagamento(Jogo.resumo_financeiro()))
	_linha(corpo, "Transferências", "Abertas" if _janela_aberta() else "Fechadas")
	if not _ficha.lateral:
		_botao(corpo, "Avançar dia", _avancar, true)
		_botao(corpo, "Avançar até o próximo evento", _avancar.bind(true))


func _mostrar_agenda_do_dia(corpo: VBoxContainer, jogo_hoje: bool) -> void:
	var agenda: Dictionary = Jogo.agenda()
	if jogo_hoje:
		_texto(corpo, "Concentração para o jogo oficial.", Tema.LEGENDA, Tema.SUAVE)
		return
	var jogadores: Array = agenda.get("jogadores", [])
	if jogadores.is_empty():
		_texto(corpo, "Elenco vazio.", Tema.LEGENDA, Tema.SUAVE)
		return
	var turnos: HBoxContainer = HBoxContainer.new()
	corpo.add_child(turnos)
	for periodo: int in range(2):
		var escolha: Button = _botao(turnos, "Manhã" if periodo == 0 else "Tarde", _selecionar_turno_sede.bind(periodo), _turno_sede == periodo)
		escolha.size_flags_horizontal = SIZE_EXPAND_FILL
		escolha.add_theme_font_size_override("font_size", Tema.LEGENDA)
	var atividades: Dictionary = _nomes_atividades()
	var grupos: Dictionary = {}
	var indice: int = int(agenda["dia_da_semana"]) * 2 + _turno_sede
	for jogador: Dictionary in jogadores:
		var id: String = jogador["turnos"][indice]
		grupos[id] = int(grupos.get(id, 0)) + 1
	for id: String in grupos:
		var quantidade: int = grupos[id]
		_linha(corpo, atividades.get(id, id), "%d jogador%s" % [quantidade, "es" if quantidade != 1 else ""], Tema.LEGENDA)


func _dia_com_jogo(compromisso: Dictionary) -> bool:
	if compromisso.get("hoje", false):
		return true
	var hoje: int = _resumo.get("dia", 1)
	var liga: Dictionary = Jogo.estado_liga()
	var mundial: Dictionary = Jogo.estado_mundial()
	var mata_mata: Dictionary = mundial.get("mata_mata", {})
	var confrontos: Array = liga.get("jogos", []) + liga.get("series", []) + mundial.get("suica", [])
	for fase: String in mata_mata:
		confrontos.append_array(mata_mata[fase])
	for jogo: Dictionary in confrontos:
		if jogo["dia"] == hoje and (jogo["a"].get("eh_jogador", false) or jogo["b"].get("eh_jogador", false)):
			return true
	return false


func _selecionar_turno_sede(periodo: int) -> void:
	_turno_sede = periodo
	_atualizar_sede()
	_calendario()


func _nomes_atividades() -> Dictionary:
	var atividades: Dictionary = {"": "Folga"}
	for atividade: Dictionary in Jogo.atividades_treino():
		atividades[atividade["id"]] = atividade["nome"]
	return atividades


func _atualizar_contador_caixa() -> void:
	var novos: int = Jogo.caixa_de_entrada("", 1)["nao_lidas"]
	_botao_caixa.text = "Caixa de entrada" if novos == 0 else "Caixa de entrada · %d" % novos
	_botao_caixa.tooltip_text = "Nenhuma mensagem nova" if novos == 0 else "%d sem ler" % novos
	var convites: int = Jogo.eventos_pendentes().size()
	if convites > 0:
		_botao_caixa.tooltip_text += "\n%d convite esperando" % convites if convites == 1 else "\n%d convites esperando" % convites


func _abrir_caixa(id: String = "") -> void:
	if _fim or _saindo or is_instance_valid(_caixa_visual):
		return
	_caixa_visual = CaixaVisual.new()
	_caixa_visual.name = "CaixaDeEntrada"
	_caixa_visual.selecionado = id
	_caixa_visual.voltar.connect(_fechar_caixa)
	_caixa_visual.abrir_destino.connect(_ir_do_aviso)
	_espaco.hide()
	_topo.hide()
	_rodape.hide()
	add_child(_caixa_visual)
	_caixa_visual.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _fechar_caixa() -> void:
	_caixa_visual.hide()
	_caixa_visual.queue_free()
	_caixa_visual = null
	_espaco.show()
	_topo.show()
	_rodape.show()
	if _ficha.visible:
		_montar_ficha()
	_botao_caixa.grab_focus()


func _ir_do_aviso(acao: String, id: String) -> void:
	_fechar_caixa()
	match acao:
		"agenda": _abrir_agenda()
		"mundial": _abrir_mundial(id)
		"tecnico": _abrir("tecnico")
		"patrocinio": _abrir_vida("patrocinio")
		"coletiva": _abrir_vida("coletiva")
		"conversa", "campeoes", "contrato", "perfil":
			if Jogo.detalhe_jogador(id).get("no_elenco", false):
				var abas: Dictionary = {"conversa": "convivencia_jogador", "campeoes": "campeoes_jogador",
					"contrato": "contrato_jogador", "perfil": "perfil"}
				_abrir("equipe")
				_navegar(abas[acao], id)


func _abrir_vida(modo: String, rival_id: String = "") -> void:
	if _fim or _saindo or is_instance_valid(_vida_visual):
		return
	_vida_visual = VidaVisual.new()
	_vida_visual.name = "VidaDoClube"
	_vida_visual.modo = modo
	_vida_visual.rival_id = rival_id
	_vida_visual.voltar.connect(_fechar_vida)
	_vida_visual.abrir_agenda.connect(func() -> void:
		_fechar_vida()
		_abrir_agenda())
	_espaco.hide()
	_topo.hide()
	_rodape.hide()
	add_child(_vida_visual)
	_vida_visual.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _fechar_vida() -> void:
	_vida_visual.hide()
	_vida_visual.queue_free()
	_vida_visual = null
	_restaurar_quadro()


func _mostrar_compromisso(corpo: VBoxContainer, compromisso: Dictionary) -> void:
	if compromisso.is_empty():
		_texto(corpo, "Sem jogo oficial marcado.", 16, Tema.SUAVE)
		return
	var hoje: bool = bool(compromisso.get("hoje", false))
	var rival: Dictionary = compromisso["adversario"]
	_texto(corpo, rival["nome"], 24).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var tipo: String = str(compromisso["tipo"])
	var fase: String = "Rodada %d" % int(compromisso.get("rodada", 0)) if tipo == "liga" else MundialVisual.FASES.get(tipo, tipo.capitalize())
	var nome_liga: String = "Mundial" if compromisso["liga"] == "mundial" else "Liga " + str(compromisso["liga"]).capitalize()
	var competicao: String = "%s · %s" % [nome_liga, fase]
	var formato: String = str(compromisso.get("formato", ""))
	if not formato.is_empty():
		competicao += " · " + formato
	_texto(corpo, competicao, 16, Tema.SUAVE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var data: Dictionary = Calendario.data(int(compromisso["dia"]))
	var data_legivel: String = data["texto"] if hoje else "%s · %s" % [data["texto"], _prazo_jogo(compromisso)]
	_texto(corpo, data_legivel, 16, Tema.SUAVE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not hoje or str(rival.get("id", "")).is_empty():
		_mostrar_escalacao(corpo, compromisso)
		return
	if compromisso.has("serie") and int(compromisso["serie"].get("melhor_de", 0)) > 1:
		var serie: Dictionary = compromisso["serie"]
		var sua_equipe: bool = serie["a"].get("eh_jogador", false)
		var vitorias: Dictionary = serie["vitorias"]
		_texto(corpo, "Jogo %d de até %d · %d a %d" % [compromisso["jogo_da_serie"], serie["melhor_de"],
			vitorias["a" if sua_equipe else "b"], vitorias["b" if sua_equipe else "a"]], 16)
	if not _escolhe_lado(compromisso):
		_texto(corpo, "O rival tem a primeira escolha.", 15, Tema.SUAVE)
	var rotulo: String = "Retomar draft" if _pode_retomar_draft(true) else "Ir ao draft"
	var acoes: HBoxContainer = HBoxContainer.new()
	acoes.add_theme_constant_override("separation", 8)
	corpo.add_child(acoes)
	var manual: Button = _botao(acoes, rotulo, _preparar_draft_oficial, true)
	var automatico: Button = _botao(acoes, "Jogar no automático", _pedir_automatico.bind(compromisso))
	for botao: Button in [manual, automatico]:
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.add_theme_font_size_override("font_size", 16)
	_mostrar_escalacao(corpo, compromisso)


func _mostrar_escalacao(corpo: VBoxContainer, compromisso: Dictionary) -> void:
	var escalacao: Dictionary = compromisso.get("escalacao", {})
	var indispostos: Array = escalacao.get("indispostos", [])
	var trocas: Array = escalacao.get("substituicoes", [])
	var hoje: bool = compromisso.get("hoje", false)
	var wo: bool = escalacao.get("wo", false) and (hoje or not indispostos.is_empty())
	if trocas.is_empty() and indispostos.is_empty() and not wo:
		return
	_texto(corpo, "Escalação de hoje" if hoje else "Escalação prevista", Tema.CORPO, Tema.VERDE)
	for troca: Dictionary in trocas:
		var saiu: String = troca["saiu"].get("apelido", "")
		var entrou: String = troca["entrou"].get("apelido", "")
		var texto: String = "%s entra no lugar de %s" % [entrou, saiu] if not entrou.is_empty() else "%s fica sem substituto" % saiu
		if saiu.is_empty():
			texto = "%s assume a vaga" % entrou
		texto = "%s · %s" % [POSICOES.get(troca["posicao"], ""), texto]
		_texto(corpo, texto, Tema.LEGENDA, Tema.TEXTO).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for pessoa: Dictionary in indispostos:
		var retorno: String = Calendario.data(pessoa["volta_no_dia"])["texto"]
		var aviso: String = "%s indisposto · %s · Volta em %s" % [pessoa["apelido"], pessoa["motivo"], retorno]
		_texto(corpo, aviso, Tema.LEGENDA, Tema.ALERTA).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if wo:
		_texto(corpo, "O elenco disponível não é suficiente. Se continuar assim, a partida será W.O.",
			Tema.LEGENDA, Tema.PERIGO).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _abrir_agenda() -> void:
	if _fim or _saindo or is_instance_valid(_agenda_visual):
		return
	_agenda_visual = AgendaVisual.new()
	_agenda_visual.name = "Agenda"
	_agenda_visual.voltar.connect(_fechar_agenda)
	_espaco.hide()
	_topo.hide()
	_rodape.hide()
	add_child(_agenda_visual)
	_agenda_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fechar_agenda() -> void:
	_agenda_visual.hide()
	_agenda_visual.queue_free()
	_agenda_visual = null
	_restaurar_quadro()


func _abrir_liga(ultimo_resultado: bool = false) -> void:
	if _fim or _saindo or is_instance_valid(_liga_visual):
		return
	_liga_visual = LigaVisual.new()
	_liga_visual.name = "Liga"
	_liga_visual.animar = _animar
	_liga_visual.preparar(ultimo_resultado)
	_liga_visual.voltar.connect(_fechar_liga)
	_liga_visual.abrir_mundial.connect(_abrir_mundial)
	_espaco.hide()
	_topo.hide()
	_rodape.hide()
	add_child(_liga_visual)
	_liga_visual.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fechar_liga() -> void:
	_liga_visual.hide()
	_liga_visual.queue_free()
	_liga_visual = null
	_restaurar_quadro()


func _abrir_mundial(pagina: String = "", serie: Dictionary = {}) -> void:
	if _fim or _saindo or is_instance_valid(_mundial_visual) or Jogo.estado_mundial().is_empty():
		return
	_mundial_visual = MundialVisual.new()
	_mundial_visual.name = "Mundial"
	_mundial_visual.pagina_inicial = pagina
	_mundial_visual.serie_inicial = serie
	_mundial_visual.voltar.connect(_fechar_mundial)
	if is_instance_valid(_liga_visual):
		_liga_visual.hide()
	else:
		_espaco.hide()
		_topo.hide()
		_rodape.hide()
	add_child(_mundial_visual)
	_mundial_visual.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _fechar_mundial() -> void:
	_mundial_visual.hide()
	_mundial_visual.queue_free()
	_mundial_visual = null
	if is_instance_valid(_liga_visual):
		_liga_visual.show()
		var atalho: Button = _liga_visual.find_child("AbrirMundial", true, false) as Button
		if atalho:
			atalho.grab_focus()
	else:
		_restaurar_quadro()


func _restaurar_quadro() -> void:
	_espaco.show()
	_topo.show()
	_rodape.show()
	_atualizar_sede()
	_posicionar_area()
	if _ficha.visible:
		_montar_ficha()
		_ficha.seta.grab_focus()


func _preparar_draft_oficial() -> void:
	var compromisso: Dictionary = Jogo.proximo_compromisso()
	if not compromisso.get("hoje", false) or str(compromisso.get("adversario", {}).get("id", "")).is_empty():
		return
	if _escolhe_lado(compromisso) and not _pode_retomar_draft(true) and _titulares.size() == POSICOES.size():
		_navegar("lado")
		return
	_abrir_draft(true)


func _mostrar_lados(compromisso: Dictionary) -> void:
	var rival: Dictionary = compromisso["adversario"]
	var corpo: VBoxContainer = _ficha.atualizar("Draft oficial", "Escolher lado", true)
	_texto(corpo, rival["nome"], 19).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_botao(corpo, "Azul · primeira escolha", _abrir_draft.bind(true, true), true)
	_botao(corpo, "Vermelho · segunda escolha", _abrir_draft.bind(true, false))


func _pedir_automatico(compromisso: Dictionary) -> void:
	if _fim or _saindo or _avancando:
		return
	if _titulares.size() < POSICOES.size():
		_confirmar_compromisso("Jogar no automático?", "O técnico poderá completar a escalação. "
			+ "Se faltar jogador, a liga registra W.O.", "Jogar", _jogar_automatico.bind(compromisso))
		return
	_jogar_automatico(compromisso)


func _jogar_automatico(compromisso: Dictionary) -> void:
	if _fim or _saindo or _avancando:
		return
	var atual: Dictionary = Jogo.proximo_compromisso()
	if not atual.get("hoje", false) or atual["dia"] != compromisso["dia"] or atual.get("jogo_da_serie", 0) != compromisso.get("jogo_da_serie", 0):
		return
	_avancando = true
	var resultado: Dictionary = Jogo.jogar_compromisso_automatico()
	_avancando = false
	if not resultado.get("ok", false):
		_erro(resultado)
		return
	_atualizar_sede()
	if compromisso.get("liga") == "mundial":
		_abrir_mundial("suica" if compromisso.get("tipo") == "suica" else "mata_mata", resultado["jogo"])
	else:
		_abrir_liga(true)


func _avisar_jogo_automatico(jogo: Dictionary) -> void:
	var destino: String = "no Mundial" if jogo.get("liga") == "mundial" else "na classificação"
	_avisos_dia.append("O técnico jogou no automático. Confira o resultado %s." % destino)


func _mundial_definido(estado: Dictionary) -> void:
	_botao_mundial.show()
	_avisos_dia.append("Sua equipe está no Mundial." if estado["seu_time"]["classificado"] else "O Mundial foi definido.")


func _mudanca_mundial(fase: String) -> void:
	_avisos_dia.append("Mundial · %s começou." % MundialVisual.FASES.get(fase, fase))


func _mundial_encerrado(resumo: Dictionary) -> void:
	_avisos_dia.append("%s venceu o Mundial." % resumo["campeao"]["nome"])
	if str(resumo.get("seu_resultado", "")) == "campeao":
		_abrir_cerimonia.call_deferred(resumo)


func _abrir_cerimonia(resumo: Dictionary) -> void:
	if is_instance_valid(_cerimonia) or _saindo:
		return
	_cerimonia = CerimoniaMundial.new()
	_cerimonia.name = "CerimoniaMundial"
	_cerimonia.resumo = resumo
	_cerimonia.fechada.connect(_fechar_cerimonia)
	_cerimonia.abrir_mundial.connect(func() -> void:
		_fechar_cerimonia()
		_abrir_mundial("historico"))
	add_child(_cerimonia)
	_cerimonia.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _fechar_cerimonia() -> void:
	if not is_instance_valid(_cerimonia):
		return
	_cerimonia.hide()
	_cerimonia.queue_free()
	_cerimonia = null


func _confirmar_compromisso(titulo: String, texto: String, acao: String, executar: Callable) -> void:
	if is_instance_valid(_confirmacao):
		return
	_confirmacao = ConfirmationDialog.new()
	_confirmacao.title = titulo
	_confirmacao.dialog_text = texto
	_confirmacao.exclusive = true
	_confirmacao.get_ok_button().text = acao
	_confirmacao.get_cancel_button().text = "Cancelar"
	_confirmacao.confirmed.connect(func() -> void:
		_fechar_confirmacao()
		executar.call())
	_confirmacao.canceled.connect(_fechar_confirmacao)
	add_child(_confirmacao)
	_confirmacao.popup_centered()
	_confirmacao.get_cancel_button().grab_focus()


static func _prazo_jogo(compromisso: Dictionary) -> String:
	if compromisso.get("hoje", false):
		return "Hoje"
	var dias: int = int(compromisso["dias_ate"])
	return "Amanhã" if dias == 1 else "Em %d dias" % dias


static func _escolhe_lado(compromisso: Dictionary) -> bool:
	return bool(compromisso.get("hoje", false)) and compromisso.get("escolhe_lado", "") == "jogador"


func _avancar(ate_evento: bool = false) -> void:
	if _avancando or _fim or _saindo or is_instance_valid(_confirmacao):
		return
	if Jogo.proximo_compromisso().get("hoje", false):
		_confirmar_compromisso("Avançar sem jogar?", "O técnico joga no automático. "
			+ "Se faltar jogador para completar a escalação, a liga registra W.O.",
			"Avançar", _executar_avanco.bind(false))
		return
	_executar_avanco(ate_evento)


func _executar_avanco(ate_evento: bool) -> void:
	if _avancando or _fim or _saindo:
		return
	_avancando = true
	_aviso.hide()
	var resultado: Dictionary = Jogo.avancar_ate_evento() if ate_evento else Jogo.avancar_dia()
	_avancando = false
	if not bool(resultado.get("ok", false)):
		_erro(resultado)
		return
	if not Jogo.estado_draft().is_empty():
		Jogo.encerrar_draft()
	_atualizar_apos_avanco()
	if not _fim and Jogo.proximo_compromisso().get("hoje", false):
		_abrir("calendario")
		return
	if _ficha.lateral:
		(_evento_rodape if ate_evento else _avanco_rodape).grab_focus()
	elif not _fim and _ficha.visible and _alvo == "calendario" and _detalhe.is_empty():
		var acao: Control = _ficha.corpo.get_child(-1 if ate_evento else -2)
		acao.grab_focus()


func _estacao() -> void:
	var categoria: String = "Estação · %s" % POSICOES[_alvo]
	var jogador: Dictionary = Jogo.detalhe_jogador(str(_titulares.get(_alvo, "")))
	if not jogador.is_empty():
		_perfil_jogador(categoria, jogador)
		return
	if not _janela_aberta():
		_texto(_ficha.atualizar(categoria, "Vaga aberta", false), "Transferências fechadas.", 19, Tema.SUAVE)
		return
	if _detalhe == "proposta":
		jogador = Jogo.detalhe_jogador(_id_pessoa)
		if not jogador.is_empty():
			_ficha_proposta(categoria, jogador)
			return
		_detalhe = "mercado"
	if _detalhe == "mercado":
		var corpo: VBoxContainer = _ficha.atualizar(categoria, "Agentes livres", true)
		var agentes: Array[Dictionary] = Jogo.listar_mercado({"posicao": _alvo})
		for agente: Dictionary in agentes:
			_botao(corpo, "%s  ·  Nível %d  ·  %s" % [agente["apelido"], agente["nivel_geral"], _reais(int(agente["salario_pedido"]))], _navegar.bind("proposta", agente["id"]))
		if agentes.is_empty():
			_texto(corpo, "Sem agentes livres para esta posição.")
		return
	_botao(_ficha.atualizar(categoria, "Vaga aberta", false), "Ver agentes livres", _navegar.bind("mercado"), true)


func _atributos_jogador(corpo: VBoxContainer, jogador: Dictionary) -> void:
	_texto(corpo, "Atributos", 19)
	var atributos: Dictionary = jogador.get("atributos", {})
	var notas: Dictionary = {"Nível": jogador["nivel_geral"]}
	for id: String in ATRIBUTOS:
		notas[ATRIBUTOS[id]] = atributos[id]
	_barras(corpo, notas)


func _ficha_proposta(categoria: String, jogador: Dictionary) -> void:
	var corpo: VBoxContainer = _ficha.atualizar(categoria, jogador["apelido"], true)
	var dados: VBoxContainer = _apresentacao_pessoa(corpo, jogador)
	dados.size_flags_vertical = SIZE_SHRINK_CENTER
	var nome: Label = _texto(dados, jogador.get("nome_real", jogador["apelido"]), Tema.CORPO)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto(dados, "%d anos" % jogador["idade"], Tema.LEGENDA, Tema.SUAVE)
	_atributos_jogador(corpo, jogador)
	var salario: SpinBox = _salario(corpo, int(jogador["salario_pedido"]))
	var duracao: OptionButton = _duracoes(corpo)
	var titular: CheckButton = CheckButton.new()
	titular.text = "Garantir titularidade"
	corpo.add_child(titular)
	_botao(corpo, "Enviar proposta", func() -> void:
		_contratar_jogador(jogador["id"], int(salario.value), duracao.get_selected_id(), titular.button_pressed), true)


func _contratar_jogador(id: String, salario: int, meses: int, clausula: bool) -> void:
	var resultado: Dictionary = Jogo.fazer_proposta(id, {"salario": salario, "duracao_meses": meses, "clausula_titular": clausula})
	if not bool(resultado.get("ok", false)):
		_erro(resultado)
		return
	_mostrar_aviso(str(resultado.get("mensagem", "")))
	if bool(resultado.get("aceita", false)):
		if _alvo == "equipe":
			_navegar("")
			return
		var titulares: Dictionary = Jogo.titulares()
		titulares[_alvo] = id
		var escalacao: Dictionary = Jogo.definir_titulares(titulares)
		if not bool(escalacao.get("ok", false)):
			_erro(escalacao)
		_navegar("")


func _equipe() -> void:
	match _detalhe:
		"escalar":
			_escolher_titular()
		"comparar":
			_comparar_titular()
		"mercado_equipe":
			var corpo: VBoxContainer = _ficha.atualizar("Equipe", "Agentes livres", true)
			for posicao: String in POSICOES:
				_botao(corpo, POSICOES[posicao], _abrir_mercado_equipe.bind(posicao))
		"agentes_equipe", "proposta":
			_mercado_equipe()
		"contratos":
			_lista_contratos()
		"perfil", "campeoes_jogador", "contrato_jogador", "convivencia_jogador", "renovar", "cancelar_contrato":
			var jogador: Dictionary = Jogo.detalhe_jogador(_id_pessoa)
			if bool(jogador.get("no_elenco", false)):
				_perfil_jogador("Equipe", jogador)
			else:
				_detalhe = ""
				_lista_equipe()
		_:
			_lista_equipe()


func _lista_equipe() -> void:
	var corpo: VBoxContainer = _ficha.atualizar("Sede da equipe", "Equipe", false)
	_texto(corpo, "Titulares", 19, Tema.VERDE)
	for posicao: String in POSICOES:
		var jogador: Dictionary = Jogo.detalhe_jogador(str(_titulares.get(posicao, "")))
		var linha: HBoxContainer = HBoxContainer.new()
		corpo.add_child(linha)
		if jogador.is_empty():
			var vaga: Button = _botao(linha, "%s · Vaga aberta" % POSICOES[posicao], _abrir_escalacao.bind(posicao))
			vaga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			var perfil: Button = _botao(linha, "%s · %s" % [_nome_posicao_jogador(posicao, jogador), jogador["apelido"]],
				_navegar.bind("perfil", jogador["id"]))
			perfil.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			perfil.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			var escalar: Button = _botao(linha, "Escalar", _abrir_escalacao.bind(posicao))
			escalar.accessibility_name = "Escalar %s" % POSICOES[posicao]
	_texto(corpo, "Reservas", 19, Tema.VERDE)
	var tem_reservas: bool = false
	var elenco: Array[Dictionary] = Jogo.listar_elenco()
	for jogador: Dictionary in elenco:
		if not jogador["titular"]:
			tem_reservas = true
			_botao(corpo, "%s · Nível %d" % [jogador["apelido"], jogador["nivel_geral"]],
				_navegar.bind("perfil", jogador["id"]))
	if not tem_reservas:
		_texto(corpo, "Sem reservas.", 17, Tema.SUAVE)
	if not elenco.is_empty():
		var evento: Dictionary = Jogo.agenda()["confraternizacao"]
		var confraternizar: Button = _botao(corpo, "Confraternizar · %s" % _reais(evento["custo"]), _pedir_confraternizacao)
		confraternizar.accessibility_name = "Confraternizar"
		confraternizar.disabled = not evento["disponivel"] or not evento["dinheiro_suficiente"]
		if confraternizar.disabled:
			var motivo: String = "Já houve uma confraternização neste mês." if not evento["disponivel"] else "Caixa insuficiente."
			_texto(corpo, motivo, Tema.LEGENDA, Tema.SUAVE)
	_botao(corpo, "Contratos", _navegar.bind("contratos"))
	_botao(corpo, "Ver agentes livres", _navegar.bind("mercado_equipe"))
	_botao(corpo, "Memória do clube", _abrir_vida.bind("memoria"))


func _lista_contratos() -> void:
	var corpo: VBoxContainer = _ficha.atualizar("Equipe", "Contratos", true)
	var jogadores: Array[Dictionary] = Jogo.listar_elenco()
	jogadores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["contrato"].get("dia_fim", 0)) < int(b["contrato"].get("dia_fim", 0)))
	for jogador: Dictionary in jogadores:
		var salario: String = _reais(int(jogador["contrato"].get("salario", 0)))
		_botao(corpo, "%s · %s/mês" % [jogador["apelido"], salario],
			_navegar.bind("contrato_jogador", jogador["id"]))
	if jogadores.is_empty():
		_texto(corpo, "Sem contratos.", 17, Tema.SUAVE)


func _abrir_mercado_equipe(posicao: String) -> void:
	_posicao_edicao = posicao
	_navegar("agentes_equipe")


func _mercado_equipe() -> void:
	var categoria: String = "Mercado · %s" % POSICOES[_posicao_edicao]
	if _detalhe == "proposta":
		var jogador: Dictionary = Jogo.detalhe_jogador(_id_pessoa)
		if not jogador.is_empty() and not bool(jogador.get("no_elenco", false)):
			_ficha_proposta(categoria, jogador)
			return
		_detalhe = "agentes_equipe"
	var corpo: VBoxContainer = _ficha.atualizar(categoria, "Agentes livres", true)
	var agentes: Array[Dictionary] = Jogo.listar_mercado({"posicao": _posicao_edicao})
	for agente: Dictionary in agentes:
		_botao(corpo, "%s · Nível %d · %s" % [agente["apelido"], agente["nivel_geral"], _reais(agente["salario_pedido"])],
			_navegar.bind("proposta", agente["id"]))
	if agentes.is_empty():
		_texto(corpo, "Sem agentes livres para esta posição.", 17, Tema.SUAVE)


func _abrir_escalacao(posicao: String) -> void:
	_posicao_edicao = posicao
	_navegar("escalar")


func _afinidade(jogador: Dictionary) -> int:
	var afinidades: Dictionary = jogador["afinidade_posicao"]
	return roundi(float(afinidades.get(_posicao_edicao, 0.0)) * 100.0)


func _escolher_titular() -> void:
	var corpo: VBoxContainer = _ficha.atualizar("Equipe", "Escalar · %s" % POSICOES[_posicao_edicao], true)
	var atual: String = str(_titulares.get(_posicao_edicao, ""))
	var jogadores: Array[Dictionary] = Jogo.listar_elenco()
	jogadores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _afinidade(a) > _afinidade(b))
	var tem_candidatos: bool = false
	for jogador: Dictionary in jogadores:
		if jogador["id"] != atual:
			tem_candidatos = true
			_botao(corpo, "%s · Afinidade %d%%" % [jogador["apelido"], _afinidade(jogador)],
				_navegar.bind("comparar", jogador["id"]))
	if not atual.is_empty():
		_botao(corpo, "Deixar vaga aberta", _navegar.bind("comparar"))
	elif not tem_candidatos:
		_texto(corpo, "Sem jogadores na equipe.", 17, Tema.SUAVE)
		_botao(corpo, "Ver agentes livres", _abrir_mercado_equipe.bind(_posicao_edicao))


func _comparar_titular() -> void:
	var atual: Dictionary = Jogo.detalhe_jogador(str(_titulares.get(_posicao_edicao, "")))
	var candidato: Dictionary = Jogo.detalhe_jogador(_id_pessoa)
	var corpo: VBoxContainer = _ficha.atualizar("Equipe", "Escalar · %s" % POSICOES[_posicao_edicao], true)
	for rotulo: String in ["Atual", "Proposta"]:
		var jogador: Dictionary = atual if rotulo == "Atual" else candidato
		_linha(corpo, rotulo, str(jogador.get("apelido", "Vaga aberta")))
		if not jogador.is_empty():
			_linha(corpo, "Nível / Afinidade", "%d / %d%%" % [jogador["nivel_geral"], _afinidade(jogador)])
	var anterior: String = str(candidato.get("posicao_titular", ""))
	if POSICOES.has(anterior) and anterior != _posicao_edicao:
		_texto(corpo, "%s ficará sem titular." % POSICOES[anterior], 16, AMBAR)
	_botao(corpo, "Confirmar escalação", _escalar.bind(_id_pessoa), true)


func _escalar(id: String) -> void:
	var titulares: Dictionary = Jogo.titulares()
	if not id.is_empty():
		var anterior: Variant = titulares.find_key(id)
		if anterior != null:
			titulares.erase(anterior)
		titulares[_posicao_edicao] = id
	else:
		titulares.erase(_posicao_edicao)
	var resultado: Dictionary = Jogo.definir_titulares(titulares)
	if resultado["ok"]:
		_navegar("")
	else:
		_erro(resultado)


static func _nome_posicao_jogador(posicao: String, jogador: Dictionary) -> String:
	var sexo: String = jogador.get("aparencia", {}).get("sexo", "masculino")
	return SistemaClube.nome_posicao(posicao, sexo).capitalize()


func _perfil_jogador(categoria: String, jogador: Dictionary) -> void:
	var id: String = jogador["id"]
	var contrato: Dictionary = jogador.get("contrato", {})
	var corpo: VBoxContainer = _ficha.atualizar(categoria, jogador["apelido"],
		_alvo == "equipe" or not _detalhe.is_empty())
	var aba: String = _detalhe if not _detalhe.is_empty() else "perfil"
	match aba:
		"cancelar_contrato":
			_tela_cancelamento(corpo, jogador)
			return
		"renovar":
			_formulario_renovacao(corpo, jogador, contrato)
			return
	var posicao: String = str(jogador.get("posicao_principal", ""))
	var identificacao: String = "%s · %d anos" % [_nome_posicao_jogador(posicao, jogador), jogador["idade"]]
	if aba == "perfil":
		var dados: VBoxContainer = _apresentacao_pessoa(corpo, jogador, _cor_uniforme)
		dados.size_flags_vertical = SIZE_SHRINK_CENTER
		var nome: Label = _texto(dados, jogador.get("nome_real", jogador["apelido"]), Tema.CORPO)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_texto(dados, identificacao, 17, Tema.SUAVE)
	else:
		_texto(corpo, identificacao, 17, Tema.SUAVE)
	var abas: HBoxContainer = HBoxContainer.new()
	corpo.add_child(abas)
	_aba_jogador(abas, "Ficha", "perfil", id, aba)
	_aba_jogador(abas, "Campeões", "campeoes_jogador", id, aba)
	if not jogador.get("convivencia", {}).is_empty():
		_aba_jogador(abas, "Convivência", "convivencia_jogador", id, aba)
	if not contrato.is_empty():
		_aba_jogador(abas, "Contrato", "contrato_jogador", id, aba)
	match aba:
		"campeoes_jogador":
			_campeoes_jogador(corpo, jogador)
		"convivencia_jogador":
			_convivencia_jogador(corpo, jogador)
		"contrato_jogador":
			_linha(corpo, "Salário mensal", _reais(int(contrato["salario"])))
			_linha(corpo, "Fim do contrato", "Dia %d" % int(contrato["dia_fim"]))
			_linha(corpo, "Dias restantes", str(contrato["dias_restantes"]))
			if contrato.get("clausula_titular", false):
				_linha(corpo, "Titularidade", "Garantida")
			if _pode_renovar(contrato):
				_botao(corpo, "Renovar contrato", _navegar.bind("renovar", id), true)
			elif int(contrato.get("dias_para_poder_renovar", 0)) > 0:
				_linha(corpo, "Renovação disponível em", "%d dias" % int(contrato["dias_para_poder_renovar"]))
			_botao_cancelar_contrato(corpo, id, aba)
		_:
			if not contrato.is_empty():
				_botao_cancelar_contrato(corpo, id, aba)
			_texto(corpo, "Estado do jogador", 19)
			var estado: Dictionary = {}
			if jogador.has("ego"):
				estado["Ego"] = jogador["ego"]
			else:
				_linha(corpo, "Ego", "Não revelado")
			for chave: String in ESTADOS:
				estado[ESTADOS[chave]] = jogador[chave]
			_barras(corpo, estado)
			_atributos_jogador(corpo, jogador)


func _convivencia_jogador(corpo: VBoxContainer, jogador: Dictionary) -> void:
	var estado: Dictionary = jogador["convivencia"]
	var id: String = jogador["id"]
	var capitulo: VBoxContainer = _cartao_sede(corpo, "No elenco")
	if estado["capitao"]:
		Tema.selo(capitulo, "Capitão")
	if estado["indisposto"]:
		Tema.selo(capitulo, "Indisposto")
		var ate: String = str(Calendario.data(estado["indisposto_ate"])["texto"])
		_texto(capitulo, "%s · Até %s" % [estado["motivo"], ate], Tema.LEGENDA, Tema.SUAVE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if estado["pede_para_sair"]:
		_texto(capitulo, "Pediu para sair da equipe.", Tema.LEGENDA, Tema.ALERTA)
	if estado["pede_vaga"]:
		_texto(capitulo, "Pediu uma vaga entre os titulares.", Tema.LEGENDA, Tema.VERDE)
	if estado["recusa_treinar"]:
		_texto(capitulo, "Está se recusando a treinar.", Tema.LEGENDA, Tema.ALERTA)
	var promessa: int = estado["promessa_ate"]
	if promessa > 0:
		_texto(capitulo, "Tempo de jogo prometido até %s" % Calendario.data(promessa)["texto"], Tema.LEGENDA, Tema.VERDE).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var rotulo_capitao: String = "Retirar da capitania" if estado["capitao"] else "Nomear capitão"
	_botao(capitulo, rotulo_capitao, _pedir_capitao.bind(jogador))
	var conversa: VBoxContainer = _cartao_sede(corpo, "Conversa individual")
	var espera: int = estado["pode_conversar_em"]
	if espera > 0:
		var prazo: String = "amanhã" if espera == 1 else "em %d dias" % espera
		_texto(conversa, "Próxima conversa %s." % prazo, Tema.LEGENDA, Tema.SUAVE)
	var acoes: HBoxContainer = HBoxContainer.new()
	conversa.add_child(acoes)
	var opcoes: Dictionary = {"elogiar": "Elogiar", "cobrar": "Cobrar"}
	if not jogador["titular"] and promessa == 0:
		opcoes["prometer"] = "Prometer tempo de jogo"
	for tipo: String in opcoes:
		var botao: Button = _botao(acoes, opcoes[tipo], _conversar.bind(id, tipo))
		botao.size_flags_horizontal = SIZE_EXPAND_FILL
		botao.add_theme_font_size_override("font_size", Tema.LEGENDA)
		botao.disabled = espera > 0
	var premio: VBoxContainer = _cartao_sede(corpo, "Prêmio por desempenho")
	if estado["premio_disponivel"]:
		var pagamento: HBoxContainer = HBoxContainer.new()
		premio.add_child(pagamento)
		var valor: SpinBox = SpinBox.new()
		valor.name = "ValorPremio"
		valor.prefix = "R$"
		valor.allow_greater = true
		valor.rounded = true
		valor.accessibility_name = "Valor do prêmio em reais"
		valor.size_flags_horizontal = SIZE_EXPAND_FILL
		pagamento.add_child(valor)
		_botao(pagamento, "Dar prêmio", func() -> void: _pedir_premio(jogador, int(valor.value)))
	else:
		_texto(premio, "O jogador já recebeu um prêmio neste mês.", Tema.LEGENDA, Tema.SUAVE)


func _cartao_sede(corpo: VBoxContainer, titulo: String) -> VBoxContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.SUPERFICIE, Tema.BORDA, 10))
	corpo.add_child(painel)
	var secao: VBoxContainer = VBoxContainer.new()
	secao.add_theme_constant_override("separation", 6)
	painel.add_child(secao)
	_texto(secao, titulo, Tema.CORPO, Tema.VERDE)
	return secao


func _conversar(id: String, tipo: String) -> void:
	var resultado: Dictionary = Jogo.conversar(id, tipo)
	var retorno: Dictionary = {"elogiar": "Elogio registrado.", "cobrar": "Cobrança registrada.", "prometer": "Promessa registrada."}
	_retorno_convivencia(resultado, retorno[tipo])


func _pedir_capitao(jogador: Dictionary) -> void:
	var tirando: bool = jogador["convivencia"]["capitao"]
	var nome: String = jogador["apelido"]
	var mensagem: String = "Retirar %s da capitania?" % nome if tirando else "Nomear %s como capitão?" % nome
	var id: String = "" if tirando else jogador["id"]
	_confirmar_compromisso("Capitania", mensagem, "Confirmar", func() -> void:
		_retorno_convivencia(Jogo.definir_capitao(id), "Capitania atualizada."))


func _pedir_premio(jogador: Dictionary, valor: int) -> void:
	var id: String = jogador["id"]
	var mensagem: String = "Pagar %s de prêmio a %s?" % [_reais(valor), jogador["apelido"]]
	_confirmar_compromisso("Prêmio por desempenho", mensagem, "Pagar prêmio", func() -> void:
		_retorno_convivencia(Jogo.dar_premio(id, valor), "Prêmio pago."))


func _pedir_confraternizacao() -> void:
	var evento: Dictionary = Jogo.agenda()["confraternizacao"]
	if not evento["disponivel"] or not evento["dinheiro_suficiente"]:
		return
	var mensagem: String = "Reunir a equipe por %s? O valor sai do caixa do clube." % _reais(evento["custo"])
	_confirmar_compromisso("Confraternização", mensagem,
		"Confirmar", func() -> void:
			_retorno_convivencia(Jogo.confraternizar(), "Confraternização realizada."))


func _retorno_convivencia(resultado: Dictionary, sucesso: String) -> void:
	if not resultado.get("ok", false):
		_erro(resultado)
		return
	AudioUI.tocar(get_tree(), "confirmar")
	_montar_ficha()
	_ficha.seta.grab_focus()
	_mostrar_aviso(sucesso)


func _campeoes_jogador(corpo: VBoxContainer, jogador: Dictionary) -> void:
	_texto(corpo, "Domínio", 19)
	var dominio: Array = jogador.get("dominio_campeoes", [])
	for campeao: Dictionary in dominio:
		_linha(corpo, _nome_campeao(str(campeao["id"])), str(campeao["nivel_nome"]))
	if dominio.is_empty():
		_texto(corpo, "Nenhum campeão conhecido.", 17, Tema.SUAVE)
	_texto(corpo, "Campeões mais jogados", 19)
	var historico: Dictionary = jogador.get("historico_campeoes", {})
	if not bool(historico.get("disponivel", false)):
		_texto(corpo, "Histórico indisponível.", 17, Tema.SUAVE)
		return
	var mais_jogados: Array = historico.get("mais_jogados", [])
	for campeao: Dictionary in mais_jogados:
		var n: int = int(campeao["partidas"])
		_linha(corpo, _nome_campeao(str(campeao["id"])), "%d %s" % [n, "partida" if n == 1 else "partidas"])
	if mais_jogados.is_empty():
		_texto(corpo, "Nenhuma partida.", 17, Tema.SUAVE)


func _nome_campeao(id: String) -> String:
	return str(Jogo.detalhe_campeao(id).get("nome", id))


func _aba_jogador(pai: Container, rotulo: String, destino: String, id: String, atual: String) -> void:
	var selecionada: bool = destino == atual
	var acao: Button = _botao(pai, rotulo, _navegar.bind(destino, id))
	acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acao.add_theme_font_size_override("font_size", 14)
	acao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var fonte: Font = acao.get_theme_font("font")
	acao.custom_minimum_size.x = ceilf(fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 18.0
	acao.add_theme_stylebox_override("normal", Tema.caixa(
		Color("#284437") if selecionada else FUNDO, Tema.VERDE if selecionada else Tema.BORDA, 6))


func _botao_cancelar_contrato(pai: Container, id: String, aba: String) -> void:
	var botao: Button = _botao(pai, "Cancelar contrato", _pedir_cancelamento.bind(id, aba))
	botao.theme_type_variation = "AcaoPerigosa"


func _pedir_cancelamento(id: String, aba: String) -> void:
	_retorno_cancelamento = aba
	_navegar("cancelar_contrato", id)


func _tela_cancelamento(corpo: VBoxContainer, jogador: Dictionary) -> void:
	var id: String = jogador["id"]
	var custo: int = Jogo.custo_rescisao(id)
	_texto(corpo, "Cancelar contrato", 22)
	if custo >= 0:
		_linha(corpo, "Multa rescisória", _reais(custo))
		var posicao: String = str(jogador.get("posicao_titular", ""))
		if POSICOES.has(posicao):
			_texto(corpo, "%s ficará sem titular." % POSICOES[posicao], 17, AMBAR)
		var botao: Button = _botao(corpo, "Confirmar cancelamento", _cancelar_contrato.bind(id, custo))
		botao.theme_type_variation = "AcaoPerigosa"
	_botao(corpo, "Manter contrato", _voltar)


func _cancelar_contrato(id: String, custo_apresentado: int) -> void:
	if Jogo.custo_rescisao(id) != custo_apresentado:
		_navegar("cancelar_contrato", id)
		return
	var resultado: Dictionary = Jogo.dispensar_jogador(id)
	if not resultado["ok"]:
		_erro(resultado)
		return
	_navegar("")
	_mostrar_aviso("Contrato cancelado.")


func _pode_renovar(contrato: Dictionary) -> bool:
	return bool(contrato.get("pode_renovar", false))


func _formulario_renovacao(corpo: VBoxContainer, jogador: Dictionary, contrato: Dictionary) -> void:
	_texto(corpo, "Renovar contrato", 22)
	if not _pode_renovar(contrato):
		return
	var salario: SpinBox = _salario(corpo, int(contrato["salario"]))
	_texto(corpo, "Duração", 17, Tema.SUAVE)
	var duracao: OptionButton = _duracoes(corpo)
	var exige: bool = bool(jogador.get("exige_titularidade", false))
	var titular: bool = exige or bool(contrato.get("clausula_titular", false))
	if titular:
		_linha(corpo, "Titularidade", "Exigida" if exige else "Garantida")
	_botao(corpo, "Revisar proposta", func() -> void:
		_revisar_renovacao(jogador["id"], int(salario.value), duracao.get_selected_id(), titular), true)


func _revisar_renovacao(id: String, salario: int, meses: int, titular: bool) -> void:
	if is_instance_valid(_confirmacao) or _saindo:
		return
	var dialogo: ConfirmationDialog = ConfirmationDialog.new()
	_confirmacao = dialogo
	dialogo.title = "Renovar contrato"
	dialogo.dialog_text = "%s por mês · %d meses" % [_reais(salario), meses]
	if titular:
		dialogo.dialog_text += "\nTitularidade garantida"
	dialogo.exclusive = true
	dialogo.get_ok_button().text = "Enviar proposta"
	dialogo.get_cancel_button().text = "Voltar"
	dialogo.canceled.connect(_fechar_confirmacao)
	dialogo.confirmed.connect(func() -> void:
		_fechar_confirmacao()
		var resultado: Dictionary = Jogo.renovar_contrato(id,
			{"salario": salario, "duracao_meses": meses, "clausula_titular": titular})
		if not resultado["ok"]:
			_erro(resultado)
			return
		if resultado["aceita"]:
			_navegar("contrato_jogador", id)
		_mostrar_aviso(str(resultado["mensagem"])))
	add_child(dialogo)
	dialogo.popup_centered()
	dialogo.get_cancel_button().grab_focus()


func _tecnico() -> void:
	var atual: Dictionary = Jogo.tecnico_atual()
	if not atual.is_empty():
		if _detalhe == "treino_tecnico" and not atual["treinando"] and atual["ferias"].is_empty():
			_curso_tecnico(_ficha.atualizar("Mesa de reunião", "Curso da comissão", true))
		else:
			_ficha_tecnico(_mesa_corpo(atual["nome"]), atual, _cor_uniforme)
		return
	var candidatos: Array[Dictionary] = Jogo.listar_candidatos_tecnico()
	if _detalhe == "candidato":
		for candidato: Dictionary in candidatos:
			if candidato["id"] == _id_pessoa:
				var corpo: VBoxContainer = _ficha.atualizar("Mesa de reunião", candidato["nome"], true)
				_ficha_tecnico(corpo, candidato)
				var duracao: OptionButton = _duracoes(corpo)
				_botao(corpo, "Confirmar contratação", _contratar_tecnico.bind(candidato["id"], duracao), true)
				return
		_detalhe = ""
	if not candidatos.is_empty():
		var lista: VBoxContainer = _mesa_corpo("Candidatos a técnico")
		for candidato: Dictionary in candidatos:
			_botao(lista, "%s  ·  %s/mês" % [candidato["nome"], _reais(int(candidato["salario_pedido"]))], _navegar.bind("candidato", candidato["id"]))
		return
	var anuncio: Dictionary = Jogo.estado_anuncio()
	if not anuncio.is_empty():
		_linha(_mesa_corpo("Anúncio em andamento"), "Chegada dos candidatos", "Em %d dias" % anuncio["dias_restantes"])
		return
	if _detalhe == "anuncio":
		_formulario_anuncio(_ficha.atualizar("Mesa de reunião", "Anúncio de vaga", true))
		return
	_botao(_mesa_corpo("Vaga de técnico"), "Publicar anúncio", _navegar.bind("anuncio"))


func _mesa_corpo(titulo: String) -> VBoxContainer:
	var corpo: VBoxContainer = _ficha.atualizar("Mesa de reunião", titulo, false)
	if Jogo.proximo_compromisso().get("hoje", false):
		_botao(corpo, "Jogo de hoje", _abrir.bind("calendario"), true)
	else:
		_botao(corpo, "Draft de treino", _abrir_draft, true)
	return corpo


func _abrir_draft(oficial: bool = false, primeira_escolha: bool = true) -> void:
	if _saindo or _fim:
		return
	var compromisso: Dictionary = Jogo.proximo_compromisso()
	if oficial != bool(compromisso.get("hoje", false)):
		_abrir("calendario")
		return
	if not _pode_retomar_draft(oficial):
		var resultado: Dictionary = Jogo.iniciar_draft({"primeira_escolha": primeira_escolha})
		if not bool(resultado.get("ok", false)):
			_erro(resultado)
			return
	_saindo = true
	get_tree().change_scene_to_file.call_deferred(DRAFT)


func _pode_retomar_draft(oficial: bool) -> bool:
	var draft: Dictionary = Jogo.estado_draft()
	if draft.is_empty() or bool(draft.get("oficial", false)) != oficial:
		return false
	var lado: String = str(draft["lado_jogador"])
	var jogadores: Dictionary = draft["times"][lado]["jogadores"]
	for posicao: String in POSICOES:
		if jogadores[posicao]["id"] != _titulares.get(posicao, ""):
			return false
	return true


func _ficha_tecnico(corpo: VBoxContainer, pessoa: Dictionary, uniforme: Color = Color.TRANSPARENT) -> void:
	var atributos: Dictionary = pessoa["atributos"]
	var dados: VBoxContainer = _apresentacao_pessoa(corpo, pessoa, uniforme)
	dados.size_flags_vertical = SIZE_SHRINK_CENTER
	var contrato: Dictionary = pessoa.get("contrato", {})
	_texto(dados, "%d anos" % pessoa["idade"], Tema.CORPO, Tema.SUAVE)
	_texto(dados, "%s por mês" % _reais(int(contrato.get("salario", pessoa["salario_pedido"]))), Tema.LEGENDA, Tema.SUAVE)
	var indicadores: Dictionary = {"Nível": pessoa["nivel_geral"], "Macro": atributos["macro"],
		"Conhecimento": atributos["conhecimento"], "Olheiro": atributos["olheiro"]}
	if not pessoa.has("rendimento"):
		indicadores["Cansaço"] = pessoa["cansaco"]
		_barras(corpo, indicadores, 1)
		return
	var quadro: BoxContainer = Negocio.cartao(corpo, "Disponibilidade", Tema.AZUL_FORTE)
	var cansaco: float = float(pessoa["cansaco"])
	_linha(quadro, "Cansaço", "%d/100" % roundi(cansaco))
	var barra: Negocio.BarraCansaco = Negocio.BarraCansaco.new()
	barra.cansaco = cansaco
	barra.tooltip_text = "Acima de 60, o rendimento começa a cair."
	quadro.add_child(barra)
	V.texto_longo(quadro, "Acima de 60, o rendimento começa a cair.", Tema.LEGENDA)
	var ferias: String = Negocio.ferias(pessoa)
	var rendimento: int = int(pessoa["rendimento"])
	var cursando: bool = bool(pessoa["treinando"])
	V.rotulo(quadro, "Rendimento %d%%" % rendimento, 21, Negocio.AMBAR if rendimento < 100 else Tema.VERDE)
	if not ferias.is_empty():
		V.texto_longo(quadro, ferias, Tema.CORPO, Negocio.AMBAR)
		V.texto_longo(quadro, "O salário segue normal. O clube fica sem apoio no draft, no olheiro e no treino.", Tema.LEGENDA)
	elif rendimento < 100:
		V.texto_longo(quadro, "Com cansaço, a comissão ajuda menos no draft, no olheiro e no treino.", Tema.LEGENDA)
	if cursando:
		V.rotulo(quadro, "Em curso", Tema.LEGENDA, Negocio.AMBAR)
	var dias: int = int(pessoa["dias_de_ferias"])
	var descanso: Button = _botao(quadro, "Mandar de férias (%d dias)" % dias, _pedir_ferias.bind(pessoa), true)
	descanso.disabled = not ferias.is_empty() or cursando or cansaco < 1.0
	if cansaco < 1.0:
		descanso.tooltip_text = "Ainda não precisa de descanso."
	var treino: Button = _botao(quadro, "Treinar técnico", _navegar.bind("treino_tecnico"))
	treino.disabled = not ferias.is_empty() or cursando
	_barras(corpo, indicadores, 1)


func _pedir_ferias(pessoa: Dictionary) -> void:
	var volta: int = int(Jogo.resumo_carreira()["dia"]) + int(pessoa["dias_de_ferias"])
	_confirmar_compromisso("Férias da comissão técnica",
		"Retorno em %s. O salário continua sendo pago. Até lá o clube fica sem apoio no draft, no olheiro e no treino." % V.dia(volta),
		"Confirmar férias", func() -> void:
			var resultado: Dictionary = Jogo.tirar_ferias_tecnico()
			_mostrar_aviso("Férias registradas." if resultado["ok"] else Negocio.erro(resultado))
			_atualizar_negocios())


func _curso_tecnico(corpo: VBoxContainer) -> void:
	var atributos: OptionButton = OptionButton.new()
	var nomes: Dictionary = {"macro": "Macro", "conhecimento": "Conhecimento", "olheiro": "Olheiro"}
	for id: String in nomes:
		atributos.add_item(nomes[id])
		atributos.set_item_metadata(atributos.item_count - 1, id)
	atributos.accessibility_name = "Atributo do curso"
	corpo.add_child(atributos)
	V.texto_longo(corpo, "Durante o curso, o clube treina sem o apoio da comissão.", Tema.LEGENDA)
	var cursos: Dictionary = SistemaTreino.regras().get("tecnico_treino", {}).get("opcoes", {})
	for prazo: String in cursos:
		var dias: int = int(prazo)
		var preco: String = V.moeda(int(cursos[prazo]["custo"]))
		_botao(corpo, "%d dias · %s" % [dias, preco], func() -> void:
			var atributo: String = str(atributos.get_item_metadata(atributos.selected))
			_confirmar_compromisso("Treinar %s" % nomes[atributo], "%d dias de curso por %s." % [dias, preco],
				"Confirmar curso", func() -> void:
					var resultado: Dictionary = Jogo.treinar_tecnico(atributo, dias)
					if resultado["ok"]:
						_navegar("")
					_mostrar_aviso("Curso iniciado." if resultado["ok"] else Negocio.erro(resultado))))


func _apresentacao_pessoa(corpo: VBoxContainer, pessoa: Dictionary, uniforme: Color = Color.TRANSPARENT) -> VBoxContainer:
	if not pessoa.get("aparencia") is Dictionary:
		return corpo
	var apresentacao: HBoxContainer = HBoxContainer.new()
	apresentacao.add_theme_constant_override("separation", 12)
	corpo.add_child(apresentacao)
	var retrato: RetratoPessoa = RetratoPessoa.new()
	retrato.name = "RetratoPessoa"
	retrato.size_flags_vertical = SIZE_SHRINK_CENTER
	apresentacao.add_child(retrato)
	retrato.configurar(pessoa["aparencia"], 102, uniforme)
	var dados: VBoxContainer = VBoxContainer.new()
	dados.size_flags_horizontal = SIZE_EXPAND_FILL
	apresentacao.add_child(dados)
	return dados


func _contratar_tecnico(id: String, duracao: OptionButton) -> void:
	var resultado: Dictionary = Jogo.contratar_tecnico(id, duracao.get_selected_id())
	if bool(resultado.get("ok", false)):
		_navegar("")
	else:
		_erro(resultado)


func _formulario_anuncio(corpo: VBoxContainer) -> void:
	var anuncios: Array[Dictionary] = Jogo.listar_anuncios()
	var tamanhos: OptionButton = OptionButton.new()
	for anuncio: Dictionary in anuncios:
		tamanhos.add_item("%s · %s" % [anuncio["nome"], _reais(int(anuncio["custo"]))])
	corpo.add_child(tamanhos)
	var oferta: SpinBox = _salario(corpo, 4000)
	var espera: Label = _texto(corpo, "", 18, Tema.SUAVE)
	var atualizar_espera: Callable = func(_valor: float = 0.0) -> void:
		var id: String = anuncios[tamanhos.selected]["id"]
		espera.text = "Espera prevista · %d dias" % Jogo.prever_espera_anuncio(id, int(oferta.value))
	tamanhos.item_selected.connect(atualizar_espera)
	oferta.value_changed.connect(atualizar_espera)
	atualizar_espera.call()
	_botao(corpo, "Publicar", func() -> void:
		var id: String = anuncios[tamanhos.selected]["id"]
		var resultado: Dictionary = Jogo.publicar_anuncio(id, int(oferta.value))
		if bool(resultado.get("ok", false)):
			_navegar("")
		else:
			_erro(resultado), true)


func _financas() -> void:
	var resumo: Dictionary = Jogo.resumo_financeiro()
	var patrocinador: Dictionary = Jogo.patrocinio().get("atual", {})
	var verba: int = int(resumo["verba_mensal"])
	var renda: int = verba + int(patrocinador.get("mensal", 0))
	var gastos: int = int(resumo["gastos_previstos"])
	var rotulos: Dictionary = {"dinheiro": "Dinheiro", "renda": "Renda mensal", "gastos": "Gastos"}
	var valores: Dictionary = {"dinheiro": resumo["dinheiro"], "renda": renda, "gastos": gastos}
	if _detalhe.is_empty():
		var inicio: VBoxContainer = _ficha.atualizar("Mesa da gestão", "Livro de contas", false)
		for id: String in rotulos:
			var botao: Button = _botao(inicio, "%s   ·   %s" % [rotulos[id], _reais(int(valores[id]))], _navegar.bind(id))
			botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if id == "gastos":
				botao.add_theme_color_override("font_color", VERMELHO)
		_linha(inicio, "Dia de pagamento", _pagamento(resumo))
		_botao(inicio, "Patrocínio", _abrir_vida.bind("patrocinio"), true)
		return
	var corpo: VBoxContainer = _ficha.atualizar("Livro de contas", rotulos[_detalhe], true)
	_texto(corpo, _reais(int(valores[_detalhe])), 31, VERMELHO if _detalhe == "gastos" else Tema.VERDE)
	if _detalhe == "renda":
		_linha(corpo, "Liga", _reais(verba))
		if not patrocinador.is_empty():
			_linha(corpo, "Patrocínio", _reais(int(patrocinador["mensal"])))
	elif _detalhe == "gastos":
		for jogador: Dictionary in Jogo.listar_elenco():
			var contrato: Dictionary = jogador["contrato"]
			_linha(corpo, jogador["apelido"], _reais(int(contrato.get("salario", 0))))
		var tecnico: Dictionary = Jogo.tecnico_atual()
		if not tecnico.is_empty():
			var contrato: Dictionary = tecnico["contrato"]
			_linha(corpo, tecnico["nome"], _reais(int(contrato.get("salario", 0))))
		for extra: String in ["parcela_emprestimo", "salarios_atrasados", "divida_atrasada"]:
			var valor: int = int(resumo.get(extra, 0))
			if valor > 0:
				_linha(corpo, {"parcela_emprestimo": "Parcela do empréstimo", "salarios_atrasados": "Salários em atraso", "divida_atrasada": "Parcelas em atraso"}[extra], _reais(valor))
	if _detalhe != "dinheiro":
		_linha(corpo, "Dia de pagamento", _pagamento(resumo))
	var titulos: Dictionary = {"dinheiro": "Lançamentos recentes", "renda": "Recebimentos recentes", "gastos": "Pagamentos recentes"}
	_texto(corpo, str(titulos[_detalhe]), 19)
	var tem_registro: bool = false
	for registro: Dictionary in Jogo.listar_lancamentos():
		var valor: int = registro["valor"]
		if (_detalhe == "renda" and (registro["categoria"] not in ["verba", "patrocinio", "eventos"] or valor < 0)) or (_detalhe == "gastos" and valor >= 0):
			continue
		tem_registro = true
		var categoria: String = str(registro["categoria"])
		if categoria in ["patrocinio", "eventos"]:
			var grupo: BoxContainer = V.linha(corpo, 6)
			V.imagem(grupo, ICONES["financas" if categoria == "patrocinio" else "calendario"], Vector2(18, 18))
			var etiqueta: Label = V.rotulo(grupo, "Patrocínio" if categoria == "patrocinio" else "Eventos", Tema.LEGENDA, Tema.AZUL)
			etiqueta.tooltip_text = str(registro["descricao"])
		_linha(corpo, "%s · %s" % [registro["descricao"], registro["data_texto"]], _reais(valor))
	if not tem_registro:
		_texto(corpo, "Nenhum lançamento.", 17, Tema.SUAVE)


func _pagamento(resumo: Dictionary) -> String:
	var dias: int = int(resumo["dias_ate_pagamento"])
	return "Dia 1 · amanhã" if dias == 1 else "Dia 1 · em %d dias" % dias


func _encerrar(_dados: Dictionary) -> void:
	_fim = true
	var corpo: VBoxContainer = _ficha.atualizar(_nome.text, "Fim da carreira", false)
	_texto(corpo, "A organização entrou em falência.", 20, Tema.SUAVE)
	_botao(corpo, "Voltar ao menu", _ir_menu, true)
	_ficha.abrir(_dinheiro, false)
	_ficha.ajustar_altura.call_deferred()
	_ficha.seta.grab_focus()


func _salvar() -> void:
	var resultado: Dictionary = Jogo.salvar()
	if bool(resultado.get("ok", false)):
		AudioUI.tocar(get_tree(), "confirmar")
		_mostrar_aviso("Carreira salva.")
	else:
		_erro(resultado)


func _pedir_saida() -> void:
	if is_instance_valid(_confirmacao) or _saindo:
		return
	var dialogo: ConfirmationDialog = ConfirmationDialog.new()
	_confirmacao = dialogo
	dialogo.title = "Voltar ao menu"
	dialogo.dialog_text = "O progresso desde o último save será perdido."
	dialogo.get_ok_button().text = "Sair sem salvar"
	dialogo.get_cancel_button().text = "Cancelar"
	dialogo.add_button("Salvar e sair", true, "salvar")
	dialogo.custom_action.connect(func(_acao: StringName) -> void:
		var resultado: Dictionary = Jogo.salvar()
		if bool(resultado.get("ok", false)):
			_ir_menu()
		else:
			_fechar_confirmacao()
			_erro(resultado))
	dialogo.confirmed.connect(_ir_menu)
	dialogo.canceled.connect(_fechar_confirmacao)
	add_child(dialogo)
	dialogo.popup_centered()
	dialogo.get_cancel_button().grab_focus()


func _fechar_confirmacao() -> void:
	if is_instance_valid(_confirmacao):
		_confirmacao.hide()
		_confirmacao.queue_free()
		_confirmacao = null


func _ir_menu() -> void:
	if _saindo:
		return
	_saindo = true
	Jogo.encerrar_draft()
	get_tree().change_scene_to_file.call_deferred(MENU)


func _erro(resultado: Dictionary) -> void:
	AudioUI.tocar(get_tree(), "erro")
	var mensagens: PackedStringArray = []
	var erros: Dictionary = resultado.get("erros", {})
	for mensagem: Variant in erros.values():
		mensagens.append(str(mensagem))
	if not mensagens.is_empty():
		_mostrar_aviso("\n".join(mensagens))


func _salario(pai: VBoxContainer, valor: int) -> SpinBox:
	_texto(pai, "Salário mensal", 17, Tema.SUAVE)
	var salario: SpinBox = SpinBox.new()
	salario.max_value = 9999999
	salario.step = 1
	salario.prefix = "R$"
	salario.value = valor
	salario.get_line_edit().accessibility_name = "Salário mensal"
	pai.add_child(salario)
	return salario


func _duracoes(pai: VBoxContainer) -> OptionButton:
	var seletor: OptionButton = OptionButton.new()
	for meses: Variant in Jogo.opcoes_contrato()["duracoes_meses"]:
		seletor.add_item("%d meses" % int(meses), int(meses))
	pai.add_child(seletor)
	return seletor


func _barras(pai: VBoxContainer, valores: Dictionary, colunas: int = 2) -> void:
	var grade: GridContainer = GridContainer.new()
	grade.columns = colunas
	grade.add_theme_constant_override("h_separation", 13)
	grade.add_theme_constant_override("v_separation", 7)
	pai.add_child(grade)
	for rotulo: String in valores:
		var coluna: VBoxContainer = VBoxContainer.new()
		coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grade.add_child(coluna)
		var valor: int = clampi(int(valores[rotulo]), 0, 100)
		_linha(coluna, rotulo, "%d / 100" % valor, 15)
		var barra: ProgressBar = ProgressBar.new()
		barra.custom_minimum_size.y = 6
		barra.show_percentage = false
		barra.accessibility_name = rotulo
		var trilho: StyleBoxFlat = Tema.caixa(Color("#294036"), Color("#294036"), 0)
		trilho.set_border_width_all(0)
		var preenchimento: StyleBoxFlat = trilho.duplicate()
		preenchimento.bg_color = Tema.VERDE
		barra.add_theme_stylebox_override("background", trilho)
		barra.add_theme_stylebox_override("fill", preenchimento)
		coluna.add_child(barra)
		if _animar:
			create_tween().bind_node(barra).tween_property(barra, "value", valor, 0.25).set_trans(Tween.TRANS_QUAD)
		else:
			barra.value = valor


func _linha(pai: Container, rotulo: String, valor: String, tamanho: int = 17) -> void:
	var linha: HBoxContainer = HBoxContainer.new()
	linha.add_theme_constant_override("separation", 7)
	pai.add_child(linha)
	var campo: Label = _texto(linha, rotulo, tamanho, Tema.SUAVE)
	campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto(linha, valor, tamanho)


func _botao(pai: Control, texto: String, acao: Callable, principal: bool = false) -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 42
	if is_instance_valid(_ficha) and pai is VBoxContainer and _ficha.is_ancestor_of(pai):
		botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if principal:
		botao.theme_type_variation = "AcaoPrincipal"
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _texto(pai: Control, texto: String, tamanho: int = 19, cor: Color = Tema.TEXTO) -> Label:
	var rotulo: Label = Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", tamanho)
	rotulo.add_theme_color_override("font_color", cor)
	pai.add_child(rotulo)
	return rotulo


static func _reais(valor: int) -> String:
	var digitos: String = str(absi(valor))
	var agrupado: String = ""
	for i: int in range(digitos.length()):
		if i > 0 and (digitos.length() - i) % 3 == 0:
			agrupado += "."
		agrupado += digitos[i]
	return ("−" if valor < 0 else "") + "R$ " + agrupado
