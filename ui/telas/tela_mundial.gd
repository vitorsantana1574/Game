extends Control
## Exibe o Mundial a partir das séries e das campanhas entregues pela carreira.
## Identidade própria em violeta e ouro (maquetes da página Mundial, 18/12): arena com globo holográfico,
## troféu girando em 72 quadros, emblema de cada região e movimento em tudo (entrada em cascata,
## halo que respira, ouro que brilha, cartões que sobem). Com o movimento reduzido, fica só o essencial.

signal voltar

const V = preload("res://ui/componentes/estilo_liga.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const Movimento = preload("res://ui/temas/movimento.gd")
const Bandeiras = preload("res://ui/componentes/bandeira_da_carreira.gd")
const Retratos = preload("res://ui/componentes/retrato_pessoa.gd")
const GiroTrofeu = preload("res://ui/componentes/giro_trofeu.gd")
const ArenaPrisma = preload("res://ui/componentes/arena_prisma.gd")
const EmblemaRegiao = preload("res://ui/componentes/emblema_regiao.gd")
const OURO_SHADER: Shader = preload("res://ui/componentes/ouro_brilhante.gdshader")
const ARENA: Texture2D = preload("res://assets/sprites/mundial/arena_mundial.webp")
const TROFEU: Texture2D = preload("res://assets/sprites/mundial/trofeu_mundial.webp")
const PADRAO: Texture2D = preload("res://assets/sprites/liga/clubes/bandeira_padrao.webp")

const FUNDO: Color = Color("#07050F")
const PAINEL: Color = Color("#100C22")
const ELEVADO: Color = Color("#171233")
const BORDA: Color = Color("#2E2752")
const BORDA_FORTE: Color = Color("#4A3F86")
const BORDA_OURO: Color = Color("#6B5220")
const PRISMA: Color = Color("#C9BEFF")
const OURO: Color = Color("#F2C46B")
const OURO_CLARO: Color = Color("#FFE2A3")
const TEXTO: Color = Color("#EEEAFF")
const SUAVE: Color = Color("#B0A8D8")
const APAGADO: Color = Color("#8F87BC")
const PASSOU: Color = Color("#5BE39A")
const CAIU: Color = Color("#FF7A86")

const FASES: Dictionary = {"play_in": "Play-in", "suica": "Fase suíça", "mata_mata": "Mata-mata", "encerrada": "Encerrado",
	"quartas": "Quartas de final", "semifinal": "Semifinais", "final": "Final"}
const ABAS: Dictionary = {"geral": "Visão geral", "play_in": "Play-in", "suica": "Fase suíça", "mata_mata": "Mata-mata",
	"lideres": "Líderes", "regioes": "Regiões", "historico": "Histórico", "premios": "Premiação"}
const COLOCACOES: Dictionary = {"campeao": "Campeão", "vice": "Vice-campeão", "semifinal": "Semifinal",
	"quartas": "Quartas de final", "suica": "Fase suíça", "play_in": "Play-in"}
const ORDEM_PREMIOS: Array[String] = ["play_in", "suica", "quartas", "semifinal", "vice", "campeao"]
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
var _animar_entrada: bool = true
var _leve: bool


func _ready() -> void:
	theme = Tema.criar(true)
	_leve = Movimento.reduzido()
	var fundo: TextureRect = TextureRect.new()
	var brilho: GradientTexture2D = GradientTexture2D.new()
	brilho.gradient = Gradient.new()
	brilho.gradient.colors = PackedColorArray([Color("#24164F"), Color("#0C0820"), FUNDO])
	brilho.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	brilho.fill = GradientTexture2D.FILL_RADIAL
	brilho.fill_from = Vector2(0.5, 0.0)
	brilho.fill_to = Vector2(0.5, 0.9)
	fundo.texture = brilho
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.mouse_filter = MOUSE_FILTER_IGNORE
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
		margem.add_theme_constant_override("margin_" + lado, 26)
	_rolagem.add_child(margem)
	var coluna: BoxContainer = V.linha(margem, 16, true)
	_topo = V.linha(coluna, 0, true)
	_navegacao = HFlowContainer.new()
	_navegacao.add_theme_constant_override("h_separation", 4)
	_navegacao.add_theme_constant_override("v_separation", 4)
	coluna.add_child(_navegacao)
	_conteudo = V.linha(coluna, 18, true)
	_ler_mundial()
	var fase: String = _mundial.get("fase", "")
	_pagina = pagina_inicial if ABAS.has(pagina_inicial) else ("historico" if fase == "encerrada" else "geral")
	if _mundial.is_empty():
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
		var aba: Button = _aba(_navegacao, ABAS[id], _trocar_aba.bind(id), id == _pagina and _detalhes.is_empty())
		aba.name = "Aba_" + id
	if not _detalhes.is_empty():
		var detalhe: Dictionary = _detalhes.back()
		if detalhe["tipo"] == "time":
			_ficha_equipe(detalhe["id"])
		else:
			_detalhes_serie(detalhe["serie"], detalhe["titulo"])
	else:
		match _pagina:
			"geral": _geral()
			"play_in": _play_in()
			"suica": _suica()
			"mata_mata": _mata_mata()
			"lideres": _lideres()
			"regioes": _regioes()
			"historico": _historico()
			"premios": _premios()
	if _animar_entrada:
		_animar_entrada = false
		_cascata()


# ---------------------------------------------------------------- topo e navegação

func _cabecalho() -> void:
	var painel: PanelContainer = _painel(_topo, PAINEL, BORDA_OURO, 0, 16)
	painel.clip_contents = true
	var palco: Control = Control.new()
	palco.custom_minimum_size.y = 146
	painel.add_child(palco)
	var arena: TextureRect = V.imagem(palco, ARENA, Vector2.ZERO)
	arena.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	arena.modulate.a = 0.6
	arena.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cobertura(palco, [Color(FUNDO, 0.96), Color(FUNDO, 0.7), Color(FUNDO, 0.88)], [0.0, 0.55, 1.0])
	var linha: BoxContainer = V.linha(palco, 18)
	linha.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	_voltar = _botao(linha, "Voltar", _retornar, false, 14)
	_voltar.name = "VoltarMundial"
	_voltar.size_flags_vertical = SIZE_SHRINK_CENTER
	var icone: TextureRect = V.imagem(linha, TROFEU, Vector2(62, 94))
	icone.size_flags_vertical = SIZE_SHRINK_CENTER
	var textos: BoxContainer = V.linha(linha, 2, true)
	textos.size_flags_horizontal = SIZE_EXPAND_FILL
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	var ano: String = "ANO %d  ·  %s" % [_mundial["ano"], FASES.get(_mundial["fase"], "").to_upper()] if not _mundial.is_empty() else "CRYSTAL LEGENDS"
	V.rotulo(textos, ano, 14, PRISMA, true)
	_titulo_ouro(textos, "MUNDIAL PRISMA", 50)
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
		V.texto_longo(textos, estado, 16, PASSOU if seu["classificado"] else SUAVE)
		var fase: String = FASES.get(_mundial["fase"], "")
		if _mundial["fase"] == "suica" and int(_mundial["rodada_suica"]) > 0:
			fase += " · rodada %d de 5" % int(_mundial["rodada_suica"])
		var chip: PanelContainer = _chip(linha, fase, OURO_CLARO, Color("#2A1F0C"), BORDA_OURO, _mundial["fase"] != "encerrada")
		chip.size_flags_vertical = SIZE_SHRINK_CENTER


func _trocar_aba(id: String) -> void:
	_pagina = id
	_detalhes.clear()
	_animar_entrada = true
	_montar()
	_rolagem.set_deferred("scroll_vertical", 0)
	var aba: Button = _navegacao.get_node("Aba_" + id) as Button
	aba.grab_focus()


func _retornar() -> void:
	if _detalhes.is_empty():
		voltar.emit()
		return
	_detalhes.pop_back()
	_animar_entrada = true
	_montar()
	_rolagem.set_deferred("scroll_vertical", _rolagem_retorno if _detalhes.is_empty() else 0)


func _abrir_detalhe(detalhe: Dictionary) -> void:
	if _detalhes.is_empty():
		_rolagem_retorno = _rolagem.scroll_vertical
	_detalhes.append(detalhe)
	_animar_entrada = true
	_montar()
	_rolagem.set_deferred("scroll_vertical", 0)
	_voltar.grab_focus()


# ---------------------------------------------------------------- visão geral

func _geral() -> void:
	var linha: BoxContainer = V.linha(_conteudo, 22)
	var principal: BoxContainer = V.linha(linha, 16, true)
	principal.size_flags_horizontal = SIZE_EXPAND_FILL
	_heroi(principal)
	_linha_do_tempo(principal)
	_proxima_serie(principal)
	var lado: BoxContainer = V.linha(linha, 18, true)
	lado.custom_minimum_size.x = 560
	_escada_premios(_cartao(lado, "Prêmios por fase"), false)
	_regioes_vivas(lado)


func _heroi(pai: Node) -> void:
	var painel: PanelContainer = _painel(pai, Color("#05030C"), BORDA_OURO, 0, 16)
	painel.clip_contents = true
	var palco: Control = Control.new()
	palco.custom_minimum_size.y = 520
	painel.add_child(palco)
	var arena: ArenaPrisma = ArenaPrisma.new()
	palco.add_child(arena)
	arena.anchor_left = 1.0
	arena.anchor_right = 1.0
	arena.anchor_bottom = 1.0
	arena.offset_left = -1180.0
	arena.offset_right = 120.0
	_cobertura(palco, [Color(FUNDO, 0.98), Color(FUNDO, 0.82), Color(FUNDO, 0.18), Color(FUNDO, 0.50)], [0.0, 0.39, 0.72, 1.0])
	var trofeu: Control = _trofeu_girando(palco, Vector2(366, 488))
	trofeu.anchor_left = 1.0
	trofeu.anchor_right = 1.0
	trofeu.anchor_top = 0.5
	trofeu.anchor_bottom = 0.5
	trofeu.offset_left = -713.0
	trofeu.offset_right = -347.0
	trofeu.offset_top = -244.0
	trofeu.offset_bottom = 244.0
	var frase: Array[String] = _frase()
	var textos: BoxContainer = V.linha(palco, 12, true)
	textos.position = Vector2(42, 74)
	textos.size.x = 505
	var fase: String = _mundial["fase"]
	_chip(textos, FASES.get(fase, "Mundial"), OURO_CLARO, Color("#272035"), BORDA_OURO).size_flags_horizontal = SIZE_SHRINK_BEGIN
	var titulo: Label = V.texto_longo(textos, frase[0], 61, TEXTO)
	titulo.add_theme_constant_override("line_spacing", -13)
	V.texto_longo(textos, frase[1], 19, Color("#D8D2F5"))
	var destino: String = fase if ABAS.has(fase) else "historico"
	var caminho: Button = _botao(textos, "Abrir " + str(ABAS[destino]).to_lower(), _trocar_aba.bind(destino), true)
	caminho.size_flags_horizontal = SIZE_SHRINK_BEGIN
	if not _leve:
		var duracao: float = 0.48 / Movimento.velocidade()
		textos.modulate.a = 0.0
		var animacao: Tween = Movimento.criar(textos).set_parallel(true)
		animacao.tween_property(textos, "modulate:a", 1.0, duracao)
		animacao.tween_property(textos, "position:x", 42.0, duracao).from(26.0)


func _frase() -> Array[String]:
	var seu: Dictionary = _mundial["seu_time"]
	var fase: String = _mundial["fase"]
	if fase == "encerrada":
		var resultado: Dictionary = _mundial.get("resultado", {})
		if str(seu.get("situacao", "")) == "campeao":
			return ["Campeões do mundo.", "Sua equipe venceu o Mundial Prisma. O troféu é de vocês."]
		return ["%s é campeão." % str(resultado.get("campeao", {}).get("nome", "O campeão")),
			"O Mundial do ano %d terminou. Veja a chave, os líderes e a seleção do torneio." % int(_mundial["ano"])]
	if not seu["classificado"]:
		return ["Assista ao Mundial.", "Só o campeão da Nacional na etapa 2 representa o Brasil. Acompanhe as outras regiões."]
	var situacao: String = seu["situacao"]
	if situacao != "ativo":
		return ["Fim da campanha.", "Sua equipe parou em: %s. A premiação desta fase já está garantida." % COLOCACOES.get(situacao, situacao)]
	if fase == "play_in":
		return ["A fase suíça espera você.", "O campeão da Nacional entra direto na fase suíça. O play-in decide as últimas quatro vagas."]
	if fase == "suica":
		var v: int = int(seu["campanha"]["v"])
		var d: int = int(seu["campanha"]["d"])
		var texto: String = "Sua equipe tem %d %s e %d %s. Três vitórias levam ao mata-mata; três derrotas eliminam." % [
			v, "vitória" if v == 1 else "vitórias", d, "derrota" if d == 1 else "derrotas"]
		if v == 3:
			return ["Vaga no mata-mata.", "Três vitórias na fase suíça. Agora é melhor de cinco."]
		if v == 2 and d == 2:
			return ["Tudo ou nada.", texto]
		if v == 2:
			return ["A próxima série vale a vaga.", texto]
		if d == 2:
			return ["Perder agora é cair.", texto]
		return ["Rumo às três vitórias.", texto]
	var chave: Dictionary = _mundial.get("mata_mata", {})
	for etapa: String in ["final", "semifinal", "quartas"]:
		for serie: Dictionary in chave.get(etapa, []):
			if serie["a"].get("eh_jogador", false) or serie["b"].get("eh_jogador", false):
				var nomes: Dictionary = {"final": "Grande final.", "semifinal": "Semifinal.", "quartas": "Quartas de final."}
				return [nomes[etapa], "Melhor de cinco com fearless: campeão usado na série não volta."]
	return ["Mata-mata.", "Melhor de cinco com fearless."]


func _linha_do_tempo(pai: Node) -> void:
	var painel: PanelContainer = _painel(pai, Color("#0B0819"), BORDA, 16, 14)
	var linha: BoxContainer = V.linha(painel, 10)
	var atual: int = {"play_in": 0, "suica": 1, "mata_mata": 2, "encerrada": 4}.get(_mundial["fase"], 0)
	var chave: Dictionary = _mundial.get("mata_mata", {})
	var datas: Array[String] = [
		_dia_da(_mundial.get("play_in", [])), _dia_da(_mundial.get("suica", [])),
		_dia_da(chave.get("quartas", [])), _dia_da(chave.get("final", []))]
	var nomes: Array[String] = ["Play-in", "Fase suíça", "Mata-mata", "Final"]
	for i: int in range(4):
		var estado: int = 2 if i < atual else (1 if i == atual or (i == 3 and atual == 2 and not chave.get("final", []).is_empty()) else 0)
		var marca: PanelContainer = PanelContainer.new()
		var estilo: StyleBoxFlat = _estilo(Color("#0B0819"), PASSOU if estado == 2 else (OURO if estado == 1 else BORDA_FORTE), 0, 15, Color.TRANSPARENT, 0)
		estilo.set_border_width_all(2)
		marca.add_theme_stylebox_override("panel", estilo)
		marca.custom_minimum_size = Vector2(30, 30)
		linha.add_child(marca)
		var centro: CenterContainer = CenterContainer.new()
		marca.add_child(centro)
		var ponto: Panel = Panel.new()
		var cor_ponto: Color = PASSOU if estado == 2 else (OURO if estado == 1 else BORDA_FORTE)
		ponto.add_theme_stylebox_override("panel", _estilo(cor_ponto, cor_ponto, 0, 6, Color.TRANSPARENT, 0))
		ponto.custom_minimum_size = Vector2.ONE * (12.0 if estado == 2 else 9.0)
		centro.add_child(ponto)
		if estado == 1:
			_pulsar(marca)
		var textos: BoxContainer = V.linha(linha, 0, true)
		V.rotulo(textos, nomes[i], 16, TEXTO if estado > 0 else SUAVE)
		V.rotulo(textos, datas[i] if not datas[i].is_empty() else "a definir", 13, SUAVE)
		if i < 3:
			var trilho: ColorRect = ColorRect.new()
			trilho.color = PASSOU.lerp(OURO, 0.5) if estado == 2 else BORDA
			trilho.custom_minimum_size = Vector2(24, 2)
			trilho.size_flags_horizontal = SIZE_EXPAND_FILL
			trilho.size_flags_vertical = SIZE_SHRINK_CENTER
			linha.add_child(trilho)


func _proxima_serie(pai: Node) -> void:
	var compromisso: Dictionary = Jogo.proximo_compromisso()
	if compromisso.get("liga", "") != "mundial":
		return
	var adversario: Dictionary = compromisso.get("adversario", {})
	var painel: PanelContainer = _painel(pai, Color("#1E1630"), BORDA_OURO, 20, 14)
	var estilo: StyleBoxFlat = painel.get_theme_stylebox("panel") as StyleBoxFlat
	_respirar(estilo, painel)
	var linha: BoxContainer = V.linha(painel, 20)
	var meu: Dictionary = {}
	for time: Dictionary in _mundial.get("times", []):
		if time.get("eh_jogador", false):
			meu = time
	if not meu.is_empty():
		_identidade(linha, meu, 72)
	var meio: BoxContainer = V.linha(linha, 6, true)
	meio.size_flags_horizontal = SIZE_EXPAND_FILL
	var topo: BoxContainer = V.linha(meio, 10)
	var decisiva: bool = str(compromisso.get("formato", "")) == "MD3" and compromisso.get("tipo", "") == "suica"
	V.rotulo(topo, "PRÓXIMA SÉRIE · DECISIVA" if decisiva else "PRÓXIMA SÉRIE", 13, OURO_CLARO).size_flags_vertical = SIZE_SHRINK_CENTER
	var formato: String = str(compromisso.get("formato", ""))
	if not formato.is_empty():
		_chip(topo, "Melhor de %s" % formato.trim_prefix("MD"), OURO_CLARO, Color("#3A2A0E"), Color("#8A6A28"))
	var duelo: BoxContainer = V.linha(meio, 14)
	V.rotulo(duelo, str(meu.get("nome", "Sua equipe")), 36, TEXTO)
	V.rotulo(duelo, "contra", 22, SUAVE).size_flags_vertical = SIZE_SHRINK_CENTER
	var id: String = str(adversario.get("id", ""))
	var rival: Dictionary = _times.get(id, adversario)
	if not id.is_empty():
		_identidade(duelo, rival, 44)
	V.rotulo(duelo, str(adversario.get("nome", "A definir")), 36, TEXTO)
	var regiao: String = str(rival.get("regiao", ""))
	if not regiao.is_empty():
		_emblema(duelo, regiao, 28).size_flags_vertical = SIZE_SHRINK_CENTER
	var quando: String = "hoje" if compromisso.get("hoje", false) else V.dia(int(compromisso.get("dia", 0)))
	V.rotulo(meio, "%s · %s" % [str(rival.get("regiao_nome", "Rival a definir")), quando], 15, SUAVE)
	if not id.is_empty():
		var ver: Button = _botao(linha, "Ver adversário", _abrir_detalhe.bind({"tipo": "time", "id": id}), true, 15)
		ver.size_flags_vertical = SIZE_SHRINK_CENTER


func _escada_premios(pai: Node, grande: bool) -> void:
	var premios: Dictionary = _mundial.get("premios", {})
	var garantido: int = _indice_garantido()
	var maior: float = float(premios.get("campeao", 1))
	for i: int in range(ORDEM_PREMIOS.size() - 1, -1, -1):
		var fase: String = ORDEM_PREMIOS[i]
		if not premios.has(fase):
			continue
		var linha: BoxContainer = V.linha(pai, 14)
		linha.custom_minimum_size.y = 58 if grande else 46
		var nome: Label = V.rotulo(linha, COLOCACOES[fase], 18 if grande else 15, TEXTO if i in [garantido, garantido + 1, 5] else SUAVE)
		nome.custom_minimum_size.x = 150 if grande else 120
		nome.size_flags_vertical = SIZE_SHRINK_CENTER
		var trilho: Control = Control.new()
		trilho.size_flags_horizontal = SIZE_EXPAND_FILL
		trilho.custom_minimum_size.y = 34 if grande else 30
		trilho.size_flags_vertical = SIZE_SHRINK_CENTER
		linha.add_child(trilho)
		var barra: Panel = Panel.new()
		var cor: Color = OURO if fase == "campeao" else (PASSOU.darkened(0.25) if i <= garantido else PRISMA.darkened(0.35))
		barra.add_theme_stylebox_override("panel", _estilo(cor, cor.lightened(0.2), 0, 7, Color.TRANSPARENT, 0))
		barra.modulate.a = 1.0 if i in [garantido, garantido + 1, 5] else 0.5
		trilho.add_child(barra)
		var proporcao: float = 0.48 + 0.52 * float(premios[fase]) / maior
		barra.anchor_bottom = 1.0
		barra.anchor_right = proporcao
		var valor: Label = V.rotulo(trilho, V.moeda(int(premios[fase])), 20 if grande else 17, Color("#1A1205") if fase == "campeao" else TEXTO)
		valor.position = Vector2(12, 2)
		valor.modulate.a = 1.0 if i in [garantido, garantido + 1, 5] else 0.7
		if not _leve:
			barra.anchor_right = 0.0
			Movimento.criar(barra).tween_property(barra, "anchor_right", proporcao, 0.9).set_delay(0.3 + (5 - i) * 0.07)
		var etiqueta: Control = Control.new()
		etiqueta.custom_minimum_size.x = 140
		linha.add_child(etiqueta)
		if _mundial["seu_time"]["classificado"]:
			if i == garantido:
				_chip(etiqueta, "garantido", PASSOU, Color("#163A2B"), Color("#2A6B4E")).position.y = 8
			elif i == garantido + 1 and garantido >= 0:
				_chip(etiqueta, "próximo degrau", OURO_CLARO, Color("#2E2410"), BORDA_OURO).position.y = 8


func _indice_garantido() -> int:
	var seu: Dictionary = _mundial["seu_time"]
	if not seu["classificado"]:
		return -1
	var situacao: String = seu["situacao"]
	if situacao != "ativo":
		return ORDEM_PREMIOS.find(situacao)
	if _mundial["fase"] in ["play_in", "suica"]:
		return 1
	var chave: Dictionary = _mundial.get("mata_mata", {})
	for etapa: Array in [["final", 4], ["semifinal", 3], ["quartas", 2]]:
		for serie: Dictionary in chave.get(etapa[0], []):
			if serie["a"].get("eh_jogador", false) or serie["b"].get("eh_jogador", false):
				return etapa[1]
	return 2


func _regioes_vivas(pai: Node) -> void:
	var quadro: BoxContainer = _cartao(pai, "Quem ainda está vivo")
	var vivos_total: int = 0
	for regiao: Dictionary in Jogo.regioes_mundiais():
		var times: Array = _mundial.get("times", []).filter(func(time: Dictionary) -> bool: return time.get("regiao", "") == regiao["id"])
		if times.is_empty():
			continue
		var vivos: int = times.filter(func(time: Dictionary) -> bool: return time["situacao"] in ["ativo", "campeao"]).size()
		vivos_total += vivos
		var linha: BoxContainer = V.linha(quadro, 12)
		linha.custom_minimum_size.y = 34
		_emblema(linha, regiao["id"], 24).size_flags_vertical = SIZE_SHRINK_CENTER
		var nome: Label = V.rotulo(linha, regiao["nome"], 15, TEXTO)
		nome.custom_minimum_size.x = 118
		nome.size_flags_vertical = SIZE_SHRINK_CENTER
		var barras: BoxContainer = V.linha(linha, 4)
		barras.size_flags_horizontal = SIZE_EXPAND_FILL
		for k: int in range(times.size()):
			var barra: Panel = Panel.new()
			var cor: Color = EmblemaRegiao.cor_da(regiao["id"]) if k < vivos else Color("#2A2448")
			barra.add_theme_stylebox_override("panel", _estilo(cor, cor, 0, 3, Color.TRANSPARENT, 0))
			barra.custom_minimum_size.y = 8
			barra.size_flags_horizontal = SIZE_EXPAND_FILL
			barra.size_flags_vertical = SIZE_SHRINK_CENTER
			barras.add_child(barra)
		V.rotulo(linha, "%d de %d" % [vivos, times.size()], 14, SUAVE).size_flags_vertical = SIZE_SHRINK_CENTER
	var nota: Array = _mundial.get("lideres", {}).get("nota", [])
	if not nota.is_empty():
		quadro.add_child(HSeparator.new())
		var linha: BoxContainer = V.linha(quadro, 10)
		V.rotulo(linha, "MELHOR NOTA", 12, SUAVE).size_flags_vertical = SIZE_SHRINK_CENTER
		V.rotulo(linha, str(nota[0]["apelido"]), 16, TEXTO, true)
		V.rotulo(linha, _decimal(nota[0]["valor"]), 24, OURO_CLARO)


# ---------------------------------------------------------------- play-in

func _play_in() -> void:
	_secao("Play-in", "Dois grupos em dupla eliminação em melhor de três. Duas vitórias levam à fase suíça; duas derrotas mandam para casa.")
	var grupos: Dictionary = _mundial.get("grupos_play_in", {})
	if grupos.is_empty():
		_vazio("Os grupos aparecem quando o Mundial for definido.")
		return
	var nomes: Dictionary = {"abertura": "Abertura", "vencedores": "Vencedores", "eliminacao": "Perdedores", "decisiva": "Decisiva"}
	var notas: Dictionary = {"vencedores": ["quem vence passa", PASSOU], "eliminacao": ["quem perde cai", CAIU], "decisiva": ["vale a última vaga", OURO_CLARO]}
	for id: String in grupos:
		var coluna: BoxContainer = _cartao(_conteudo, "Grupo " + id)
		var corpo: BoxContainer = V.linha(coluna, 22)
		var series: Array = _mundial["play_in"].filter(func(serie: Dictionary) -> bool: return serie["info"]["grupo"] == id)
		var fluxo: GridContainer = _grade(corpo, 3, 300, 18)
		fluxo.size_flags_horizontal = SIZE_EXPAND_FILL
		for etapas: Array in [["abertura"], ["vencedores", "eliminacao"], ["decisiva"]]:
			var trilha: BoxContainer = V.linha(fluxo, 14, true)
			trilha.alignment = BoxContainer.ALIGNMENT_CENTER
			trilha.size_flags_horizontal = SIZE_EXPAND_FILL
			trilha.custom_minimum_size.x = 290
			for etapa: String in etapas:
				var achadas: Array = series.filter(func(serie: Dictionary) -> bool: return serie["info"]["jogo"] == etapa)
				var topo: BoxContainer = V.linha(trilha, 8)
				V.rotulo(topo, nomes[etapa].to_upper(), 12, SUAVE).size_flags_horizontal = SIZE_EXPAND_FILL
				if notas.has(etapa):
					V.rotulo(topo, notas[etapa][0], 12, notas[etapa][1])
				if achadas.is_empty():
					var espera: PanelContainer = _painel(trilha, Color.TRANSPARENT, BORDA_FORTE, 18, 12)
					V.rotulo(espera, "A definir", 14, APAGADO).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				for serie: Dictionary in achadas:
					_cartao_serie(trilha, "", serie, true)
		var avancaram: Array[String] = []
		for serie: Dictionary in series:
			var vencedor: String = serie["vencedor"]
			if serie["info"]["jogo"] in ["vencedores", "decisiva"] and not vencedor.is_empty():
				avancaram.append(vencedor)
		var lista: BoxContainer = V.linha(corpo, 8, true)
		lista.custom_minimum_size.x = 330
		lista.alignment = BoxContainer.ALIGNMENT_CENTER
		for time_id: String in grupos[id]:
			var time: Dictionary = _times[time_id]
			var situacao: String = str(time["situacao"])
			var passou: bool = time_id in avancaram
			var caiu: bool = situacao == "play_in"
			var cor: Color = OURO if passou else (CAIU if caiu else BORDA_FORTE)
			var item: PanelContainer = _painel(lista, Color(cor, 0.08) if passou or caiu else ELEVADO, cor.darkened(0.45), 8, 10)
			var linha: BoxContainer = V.linha(item, 8)
			_botao_time(linha, time, true, caiu)
			if caiu:
				_rotulo_central(linha, "Eliminado", 13, CAIU)
			elif passou:
				_rotulo_central(linha, "Avançou", 13, OURO_CLARO)


# ---------------------------------------------------------------- fase suíça

func _suica() -> void:
	_secao("Fase suíça", "Cada rodada junta quem tem a mesma campanha. Três vitórias classificam. Três derrotas eliminam.")
	var rodada_atual: int = int(_mundial.get("rodada_suica", 0))
	if rodada_atual == 0:
		_vazio("A primeira rodada é sorteada após o play-in.")
		return
	var rodada: int = _rodada if _rodada > 0 else rodada_atual
	var escada: GridContainer = _grade(_conteudo, 5, 250, 16)
	for i: int in range(1, 6):
		var coluna: BoxContainer = V.linha(escada, 10, true)
		coluna.size_flags_horizontal = SIZE_EXPAND_FILL
		var botao: Button = _aba(coluna, "Rodada %d" % i, _selecionar_rodada.bind(i), i == rodada, 22)
		botao.name = "RodadaSuica%d" % i
		botao.disabled = i > rodada_atual
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var grupos: Dictionary = {}
		for serie: Dictionary in _mundial["suica"]:
			var info: Dictionary = serie["info"]
			if int(info["rodada"]) != i:
				continue
			var campanha: String = info["campanha"]
			if not grupos.has(campanha):
				grupos[campanha] = []
			grupos[campanha].append(serie)
		var campanhas: Array = grupos.keys()
		campanhas.sort_custom(func(a: String, b: String) -> bool: return a > b)
		for campanha: String in campanhas:
			var cabecalho: BoxContainer = V.linha(coluna, 8)
			var decisivo: bool = grupos[campanha].any(func(serie: Dictionary) -> bool: return serie["info"].get("decisiva", false))
			V.rotulo(cabecalho, campanha.replace("-", "–"), 22, OURO_CLARO if decisivo else TEXTO)
			_chip(cabecalho, "MD3 decisiva" if decisivo else "melhor de 1", OURO_CLARO if decisivo else SUAVE,
				Color("#2E2410") if decisivo else Color("#1B1638"), BORDA_OURO if decisivo else BORDA).size_flags_vertical = SIZE_SHRINK_CENTER
			for serie: Dictionary in grupos[campanha]:
				_cartao_serie(coluna, "", serie, true)
		if grupos.is_empty():
			var espera: PanelContainer = _painel(coluna, Color.TRANSPARENT, BORDA_FORTE, 18, 12)
			V.rotulo(espera, "Confrontos a definir", 14, APAGADO).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_campanhas_suicas()


func _selecionar_rodada(numero: int) -> void:
	_rodada = numero
	_trocar_aba("suica")
	(_conteudo.find_child("RodadaSuica%d" % numero, true, false) as Button).grab_focus()


func _campanhas_suicas() -> void:
	var colunas: GridContainer = _grade(_conteudo, 3, 300, 16)
	var em_disputa: BoxContainer = _cartao(colunas, "Em disputa")
	var classificados: BoxContainer = _cartao(colunas, "Classificados", BORDA_OURO)
	var eliminados: BoxContainer = _cartao(colunas, "Eliminados", Color("#5A2A36"))
	for time: Dictionary in _mundial["times"]:
		var situacao: String = time["situacao"]
		if situacao == "play_in":
			continue
		var campanha: Dictionary = time["campanha"]
		var fora: bool = situacao == "suica"
		var destino: BoxContainer = eliminados if fora else (classificados if int(campanha["v"]) == 3 else em_disputa)
		var linha: BoxContainer = V.linha(destino)
		_botao_time(linha, time, false, fora)
		_rotulo_central(linha, _campanha(campanha), 18, CAIU if fora else (OURO_CLARO if int(campanha["v"]) == 3 else PRISMA))
	for coluna: BoxContainer in [em_disputa, classificados, eliminados]:
		if coluna.get_child_count() == 1:
			V.rotulo(coluna, "—", 16, APAGADO)


# ---------------------------------------------------------------- mata-mata

func _mata_mata() -> void:
	_secao("Mata-mata", "Oito equipes, chave fixa pela campanha na fase suíça. Melhor de cinco com fearless.")
	var chave: Dictionary = _mundial.get("mata_mata", {})
	var fases: Array[String] = ["quartas", "semifinal", "final"]
	if chave.get("quartas", []).is_empty():
		_vazio("A chave é montada quando a fase suíça terminar.")
		return
	_palco_final(chave)
	var grade: GridContainer = _grade(_conteudo, 3, 300, 40)
	var trilhas: Array[Array] = [[], [], []]
	for i: int in range(fases.size()):
		var fase: String = fases[i]
		var coluna: BoxContainer = _cartao(grade, FASES[fase], OURO if fase == "final" else BORDA)
		var series: Array = chave.get(fase, [])
		var data: String = V.dia(int(series[0]["dia"])) if not series.is_empty() else "Data a definir"
		V.rotulo(coluna, data, 13, APAGADO)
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
	if not _leve:
		grade.set_meta("progresso", 0.0)
		var animacao: Tween = Movimento.criar(grade)
		animacao.tween_method(func(valor: float) -> void:
			grade.set_meta("progresso", valor)
			grade.queue_redraw(), 0.0, 1.0, 1.4).set_delay(0.25)
	var resultado: Dictionary = _mundial.get("resultado", {})
	if not resultado.is_empty():
		var campeao: BoxContainer = _cartao(_conteudo, "Campeão mundial", OURO)
		_botao_time(campeao, resultado["campeao"])


func _palco_final(chave: Dictionary) -> void:
	var painel: PanelContainer = _painel(_conteudo, Color("#05030C"), BORDA_OURO, 0, 16)
	painel.clip_contents = true
	var palco: Control = Control.new()
	palco.custom_minimum_size.y = 360
	painel.add_child(palco)
	var arena: ArenaPrisma = ArenaPrisma.new()
	palco.add_child(arena)
	arena.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_cobertura(palco, [Color(FUNDO, 0.92), Color(FUNDO, 0.67), Color(FUNDO, 0.19),
		Color(FUNDO, 0.67), Color(FUNDO, 0.92)], [0.0, 0.29, 0.5, 0.71, 1.0])
	var trofeu: Control = _trofeu_girando(palco, Vector2(255, 340))
	trofeu.anchor_left = 0.5
	trofeu.anchor_right = 0.5
	trofeu.offset_left = -128.0
	trofeu.offset_right = 128.0
	trofeu.offset_top = 10.0
	trofeu.offset_bottom = 350.0
	var finais: Array = chave.get("final", [])
	var final: Dictionary = finais[0] if not finais.is_empty() else {}
	var tem_placar: bool = not final.get("jogos", []).is_empty()
	var lados: Array[Dictionary] = [{}, {}]
	if not final.is_empty():
		lados = [final["a"], final["b"]]
	else:
		var origem: Dictionary = _origens_chave(chave.get("semifinal", []), 0, "semifinal")
		lados = [origem.get("a", {}), origem.get("b", {})]
	for k: int in range(2):
		var caixa: BoxContainer = V.linha(palco, 8, true)
		caixa.alignment = BoxContainer.ALIGNMENT_CENTER
		caixa.anchor_top = 0.5
		caixa.anchor_bottom = 0.5
		caixa.anchor_left = 0.5
		caixa.anchor_right = 0.5
		caixa.offset_top = -116.0
		caixa.offset_bottom = 104.0
		caixa.offset_left = -560.0 if k == 0 else 190.0
		caixa.offset_right = -190.0 if k == 0 else 560.0
		var time: Dictionary = lados[k]
		if not str(time.get("id", "")).is_empty():
			var centro: CenterContainer = CenterContainer.new()
			caixa.add_child(centro)
			_identidade(centro, _times.get(time["id"], time), 82)
		var vencedor: bool = tem_placar and str(final.get("vencedor", "")) == str(time.get("id", ""))
		var nome: Label = V.texto_longo(caixa, str(time.get("nome", "A definir")), 32, OURO_CLARO if vencedor else TEXTO)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var regiao: String = str(_times.get(time.get("id", ""), {}).get("regiao_nome", ""))
		if not regiao.is_empty():
			V.rotulo(caixa, regiao, 14, SUAVE).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if tem_placar:
			var lado: String = "a" if k == 0 else "b"
			var placar: Label = _rotulo_central(caixa, str(final["vitorias"][lado]), 46, OURO_CLARO if vencedor else SUAVE)
			placar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			placar.name = "VitoriasFinal" + lado.to_upper()
	var formato: String = V.formato_serie(final)
	var legenda: String = "GRANDE FINAL" if formato.is_empty() else "GRANDE FINAL · %s · FEARLESS" % formato
	var rodape: CenterContainer = CenterContainer.new()
	rodape.mouse_filter = MOUSE_FILTER_IGNORE
	palco.add_child(rodape)
	rodape.anchor_right = 1.0
	rodape.anchor_top = 1.0
	rodape.anchor_bottom = 1.0
	rodape.offset_top = -37.0
	rodape.offset_bottom = -10.0
	_chip(rodape, legenda, OURO_CLARO, Color(FUNDO, 0.96), BORDA_OURO)


func _conectar_chave(grade: GridContainer, trilhas: Array[Array]) -> void:
	if grade.columns != 3:
		return
	var progresso: float = float(grade.get_meta("progresso", 1.0))
	var origem: Vector2 = grade.global_position
	for coluna: int in range(2):
		for i: int in range(trilhas[coluna].size()):
			var saida: Rect2 = trilhas[coluna][i].get_global_rect()
			var entrada: Rect2 = trilhas[coluna + 1][floori(float(i) / 2.0)].get_global_rect()
			var a: Vector2 = Vector2(saida.end.x + 14.0, saida.get_center().y) - origem
			var b: Vector2 = Vector2(entrada.position.x - 14.0, entrada.get_center().y) - origem
			var meio: float = (a.x + b.x) * 0.5
			var pontos: PackedVector2Array = _parcial(PackedVector2Array([a, Vector2(meio, a.y), Vector2(meio, b.y), b]), progresso)
			if pontos.size() >= 2:
				grade.draw_polyline(pontos, Color("#6A5CB8").lerp(OURO, 0.25 * coluna), 2.0, true)


static func _parcial(pontos: PackedVector2Array, progresso: float) -> PackedVector2Array:
	if progresso >= 1.0:
		return pontos
	var total: float = 0.0
	for i: int in range(pontos.size() - 1):
		total += pontos[i].distance_to(pontos[i + 1])
	var resta: float = total * progresso
	var saida: PackedVector2Array = PackedVector2Array([pontos[0]])
	for i: int in range(pontos.size() - 1):
		var trecho: float = pontos[i].distance_to(pontos[i + 1])
		if resta <= trecho:
			saida.append(pontos[i].lerp(pontos[i + 1], resta / maxf(trecho, 0.001)))
			return saida
		resta -= trecho
		saida.append(pontos[i + 1])
	return saida


func _origens_chave(series: Array, chave: int, fase: String) -> Dictionary:
	var lados: Dictionary = {}
	for i: int in range(2):
		var indice: int = 2 * chave + i
		var nome: String = "Vencedor da %s %d" % ["quarta" if fase == "quartas" else "semifinal", indice + 1]
		var lado: Dictionary = {"nome": nome}
		for serie: Dictionary in series:
			var vencedor: String = serie["vencedor"]
			if int(serie["info"].get("chave", 0)) == indice and not vencedor.is_empty():
				lado = {"nome": serie["a"]["nome"] if serie["a"]["id"] == vencedor else serie["b"]["nome"]}
				break
		lados["a" if i == 0 else "b"] = lado
	return lados


func _cartao_serie(pai: Node, titulo: String, serie: Dictionary, compacto: bool = false) -> BoxContainer:
	var a: Dictionary = serie.get("a", {})
	var b: Dictionary = serie.get("b", {})
	var sua: bool = a.get("eh_jogador", false) or b.get("eh_jogador", false)
	var decisiva: bool = serie.get("info", {}).get("decisiva", false)
	var painel: PanelContainer = _painel(pai, Color("#2A2010") if sua else ELEVADO, OURO if sua else (Color("#5C4A20") if decisiva else BORDA), 8 if compacto else 12, 12)
	painel.size_flags_horizontal = SIZE_EXPAND_FILL
	if sua:
		_respirar(painel.get_theme_stylebox("panel") as StyleBoxFlat, painel)
	_vivo(painel, 1.02)
	var corpo: BoxContainer = V.linha(painel, 4 if compacto else 8, true)
	var topo: BoxContainer = V.linha(corpo, 6)
	var formato: String = V.formato_serie(serie)
	var data: String = V.dia(int(serie.get("dia", 0)))
	V.rotulo(topo, titulo if not titulo.is_empty() else data, 13, SUAVE, true)
	if sua:
		_chip(topo, "VOCÊ", Color("#1A1205"), OURO, OURO_CLARO).size_flags_vertical = SIZE_SHRINK_CENTER
	if decisiva:
		_rotulo_central(topo, "Decisiva", 13, OURO_CLARO)
	if not formato.is_empty():
		_rotulo_central(topo, formato, 13, OURO)
	if not data.is_empty() and not titulo.is_empty() and not compacto:
		V.rotulo(corpo, data, 13, APAGADO)
	var placar: Dictionary = serie.get("vitorias", {})
	var vencedor_id: String = str(serie.get("vencedor", ""))
	for lado: String in ["a", "b"]:
		var time: Dictionary = serie.get(lado, {})
		var linha: BoxContainer = V.linha(corpo, 8)
		var perdeu: bool = not vencedor_id.is_empty() and vencedor_id != time.get("id")
		_botao_time(linha, time, compacto, perdeu)
		if not placar.is_empty():
			var venceu: bool = not vencedor_id.is_empty() and vencedor_id == time.get("id")
			_rotulo_central(linha, str(placar[lado]) if not serie["jogos"].is_empty() else "–",
				22, OURO_CLARO if venceu else APAGADO)
	if not serie.get("jogos", []).is_empty():
		var analise: Button = _botao(topo if compacto else corpo, "Ver jogos", _abrir_detalhe.bind({
			"tipo": "serie", "serie": serie, "titulo": titulo if not titulo.is_empty() else "Série da fase suíça",
		}), false, 13)
		if compacto:
			analise.custom_minimum_size.y = 26
			analise.tooltip_text = data
		analise.size_flags_horizontal = SIZE_SHRINK_END
	return corpo


func _detalhes_serie(serie: Dictionary, titulo: String) -> void:
	_secao(titulo, "%s · %s" % [V.formato_serie(serie), V.dia(int(serie["dia"]))])
	var corpo: BoxContainer = _cartao(_conteudo, "Placar da série", BORDA_OURO)
	var placar: BoxContainer = V.linha(corpo, 16)
	_botao_time(placar, serie["a"])
	_rotulo_central(placar, "%d–%d" % [serie["vitorias"]["a"], serie["vitorias"]["b"]], 34, OURO_CLARO)
	_botao_time(placar, serie["b"])
	for i: int in range(serie["jogos"].size()):
		var jogo: Dictionary = serie["jogos"][i]
		var vencedor: String = serie["a"]["nome"] if serie["a"]["id"] == jogo["vencedor"] else serie["b"]["nome"]
		var duracao: int = jogo["duracao"]
		var resultado: String = "%d–%d abates · %s" % [jogo["abates"]["a"], jogo["abates"]["b"], V.duracao(duracao)] if duracao > 0 else "Sem tempo de jogo"
		_linha_dados(corpo, "Jogo %d · %s" % [i + 1, vencedor], resultado)


# ---------------------------------------------------------------- regiões

func _regioes() -> void:
	_secao("Regiões", "Cada região tem um jeito de jogar. Vagas diretas na fase suíça ou no play-in.")
	var regioes: Array[Dictionary] = Jogo.regioes_mundiais()
	var grade: GridContainer = _grade(_conteudo, 3, 440, 20)
	for regiao: Dictionary in regioes:
		var cor: Color = EmblemaRegiao.cor_da(regiao["id"])
		var sua: bool = regiao["nivel"] == "sua"
		var painel: PanelContainer = _painel(grade, PAINEL, cor if sua else Color(cor, 0.4), 0, 16)
		painel.size_flags_horizontal = SIZE_EXPAND_FILL
		painel.clip_contents = true
		_vivo(painel, 1.015)
		var coluna: BoxContainer = V.linha(painel, 0, true)
		var faixa: TextureRect = _faixa(coluna, cor)
		faixa.custom_minimum_size.y = 6
		var margem: MarginContainer = MarginContainer.new()
		for lado: String in ["top", "bottom", "left", "right"]:
			margem.add_theme_constant_override("margin_" + lado, 22)
		coluna.add_child(margem)
		var quadro: BoxContainer = V.linha(margem, 12, true)
		var topo: BoxContainer = V.linha(quadro, 16)
		var selo: PanelContainer = _painel(topo, Color(cor, 0.14), Color(cor, 0.45), 10, 16)
		_emblema(selo, regiao["id"], 46)
		var nomes: BoxContainer = V.linha(topo, 2, true)
		nomes.size_flags_horizontal = SIZE_EXPAND_FILL
		nomes.alignment = BoxContainer.ALIGNMENT_CENTER
		V.rotulo(nomes, regiao["nome"], 36, TEXTO)
		var vagas: Dictionary = regiao["vagas"]
		var diretas: int = int(vagas["suica"])
		var vaga_direta: String = "1 vaga direta" if diretas == 1 else "%d vagas diretas" % diretas
		V.rotulo(nomes, "%s · %d no play-in" % [vaga_direta, int(vagas["play_in"])], 14, SUAVE)
		_chip(topo, NIVEIS.get(regiao["nivel"], ""), TEXTO if not sua else Color("#BFF5D6"), Color("#1B1638"), Color(cor, 0.5)).size_flags_vertical = SIZE_SHRINK_CENTER
		V.texto_longo(quadro, regiao["estilo"], 16, Color("#DAD4F7"))
		var equipes: Array = regiao["times"]
		if sua:
			equipes = Jogo.listar_times().filter(func(time: Dictionary) -> bool:
				return time.get("regiao", "") == regiao["id"] and time.get("liga", "") == "nacional")
			V.rotulo(quadro, "Equipes da Liga Nacional", 13, APAGADO)
		var lista: GridContainer = _grade(quadro, 2, 190, 8)
		for time: Dictionary in equipes:
			var fora: bool = not _mundial.is_empty() and _times.has(time.get("id", "")) and str(_times[time["id"]]["situacao"]) not in ["ativo", "campeao"]
			_botao_time(lista, time, true, fora)


# ---------------------------------------------------------------- histórico

func _historico() -> void:
	_secao("Histórico")
	var edicoes: Array[Dictionary] = Jogo.historico_mundial()
	if edicoes.is_empty():
		_vazio("O histórico começa quando o primeiro Mundial terminar.")
		return
	var escolhido: Dictionary = edicoes.back()
	for edicao: Dictionary in edicoes:
		if int(edicao["ano"]) == _ano_historico:
			escolhido = edicao
	var linha: BoxContainer = V.linha(_conteudo, 22)
	var galeria: GridContainer = _grade(linha, 4, 300, 18)
	galeria.size_flags_horizontal = SIZE_EXPAND_FILL
	for i: int in range(edicoes.size() - 1, -1, -1):
		_cartao_edicao(galeria, edicoes[i], edicoes[i] == escolhido)
	var lado: BoxContainer = V.linha(linha, 18, true)
	lado.custom_minimum_size.x = 400
	var titulos: BoxContainer = _cartao(lado, "Títulos por região")
	var contagem: Dictionary = {}
	for edicao: Dictionary in edicoes:
		var nome: String = str(edicao["campeao_regiao"])
		contagem[nome] = int(contagem.get(nome, 0)) + 1
	for regiao: Dictionary in Jogo.regioes_mundiais():
		var item: BoxContainer = V.linha(titulos, 10)
		item.custom_minimum_size.y = 34
		_emblema(item, regiao["id"], 22).size_flags_vertical = SIZE_SHRINK_CENTER
		V.rotulo(item, regiao["nome"], 15, TEXTO, true)
		var quantidade: int = int(contagem.get(regiao["nome"], 0))
		V.rotulo(item, str(quantidade), 22, OURO_CLARO if quantidade > 0 else APAGADO)
	var grade: GridContainer = _grade(_conteudo, 2, 360)
	var finalistas: BoxContainer = _cartao(grade, "Finalistas do ano %d" % int(escolhido["ano"]), OURO)
	V.rotulo(finalistas, "Campeão · " + str(escolhido["campeao_regiao"]), 15, OURO_CLARO)
	_botao_time(finalistas, escolhido["campeao"])
	V.rotulo(finalistas, "Vice-campeão", 15, SUAVE)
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
			V.rotulo(quadro, "—", 16, APAGADO)
		else:
			_premiado(quadro, item)


func _cartao_edicao(pai: Node, edicao: Dictionary, escolhida: bool) -> void:
	var ano: int = int(edicao["ano"])
	var sua: bool = str(edicao["seu_resultado"]) == "campeao"
	var botao: Button = Button.new()
	botao.name = "Edicao%d" % ano
	botao.custom_minimum_size = Vector2(280, 430)
	botao.size_flags_horizontal = SIZE_EXPAND_FILL
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		var borda: Color = OURO if escolhida or estado in ["hover", "focus"] else (BORDA_OURO if sua else BORDA)
		var estilo: StyleBoxFlat = _estilo(PAINEL if estado == "normal" else ELEVADO, borda, 0, 16)
		if estado == "focus":
			estilo.bg_color = Color.TRANSPARENT
		botao.add_theme_stylebox_override(estado, estilo)
	botao.pressed.connect(func() -> void:
		_ano_historico = ano
		_trocar_aba("historico"))
	pai.add_child(botao)
	_vivo(botao, 1.02)
	var coluna: BoxContainer = V.linha(botao, 6, true)
	coluna.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 18)
	coluna.mouse_filter = MOUSE_FILTER_IGNORE
	var topo: BoxContainer = V.linha(coluna, 8)
	_titulo_ouro(topo, "Ano %d" % ano, 38).size_flags_horizontal = SIZE_EXPAND_FILL
	var resultado: String = COLOCACOES.get(str(edicao["seu_resultado"]), "Não foi")
	_chip(topo, "Você: " + resultado, OURO_CLARO if sua else SUAVE, Color("#3A2A0E") if sua else Color("#1B1638"), BORDA_OURO if sua else BORDA).size_flags_vertical = SIZE_SHRINK_CENTER
	var trofeu: TextureRect = V.imagem(coluna, TROFEU, Vector2(0, 190))
	trofeu.size_flags_horizontal = SIZE_EXPAND_FILL
	var campeao: Dictionary = edicao["campeao"]
	var centro: CenterContainer = CenterContainer.new()
	centro.mouse_filter = MOUSE_FILTER_IGNORE
	coluna.add_child(centro)
	_identidade(centro, campeao, 58)
	var nome: Label = V.rotulo(coluna, str(campeao.get("nome", "")), 28, TEXTO)
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var regiao: Label = V.rotulo(coluna, str(edicao["campeao_regiao"]), 14, SUAVE)
	regiao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mvp: Dictionary = edicao["mvp"]
	if not mvp.is_empty():
		var linha: Label = V.rotulo(coluna, "MVP · " + str(mvp["apelido"]), 14, PRISMA)
		linha.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _premiado(pai: Node, item: Dictionary) -> void:
	V.texto_longo(pai, item["apelido"], 26, TEXTO)
	_botao_time(pai, item["time"])
	V.texto_longo(pai, "%s de média · %d jogos · %d destaques" % [
		_decimal(item["nota_media"]), int(item["jogos"]), int(item["destaques"])], 14, SUAVE)


