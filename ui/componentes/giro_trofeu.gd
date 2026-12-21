extends "res://ui/componentes/atlas_animado.gd"
## Giro do Prisma a 30 quadros renderizados por segundo, com uma volta de 5,6 s.

const ATLAS: Array[Texture2D] = [
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_0.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_1.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_2.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_3.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_4.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_5.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_6.webp"),
]


func _init() -> void:
	configurar(ATLAS, Vector2(272, 432), Vector2i(6, 4), 168, 5.6, false)
	# Recoloca só no desenho a transparência retirada no empacotamento.
	_recorte.margin = Rect2(32, 8, 64, 16)
	_recorte.filter_clip = true
