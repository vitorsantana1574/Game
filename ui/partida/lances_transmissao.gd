extends PanelContainer

signal ir_para(segundo: int)

const Tema = preload("res://ui/temas/tema_draft.gd")
const Icones = preload("res://ui/partida/icones_transmissao.gd")
const NOMES: Dictionary = {
	"inicio": "Início da partida", "abate": "Abate", "luta": "Luta em equipe", "torre": "Torre destruída",
	"hydra": "Hydra abatida", "cerbero": "Cérbero abatido", "guardiao": "Guardião derrubado",
	"guardiao_renasce": "Guardião reconstituído", "vitoria": "Fim da partida",
}
const DESENHOS: Dictionary = {
	"inicio": "bandeira", "abate": "espada", "luta": "luta", "torre": "cristal",
	"hydra": "gota", "cerbero": "chama", "guardiao": "escudo", "guardiao_renasce": "escudo", "vitoria": "cristal",
}

var _rolagem: ScrollContainer
var _lances: Array[Dictionary] = []
var _ativo: int = -1


func preparar(eventos: Array) -> void:
	add_theme_stylebox_override("panel", Tema.caixa(Color("#101e27"), Color("#304651"), 9))
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var corpo: VBoxContainer = VBoxContainer.new()
	add_child(corpo)
	corpo.add_child(Tema.texto("Lances", 18))
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(_rolagem)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 2)
	_rolagem.add_child(lista)
	for lance: Dictionary in eventos:
		var tipo: String = lance["tipo"]
		if not lance.get("destaque", false) or not NOMES.has(tipo):
			continue
		var texto: String = NOMES[tipo]
		if lance.get("roubado", false):
			texto = "Roubo de Hydra" if tipo == "hydra" else "Roubo de Cérbero"
		var segundo: int = lance["t"]
		var botao: Button = Tema.botao("%s  %s" % [lance["minuto"], texto], ir_para.emit.bind(segundo))
		botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
		botao.custom_minimum_size.y = 29
		botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		botao.add_theme_font_size_override("font_size", 13)
		botao.icon = Icones.obter(DESENHOS[tipo])
		botao.expand_icon = true
		botao.add_theme_constant_override("icon_max_width", 18)
		botao.add_theme_color_override("icon_normal_color", Tema.DOURADO)
		botao.tooltip_text = botao.text
		_destacar(botao, false)
		lista.add_child(botao)
		_lances.append({"t": segundo, "botao": botao})


func atualizar(segundo: int) -> void:
	var i: int = _lances.size() - 1
	while i >= 0 and int(_lances[i]["t"]) > segundo:
		i -= 1
	if i == _ativo:
		return
	if _ativo >= 0:
		_destacar(_lances[_ativo]["botao"], false)
	_ativo = i
	if i >= 0:
		var botao: Button = _lances[i]["botao"]
		_destacar(botao, true)
		if is_visible_in_tree():
			_rolagem.ensure_control_visible.call_deferred(botao)


static func _destacar(botao: Button, ativo: bool) -> void:
	var fundo: Color = Color("#332a24") if ativo else Color("#101e27")
	var borda: Color = Color("#8d795b") if ativo else fundo
	botao.add_theme_stylebox_override("normal", Tema.caixa(fundo, borda, 3))
