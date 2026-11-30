extends VBoxContainer

const Tema = preload("res://ui/temas/tema_draft.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const Fichas = preload("res://ui/partida/fichas_combate.gd")
const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const ARTE: String = "res://assets/sprites/campeoes/fichas_caldeira.webp"
const POSICOES: Dictionary = {"topo": "Topo", "selva": "Selva", "meio": "Meio", "atirador": "Atirador", "suporte": "Suporte"}
const CORES_ITENS: Dictionary = {
	"bota": Color("#d2c3ab"), "fisico": Color("#ffae92"), "magico": Color("#d1b5ff"),
	"hibrido": Color("#b4ccff"), "defesa": Color("#81ddd7"), "suporte": Color("#cee6a8"),
}

var _atlas: Texture2D
var _linhas: Dictionary = {}
var _item_selecionado: Label
var _times: TabContainer
var _botao_azul: Button
var _selecao: ButtonGroup = ButtonGroup.new()


func preparar(partida: Dictionary) -> void:
	_atlas = Texturas.carregar(ARTE)
	add_theme_constant_override("separation", 4)
	var selecao: HBoxContainer = HBoxContainer.new()
	add_child(selecao)
	_times = TabContainer.new()
	_selecao.allow_unpress = false
	_times.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_times.use_hidden_tabs_for_min_size = false
	add_child(_times)
	_item_selecionado = Tema.texto("", 14, Tema.SUAVE)
	_item_selecionado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_item_selecionado)
	for time: int in range(2):
		var rolagem: ScrollContainer = ScrollContainer.new()
		rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_times.add_child(rolagem)
		var nome: String = str(partida["times"][time]["nome"])
		var botao: Button = Tema.botao(nome, func() -> void:
			_times.current_tab = time
			_item_selecionado.text = "")
		botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		botao.tooltip_text = nome
		botao.add_theme_color_override("font_color", Mapa.CORES[time])
		botao.toggle_mode = true
		botao.button_group = _selecao
		if time == 0:
			_botao_azul = botao
			botao.button_pressed = true
		selecao.add_child(botao)
		var linhas: VBoxContainer = VBoxContainer.new()
		linhas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linhas.add_theme_constant_override("separation", 5)
		rolagem.add_child(linhas)
		for jogador: Dictionary in partida["jogadores"]:
			if jogador["time"] == time:
				_montar_linha(linhas, jogador, Mapa.CORES[time])
	_times.tabs_visible = false
	_times.current_tab = 0


func reiniciar() -> void:
	_botao_azul.button_pressed = true
	_times.current_tab = 0
	_item_selecionado.text = ""


func atualizar(quadro: Dictionary) -> void:
	for jogador: Dictionary in quadro.get("campeoes", []):
		var linha: Dictionary = _linhas.get(jogador["jogador"], {})
		if linha.is_empty():
			continue
		linha["estatistica"].text = "Nv. %d    %d/%d/%d    %d CS" % [
			jogador.get("nivel", 1), jogador.get("abates", 0), jogador.get("mortes", 0),
			jogador.get("assistencias", 0), jogador.get("cs", 0)]
		linha["painel"].modulate = Color.WHITE if jogador.get("vivo", true) else Color("#99a5ae")
		var quantidade: int = jogador.get("itens", 0)
		for i: int in range(linha["itens"].size()):
			linha["itens"][i].visible = i < quantidade


func _montar_linha(pai: Control, jogador: Dictionary, cor: Color) -> void:
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.caixa(Color("#101e27"), Color("#30434c"), 6))
	pai.add_child(painel)
	var corpo: HBoxContainer = HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 8)
	painel.add_child(corpo)
	var campeao: String = jogador["campeao_nome"]
	var retrato: int = Fichas.RETRATOS.get(jogador["campeao"], -1)
	if retrato >= 0 and _atlas != null:
		var imagem: TextureRect = TextureRect.new()
		imagem.custom_minimum_size = Vector2(39, 39)
		imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		imagem.tooltip_text = campeao
		var recorte: AtlasTexture = AtlasTexture.new()
		recorte.atlas = _atlas
		recorte.filter_clip = true
		recorte.region = Rect2(retrato * 96, 0, 96, 96)
		imagem.texture = recorte
		corpo.add_child(imagem)
	else:
		var sigla: Label = Tema.texto(campeao.left(2).to_upper(), 17, cor)
		sigla.custom_minimum_size = Vector2(39, 39)
		sigla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sigla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		corpo.add_child(sigla)
	var dados: VBoxContainer = VBoxContainer.new()
	dados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dados.add_theme_constant_override("separation", 1)
	corpo.add_child(dados)
	var nome: Label = Tema.texto("%s · %s" % [jogador["apelido"], campeao], 15, cor)
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	nome.mouse_filter = Control.MOUSE_FILTER_PASS
	nome.tooltip_text = "%s · %s · %s" % [POSICOES.get(jogador["posicao"], ""), jogador["apelido"], campeao]
	dados.add_child(nome)
	var estatistica: Label = Tema.texto("", 14)
	estatistica.tooltip_text = "Nível · Abates/Mortes/Assistências · Tropas abatidas"
	estatistica.mouse_filter = Control.MOUSE_FILTER_PASS
	dados.add_child(estatistica)
	var barra_itens: HBoxContainer = HBoxContainer.new()
	barra_itens.add_theme_constant_override("separation", 4)
	dados.add_child(barra_itens)
	var itens: Array[Button] = []
	for id: String in jogador["itens"]:
		var ficha: Dictionary = Jogo.detalhe_item(id)
		var titulo: String = ficha.get("nome", id.capitalize())
		var cor_item: Color = CORES_ITENS.get(ficha.get("categoria", ""), Tema.SUAVE)
		var botao: Button = Button.new()
		botao.text = _sigla_item(titulo)
		botao.tooltip_text = titulo
		botao.accessibility_name = titulo
		botao.add_theme_font_size_override("font_size", 11)
		botao.add_theme_color_override("font_color", cor_item)
		botao.add_theme_stylebox_override("normal", Tema.caixa(Color("#192934"), cor_item.darkened(0.5), 3))
		botao.pressed.connect(func() -> void: _item_selecionado.text = titulo)
		botao.hide()
		barra_itens.add_child(botao)
		itens.append(botao)
	_linhas[jogador["jogador"]] = {"painel": painel, "estatistica": estatistica, "itens": itens}


static func _sigla_item(nome: String) -> String:
	var sigla: String = ""
	for parte: String in nome.split(" ", false):
		if not parte.to_lower() in ["de", "da", "do", "das", "dos", "e"]:
			sigla += parte.left(1)
	return (sigla if sigla.length() > 1 else nome.left(3)).to_upper()