# ---------------------------------------------------------------- líderes e prêmios

func _lideres() -> void:
	_secao("Líderes do Mundial")
	var dados: Dictionary = _mundial.get("lideres", {})
	if dados.is_empty() or dados.values().all(func(lista: Array) -> bool: return lista.is_empty()):
		_vazio("Os líderes aparecem após as primeiras partidas.")
		return
	var grade: GridContainer = _grade(_conteudo, 3, 300, 16)
	var metricas: Dictionary = {"nota": "Nota média", "destaques": "Destaques", "abates": "Abates",
		"kda": "KDA", "campeoes": "Campeões mais usados"}
	for metrica: String in metricas:
		var coluna: BoxContainer = _cartao(grade, metricas[metrica], BORDA_OURO if metrica == "nota" else BORDA)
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
			V.rotulo(coluna, "—", 16, APAGADO)


func _premios() -> void:
	_secao("Premiação", "Cada equipe recebe o valor da fase em que terminou.")
	var premios: Dictionary = _mundial.get("premios", {})
	if premios.is_empty():
		_vazio("Os valores aparecem quando o Mundial for definido.")
		return
	var linha: BoxContainer = V.linha(_conteudo, 22)
	var escada: BoxContainer = _cartao(linha, "Escada de prêmios")
	escada.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL
	_escada_premios(escada, true)
	var trofeu: Control = _trofeu_girando(linha, Vector2(330, 440))
	trofeu.size_flags_vertical = SIZE_SHRINK_CENTER


