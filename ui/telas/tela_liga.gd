extends Control
## Painel da temporada. Resultados e classificação são lidos do contrato de Jogo.

signal voltar
signal abrir_mundial

const V = preload("res://ui/componentes/estilo_liga.gd")
const RESUMO = preload("res://ui/componentes/classificacao_liga.gd")
const BANDEIRAS = preload("res://ui/componentes/bandeira_da_carreira.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const AudioUI = preload("res://ui/componentes/audio_interface.gd")
const ARENA: Texture2D = preload("res://assets/sprites/liga/arena.webp")
const CRISTAL: Texture2D = preload("res://assets/sprites/liga/cristal_rodadas.webp")
const PADRAO: Texture2D = preload("res://assets/sprites/liga/clubes/bandeira_padrao.webp")
const PAGINAS: Dictionary = {"rodadas": "Rodadas", "tabela": "Classificação", "playoffs": "Playoffs"}
const ICONES: Dictionary = {"rodadas": "calendar.png", "tabela": "table.png", "playoffs": "bracket.png"}
const POSICOES: Dictionary = {"topo": "Topo", "selva": "Selva", "meio": "Meio", "atirador": "Atirador", "suporte": "Suporte"}

var animar: bool = true
var _base: Control
var _conteudo: VBoxContainer
var _janela: ColorRect
var _caixa_janela: PanelContainer
var _cartao: PanelContainer
var _origem_cartao: Control
var _foco_janela: Control
var _rolagem: ScrollContainer
var _botao_voltar: Button
var _abas: Dictionary = {}
var _nivel: String
var _pagina: String = "rodadas"
var _rodada: int
var _equipe: String
var _perfil: String = "elenco"
var _liga: Dictionary
var _brasoes: Dictionary = {}
var _estreita: bool
var _largura: float
var _gravar_rolagem: bool


func preparar(ultimo_resultado: bool = false) -> void:
	_liga = Jogo.estado_liga()
	_nivel = str(_liga.get("nivel", "regional"))
	var ultimo: Dictionary = RESUMO.ultimo_resultado(_liga)
	_rodada = _rodada_atual()
	if ultimo_resultado and not ultimo.is_empty():
		_rodada = int(ultimo.get("rodada", _rodada))
		if not ultimo.has("rodada"):
			_pagina = "playoffs"
	elif str(_liga.get("fase", "pontos")) == "playoffs":
		_pagina = "playoffs"
	_equipe = _equipe_inicial()


func _ready() -> void:
	theme = V.TEMA.criar(true)
	var fundo: ColorRect = ColorRect.new()
	fundo.color = V.FUNDO
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_base = Control.new()
	_base.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_base)
	resized.connect(_ajustar)
	_ajustar()
	AudioUI.tocar(get_tree(), _nivel)
	if animar:
		Movimento.entrada(self, Movimento.TELA)


func _ajustar() -> void:
	if size.x < 1 or size.y < 1:
		return
	var proporcao: float = size.x / size.y
	var estreita: bool = proporcao < 1.35
	var largura: float = clampf(size.x / 1.2, 590.0, 1660.0)
	if estreita:
		largura = clampf(largura, 590.0, 780.0)
	var fator: float = size.x / largura
	_base.scale = Vector2(fator, fator)
	_base.size = size / fator
	if _conteudo == null or estreita != _estreita:
		_estreita = estreita
		_largura = largura
		_montar()
		_botao_voltar.grab_focus()
	else:
		_largura = largura
		if is_instance_valid(_caixa_janela):
			_fechar_janela()
		_fechar_cartao()


func _montar() -> void:
	_fechar_janela(false)
	_fechar_cartao()
	var anterior: int = 0
	if is_instance_valid(_rolagem):
		anterior = _rolagem.scroll_vertical if _gravar_rolagem else 0
		_base.remove_child(_rolagem)
		_rolagem.queue_free()
	_abas.clear()
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.follow_focus = true
	_rolagem.get_v_scroll_bar().value_changed.connect(func(_valor: float) -> void: _fechar_cartao())
	_base.add_child(_rolagem)
	_rolagem.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var estrutura: BoxContainer = V.linha(_rolagem, 0, _estreita)
	estrutura.size_flags_horizontal = SIZE_EXPAND_FILL
	estrutura.size_flags_vertical = SIZE_EXPAND_FILL
	_menu(estrutura)
	var miolo: BoxContainer = V.linha(V.painel(estrutura, V.FUNDO, V.FUNDO, 20), 16, true)
	miolo.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	_conteudo = miolo as VBoxContainer
	var barra: BoxContainer = V.linha(miolo)
	V.rotulo(barra, "Carreira  ›  Liga", 15, V.SUAVE, true)
	for nivel: String in ["regional", "nacional"]:
		var aba: Button = V.botao(barra, nivel.capitalize(), _trocar_nivel.bind(nivel), _nivel == nivel)
		_abas[nivel] = aba
	if not Jogo.estado_mundial().is_empty():
		V.botao(barra, "Mundial", abrir_mundial.emit).name = "AbrirMundial"
	_cabecalho(miolo)
	var quadros: BoxContainer = V.linha(miolo, 14, _estreita)
	var centro: PanelContainer = V.painel(quadros, V.PAINEL, V.BORDA, 16)
	centro.size_flags_horizontal = SIZE_EXPAND_FILL
	centro.size_flags_vertical = SIZE_SHRINK_BEGIN
	var corpo: BoxContainer = V.linha(centro, 10, true)
	if _liga.is_empty():
		V.rotulo(corpo, "Liga indisponível.", 20)
	else:
		match _pagina:
			"rodadas": _mostrar_rodadas(corpo)
			"tabela": _mostrar_tabela(corpo)
			"playoffs": _mostrar_playoffs(corpo)
		if not _equipe.is_empty():
			_mostrar_ficha(quadros)
	_rolagem.set_deferred("scroll_vertical", anterior)


