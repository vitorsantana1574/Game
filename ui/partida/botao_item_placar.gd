extends Button

const Tema = preload("res://ui/temas/tema_draft.gd")
const Icones = preload("res://ui/partida/icones_transmissao.gd")
const PlacarSuperior = preload("res://ui/partida/placar_superior.gd")
const COR_CATEGORIA: Dictionary = {
	"bota": Color("#efc891"), "fisico": Color("#ffae92"), "magico": Color("#d1b5ff"),
	"hibrido": Color("#b4ccff"), "defesa": Color("#81ddd7"), "suporte": Color("#cee6a8"),
}
const DESENHOS: Dictionary = {"cajado": "cajado", "grimorio": "livro", "lamina": "espada", "lanterna": "lanterna",
	"machado": "machado", "manto": "manto", "medalhao": "amuleto", "orbe": "orbe", "sanguessuga": "gota",
	"tocha": "chama", "escudo": "escudo"}

var _ficha: Dictionary


func montar(id: String, ficha: Dictionary) -> void:
	_ficha = ficha
	var categoria: String = ficha.get("categoria", "")
	var cor: Color = COR_CATEGORIA.get(categoria, Tema.SUAVE)
	var nome: String = ficha.get("nome", id.capitalize())
	tooltip_text = nome
	accessibility_name = nome
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(25, 25)
	expand_icon = true
	var desenho: String = DESENHOS.get(id.get_slice("_", 0), "cristal")
	if categoria == "bota":
		desenho = "botas"
	elif desenho == "cristal" and categoria == "magico":
		desenho = "orbe"
	icon = Icones.obter(desenho)
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		add_theme_color_override("icon_" + estado + "_color", cor)
	add_theme_stylebox_override("normal", Tema.caixa(Color("#192733").lerp(cor, 0.12), cor.darkened(0.52), 2))
	add_theme_stylebox_override("hover", Tema.caixa(Color("#253642").lerp(cor, 0.15), cor, 2))


func _make_custom_tooltip(_texto: String) -> Control:
	return detalhes()


func detalhes() -> PanelContainer:
	var painel: PanelContainer = PanelContainer.new()
	painel.add_theme_stylebox_override("panel", Tema.caixa(Color("#101c25"), Color("#ac966b"), 10))
	var coluna: VBoxContainer = VBoxContainer.new()
	painel.add_child(coluna)
	coluna.add_child(_texto_com_quebra("%s  ·  %s ouro" % [tooltip_text, PlacarSuperior.formatar_ouro(_ficha.get("preco", 0))],
		Tema.DOURADO, 15))
	var atributos: Array[String] = []
	for atributo: Dictionary in _ficha.get("atributos", []):
		var nome: String = atributo["nome"]
		var valor: float = atributo["valor"]
		var numero: String = str(int(valor)) if is_equal_approx(valor, roundf(valor)) else str(valor).replace(".", ",")
		var porcentagem: bool = nome.ends_with(" (%)")
		if porcentagem:
			nome = nome.trim_suffix(" (%)")
		atributos.append("%s  %s%s%s" % [nome, "+" if valor > 0 else "", numero, "%" if porcentagem else ""])
	if not atributos.is_empty():
		coluna.add_child(_texto_com_quebra("   ·   ".join(atributos), Tema.TEXTO))
	var passiva: Dictionary = _ficha.get("passiva", {})
	if passiva.is_empty():
		coluna.add_child(Tema.texto("Sem passiva", 13, Tema.SUAVE))
	else:
		coluna.add_child(_texto_com_quebra("Passiva · %s" % passiva["nome"], Tema.DOURADO))
		coluna.add_child(_texto_com_quebra(passiva["descricao"], Tema.SUAVE))
	return painel


static func _texto_com_quebra(texto: String, cor: Color, tamanho: int = 13) -> Label:
	var rotulo: Label = Tema.texto(texto, tamanho, cor)
	rotulo.custom_minimum_size.x = 245.0
	rotulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return rotulo
