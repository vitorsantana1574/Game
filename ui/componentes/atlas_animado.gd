extends TextureRect
## Reproduz um atlas do Blender interpolando a cor e a transparência entre quadros.

const Movimento = preload("res://ui/temas/movimento.gd")
const MISTURA: Shader = preload("res://ui/componentes/atlas_animado.gdshader")

var _atlas: Array[Texture2D]
var _celula: Vector2
var _grade: Vector2i
var _total: int
var _duracao: float
var _velocidade: float = 1.0
var _quadro: int = -1
var _recorte: AtlasTexture = AtlasTexture.new()
var _mistura: ShaderMaterial = ShaderMaterial.new()


func configurar(atlas: Array[Texture2D], celula: Vector2, grade: Vector2i, quadros: int, duracao: float) -> void:
	_atlas = atlas
	_celula = celula
	_grade = grade
	_total = quadros
	_duracao = duracao
	expand_mode = EXPAND_IGNORE_SIZE
	stretch_mode = STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = MOUSE_FILTER_IGNORE
	texture = _recorte
	_mistura.shader = MISTURA
	material = _mistura
	_mostrar(0)


func _ready() -> void:
	_velocidade = Movimento.velocidade()
	visibility_changed.connect(_atualizar_reproducao)
	_atualizar_reproducao()


func _atualizar_reproducao() -> void:
	if not is_visible_in_tree():
		set_process(false)
		return
	var reduzido: bool = Movimento.reduzido()
	set_process(not reduzido)
	if reduzido:
		_mostrar(0)
		_mistura.set_shader_parameter("fase", 0.0)


func _process(_delta: float) -> void:
	var segundos: float = Time.get_ticks_msec() * 0.001 * _velocidade
	var amostra: float = fposmod(segundos / _duracao, 1.0) * _total
	var quadro: int = floori(amostra)
	if quadro != _quadro:
		_mostrar(quadro)
	_mistura.set_shader_parameter("fase", amostra - quadro)


func _mostrar(quadro: int) -> void:
	_quadro = quadro
	var por_atlas: int = _grade.x * _grade.y
	var atual: Texture2D = _atlas[floori(float(quadro) / por_atlas)]
	var seguinte: int = (quadro + 1) % _total
	var proximo: Texture2D = _atlas[floori(float(seguinte) / por_atlas)]
	_recorte.atlas = atual
	_recorte.region = _regiao(quadro % por_atlas)
	_mistura.set_shader_parameter("recorte_atual", _normalizado(_recorte.region, atual.get_size()))
	_mistura.set_shader_parameter("proximo_atlas", proximo)
	_mistura.set_shader_parameter("recorte_proximo", _normalizado(_regiao(seguinte % por_atlas), proximo.get_size()))


func _regiao(local: int) -> Rect2:
	@warning_ignore("integer_division")
	var linha: int = local / _grade.x
	return Rect2(Vector2(local % _grade.x, linha) * _celula, _celula)


static func _normalizado(recorte: Rect2, tamanho: Vector2) -> Vector4:
	var posicao: Vector2 = recorte.position / tamanho
	var proporcao: Vector2 = recorte.size / tamanho
	return Vector4(posicao.x, posicao.y, proporcao.x, proporcao.y)
