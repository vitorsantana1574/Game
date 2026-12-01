extends PanelContainer

signal fechar_pedido

const Tema = preload("res://ui/temas/tema_draft.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const Fichas = preload("res://ui/partida/fichas_combate.gd")
const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const Icones = preload("res://ui/partida/icones_transmissao.gd")
const Item = preload("res://ui/partida/botao_item_placar.gd")
const PlacarSuperior = preload("res://ui/partida/placar_superior.gd")
const ROTAS: Array[String] = ["topo", "selva", "meio", "atirador", "suporte"]
const DESENHOS: Array[String] = ["rota", "gota", "rota", "espada", "escudo"]
const TITULOS: Array[String] = ["A/M/A", "Farm", "Ouro"]
const LARGURAS: Array[int] = [63, 46, 67]
const LARGURA_ITENS: int = 153

var _atlas: Texture2D
var _linhas: Dictionary = {}
var _colunas: Array[Control] = []
var _corpo: VBoxContainer
var _relogio: Label
var _rolagem: ScrollContainer
var _detalhes_item: PanelContainer
var _item_selecionado: Button


func preparar(partida: Dictionary, titulo_painel: String = "Placar individual") -> void:
	_atlas = Texturas.carregar("res://assets/sprites/campeoes/fichas_caldeira.webp")
	add_theme_stylebox_override("panel", Tema.caixa(Color("#12212a"), Color("#657e88"), 9))
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 5)
	add_child(_corpo)
	var topo: HBoxContainer = HBoxContainer.new()
	_corpo.add_child(topo)
	topo.add_child(Tema.texto(titulo_painel, 21))
	_relogio = Tema.texto("00:00", 16, Tema.DOURADO)
	_relogio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_relogio)
	var fechar: Button = Tema.botao("Fechar  ↓", fechar_pedido.emit)
	fechar.accessibility_name = "Fechar placar individual"
	topo.add_child(fechar)
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_corpo.add_child(_rolagem)
	var conteudo: VBoxContainer = VBoxContainer.new()
	conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_theme_constant_override("separation", 4)
	_rolagem.add_child(conteudo)
	var titulo: HBoxContainer = HBoxContainer.new()
	conteudo.add_child(titulo)
	titulo.add_child(_montar_cabecalho(partida["times"][0]["nome"], 0))
	titulo.add_child(_coluna_rota())
	titulo.add_child(_montar_cabecalho(partida["times"][1]["nome"], 1))
	var por_rota: Array[Dictionary] = [{}, {}]
	for jogador: Dictionary in partida["jogadores"]:
		por_rota[int(jogador["time"])][jogador["posicao"]] = jogador
	for i: int in range(ROTAS.size()):
		var rota: String = ROTAS[i]
		var linha: HBoxContainer = HBoxContainer.new()
		conteudo.add_child(linha)
		linha.add_child(_montar_jogador(por_rota[0].get(rota, {}), 0))
		var meio: VBoxContainer = _coluna_rota()
		var simbolo: TextureRect = _imagem(Icones.obter(DESENHOS[i]), 18)
		simbolo.modulate = Tema.DOURADO
		simbolo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		meio.add_child(simbolo)
		var nome_rota: Label = Tema.texto(rota.capitalize(), 13, Tema.SUAVE)
		nome_rota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		meio.add_child(nome_rota)
		linha.add_child(meio)
		linha.add_child(_montar_jogador(por_rota[1].get(rota, {}), 1))


func reiniciar() -> void:
	_rolagem.scroll_vertical = 0
	_limpar_item()


func marcar_tempo(texto: String) -> void:
	_relogio.text = texto


func dimensionar(largura: float) -> void:
	var compacto: bool = largura < 1060.0
	for coluna: Control in _colunas:
		coluna.visible = not compacto
	for linha: Dictionary in _linhas.values():
		linha["corpo"].vertical = compacto
		linha["itens_barra"].custom_minimum_size.x = 0.0 if compacto else LARGURA_ITENS
		for i: int in range(TITULOS.size()):
			linha["valores"][i].custom_minimum_size.x = 0.0 if compacto else LARGURAS[i]
			linha["valores"][i].size_flags_horizontal = Control.SIZE_EXPAND_FILL if compacto else Control.SIZE_FILL
			linha["legendas"][i].visible = compacto


