extends Control
## Mensagens e estados de leitura vêm da carreira.

signal voltar
signal abrir_destino(acao: String, id: String)

const Negocio = preload("res://ui/componentes/negocio_clube.gd")
const IconeConvite = preload("res://ui/componentes/icone_convite.gd")
const RetratoPessoa = preload("res://ui/componentes/retrato_pessoa.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const V = preload("res://ui/componentes/estilo_liga.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const AudioUI = preload("res://ui/componentes/audio_interface.gd")
const FILTROS: Dictionary = {"": "Todos", "pedem_resposta": "Pendentes", "elenco": "Elenco",
	"proposta": "Propostas", "liga": "Liga", "financas": "Finanças", "mercado": "Mercado", "clube": "Clube"}

var selecionado: String
var _filtro: String
var _filtros: HFlowContainer
var _lista: BoxContainer
var _detalhe: PanelContainer
var _contador: Label
var _caixa: Label
var _itens: Array[Dictionary]
var _resposta: String
var _resposta_evento: bool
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
	V.botao(topo, "Marcar todas como lidas", Jogo.marcar_todas_lidas, false, 14)
	_caixa = V.rotulo(topo, "", 22, Tema.VERDE)
	_caixa.size_flags_vertical = SIZE_SHRINK_CENTER
	var colunas: BoxContainer = V.linha(tela, 14)
	colunas.size_flags_vertical = SIZE_EXPAND_FILL
	var esquerda: PanelContainer = V.painel(colunas, Tema.SUPERFICIE, Tema.BORDA, 12)
	esquerda.size_flags_horizontal = SIZE_EXPAND_FILL
	esquerda.size_flags_stretch_ratio = 0.62
	var painel_lista: BoxContainer = V.linha(esquerda, 12, true)
	_filtros = HFlowContainer.new()
	_filtros.add_theme_constant_override("h_separation", 6)
	_filtros.add_theme_constant_override("v_separation", 6)
	painel_lista.add_child(_filtros)
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	painel_lista.add_child(rolagem)
	_lista = V.linha(rolagem, 7, true)
	_lista.size_flags_horizontal = SIZE_EXPAND_FILL
	_detalhe = V.painel(colunas, Tema.SUPERFICIE, Tema.BORDA, 18)
	_detalhe.size_flags_horizontal = SIZE_EXPAND_FILL
	Eventos.caixa_mudou.connect(_atualizar.call_deferred)
	Eventos.evento_novo.connect(func(_evento: Dictionary) -> void: _atualizar.call_deferred())
	_atualizar()
	Movimento.entrada(margem, Movimento.TELA)


func _atualizar() -> void:
	if not is_inside_tree() or not visible:
		return
	var caixa: Dictionary = Jogo.caixa_de_entrada(_filtro, 150)
	_itens.assign(caixa["mensagens"])
	if _item_selecionado().is_empty() and not _itens.is_empty() and _resposta.is_empty() and _erro_resposta.is_empty():
		selecionado = _itens[0]["id"]
	var aberta: Dictionary = _item_selecionado()
	var novos: int = caixa["nao_lidas"]
	if not aberta.is_empty() and not aberta["lida"] and Jogo.marcar_mensagem_lida(selecionado)["ok"]:
		aberta["lida"] = true
		novos -= 1
	_metadados(novos)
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
	var novo: bool = not item["lida"]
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
	var tipo: String = FILTROS.get(item["categoria"], "Clube")
	var estado: String = " · Respondida" if item["respondida"] else (" · Aguardando resposta" if item["pede_resposta"] else "")
	V.rotulo(coluna, ("●  " if novo else "") + tipo + estado, 13, Tema.OURO if item["pede_resposta"] else Tema.AZUL)
	V.rotulo(coluna, item["titulo"], 16, Tema.TEXTO, true)


func _metadados(novos: int) -> void:
	_contador.text = "" if novos == 0 else ("%d não lido%s" % [novos, "s" if novos != 1 else ""])
	_caixa.text = V.moeda(Jogo.resumo_carreira().get("dinheiro", 0))


func _montar_detalhe() -> void:
	_limpar(_detalhe)
	var parte: BoxContainer = V.linha(_detalhe, 14, true)
	var item: Dictionary = _item_selecionado()
	if not _resposta.is_empty():
		V.rotulo(parte, "Convite respondido" if _resposta_evento else "Proposta respondida", Tema.PAINEL, Tema.VERDE)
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
	if item["tipo"] == "evento":
		_convite(corpo, item)
		return
	var proposta: Dictionary = _proposta_aberta(item)
	if not proposta.is_empty():
		_proposta(corpo, parte, item, proposta)
		return
	V.rotulo(corpo, "%s  ·  %s" % [str(FILTROS.get(item["categoria"], "Clube")).to_upper(),
		V.dia(int(item["dia"]))], 14, Tema.AZUL)
	var titulo: Label = V.texto_longo(corpo, item["titulo"], 36, Tema.TEXTO)
	titulo.theme_type_variation = "TituloTela"
	V.texto_longo(corpo, item["texto"], Tema.CORPO)
	if item["respondida"]:
		V.rotulo(corpo, "Respondida", Tema.LEGENDA, Tema.VERDE)
	var dados: Dictionary = item.get("dados", {})
	for jogador: Dictionary in dados.get("jogadores", []):
		var painel: BoxContainer = V.linha(V.painel(corpo, Tema.ELEVADA, Tema.BORDA, 10), 6, true)
		V.rotulo(painel, jogador["apelido"], 20, Tema.TEXTO)
		V.texto_longo(painel, "Energia %d  ·  Satisfação %d  ·  Carga %d" % [
			int(jogador["energia"]), int(jogador["satisfacao"]), int(jogador["carga"])], Tema.LEGENDA)
		if int(jogador["acima_da_carga"]) > 0:
			V.rotulo(painel, "%d acima da carga" % int(jogador["acima_da_carga"]), Tema.LEGENDA, Tema.ALERTA)
		if jogador["indisposto"]:
			V.texto_longo(painel, str(jogador["motivo"]), Tema.LEGENDA, Tema.ALERTA)
	_acoes_da_mensagem(parte, item)


func _acoes_da_mensagem(parte: BoxContainer, item: Dictionary) -> void:
	var id: String = item.get("jogador_id", "")
	var ref: String = item["ref"]
	var acoes: HFlowContainer = HFlowContainer.new()
	parte.add_child(acoes)
	if item["tipo"] == "resumo_semana" or item["tipo"] == "indisposicao":
		V.botao(acoes, "Abrir agenda", abrir_destino.emit.bind("agenda", ""), true)
	elif ref.begins_with("coletiva:") and not item["respondida"]:
		var coletiva: Dictionary = Jogo.coletiva()
		if not coletiva.is_empty() and ref == "coletiva:%d" % int(coletiva["dia"]):
			V.botao(acoes, "Coletiva de imprensa", abrir_destino.emit.bind("coletiva", ""), true)
	elif item["tipo"] == "patrocinio_propostas" and not item["respondida"] and not Jogo.patrocinio().get("propostas", []).is_empty():
		V.botao(acoes, "Ver propostas de patrocínio", abrir_destino.emit.bind("patrocinio", ""), true)
	elif item["tipo"] in ["tecnico_voltou_do_treino", "tecnico_cansado", "tecnico_esgotado", "tecnico_voltou_das_ferias"]:
		V.botao(acoes, "Abrir comissão técnica", abrir_destino.emit.bind("tecnico", ""))
	elif item["tipo"] in ["mundial_definido", "mundial_encerrado"] and not Jogo.estado_mundial().is_empty():
		var pagina: String = "historico" if item["tipo"] == "mundial_encerrado" else ""
		V.botao(acoes, "Abrir Mundial", abrir_destino.emit.bind("mundial", pagina), true)
	if id.is_empty() or not Jogo.detalhe_jogador(id).get("no_elenco", false):
		return
	if not item["respondida"] and (ref.begins_with("vaga:") or ref.begins_with("saida:")):
		V.botao(acoes, "Abrir conversa", abrir_destino.emit.bind("conversa", id), true)
	elif ref.begins_with("contrato:"):
		V.botao(acoes, "Ver contrato", abrir_destino.emit.bind("contrato", id), true)
	elif item["tipo"] == "maestria_mudou_de_faixa":
		V.botao(acoes, "Ver campeões", abrir_destino.emit.bind("campeoes", id))
	V.botao(acoes, "Ver ficha", abrir_destino.emit.bind("perfil", id))


func _convite(corpo: BoxContainer, mensagem: Dictionary) -> void:
	var id: String = str(mensagem.get("dados", {}).get("evento_id", ""))
	var evento: Dictionary = {}
	for candidato: Dictionary in Jogo.eventos_pendentes():
		if candidato["id"] == id:
			evento = candidato
			break
	var linha: BoxContainer = V.linha(corpo, 10)
	var icone: IconeConvite = IconeConvite.new()
	icone.tipo = str(evento.get("tipo", ""))
	linha.add_child(icone)
	V.rotulo(linha, "CONVITE", 15, Tema.AZUL)
	V.texto_longo(corpo, str(evento.get("titulo", mensagem["titulo"])), 38, Tema.TEXTO)
	V.texto_longo(corpo, str(evento.get("texto", mensagem["texto"])), Tema.CORPO)
	if evento.is_empty():
		V.rotulo(corpo, "Convite encerrado", Tema.LEGENDA, Tema.SUAVE)
		return
	var alvo: Dictionary = Jogo.detalhe_jogador(str(evento.get("alvo", "")))
	if not alvo.is_empty():
		var pessoa: BoxContainer = V.linha(corpo, 10)
		if alvo.get("aparencia") is Dictionary:
			var retrato: RetratoPessoa = RetratoPessoa.new()
			pessoa.add_child(retrato)
			retrato.configurar(alvo["aparencia"], 56)
		V.rotulo(pessoa, str(alvo["apelido"]), 22)
	V.texto_longo(corpo, "Responda até " + V.dia(int(evento["expira"])), Tema.LEGENDA, Tema.OURO)
	for opcao: Dictionary in evento["opcoes"]:
		var botao: Button = V.botao(corpo, "", _responder_convite.bind(id, str(opcao["id"])), true)
		botao.name = "OpcaoConvite_" + str(opcao["id"])
		botao.accessibility_name = "%s · %s" % [opcao["texto"], opcao["resumo"]]
		var moldura: MarginContainer = MarginContainer.new()
		moldura.mouse_filter = MOUSE_FILTER_IGNORE
		botao.add_child(moldura)
		moldura.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
		var coluna: BoxContainer = V.linha(moldura, 4, true)
		coluna.mouse_filter = MOUSE_FILTER_IGNORE
		V.texto_longo(coluna, str(opcao["texto"]), Tema.CORPO, Tema.TEXTO)
		var resumo_opcao: RichTextLabel = RichTextLabel.new()
		resumo_opcao.fit_content = true
		resumo_opcao.scroll_active = false
		resumo_opcao.mouse_filter = MOUSE_FILTER_IGNORE
		resumo_opcao.add_theme_font_size_override("normal_font_size", Tema.LEGENDA)
		coluna.add_child(resumo_opcao)
		var efeitos: PackedStringArray = str(opcao["resumo"]).split(" · ")
		for index: int in efeitos.size():
			var efeito: String = efeitos[index]
			if index > 0:
				resumo_opcao.add_text("  ·  ")
			var cor: Color = Tema.VERDE if efeito.begins_with("+") else Negocio.AMBAR if efeito.left(1) in ["−", "-"] else Tema.SUAVE
			resumo_opcao.push_color(cor)
			resumo_opcao.add_text(efeito)
			resumo_opcao.pop()
		botao.custom_minimum_size.y = 80
		var ajustar: Callable = func() -> void: botao.custom_minimum_size.y = maxf(80, coluna.get_combined_minimum_size().y + 20)
		coluna.minimum_size_changed.connect(ajustar)
	V.texto_longo(corpo, "Se não responder: " + str(evento["ao_expirar"]), Tema.LEGENDA, Tema.SUAVE)


func _responder_convite(id: String, opcao: String) -> void:
	var resultado: Dictionary = Jogo.responder_evento(id, opcao)
	if resultado.get("ok", false):
		_resposta_evento = true
		_resposta = str(resultado.get("resumo", "Resposta registrada."))
		if _resposta.is_empty():
			_resposta = "Resposta registrada."
		_erro_resposta = ""
		AudioUI.tocar(get_tree(), "confirmar")
	else:
		_erro_resposta = Negocio.erro(resultado)
		AudioUI.tocar(get_tree(), "erro")
	_atualizar()


func _proposta_aberta(item: Dictionary) -> Dictionary:
	var ref: String = item["ref"]
	if item["respondida"] or not ref.begins_with("proposta:"):
		return {}
	for proposta: Dictionary in Jogo.listar_propostas():
		if proposta["id"] == ref.trim_prefix("proposta:"):
			return proposta
	return {}


func _proposta(corpo: BoxContainer, parte: BoxContainer, item: Dictionary, p: Dictionary) -> void:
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
	var posicao: String = SistemaClube.nome_posicao(detalhes.get("posicao_principal", ""),
		detalhes.get("aparencia", {}).get("sexo", "masculino"))
	V.rotulo(corpo, "%s · %s" % [posicao.capitalize(),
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
	_resposta_evento = false
	_erro_resposta = ""
	_atualizar()


func _selecionar(id: String) -> void:
	selecionado = id
	_resposta = ""
	_resposta_evento = false
	_erro_resposta = ""
	_atualizar()


func _limpar(pai: Node) -> void:
	for no: Node in pai.get_children():
		pai.remove_child(no)
		no.queue_free()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not is_instance_valid(_confirmacao) and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltar.emit()
