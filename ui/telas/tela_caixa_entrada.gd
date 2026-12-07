extends Control
## Avisos da sessão e propostas em aberto, com a apresentação da maquete da sede.

signal voltar
signal abrir_destino(acao: String, id: String)

const Tema = preload("res://ui/temas/estilo.gd")
const V = preload("res://ui/componentes/estilo_liga.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const AudioUI = preload("res://ui/componentes/audio_interface.gd")
const FILTROS: Dictionary = {"todos": "Todos", "elenco": "Elenco", "propostas": "Propostas"}

var fonte: Node
var selecionado: String
var _filtro: String = "todos"
var _filtros: BoxContainer
var _lista: BoxContainer
var _detalhe: PanelContainer
var _contador: Label
var _caixa: Label
var _itens: Array[Dictionary]
var _resposta: String
var _erro_resposta: String
var _confirmacao: ConfirmationDialog


func _ready() -> void:
	theme = Tema.criar()
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Tema.FUNDO
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margem: MarginContainer = MarginContainer.new()
	add_child(margem)
	margem.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for lado: String in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	var tela: BoxContainer = V.linha(margem, 14, true)
	var topo: BoxContainer = V.linha(tela, 18)
	V.botao(topo, "Voltar à sede", voltar.emit).size_flags_vertical = SIZE_SHRINK_CENTER
	V.rotulo(topo, "Caixa de entrada", 42)
	_contador = V.rotulo(topo, "", 15, Tema.ALERTA, true)
	_contador.size_flags_vertical = SIZE_SHRINK_CENTER
	_caixa = V.rotulo(topo, "", 22, Tema.VERDE)
	_caixa.size_flags_vertical = SIZE_SHRINK_CENTER
	var colunas: BoxContainer = V.linha(tela, 14)
	colunas.size_flags_vertical = SIZE_EXPAND_FILL
	var esquerda: PanelContainer = V.painel(colunas, Tema.SUPERFICIE, Tema.BORDA, 12)
	esquerda.size_flags_horizontal = SIZE_EXPAND_FILL
	esquerda.size_flags_stretch_ratio = 0.62
	var painel_lista: BoxContainer = V.linha(esquerda, 12, true)
	_filtros = V.linha(painel_lista, 6)
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	painel_lista.add_child(rolagem)
	_lista = V.linha(rolagem, 7, true)
	_lista.size_flags_horizontal = SIZE_EXPAND_FILL
	_detalhe = V.painel(colunas, Tema.SUPERFICIE, Tema.BORDA, 18)
	_detalhe.size_flags_horizontal = SIZE_EXPAND_FILL
	fonte.mudou.connect(_atualizar.call_deferred)
	_atualizar()
	Movimento.entrada(margem, Movimento.TELA)


func _atualizar() -> void:
	if not is_inside_tree() or not visible:
		return
	_itens = fonte.listar().filter(func(item: Dictionary) -> bool: return _filtro == "todos" or item["tipo"] == _filtro)
	if _item_selecionado().is_empty() and not _itens.is_empty() and _resposta.is_empty() and _erro_resposta.is_empty():
		selecionado = _itens[0]["id"]
	if not _item_selecionado().is_empty():
		fonte.ler(selecionado)
	_metadados()
	_limpar(_filtros)
	var grupo: ButtonGroup = ButtonGroup.new()
	for filtro: String in FILTROS:
		var acao: Button = V.botao(_filtros, FILTROS[filtro], _trocar_filtro.bind(filtro), _filtro == filtro, 15)
		acao.size_flags_horizontal = SIZE_EXPAND_FILL
		acao.toggle_mode = true
		acao.button_group = grupo
		acao.set_pressed_no_signal(_filtro == filtro)
	_limpar(_lista)
	if _itens.is_empty():
		V.texto_longo(_lista, "Nenhuma mensagem nesta categoria.", Tema.LEGENDA)
	for item: Dictionary in _itens:
		_montar_item(item)
	_montar_detalhe()


func _montar_item(item: Dictionary) -> void:
	var id: String = item["id"]
	var novo: bool = not fonte.lido(id)
	var botao: Button = V.botao(_lista, "", _selecionar.bind(id), id == selecionado)
	botao.accessibility_name = ("Não lido · " if novo else "") + item["titulo"]
	botao.tooltip_text = "%s\n%s" % [item["titulo"], item["texto"]]
	botao.custom_minimum_size.y = 74
	var margem: MarginContainer = MarginContainer.new()
	margem.mouse_filter = MOUSE_FILTER_IGNORE
	botao.add_child(margem)
	margem.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 11)
	var coluna: BoxContainer = V.linha(margem, 3, true)
	coluna.mouse_filter = MOUSE_FILTER_IGNORE
	var tipo: String = "Elenco"
	if item["tipo"] == "propostas":
		tipo = "Pela multa" if item.get("proposta", {}).get("pela_multa", false) else "Proposta"
	V.rotulo(coluna, ("●  " if novo else "") + tipo, 13, Tema.OURO if item["tipo"] == "propostas" else Tema.AZUL)
	V.rotulo(coluna, item["titulo"], 16, Tema.TEXTO, true)