func atualizar(quadro: Dictionary) -> void:
	for jogador: Dictionary in quadro.get("campeoes", []):
		var linha: Dictionary = _linhas.get(jogador["jogador"], {})
		if linha.is_empty():
			continue
		linha["campeao"].text = "%s · Nv. %d" % [linha["nome_campeao"], jogador.get("nivel", 1)]
		linha["valores"][0].text = "%d/%d/%d" % [
			jogador.get("abates", 0), jogador.get("mortes", 0), jogador.get("assistencias", 0)]
		linha["valores"][1].text = str(jogador.get("cs", 0))
		linha["valores"][2].text = PlacarSuperior.formatar_ouro(jogador.get("ouro", 0))
		linha["retrato"].modulate = Color.WHITE if jogador.get("vivo", true) else Color("#8b9297")
		var quantidade: int = jogador.get("itens", 0)
		for i: int in range(linha["itens"].size()):
			var botao: Button = linha["itens"][i]
			botao.visible = i < quantidade
			if i >= quantidade and _item_selecionado == botao:
				_limpar_item()
		for i: int in range(linha["espacos"].size()):
			linha["espacos"][i].visible = i >= quantidade


func _montar_cabecalho(nome: String, time: int) -> VBoxContainer:
	var coluna: VBoxContainer = VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 2)
	var time_nome: Label = Tema.texto(nome, 17, Mapa.CORES[time])
	time_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	coluna.add_child(time_nome)
	var legenda: HBoxContainer = HBoxContainer.new()
	_colunas.append(legenda)
	coluna.add_child(legenda)
	var titulo: Label = Tema.texto("Campeão e jogador", 12, Tema.SUAVE)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legenda.add_child(titulo)
	for i: int in range(TITULOS.size()):
		legenda.add_child(_valor(TITULOS[i], LARGURAS[i], 12, Tema.SUAVE))
	legenda.add_child(_valor("Itens", LARGURA_ITENS, 12, Tema.SUAVE))
	return coluna


