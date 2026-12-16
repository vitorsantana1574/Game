extends Control
## Exibe o Mundial a partir das séries e das campanhas entregues pela carreira.

signal voltar

const V = preload("res://ui/componentes/estilo_liga.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const Bandeiras = preload("res://ui/componentes/bandeira_da_carreira.gd")
const Retratos = preload("res://ui/componentes/retrato_pessoa.gd")
const ARENA: Texture2D = preload("res://assets/sprites/liga/arena.webp")
const PADRAO: Texture2D = preload("res://assets/sprites/liga/clubes/bandeira_padrao.webp")
const PRISMA: Color = Color("#c0b4ff")
const BORDA: Color = Color("#413d6b")
const PAINEL: Color = Color("#11182e")
const FASES: Dictionary = {"play_in": "Play-in", "suica": "Fase suíça", "mata_mata": "Mata-mata", "encerrada": "Encerrado",
	"quartas": "Quartas de final", "semifinal": "Semifinais", "final": "Final"}
const ABAS: Dictionary = {"play_in": "Play-in", "suica": "Fase suíça", "mata_mata": "Mata-mata",
	"lideres": "Líderes", "regioes": "Regiões", "historico": "Histórico", "premios": "Premiação"}
const COLOCACOES: Dictionary = {"campeao": "Campeão", "vice": "Vice-campeão", "semifinal": "Semifinal",
	"quartas": "Quartas de final", "suica": "Fase suíça", "play_in": "Play-in"}
const NIVEIS: Dictionary = {"sua": "Sua região", "forte": "Forte", "media": "Média", "fraca": "Fraca"}
const POSICOES: Array[String] = ["topo", "selva", "meio", "atirador", "suporte"]

var pagina_inicial: String
var serie_inicial: Dictionary
var _pagina: String
var _mundial: Dictionary
var _times: Dictionary
var _brasoes: Dictionary
var _ano_historico: int
var _rodada: int
var _detalhes: Array[Dictionary] = []
var _rolagem: ScrollContainer
var _conteudo: BoxContainer
var _topo: BoxContainer
var _navegacao: HFlowContainer
var _voltar: Button
var _rolagem_retorno: int
var _atualizacao_pendente: bool


func _ready() -> void:
	theme = Tema.criar(true)
	var fundo: ColorRect = ColorRect.new()
	fundo.color = Color("#060b18")
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_rolagem = ScrollContainer.new()
	_rolagem.follow_focus = true
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_rolagem)
	_rolagem.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var margem: MarginContainer = MarginContainer.new()
	margem.size_flags_horizontal = SIZE_EXPAND_FILL
	for lado: String in ["top", "bottom", "left", "right"]:
		margem.add_theme_constant_override("margin_" + lado, 22)
	_rolagem.add_child(margem)
	var coluna: BoxContainer = V.linha(margem, 14, true)
	_topo = V.linha(coluna, 0, true)
	_navegacao = HFlowContainer.new()
	_navegacao.add_theme_constant_override("h_separation", 7)
	_navegacao.add_theme_constant_override("v_separation", 7)
	coluna.add_child(_navegacao)
	_conteudo = V.linha(coluna, 14, true)
	_ler_mundial()
	var fase: String = _mundial.get("fase", "")
	_pagina = pagina_inicial if ABAS.has(pagina_inicial) else ("historico" if fase == "encerrada" else fase)
	if _pagina.is_empty():
		_pagina = "regioes"
	if not serie_inicial.get("jogos", []).is_empty():
		if _pagina == "suica":
			for serie: Dictionary in _mundial["suica"]:
				if serie["dia"] == serie_inicial["dia"] and serie["a"]["id"] == serie_inicial["a"]["id"] and serie["b"]["id"] == serie_inicial["b"]["id"]:
					_rodada = int(serie["info"]["rodada"])
					break
		_detalhes.append({"tipo": "serie", "serie": serie_inicial, "titulo": "Último confronto"})
	Eventos.mundial_definido.connect(_ao_mudar)
	Eventos.mundial_fase.connect(_ao_mudar)
	Eventos.mundial_encerrado.connect(_ao_mudar)
	Eventos.serie_encerrada.connect(_ao_mudar)
	Eventos.dia_avancou.connect(_ao_mudar)
	_montar()
	_voltar.grab_focus()


func _ler_mundial() -> void:
	_mundial = Jogo.estado_mundial()
	_times.clear()
	for time: Dictionary in _mundial.get("times", []):
		_times[time["id"]] = time


