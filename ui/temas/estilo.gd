extends RefCounted
## Hierarquia comum da interface. O contexto altera os acentos e preserva a escala.

const FUNDO: Color = Color("#040A16")
const SUPERFICIE: Color = Color("#071226")
const ELEVADA: Color = Color("#081631")
const BORDA: Color = Color("#17305A")
const TEXTO: Color = Color("#E8F0FF")
const SECUNDARIO: Color = Color("#C9D6EE")
const SUAVE: Color = SECUNDARIO
const APAGADO: Color = Color("#8EA3C7")
const AO_VIVO: Color = Color("#FF6B4A")
const ALERTA: Color = Color("#FF8A4C")
const PERIGO: Color = Color("#ffa39b")
const AZUL: Color = Color("#9CC8FF")
const AZUL_ATIVO: Color = Color("#4C8DFF")
const AZUL_FORTE: Color = Color("#1E5FB8")
const VERDE: Color = Color("#bcf1cf")
const OURO: Color = Color("#f3ce91")

const TITULO: int = 48
const PAINEL: int = 29
const CORPO: int = 18
const LEGENDA: int = 14
const NUMERO: int = 34

const INTER: Font = preload("res://assets/fontes/inter/Inter.ttf")
const BARLOW_MEDIUM: Font = preload("res://assets/fontes/barlow_condensed/BarlowCondensed-Medium.ttf")
const BARLOW_SEMIBOLD: Font = preload("res://assets/fontes/barlow_condensed/BarlowCondensed-SemiBold.ttf")
const BARLOW_BOLD: Font = preload("res://assets/fontes/barlow_condensed/BarlowCondensed-Bold.ttf")
const MOLDURA: Texture2D = preload("res://assets/sprites/interface/moldura_premium.webp")
const SELOS: Dictionary = {"Main": AZUL, "Mono": OURO, "Capitão": VERDE, "Indisposto": ALERTA, "Última temporada": SECUNDARIO}


static func acento(competicao: bool) -> Color:
	return AZUL if competicao else VERDE


static func caixa(fundo: Color, borda: Color = BORDA, margem: int = 10, raio: int = 8) -> StyleBoxFlat:
	var visual: StyleBoxFlat = StyleBoxFlat.new()
	visual.bg_color = fundo
	visual.border_color = borda
	visual.set_border_width_all(1)
	visual.set_corner_radius_all(raio)
	visual.content_margin_top = margem
	visual.content_margin_bottom = margem
	visual.content_margin_left = margem
	visual.content_margin_right = margem
	return visual


static func tipografia(fonte: Font, tabular: bool = false) -> Font:
	var variacao: FontVariation = FontVariation.new()
	variacao.base_font = fonte
	variacao.fallbacks = [INTER, ThemeDB.fallback_font] if fonte != INTER else [ThemeDB.fallback_font]
	if tabular:
		variacao.opentype_features = {TextServerManager.get_primary_interface().name_to_tag("tnum"): 1}
	return variacao