# ---------------------------------------------------------------- ficha de equipe

func _ficha_equipe(id: String) -> void:
	var time: Dictionary = Jogo.detalhe_time(id)
	if time.is_empty():
		_vazio("Ficha da equipe indisponível.")
		return
	var clube: BoxContainer = _cartao(_conteudo, "")
	var linha: BoxContainer = V.linha(clube, 16)
	_identidade(linha, time, 72)
	var titulo: BoxContainer = V.linha(linha, 3, true)
	titulo.size_flags_horizontal = SIZE_EXPAND_FILL
	V.texto_longo(titulo, time["nome"], 36, TEXTO)
	var regiao: BoxContainer = V.linha(titulo, 8)
	var id_regiao: String = str(_times.get(id, {}).get("regiao", time.get("regiao", "")))
	if not id_regiao.is_empty():
		_emblema(regiao, id_regiao, 22).size_flags_vertical = SIZE_SHRINK_CENTER
	V.texto_longo(regiao, str(time["regiao_nome"]), 16, PRISMA)
	if time["estrangeiro"]:
		V.texto_longo(clube, "O clube não negocia jogadores com a sua região.", 15, SUAVE)
	var tecnico: String = str(time["tecnico_nome"])
	V.texto_longo(clube, "Comissão técnica · " + (tecnico if not tecnico.is_empty() else "Vaga aberta"), 16, SUAVE)
	var elenco: GridContainer = _grade(_conteudo, 3, 280, 16)
	for jogador: Dictionary in time["elenco"]:
		var ficha: BoxContainer = _cartao(elenco, "")
		var apresentacao: BoxContainer = V.linha(ficha, 12)
		var aparencia: Dictionary = jogador.get("aparencia", {})
		if not aparencia.is_empty():
			var retrato: Retratos = Retratos.new()
			apresentacao.add_child(retrato)
			retrato.configurar(aparencia, 64)
		var dados: BoxContainer = V.linha(apresentacao, 3, true)
		dados.size_flags_horizontal = SIZE_EXPAND_FILL
		V.texto_longo(dados, jogador["apelido"], 21, TEXTO)
		var posicao: String = SistemaClube.nome_posicao(jogador["posicao_titular"], aparencia.get("sexo", "masculino")).capitalize() if jogador["titular"] else "Reserva"
		V.texto_longo(dados, posicao, 14, SUAVE)
		var estatisticas: Dictionary = jogador.get("estatisticas_etapa", {}) if time["estrangeiro"] else {}
		if not estatisticas.is_empty():
			V.texto_longo(ficha, "%d jogos · KDA %s · Nota %s" % [
				int(estatisticas["jogos"]), _decimal(estatisticas["kda"]), _decimal(estatisticas["nota_media"])], 14, SUAVE)
	if time["elenco"].is_empty():
		_vazio("Sem jogadores no elenco.")


