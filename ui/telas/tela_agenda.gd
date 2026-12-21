extends Control
## Agenda semanal da sede. Os turnos ficam em rascunho até a confirmação.

signal voltar

const Negocio = preload("res://ui/componentes/negocio_clube.gd")
const V = preload("res://ui/componentes/estilo_liga.gd")
const Estilo = preload("res://ui/temas/estilo.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const AudioUI = preload("res://ui/componentes/audio_interface.gd")
const DIAS: Array[String] = ["Segunda", "Terça", "Quarta", "Quinta", "Sexta", "Sábado", "Domingo"]
const MODELOS: Dictionary = {"vazia": "Semana vazia", "leve": "Leve", "equilibrado": "Equilibrado",
	"intenso": "Intenso", "do_tecnico": "Do técnico"}

var _dados: Dictionary
var _jogador: Dictionary
var _id: String
var _rascunho: Array
var _corpo: VBoxContainer
var _mensagem: Label
var _voltar: Button
var _seletor: OptionButton
var _salvar: Button
var _descartar: Button
var _modelo: OptionButton
var _aplicar_modelo: Button
var _restaurar: Button
var _copiar: Button
var _salvar_x1: Button
var _previsao: VBoxContainer
var _turnos: Array[OptionButton]
var _bootcamp: BoxContainer
var _dias_da_grade: Dictionary


func _ready() -> void:
	theme = Estilo.criar()
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Estilo.FUNDO
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margem: MarginContainer = MarginContainer.new()
	add_child(margem)
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lado: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 24)
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margem.add_child(rolagem)
	var centro: CenterContainer = CenterContainer.new()
	centro.size_flags_horizontal = SIZE_EXPAND_FILL
	rolagem.add_child(centro)
	_corpo = _coluna(centro, 16)
	var dimensionar: Callable = func() -> void:
		_corpo.custom_minimum_size.x = minf(1480.0, maxf(0.0, rolagem.size.x - 16.0))
	rolagem.resized.connect(dimensionar)
	dimensionar.call()
	_atualizar()
	Eventos.bootcamp_iniciado.connect(func(_ate: int) -> void: _atualizar_bootcamp.call_deferred())
	Eventos.bootcamp_encerrado.connect(func(_janela: String) -> void: _atualizar_bootcamp.call_deferred())
	Eventos.dia_avancou.connect(func(_dia: Dictionary) -> void: _atualizar_bootcamp.call_deferred())
	Movimento.entrada(margem, Movimento.TELA)