func _montar_jogador(jogador: Dictionary, time: int) -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cor: Color = Mapa.CORES[time]
	var borda: StyleBoxFlat = Tema.caixa(Color("#101e28"), cor.darkened(0.62), 5)
	borda.border_width_left = 2
	painel.add_theme_stylebox_override("panel", borda)
	if jogador.is_empty():
		return painel
	var corpo: BoxContainer = BoxContainer.new()
	corpo.add_theme_constant_override("separation", 4)
	painel.add_child(corpo)
	var identidade: HBoxContainer = HBoxContainer.new()
	identidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(identidade)
	var campeao: String = jogador["campeao_nome"]
	var retrato: Control = _retrato(jogador["campeao"], campeao, cor)
	identidade.add_child(retrato)
	var identificacao: VBoxContainer = VBoxContainer.new()
	identificacao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identificacao.add_theme_constant_override("separation", 0)
	identidade.add_child(identificacao)
	var nome: Label = Tema.texto(jogador["apelido"], 16, cor)
	var nome_campeao: Label = Tema.texto(campeao, 12, Tema.SUAVE)
	for rotulo: Label in [nome, nome_campeao]:
		rotulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		rotulo.mouse_filter = Control.MOUSE_FILTER_PASS
		rotulo.tooltip_text = "%s · %s" % [jogador["apelido"], campeao]
		identificacao.add_child(rotulo)
	var numeros: HBoxContainer = HBoxContainer.new()
	numeros.add_theme_constant_override("separation", 0)
	corpo.add_child(numeros)
	var valores: Array[Label] = []
	var legendas: Array[Label] = []
	for i: int in range(TITULOS.size()):
		var coluna: VBoxContainer = VBoxContainer.new()
		coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		coluna.alignment = BoxContainer.ALIGNMENT_CENTER
		coluna.add_theme_constant_override("separation", 0)
		numeros.add_child(coluna)
		var valor: Label = _valor("0", LARGURAS[i], 15, Tema.DOURADO if i == 2 else Tema.TEXTO)
		valor.tooltip_text = "Abates / Mortes / Assistências" if i == 0 else TITULOS[i]
		valor.mouse_filter = Control.MOUSE_FILTER_PASS
		coluna.add_child(valor)
		var legenda: Label = _valor(TITULOS[i], 0, 11, Tema.SUAVE)
		coluna.add_child(legenda)
		valores.append(valor)
		legendas.append(legenda)
	var barra: HBoxContainer = HBoxContainer.new()
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.custom_minimum_size.x = LARGURA_ITENS
	barra.add_theme_constant_override("separation", 3)
	corpo.add_child(barra)
	var itens: Array[Button] = []
	var espacos: Array[Control] = []
	var compras: Array = jogador.get("itens", [])
	for i: int in range(maxi(5, compras.size())):
		var espaco: Panel = Panel.new()
		espaco.add_theme_stylebox_override("panel", Tema.caixa(Color("#0b171f"), Color("#2b3f4b"), 0))
		espaco.custom_minimum_size = Vector2(25, 25)
		espaco.tooltip_text = "Espaço de item vazio"
		barra.add_child(espaco)
		espacos.append(espaco)
		if i >= compras.size():
			continue
		var botao: Item = Item.new()
		var id: String = compras[i]
		botao.montar(id, Jogo.detalhe_item(id))
		botao.pressed.connect(_mostrar_item.bind(botao))
		botao.hide()
		barra.add_child(botao)
		itens.append(botao)
	_linhas[jogador["jogador"]] = {"corpo": corpo, "retrato": retrato, "campeao": nome_campeao,
		"nome_campeao": campeao, "valores": valores, "legendas": legendas, "itens_barra": barra,
		"itens": itens, "espacos": espacos}
	return painel


func _mostrar_item(botao: Item) -> void:
	var repetir: bool = _item_selecionado == botao
	_limpar_item()
	if not repetir:
		_item_selecionado = botao
		_detalhes_item = botao.detalhes()
		_corpo.add_child(_detalhes_item)


func _limpar_item() -> void:
	if is_instance_valid(_detalhes_item):
		_detalhes_item.hide()
		_detalhes_item.queue_free()
	_detalhes_item = null
	_item_selecionado = null


func _retrato(id: String, nome: String, cor: Color) -> Control:
	var moldura: PanelContainer = PanelContainer.new()
	moldura.add_theme_stylebox_override("panel", Tema.caixa(Color("#1b303b"), cor.darkened(0.45), 1))
	moldura.tooltip_text = nome
	var i: int = Fichas.RETRATOS.get(id, -1)
	if i >= 0 and _atlas != null:
		var recorte: AtlasTexture = AtlasTexture.new()
		recorte.atlas = _atlas
		recorte.filter_clip = true
		recorte.region = Rect2(i * 96, 0, 96, 96)
		moldura.add_child(_imagem(recorte, 36))
	else:
		var sigla: Label = _valor(nome.left(2).to_upper(), 36, 16, cor)
		sigla.custom_minimum_size.y = 36
		moldura.add_child(sigla)
	return moldura


static func _coluna_rota() -> VBoxContainer:
	var meio: VBoxContainer = VBoxContainer.new()
	meio.custom_minimum_size.x = 65
	meio.alignment = BoxContainer.ALIGNMENT_CENTER
	meio.add_theme_constant_override("separation", 1)
	return meio


static func _imagem(textura: Texture2D, lado: float) -> TextureRect:
	var imagem: TextureRect = TextureRect.new()
	imagem.texture = textura
	imagem.custom_minimum_size = Vector2.ONE * lado
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return imagem


static func _valor(texto: String, largura: float, fonte: int, cor: Color) -> Label:
	var rotulo: Label = Tema.texto(texto, fonte, cor)
	rotulo.custom_minimum_size.x = largura
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return rotulo