func _menu(pai: Node) -> void:
	var trilho: PanelContainer = V.painel(pai, V.PAINEL, V.BORDA, 13)
	trilho.custom_minimum_size.x = 0 if _estreita else 178
	var margem: BoxContainer = V.linha(trilho, 13, true)
	var topo: BoxContainer = V.linha(margem, 10, not _estreita)
	_botao_voltar = V.botao(topo, "Voltar à sede", func() -> void: voltar.emit(), false, 14)
	_icone(_botao_voltar, "back.png", 17)
	var marca: BoxContainer = V.linha(topo, 2, true)
	V.rotulo(marca, "MOBA MANAGER", 17, V.MENTA)
	V.rotulo(marca, "CRYSTAL LEGENDS", 10, V.SUAVE)
	var navegacao: BoxContainer = V.linha(margem, 5, not _estreita)
	for id: String in PAGINAS:
		var acao: Button = V.botao(navegacao, PAGINAS[id], _trocar_pagina.bind(id), id == _pagina, 15)
		_icone(acao, ICONES[id], 19)
		_abas[id] = acao
	if not _estreita:
		var vazio: Control = Control.new()
		vazio.size_flags_vertical = SIZE_EXPAND_FILL
		margem.add_child(vazio)
		for time: Dictionary in Jogo.listar_times():
			if time.get("eh_jogador", false):
				var clube: BoxContainer = V.linha(margem)
				V.imagem(clube, _brasao(time), Vector2(38, 38))
				V.rotulo(clube, str(time["nome"]), 14, V.SUAVE, true)
				break


func _cabecalho(pai: Node) -> void:
	var nacional: bool = _nivel == "nacional"
	var borda: Color = Color("#626d91") if nacional else Color("#17305A")
	var painel: PanelContainer = V.painel(pai, Color("#081631"), borda, 0)
	painel.clip_contents = true
	var faixa: Control = Control.new()
	faixa.custom_minimum_size.y = 144 if _estreita else 174
	painel.add_child(faixa)
	var arena: TextureRect = V.imagem(faixa, ARENA, Vector2.ZERO)
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	arena.modulate = Color("#a0afd6") if nacional else Color.WHITE
	var sombra: ColorRect = ColorRect.new()
	sombra.color = Color("#141a38a9") if nacional else Color("#040a1670")
	sombra.mouse_filter = MOUSE_FILTER_IGNORE
	faixa.add_child(sombra)
	sombra.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var composicao: HBoxContainer = HBoxContainer.new()
	composicao.add_theme_constant_override("separation", 14)
	faixa.add_child(composicao)
	composicao.set_anchors_and_offsets_preset(PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 18)
	var texto: BoxContainer = V.linha(composicao, 4, true)
	texto.size_flags_vertical = SIZE_SHRINK_CENTER
	texto.size_flags_horizontal = SIZE_EXPAND_FILL
	var subtom: Color = V.AZUL if nacional else V.MENTA
	V.rotulo(texto, "ANO %d  ·  ETAPA %d" % [_liga.get("ano", 1), _liga.get("etapa", 1)], 14, subtom)
	var titulo: Label = V.rotulo(texto, "Liga " + _nivel.capitalize(), 39 if _estreita else V.TEMA.TITULO)
	titulo.theme_type_variation = "TituloTela"
	V.rotulo(texto, "%s  ·  %d rodadas" % [V.TITULOS.get(_liga.get("fase", "pontos"), ""), _liga.get("rodadas", 0)], 15, subtom)
	var premio: Dictionary = _liga.get("premios", {})
	if premio.is_empty():
		return
	var acao: Button = V.botao(composicao, "Premiação da etapa\n%s  ·  campeão" % V.moeda(premio["campeao"]), _mostrar_premio, false, 15)
	acao.name = "Premiacao"
	acao.icon = V.textura("icone_trofeu_%s.webp" % _nivel)
	acao.add_theme_constant_override("icon_max_width", 52)
	acao.add_theme_stylebox_override("normal", V.caixa(Color("#242c43") if nacional else Color("#342d21"), V.AZUL if nacional else Color("#a67e4a"), 9))
	acao.add_theme_color_override("font_color", V.OURO)
	acao.size_flags_vertical = SIZE_SHRINK_END


func _icone(botao: Button, arquivo: String, lado: int) -> void:
	botao.icon = V.textura(arquivo)
	botao.add_theme_constant_override("icon_max_width", lado)


func _brasao(time: Dictionary) -> Texture2D:
	var id: String = str(time.get("id", ""))
	if id.is_empty():
		return null
	if _brasoes.has(id):
		return _brasoes[id] as Texture2D
	var textura: Texture2D
	if time.get("eh_jogador", false):
		var imagem: Image = BANDEIRAS.decodificar(str(Jogo.resumo_carreira().get("bandeira_png", "")))
		textura = ImageTexture.create_from_image(imagem) if imagem else PADRAO
	else:
		textura = V.textura("clubes/%s.webp" % id)
	_brasoes[id] = textura
	return textura


func _time(pai: Node, time: Dictionary, invertido: bool = false, lado: int = 39) -> Button:
	var id: String = str(time.get("id", ""))
	var botao: Button = V.botao(pai, str(time.get("nome", "")), _trocar_equipe.bind(id), _equipe == id, 15)
	botao.name = "Clube_" + id
	botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.alignment = HORIZONTAL_ALIGNMENT_RIGHT if invertido else HORIZONTAL_ALIGNMENT_LEFT
	botao.icon_alignment = botao.alignment
	botao.icon = _brasao(time)
	if _equipe != id:
		botao.add_theme_stylebox_override("normal", V.caixa(Color.TRANSPARENT, Color.TRANSPARENT, 7))
	botao.add_theme_constant_override("icon_max_width", lado)
	botao.size_flags_horizontal = SIZE_EXPAND_FILL
	botao.accessibility_name = "Ver " + botao.text
	return botao


func _rodada_atual() -> int:
	var total: int = maxi(1, int(_liga.get("rodadas", 1)))
	var pendente: int = int(_liga.get("rodada_atual", 0))
	return clampi(pendente if pendente > 0 else total, 1, total)