func _ao_mudar(_dados: Variant) -> void:
	if not _atualizacao_pendente:
		_atualizacao_pendente = true
		_atualizar.call_deferred()


func _atualizar() -> void:
	_atualizacao_pendente = false
	if not is_visible_in_tree():
		return
	var posicao: int = _rolagem.scroll_vertical
	_ler_mundial()
	_montar()
	_rolagem.set_deferred("scroll_vertical", posicao)


func _montar() -> void:
	_limpar(_topo)
	_limpar(_navegacao)
	_limpar(_conteudo)
	_cabecalho()
	for id: String in ABAS:
		var aba: Button = V.botao(_navegacao, ABAS[id], _trocar_aba.bind(id), id == _pagina and _detalhes.is_empty(), 15)
		aba.name = "Aba_" + id
	if not _detalhes.is_empty():
		var detalhe: Dictionary = _detalhes.back()
		if detalhe["tipo"] == "time":
			_ficha_equipe(detalhe["id"])
		else:
			_detalhes_serie(detalhe["serie"], detalhe["titulo"])
		return
	match _pagina:
		"play_in": _play_in()
		"suica": _suica()
		"mata_mata": _mata_mata()
		"lideres": _lideres()
		"regioes": _regioes()
		"historico": _historico()
		"premios": _premios()


