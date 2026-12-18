extends TextureRect
## Troféu do Mundial girando: 72 quadros pré-renderizados no Blender, em 3 atlas de 6 × 4 quadros de 336 × 448.
## Toca a 18 quadros por segundo (uma volta a cada 4 s). Com o movimento reduzido, fica parado no quadro de frente.

const Movimento = preload("res://ui/temas/movimento.gd")
const ATLAS: Array[Texture2D] = [
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_0.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_1.webp"),
	preload("res://assets/sprites/mundial/trofeu_mundial_giro_2.webp"),
]
const QUADRO: Vector2 = Vector2(336, 448)
const QUADROS: int = 72
const POR_ATLAS: int = 24
const COLUNAS: int = 6
const POR_SEGUNDO: float = 18.0

var _tempo: float
var _quadro: int = -1
var _recorte: AtlasTexture = AtlasTexture.new()


func _init() -> void:
	texture = _recorte
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = MOUSE_FILTER_IGNORE
	_mostrar(0)


func _ready() -> void:
	set_process(not Movimento.reduzido())


func _process(delta: float) -> void:
	_tempo += delta
	var quadro: int = int(_tempo * POR_SEGUNDO) % QUADROS
	if quadro != _quadro:
		_mostrar(quadro)


func _mostrar(quadro: int) -> void:
	_quadro = quadro
	var local: int = quadro % POR_ATLAS
	_recorte.atlas = ATLAS[floori(quadro / float(POR_ATLAS))]
	_recorte.region = Rect2(Vector2(local % COLUNAS, floori(local / float(COLUNAS))) * QUADRO, QUADRO)