# ---------------------------------------------------------------- identidade dos times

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
		var escudo: Escudo = Escudo.new()
		escudo.cor = Color.from_string(str(time.get("cor", "")), PRISMA)
		escudo.sigla = str(time.get("sigla", "?"))
		escudo.custom_minimum_size = Vector2.ONE * lado
		escudo.mouse_filter = MOUSE_FILTER_IGNORE
		pai.add_child(escudo)


func _botao_time(pai: Node, time: Dictionary, compacto: bool = false, apagado: bool = false) -> void:
	var id: String = time.get("id", "")
	if id.is_empty():
		V.texto_longo(pai, str(time.get("nome", "A definir")), 14, APAGADO).size_flags_horizontal = SIZE_EXPAND_FILL
		return
	var linha: BoxContainer = V.linha(pai, 8)
	linha.size_flags_horizontal = SIZE_EXPAND_FILL
	if apagado:
		linha.modulate = Color(1, 1, 1, 0.55)
	_identidade(linha, time, 26 if compacto else 32)
	var jogador: bool = time.get("eh_jogador", false)
	var nome: String = str(time["nome"])
	var botao: Button = Button.new()
	botao.text = nome
	botao.name = "Equipe_" + id
	botao.tooltip_text = nome
	botao.size_flags_horizontal = SIZE_EXPAND_FILL
	botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
	botao.custom_minimum_size.y = 28 if compacto else 36
	botao.add_theme_font_size_override("font_size", 14 if compacto else 15)
	botao.add_theme_color_override("font_color", OURO_CLARO if jogador else TEXTO)
	botao.add_theme_color_override("font_hover_color", Color.WHITE)
	botao.add_theme_stylebox_override("normal", _estilo(Color(OURO, 0.10) if jogador else Color.TRANSPARENT, Color.TRANSPARENT, 6, 8, Color.TRANSPARENT, 0))
	botao.add_theme_stylebox_override("hover", _estilo(Color("#221A45"), BORDA_FORTE, 6, 8, Color.TRANSPARENT, 0))
	botao.add_theme_stylebox_override("pressed", _estilo(Color("#2A2056"), OURO, 6, 8, Color.TRANSPARENT, 0))
	botao.add_theme_stylebox_override("focus", _estilo(Color.TRANSPARENT, OURO, 6, 8, Color.TRANSPARENT, 0))
	botao.pressed.connect(_abrir_detalhe.bind({"tipo": "time", "id": id}))
	linha.add_child(botao)