func _metadados() -> void:
	var novos: int = fonte.total_novos()
	_contador.text = "" if novos == 0 else ("%d não lido%s" % [novos, "s" if novos != 1 else ""])
	_caixa.text = V.moeda(Jogo.resumo_carreira().get("dinheiro", 0))


func _montar_detalhe() -> void:
	_limpar(_detalhe)
	var parte: BoxContainer = V.linha(_detalhe, 14, true)
	var item: Dictionary = _item_selecionado()
	if not _resposta.is_empty():
		V.rotulo(parte, "Proposta respondida", Tema.PAINEL, Tema.VERDE)
		V.texto_longo(parte, _resposta, Tema.CORPO)
		return
	if not _erro_resposta.is_empty():
		V.texto_longo(parte, _erro_resposta, Tema.CORPO, Tema.PERIGO)
	if item.is_empty():
		if _erro_resposta.is_empty():
			V.rotulo(parte, "Nenhuma mensagem aberta", Tema.PAINEL)
		return
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	parte.add_child(rolagem)
	var corpo: BoxContainer = V.linha(rolagem, 13, true)
	corpo.size_flags_horizontal = SIZE_EXPAND_FILL
	if item.has("proposta"):
		_proposta(corpo, parte, item)
		return
	V.rotulo(corpo, FILTROS[item["tipo"]].to_upper(), 14, Tema.AZUL)
	var titulo: Label = V.texto_longo(corpo, item["titulo"], 36, Tema.TEXTO)
	titulo.theme_type_variation = "TituloTela"
	V.texto_longo(corpo, item["texto"], Tema.CORPO)
	for jogador: Dictionary in item["resumo"]:
		var painel: BoxContainer = V.linha(V.painel(corpo, Tema.ELEVADA, Tema.BORDA, 10), 6, true)
		V.rotulo(painel, jogador["apelido"], 20, Tema.TEXTO)
		V.texto_longo(painel, "Energia %s  ·  Satisfação %s  ·  Carga %s" % [
			jogador["energia"], jogador["satisfacao"], jogador["carga"]], Tema.LEGENDA)
		if jogador["indisposto"]:
			V.texto_longo(painel, "Indisposto · " + str(jogador["motivo"]), Tema.LEGENDA, Tema.ALERTA)
	var acao: String = item["acao"]
	if not acao.is_empty():
		var rotulos: Dictionary = {"agenda": "Abrir agenda", "conversa": "Abrir conversa",
			"campeoes": "Ver campeões do jogador", "tecnico": "Abrir comissão técnica"}
		if acao in ["conversa", "campeoes"] and not Jogo.detalhe_jogador(item["alvo"]).get("no_elenco", false):
			return
		V.botao(parte, rotulos[acao], abrir_destino.emit.bind(acao, item["alvo"]), true).size_flags_horizontal = SIZE_SHRINK_END