func _equipe_inicial() -> String:
	var dados: Array = _liga.get("tabela", [])
	for linha: Dictionary in dados:
		if linha["time"].get("eh_jogador", false):
			return str(linha["id"])
	return str(dados[0]["id"]) if not dados.is_empty() else ""


func _jogos_da_rodada(numero: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for jogo: Dictionary in _liga.get("jogos", []):
		if int(jogo["rodada"]) == numero:
			lista.append(jogo)
	return lista


func _mostrar_rodadas(pai: BoxContainer) -> void:
	var jogos: Array[Dictionary] = _jogos_da_rodada(_rodada)
	var concluidos: int = 0
	for jogo: Dictionary in jogos:
		concluidos += int(jogo.get("jogado", false))
	var topo: BoxContainer = V.linha(pai)
	var titulos: BoxContainer = V.linha(topo, 3, true)
	titulos.size_flags_horizontal = SIZE_EXPAND_FILL
	V.rotulo(titulos, "Rodadas e resultados", 26)
	var estado: String = "%d partidas agendadas" % jogos.size()
	if concluidos > 0:
		estado = "%d de %d partidas concluídas" % [concluidos, jogos.size()] if concluidos < jogos.size() else "%d partidas concluídas" % concluidos
	V.rotulo(titulos, estado, 14, V.SUAVE)
	V.botao(topo, "Ir para a rodada atual", _selecionar_rodada.bind(_rodada_atual()), false, 13)
	var barra: BoxContainer = V.linha(V.painel(pai, Color("#071226"), V.BORDA, 8), 6)
	var anterior: Button = V.botao(barra, "", _selecionar_rodada.bind(_rodada - 1))
	_icone(anterior, "back.png", 17)
	anterior.accessibility_name = "Rodada anterior"
	anterior.disabled = _rodada <= 1
	var seletor: Button = V.botao(barra, "Rodada %d de %d  ⌄" % [_rodada, _liga.get("rodadas", 1)], _mostrar_seletor)
	seletor.name = "SeletorRodada"
	var proxima: Button = V.botao(barra, "", _selecionar_rodada.bind(_rodada + 1))
	_icone(proxima, "next.png", 17)
	proxima.accessibility_name = "Próxima rodada"
	proxima.disabled = _rodada >= int(_liga.get("rodadas", 1))
	if not jogos.is_empty():
		var data: Label = V.rotulo(barra, "%s · MD1" % V.dia(jogos[0]["dia"]), 13, V.SUAVE, true)
		data.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var titulo: Label = V.rotulo(pai, "Pontuação · Abates na partida" if concluidos else "Confrontos da rodada", 14, V.SUAVE)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for jogo: Dictionary in jogos:
		var a: Dictionary = jogo["a"]
		var b: Dictionary = jogo["b"]
		var minha: bool = a.get("eh_jogador", false) or b.get("eh_jogador", false)
		var linha: BoxContainer = V.linha(V.painel(pai, Color("#0f2a4a") if minha else Color("#081631"), Color("#4c8dff") if minha else V.BORDA, 6))
		_time(linha, a)
		var placar: Button = V.botao(linha, "", _mostrar_partida.bind(jogo))
		placar.custom_minimum_size = Vector2(176 if _estreita else 235, 57)
		placar.accessibility_name = "Detalhes de %s contra %s" % [a["nome"], b["nome"]]
		_placar_da_linha(placar, jogo)
		_time(linha, b, true)
	V.texto_longo(pai, "Selecione uma equipe para consultar a campanha.", 13)


func _placar_da_linha(botao: Button, jogo: Dictionary) -> void:
	var texto: BoxContainer = V.linha(botao, 1, true)
	texto.mouse_filter = MOUSE_FILTER_IGNORE
	texto.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 3)
	texto.alignment = BoxContainer.ALIGNMENT_CENTER
	var jogado: bool = jogo.get("jogado", false)
	var wo: bool = jogo.get("wo", false)
	var linha: String = _abates(jogo) if jogado else "Agendado"
	var numero: Label = V.rotulo(texto, "W.O." if wo else linha, 23 if jogado else 15, V.TEXTO if jogado else V.SUAVE)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if jogado:
		var nome: String = _vencedor(jogo, jogo["a"], jogo["b"])
		var detalhe: String = "Vitória: " + nome
		if not wo:
			detalhe = V.duracao(jogo.get("duracao", 0)) + " · " + detalhe
		var rotulo: Label = V.rotulo(texto, detalhe, 11 if _estreita else 12, V.MENTA, true)
		rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _vencedor(jogo: Dictionary, a: Dictionary, b: Dictionary) -> String:
	return str(a.get("nome", "")) if jogo["vencedor"] == a.get("id") else str(b.get("nome", ""))


func _abates(jogo: Dictionary) -> String:
	var contagem: Dictionary = jogo.get("abates", {})
	return "%d – %d" % [contagem.get("a", 0), contagem.get("b", 0)]


func _mostrar_tabela(pai: BoxContainer) -> void:
	var topo: BoxContainer = V.linha(pai)
	V.rotulo(topo, "Classificação", 26, V.TEXTO, true)
	V.botao(topo, "Regras de pontuação", _mostrar_regras, false, 14)
	var tabela: GridContainer = GridContainer.new()
	tabela.columns = 7
	tabela.add_theme_constant_override("h_separation", 8)
	tabela.add_theme_constant_override("v_separation", 5)
	pai.add_child(tabela)
	for coluna: String in ["#", "Equipe", "J", "V", "D", "Saldo", "Pts"]:
		if coluna == "Equipe":
			V.rotulo(tabela, coluna, 14, V.SUAVE, true)
		else:
			_celula(tabela, coluna, V.SUAVE)
	var nacional: bool = _nivel == "nacional"
	var dados: Array = _liga.get("tabela", [])
	var quedas: int = int(_liga.get("caem", 0))
	for fila: Dictionary in dados:
		var pos: int = fila["posicao"]
		var cor: Color = V.SUAVE
		if pos <= 4:
			cor = V.MENTA
		elif nacional and pos > dados.size() - quedas:
			cor = V.ALERTA
		_celula(tabela, "%dº" % pos, cor)
		_time(tabela, fila["time"], false, 32)
		for chave: String in ["jogos", "vitorias", "derrotas", "saldo", "pontos"]:
			var valor: int = fila[chave]
			_celula(tabela, str(valor) if chave != "saldo" or valor <= 0 else "+%d" % valor, V.MENTA if chave == "pontos" else V.TEXTO)
	if animar and not Movimento.reduzido():
		Movimento.entrada_lista(tabela.get_children(), 7)
	V.texto_longo(pai, "1º ao 4º · Vaga nos playoffs", 14, V.MENTA)
	if nacional and quedas > 0:
		V.texto_longo(pai, "Últimos %d · Rebaixamento" % quedas, 14, V.ALERTA)