func _cabecalho() -> void:
	var painel: PanelContainer = V.painel(_topo, PAINEL, BORDA, 0)
	painel.clip_contents = true
	var palco: Control = Control.new()
	palco.custom_minimum_size.y = 142
	painel.add_child(palco)
	var arena: TextureRect = V.imagem(palco, ARENA, Vector2.ZERO)
	arena.modulate = Color("#a19de4")
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var gradiente: GradientTexture2D = GradientTexture2D.new()
	gradiente.gradient = Gradient.new()
	gradiente.gradient.colors = PackedColorArray([Color("#11172df4"), Color("#322154ab"), Color("#11334fc2")])
	gradiente.gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var cobertura: TextureRect = V.imagem(palco, gradiente, Vector2.ZERO)
	cobertura.stretch_mode = TextureRect.STRETCH_SCALE
	cobertura.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var textos: BoxContainer = V.linha(palco, 3, true)
	textos.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 14)
	var linha: BoxContainer = V.linha(textos, 12)
	_voltar = V.botao(linha, "Voltar", _retornar, false, 14)
	_voltar.name = "VoltarMundial"
	var ano: String = "ANO %d  ·  %s" % [_mundial["ano"], FASES.get(_mundial["fase"], "")] if not _mundial.is_empty() else "CRYSTAL LEGENDS"
	V.rotulo(linha, ano, 14, PRISMA, true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	V.rotulo(textos, "Mundial", 43, Tema.TEXTO)
	if not _mundial.is_empty():
		var seu: Dictionary = _mundial["seu_time"]
		var estado: String = "Sua equipe não se classificou"
		if seu["classificado"]:
			var situacao: String = seu["situacao"]
			estado = "Sua equipe · " + COLOCACOES.get(situacao, situacao)
			if situacao == "ativo":
				if _mundial["fase"] == "play_in":
					estado = "Sua equipe · Classificada para a fase suíça"
				elif int(seu["campanha"]["v"]) == 3:
					estado = "Sua equipe · Classificada para o mata-mata · %s" % _campanha(seu["campanha"])
				else:
					estado = "Sua equipe · %s" % _campanha(seu["campanha"])
		V.texto_longo(textos, estado, 16, Tema.VERDE if seu["classificado"] else Tema.SUAVE)


func _trocar_aba(id: String) -> void:
	_pagina = id
	_detalhes.clear()
	_montar()
	_rolagem.set_deferred("scroll_vertical", 0)
	var aba: Button = _navegacao.get_node("Aba_" + id) as Button
	aba.grab_focus()


func _retornar() -> void:
	if _detalhes.is_empty():
		voltar.emit()
		return
	_detalhes.pop_back()
	_montar()
	_rolagem.set_deferred("scroll_vertical", _rolagem_retorno if _detalhes.is_empty() else 0)


func _abrir_detalhe(detalhe: Dictionary) -> void:
	if _detalhes.is_empty():
		_rolagem_retorno = _rolagem.scroll_vertical
	_detalhes.append(detalhe)
	_montar()
	_rolagem.set_deferred("scroll_vertical", 0)
	_voltar.grab_focus()


func _play_in() -> void:
	_secao("Play-in", "Dois grupos em dupla eliminação. Duas vitórias garantem a vaga na fase suíça.")
	var grupos: Dictionary = _mundial.get("grupos_play_in", {})
	if grupos.is_empty():
		_vazio("Os grupos aparecem quando o Mundial for definido.")
		return
	var grade: GridContainer = _grade(_conteudo, 2, 370)
	for id: String in grupos:
		var coluna: BoxContainer = _cartao(grade, "Grupo " + id)
		var series: Array = _mundial["play_in"].filter(func(serie: Dictionary) -> bool: return serie["info"]["grupo"] == id)
		var avancaram: Array[String] = []
		for serie: Dictionary in series:
			var vencedor: String = serie["vencedor"]
			if serie["info"]["jogo"] in ["vencedores", "decisiva"] and not vencedor.is_empty():
				avancaram.append(vencedor)
		for time_id: String in grupos[id]:
			var time: Dictionary = _times[time_id]
			var linha: BoxContainer = V.linha(coluna, 8)
			_botao_time(linha, time)
			var situacao: String = str(time["situacao"])
			if situacao == "play_in":
				_rotulo_central(linha, "Eliminado", 13, Tema.PERIGO)
			elif time_id in avancaram:
				_rotulo_central(linha, "Avançou", 13, Tema.VERDE)
		coluna.add_child(HSeparator.new())
		var nomes: Dictionary = {"abertura": "Abertura", "vencedores": "Série dos vencedores", "eliminacao": "Série de eliminação", "decisiva": "Última vaga"}
		for serie: Dictionary in series:
			_cartao_serie(coluna, nomes.get(serie["info"]["jogo"], ""), serie)


func _suica() -> void:
	_secao("Fase suíça", "Três vitórias classificam. Três derrotas eliminam.")
	var rodada_atual: int = int(_mundial.get("rodada_suica", 0))
	if rodada_atual == 0:
		_vazio("A primeira rodada é sorteada após o play-in.")
		return
	var rodada: int = _rodada if _rodada > 0 else rodada_atual
	var seletor: HFlowContainer = HFlowContainer.new()
	seletor.add_theme_constant_override("h_separation", 6)
	_conteudo.add_child(seletor)
	for i: int in range(1, 6):
		var botao: Button = V.botao(seletor, "Rodada %d" % i, _selecionar_rodada.bind(i), i == rodada, 14)
		botao.name = "RodadaSuica%d" % i
		botao.disabled = i > rodada_atual
	var grupos: Dictionary = {}
	for serie: Dictionary in _mundial["suica"]:
		var info: Dictionary = serie["info"]
		if int(info["rodada"]) != rodada:
			continue
		var campanha: String = info["campanha"]
		if not grupos.has(campanha):
			grupos[campanha] = []
		grupos[campanha].append(serie)
	var campanhas: Array = grupos.keys()
	campanhas.sort_custom(func(a: String, b: String) -> bool: return a > b)
	var grade: GridContainer = _grade(_conteudo, mini(3, maxi(1, campanhas.size())), 270)
	for campanha: String in campanhas:
		var coluna: BoxContainer = _cartao(grade, campanha.replace("-", "–") + " na rodada")
		for serie: Dictionary in grupos[campanha]:
			_cartao_serie(coluna, "", serie)
	if grupos.is_empty():
		_vazio("Os confrontos desta rodada ainda não foram definidos.")
	_campanhas_suicas()


func _selecionar_rodada(numero: int) -> void:
	_rodada = numero
	_trocar_aba("suica")
	(_conteudo.find_child("RodadaSuica%d" % numero, true, false) as Button).grab_focus()


func _campanhas_suicas() -> void:
	var quadro: BoxContainer = _cartao(_conteudo, "Campanhas da fase suíça")
	var colunas: GridContainer = _grade(quadro, 3, 260)
	var em_disputa: BoxContainer = _cartao(colunas, "Em disputa")
	var classificados: BoxContainer = _cartao(colunas, "Classificados")
	var eliminados: BoxContainer = _cartao(colunas, "Eliminados")
	for time: Dictionary in _mundial["times"]:
		var situacao: String = time["situacao"]
		if situacao == "play_in":
			continue
		var campanha: Dictionary = time["campanha"]
		var destino: BoxContainer = eliminados if situacao == "suica" else (classificados if int(campanha["v"]) == 3 else em_disputa)
		var linha: BoxContainer = V.linha(destino)
		_botao_time(linha, time)
		_rotulo_central(linha, _campanha(campanha), 16, PRISMA)
	for coluna: BoxContainer in [em_disputa, classificados, eliminados]:
		if coluna.get_child_count() == 1:
			V.rotulo(coluna, "—", 16, Tema.APAGADO)


func _mata_mata() -> void:
	_secao("Mata-mata", "Chave de oito equipes com Fearless.")
	var chave: Dictionary = _mundial.get("mata_mata", {})
	var fases: Array[String] = ["quartas", "semifinal", "final"]
	if chave.get("quartas", []).is_empty():
		_vazio("A chave é montada quando a fase suíça terminar.")
		return
	var grade: GridContainer = _grade(_conteudo, 3, 272, 32)
	var trilhas: Array[Array] = [[], [], []]
	for i: int in range(fases.size()):
		var fase: String = fases[i]
		var coluna: BoxContainer = _cartao(grade, FASES[fase], PRISMA if fase == "final" else BORDA)
		var series: Array = chave.get(fase, [])
		var data: String = V.dia(int(series[0]["dia"])) if not series.is_empty() else "Data a definir"
		V.rotulo(coluna, data, 13, Tema.APAGADO)
		var quantidade: int = [4, 2, 1][i]
		for j: int in range(quantidade):
			var titulo: String = "%s %d" % ["Quartas" if i == 0 else "Semifinal", j + 1] if quantidade > 1 else "Grande final"
			var serie: Dictionary = {}
			for item: Dictionary in series:
				if int(item["info"].get("chave", 0)) == j:
					serie = item
					break
			if serie.is_empty() and i > 0:
				var anteriores: Array = chave.get(fases[i - 1], [])
				serie = _origens_chave(anteriores, j, fases[i - 1])
			var espaco: VBoxContainer = VBoxContainer.new()
			espaco.alignment = BoxContainer.ALIGNMENT_CENTER
			espaco.size_flags_vertical = SIZE_EXPAND_FILL
			coluna.add_child(espaco)
			var cartao: BoxContainer = _cartao_serie(espaco, titulo, serie, true)
			var painel: PanelContainer = cartao.get_parent() as PanelContainer
			trilhas[i].append(painel)
	grade.draw.connect(_conectar_chave.bind(grade, trilhas))
	grade.resized.connect(grade.queue_redraw)
	grade.sort_children.connect(grade.queue_redraw)
	for trilha: Array in trilhas:
		for painel: PanelContainer in trilha:
			painel.item_rect_changed.connect(grade.queue_redraw)
	var resultado: Dictionary = _mundial.get("resultado", {})
	if not resultado.is_empty():
		var campeao: BoxContainer = _cartao(_conteudo, "Campeão mundial", Tema.OURO)
		_botao_time(campeao, resultado["campeao"])


func _conectar_chave(grade: GridContainer, trilhas: Array[Array]) -> void:
	if grade.columns != 3:
		return
	var origem: Vector2 = grade.global_position
	for coluna: int in range(2):
		for i: int in range(trilhas[coluna].size()):
			var saida: Rect2 = trilhas[coluna][i].get_global_rect()
			var entrada: Rect2 = trilhas[coluna + 1][floori(float(i) / 2.0)].get_global_rect()
			var a: Vector2 = Vector2(saida.end.x + 12.0, saida.get_center().y) - origem
			var b: Vector2 = Vector2(entrada.position.x - 12.0, entrada.get_center().y) - origem
			var meio: float = (a.x + b.x) * 0.5
			grade.draw_polyline(PackedVector2Array([a, Vector2(meio, a.y), Vector2(meio, b.y), b]), PRISMA, 1.5, true)


func _origens_chave(series: Array, chave: int, fase: String) -> Dictionary:
	var lados: Dictionary = {}
	for i: int in range(2):
		var indice: int = 2 * chave + i
		var nome: String = "Vencedor da %s %d" % ["quarta" if fase == "quartas" else "semifinal", indice + 1]
		for serie: Dictionary in series:
			var vencedor: String = serie["vencedor"]
			if int(serie["info"].get("chave", 0)) == indice and not vencedor.is_empty():
				nome = serie["a"]["nome"] if serie["a"]["id"] == vencedor else serie["b"]["nome"]
				break
		lados["a" if i == 0 else "b"] = {"nome": nome}
	return lados


func _cartao_serie(pai: Node, titulo: String, serie: Dictionary, compacto: bool = false) -> BoxContainer:
	var a: Dictionary = serie.get("a", {})
	var b: Dictionary = serie.get("b", {})
	var sua: bool = a.get("eh_jogador", false) or b.get("eh_jogador", false)
	var decisiva: bool = serie.get("info", {}).get("decisiva", false)
	var corpo: BoxContainer = _cartao(pai, "", Tema.VERDE if sua else (PRISMA if decisiva else BORDA), Color("#172137"))
	if compacto:
		corpo.add_theme_constant_override("separation", 4)
		corpo.get_parent().add_theme_stylebox_override("panel", V.caixa(Color("#172137"), Tema.VERDE if sua else BORDA, 8))
	var topo: BoxContainer = V.linha(corpo, 6)
	var formato: String = V.formato_serie(serie)
	var data: String = V.dia(int(serie.get("dia", 0)))
	V.rotulo(topo, titulo if not titulo.is_empty() else data, 14, Tema.SUAVE, true)
	if decisiva:
		_rotulo_central(topo, "Decisiva", 13, PRISMA)
	if not formato.is_empty():
		_rotulo_central(topo, formato, 14, Tema.OURO)
	if not data.is_empty() and not titulo.is_empty() and not compacto:
		V.rotulo(corpo, data, 13, Tema.APAGADO)
	var placar: Dictionary = serie.get("vitorias", {})
	for lado: String in ["a", "b"]:
		var time: Dictionary = serie.get(lado, {})
		var linha: BoxContainer = V.linha(corpo, 8)
		_botao_time(linha, time, compacto)
		if not placar.is_empty():
			var venceu: bool = not str(serie["vencedor"]).is_empty() and serie["vencedor"] == time.get("id")
			_rotulo_central(linha, str(placar[lado]) if not serie["jogos"].is_empty() else "–",
				20, Tema.VERDE if venceu else Tema.SUAVE)
	if not serie.get("jogos", []).is_empty():
		var analise: Button = V.botao(topo if compacto else corpo, "Ver jogos", _abrir_detalhe.bind({
			"tipo": "serie", "serie": serie, "titulo": titulo if not titulo.is_empty() else "Série da fase suíça",
		}), false, 13)
		if compacto:
			analise.custom_minimum_size.y = 26
			analise.tooltip_text = data
		analise.size_flags_horizontal = SIZE_SHRINK_END
	return corpo


func _detalhes_serie(serie: Dictionary, titulo: String) -> void:
	_secao(titulo, "%s · %s" % [V.formato_serie(serie), V.dia(int(serie["dia"]))])
	var corpo: BoxContainer = _cartao(_conteudo, "Placar da série")
	var placar: BoxContainer = V.linha(corpo, 10)
	_botao_time(placar, serie["a"])
	_rotulo_central(placar, "%d–%d" % [serie["vitorias"]["a"], serie["vitorias"]["b"]], 28, PRISMA)
	_botao_time(placar, serie["b"])
	for i: int in range(serie["jogos"].size()):
		var jogo: Dictionary = serie["jogos"][i]
		var vencedor: String = serie["a"]["nome"] if serie["a"]["id"] == jogo["vencedor"] else serie["b"]["nome"]
		var duracao: int = jogo["duracao"]
		var resultado: String = "%d–%d abates · %s" % [jogo["abates"]["a"], jogo["abates"]["b"], V.duracao(duracao)] if duracao > 0 else "Sem tempo de jogo"
		_linha_dados(corpo, "Jogo %d · %s" % [i + 1, vencedor], resultado)


func _regioes() -> void:
	_secao("Regiões", "Classificação direta para a fase suíça ou vaga no play-in.")
	var regioes: Array[Dictionary] = Jogo.regioes_mundiais()
	var grade: GridContainer = _grade(_conteudo, 3, 270)
	for regiao: Dictionary in regioes:
		var quadro: BoxContainer = _cartao(grade, regiao["nome"], PRISMA if regiao["nivel"] == "sua" else BORDA)
		V.rotulo(quadro, NIVEIS.get(regiao["nivel"], ""), 14, PRISMA)
		var vagas: Dictionary = regiao["vagas"]
		var diretas: int = int(vagas["suica"])
		var vaga_direta: String = "1 vaga direta" if diretas == 1 else "%d vagas diretas" % diretas
		V.rotulo(quadro, "%s · %d no play-in" % [vaga_direta, int(vagas["play_in"])], 15, Tema.TEXTO)
		V.texto_longo(quadro, regiao["estilo"], 15)
		var equipes: Array = regiao["times"]
		if regiao["nivel"] == "sua":
			equipes = Jogo.listar_times().filter(func(time: Dictionary) -> bool:
				return time.get("regiao", "") == regiao["id"] and time.get("liga", "") == "nacional")
			V.rotulo(quadro, "Equipes da Liga Nacional", 14, Tema.APAGADO)
		for time: Dictionary in equipes:
			_botao_time(quadro, time)


func _historico() -> void:
	_secao("Histórico")
	var edicoes: Array[Dictionary] = Jogo.historico_mundial()
	if edicoes.is_empty():
		_vazio("O histórico começa quando o primeiro Mundial terminar.")
		return
	var linha: BoxContainer = V.linha(_conteudo, 10)
	_rotulo_central(linha, "Edição", 17, PRISMA)
	var seletor: OptionButton = OptionButton.new()
	seletor.name = "EdicaoMundial"
	seletor.custom_minimum_size = Vector2(136, 38)
	linha.add_child(seletor)
	var escolhido: Dictionary = edicoes.back()
	for i: int in range(edicoes.size() - 1, -1, -1):
		var edicao: Dictionary = edicoes[i]
		var ano: int = edicao["ano"]
		seletor.add_item("Ano %d" % ano, ano)
		if ano == _ano_historico:
			escolhido = edicao
			seletor.select(seletor.item_count - 1)
	if seletor.selected < 0:
		seletor.select(0)
	seletor.item_selected.connect(func(indice: int) -> void:
		_ano_historico = seletor.get_item_id(indice)
		_trocar_aba("historico")
		(_conteudo.find_child("EdicaoMundial", true, false) as OptionButton).grab_focus())
	var grade: GridContainer = _grade(_conteudo, 2, 340)
	var finalistas: BoxContainer = _cartao(grade, "Finalistas", Tema.OURO)
	V.rotulo(finalistas, "Campeão · " + str(escolhido["campeao_regiao"]), 15, Tema.OURO)
	_botao_time(finalistas, escolhido["campeao"])
	V.rotulo(finalistas, "Vice-campeão", 15, Tema.SUAVE)
	_botao_time(finalistas, escolhido["vice"])
	var sua: String = str(escolhido["seu_resultado"])
	_linha_dados(finalistas, "Sua equipe", COLOCACOES.get(sua, "Não participou"))
	var mvp: Dictionary = escolhido["mvp"]
	var destaque: BoxContainer = _cartao(grade, "MVP do torneio", PRISMA)
	if mvp.is_empty():
		V.texto_longo(destaque, "Sem MVP registrado nesta edição.", 15)
	else:
		_premiado(destaque, mvp)
	var selecao: BoxContainer = _cartao(_conteudo, "Seleção do Mundial")
	var destaques: GridContainer = _grade(selecao, 5, 196)
	for posicao: String in POSICOES:
		var item: Dictionary = escolhido["selecao"].get(posicao, {})
		var quadro: BoxContainer = _cartao(destaques, SistemaClube.nome_posicao(posicao).capitalize())
		if item.is_empty():
			V.rotulo(quadro, "—", 16, Tema.APAGADO)
		else:
			_premiado(quadro, item)


func _premiado(pai: Node, item: Dictionary) -> void:
	V.texto_longo(pai, item["apelido"], 24, Tema.TEXTO)
	_botao_time(pai, item["time"])
	V.texto_longo(pai, "%s de média · %d jogos · %d destaques" % [
		_decimal(item["nota_media"]), int(item["jogos"]), int(item["destaques"])], 14)


func _lideres() -> void:
	_secao("Líderes do Mundial")
	var dados: Dictionary = _mundial.get("lideres", {})
	if dados.is_empty() or dados.values().all(func(lista: Array) -> bool: return lista.is_empty()):
		_vazio("Os líderes aparecem após as primeiras partidas.")
		return
	var grade: GridContainer = _grade(_conteudo, 3, 272)
	var metricas: Dictionary = {"nota": "Nota média", "destaques": "Destaques", "abates": "Abates",
		"kda": "KDA", "campeoes": "Campeões mais usados"}
	for metrica: String in metricas:
		var coluna: BoxContainer = _cartao(grade, metricas[metrica])
		for item: Dictionary in dados.get(metrica, []):
			var nome: String = str(item.get("apelido", ""))
			var subtitulo: String = ""
			if metrica == "campeoes":
				var id: String = str(item["campeao"])
				nome = str(Jogo.detalhe_campeao(id).get("nome", id))
			else:
				subtitulo = str((_times.get(item["time"], {}) as Dictionary).get("nome", ""))
			var valor: String = _decimal(item["valor"]) if metrica in ["nota", "kda"] else str(int(item["valor"]))
			_linha_dados(coluna, nome, valor, subtitulo)
		if coluna.get_child_count() == 1:
			V.rotulo(coluna, "—", 16, Tema.APAGADO)


func _premios() -> void:
	_secao("Premiação", "Cada equipe recebe o valor da fase em que terminou.")
	var premios: Dictionary = _mundial.get("premios", {})
	if premios.is_empty():
		_vazio("Os valores aparecem quando o Mundial for definido.")
		return
	var grade: GridContainer = _grade(_conteudo, 3, 210)
	for fase: String in COLOCACOES:
		if premios.has(fase):
			var quadro: BoxContainer = _cartao(grade, COLOCACOES[fase], Tema.OURO if fase == "campeao" else BORDA)
			V.rotulo(quadro, V.moeda(int(premios[fase])), 29, Tema.OURO if fase == "campeao" else PRISMA)


func _ficha_equipe(id: String) -> void:
	var time: Dictionary = Jogo.detalhe_time(id)
	if time.is_empty():
		_vazio("Ficha da equipe indisponível.")
		return
	var clube: BoxContainer = _cartao(_conteudo, "")
	var linha: BoxContainer = V.linha(clube, 14)
	_identidade(linha, time, 58)
	var titulo: BoxContainer = V.linha(linha, 3, true)
	titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	V.texto_longo(titulo, time["nome"], 33, Tema.TEXTO)
	V.texto_longo(titulo, str(time["regiao_nome"]), 16, PRISMA)
	if time["estrangeiro"]:
		V.texto_longo(clube, "O clube não negocia jogadores com a sua região.", 15)
	var tecnico: String = str(time["tecnico_nome"])
	V.texto_longo(clube, "Comissão técnica · " + (tecnico if not tecnico.is_empty() else "Vaga aberta"), 16)
	var elenco: GridContainer = _grade(_conteudo, 3, 260)
	for jogador: Dictionary in time["elenco"]:
		var ficha: BoxContainer = _cartao(elenco, "")
		var apresentacao: BoxContainer = V.linha(ficha, 10)
		var aparencia: Dictionary = jogador.get("aparencia", {})
		if not aparencia.is_empty():
			var retrato: Retratos = Retratos.new()
			apresentacao.add_child(retrato)
			retrato.configurar(aparencia, 62)
		var dados: BoxContainer = V.linha(apresentacao, 3, true)
		dados.size_flags_horizontal = SIZE_EXPAND_FILL
		V.texto_longo(dados, jogador["apelido"], 20, Tema.TEXTO)
		var posicao: String = SistemaClube.nome_posicao(jogador["posicao_titular"], aparencia.get("sexo", "masculino")).capitalize() if jogador["titular"] else "Reserva"
		V.texto_longo(dados, posicao, 14, Tema.SUAVE)
		var estatisticas: Dictionary = jogador.get("estatisticas_etapa", {}) if time["estrangeiro"] else {}
		if not estatisticas.is_empty():
			V.texto_longo(ficha, "%d jogos · KDA %s · Nota %s" % [
				int(estatisticas["jogos"]), _decimal(estatisticas["kda"]), _decimal(estatisticas["nota_media"])], 14)
	if time["elenco"].is_empty():
		_vazio("Sem jogadores no elenco.")


func _identidade(pai: Node, time: Dictionary, lado: int) -> void:
	var id: String = time.get("id", "")
	if not _brasoes.has(id):
		var textura: Texture2D
		if time.get("eh_jogador", false):
			var imagem: Image = Bandeiras.decodificar(str(Jogo.resumo_carreira().get("bandeira_png", "")))
			textura = ImageTexture.create_from_image(imagem) if imagem else PADRAO
		else:
			textura = V.textura("clubes/%s.webp" % id)
		_brasoes[id] = textura
	if _brasoes[id]:
		V.imagem(pai, _brasoes[id], Vector2.ONE * lado)
	else:
		var cor: Color = Color.from_string(str(time.get("cor", "")), PRISMA)
		var emblema: PanelContainer = V.painel(pai, Tema.FUNDO.lerp(cor, 0.20), cor, 1)
		emblema.custom_minimum_size = Vector2.ONE * lado
		var sigla: Label = V.rotulo(emblema, str(time.get("sigla", "?")), 12, cor.lightened(0.40))
		sigla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sigla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _botao_time(pai: Node, time: Dictionary, compacto: bool = false) -> void:
	var id: String = time.get("id", "")
	if id.is_empty():
		V.texto_longo(pai, str(time.get("nome", "A definir")), 14, Tema.APAGADO).size_flags_horizontal = SIZE_EXPAND_FILL
		return
	var linha: BoxContainer = V.linha(pai, 7)
	linha.size_flags_horizontal = SIZE_EXPAND_FILL
	_identidade(linha, time, 26 if compacto else 31)
	if time.get("eh_jogador", false):
		var marca: ColorRect = ColorRect.new()
		marca.color = Tema.VERDE
		marca.custom_minimum_size.x = 3
		linha.add_child(marca)
	var nome: String = str(time["nome"])
	var botao: Button = V.botao(linha, nome, _abrir_detalhe.bind({"tipo": "time", "id": id}), time.get("eh_jogador", false), 14)
	botao.name = "Equipe_" + id
	botao.tooltip_text = nome
	botao.size_flags_horizontal = SIZE_EXPAND_FILL
	botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if compacto:
		botao.custom_minimum_size.y = 28
		botao.add_theme_stylebox_override("normal", V.caixa(
			Color("#153660") if time.get("eh_jogador", false) else Tema.ELEVADA, BORDA, 3))


func _secao(titulo: String, texto: String = "") -> void:
	V.rotulo(_conteudo, titulo, 31, Tema.TEXTO)
	if not texto.is_empty():
		V.texto_longo(_conteudo, texto, 16)


func _vazio(texto: String) -> void:
	V.texto_longo(_cartao(_conteudo, ""), texto, 16)


func _cartao(pai: Node, titulo: String, borda: Color = BORDA, fundo: Color = PAINEL) -> BoxContainer:
	var painel: PanelContainer = V.painel(pai, fundo, borda, 12)
	painel.size_flags_horizontal = SIZE_EXPAND_FILL
	var coluna: BoxContainer = V.linha(painel, 8, true)
	if not titulo.is_empty():
		V.texto_longo(coluna, titulo, 22, Tema.TEXTO)
	return coluna


func _grade(pai: Node, max_colunas: int, largura_celula: float, separacao: int = 12) -> GridContainer:
	var grade: GridContainer = GridContainer.new()
	grade.add_theme_constant_override("h_separation", separacao)
	grade.add_theme_constant_override("v_separation", 12)
	pai.add_child(grade)
	var ajustar: Callable = func() -> void:
		grade.columns = clampi(floori((grade.size.x + separacao) / (largura_celula + separacao)), 1, max_colunas)
	grade.resized.connect(ajustar)
	ajustar.call_deferred()
	return grade


func _linha_dados(pai: Node, titulo: String, valor: String, descricao: String = "") -> void:
	var linha: BoxContainer = V.linha(V.painel(pai, Color("#171e35"), BORDA, 8), 10)
	var texto: BoxContainer = V.linha(linha, 2, true)
	texto.size_flags_horizontal = SIZE_EXPAND_FILL
	V.texto_longo(texto, titulo, 16, Tema.TEXTO)
	if not descricao.is_empty():
		V.texto_longo(texto, descricao, 13)
	_rotulo_central(linha, valor, 16, PRISMA)


func _rotulo_central(pai: Node, texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo: Label = V.rotulo(pai, texto, tamanho, cor)
	rotulo.size_flags_vertical = SIZE_SHRINK_CENTER
	return rotulo


static func _campanha(campanha: Dictionary) -> String:
	return "%d–%d" % [int(campanha["v"]), int(campanha["d"])]


static func _decimal(valor: Variant) -> String:
	return ("%.1f" % float(valor)).replace(".", ",")


static func _limpar(pai: Node) -> void:
	for filho: Node in pai.get_children():
		pai.remove_child(filho)
		filho.queue_free()


func _unhandled_key_input(evento: InputEvent) -> void:
	if is_visible_in_tree() and evento.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_retornar()
