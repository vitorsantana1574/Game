extends Control
## Telas da carreira que apresentam os dados públicos do clube.

signal voltar
signal abrir_agenda
signal abrir_coletiva

const Negocio = preload("res://ui/componentes/negocio_clube.gd")
const PainelPatrocinio = preload("res://ui/componentes/painel_patrocinio.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const V = preload("res://ui/componentes/estilo_liga.gd")
const Retratos = preload("res://ui/componentes/retratos_campeoes.gd")
const Bandeiras = preload("res://ui/componentes/bandeira_da_carreira.gd")
const CONFIANCA: Dictionary = {"alta": "Alta", "media": "Média", "baixa": "Baixa"}
const LIGAS: Dictionary = {"regional": "Liga Regional", "nacional": "Liga Nacional", "mundial": "Mundial"}
const SAIDAS: Dictionary = {"vendido": "Transferência", "dispensado": "Dispensa",
	"contrato_encerrado": "Fim de contrato", "aposentado": "Aposentadoria"}

var modo: String
var partida: Dictionary
var rival_id: String
var _pagina: BoxContainer
var _conteudo: BoxContainer
var _rodape: HFlowContainer
var _erro: String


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
		margem.add_theme_constant_override("margin_" + lado, 24)
	_pagina = V.linha(margem, 12, true)
	_montar()


func _montar() -> void:
	for filho: Node in _pagina.get_children():
		_pagina.remove_child(filho)
		filho.queue_free()
	_conteudo = null
	match modo:
		"coletiva": _coletiva()
		"olheiro": _olheiro()
		"memoria": _memoria()
		"patrocinio":
			_cabecalho("FINANÇAS", "Patrocínio", "Compare as propostas e acompanhe o contrato principal.")
			_conteudo.add_child(PainelPatrocinio.new())
		"notas": _notas()


func _cabecalho(secao: String, titulo: String, subtitulo: String = "", textura: Texture2D = null) -> BoxContainer:
	var painel: PanelContainer = V.painel(_pagina, Tema.ELEVADA, Tema.BORDA, 16)
	var topo: BoxContainer = V.linha(painel, 15)
	V.botao(topo, "Voltar", voltar.emit).size_flags_vertical = SIZE_SHRINK_CENTER
	if textura:
		V.imagem(topo, textura, Vector2(70, 70)).size_flags_vertical = SIZE_SHRINK_CENTER
	var texto: BoxContainer = V.linha(topo, 2, true)
	texto.size_flags_horizontal = SIZE_EXPAND_FILL
	V.rotulo(texto, secao, Tema.LEGENDA, Tema.AZUL)
	V.texto_longo(texto, titulo, Tema.TITULO, Tema.TEXTO)
	if not subtitulo.is_empty():
		V.texto_longo(texto, subtitulo, Tema.LEGENDA, Tema.APAGADO)
	var rolagem: ScrollContainer = ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.size_flags_vertical = SIZE_EXPAND_FILL
	_pagina.add_child(rolagem)
	_conteudo = V.linha(rolagem, 14, true)
	_conteudo.size_flags_horizontal = SIZE_EXPAND_FILL
	_rodape = HFlowContainer.new()
	_rodape.alignment = FlowContainer.ALIGNMENT_END
	_pagina.add_child(_rodape)
	return topo


func _cartao(pai: Node, titulo: String, borda: Color = Tema.BORDA) -> BoxContainer:
	var painel: PanelContainer = V.painel(pai, Tema.SUPERFICIE, borda, 14)
	painel.size_flags_horizontal = SIZE_EXPAND_FILL
	var coluna: BoxContainer = V.linha(painel, 9, true)
	if not titulo.is_empty():
		V.rotulo(coluna, titulo, Tema.PAINEL)
	return coluna


func _grade(pai: Node, quantas: int, largura_minima: float) -> GridContainer:
	var grade: GridContainer = GridContainer.new()
	var ajustar: Callable = func() -> void:
		grade.columns = clampi(floori((grade.size.x + 12.0) / (largura_minima + 12.0)), 1, quantas)
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 12)
	pai.add_child(grade)
	grade.resized.connect(ajustar)
	ajustar.call_deferred()
	return grade