func _celula(pai: Node, texto: String, cor: Color) -> void:
	var label: Label = V.rotulo(pai, texto, 15, cor)
	label.custom_minimum_size.x = 34
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _mostrar_playoffs(pai: BoxContainer) -> void:
	V.rotulo(pai, "Playoffs", 26)
	var series: Array = _liga.get("series", [])
	if series.is_empty():
		V.texto_longo(pai, "A chave é sorteada após a fase de pontos.", 15)
	var quadro: BoxContainer = V.linha(pai, 12, _estreita)
	var semis: BoxContainer = V.linha(quadro, 10, true)
	semis.size_flags_horizontal = SIZE_EXPAND_FILL
	var final: BoxContainer = V.linha(quadro, 10, true)
	final.size_flags_horizontal = SIZE_EXPAND_FILL
	final.size_flags_vertical = SIZE_SHRINK_CENTER
	var semifinais: Array[Dictionary] = []
	var serie_final: Dictionary = {}
	for serie: Dictionary in series:
		if serie["fase"] == "final":
			serie_final = serie
		else:
			semifinais.append(serie)
	for i: int in range(2):
		_serie(semis, "Semifinal %d" % (i + 1), semifinais[i] if i < semifinais.size() else {}, _liga.get("dia_semifinal", 0))
	_serie(final, "Final", serie_final, _liga.get("dia_final", 0))
	if _liga.get("fase") == "encerrada":
		var colocacao: Array = _liga.get("classificacao_final", [])
		if not colocacao.is_empty():
			V.texto_longo(pai, "Campeão · %s" % colocacao[0]["nome"], 17, V.OURO)


func _serie(pai: Node, titulo: String, serie: Dictionary, data: int) -> void:
	var corpo: BoxContainer = V.linha(V.painel(pai, Color("#081631"), V.BORDA, 10), 6, true)
	var cab: BoxContainer = V.linha(corpo)
	V.rotulo(cab, titulo, 17, V.TEXTO, true)
	var formato: String = V.formato_serie(serie)
	if not formato.is_empty():
		V.rotulo(cab, formato, 12, V.OURO)
	V.rotulo(cab, V.dia(data), 12, V.SUAVE)
	var pontos: Dictionary = serie.get("vitorias", {})
	for lado: String in ["a", "b"]:
		var time: Dictionary = serie.get(lado, {})
		if time.is_empty() or str(time.get("id", "")).is_empty():
			V.texto_longo(corpo, "Vencedor da semifinal %s" % ("1" if lado == "a" else "2") if titulo == "Final" else "A definir no sorteio", 14)
			continue
		var linha: BoxContainer = V.linha(corpo)
		_time(linha, time, false, 29)
		var cor: Color = V.MENTA if serie.get("vencedor", "") == time.get("id") else V.SUAVE
		_celula(linha, str(pontos.get(lado, 0)), cor)
	var botao: Button = V.botao(corpo, "Ver jogos da série", _mostrar_serie.bind(titulo, serie), false, 13)
	botao.disabled = serie.get("jogos", []).is_empty()


func _historico(time_id: String) -> Array[Dictionary]:
	var recentes: Array[Dictionary] = []
	for jogo: Dictionary in _liga.get("jogos", []):
		if jogo.get("jogado") and (jogo["a"]["id"] == time_id or jogo["b"]["id"] == time_id):
			recentes.append(jogo)
	for serie: Dictionary in _liga.get("series", []):
		if serie["a"]["id"] != time_id and serie["b"]["id"] != time_id:
			continue
		for jogo: Dictionary in serie["jogos"]:
			var item: Dictionary = jogo.duplicate()
			item.merge({"a": serie["a"], "b": serie["b"], "jogado": true})
			recentes.append(item)
	return recentes.slice(maxi(0, recentes.size() - 5))