func _atualizar(aviso: String = "") -> void:
	_dados = Jogo.agenda()
	var jogadores: Array = _dados.get("jogadores", [])
	_jogador = {}
	for jogador: Dictionary in jogadores:
		if jogador["id"] == _id:
			_jogador = jogador
			break
	if _jogador.is_empty() and not jogadores.is_empty():
		_jogador = jogadores.front()
	_id = _jogador.get("id", "")
	_rascunho = _jogador.get("turnos", []).duplicate()
	_turnos.clear()
	_dias_da_grade.clear()
	for antigo: Node in _corpo.get_children():
		_corpo.remove_child(antigo)
		antigo.queue_free()
	var cabecalho: HBoxContainer = _linha(_corpo, 14)
	var identificacao: VBoxContainer = _coluna(cabecalho, 3)
	identificacao.size_flags_horizontal = SIZE_EXPAND_FILL
	_rotulo(identificacao, "Agenda semanal", "TituloTela")
	var hoje: int = int(Jogo.resumo_carreira().get("dia", 1))
	var inicio: int = hoje - int(_dados.get("dia_da_semana", 0))
	var semana_de: Label = _rotulo(identificacao, "Semana de %s" % Calendario.data(inicio)["texto"], "Legenda")
	semana_de.add_theme_color_override("font_color", Estilo.VERDE)
	_voltar = _botao(cabecalho, "Voltar à sede", _fechar)
	_voltar.size_flags_vertical = SIZE_SHRINK_CENTER
	_mensagem = _rotulo(_corpo, aviso, "Legenda")
	_mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mensagem.visible = not aviso.is_empty()
	_bootcamp = V.linha(_corpo, 0, true)
	_atualizar_bootcamp()
	if jogadores.is_empty():
		var vazio: VBoxContainer = _painel(_corpo)
		_rotulo(vazio, "Elenco vazio", "TituloPainel")
		_rotulo(vazio, "Contrate jogadores para montar a semana de treino.", "Legenda")
		return
	if jogadores.all(func(jogador: Dictionary) -> bool: return jogador["turnos"].all(
			func(atividade: String) -> bool: return atividade.is_empty())):
		var alerta: PanelContainer = PanelContainer.new()
		alerta.add_theme_stylebox_override("panel", Estilo.aviso())
		_corpo.add_child(alerta)
		_rotulo(alerta, "Agenda vazia. Os jogadores descansam enquanto não houver treino marcado.", "Legenda")
	var semana: VBoxContainer = _painel(_corpo)
	var controles: HBoxContainer = _linha(semana, 10)
	_rotulo(controles, "Jogador", "Legenda")
	_seletor = _opcoes(controles, "JogadorAgenda")
	for jogador: Dictionary in jogadores:
		_item(_seletor, jogador["apelido"], jogador["id"], _id)
	_seletor.item_selected.connect(func(indice: int) -> void:
		_id = str(_seletor.get_item_metadata(indice))
		_atualizar()
		_seletor.grab_focus.call_deferred())
	_rotulo(controles, "Modelo da equipe", "Legenda")
	_modelo = _opcoes(controles, "ModeloAgenda")
	for modelo: String in MODELOS:
		if modelo == "do_tecnico" and not _dados.get("tecnico_monta", false):
			continue
		_item(_modelo, MODELOS[modelo], modelo, _dados["modelo"])
	if _dados["modelo"] == "personalizado":
		_item(_modelo, "Personalizado", "personalizado", "personalizado")
		_modelo.set_item_disabled(_modelo.selected, true)
	_aplicar_modelo = _botao(controles, "Aplicar modelo", _mudar_modelo)
	_modelo.item_selected.connect(func(_indice: int) -> void: _atualizar_acoes())
	_rotulo(controles, "", "Legenda").size_flags_horizontal = SIZE_EXPAND_FILL
	_copiar = _botao(controles, "Copiar para…", _abrir_copia)
	_montar_grade(semana, hoje, inicio)
	_destacar_bootcamp(Jogo.bootcamp().get("ativo", {}))
	var acoes: HBoxContainer = _linha(semana, 10)
	var modo: Label = _rotulo(acoes, "Agenda individual" if _jogador["proprios"] else "Usa o modelo da equipe", "Legenda")
	modo.size_flags_horizontal = SIZE_EXPAND_FILL
	_restaurar = _botao(acoes, "Voltar ao modelo", _restaurar_modelo)
	_descartar = _botao(acoes, "Descartar", func() -> void: _atualizar())
	_salvar = _botao(acoes, "Salvar turnos", _salvar_turnos, true)
	var detalhes: HBoxContainer = _linha(_corpo, 12)
	_montar_x1(_painel(detalhes))
	var previsao: VBoxContainer = _painel(detalhes)
	_rotulo(previsao, "Previsão dos próximos 7 dias", "TituloPainel")
	_previsao = _coluna(previsao, 5)
	_atualizar_acoes()


func _montar_grade(semana: VBoxContainer, hoje: int, inicio: int) -> void:
	var grade: HBoxContainer = _linha(semana, 8)
	var atividades: Array = Jogo.atividades_treino()
	var jogos: Dictionary = _dias_de_jogo()
	for dia: int in range(DIAS.size()):
		var data: int = inicio + dia
		var cartao: PanelContainer = PanelContainer.new()
		cartao.size_flags_horizontal = SIZE_EXPAND_FILL
		var borda: Color = Estilo.VERDE if data == hoje else Estilo.BORDA
		if jogos.has(data):
			borda = Estilo.ALERTA
		var visual: StyleBoxFlat = Estilo.caixa(Estilo.ELEVADA, borda, 10)
		visual.border_width_top = 3 if data == hoje or jogos.has(data) else 1
		cartao.add_theme_stylebox_override("panel", visual)
		grade.add_child(cartao)
		var coluna: VBoxContainer = _coluna(cartao, 6)
		var titulo: Label = _rotulo(coluna, DIAS[dia], "TituloPainel")
		titulo.add_theme_font_size_override("font_size", 23)
		var data_dia: Dictionary = Calendario.data(data)
		var marcador: String = "%02d/%02d" % [data_dia["dia_do_mes"], data_dia["mes"]]
		if jogos.has(data):
			marcador += " · Jogo oficial"
		elif data == hoje:
			marcador += " · Hoje"
		var indicador: Label = _rotulo(coluna, marcador, "Legenda")
		_dias_da_grade[data] = {"painel": cartao, "rotulo": indicador, "texto": marcador, "borda": borda, "visual": visual}
		indicador.add_theme_color_override("font_color", Estilo.APAGADO if borda == Estilo.BORDA else borda)
		for periodo: int in range(2):
			var turno: int = dia * 2 + periodo
			_rotulo(coluna, "Manhã" if periodo == 0 else "Tarde", "Legenda")
			var escolha: OptionButton = _opcoes(coluna, "Turno%d" % turno)
			escolha.custom_minimum_size = Vector2(104, 42)
			escolha.fit_to_longest_item = false
			escolha.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_item(escolha, "Folga", "", _rascunho[turno])
			for atividade: Dictionary in atividades:
				_item(escolha, atividade["nome"], atividade["id"], _rascunho[turno])
			escolha.tooltip_text = escolha.text
			_turnos.append(escolha)
			escolha.item_selected.connect(_editar.bind(escolha, turno))


