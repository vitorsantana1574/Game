extends Control
## Emblema vetorial de cada região do Mundial, desenhado com curvas suavizadas (nada de pixel nem quina dura).
## O desenho é feito numa caixa de 48 × 48 e escalado para o tamanho do controle.

const CORES: Dictionary = {
	"kaigen": Color("#3FC28E"), "nordhal": Color("#9CC7E8"), "valtoria": Color("#E8606A"),
	"solmira": Color("#E6BE4A"), "ilhas_corais": Color("#FF8A73"), "brasil": Color("#48D18A"),
}

var regiao: String = ""


static func cor_da(id: String) -> Color:
	return CORES.get(id, Color("#C9BEFF"))


func configurar(id: String, lado: float) -> void:
	regiao = id
	custom_minimum_size = Vector2.ONE * lado
	mouse_filter = MOUSE_FILTER_IGNORE
	queue_redraw()


func _draw() -> void:
	var escala: float = minf(size.x, size.y) / 48.0
	var deslocamento: Vector2 = (size - Vector2.ONE * 48.0 * escala) * 0.5
	draw_set_transform(deslocamento, 0.0, Vector2.ONE * escala)
	var cor: Color = cor_da(regiao)
	match regiao:
		"kaigen":
			draw_arc(Vector2(24, 24), 15.0, deg_to_rad(-30), deg_to_rad(280), 64, cor, 4.5, true)
			draw_circle(Vector2(24, 24), 4.5, cor, true, -1.0, true)
		"nordhal":
			for linha: Array in [[Vector2(24, 5), Vector2(24, 43)], [Vector2(7.5, 14.5), Vector2(40.5, 33.5)], [Vector2(7.5, 33.5), Vector2(40.5, 14.5)]]:
				draw_line(linha[0], linha[1], cor, 3.6, true)
			draw_polyline(PackedVector2Array([Vector2(19, 9), Vector2(24, 13), Vector2(29, 9)]), cor, 3.2, true)
			draw_polyline(PackedVector2Array([Vector2(19, 39), Vector2(24, 35), Vector2(29, 39)]), cor, 3.2, true)
		"valtoria":
			draw_colored_polygon(PackedVector2Array([Vector2(24, 3), Vector2(29.5, 26), Vector2(18.5, 26)]), cor)
			_retangulo_redondo(Rect2(14, 26, 20, 4.5), cor)
			draw_rect(Rect2(21.8, 30, 4.4, 10), cor)
			draw_circle(Vector2(24, 43), 3.2, cor, true, -1.0, true)
		"solmira":
			draw_circle(Vector2(24, 19), 7.5, cor, true, -1.0, true)
			for raio: Array in [[Vector2(24, 5), Vector2(24, 8)], [Vector2(12, 9.5), Vector2(14.2, 11.7)], [Vector2(36, 9.5), Vector2(33.8, 11.7)], [Vector2(8, 19), Vector2(11, 19)], [Vector2(37, 19), Vector2(40, 19)]]:
				draw_line(raio[0], raio[1], cor, 3.0, true)
			draw_polyline(_onda(5.0, 43.0, 36.0, 4.5, 1.0), cor, 3.8, true)
		"ilhas_corais":
			draw_polyline(_onda(5.0, 43.0, 20.0, 3.5, 2.0), cor, 3.8, true)
			draw_polyline(_onda(5.0, 43.0, 31.0, 3.5, 2.0), cor, 3.8, true)
			draw_circle(Vector2(35, 10), 3.4, cor, true, -1.0, true)
		"brasil":
			var estrela: PackedVector2Array = PackedVector2Array()
			for i: int in range(10):
				var angulo: float = -PI / 2.0 + i * PI / 5.0
				estrela.append(Vector2(24, 15.5) + Vector2(cos(angulo), sin(angulo)) * (11.0 if i % 2 == 0 else 4.6))
			draw_colored_polygon(estrela, cor)
			for ponto: Array in [[Vector2(12, 33), 2.8], [Vector2(36, 33), 2.8], [Vector2(24, 41), 3.0], [Vector2(24, 31), 2.0]]:
				draw_circle(ponto[0], ponto[1], cor, true, -1.0, true)
		_:
			draw_circle(Vector2(24, 24), 10.0, cor, false, 3.0, true)


func _retangulo_redondo(retangulo: Rect2, cor: Color) -> void:
	var raio: float = retangulo.size.y * 0.5
	draw_rect(retangulo.grow_individual(-raio, 0, -raio, 0), cor)
	draw_circle(Vector2(retangulo.position.x + raio, retangulo.get_center().y), raio, cor, true, -1.0, true)
	draw_circle(Vector2(retangulo.end.x - raio, retangulo.get_center().y), raio, cor, true, -1.0, true)


static func _onda(inicio: float, fim: float, base: float, altura: float, voltas: float) -> PackedVector2Array:
	var pontos: PackedVector2Array = PackedVector2Array()
	for i: int in range(49):
		var t: float = i / 48.0
		pontos.append(Vector2(lerpf(inicio, fim, t), base - sin(t * TAU * voltas * 0.5) * altura))
	return pontos