func _mostrar_ficha(pai: BoxContainer) -> void:
	var fila: Dictionary = {}
	for item: Dictionary in _liga.get("tabela", []):
		if item["id"] == _equipe:
			fila = item
			break
	if fila.is_empty():
		return
	var time: Dictionary = fila["time"]
	var cor: Color = Color.from_string(str(time.get("cor", "")), V.MENTA).lightened(0.33)
	var painel: PanelContainer = V.painel(pai, Color("#081631"), Color("#17305a"), 14)
	painel.name = "FichaEquipe"
	painel.custom_minimum_size.x = 0 if _estreita else 292
	painel.size_flags_vertical = SIZE_SHRINK_BEGIN
	var corpo: BoxContainer = V.linha(painel, 10, true)
	var cab: BoxContainer = V.linha(V.painel(corpo, V.PAINEL.lerp(cor, 0.10), V.BORDA.lerp(cor, 0.55), 8), 5, true)
	var topo: BoxContainer = V.linha(cab)
	V.rotulo(topo, "Ficha da equipe", 14, V.SUAVE, true)
	var fechar: Button = V.botao(topo, "×", _trocar_equipe.bind(""), false, 18)
	fechar.accessibility_name = "Fechar ficha"
	fechar.custom_minimum_size.y = 30
	var identidade: BoxContainer = V.linha(cab, 7)
	V.imagem(identidade, _brasao(time), Vector2(63, 63))
	var titulos: BoxContainer = V.linha(identidade, 3, true)
	titulos.size_flags_horizontal = SIZE_EXPAND_FILL
	titulos.size_flags_vertical = SIZE_SHRINK_CENTER
	V.rotulo(titulos, "Liga " + _nivel.capitalize(), 12, cor)
	var nome: Label = V.texto_longo(titulos, time["nome"], 21, V.TEXTO)
	nome.name = "NomeEquipe"
	var medida: BoxContainer = V.linha(V.painel(corpo, Color("#071226"), V.BORDA, 7), 8)
	_metrica(medida, "Posição", "%dº" % fila["posicao"], V.TEXTO)
	_metrica(medida, "Pontuação", "%d pts" % fila["pontos"], cor)
	_metrica(medida, "Vitórias–derrotas", "%d–%d" % [fila["vitorias"], fila["derrotas"]], V.TEXTO)
	var desempenho: BoxContainer = V.linha(V.painel(corpo, Color("#071226"), V.BORDA, 8), 5, true)
	var jogos: int = fila["jogos"]
	var vitorias: int = fila["vitorias"]
	var percentual: int = roundi(vitorias * 100.0 / jogos) if jogos > 0 else 0
	_estatistica(desempenho, "Aproveitamento", "%d%%" % percentual if jogos > 0 else "—", V.MENTA)
	var barra: ProgressBar = ProgressBar.new()
	barra.value = percentual
	barra.show_percentage = false
	barra.custom_minimum_size.y = 7
	barra.add_theme_stylebox_override("background", V.caixa(Color("#17305a")))
	barra.add_theme_stylebox_override("fill", V.caixa(V.MENTA.darkened(0.18)))
	desempenho.add_child(barra)
	V.rotulo(desempenho, "%d de %d partidas vencidas" % [vitorias, jogos], 12, V.SUAVE)
	V.rotulo(corpo, "Últimos 5 jogos", 15)
	var recentes: Array[Dictionary] = _historico(_equipe)
	var forma: BoxContainer = V.linha(corpo, 6)
	if recentes.is_empty():
		V.texto_longo(forma, "Sem partidas disputadas.", 13)
	for jogo: Dictionary in recentes:
		_marca_resultado(forma, jogo)
	corpo.add_child(HSeparator.new())
	_estatistica(corpo, "Abates/mortes", "%d / %d" % [fila["abates"], fila["abates_sofridos"]])
	corpo.add_child(HSeparator.new())
	V.rotulo(corpo, "Próximo confronto", 14, V.SUAVE)
	_proximo_confronto(corpo)
	V.botao(corpo, "Ver equipe  ›", _abrir_perfil, false, 15)


func _metrica(pai: BoxContainer, titulo: String, valor: String, cor: Color) -> void:
	var coluna: BoxContainer = V.linha(pai, 4, true)
	coluna.size_flags_horizontal = SIZE_EXPAND_FILL
	var nome: Label = V.rotulo(coluna, titulo, 11, V.SUAVE)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var numero: Label = V.rotulo(coluna, valor, 21, cor)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _estatistica(pai: BoxContainer, titulo: String, valor: String, cor: Color = V.TEXTO) -> void:
	var linha: BoxContainer = V.linha(pai)
	V.rotulo(linha, titulo, 14, V.SUAVE, true)
	V.rotulo(linha, valor, 15, cor)


func _proximo_confronto(pai: BoxContainer) -> void:
	var jogos: Array = _liga.get("jogos", []).duplicate()
	jogos.append_array(_liga.get("series", []))
	for jogo: Dictionary in jogos:
		var a: Dictionary = jogo["a"]
		var b: Dictionary = jogo["b"]
		if jogo.get("jogado", false) or not str(jogo.get("vencedor", "")).is_empty():
			continue
		if a["id"] != _equipe and b["id"] != _equipe:
			continue
		var rival: Dictionary = b if a["id"] == _equipe else a
		var linha: BoxContainer = V.linha(pai, 4)
		V.imagem(linha, _brasao(rival), Vector2(22, 22))
		V.rotulo(linha, str(rival["nome"]), 13, V.TEXTO, true)
		V.rotulo(linha, V.dia(jogo["dia"]), 11, V.SUAVE)
		return
	V.texto_longo(pai, "Sem jogo marcado.", 13)


func _marca_resultado(pai: BoxContainer, jogo: Dictionary) -> void:
	var venceu: bool = str(jogo["vencedor"]) == _equipe
	var primeiro: bool = str(jogo["a"]["id"]) == _equipe
	var meu: Dictionary = jogo["a"] if primeiro else jogo["b"]
	var rival: Dictionary = jogo["b"] if primeiro else jogo["a"]
	var contagem: Dictionary = jogo.get("abates", {})
	var a: int = contagem.get("a" if primeiro else "b", 0)
	var b: int = contagem.get("b" if primeiro else "a", 0)
	var placar: String = "W.O." if jogo.get("wo", false) else "%d – %d" % [a, b]
	var botao: Button = V.botao(pai, "V" if venceu else "D", func() -> void: pass, false, 14)
	botao.name = "Resultado"
	botao.custom_minimum_size = Vector2(38, 33)
	var borda: Color = Color("#355d97") if venceu else Color("#775045")
	botao.add_theme_stylebox_override("normal", V.caixa(Color("#1e5fb8") if venceu else Color("#352922"), borda, 5))
	botao.add_theme_stylebox_override("hover", V.caixa(V.PAINEL.lerp(borda, 0.47), V.MENTA if venceu else V.ALERTA, 5))
	botao.add_theme_color_override("font_color", V.MENTA if venceu else V.ALERTA)
	botao.accessibility_name = "%s contra %s, %s" % ["Vitória" if venceu else "Derrota", rival["nome"], placar]
	var abrir: Callable = _mostrar_cartao.bind(botao, meu, rival, placar, venceu)
	botao.mouse_entered.connect(abrir)
	botao.focus_entered.connect(abrir)
	botao.mouse_exited.connect(func() -> void:
		if _origem_cartao == botao and not botao.has_focus():
			_fechar_cartao())
	botao.focus_exited.connect(func() -> void:
		if _origem_cartao == botao and not botao.get_global_rect().has_point(get_global_mouse_position()):
			_fechar_cartao())
	botao.pressed.connect(abrir)