func _coletiva() -> void:
	var dados: Dictionary = Jogo.coletiva()
	var nome: String = str(Jogo.resumo_carreira().get("nome", "Sua equipe"))
	if dados.is_empty():
		_cabecalho("IMPRENSA", "Coletiva de imprensa")
		V.texto_longo(_cartao(_conteudo, ""), "Nenhuma coletiva pendente.", Tema.CORPO)
		return
	var perguntas: Array = dados["perguntas"]
	var indice: int = perguntas.find_custom(func(pergunta: Dictionary) -> bool: return str(pergunta["respondida"]).is_empty())
	var topo: BoxContainer = _cabecalho("COLETIVA DE IMPRENSA",
		"%s  %s  %s" % [nome, dados["placar"], dados["rival"]], V.dia(int(dados["dia"])))
	V.rotulo(topo, "Pergunta %d de %d" % [indice + 1, perguntas.size()], 16, Tema.AO_VIVO).size_flags_vertical = SIZE_SHRINK_CENTER
	if indice < 0:
		return
	var pergunta: Dictionary = perguntas[indice]
	var centro: BoxContainer = _cartao(_conteudo, "", Tema.AZUL_FORTE)
	V.rotulo(centro, "PERGUNTA DA IMPRENSA", Tema.LEGENDA, Tema.AZUL)
	V.texto_longo(centro, str(pergunta["texto"]), 29, Tema.TEXTO)
	var opcoes: GridContainer = _grade(_conteudo, 3, 295)
	for resposta: Dictionary in pergunta["respostas"]:
		var cartao: BoxContainer = _cartao(opcoes, "")
		V.rotulo(cartao, str(resposta["tom"]).capitalize(), Tema.LEGENDA, Tema.OURO)
		V.texto_longo(cartao, str(resposta["texto"]), Tema.CORPO, Tema.TEXTO)
		V.texto_longo(cartao, str(resposta["dica"]), 15, Tema.APAGADO).size_flags_vertical = SIZE_EXPAND_FILL
		V.botao(cartao, "Escolher resposta", _responder.bind(pergunta["id"], resposta["id"]), true, 15)
	if not _erro.is_empty():
		V.texto_longo(_conteudo, _erro, Tema.CORPO, Tema.PERIGO)
	V.botao(_rodape, "Pular coletiva", _pular)


func _responder(pergunta: String, resposta: String) -> void:
	_concluir_acao_coletiva(Jogo.responder_coletiva(pergunta, resposta))


func _pular() -> void:
	_concluir_acao_coletiva(Jogo.pular_coletiva())


func _concluir_acao_coletiva(resultado: Dictionary) -> void:
	if resultado["ok"] and Jogo.coletiva().is_empty():
		voltar.emit()
		return
	_erro = "" if resultado["ok"] else "\n".join(PackedStringArray(resultado["erros"].values()))
	_montar()


func _olheiro() -> void:
	var dados: Dictionary = Jogo.relatorio_olheiro(rival_id)
	if dados.is_empty():
		_cabecalho("OBSERVAÇÃO", "Relatório do olheiro")
		V.texto_longo(_cartao(_conteudo, ""), "Relatório indisponível para este confronto.", Tema.CORPO)
		return
	var time: Dictionary = dados["time"]
	var topo: BoxContainer = _cabecalho("RELATÓRIO DO OLHEIRO", time["nome"], "",
		V.textura("clubes/%s.webp" % time["id"]))
	V.rotulo(topo, "Observação  %d" % int(dados["olheiro"]), 23, Tema.AZUL).size_flags_vertical = SIZE_SHRINK_CENTER
	var grade: GridContainer = _grade(_conteudo, 2, 365)
	var elenco: BoxContainer = _cartao(grade, "O que costumam jogar")
	if dados["jogadores"].is_empty():
		V.texto_longo(elenco, "A escalação ainda é desconhecida.", Tema.CORPO)
	for jogador: Dictionary in dados["jogadores"]:
		_linha_olheiro(elenco, jogador)
	var lateral: BoxContainer = V.linha(grade, 12, true)
	lateral.size_flags_horizontal = SIZE_EXPAND_FILL
	var banimentos: BoxContainer = _cartao(lateral, "Banimentos frequentes")
	if dados["banimentos"].is_empty():
		V.texto_longo(banimentos, "Sem banimentos registrados na etapa.", Tema.CORPO)
	for banimento: Dictionary in dados["banimentos"]:
		var linha: BoxContainer = V.linha(banimentos, 9)
		_campeao(linha, banimento["campeao"], banimento["nome"], 42)
		V.rotulo(linha, "%s · %d" % [banimento["nome"], int(banimento["vezes"])], Tema.CORPO).size_flags_vertical = SIZE_SHRINK_CENTER
	var forma: BoxContainer = _cartao(lateral, "Forma recente")
	if dados["forma"].is_empty():
		V.texto_longo(forma, "Sem jogos oficiais registrados na etapa.", Tema.CORPO)
	else:
		var serie: BoxContainer = V.linha(forma, 6)
		for jogo: String in dados["forma"]:
			var ficha: PanelContainer = V.painel(serie, Tema.ELEVADA, Tema.BORDA, 8)
			V.rotulo(ficha, jogo, 18, Tema.VERDE if jogo == "V" else Tema.PERIGO)
	V.texto_longo(_cartao(lateral, "Leitura do olheiro", Tema.AZUL_FORTE), dados["leitura"], Tema.CORPO)
	V.botao(_rodape, "Abrir agenda semanal", abrir_agenda.emit, true)


