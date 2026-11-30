extends Control

const Tema = preload("res://ui/temas/tema_draft.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const COR_MARCAS: Color = Color("#e9bc79")
const MARCAS: Dictionary = {"hydra": "H", "cerbero": "C", "guardiao": "G"}

var _quadros: Array
var _marcas: Array[Dictionary] = []
var _duracao: float
var _ate: float


func preparar(partida: Dictionary) -> void:
	_quadros = partida.get("quadros", [])
	_duracao = maxf(1.0, partida.get("duracao", 1))
	for lance: Dictionary in partida.get("eventos", []):
		if MARCAS.has(lance["tipo"]):
			_marcas.append(lance)
	atualizar(0.0)


func atualizar(ate: float) -> void:
	_ate = ate
	queue_redraw()


func _draw() -> void:
	var area: Rect2 = Rect2(8, 20, maxf(1.0, size.x - 16), maxf(1.0, size.y - 47))
	var eixo: float = area.get_center().y
	var escala: float = 1000.0
	var pontos: Array[Vector2] = []
	for quadro: Dictionary in _quadros:
		var segundo: float = quadro["t"]
		if segundo > _ate:
			break
		var ouro: Array = quadro["ouro"]
		var diferenca: float = float(ouro[0]) - float(ouro[1])
		escala = maxf(escala, absf(diferenca))
		pontos.append(Vector2(segundo / _duracao, diferenca))
	for i: int in range(5):
		var y: float = area.position.y + area.size.y * float(i) / 4.0
		draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y),
			Tema.SUAVE.darkened(0.3) if i == 2 else Color("#2d414c"), 1.0)
	var anterior: Vector2 = Vector2.ZERO
	for ponto: Vector2 in pontos:
		var atual: Vector2 = Vector2(area.position.x + area.size.x * ponto.x, eixo - area.size.y * 0.46 * ponto.y / escala)
		if anterior != Vector2.ZERO:
			if (anterior.y < eixo and atual.y > eixo) or (anterior.y > eixo and atual.y < eixo):
				var cruzamento: Vector2 = anterior.lerp(atual, (eixo - anterior.y) / (atual.y - anterior.y))
				_tracar(anterior, cruzamento, eixo)
				_tracar(cruzamento, atual, eixo)
			else:
				_tracar(anterior, atual, eixo)
		anterior = atual
	var fonte: Font = get_theme_default_font()
	for lance: Dictionary in _marcas:
		var t: float = lance["t"]
		if t > _ate:
			break
		var x: float = lerpf(area.position.x, area.end.x, t / _duracao)
		var tipo: String = lance["tipo"]
		var y: float = area.end.y + (1.0 if tipo == "guardiao" else -1.0) * 3.0
		if tipo == "hydra":
			y -= 6.0
		draw_line(Vector2(x, area.end.y - 15.0), Vector2(x, y), Color(COR_MARCAS, 0.56), 1.0)
		draw_string(fonte, Vector2(x - 3.5, y + 12.0), MARCAS[tipo], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, COR_MARCAS)
	draw_string(fonte, Vector2(area.position.x, eixo - 5.0), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Tema.SUAVE)


func _tracar(de: Vector2, ate: Vector2, eixo: float) -> void:
	var cor: Color = Mapa.CORES[0] if (de.y + ate.y) / 2.0 <= eixo else Mapa.CORES[1]
	if de.x != ate.x and (not is_equal_approx(de.y, eixo) or not is_equal_approx(ate.y, eixo)):
		var poligono: PackedVector2Array = [Vector2(de.x, eixo), de, ate, Vector2(ate.x, eixo)]
		if is_equal_approx(de.y, eixo):
			poligono.remove_at(1)
		elif is_equal_approx(ate.y, eixo):
			poligono.remove_at(3)
		draw_colored_polygon(poligono, Color(cor, 0.23))
	draw_line(de, ate, cor, 1.8, true)