func _mostrar_cartao(botao: Control, meu: Dictionary, rival: Dictionary, placar: String, venceu: bool) -> void:
	if _origem_cartao == botao or is_instance_valid(_caixa_janela):
		return
	_fechar_cartao()
	_origem_cartao = botao
	_cartao = V.painel(_base, Color("#0b1b35"), Color("#6fb6ff") if venceu else Color("#957469"), 12)
	_cartao.name = "PlacarRecente"
	_cartao.custom_minimum_size = Vector2(128, 128)
	_cartao.z_index = 4
	var estilo: StyleBoxFlat = _cartao.get_theme_stylebox("panel").duplicate()
	estilo.shadow_color = Color("#050b08bd")
	estilo.shadow_size = 11
	estilo.shadow_offset = Vector2(0, 4)
	_cartao.add_theme_stylebox_override("panel", estilo)
	var corpo: BoxContainer = V.linha(_cartao, 10, true)
	corpo.alignment = BoxContainer.ALIGNMENT_CENTER
	var emblemas: BoxContainer = V.linha(corpo, 10)
	emblemas.alignment = BoxContainer.ALIGNMENT_CENTER
	V.imagem(emblemas, _brasao(meu), Vector2(42, 42))
	V.imagem(emblemas, _brasao(rival), Vector2(42, 42))
	var numero: Label = V.rotulo(corpo, placar, 24)
	numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for elemento: Control in [_cartao, corpo, emblemas]:
		elemento.mouse_filter = MOUSE_FILTER_IGNORE
	_posicionar_cartao(_cartao, botao)
	_posicionar_cartao.call_deferred(_cartao, botao)
	if animar:
		Movimento.entrada(_cartao, Movimento.BOTAO)


func _posicionar_cartao(painel: PanelContainer, botao: Control) -> void:
	if painel != _cartao or not is_instance_valid(botao):
		return
	var centro: Vector2 = _base.get_global_transform().affine_inverse() * botao.get_global_rect().get_center()
	var abaixo: float = centro.y + botao.size.y * 0.5 + 7
	var esquerda: float = centro.x - botao.size.x / 2.0 - 136.0
	if esquerda >= 6:
		painel.position = Vector2(esquerda, clampf(centro.y - 64, 6, maxf(6, _base.size.y - 134)))
	else:
		painel.position = Vector2(clampf(centro.x - 64, 6, _base.size.x - 134), abaixo if abaixo + 134 < _base.size.y else maxf(6, centro.y - botao.size.y * 0.5 - 135))


func _fechar_cartao() -> void:
	if is_instance_valid(_cartao):
		_cartao.hide()
		_cartao.queue_free()
	_cartao = null
	_origem_cartao = null


func _input(evento: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if evento.is_action_pressed("ui_cancel"):
		if is_instance_valid(_caixa_janela):
			_fechar_janela()
		elif is_instance_valid(_cartao):
			_fechar_cartao()
		else:
			voltar.emit()
		get_viewport().set_input_as_handled()
	if is_instance_valid(_cartao) and evento is InputEventMouseButton and evento.pressed:
		if not _origem_cartao.get_global_rect().has_point(evento.position):
			_fechar_cartao()


func _trocar_nivel(nivel: String) -> void:
	if _nivel == nivel:
		return
	_nivel = nivel
	AudioUI.tocar(get_tree(), _nivel)
	_liga = Jogo.estado_liga(_nivel)
	_rodada = _rodada_atual()
	_equipe = _equipe_inicial()
	_montar()
	(_abas[nivel] as Button).grab_focus()


func _trocar_pagina(pagina: String) -> void:
	_pagina = pagina
	_montar()
	(_abas[pagina] as Button).grab_focus()


func _trocar_equipe(equipe: String) -> void:
	_equipe = equipe
	_gravar_rolagem = true
	_montar()
	_gravar_rolagem = false
	if _estreita and not equipe.is_empty():
		var painel: Control = _conteudo.find_child("FichaEquipe", true, false) as Control
		if painel:
			_rolagem.ensure_control_visible.call_deferred(painel)
	elif not equipe.is_empty():
		var escolhido: Button = _conteudo.find_child("Clube_" + equipe, true, false) as Button
		if escolhido:
			escolhido.grab_focus()
	else:
		(_abas[_pagina] as Button).grab_focus()


func _selecionar_rodada(numero: int) -> void:
	if numero < 1 or numero > int(_liga.get("rodadas", 0)):
		return
	_rodada = numero
	_gravar_rolagem = true
	_montar()
	_gravar_rolagem = false
	var seletor: Button = _conteudo.find_child("SeletorRodada", true, false) as Button
	seletor.grab_focus()


func _dialogo(titulo: String, largura: int = 456, ancora: Control = null) -> VBoxContainer:
	_fechar_cartao()
	var aberta: bool = is_instance_valid(_caixa_janela)
	if not aberta:
		AudioUI.tocar(get_tree(), "janela")
		_foco_janela = ancora if ancora else get_viewport().gui_get_focus_owner()
	_fechar_janela(false)
	_janela = ColorRect.new()
	_janela.name = "SobreposicaoLiga"
	_janela.color = Color.TRANSPARENT if ancora else Color("#050d0ac6")
	_base.add_child(_janela)
	_janela.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_janela.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			_fechar_janela())
	_caixa_janela = V.painel(_janela, Color("#081631"), Color("#17305a"), 16)
	_caixa_janela.add_theme_stylebox_override("panel", V.TEMA.janela())
	_caixa_janela.name = "JanelaLiga"
	var area: ScrollContainer = ScrollContainer.new()
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.follow_focus = true
	area.custom_minimum_size.x = minf(largura, _base.size.x - 46)
	_caixa_janela.add_child(area)
	var corpo: VBoxContainer = V.linha(area, 10, true) as VBoxContainer
	corpo.size_flags_horizontal = SIZE_EXPAND_FILL
	var topo: BoxContainer = V.linha(corpo, 8)
	V.rotulo(topo, titulo, 24, V.TEXTO, true)
	var fechar: Button = V.botao(topo, "×", _fechar_janela, false, 19)
	fechar.accessibility_name = "Fechar " + titulo.to_lower()
	fechar.grab_focus()
	_posicionar_janela.call_deferred(_caixa_janela, area, corpo, ancora)
	if animar:
		_caixa_janela.modulate.a = 0.18
		_animar_janela.call_deferred(_caixa_janela, ancora)
	return corpo