func _linha_olheiro(pai: Node, jogador: Dictionary) -> void:
	var corpo: BoxContainer = V.linha(V.painel(pai, Tema.ELEVADA, Tema.BORDA, 9), 8, true)
	var topo: BoxContainer = V.linha(corpo, 12)
	var nome: String = "%s · %s" % [jogador["apelido"], SistemaClube.nome_posicao(jogador["posicao"], jogador.get("sexo", "masculino"))]
	V.rotulo(topo, nome, Tema.CORPO, Tema.TEXTO, true)
	var confianca: String = CONFIANCA.get(jogador["confianca"], "")
	V.rotulo(topo, "Confiança %s" % confianca.to_lower(), 14, Tema.AZUL if confianca == "Alta" else Tema.APAGADO)
	var fila: BoxContainer = V.linha(corpo, 7)
	for revelado: Dictionary in jogador["campeoes"]:
		var fonte: String = "Descoberto pelo olheiro" if revelado["fonte"] == "olheiro" else "Visto em jogo oficial"
		_campeao(fila, revelado["campeao"], "%s · %s" % [revelado["nome"], fonte], 43)
	for i: int in range(int(jogador["desconhecidos"])):
		var desconhecido: PanelContainer = V.painel(fila, Tema.FUNDO, Tema.BORDA, 2)
		desconhecido.custom_minimum_size = Vector2(43, 43)
		desconhecido.tooltip_text = "Campeão ainda desconhecido"
		var interrogar: Label = V.rotulo(desconhecido, "?", 19, Tema.APAGADO)
		interrogar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		interrogar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if jogador["boa_fase"]:
		V.rotulo(fila, "Em boa fase", Tema.LEGENDA, Tema.VERDE).size_flags_vertical = SIZE_SHRINK_CENTER
	if int(jogador["jogos_oficiais"]) > 0:
		V.rotulo(fila, "%d jogos vistos" % int(jogador["jogos_oficiais"]), Tema.LEGENDA,
			Tema.APAGADO).size_flags_vertical = SIZE_SHRINK_CENTER