func _emblema(pai: Node, regiao: String, lado: float) -> Control:
	var emblema: EmblemaRegiao = EmblemaRegiao.new()
	emblema.configurar(regiao, lado)
	pai.add_child(emblema)
	return emblema


# ---------------------------------------------------------------- peças visuais

func _secao(titulo: String, texto: String = "") -> void:
	var linha: BoxContainer = V.linha(_conteudo, 16)
	_titulo_ouro(linha, titulo, 34)
	if not texto.is_empty():
		var explicacao: Label = V.texto_longo(linha, texto, 16, SUAVE)
		explicacao.size_flags_horizontal = SIZE_EXPAND_FILL
		explicacao.size_flags_vertical = SIZE_SHRINK_CENTER


func _vazio(texto: String) -> void:
	V.texto_longo(_cartao(_conteudo, ""), texto, 16, SUAVE)


func _cartao(pai: Node, titulo: String, borda: Color = BORDA, fundo: Color = PAINEL) -> BoxContainer:
	var painel: PanelContainer = _painel(pai, fundo, borda, 18, 16)
	painel.size_flags_horizontal = SIZE_EXPAND_FILL
	var coluna: BoxContainer = V.linha(painel, 10, true)
	if not titulo.is_empty():
		V.texto_longo(coluna, titulo, 22, TEXTO)
	return coluna