static func criar(competicao: bool = false) -> Theme:
	var tema: Theme = Theme.new()
	var cor: Color = acento(competicao)
	tema.default_font = tipografia(INTER, true)
	tema.default_font_size = CORPO
	tema.set_color("font_color", "Label", TEXTO)
	tema.set_stylebox("panel", "PanelContainer", caixa(SUPERFICIE, BORDA, 16))
	tema.set_stylebox("normal", "LineEdit", caixa(FUNDO))
	tema.set_stylebox("focus", "LineEdit", caixa(Color.TRANSPARENT, cor))
	tema.set_stylebox("panel", "PopupPanel", caixa(ELEVADA, BORDA, 15))
	for tipo: String in ["Button", "OptionButton", "CheckButton"]:
		for estado: String in ["font_color", "font_focus_color"]:
			tema.set_color(estado, tipo, TEXTO)
		for estado: String in ["font_hover_color", "font_pressed_color"]:
			tema.set_color(estado, tipo, cor)
		tema.set_color("font_disabled_color", tipo, APAGADO)
		tema.set_stylebox("normal", tipo, caixa(ELEVADA))
		tema.set_stylebox("hover", tipo, caixa(ELEVADA.lerp(cor, 0.12), cor))
		tema.set_stylebox("pressed", tipo, caixa(ELEVADA.lerp(cor, 0.24), cor))
		tema.set_stylebox("disabled", tipo, caixa(SUPERFICIE))
		tema.set_stylebox("focus", tipo, caixa(Color.TRANSPARENT, cor))
	tema.set_type_variation("AcaoPrincipal", "Button")
	tema.set_type_variation("AcaoPerigosa", "Button")
	for tipo: String in ["AcaoPrincipal", "AcaoPerigosa"]:
		var cor_botao: Color = cor if tipo == "AcaoPrincipal" else Color("#502b26")
		var fonte: Color = FUNDO if tipo == "AcaoPrincipal" else Color("#ffe6dc")
		tema.set_stylebox("normal", tipo, caixa(cor_botao, cor_botao))
		tema.set_stylebox("hover", tipo, caixa(cor_botao.lightened(0.12), OURO))
		tema.set_stylebox("pressed", tipo, caixa(cor_botao.darkened(0.14), cor))
		for estado: String in ["font_color", "font_focus_color", "font_hover_color", "font_pressed_color"]:
			tema.set_color(estado, tipo, fonte)
	for estilo: String in ["TituloTela", "TituloPainel", "NumeroGrande", "Legenda"]:
		tema.set_type_variation(estilo, "Label")
		match estilo:
			"TituloTela":
				tema.set_font("font", estilo, tipografia(BARLOW_BOLD))
				tema.set_font_size("font_size", estilo, TITULO)
			"TituloPainel":
				tema.set_font("font", estilo, tipografia(BARLOW_SEMIBOLD))
				tema.set_font_size("font_size", estilo, PAINEL)
			"NumeroGrande":
				tema.set_font("font", estilo, tipografia(BARLOW_MEDIUM, true))
				tema.set_font_size("font_size", estilo, NUMERO)
			"Legenda":
				tema.set_font_size("font_size", estilo, LEGENDA)
				tema.set_color("font_color", estilo, SECUNDARIO)
	return tema


static func janela() -> StyleBoxFlat:
	var visual: StyleBoxFlat = caixa(ELEVADA, BORDA, 16, 11)
	visual.shadow_color = Color("#020711bf")
	visual.shadow_size = 18
	return visual


static func aviso(cor: Color = ALERTA) -> StyleBoxFlat:
	return caixa(ELEVADA.lerp(cor, 0.12), cor.darkened(0.18), 10)


static func moldura(pai: Control) -> NinePatchRect:
	var decoracao: NinePatchRect = NinePatchRect.new()
	decoracao.texture = MOLDURA
	decoracao.draw_center = false
	decoracao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for lado: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		decoracao.set_patch_margin(lado, 24)
	pai.add_child(decoracao)
	decoracao.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return decoracao


static func selo(pai: Node, texto: String) -> Label:
	var visual: Label = Label.new()
	var cor: Color = SELOS.get(texto, SECUNDARIO)
	visual.text = texto
	visual.add_theme_font_size_override("font_size", LEGENDA)
	visual.add_theme_color_override("font_color", cor)
	visual.add_theme_stylebox_override("normal", caixa(SUPERFICIE.lerp(cor, 0.12), cor, 5))
	pai.add_child(visual)
	return visual


static func cartao_jogador(pai: Node, destacado: bool = false) -> PanelContainer:
	return _cartao(pai, destacado, VERDE)


static func cartao_campeao(pai: Node, destacado: bool = false) -> PanelContainer:
	return _cartao(pai, destacado, AZUL)


static func linha_tabela(pai: Node, indice: int, cor: Color = BORDA) -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", caixa(SUPERFICIE if indice % 2 == 0 else ELEVADA, cor, 6))
	pai.add_child(painel)
	return painel


static func _cartao(pai: Node, destacado: bool, cor: Color) -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", caixa(ELEVADA, cor if destacado else BORDA, 12))
	pai.add_child(painel)
	return painel