func _proposta(corpo: BoxContainer, parte: BoxContainer, item: Dictionary) -> void:
	var p: Dictionary = item["proposta"]
	var dias: int = p["dias_para_responder"]
	var prazo: String = "Último dia para responder" if dias == 0 else ("Responda em 1 dia" if dias == 1 else "Responda em até %d dias" % dias)
	V.rotulo(corpo, "PROPOSTA DE TRANSFERÊNCIA  ·  " + prazo, 14, Tema.OURO)
	var cabecalho: BoxContainer = V.linha(corpo, 14)
	var time: Dictionary = p["time"]
	var escudo: Texture2D = V.textura("clubes/%s.webp" % time["id"])
	if escudo:
		V.imagem(cabecalho, escudo, Vector2(48, 48))
	var titulo: Label = V.texto_longo(cabecalho, item["titulo"], 37, Tema.TEXTO)
	titulo.theme_type_variation = "TituloTela"
	titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	var detalhes: Dictionary = Jogo.detalhe_jogador(p["jogador_id"])
	V.rotulo(corpo, "%s · %s" % [detalhes.get("posicao_principal", "").capitalize(),
		"Titular" if detalhes.get("titular", false) else "Reserva"], 16, Tema.APAGADO)
	var valores: BoxContainer = V.linha(corpo, 10)
	var rotulos: Dictionary = {"valor": "Valor ao clube", "salario": "Salário oferecido", "salario_atual": "Salário atual", "multa": "Multa rescisória"}
	for campo: String in rotulos:
		var painel: PanelContainer = V.painel(valores, Tema.ELEVADA, Tema.BORDA, 10)
		painel.size_flags_horizontal = SIZE_EXPAND_FILL
		var coluna: BoxContainer = V.linha(painel, 4, true)
		V.texto_longo(coluna, rotulos[campo], 14, Tema.APAGADO)
		V.rotulo(coluna, V.moeda(p[campo]), 26, Tema.TEXTO)
	if p["pela_multa"]:
		var alerta: PanelContainer = V.painel(corpo, Tema.ELEVADA, Tema.OURO)
		V.texto_longo(alerta, "O rival pagou a multa. Você pode aceitar ou igualar o salário oferecido.", Tema.CORPO, Tema.OURO)
	var orientacao: BoxContainer = V.linha(V.painel(corpo, Tema.ELEVADA, Tema.BORDA, 14), 7, true)
	V.rotulo(orientacao, "Antes de responder", Tema.PAINEL)
	V.texto_longo(orientacao, "Ao aceitar, o jogador ainda decide se vai para o outro clube. Se você igualar a proposta, o novo salário entra na sua folha.", Tema.LEGENDA)
	var botoes: BoxContainer = V.linha(parte, 10)
	if not p["pela_multa"]:
		V.botao(botoes, "Recusar", _pedir_resposta.bind(p, "recusar", "Recusar proposta"))
	var igualar: String = "Igualar salário · " + V.moeda(p["salario"])
	V.botao(botoes, igualar, _pedir_resposta.bind(p, "igualar", igualar))
	V.rotulo(botoes, "", Tema.LEGENDA, Tema.SUAVE, true)
	var aceitar: String = "Aceitar · " + V.moeda(p["valor"])
	V.botao(botoes, aceitar, _pedir_resposta.bind(p, "aceitar", aceitar), true)


func _pedir_resposta(proposta: Dictionary, acao: String, texto: String) -> void:
	if is_instance_valid(_confirmacao):
		return
	var dialogo: ConfirmationDialog = ConfirmationDialog.new()
	_confirmacao = dialogo
	dialogo.title = "Proposta por %s" % proposta["apelido"]
	dialogo.dialog_text = texto + "?"
	dialogo.ok_button_text = "Confirmar"
	dialogo.cancel_button_text = "Voltar"
	add_child(dialogo)
	dialogo.confirmed.connect(func() -> void:
		dialogo.hide()
		dialogo.queue_free()
		_confirmacao = null
		_responder(proposta["id"], acao))
	dialogo.canceled.connect(func() -> void:
		_confirmacao = null
		dialogo.hide()
		dialogo.queue_free())
	dialogo.popup_centered()
	dialogo.get_cancel_button().grab_focus()


func _responder(id: String, acao: String) -> void:
	var resultado: Dictionary = Jogo.responder_proposta(id, acao)
	if resultado["ok"]:
		_resposta = resultado.get("mensagem", "")
		_erro_resposta = ""
		AudioUI.tocar(get_tree(), "confirmar")
	else:
		_erro_resposta = "\n".join(PackedStringArray(resultado["erros"].values()))
		AudioUI.tocar(get_tree(), "erro")
	_atualizar()


func _item_selecionado() -> Dictionary:
	for item: Dictionary in _itens:
		if item["id"] == selecionado:
			return item
	return {}


func _trocar_filtro(filtro: String) -> void:
	_filtro = filtro
	selecionado = ""
	_resposta = ""
	_erro_resposta = ""
	_atualizar()


func _selecionar(id: String) -> void:
	selecionado = id
	_resposta = ""
	_erro_resposta = ""
	fonte.ler(id)
	_atualizar()


func _limpar(pai: Node) -> void:
	for no: Node in pai.get_children():
		pai.remove_child(no)
		no.queue_free()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not is_instance_valid(_confirmacao) and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltar.emit()