func _atualizar_bootcamp() -> void:
	if not is_instance_valid(_bootcamp):
		return
	for filho: Node in _bootcamp.get_children():
		_bootcamp.remove_child(filho)
		filho.queue_free()
	var resumo: Dictionary = Jogo.resumo_carreira()
	var janela: Dictionary = Jogo.bootcamp()
	Negocio.bootcamp(_bootcamp, janela, int(resumo.get("dia", 1)), int(resumo.get("dinheiro", 0)), _iniciar_bootcamp, true)
	_bootcamp.visible = not janela.is_empty()
	_destacar_bootcamp(janela.get("ativo", {}))


func _destacar_bootcamp(ativo: Dictionary) -> void:
	for dia: int in _dias_da_grade:
		var celula: Dictionary = _dias_da_grade[dia]
		var intensivo: bool = not ativo.is_empty() and dia >= int(ativo["inicio"]) and dia <= int(ativo["ate"])
		var visual: StyleBoxFlat = celula["visual"]
		visual.border_color = Estilo.AZUL if intensivo else celula["borda"]
		var rotulo: Label = celula["rotulo"]
		rotulo.text = str(celula["texto"]) + (" · Bootcamp" if intensivo else "")
		rotulo.add_theme_color_override("font_color", Estilo.AZUL if intensivo else (
			Estilo.APAGADO if celula["borda"] == Estilo.BORDA else celula["borda"]))


func _iniciar_bootcamp() -> void:
	var resultado: Dictionary = Jogo.iniciar_bootcamp()
	var ok: bool = bool(resultado["ok"])
	_mensagem.text = "Bootcamp iniciado. Vai até " + V.dia(int(resultado["ate"])) if ok else Negocio.erro(resultado)
	_mensagem.add_theme_color_override("font_color", Estilo.VERDE if ok else Estilo.PERIGO)
	_mensagem.show()
	_atualizar_bootcamp()


func _dias_de_jogo() -> Dictionary:
	var liga: Dictionary = Jogo.estado_liga()
	var dias: Dictionary = {}
	for jogo: Dictionary in liga.get("jogos", []) + liga.get("series", []):
		if jogo["a"].get("eh_jogador", false) or jogo["b"].get("eh_jogador", false):
			dias[int(jogo["dia"])] = true
	return dias


func _montar_x1(painel: VBoxContainer) -> void:
	_rotulo(painel, "Campeões do X1", "TituloPainel")
	var seletores: HBoxContainer = _linha(painel, 8)
	var campeoes: Array = Jogo.listar_campeoes()
	var principal: OptionButton = _campeoes(seletores, campeoes, "Principal", _jogador["x1_principal"])
	var secundario: OptionButton = _campeoes(seletores, campeoes, "Secundário", _jogador["x1_secundario"])
	_salvar_x1 = _botao(seletores, "Salvar X1", func() -> void:
		_status(Jogo.escolher_campeoes_x1(_id, _valor(principal), _valor(secundario)), "Campeões do X1 atualizados."))


