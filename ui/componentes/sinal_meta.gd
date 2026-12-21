extends Control
## Símbolo da leitura pública entregue pelo draft.

var leitura: String
var fonte: String


func texto() -> String:
	var dados: Dictionary = {"alta": "Em alta", "estavel": "Estável", "baixa": "Em baixa"}
	var rotulo: String = str(dados.get(leitura, "Sem leitura do meta"))
	if fonte == "tecnico":
		return rotulo + " · Palpite do técnico (pode errar)"
	if fonte == "uso":
		return rotulo + " · Confirmado: o time já jogou com este campeão no patch"
	return rotulo


func _draw() -> void:
	var contorno: StyleBoxFlat = StyleBoxFlat.new()
	contorno.bg_color = Color("#111d30e8")
	contorno.set_corner_radius_all(5)
	draw_style_box(contorno, Rect2(Vector2.ZERO, size))
	var centro: Vector2 = size * 0.5
	var cor: Color = Color("#a6b5c8")
	match leitura:
		"alta", "baixa":
			var alta: bool = leitura == "alta"
			cor = Color("#6de6b0") if alta else Color("#ff948c")
			var d: float = -1.0 if alta else 1.0
			if fonte == "tecnico":
				cor = cor.lerp(Color.WHITE, 0.36)
				draw_line(centro + Vector2(0, -d * 6), centro + Vector2(0, d * 6), cor, 1.5, true)
				draw_polyline(PackedVector2Array([centro + Vector2(-5, d), centro + Vector2(0, d * 6), centro + Vector2(5, d)]), cor, 1.5, true)
			else:
				draw_colored_polygon(PackedVector2Array([
					centro + Vector2(0, d * 7), centro + Vector2(6, 0), centro + Vector2(2, 0),
					centro + Vector2(2, -d * 6), centro + Vector2(-2, -d * 6), centro + Vector2(-2, 0), centro + Vector2(-6, 0),
				]), cor)
		"estavel":
			draw_line(centro - Vector2(5, 0), centro + Vector2(5, 0), cor, 2, true)
		_:
			draw_string(ThemeDB.fallback_font, centro + Vector2(-4, 5), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(cor, 0.65))
