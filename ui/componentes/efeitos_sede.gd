extends Control
## O que voa sobre a sala: nomes, energia, balões, esferas de treino, moedas, confete e a poeira no sol.

const Tema = preload("res://ui/temas/estilo.gd")
const Cena = preload("res://ui/componentes/cena_sede.gd")
const ATRIBUTOS: Dictionary = {
	"micro": Color("#5CD6FF"), "farm": Color("#FFCB4D"), "macro": Color("#B79BFF"),
	"mental": Color("#FF92B4"), "resistencia": Color("#6BE89B"),
}
const NOMES: Dictionary = {"micro": "Micro", "farm": "Farm", "macro": "Macro", "mental": "Mental", "resistencia": "Resistência"}
# Traços dos ícones numa caixa de 24 × 24.
const TRACOS: Dictionary = {
	"micro": [[12, 4, 12, 8], [12, 16, 12, 20], [4, 12, 8, 12], [16, 12, 20, 12], [11, 12, 13, 12]],
	"farm": [[12, 20, 12, 9], [12, 13, 8, 12.4, 6, 10, 6, 7, 10, 7.6, 12, 10, 12, 13], [12, 10, 12.4, 6.4, 14.6, 4.4, 18, 4, 17.6, 7.8, 15.4, 9.6, 12, 10]],
	"macro": [[4, 6, 9, 4, 15, 6, 20, 4, 20, 18, 15, 20, 9, 18, 4, 20, 4, 6], [9, 4, 9, 18], [15, 6, 15, 20]],
	"mental": [[9, 19, 9, 16, 6, 14, 5, 10.5, 6.6, 6.6, 12, 4.5, 17.4, 6.6, 19, 10.5, 18, 14, 15, 16, 15, 19, 9, 19], [9.5, 10.5, 11.5, 12.5, 14.5, 9]],
	"resistencia": [[12, 4, 19, 6.5, 19, 11.5, 17, 16.6, 12, 20, 7, 16.6, 5, 11.5, 5, 6.5, 12, 4]],
	"sono": [[7, 5, 15, 5, 7, 14, 15, 14], [15, 13, 20, 13, 15, 19, 20, 19]],
	"nuvem": [[7, 18, 17, 18, 20.4, 16.4, 20.6, 12.6, 17.5, 10, 16, 7, 12.4, 5.6, 8.4, 6.8, 6, 10.5, 3.6, 12.4, 3.4, 16, 7, 18]],
	"estrela": [[12, 3, 14.7, 8.7, 21, 9.5, 16.4, 13.8, 17.6, 20, 12, 17, 6.4, 20, 7.6, 13.8, 3, 9.5, 9.3, 8.7, 12, 3]],
}

var cena: Cena
var pessoas: Dictionary = {}       ## posição -> {nome, energia, balao, tecnico}
var ocultar: bool = false          ## Some com nomes e balões (tela ocupada).
var alvos: Dictionary = {}         ## atributo -> Vector2 (linha do painel de treino)
var caixa_alvo: Vector2 = Vector2(300, 40)
var parado: bool = false
var _tempo: float = 0.0
var _itens: Array[Dictionary] = []
var _po: Array[Vector4] = []
var _visivel: float = 1.0
var _fonte: Font = Tema.tipografia(Tema.INTER)
var _titulo: Font = Tema.tipografia(Tema.BARLOW_BOLD)

signal esfera_chegou(atributo: String)
signal moedas_chegaram


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for i: int in range(60):
		_po.append(Vector4(randf(), randf(), randf(), randf() * TAU))


func _process(delta: float) -> void:
	if not is_visible_in_tree() or cena == null:
		return
	if not parado:
		_tempo += delta
	_visivel = move_toward(_visivel, 0.0 if ocultar else 1.0, delta * 5.0)
	for i: int in range(_itens.size() - 1, -1, -1):
		var item: Dictionary = _itens[i]
		item["t"] += delta
		if item["t"] < item["d"]:
			continue
		_itens.remove_at(i)
		if item["tipo"] == "esfera":
			esfera_chegou.emit(item["atributo"])
			for n: int in range(9):
				_itens.append({"tipo": "faisca", "t": 0.0, "d": 0.45, "p": alvos.get(item["atributo"], Vector2.ZERO),
					"v": Vector2.from_angle(randf() * TAU) * randf_range(60, 190), "cor": ATRIBUTOS[item["atributo"]]})
		elif item.get("ultima", false):
			moedas_chegaram.emit()
	queue_redraw()


