extends VBoxContainer
## Comparação e confirmação dos contratos entregues pela carreira.

const V = preload("res://ui/componentes/estilo_liga.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const Negocio = preload("res://ui/componentes/negocio_clube.gd")

var _aviso: String
var _falhou: bool
var _dialogo: ConfirmationDialog


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	Eventos.patrocinio_propostas.connect(func(_propostas: Array) -> void: _atualizar.call_deferred())
	Eventos.patrocinio_assinado.connect(func(_contrato: Dictionary) -> void: _atualizar.call_deferred())
	Eventos.patrocinio_encerrado.connect(func(_contrato: Dictionary, _motivo: String) -> void: _atualizar.call_deferred())
	Eventos.dia_avancou.connect(func(_dia: Dictionary) -> void: _atualizar.call_deferred())
	_atualizar()
	if not Movimento.reduzido():
		Movimento.entrada_lista(get_children())


func _atualizar() -> void:
	for filho: Node in get_children():
		if filho is ConfirmationDialog:
			continue
		remove_child(filho)
		filho.queue_free()
	var dados: Dictionary = Jogo.patrocinio()
	var atual: Dictionary = dados.get("atual", {})
	var propostas: Array = dados.get("propostas", [])
	var multa: int = int(atual.get("multa_para_romper", 0))
	if not _aviso.is_empty():
		V.texto_longo(self, _aviso, Tema.CORPO, Tema.PERIGO if _falhou else Tema.VERDE)
	var painel: BoxContainer = Negocio.cartao(self, "Patrocinador principal", Tema.AZUL_FORTE)
	if atual.is_empty():
		V.texto_longo(painel, "Sem patrocinador. Propostas chegam no começo, no meio e no fim do ano.", Tema.CORPO)
	else:
		_marca(painel, atual, 38)
		var dados_atuais: HFlowContainer = HFlowContainer.new()
		painel.add_child(dados_atuais)
		_indicador(dados_atuais, "Mensalidade", V.moeda(int(atual["mensal"])))
		var meses: int = int(atual["meses_restantes"])
		_indicador(dados_atuais, "Prazo", "Falta 1 mês" if meses == 1 else "Faltam %d meses" % meses)
		_indicador(dados_atuais, "Bônus por título", V.moeda(int(atual["bonus_titulo"])))
		_indicador(dados_atuais, "Para romper", V.moeda(multa) if multa > 0 else "Sem multa (fim do contrato)")
		V.botao(painel, "Romper contrato", _pedir_rompimento.bind(multa)).size_flags_horizontal = SIZE_SHRINK_BEGIN
	V.rotulo(self, "Propostas recebidas", 29)
	if propostas.is_empty():
		V.texto_longo(self, "Nenhuma proposta disponível nesta data.", Tema.CORPO)
		return
	var grade: GridContainer = GridContainer.new()
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	add_child(grade)
	var dimensionar: Callable = func() -> void: grade.columns = clampi(floori((grade.size.x + 12) / 308.0), 1, propostas.size())
	grade.resized.connect(dimensionar)
	dimensionar.call_deferred()
	var maior_mensal: int = 0
	var maior_bonus: int = 0
	for proposta: Dictionary in propostas:
		maior_mensal = maxi(maior_mensal, int(proposta["mensal"]))
		maior_bonus = maxi(maior_bonus, int(proposta["bonus_titulo"]))
	for proposta: Dictionary in propostas:
		var corpo: BoxContainer = Negocio.cartao(grade, "")
		var cartao: Control = corpo.get_parent()
		cartao.size_flags_horizontal = SIZE_EXPAND_FILL
		_marca(corpo, proposta, 29)
		V.rotulo(corpo, V.moeda(int(proposta["mensal"])) + " por mês", 25, Tema.VERDE)
		var selos: PackedStringArray
		if int(proposta["mensal"]) == maior_mensal:
			selos.append("Melhor mensal")
		if int(proposta["bonus_titulo"]) == maior_bonus:
			selos.append("Melhor bônus")
		V.rotulo(corpo, " · ".join(selos), Tema.LEGENDA, Tema.OURO)
		V.rotulo(corpo, "Duração · %d meses" % int(proposta["duracao_meses"]), Tema.CORPO)
		V.rotulo(corpo, "Bônus por título · " + V.moeda(int(proposta["bonus_titulo"])), Tema.CORPO)
		V.rotulo(corpo, "Multa contratual · " + V.moeda(int(proposta["multa"])), Tema.CORPO)
		V.rotulo(corpo, "Vale até " + V.dia(int(proposta["expira"])), Tema.LEGENDA, Tema.SUAVE)
		V.botao(corpo, "Assinar", _pedir_assinatura.bind(proposta, atual, multa), true).name = "Assinar_" + str(proposta["id"])


func _marca(pai: Node, dados: Dictionary, tamanho: int) -> void:
	var linha: BoxContainer = V.linha(pai, 12)
	var selo: PanelContainer = V.painel(linha, Color("#172d49"), Tema.AZUL_FORTE, 10)
	selo.custom_minimum_size = Vector2(56, 50)
	var iniciais: String = ""
	for palavra: String in str(dados["marca"]).split(" ", false, 2):
		iniciais += palavra.left(1)
	var logo: Label = V.rotulo(selo, iniciais.left(2).to_upper(), 25, Tema.AZUL)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nomes: BoxContainer = V.linha(linha, 0, true)
	nomes.size_flags_horizontal = SIZE_EXPAND_FILL
	V.texto_longo(nomes, str(dados["marca"]), tamanho, Tema.TEXTO)
	V.rotulo(nomes, str(dados["setor"]).capitalize(), Tema.LEGENDA, Tema.SUAVE)


func _indicador(pai: Node, titulo: String, valor: String) -> void:
	var corpo: BoxContainer = V.linha(V.painel(pai, Tema.SUPERFICIE, Tema.BORDA, 9), 3, true)
	corpo.custom_minimum_size.x = 175
	V.rotulo(corpo, titulo, 14, Tema.SUAVE)
	V.rotulo(corpo, valor, 19, Tema.TEXTO)


func _pedir_assinatura(proposta: Dictionary, atual: Dictionary, multa: int) -> void:
	var detalhe: String = "%s por mês durante %d meses." % [V.moeda(int(proposta["mensal"])), int(proposta["duracao_meses"])]
	if not atual.is_empty():
		detalhe += "\nTrocar agora custa %s de multa do contrato atual." % V.moeda(multa) if multa > 0 else "\nO contrato atual será encerrado sem multa."
	_confirmar("Assinar com " + str(proposta["marca"]), detalhe, "Assinar contrato", func() -> void:
		_resultado(Jogo.aceitar_patrocinio(str(proposta["id"])), "Contrato assinado."))


func _pedir_rompimento(multa: int) -> void:
	_confirmar("Romper contrato", "Multa de rescisão · " + V.moeda(multa) if multa > 0 else "O contrato pode ser encerrado sem multa.",
		"Romper contrato", func() -> void: _resultado(Jogo.romper_patrocinio(), "Contrato encerrado."))


func _confirmar(titulo: String, texto: String, acao: String, executar: Callable) -> void:
	if is_instance_valid(_dialogo):
		return
	var dialogo: ConfirmationDialog = ConfirmationDialog.new()
	_dialogo = dialogo
	dialogo.title = titulo
	dialogo.dialog_text = texto
	dialogo.get_ok_button().text = acao
	dialogo.get_cancel_button().text = "Cancelar"
	var fechar: Callable = func() -> void:
		_dialogo = null
		dialogo.queue_free()
	dialogo.canceled.connect(fechar)
	dialogo.confirmed.connect(func() -> void:
		fechar.call()
		executar.call())
	add_child(dialogo)
	dialogo.popup_centered()
	dialogo.get_cancel_button().grab_focus()


func _resultado(resultado: Dictionary, sucesso: String) -> void:
	_falhou = not resultado.get("ok", false)
	_aviso = Negocio.erro(resultado) if _falhou else sucesso
	_atualizar()