func _animar_janela(janela: PanelContainer, ancora: Control) -> void:
	if janela != _caixa_janela:
		return
	var origem: Vector2 = janela.size / 2.0
	if is_instance_valid(ancora):
		origem = janela.get_global_transform().affine_inverse() * ancora.get_global_rect().get_center()
	Movimento.entrada(janela, Movimento.PAINEL, origem)


func _posicionar_janela(caixa: PanelContainer, area: ScrollContainer, corpo: VBoxContainer, controle: Control) -> void:
	if caixa != _caixa_janela:
		return
	area.custom_minimum_size.y = minf(corpo.get_combined_minimum_size().y + 4, _base.size.y - 60)
	caixa.reset_size()
	caixa.position = (_base.size - caixa.size) * 0.5
	if is_instance_valid(controle):
		var ancora: Vector2 = _base.get_global_transform().affine_inverse() * controle.get_global_rect().position
		caixa.position.x = clampf(ancora.x, 8, _base.size.x - caixa.size.x - 8)
		var abaixo: float = ancora.y + controle.size.y + 8
		caixa.position.y = abaixo if abaixo + caixa.size.y + 8 <= _base.size.y else maxf(8, ancora.y - caixa.size.y - 8)


func _fechar_janela(restaurar: bool = true) -> void:
	if is_instance_valid(_janela):
		_janela.hide()
		_janela.queue_free()
	_janela = null
	_caixa_janela = null
	if restaurar and is_instance_valid(_foco_janela):
		_foco_janela.grab_focus()
		_foco_janela = null


func _mostrar_seletor() -> void:
	var ancora: Button = _conteudo.find_child("SeletorRodada", true, false) as Button
	var corpo: BoxContainer = _dialogo("Rodadas da etapa", 426, ancora)
	var grade: GridContainer = GridContainer.new()
	grade.columns = 7
	grade.add_theme_constant_override("h_separation", 5)
	grade.add_theme_constant_override("v_separation", 5)
	corpo.add_child(grade)
	var data: Label = Label.new()
	var escolhido: Button
	for numero: int in range(1, int(_liga.get("rodadas", 0)) + 1):
		var partidas: Array[Dictionary] = _jogos_da_rodada(numero)
		var concluida: bool = not partidas.is_empty() and partidas.all(func(jogo: Dictionary) -> bool: return jogo.get("jogado", false))
		var atual: bool = numero == int(_liga.get("rodada_atual", 0))
		var estado: String = "Atual" if atual else ("Concluída" if concluida else "Agendada")
		var resumo: String = "Rodada %d · %s · %s" % [numero, V.dia(partidas[0]["dia"]) if not partidas.is_empty() else "", estado]
		var acao: Button = V.botao(grade, "%02d\n%s" % [numero, "◆" if atual else ("✓" if concluida else "○")],
			_selecionar_rodada.bind(numero), numero == _rodada, 15)
		acao.name = "Rodada%d" % numero
		acao.custom_minimum_size = Vector2(48, 45)
		acao.size_flags_horizontal = SIZE_EXPAND_FILL
		acao.accessibility_name = resumo
		acao.mouse_entered.connect(func() -> void: data.text = resumo)
		acao.focus_entered.connect(func() -> void: data.text = resumo)
		if numero == _rodada:
			escolhido = acao
			data.text = resumo
	V.rotulo(corpo, "✓ Concluída     ◆ Atual     ○ Agendada", 13, V.SUAVE)
	var rodape: BoxContainer = V.linha(corpo, 6)
	_animacao_atlas(rodape, CRISTAL, Vector2(100, 100), Vector2(31, 31), 0.48)
	data.add_theme_font_size_override("font_size", 13)
	data.add_theme_color_override("font_color", V.SUAVE)
	rodape.add_child(data)
	if escolhido:
		escolhido.grab_focus()


func _mostrar_regras() -> void:
	var corpo: BoxContainer = _dialogo("Regras de pontuação")
	_estatistica(corpo, "Vitória", "5 pontos", V.OURO)
	_estatistica(corpo, "Derrota", "0 pontos", V.OURO)
	corpo.add_child(HSeparator.new())
	V.rotulo(corpo, "Quando os times empatam em pontos", 16)
	for criterio: String in ["1. Confronto direto entre os times empatados",
			"2. Saldo de abates da etapa", "3. Menor duração média nas vitórias"]:
		V.texto_longo(corpo, criterio, 15)


