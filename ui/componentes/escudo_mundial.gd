extends Control
## Escudo curvo na cor do time, com a sigla, para quem não tem brasão desenhado.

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
