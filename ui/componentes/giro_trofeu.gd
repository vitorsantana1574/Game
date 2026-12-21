extends "res://ui/componentes/atlas_animado.gd"
## Prisma Mundial, com os 72 quadros originais suavizados na reprodução.

const ATLAS: Array[Texture2D] = [
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_0.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_1.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_2.webp"),
]


func _init() -> void:
	configurar(ATLAS, Vector2(336, 448), Vector2i(6, 4), 72, 5.6)