func _painel(pai: Node, fundo: Color, borda: Color, margem: int, raio: int) -> PanelContainer:
	var novo: PanelContainer = PanelContainer.new()
	novo.add_theme_stylebox_override("panel", _estilo(fundo, borda, margem, raio))
	pai.add_child(novo)
	return novo


static func _estilo(fundo: Color, borda: Color, margem: int = 14, raio: int = 14, sombra: Color = Color(0, 0, 0, 0.35), tamanho_sombra: int = 10) -> StyleBoxFlat:
	var estilo: StyleBoxFlat = Tema.caixa(fundo, borda, margem, raio)
	estilo.corner_detail = 12
	estilo.anti_aliasing = true
	estilo.shadow_color = sombra
	estilo.shadow_size = tamanho_sombra
	estilo.shadow_offset = Vector2(0, 4)
	return estilo


func _grade(pai: Node, max_colunas: int, largura_celula: float, separacao: int = 14) -> GridContainer:
	var grade: GridContainer = GridContainer.new()
	grade.add_theme_constant_override("h_separation", separacao)
	grade.add_theme_constant_override("v_separation", separacao)
	pai.add_child(grade)
	var ajustar: Callable = func() -> void:
		grade.columns = clampi(floori((grade.size.x + separacao) / (largura_celula + separacao)), 1, max_colunas)
	grade.resized.connect(ajustar)
	ajustar.call_deferred()
	return grade