func _campeoes(pai: Container, campeoes: Array, titulo: String, atual: String) -> OptionButton:
	var coluna: VBoxContainer = _coluna(pai, 3)
	coluna.size_flags_horizontal = SIZE_EXPAND_FILL
	_rotulo(coluna, titulo, "Legenda")
	var nome_no: String = "X1Principal" if titulo == "Principal" else "X1Secundario"
	var seletor: OptionButton = _opcoes(coluna, nome_no)
	_item(seletor, "Nenhum", "", atual)
	for campeao: Dictionary in campeoes:
		_item(seletor, campeao["nome"], campeao["id"], atual)
	return seletor


func _montar_previsao(modelo: Variant, por_jogador: Dictionary) -> void:
	for no: Node in _previsao.get_children():
		_previsao.remove_child(no)
		no.queue_free()
	var rascunho: bool = modelo != null or not por_jogador.is_empty()
	var resultado: Dictionary = Jogo.prever_agenda(modelo, por_jogador)
	if not resultado.get("ok", false):
		var erro: Label = _rotulo(_previsao, _mensagens_erro(resultado), "Legenda")
		erro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		erro.add_theme_color_override("font_color", Estilo.PERIGO)
		return
	for pessoa: Dictionary in resultado["previsao"]:
		if pessoa["id"] == _id:
			var risco: int = roundi(float(pessoa["risco_indisposicao"]) * 100.0)
			var origem: Label = _rotulo(_previsao, "Prévia do rascunho" if rascunho else "Agenda aplicada", "Legenda")
			origem.add_theme_color_override("font_color", Estilo.VERDE if rascunho else Estilo.APAGADO)
			var indicadores: HBoxContainer = _linha(_previsao, 8)
			_indicador(indicadores, "Energia", String.num(float(pessoa["energia"]), 1).replace(".", ","))
			_indicador(indicadores, "Risco de indisposição", "%d%%" % risco)
			_indicador(indicadores, "Turnos de treino", str(pessoa["turnos_de_treino"]))
			_indicador(indicadores, "Custo", "R$ %d" % pessoa["custo"])
			_rotulo(_previsao, "Turnos acima da carga: %d" % pessoa["acima_da_carga"], "Legenda")
			return
	_rotulo(_previsao, "Previsão indisponível.", "Legenda")


func _indicador(pai: Container, medicao: String, valor: String) -> void:
	var bloco: VBoxContainer = _coluna(pai, 0)
	bloco.size_flags_horizontal = SIZE_EXPAND_FILL
	_rotulo(bloco, valor, "NumeroGrande").add_theme_color_override("font_color", Estilo.VERDE)
	_rotulo(bloco, medicao, "Legenda")


func _editar(indice: int, seletor: OptionButton, turno: int) -> void:
	_rascunho[turno] = seletor.get_item_metadata(indice)
	seletor.tooltip_text = seletor.text
	_atualizar_acoes()


func _atualizar_acoes() -> void:
	var turnos_editados: bool = _rascunho != _jogador["turnos"]
	var novo_modelo: String = _valor(_modelo)
	var modelo_editado: bool = novo_modelo not in [_dados["modelo"], "personalizado"]
	var pendente: bool = turnos_editados or modelo_editado
	_salvar.disabled = not turnos_editados
	_descartar.disabled = not pendente
	_seletor.disabled = pendente
	_seletor.tooltip_text = "Conclua a edição para trocar de jogador." if pendente else ""
	_voltar.disabled = pendente
	_voltar.tooltip_text = "Conclua a edição antes de voltar." if pendente else ""
	_modelo.disabled = turnos_editados
	_aplicar_modelo.disabled = turnos_editados or not modelo_editado
	for turno: OptionButton in _turnos:
		turno.disabled = modelo_editado
	_restaurar.disabled = pendente or not _jogador["proprios"]
	_copiar.disabled = pendente or _dados["jogadores"].size() < 2
	_salvar_x1.disabled = pendente
	_salvar_x1.tooltip_text = "Conclua a edição da Agenda antes de salvar o X1." if pendente else ""
	_montar_previsao(novo_modelo if modelo_editado else null, {_id: _rascunho} if turnos_editados else {})


func _salvar_turnos() -> void:
	_status(Jogo.definir_agenda(null, {_id: _rascunho}), "Turnos salvos.")


func _mudar_modelo() -> void:
	_status(Jogo.definir_agenda(_valor(_modelo)), "Modelo da equipe aplicado. Agendas individuais foram mantidas.")


func _restaurar_modelo() -> void:
	_status(Jogo.definir_agenda(null, {_id: null}), "Jogador voltou ao modelo da equipe.")


