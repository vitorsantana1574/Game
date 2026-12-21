extends Control

var tipo: String


func _ready() -> void:
	custom_minimum_size = Vector2(26, 26)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var cor: Color = Color("#8abfff")
	match tipo:
		"exibicao":
			draw_polyline(PackedVector2Array([Vector2(7, 4), Vector2(19, 4), Vector2(17, 13), Vector2(13, 16),
				Vector2(9, 13), Vector2(7, 4), Vector2(3, 4), Vector2(5, 11), Vector2(9, 12)]), cor, 2, true)
			draw_polyline(PackedVector2Array([Vector2(19, 4), Vector2(23, 4), Vector2(21, 11), Vector2(17, 12)]), cor, 2, true)
			draw_line(Vector2(13, 16), Vector2(13, 22), cor, 2, true)
			draw_line(Vector2(8, 22), Vector2(18, 22), cor, 2, true)
		"podcast":
			draw_rect(Rect2(10, 3, 6, 12), cor, true)
			draw_arc(Vector2(13, 11), 7, 0, PI, 16, cor, 2, true)
			draw_line(Vector2(13, 18), Vector2(13, 23), cor, 2, true)
		"streamer":
			draw_rect(Rect2(3, 6, 14, 14), cor, false, 2)
			draw_colored_polygon(PackedVector2Array([Vector2(17, 10), Vector2(24, 6), Vector2(24, 20), Vector2(17, 16)]), cor)
		"encontro_fas":
			draw_circle(Vector2(9, 8), 4, cor, true, -1, true)
			draw_circle(Vector2(19, 10), 3, cor, true, -1, true)
			draw_arc(Vector2(9, 20), 7, PI, TAU, 14, cor, 2, true)
			draw_arc(Vector2(19, 20), 5, PI * 1.3, TAU, 12, cor, 2, true)
		"beneficente":
			draw_colored_polygon(PackedVector2Array([Vector2(13, 22), Vector2(3, 12), Vector2(3, 7), Vector2(7, 4),
				Vector2(11, 4), Vector2(13, 7), Vector2(15, 4), Vector2(19, 4), Vector2(23, 7), Vector2(23, 12)]), cor)
		_:
			draw_polyline(PackedVector2Array([Vector2(13, 3), Vector2(24, 22), Vector2(2, 22), Vector2(13, 3)]), cor, 2, true)
			draw_line(Vector2(13, 9), Vector2(13, 15), cor, 2, true)
			draw_circle(Vector2(13, 18), 1, cor)