func _mostrar_premio() -> void:
	var nacional: bool = _nivel == "nacional"
	var premio: Dictionary = _liga.get("premios", {})
	var corpo: BoxContainer = _dialogo("Premiação da etapa", 435)
	V.TEMA.moldura(_caixa_janela)
	V.rotulo(corpo, "Liga " + _nivel.capitalize(), 15, V.AZUL if nacional else V.MENTA)
	var fundo: Color = Color("#273451") if nacional else Color("#3a3021")
	var palco: BoxContainer = V.linha(V.painel(corpo, fundo, V.AZUL if nacional else Color("#86724a"), 3), 2, true)
	_animacao_atlas(palco, V.textura("trofeu_%s.webp" % _nivel), Vector2(224, 196),
		Vector2(243, 211) if nacional else Vector2(222, 194), 0.88 if nacional else 0.72)
	var nome: Label = V.rotulo(palco, "Troféu da Liga Nacional" if nacional else "Taça da Liga Regional", 13, V.AZUL if nacional else V.OURO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_estatistica(corpo, "Campeão", V.moeda(premio["campeao"]), V.OURO)
	_estatistica(corpo, "Vice-campeão", V.moeda(premio["vice"]), V.OURO)
	var colocacao: Array = _liga.get("classificacao_final", [])
	if colocacao.size() >= 2:
		V.texto_longo(corpo, "Campeão · %s\nVice-campeão · %s" % [colocacao[0]["nome"], colocacao[1]["nome"]], 14)
	var vagas: int = int(_liga.get("caem" if nacional else "sobem", 0))
	if vagas > 0:
		var nota: String = "%d equipes da fase de pontos caem para a Liga Regional." if nacional else "%d equipes conquistam o acesso à Liga Nacional."
		V.texto_longo(corpo, nota % vagas, 14)


func _animacao_atlas(pai: Node, textura: Texture2D, quadro: Vector2, tamanho: Vector2, tempo: float) -> void:
	var atlas: AtlasTexture = AtlasTexture.new()
	atlas.atlas = textura
	atlas.filter_clip = true
	var imagem: TextureRect = V.imagem(pai, atlas, tamanho)
	imagem.name = "ArteAnimada"
	imagem.size_flags_horizontal = SIZE_SHRINK_CENTER
	var definir_quadro: Callable = func(i: float) -> void:
		var indice: int = floori(i)
		atlas.region = Rect2(Vector2(indice % 4, floori(indice / 4.0)) * quadro, quadro)
	definir_quadro.call(0.0 if animar else 15.0)
	if animar:
		imagem.create_tween().tween_method(definir_quadro, 0.0, 15.0, tempo)


func _mostrar_partida(jogo: Dictionary) -> void:
	var corpo: BoxContainer = _dialogo("Detalhes da partida")
	var a: Dictionary = jogo["a"]
	var b: Dictionary = jogo["b"]
	V.rotulo(corpo, "Rodada %d · %s" % [jogo["rodada"], V.dia(jogo["dia"])], 14, V.SUAVE)
	var linha: BoxContainer = V.linha(corpo, 8)
	_equipe_no_placar(linha, a)
	V.rotulo(linha, _abates(jogo) if jogo.get("jogado", false) and not jogo.get("wo", false) else ("W.O." if jogo.get("wo", false) else "×"), 24)
	_equipe_no_placar(linha, b)
	if not jogo.get("jogado", false):
		V.rotulo(corpo, "Partida agendada", 15, V.SUAVE)
		return
	V.texto_longo(corpo, "Vitória: " + _vencedor(jogo, a, b), 16, V.MENTA)
	if not jogo.get("wo", false):
		V.rotulo(corpo, "Duração · " + V.duracao(jogo["duracao"]), 14, V.SUAVE)


func _equipe_no_placar(pai: BoxContainer, time: Dictionary) -> void:
	var coluna: BoxContainer = V.linha(pai, 5, true)
	coluna.size_flags_horizontal = SIZE_EXPAND_FILL
	var brasao: TextureRect = V.imagem(coluna, _brasao(time), Vector2(56, 56))
	brasao.size_flags_horizontal = SIZE_SHRINK_CENTER
	var nome: Label = V.texto_longo(coluna, time["nome"], 14, V.TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _mostrar_serie(titulo: String, serie: Dictionary) -> void:
	var formato: String = V.formato_serie(serie)
	var corpo: BoxContainer = _dialogo(titulo if formato.is_empty() else "%s · %s" % [titulo, formato], 480)
	var a: Dictionary = serie["a"]
	var b: Dictionary = serie["b"]
	var resultado: Dictionary = serie["vitorias"]
	var linha: BoxContainer = V.linha(corpo)
	_equipe_no_placar(linha, a)
	V.rotulo(linha, "%d – %d" % [resultado["a"], resultado["b"]], 25)
	_equipe_no_placar(linha, b)
	for i: int in range(serie["jogos"].size()):
		var jogo: Dictionary = serie["jogos"][i]
		_estatistica(corpo, "Jogo %d  ·  %s" % [i + 1, _abates(jogo)], _vencedor(jogo, a, b), V.MENTA)


func _abrir_perfil() -> void:
	_perfil = "elenco"
	_mostrar_perfil(_perfil)


func _mostrar_perfil(aba: String) -> void:
	_perfil = aba
	var time: Dictionary = Jogo.detalhe_time(_equipe)
	if time.is_empty():
		return
	var corpo: BoxContainer = _dialogo(time["nome"])
	var identidade: BoxContainer = V.linha(corpo)
	V.imagem(identidade, _brasao(time), Vector2(49, 49))
	V.rotulo(identidade, "Liga " + _nivel.capitalize(), 16, V.SUAVE)
	var abas: BoxContainer = V.linha(corpo)
	for id: String in ["elenco", "tecnico", "historico"]:
		var rotulo: String = {"elenco": "Elenco", "tecnico": "Técnico", "historico": "Histórico"}[id]
		V.botao(abas, rotulo, _mostrar_perfil.bind(id), _perfil == id, 14).size_flags_horizontal = SIZE_EXPAND_FILL
	match _perfil:
		"elenco":
			if time["elenco"].is_empty():
				V.rotulo(corpo, "Sem jogadores no elenco.", 15, V.SUAVE)
			for jogador: Dictionary in time["elenco"]:
				var funcao: String = POSICOES.get(jogador["posicao_titular"], "Reserva")
				_estatistica(corpo, funcao, jogador["apelido"])
		"tecnico":
			V.texto_longo(corpo, time["tecnico_nome"] if not str(time["tecnico_nome"]).is_empty() else "Vaga aberta", 17, V.TEXTO)
		"historico":
			if time["historico"].is_empty():
				V.rotulo(corpo, "Nenhuma etapa concluída.", 15, V.SUAVE)
			for etapa: Dictionary in time["historico"]:
				_estatistica(corpo, "Ano %d · Etapa %d · %s" % [etapa["ano"], etapa["etapa"], str(etapa["liga"]).capitalize()], "%dº" % etapa["posicao"])
