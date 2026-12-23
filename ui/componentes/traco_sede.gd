extends RefCounted
## Ícones a traço e caixas da sede.

# Caixa de 24 × 24. Números soltos = linha; "o" = círculo (x, y, raio); "a" = arco (x, y, raio, de, até em graus); "f" = forma cheia.
const ICONES: Dictionary = {
	"agenda": [[4, 6, 20, 6, 20, 20, 4, 20, 4, 6], [4, 10.5, 20, 10.5], [8, 3, 8, 7], [16, 3, 16, 7], [8, 14, 11, 14], [8, 17, 14, 17]],
	"elenco": [["o", 9, 7.5, 3.5], ["a", 9, 20, 6, 180, 360], ["a", 15.8, 7.6, 3.2, -80, 80], ["a", 15.4, 19.8, 5.8, -72, 0]],
	"mercado": [[4, 8, 17, 8], [14, 5, 17, 8, 14, 11], [20, 16, 7, 16], [10, 13, 7, 16, 10, 19]],
	"liga": [[7, 4, 17, 4, 17, 9], [7, 4, 7, 9], ["a", 12, 9, 5, 0, 180], ["a", 6.6, 7.4, 3, 90, 210], ["a", 17.4, 7.4, 3, -30, 90], [12, 14, 12, 18], [8.5, 20, 15.5, 20]],
	"financas": [[4, 20, 4, 10], [10, 20, 10, 4], [16, 20, 16, 12], [3, 20, 21, 20], [20, 20, 20, 7]],
	"mundial": [["o", 12, 12, 8], [4, 12, 20, 12], ["a", 5, 12, 10.6, -49, 49], ["a", 19, 12, 10.6, 131, 229]],
	"menu": [[4, 7, 20, 7], [4, 12, 20, 12], [4, 17, 20, 17]],
	"salvar": [[5, 4, 16, 4, 20, 8, 20, 20, 5, 20, 5, 4], [8, 4, 8, 9, 15, 9, 15, 4], [8, 20, 8, 14, 17, 14, 17, 20]],
	"carta": [[3.5, 6, 20.5, 6, 20.5, 18, 3.5, 18, 3.5, 6], [3.5, 6.5, 12, 13, 20.5, 6.5]],
	"conversar": [[4, 5, 20, 5, 20, 16, 12, 16, 7, 20, 7, 16, 4, 16, 4, 5]],
	"folga": [["a", 11, 12, 8, 60, 300], ["a", 16.5, 12, 7.2, 107, 253]],
	"premiar": [["o", 12, 9, 5], [9, 13, 8, 21, 12, 18.5, 16, 21, 15, 13]],
	"voltar": [[19, 12, 5, 12], [11, 6, 5, 12, 11, 18]],
	"pausa": [["f", 7, 5, 10.4, 5, 10.4, 19, 7, 19], ["f", 13.6, 5, 17, 5, 17, 19, 13.6, 19]],
	"v1": [["f", 8, 4.6, 19, 12, 8, 19.4]],
	"v2": [["f", 4, 5.4, 12.4, 12, 4, 18.6], ["f", 12.4, 5.4, 20.8, 12, 12.4, 18.6]],
	"v3": [["f", 2, 6.4, 8.6, 12, 2, 17.6], ["f", 8.8, 6.4, 15.4, 12, 8.8, 17.6], ["f", 15.6, 6.4, 22.2, 12, 15.6, 17.6]],
	"moeda": [["a", 12, 9.4, 3.2, 150, 360], ["a", 12, 14.8, 3.2, -30, 180], [12, 4, 12, 20]],
	"coracao": [["f", 12, 19.6, 4.6, 12.6, 3.6, 9.4, 5, 6.2, 8, 5, 10.8, 6, 12, 8.2, 13.2, 6, 16, 5, 19, 6.2, 20.4, 9.4, 19.4, 12.6]],
}


static func desenhar(alvo: CanvasItem, nome: String, centro: Vector2, tamanho: float, cor: Color, grossura: float = 1.8) -> void:
	var e: float = tamanho / 24.0
	var origem: Vector2 = centro - Vector2(12, 12) * e
	for parte: Array in ICONES.get(nome, []):
		if parte[0] is String and parte[0] in ["o", "a"]:
			var de: float = deg_to_rad(parte[4]) if parte[0] == "a" else 0.0
			var ate: float = deg_to_rad(parte[5]) if parte[0] == "a" else TAU
			alvo.draw_arc(origem + Vector2(parte[1], parte[2]) * e, parte[3] * e, de, ate, 28, cor, grossura, true)
			continue
		var cheia: bool = parte[0] is String
		var linha: PackedVector2Array = []
		for i: int in range(1 if cheia else 0, parte.size(), 2):
			linha.append(origem + Vector2(parte[i], parte[i + 1]) * e)
		if cheia:
			alvo.draw_colored_polygon(linha, cor)
			linha.append(linha[0])
			alvo.draw_polyline(linha, cor, 1.0, true)
		else:
			alvo.draw_polyline(linha, cor, grossura, true)


static func caixa(cor: Color, raio: int = 12, margem: int = 8) -> StyleBoxFlat:
	var visual: StyleBoxFlat = StyleBoxFlat.new()
	visual.bg_color = cor
	visual.set_corner_radius_all(raio)
	visual.set_content_margin_all(margem)
	visual.corner_detail = 10
	return visual


static func vestir(botao: Button, normal: Color, acento: Color, raio: int = 12, margem: int = 8) -> void:
	botao.add_theme_stylebox_override("normal", caixa(normal, raio, margem))
	botao.add_theme_stylebox_override("disabled", caixa(Color(normal, normal.a * 0.5), raio, margem))
	botao.add_theme_stylebox_override("hover", caixa(normal.lerp(Color(acento, 1.0), 0.28), raio, margem))
	botao.add_theme_stylebox_override("pressed", caixa(normal.lerp(Color(acento, 1.0), 0.45), raio, margem))
	var foco: StyleBoxFlat = caixa(Color.TRANSPARENT, raio, margem)
	foco.set_border_width_all(2)
	foco.border_color = Color("#FFE08A")
	foco.draw_center = false
	botao.add_theme_stylebox_override("focus", foco)
	botao.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