func limpar() -> void:
	_itens.clear()


func esfera(posicao: String, atributo: String, atraso: float = 0.0) -> void:
	if parado or not alvos.has(atributo):
		return
	_itens.append({"tipo": "esfera", "posicao": posicao, "atributo": atributo, "t": -atraso, "d": randf_range(1.9, 2.3),
		"curva": randf_range(-1, 1), "lado": randf_range(-10, 40)})


func festa(posicao: String, texto: String) -> void:
	texto_que_sobe(posicao, texto, Color("#FFE08A"))
	if parado:
		return
	for n: int in range(56):
		_itens.append({"tipo": "confete", "t": 0.0, "d": randf_range(1.5, 2.6), "p": cena.cabeca(posicao), "v": Vector2.from_angle(randf() * TAU) * randf_range(120, 430) + Vector2(0, -200),
			"giro": randf() * TAU, "lado": randf_range(6, 13), "cor": [Color("#FFE08A"), Color("#5CD6FF"), Color("#FF92B4"), Color.WHITE, Color("#38E08A")][n % 5]})


func texto_que_sobe(posicao: String, texto: String, cor: Color) -> void:
	_itens.append({"tipo": "texto", "t": 0.0, "d": 1.9, "posicao": posicao, "texto": texto, "cor": cor})


func coracoes(posicao: String) -> void:
	if parado:
		return
	for n: int in range(6):
		_itens.append({"tipo": "coracao", "t": -0.18 * n, "d": 1.6, "posicao": posicao, "curva": randf_range(-1, 1)})


func moedas(origem: String) -> void:
	if parado:
		moedas_chegaram.emit()
		return
	for n: int in range(14):
		_itens.append({"tipo": "moeda", "t": -0.05 * n, "d": 1.1, "p": cena.ponto(origem), "curva": randf_range(-1, 1), "ultima": n == 13})


func _draw() -> void:
	if cena == null or not cena.visible:
		return
	_sol()
	if _visivel > 0.0:
		for posicao: String in pessoas:
			_pessoa(posicao, pessoas[posicao])
	for item: Dictionary in _itens:
		if item["t"] >= 0.0:
			_item(item)
	draw_set_transform(Vector2.ZERO)


func _pessoa(posicao: String, dados: Dictionary) -> void:
	if not cena.tem(posicao):
		return
	var p: Vector2 = cena.cabeca(posicao) - Vector2(0, 26.0 + 14.0 * cena.aproximada())
	var tamanho: int = 13
	var nome: String = dados["nome"]
	var largura: float = _fonte.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
	var cor: Color = Color("#CFE0FF") if dados.get("tecnico", false) else Color.WHITE
	var onde: Vector2 = (p + Vector2(-largura * 0.5, -9.0)).round()
	draw_string_outline(_fonte, onde, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 6, Color(0, 0, 0, 0.72 * _visivel))
	draw_string(_fonte, onde, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color(cor, _visivel))
	if dados.has("energia"):
		var energia: float = float(dados["energia"]) / 100.0
		_barra(Rect2(p + Vector2(-24, -4), Vector2(48, 5)), energia, dados.get("cor", cor_da_energia(float(dados["energia"]))))
	var balao: String = dados.get("balao", "")
	if not balao.is_empty():
		var b: Vector2 = p + Vector2(maxf(30.0, largura * 0.5 + 22.0), -24.0 + 3.0 * sin(_tempo * 2.4 + p.x))
		draw_circle(b, 16.0, Color(Color("#F4FBF7"), _visivel), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([b + Vector2(-15, 4), b + Vector2(-5, 14), b + Vector2(-17, 17)]), Color(Color("#F4FBF7"), _visivel))
		_icone(balao, b, 20.0, {"sono": Color("#3F7FBF"), "nuvem": Color("#6A7B92"), "estrela": Color("#E09A12")}.get(balao, Color.BLACK), 1.9)
	if balao == "sono" and not parado:
		for n: int in range(3):
			var t: float = fmod(_tempo * 0.38 + n / 3.0, 1.0)
			draw_string(_titulo, p + Vector2(-34 - t * 20 + sin(t * 7.0) * 5, 14 - t * 46), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 + t * 14), Color(Color("#DDF1FF"), sin(t * PI) * _visivel))


static func cor_da_energia(valor: float) -> Color:
	return Color("#FF8A5C") if valor < 35.0 else (Color("#FFCB4D") if valor < 60.0 else Color("#6BE89B"))


