extends RefCounted
## Peças da barra e do rodapé da sede: ícones a traço, medidores, relógio do dia, velocidade e pontos da sala.

const Tema = preload("res://ui/temas/estilo.gd")
const PAINEL: Color = Color("#081310e8")
const CLARO: Color = Color("#A9BDB4")

const Traco = preload("res://ui/componentes/traco_sede.gd")


static func desenhar(alvo: CanvasItem, nome: String, centro: Vector2, tamanho: float, cor: Color, grossura: float = 1.8) -> void:
	Traco.desenhar(alvo, nome, centro, tamanho, cor, grossura)


static func caixa(cor: Color, raio: int = 12, margem: int = 8) -> StyleBoxFlat:
	return Traco.caixa(cor, raio, margem)


static func vestir(botao: Button, normal: Color, acento: Color, raio: int = 12, margem: int = 8) -> void:
	Traco.vestir(botao, normal, acento, raio, margem)


## Botão com ícone desenhado, com ou sem nome embaixo.
class BotaoIcone extends Button:
	var icone: String
	var rotulo: String
	var acento: Color = Color("#38E08A")
	var ligado: bool = false:
		set(valor):
			ligado = valor
			queue_redraw()
	var cor_do_anel: Color = Color.TRANSPARENT
	var lado: float = 20.0
	var aviso: int = 0:
		set(valor):
			aviso = valor
			queue_redraw()

	func _init(qual: String, nome: String, tamanho: Vector2, mostrar_nome: bool = false) -> void:
		icone = qual
		rotulo = nome if mostrar_nome else ""
		tooltip_text = "" if mostrar_nome else nome
		accessibility_name = nome
		custom_minimum_size = tamanho
		focus_mode = Control.FOCUS_ALL
		Traco.vestir(self, Color(1, 1, 1, 0.09), acento)
		mouse_entered.connect(_pular.bind(true))
		mouse_exited.connect(_pular.bind(false))

	func _pular(dentro: bool) -> void:
		pivot_offset = size * 0.5
		var tween: Tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(self, "scale", Vector2.ONE * (1.05 if dentro and not disabled else 1.0), 0.18)

	func _draw() -> void:
		var cor: Color = Color("#04110B") if ligado else (Color("#DDEBE4") if not disabled else Color("#7F9188"))
		if ligado:
			draw_style_box(Traco.caixa(acento, 10), Rect2(Vector2.ZERO, size))
		if cor_do_anel.a > 0.0:
			draw_arc(size * 0.5, size.x * 0.5 - 1.5, 0.0, TAU, 48, cor_do_anel if not disabled else Color(cor_do_anel, 0.35), 2.4, true)
			cor = cor_do_anel if not disabled else Color(cor_do_anel, 0.5)
		var centro: Vector2 = size * 0.5 - Vector2(0, 9.0 if not rotulo.is_empty() else 0.0)
		Traco.desenhar(self, icone, centro, lado, cor, lado * 0.088)
		if not rotulo.is_empty():
			var fonte: Font = get_theme_font("font")
			var corpo: int = 12
			var largura: float = fonte.get_string_size(rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x
			draw_string(fonte, Vector2((size.x - largura) * 0.5, centro.y + lado * 0.5 + 15.0), rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, Color("#DDEBE4") if not ligado else cor)
		if aviso > 0:
			var texto: String = str(mini(aviso, 99))
			var p: Vector2 = Vector2(size.x - 7.0, 7.0)
			draw_circle(p, 9.0, Color("#FF6F6F"), true, -1.0, true)
			var fonte: Font = get_theme_font("font")
			draw_string(fonte, p + Vector2(-fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x * 0.5, 4.0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#2A0606"))


## Nome, número e barra. Tocar abre o detalhe.
class Medidor extends Button:
	var titulo: String
	var cor: Color
	var valor: float = 0.0
	var _mostra: float = -1.0
	var _numero: Font = Tema.tipografia(Tema.BARLOW_BOLD, true)

	func _init(nome: String, tom: Color, largura: float) -> void:
		titulo = nome
		cor = tom
		custom_minimum_size = Vector2(largura, 48)
		accessibility_name = nome
		Traco.vestir(self, Color(1, 1, 1, 0.0), Color.WHITE, 10, 4)

	func definir(novo: float, animar: bool = true) -> void:
		valor = novo
		accessibility_name = "%s: %d de 100" % [titulo, roundi(novo)]
		if _mostra < 0.0 or not animar:
			_mostra = novo
			queue_redraw()
			return
		var tween: Tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_method(func(v: float) -> void:
			_mostra = v
			queue_redraw(), _mostra, novo, 0.7)

	func _draw() -> void:
		var fonte: Font = get_theme_font("font")
		draw_string(fonte, Vector2(5, 20), titulo, HORIZONTAL_ALIGNMENT_LEFT, size.x - 34.0, 12, CLARO)
		var texto: String = str(maxi(0, roundi(_mostra)))
		var largura: float = _numero.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string(_numero, Vector2(size.x - 5.0 - largura, 21), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color.WHITE)
		var trilho: Rect2 = Rect2(5, 31, size.x - 10.0, 7)
		draw_style_box(Traco.caixa(Color(1, 1, 1, 0.14), 4, 0), trilho)
		var cheio: float = trilho.size.x * clampf(_mostra / 100.0, 0.0, 1.0)
		if cheio > 1.0:
			draw_style_box(Traco.caixa(cor, 4, 0), Rect2(trilho.position, Vector2(maxf(cheio, 7.0), 7)))


class Relogio extends Control:
	var hora: float = 8.0:
		set(valor):
			hora = valor
			queue_redraw()
	var _numero: Font = Tema.tipografia(Tema.BARLOW_BOLD, true)

	func _init() -> void:
		custom_minimum_size = Vector2(56, 56)
		mouse_filter = MOUSE_FILTER_PASS

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var f: float = clampf((hora - 8.0) / 14.0, 0.0, 1.0)
		var cor: Color = Color("#FFE08A").lerp(Color("#FF9A6B"), smoothstep(14.0, 18.0, hora)).lerp(Color("#9DB8FF"), smoothstep(18.2, 20.0, hora))
		draw_circle(c, 24.0, Color(0.016, 0.047, 0.035, 0.8), true, -1.0, true)
		draw_arc(c, 24.0, 0.0, TAU, 64, Color(1, 1, 1, 0.16), 3.6, true)
		if f > 0.001:
			draw_arc(c, 24.0, -PI * 0.5, -PI * 0.5 + TAU * f, 64, cor, 3.6, true)
		draw_circle(c + Vector2.from_angle(-PI * 0.5 + TAU * f) * 24.0, 4.6, cor, true, -1.0, true)
		var minutos: int = floori(fposmod(hora, 24.0) * 6.0) * 10
		var texto: String = "%02d:%02d" % [floori(minutos / 60.0), minutos % 60]
		draw_string(_numero, c + Vector2(-_numero.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5, 5.6), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


## Lugar clicável da sala: anel que pulsa e nome ao passar o mouse ou focar.
class PontoVivo extends Button:
	var nome: String
	var discreto: bool = false   ## Sem o anel: há uma pessoa no lugar.
	var _t: float = randf() * 2.0
	var parado: bool = false

	func _init(rotulo: String) -> void:
		nome = rotulo
		accessibility_name = rotulo
		size = Vector2(38, 38)
		custom_minimum_size = size
		for estado: String in ["normal", "hover", "pressed", "focus", "disabled"]:
			add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _process(delta: float) -> void:
		if is_visible_in_tree() and not parado:
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var f: float = fmod(_t, 2.2) / 2.2
		if not discreto:
			draw_circle(c, 5.0, Color.WHITE, true, -1.0, true)
			draw_circle(c, 9.0, Color(1, 1, 1, 0.16), true, -1.0, true)
		if not parado and not discreto:
			draw_arc(c, lerpf(6.0, 19.0, f), 0.0, TAU, 40, Color(1, 1, 1, 0.8 * (1.0 - f)), 1.8, true)
		if is_hovered() or has_focus():
			var fonte: Font = get_theme_font("font")
			var largura: float = fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var area: Rect2 = Rect2(c.x - largura * 0.5 - 11.0, c.y - 48.0, largura + 22.0, 29.0)
			draw_style_box(Traco.caixa(Color("#060E0CF0"), 8, 0), area)
			draw_string(fonte, area.position + Vector2(11, 19.5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
			if has_focus():
				draw_arc(c, 13.0, 0.0, TAU, 40, Color("#FFE08A"), 2.4, true)


## Área sobre uma pessoa: invisível, mas com foco, toque e leitor de tela.
class AreaPessoa extends Button:
	func _init() -> void:
		for estado: String in ["normal", "hover", "pressed", "disabled"]:
			add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		var foco: StyleBoxFlat = Traco.caixa(Color.TRANSPARENT, 14, 0)
		foco.set_border_width_all(2)
		foco.border_color = Color("#FFE08A")
		foco.draw_center = false
		add_theme_stylebox_override("focus", foco)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