func _memoria() -> void:
	var dados: Dictionary = Jogo.memoria_do_clube()
	if dados.is_empty():
		_cabecalho("CLUBE", "Memória do clube")
		return
	var bandeira: Image = Bandeiras.decodificar(str(Jogo.resumo_carreira().get("bandeira_png", "")))
	var topo: BoxContainer = _cabecalho("MEMÓRIA DO CLUBE", dados["nome"], "%d etapas · %d títulos · %d acessos" % [
		dados["etapas_disputadas"], dados["titulos"].size(), dados["acessos"]],
		ImageTexture.create_from_image(bandeira) if bandeira else null)
	var torcida: Dictionary = dados["torcida"]
	var termometro: BoxContainer = _cartao(topo, "", Tema.AZUL_FORTE)
	termometro.get_parent().size_flags_horizontal = SIZE_SHRINK_END
	termometro.custom_minimum_size.x = 156
	V.rotulo(termometro, "TORCIDA  %d/100" % int(torcida["valor"]), 18, Tema.VERDE)
	var barra: ProgressBar = ProgressBar.new()
	barra.show_percentage = false
	barra.value = float(torcida["valor"])
	barra.custom_minimum_size.y = 9
	termometro.add_child(barra)
	V.rotulo(termometro, "%+d no mês" % int(torcida["variacao_mes"]), Tema.LEGENDA, Tema.APAGADO)
	var fas: Dictionary = dados.get("fas", {})
	var comunidade: BoxContainer = _cartao(topo, "FÃS", Tema.AZUL_FORTE)
	comunidade.get_parent().size_flags_horizontal = SIZE_SHRINK_END
	comunidade.custom_minimum_size.x = 156
	var total: Label = V.rotulo(comunidade, Negocio.fans(int(fas.get("valor", 0))), 24, Tema.TEXTO)
	total.mouse_filter = MOUSE_FILTER_PASS
	total.tooltip_text = Negocio.DICA_FAS
	var variacao: int = int(fas.get("variacao_mes", 0))
	V.rotulo(comunidade, Negocio.variacao_fas(variacao), Tema.LEGENDA,
		Tema.VERDE if variacao > 0 else Tema.PERIGO if variacao < 0 else Tema.SUAVE)
	var grade: GridContainer = _grade(_conteudo, 2, 360)
	var historia: BoxContainer = V.linha(grade, 12, true)
	historia.size_flags_horizontal = SIZE_EXPAND_FILL
	_vitrine(_cartao(historia, "Vitrine", Tema.AZUL_FORTE), dados["titulos"])
	var temporadas: BoxContainer = _cartao(historia, "Temporadas")
	if dados["temporadas"].is_empty():
		V.texto_longo(temporadas, "As etapas disputadas pelo clube ficam aqui.", Tema.CORPO)
	for etapa: Dictionary in dados["temporadas"]:
		var posicao: String = "%dº lugar" % int(etapa["posicao"]) if int(etapa["posicao"]) > 0 else "Sem classificação"
		if etapa["em_andamento"]:
			posicao += " · Em andamento"
		elif int(etapa["posicao"]) == 1:
			posicao = "Campeão"
		var destaque: Dictionary = etapa["destaque"]
		if not destaque.is_empty():
			posicao += " · %s, %d abates" % [destaque["apelido"], int(destaque["abates"])]
		var titulo: String = "Ano %d · Mundial" % etapa["ano"] if etapa["liga"] == "mundial" else (
			"Ano %d · Etapa %d · %s" % [etapa["ano"], etapa["etapa"], LIGAS.get(etapa["liga"], etapa["liga"])])
		_par(temporadas, titulo, posicao)
	var lateral: BoxContainer = V.linha(grade, 12, true)
	lateral.size_flags_horizontal = SIZE_EXPAND_FILL
	_recordes(_cartao(lateral, "Recordes"), dados["recordes"])
	var ex: BoxContainer = _cartao(lateral, "Quem passou pelo clube")
	if dados["ex_jogadores"].is_empty():
		V.texto_longo(ex, "Nenhuma saída registrada.", Tema.CORPO)
	for jogador: Dictionary in dados["ex_jogadores"]:
		var destino: String = SAIDAS.get(jogador["motivo"], str(jogador["motivo"]))
		if not jogador["para"].is_empty():
			destino += " · " + str(jogador["para"]["nome"])
		_par(ex, jogador["apelido"], destino + " · " + V.dia(int(jogador["dia"])))


func _vitrine(pai: Node, titulos: Array) -> void:
	var grade: GridContainer = _grade(pai, 3, 150)
	for liga: String in LIGAS:
		var niveis: Array = titulos.filter(func(etapa: Dictionary) -> bool: return etapa["liga"] == liga)
		var vitrine: BoxContainer = _cartao(grade, "")
		if not niveis.is_empty() and liga in ["regional", "nacional"]:
			V.imagem(vitrine, V.textura("icone_trofeu_%s.webp" % liga), Vector2(74, 74))
		V.rotulo(vitrine, LIGAS[liga], Tema.CORPO)
		V.rotulo(vitrine, "%d título%s" % [niveis.size(), "" if niveis.size() == 1 else "s"], Tema.LEGENDA,
			Tema.OURO if not niveis.is_empty() else Tema.APAGADO)