func _barra(area: Rect2, fracao: float, cor: Color) -> void:
	draw_rect(area.grow(1.0), Color(0, 0, 0, 0.62 * _visivel))
	draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(fracao, 0.0, 1.0), area.size.y)), Color(cor, _visivel))


func _icone(nome: String, centro: Vector2, tamanho: float, cor: Color, grossura: float) -> void:
	for traco: Array in TRACOS.get(nome, []):
		var linha: PackedVector2Array = []
		for i: int in range(0, traco.size(), 2):
			linha.append(centro + (Vector2(traco[i], traco[i + 1]) - Vector2(12, 12)) * tamanho / 24.0)
		draw_polyline(linha, cor, grossura, true)


func desenhar_bola(centro: Vector2, raio: float, atributo: String, opacidade: float = 1.0) -> void:
	var cor: Color = ATRIBUTOS[atributo]
	for i: int in range(4):
		draw_circle(centro, raio * (1.9 - i * 0.22), Color(cor, 0.07 * opacidade), true, -1.0, true)
	draw_circle(centro, raio, Color(cor, opacidade), true, -1.0, true)
	draw_circle(centro - Vector2(raio, raio) * 0.32, raio * 0.36, Color(1, 1, 1, 0.42 * opacidade), true, -1.0, true)
	_icone(atributo, centro, raio * 1.25, Color(Color("#06120D"), opacidade), maxf(1.6, raio * 0.13))


