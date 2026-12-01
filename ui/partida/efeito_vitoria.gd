extends Control
## Movimento das camadas da abertura. O placar usa nós de interface independentes.

const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const PASTA: String = "res://assets/sprites/vitoria/"
const DURACAO: float = 2.45
const ESTILHACOS: Array[Vector4] = [
	Vector4(-0.81, 0.09, 0.104, -0.31), Vector4(-0.60, -0.31, 0.085, -0.45),
	Vector4(-0.61, 0.37, 0.068, 1.18), Vector4(-0.91, -0.16, 0.050, 0.58),
	Vector4(0.81, -0.18, 0.100, 0.36), Vector4(0.61, 0.25, 0.084, 0.42),
	Vector4(0.71, -0.48, 0.054, 1.43), Vector4(0.94, 0.19, 0.052, -0.63),
	Vector4(-0.42, 0.51, 0.045, -0.32), Vector4(0.39, 0.50, 0.054, 0.28),
]

var _brasao: Texture2D
var _fragmentos: Array[Texture2D] = []
var _luz: GradientTexture2D
var _particulas: Array[Vector4] = []
var _alvo: Control
var _tempo: float


func preparar(alvo: Control) -> void:
	_alvo = alvo
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_brasao = Texturas.carregar(PASTA + "brasao.webp")
	for i: int in range(1, 5):
		_fragmentos.append(Texturas.carregar(PASTA + "estilhaco_%02d.webp" % i))
	_luz = GradientTexture2D.new()
	_luz.width = 192
	_luz.height = 192
	_luz.fill = GradientTexture2D.FILL_RADIAL
	_luz.fill_from = Vector2(0.5, 0.5)
	_luz.fill_to = Vector2(1.0, 0.5)
	_luz.gradient = Gradient.new()
	_luz.gradient.offsets = PackedFloat32Array([0, 0.27, 0.62, 1])
	_luz.gradient.colors = PackedColorArray([Color("#74d8ff99"), Color("#4dbfff4d"),
		Color("#348ada14"), Color("#348ada00")])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 47454
	for i: int in range(32):
		_particulas.append(Vector4(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	_alvo.item_rect_changed.connect(queue_redraw)


func exibir(tempo: float) -> void:
	_tempo = tempo
	queue_redraw()


func _draw() -> void:
	if _alvo == null or _brasao == null:
		return
	var tamanho: float = _alvo.size.y * 0.98
	if tamanho < 1.0:
		return
	var centro: Vector2 = _alvo.global_position - global_position + _alvo.size / 2.0
	var halo: float = fase(_tempo, 0.07, 1.16)
	var lado: float = minf(tamanho * 2.1, size.x * 0.94) * (1.0 + 0.13 * halo)
	var pulso: float = sin(PI * fase(_tempo, 0.49, 1.51))
	draw_texture_rect(_luz, Rect2(centro - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), false,
		Color(1.0, 1.0, 1.0, 0.68 * halo + 0.15 * pulso))
	var raio: float = tamanho * (0.42 + 0.21 * fase(_tempo, 0.42, 1.9))
	draw_set_transform(centro + Vector2(0.0, 8.0), 0.0, Vector2(1.0, 0.61))
	var cor_arco: Color = Color(0.47, 0.81, 0.96, 0.26 * halo)
	draw_arc(Vector2.ZERO, raio, 0.14, PI * 0.85, 40, cor_arco, 1.0, true)
	draw_arc(Vector2.ZERO, raio, PI * 1.14, PI * 1.85, 40, cor_arco, 1.0, true)
	draw_set_transform(Vector2.ZERO)
	for ponto: Vector4 in _particulas:
		var avanco: float = fase(_tempo, 0.12 + ponto.y * 0.37, 2.05)
		var deslocamento: Vector2 = Vector2((ponto.x - 0.5) * minf(size.x * 0.88, 1020.0),
			(ponto.y - 0.52) * tamanho * 1.63 - 35.0 * avanco)
		draw_circle(centro + deslocamento, 0.55 + 1.4 * ponto.w,
			Color(0.66, 0.89, 1.0, (0.14 + 0.42 * ponto.z) * avanco), true, -1.0, true)
	var espaco: float = minf(1.0, size.x / (tamanho * 2.27))
	for i: int in range(ESTILHACOS.size()):
		var ancora: Vector4 = ESTILHACOS[i]
		var avanco: float = fase(_tempo, 0.185 + i * 0.028, 1.47 + i * 0.034)
		var inicio: float = 0.5 + avanco * 0.5
		var deslocamento: Vector2 = Vector2(ancora.x * espaco, ancora.y) * tamanho * inicio
		deslocamento.y += 12.0 * (1.0 - avanco)
		_sprite(_fragmentos[i % 4], centro + deslocamento, tamanho * ancora.z * (0.74 + 0.26 * avanco),
			ancora.w + signf(ancora.x) * (1.0 - avanco) * 0.48, avanco * (0.55 if i in [3, 7] else 0.87))
	var entrada: float = fase(_tempo, 0.26, 1.33)
	_sprite(_brasao, centro + Vector2(0.0, 23.0 * (1.0 - entrada)),
		tamanho * (0.78 + 0.22 * entrada), 0.0, entrada)
	draw_set_transform(Vector2.ZERO)


func _sprite(textura: Texture2D, centro: Vector2, altura: float, angulo: float, alfa: float) -> void:
	if textura == null or alfa <= 0.0:
		return
	var dimensao: Vector2 = Vector2(altura * float(textura.get_width()) / float(textura.get_height()), altura)
	draw_set_transform(centro, angulo)
	draw_texture_rect(textura, Rect2(-dimensao * 0.5, dimensao), false, Color(1.0, 1.0, 1.0, alfa))


static func fase(tempo: float, inicio: float, fim: float) -> float:
	var t: float = clampf((tempo - inicio) / (fim - inicio), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)