func _recordes(pai: Node, recordes: Dictionary) -> void:
	if recordes.is_empty():
		V.texto_longo(pai, "O clube ainda não registrou recordes.", Tema.CORPO)
	var maior: Dictionary = recordes.get("maior_vitoria", {})
	if not maior.is_empty():
		_par(pai, "Maior vitória", "%d–%d contra %s" % [maior["abates"], maior["sofridos"], maior["rival"]["nome"]])
	var sequencia: Dictionary = recordes.get("sequencia", {})
	if not sequencia.is_empty():
		_par(pai, "Sequência de vitórias", "%d jogos" % int(sequencia["jogos"]))
	var abates: Dictionary = recordes.get("mais_abates", {})
	if not abates.is_empty():
		_par(pai, "Mais abates em um jogo", "%s · %d" % [abates["apelido"], abates["abates"]])
	var venda: Dictionary = recordes.get("maior_venda", {})
	if not venda.is_empty():
		_par(pai, "Maior venda", "%s · %s para %s" % [V.moeda(int(venda["valor"])), venda["apelido"], venda["para"]["nome"]])


func _notas() -> void:
	var times: Array = partida.get("times", [])
	var placar: Array = partida.get("placar", {}).get("abates", [])
	var subtitulo: String = "%s  %d–%d  %s" % [times[0]["nome"], placar[0], placar[1], times[1]["nome"]] if times.size() == 2 and placar.size() == 2 else ""
	_cabecalho("PÓS-JOGO", "Notas e destaque", subtitulo)
	var notas: Dictionary = partida.get("notas", {})
	if notas.is_empty():
		V.texto_longo(_cartao(_conteudo, ""), "Esta partida não tem notas registradas.", Tema.CORPO)
		return
	var jogadores: Array = partida.get("jogadores", [])
	var destaque: String = str(partida.get("destaque", ""))
	for jogador: Dictionary in jogadores:
		if jogador["jogador"] == destaque and notas.has(destaque):
			_linha_nota(_cartao(_conteudo, "Destaque da partida", Tema.OURO), jogador, float(notas[destaque]), true)
			break
	var grade: GridContainer = _grade(_conteudo, 2, 350)
	for time: int in range(times.size()):
		var equipe: BoxContainer = _cartao(grade, times[time]["nome"])
		for jogador: Dictionary in jogadores:
			var id: String = jogador["jogador"]
			if int(jogador["time"]) == time and notas.has(id):
				_linha_nota(equipe, jogador, float(notas[id]), id == destaque)
	if partida.get("oficial", false) and not Jogo.coletiva().is_empty():
		V.botao(_rodape, "Coletiva de imprensa", abrir_coletiva.emit, true)


func _linha_nota(pai: Node, jogador: Dictionary, nota: float, destaque: bool) -> void:
	var fila: BoxContainer = V.linha(V.painel(pai, Tema.ELEVADA, Tema.BORDA, 9), 10)
	_campeao(fila, jogador["campeao"], jogador["campeao_nome"], 45)
	var atleta: BoxContainer = V.linha(fila, 1, true)
	atleta.size_flags_horizontal = SIZE_EXPAND_FILL
	V.rotulo(atleta, jogador["apelido"], Tema.CORPO, Tema.TEXTO, true)
	V.texto_longo(atleta, "%s · %d/%d/%d" % [jogador["campeao_nome"], jogador["abates"], jogador["mortes"],
		jogador["assistencias"]], Tema.LEGENDA, Tema.APAGADO)
	V.rotulo(fila, ("%.1f" % nota).replace(".", ","), 30, Tema.OURO if destaque else Tema.AZUL).size_flags_vertical = SIZE_SHRINK_CENTER


func _campeao(pai: Node, id: String, descricao: String, tamanho: int) -> void:
	var quadro: PanelContainer = V.painel(pai, Tema.FUNDO, Tema.BORDA, 1)
	quadro.tooltip_text = descricao
	quadro.accessibility_name = descricao
	var textura: Texture2D = Retratos.icone_recortado(id)
	if textura:
		V.imagem(quadro, textura, Vector2.ONE * tamanho)
	else:
		var sigla: Label = V.rotulo(quadro, descricao.left(2).to_upper(), 16, Tema.AZUL)
		sigla.custom_minimum_size = Vector2.ONE * tamanho
		sigla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sigla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _par(pai: Node, titulo: String, texto: String) -> void:
	var linha: BoxContainer = V.linha(V.painel(pai, Tema.ELEVADA, Tema.BORDA, 8), 3, true)
	V.rotulo(linha, titulo, Tema.CORPO)
	V.texto_longo(linha, texto, 15)


func _unhandled_key_input(evento: InputEvent) -> void:
	if is_visible_in_tree() and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		voltar.emit()
