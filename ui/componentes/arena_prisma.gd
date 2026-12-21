extends Control
## Compõe a arena do Blender e a projeção animada nas mesmas coordenadas de câmera.

const AtlasAnimado = preload("res://ui/componentes/atlas_animado.gd")
const ARENA: String = "res://assets/sprites/mundial/arena_mundial_palco.webp"
const HOLOGRAMA: String = "res://assets/sprites/mundial/arena_mundial_holograma.webp"
const CAMERA: Vector2 = Vector2(640, 360)
const RECORTE: Rect2 = Rect2(200, 42, 240, 226)

var _arena: TextureRect
var _holograma: TextureRect


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	_arena = TextureRect.new()
	_arena.texture = load(ARENA)
	_arena.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arena.stretch_mode = TextureRect.STRETCH_SCALE
	_arena.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_arena)
	_holograma = AtlasAnimado.new()
	var atlas: Array[Texture2D] = [load(HOLOGRAMA) as Texture2D]
	_holograma.configurar(atlas, RECORTE.size, Vector2i(8, 6), 48, 4.0)
	add_child(_holograma)
	resized.connect(_enquadrar)
	_enquadrar()


func _enquadrar() -> void:
	var escala: float = maxf(size.x / CAMERA.x, size.y / CAMERA.y)
	_arena.size = CAMERA * escala
	_arena.position = (size - _arena.size) * 0.5
	_holograma.position = _arena.position + RECORTE.position * escala
	_holograma.size = RECORTE.size * escala