func _abrir_copia() -> void:
	var janela: ConfirmationDialog = ConfirmationDialog.new()
	janela.title = "Copiar turnos de %s" % _jogador["apelido"]
	janela.ok_button_text = "Copiar"
	janela.cancel_button_text = "Cancelar"
	janela.min_size = Vector2i(400, 190)
	add_child(janela)
	var corpo: VBoxContainer = _coluna(janela, 5)
	_rotulo(corpo, "A cópia substitui os turnos dos jogadores escolhidos.", "Legenda")
	var destinos: Dictionary = {}
	for jogador: Dictionary in _dados["jogadores"]:
		var id: String = jogador["id"]
		if id == _id:
			continue
		var check: CheckBox = CheckBox.new()
		check.text = jogador["apelido"]
		corpo.add_child(check)
		destinos[id] = check
		check.toggled.connect(func(_marcado: bool) -> void:
			janela.get_ok_button().disabled = not destinos.values().any(func(item: CheckBox) -> bool: return item.button_pressed))
	janela.get_ok_button().disabled = true
	janela.confirmed.connect(func() -> void:
		var escolhidos: Array = destinos.keys().filter(func(id: String) -> bool: return destinos[id].button_pressed)
		_status(Jogo.copiar_agenda(_id, escolhidos), "Turnos copiados.")
		janela.queue_free())
	janela.canceled.connect(janela.queue_free)
	janela.popup_centered()
	AudioUI.tocar(get_tree(), "janela")


func _status(resultado: Dictionary, sucesso: String) -> void:
	if resultado.get("ok", false):
		AudioUI.tocar(get_tree(), "confirmar")
		_atualizar(sucesso)
		return
	_mensagem.text = _mensagens_erro(resultado)
	_mensagem.add_theme_color_override("font_color", Estilo.PERIGO)
	_mensagem.show()
	AudioUI.tocar(get_tree(), "erro")


func _mensagens_erro(resultado: Dictionary) -> String:
	var mensagens: PackedStringArray = []
	for mensagem: Variant in resultado.get("erros", {}).values():
		mensagens.append(str(mensagem))
	return "\n".join(mensagens)


func _unhandled_key_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel") and not _voltar.disabled:
		get_viewport().set_input_as_handled()
		_fechar()


func _fechar() -> void:
	voltar.emit()


func _painel(pai: Container) -> VBoxContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.size_flags_horizontal = SIZE_EXPAND_FILL
	pai.add_child(painel)
	return _coluna(painel, 8)


func _coluna(pai: Node, espaco: int) -> VBoxContainer:
	var caixa: VBoxContainer = VBoxContainer.new()
	caixa.add_theme_constant_override("separation", espaco)
	pai.add_child(caixa)
	return caixa


func _linha(pai: Container, espaco: int) -> HBoxContainer:
	var caixa: HBoxContainer = HBoxContainer.new()
	caixa.add_theme_constant_override("separation", espaco)
	pai.add_child(caixa)
	return caixa


func _rotulo(pai: Node, texto: String, variante: String) -> Label:
	var rotulo: Label = Label.new()
	rotulo.text = texto
	rotulo.theme_type_variation = variante
	pai.add_child(rotulo)
	return rotulo


func _botao(pai: Container, texto: String, acao: Callable, primario: bool = false) -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if primario:
		botao.theme_type_variation = "AcaoPrincipal"
	botao.add_theme_font_size_override("font_size", Estilo.LEGENDA)
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _opcoes(pai: Container, nome: String) -> OptionButton:
	var seletor: OptionButton = OptionButton.new()
	seletor.name = nome
	seletor.add_theme_font_size_override("font_size", Estilo.LEGENDA)
	seletor.get_popup().add_theme_font_size_override("font_size", Estilo.LEGENDA)
	seletor.get_popup().add_theme_stylebox_override("panel", Estilo.janela())
	pai.add_child(seletor)
	return seletor


func _item(seletor: OptionButton, rotulo: String, id: String, atual: String) -> void:
	seletor.add_item(rotulo)
	var indice: int = seletor.item_count - 1
	seletor.set_item_metadata(indice, id)
	if id == atual:
		seletor.select(indice)


func _valor(seletor: OptionButton) -> String:
	return str(seletor.get_selected_metadata()) if seletor.selected >= 0 else ""
