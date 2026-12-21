extends RefCounted
## Aparência e elementos reutilizados pelas telas da Liga.

const BASE: String = "res://assets/sprites/liga/"
const TEMA = preload("res://ui/temas/estilo.gd")
const FUNDO: Color = TEMA.FUNDO
const PAINEL: Color = TEMA.SUPERFICIE
const BORDA: Color = TEMA.BORDA
const TEXTO: Color = TEMA.TEXTO
const SUAVE: Color = TEMA.SECUNDARIO
const MENTA: Color = TEMA.AZUL
const OURO: Color = TEMA.OURO
const ALERTA: Color = TEMA.ALERTA
const AZUL: Color = TEMA.AZUL
const TITULOS: Dictionary = {"pontos": "Fase de pontos", "playoffs": "Playoffs", "encerrada": "Etapa encerrada"}


static func caixa(fundo: Color, borda: Color = BORDA, margem: int = 0, raio: int = 8) -> StyleBoxFlat:
	return TEMA.caixa(fundo, borda, margem, raio)


static func painel(pai: Node, fundo: Color = PAINEL, borda: Color = BORDA, margem: int = 14) -> PanelContainer:
	var novo: PanelContainer = PanelContainer.new()
	novo.add_theme_stylebox_override("panel", caixa(fundo, borda, margem))
	pai.add_child(novo)
	return novo


static func linha(pai: Node, distancia: int = 8, vertical: bool = false) -> BoxContainer:
	var novo: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	novo.add_theme_constant_override("separation", distancia)
	pai.add_child(novo)
	return novo


static func rotulo(pai: Node, texto: String, tamanho: int, cor: Color = TEXTO, flex: bool = false) -> Label:
	var novo: Label = Label.new()
	novo.text = texto
	novo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	novo.add_theme_color_override("font_color", cor)
	novo.add_theme_font_size_override("font_size", tamanho)
	if tamanho >= 38:
		novo.theme_type_variation = "TituloTela"
	elif tamanho >= 18:
		novo.theme_type_variation = "NumeroGrande" if texto.left(1).is_valid_int() else "TituloPainel"
	if flex:
		novo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		novo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pai.add_child(novo)
	return novo


static func texto_longo(pai: Node, texto: String, tamanho: int, cor: Color = SUAVE) -> Label:
	var novo: Label = rotulo(pai, texto, tamanho, cor)
	novo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return novo


static func botao(pai: Node, texto: String, acao: Callable, ativo: bool = false, tamanho: int = 16) -> Button:
	var novo: Button = Button.new()
	novo.text = texto
	novo.custom_minimum_size.y = 38
	novo.add_theme_font_size_override("font_size", tamanho)
	novo.add_theme_stylebox_override("normal", caixa(Color("#153660") if ativo else TEMA.ELEVADA, TEMA.AZUL_ATIVO if ativo else BORDA, 7))
	novo.add_theme_stylebox_override("hover", caixa(Color("#1c4072"), TEMA.AZUL_ATIVO, 7))
	novo.add_theme_stylebox_override("pressed", caixa(TEMA.AZUL_FORTE, MENTA, 7))
	novo.add_theme_stylebox_override("disabled", caixa(TEMA.SUPERFICIE, BORDA, 7))
	novo.add_theme_stylebox_override("focus", caixa(Color.TRANSPARENT, OURO))
	novo.pressed.connect(acao)
	pai.add_child(novo)
	return novo


static func imagem(pai: Node, textura: Texture2D, dimensao: Vector2) -> TextureRect:
	var nova: TextureRect = TextureRect.new()
	nova.texture = textura
	nova.custom_minimum_size = dimensao
	nova.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	nova.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	nova.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(nova)
	return nova


static func textura(nome: String) -> Texture2D:
	var caminho: String = BASE + nome
	if ResourceLoader.exists(caminho):
		return load(caminho) as Texture2D
	return null


static func moeda(valor: int) -> String:
	return "R$ " + inteiro(valor)


static func inteiro(valor: int) -> String:
	var digitos: String = str(valor)
	var escrito: String = ""
	for indice: int in range(digitos.length()):
		if indice > 0 and (digitos.length() - indice) % 3 == 0:
			escrito += "."
		escrito += digitos[indice]
	return escrito


static func duracao(segundos: int) -> String:
	return "%02d:%02d" % [floori(segundos / 60.0), segundos % 60]


static func dia(absoluto: int) -> String:
	return str(Calendario.data(absoluto).get("texto", "")) if absoluto > 0 else ""


static func formato_serie(serie: Dictionary) -> String:
	var melhor_de: int = int(serie.get("melhor_de", 0))
	return "MD%d" % melhor_de if melhor_de > 0 else ""