func _linha_dados(pai: Node, titulo: String, valor: String, descricao: String = "") -> void:
	var linha: BoxContainer = V.linha(_painel(pai, ELEVADO, BORDA, 10, 10), 10)
	var texto: BoxContainer = V.linha(linha, 2, true)
	texto.size_flags_horizontal = SIZE_EXPAND_FILL
	V.texto_longo(texto, titulo, 16, TEXTO)
	if not descricao.is_empty():
		V.texto_longo(texto, descricao, 13, SUAVE)
	_rotulo_central(linha, valor, 18, OURO_CLARO)


func _rotulo_central(pai: Node, texto: String, tamanho: int, cor: Color) -> Label:
	var rotulo: Label = V.rotulo(pai, texto, tamanho, cor)
	rotulo.size_flags_vertical = SIZE_SHRINK_CENTER
	return rotulo


func _titulo_ouro(pai: Node, texto: String, tamanho: int) -> Label:
	var rotulo: Label = V.rotulo(pai, texto, tamanho, Color.WHITE)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = OURO_SHADER
	material.set_shader_parameter("parado", _leve)
	rotulo.material = material
	rotulo.resized.connect(func() -> void: material.set_shader_parameter("tamanho", rotulo.size))
	return rotulo


func _chip(pai: Node, texto: String, cor: Color, fundo: Color, borda: Color, pulsando: bool = false) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var estilo: StyleBoxFlat = _estilo(fundo, borda, 0, 999, Color.TRANSPARENT, 0)
	estilo.content_margin_left = 12
	estilo.content_margin_right = 12
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", estilo)
	chip.mouse_filter = MOUSE_FILTER_IGNORE
	pai.add_child(chip)
	var linha: BoxContainer = V.linha(chip, 7)
	if pulsando:
		var ponto: Panel = Panel.new()
		ponto.add_theme_stylebox_override("panel", _estilo(OURO, OURO, 0, 4, Color.TRANSPARENT, 0))
		ponto.custom_minimum_size = Vector2(8, 8)
		ponto.size_flags_vertical = SIZE_SHRINK_CENTER
		linha.add_child(ponto)
		if not _leve:
			var brilho: Tween = ponto.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			brilho.tween_property(ponto, "modulate:a", 0.35, 0.8)
			brilho.tween_property(ponto, "modulate:a", 1.0, 0.8)
	V.rotulo(linha, texto, 13, cor)
	return chip


func _aba(pai: Node, texto: String, acao: Callable, ativa: bool, tamanho: int = 15) -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 42
	botao.add_theme_font_size_override("font_size", tamanho)
	botao.add_theme_color_override("font_color", OURO_CLARO if ativa else SUAVE)
	botao.add_theme_color_override("font_hover_color", Color.WHITE)
	botao.add_theme_color_override("font_focus_color", OURO_CLARO if ativa else TEXTO)
	botao.add_theme_color_override("font_disabled_color", Color(APAGADO, 0.6))
	for estado: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var estilo: StyleBoxFlat = _estilo(Color("#1A1338") if estado == "hover" else Color.TRANSPARENT, Color.TRANSPARENT, 0, 6, Color.TRANSPARENT, 0)
		estilo.content_margin_left = 16
		estilo.content_margin_right = 16
		estilo.set_border_width_all(0)
		if ativa or estado == "focus":
			estilo.border_color = OURO
			estilo.border_width_bottom = 2
		botao.add_theme_stylebox_override(estado, estilo)
	botao.pressed.connect(acao)
	pai.add_child(botao)
	return botao