func _item(item: Dictionary) -> void:
	var t: float = item["t"]
	var f: float = t / float(item["d"])
	match item["tipo"]:
		"esfera":
			var o: Vector2 = cena.cabeca(item["posicao"]) + Vector2(item["lado"], -26)
			var sobe: float = smoothstep(0.0, 0.45, t)
			var voo: float = clampf((t - 0.62) / (item["d"] - 0.62), 0.0, 1.0)
			var e: float = voo * voo * (3.0 - 2.0 * voo) * 0.35 + voo * voo * voo * 0.65
			var a: Vector2 = o + Vector2(item["curva"] * 20.0, -40.0) * sobe
			var fim: Vector2 = alvos.get(item["atributo"], Vector2.ZERO)
			var meio: Vector2 = Vector2(lerpf(a.x, fim.x, 0.45) + item["curva"] * 70.0, minf(a.y, fim.y) - 110.0 - 40.0 * absf(item["curva"]))
			var salto: float = 1.0 + 0.35 * sin(clampf(t / 0.45, 0.0, 1.0) * PI)
			var raio: float = 17.0 * smoothstep(0.0, 0.3, t) * salto * lerpf(1.0, 0.7, voo)
			if voo > 0.0:
				for n: int in range(5, 0, -1):
					draw_circle(_curva(a, meio, fim, maxf(0.0, e - n * 0.022)), raio * (1.0 - n * 0.12), Color(ATRIBUTOS[item["atributo"]], 0.16 * (1.0 - n / 6.0)), true, -1.0, true)
			var p: Vector2 = _curva(a, meio, fim, e)
			desenhar_bola(p, raio, item["atributo"])
			var alfa: float = smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.75, 1.05, t))
			if alfa > 0.0:
				_letreiro(p + Vector2(22, 6), "+" + str(NOMES[item["atributo"]]), 17, Color.WHITE, alfa)
		"faisca":
			draw_circle(item["p"] + item["v"] * t * (1.0 - f * 0.5), 2.6 * (1.0 - f) + 0.4, Color(item["cor"], 1.0 - f), true, -1.0, true)
		"confete":
			var p: Vector2 = item["p"] + item["v"] * (1.0 - exp(-1.4 * t)) / 1.4 + Vector2(0, 300.0 * t * t)
			draw_set_transform(p, item["giro"] + t * 6.0, Vector2(1.0, cos(t * 11.0 + item["giro"])))
			draw_rect(Rect2(-item["lado"] * 0.5, -item["lado"] * 0.3, item["lado"], item["lado"] * 0.6), Color(item["cor"], 1.0 - smoothstep(0.7, 1.0, f)))
			draw_set_transform(Vector2.ZERO)
		"texto":
			var sobe: float = 1.0 - pow(1.0 - clampf(t / 0.5, 0.0, 1.0), 3.0)
			var largura: float = _titulo.get_string_size(item["texto"], HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			_letreiro(cena.cabeca(item["posicao"]) + Vector2(-largura * 0.5, -62 - 34 * sobe - t * 8), item["texto"], 26, item["cor"], 1.0 - smoothstep(0.75, 1.0, f))
		"moeda":
			var e: float = f * f * (3.0 - 2.0 * f)
			var p: Vector2 = _curva(item["p"], Vector2(lerpf(item["p"].x, caixa_alvo.x, 0.5) + item["curva"] * 90.0, 250.0 + item["curva"] * 70.0), caixa_alvo, e)
			draw_set_transform(p, 0.0, Vector2(maxf(0.12, absf(cos(t * 9.0 + item["curva"] * 3.0))), 1.0))
			draw_circle(Vector2.ZERO, 10.0, Color("#B97A12"), true, -1.0, true)
			draw_circle(Vector2(-0.6, -0.6), 8.6, Color("#FFCE55"), true, -1.0, true)
			draw_circle(Vector2(-3, -3), 2.8, Color("#FFEDB8"), true, -1.0, true)
			draw_set_transform(Vector2.ZERO)
		"coracao":
			var p: Vector2 = cena.cabeca(item["posicao"]) + Vector2(item["curva"] * 26.0 + sin(t * 5.0) * 5.0, -30.0 - 60.0 * f)
			if f < 0.03:
				return
			var forma: PackedVector2Array = []
			for i: int in range(24):
				var a: float = TAU * i / 24.0
				forma.append(p + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * 0.62 * smoothstep(0.0, 0.2, f))
			draw_colored_polygon(forma, Color(Color("#FF6F8E"), 1.0 - smoothstep(0.6, 1.0, f)))


func _letreiro(onde: Vector2, texto: String, tamanho: int, cor: Color, alfa: float) -> void:
	draw_string_outline(_titulo, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, 7, Color(0, 0, 0, 0.75 * alfa))
	draw_string(_titulo, onde, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho, Color(cor, alfa))


static func _curva(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)


## Facho de sol que entra pela janela, com poeira.
func _sol() -> void:
	var luz: Dictionary = cena.luz_atual()
	if not luz.has("sol"):
		return
	var s: Vector3 = luz["sol"]
	var forca: float = s.x * (1.0 - cena.aproximada())
	if forca < 0.12:
		return
	var cor: Color = Color(minf(1.0, s.x + 0.1), minf(1.0, s.y + 0.05) * 0.92, minf(1.0, s.z) * 0.84)
	var j: PackedVector2Array = cena.pontos("janela")
	var c: PackedVector2Array = cena.pontos("chao_sol")
	for faixa: Vector2 in [Vector2(0.0, 0.46), Vector2(0.54, 1.0)]:
		for camada: int in range(4):
			var m: float = camada * 0.012
			var a: float = faixa.x + m
			var b: float = faixa.y - m
			var claro: Color = Color(cor, 0.032 * forca)
			var some: Color = Color(cor, 0.0)
			for borda: Array in [[j[0], j[1], c[0], c[1]], [j[3], j[2], c[3], c[2]]]:
				var q: PackedVector2Array = [borda[0].lerp(borda[1], a), borda[0].lerp(borda[1], b), borda[2].lerp(borda[3], b), borda[2].lerp(borda[3], a)]
				draw_primitive(PackedVector2Array([q[0], q[1], q[2]]), PackedColorArray([claro, claro, some]), PackedVector2Array())
				draw_primitive(PackedVector2Array([q[0], q[2], q[3]]), PackedColorArray([claro, some, some]), PackedVector2Array())
	for p: Vector4 in _po:
		var k: float = fmod(p.z + _tempo * 0.02, 1.0)
		var w: float = fmod(p.y + _tempo * 0.012 * (1.0 + p.z), 1.0)
		var a: Vector2 = Vector2(lerpf(j[0].x, j[1].x, p.x), lerpf(lerpf(j[0].y, j[1].y, p.x), lerpf(j[3].y, j[2].y, p.x), w))
		var b: Vector2 = c[0].lerp(c[1], p.x).lerp(c[3].lerp(c[2], p.x), w)
		var brilho: float = (0.35 + 0.35 * sin(_tempo * 1.3 + p.w)) * minf(forca, 1.2) * (1.0 - k)
		draw_circle(a.lerp(b, k) + Vector2(0, 5.0 * sin(_tempo * 0.7 + p.w)), 0.8 + p.z, Color(cor, brilho), true, -1.0, true)
