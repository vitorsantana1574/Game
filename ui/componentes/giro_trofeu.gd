extends "res://ui/componentes/atlas_animado.gd"
## Giro do Prisma a 30 quadros renderizados por segundo, com uma volta de 5,6 s.

const PREFIXO: String = "res://assets/sprites/mundial/trofeu_mundial_giro_"
const TOTAL_ATLAS: int = 7


func _init() -> void:
	var atlas: Array[Texture2D] = []
	for indice: int in TOTAL_ATLAS:
		atlas.append(load(PREFIXO + str(indice) + ".webp") as Texture2D)
	configurar(atlas, Vector2(272, 432), Vector2i(6, 4), 168, 5.6, false)
	# Recoloca no desenho a transparência retirada no empacotamento.
	_recorte.margin = Rect2(32, 8, 64, 16)
	_recorte.filter_clip = true