func _botao(pai: Node, texto: String, acao: Callable, destaque: bool = false, tamanho: int = 16) -> Button:
	var botao: Button = Button.new()
	botao.text = texto
	botao.custom_minimum_size.y = 40
	botao.add_theme_font_size_override("font_size", tamanho)
	var escuro: Color = Color("#1A1205")
	botao.add_theme_color_override("font_color", escuro if destaque else TEXTO)
	botao.add_theme_color_override("font_hover_color", escuro if destaque else Color.WHITE)
	botao.add_theme_color_override("font_pressed_color", escuro if destaque else Color.WHITE)
	botao.add_theme_color_override("font_focus_color", escuro if destaque else TEXTO)
	var fundo: Color = Color("#E6B860") if destaque else ELEVADO
	var borda: Color = OURO_CLARO if destaque else BORDA_FORTE
	botao.add_theme_stylebox_override("normal", _estilo(fundo, borda, 10, 10, Color(OURO, 0.2) if destaque else Color.TRANSPARENT, 8 if destaque else 0))
	botao.add_theme_stylebox_override("hover", _estilo(fundo.lightened(0.12), OURO, 10, 10, Color(OURO, 0.3), 10))
	botao.add_theme_stylebox_override("pressed", _estilo(fundo.darkened(0.1), OURO, 10, 10, Color.TRANSPARENT, 0))
	botao.add_theme_stylebox_override("focus", _estilo(Color.TRANSPARENT, OURO, 10, 10, Color.TRANSPARENT, 0))
	botao.add_theme_stylebox_override("disabled", _estilo(PAINEL, BORDA, 10, 10, Color.TRANSPARENT, 0))
	botao.pressed.connect(acao)
	pai.add_child(botao)
	_vivo(botao, 1.04)
	return botao


func _cobertura(palco: Control, cores: Array[Color], posicoes: Array[float]) -> TextureRect:
	var gradiente: GradientTexture2D = GradientTexture2D.new()
	gradiente.gradient = Gradient.new()
	gradiente.gradient.colors = PackedColorArray(cores)
	gradiente.gradient.offsets = PackedFloat32Array(posicoes)
	var cobertura: TextureRect = V.imagem(palco, gradiente, Vector2.ZERO)
	cobertura.stretch_mode = TextureRect.STRETCH_SCALE
	cobertura.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return cobertura


func _faixa(pai: Node, cor: Color) -> TextureRect:
	var gradiente: GradientTexture2D = GradientTexture2D.new()
	gradiente.gradient = Gradient.new()
	gradiente.gradient.colors = PackedColorArray([cor, Color(cor, 0.0)])
	var faixa: TextureRect = V.imagem(pai, gradiente, Vector2.ZERO)
	faixa.stretch_mode = TextureRect.STRETCH_SCALE
	return faixa


func _trofeu_girando(pai: Node, tamanho: Vector2) -> Control:
	var caixa: Control = Control.new()
	caixa.custom_minimum_size = tamanho
	caixa.mouse_filter = MOUSE_FILTER_IGNORE
	pai.add_child(caixa)
	var halo: TextureRect = TextureRect.new()
	var luz: GradientTexture2D = GradientTexture2D.new()
	luz.gradient = Gradient.new()
	luz.gradient.colors = PackedColorArray([Color(OURO, 0.34), Color(0.62, 0.45, 1.0, 0.16), Color(0.4, 0.3, 1.0, 0.0)])
	luz.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	luz.fill = GradientTexture2D.FILL_RADIAL
	luz.fill_from = Vector2(0.5, 0.5)
	luz.fill_to = Vector2(1.0, 0.5)
	halo.texture = luz
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.mouse_filter = MOUSE_FILTER_IGNORE
	caixa.add_child(halo)
	halo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	halo.offset_left = -tamanho.x * 0.25
	halo.offset_right = tamanho.x * 0.25
	halo.offset_top = 0.0
	halo.offset_bottom = 0.0
	if not _leve:
		halo.resized.connect(func() -> void: halo.pivot_offset = halo.size * 0.5)
		var respiro: Tween = halo.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		respiro.tween_property(halo, "scale", Vector2.ONE * 1.06, 2.25).from(Vector2.ONE * 0.94)
		respiro.parallel().tween_property(halo, "modulate:a", 1.0, 2.25).from(0.7)
		respiro.tween_property(halo, "scale", Vector2.ONE * 0.94, 2.25)
		respiro.parallel().tween_property(halo, "modulate:a", 0.7, 2.25)
	var giro: GiroTrofeu = GiroTrofeu.new()
	caixa.add_child(giro)
	giro.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return caixa


# ---------------------------------------------------------------- movimento

func _cascata() -> void:
	var itens: Array[Node] = _conteudo.get_children()
	for i: int in range(itens.size()):
		var item: Control = itens[i] as Control
		if item == null:
			continue
		item.modulate.a = 0.0
		var atraso: float = 0.0 if _leve else minf(i * 0.07, 0.5)
		var animacao: Tween = Movimento.criar(item).set_parallel(true)
		animacao.tween_property(item, "modulate:a", 1.0, 0.2 if _leve else 0.6).set_delay(atraso)
		if not _leve:
			item.scale = Vector2.ONE * 0.985
			animacao.tween_property(item, "scale", Vector2.ONE, 0.6).set_delay(atraso)
			item.resized.connect(func() -> void: item.pivot_offset = Vector2(item.size.x * 0.5, 0.0))


func _vivo(controle: Control, escala: float) -> void:
	if _leve:
		return
	controle.resized.connect(func() -> void: controle.pivot_offset = controle.size * 0.5)
	controle.mouse_entered.connect(_escalar.bind(controle, escala))
	controle.mouse_exited.connect(func() -> void:
		if not controle.get_global_rect().has_point(controle.get_global_mouse_position()):
			_escalar(controle, 1.0))


func _escalar(controle: Control, escala: float) -> void:
	var anterior: Variant = controle.get_meta("animacao_escala", null)
	if anterior is Tween and (anterior as Tween).is_valid():
		(anterior as Tween).kill()
	var animacao: Tween = Movimento.criar(controle)
	animacao.tween_property(controle, "scale", Vector2.ONE * escala, 0.22)
	controle.set_meta("animacao_escala", animacao)


func _respirar(estilo: StyleBoxFlat, dono: Node) -> void:
	estilo.shadow_color = Color(OURO, 0.22)
	estilo.shadow_size = 12
	if _leve:
		return
	var animacao: Tween = dono.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	animacao.tween_property(estilo, "shadow_size", 22, 1.3)
	animacao.parallel().tween_property(estilo, "shadow_color", Color(OURO, 0.42), 1.3)
	animacao.tween_property(estilo, "shadow_size", 10, 1.3)
	animacao.parallel().tween_property(estilo, "shadow_color", Color(OURO, 0.18), 1.3)


func _pulsar(controle: Control) -> void:
	if _leve:
		return
	controle.resized.connect(func() -> void: controle.pivot_offset = controle.size * 0.5)
	var animacao: Tween = controle.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	animacao.tween_property(controle, "scale", Vector2.ONE * 1.12, 0.9)
	animacao.tween_property(controle, "scale", Vector2.ONE, 0.9)


# ---------------------------------------------------------------- utilidades

static func _dia_da(series: Array) -> String:
	return V.dia(int(series[0]["dia"])) if not series.is_empty() else ""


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


## Escudo curvo na cor do time, com a sigla, para quem não tem brasão desenhado.
class Escudo:
	extends Control

	const FONTE: Font = preload("res://assets/fontes/barlow_condensed/BarlowCondensed-Bold.ttf")
	var cor: Color = Color.WHITE
	var sigla: String = ""

	func _draw() -> void:
		var escala: float = minf(size.x, size.y) / 40.0
		var deslocamento: Vector2 = (size - Vector2.ONE * 40.0 * escala) * 0.5
		var contorno: PackedVector2Array = PackedVector2Array([Vector2(20, 2), Vector2(35.6, 9), Vector2(35.6, 21.5)])
		for i: int in range(1, 13):
			var t: float = i / 12.0
			contorno.append(Vector2(35.6, 21.5).lerp(Vector2(20, 38), t) + Vector2(sin(t * PI) * 2.5, 0))
		for i: int in range(1, 13):
			var t: float = i / 12.0
			contorno.append(Vector2(20, 38).lerp(Vector2(4.4, 21.5), t) + Vector2(-sin(t * PI) * 2.5, 0))
		contorno.append(Vector2(4.4, 9))
		for i: int in range(contorno.size()):
			contorno[i] = deslocamento + contorno[i] * escala
		var cores: PackedColorArray = PackedColorArray()
		for ponto: Vector2 in contorno:
			var t: float = clampf((ponto.y - deslocamento.y) / (40.0 * escala), 0.0, 1.0)
			cores.append(cor.lerp(cor.darkened(0.45), t))
		draw_polygon(contorno, cores)
		var fechado: PackedVector2Array = contorno.duplicate()
		fechado.append(contorno[0])
		draw_polyline(fechado, Color(1, 1, 1, 0.35), maxf(1.0, escala), true)
		var claro: bool = cor.get_luminance() > 0.55
		var tamanho: int = maxi(8, roundi(12.5 * escala))
		var largura: float = FONTE.get_string_size(sigla, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		draw_string(FONTE, deslocamento + Vector2(20 * escala - largura * 0.5, 24.5 * escala), sigla,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color("#0B0816") if claro else Color.WHITE)
