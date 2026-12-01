extends Control
## Movimento das camadas da abertura. O placar usa nós de interface independentes.

const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const PASTA_VITORIA: String = "res://assets/sprites/vitoria/"
const PASTA_DERROTA: String = "res://assets/sprites/derrota/"
const DURACAO_VITORIA: float = 2.45
const DURACAO_DERROTA: float = 2.7
const ESTILHACOS_VITORIA: Array[Vector4] = [
	Vector4(-0.81, 0.09, 0.104, -0.31), Vector4(-0.60, -0.31, 0.085, -0.45),
	Vector4(-0.61, 0.37, 0.068, 1.18), Vector4(-0.91, -0.16, 0.050, 0.58),
	Vector4(0.81, -0.18, 0.100, 0.36), Vector4(0.61, 0.25, 0.084, 0.42),
	Vector4(0.71, -0.48, 0.054, 1.43), Vector4(0.94, 0.19, 0.052, -0.63),
	Vector4(-0.42, 0.51, 0.045, -0.32), Vector4(0.39, 0.50, 0.054, 0.28),
]
const ESTILHACOS_DERROTA: Array[Vector4] = [
	Vector4(-0.22, -0.19, -0.45, 0.081), Vector4(0.24, -0.09, 0.33, 0.069),
	Vector4(-0.26, 0.15, -0.47, 0.118), Vector4(0.22, 0.13, 0.42, 0.098),
	Vector4(-0.16, 0.27, -0.38, 0.089), Vector4(0.13, 0.27, 0.31, 0.072),
	Vector4(-0.24, 0.30, -0.32, 0.065), Vector4(0.25, 0.23, 0.48, 0.062),
	Vector4(-0.11, 0.12, -0.18, 0.021), Vector4(0.14, 0.02, 0.24, 0.024),
]
const INCLINACOES: Array[float] = [-0.28, 0.33, -0.54, 0.72, -0.23, 0.56, 1.04, -0.68, -0.16, 0.66]

var _brasao: Texture2D
var _brasao_aceso: Texture2D
var _fragmentos: Array[Texture2D] = []
var _luz: GradientTexture2D
var _particulas: Array[Vector4] = []
var _alvo: Control
var _tempo: float


func preparar(alvo: Control, venceu: bool) -> void:
	_alvo = alvo
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pasta: String = PASTA_VITORIA if venceu else PASTA_DERROTA
	_brasao = Texturas.carregar(pasta + "brasao.webp")
	if not venceu:
		_brasao_aceso = Texturas.carregar(PASTA_VITORIA + "brasao.webp")
	for i: int in range(1, 5):
		_fragmentos.append(Texturas.carregar(pasta + "estilhaco_%02d.webp" % i))
	_luz = GradientTexture2D.new()
	_luz.width = 192
	_luz.height = 192
	_luz.fill = GradientTexture2D.FILL_RADIAL
	_luz.fill_from = Vector2(0.5, 0.5)
	_luz.fill_to = Vector2(1.0, 0.5)
	_luz.gradient = Gradient.new()
	_luz.gradient.offsets = PackedFloat32Array([0, 0.27, 0.62, 1])
	if venceu:
		_luz.gradient.colors = PackedColorArray([Color("#74d8ff99"), Color("#4dbfff4d"),
			Color("#348ada14"), Color("#348ada00")])
	else:
		_luz.gradient.colors = PackedColorArray([Color("#a0d0edac"), Color("#689ac272"),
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
	if _brasao_aceso != null:
		_desenhar_derrota(centro, tamanho)
	else:
		_desenhar_vitoria(centro, tamanho)
	draw_set_transform(Vector2.ZERO)


func _desenhar_vitoria(centro: Vector2, tamanho: float) -> void:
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
	for i: int in range(ESTILHACOS_VITORIA.size()):
		var ancora: Vector4 = ESTILHACOS_VITORIA[i]
		var avanco: float = fase(_tempo, 0.185 + i * 0.028, 1.47 + i * 0.034)
		var inicio: float = 0.5 + avanco * 0.5
		var deslocamento: Vector2 = Vector2(ancora.x * espaco, ancora.y) * tamanho * inicio
		deslocamento.y += 12.0 * (1.0 - avanco)
		_sprite(_fragmentos[i % 4], centro + deslocamento, tamanho * ancora.z * (0.74 + 0.26 * avanco),
			ancora.w + signf(ancora.x) * (1.0 - avanco) * 0.48, avanco * (0.55 if i in [3, 7] else 0.87))
	var entrada: float = fase(_tempo, 0.26, 1.33)
	_sprite(_brasao, centro + Vector2(0.0, 23.0 * (1.0 - entrada)),
		tamanho * (0.78 + 0.22 * entrada), 0.0, entrada)


func _desenhar_derrota(centro: Vector2, tamanho: float) -> void:
	var entrada: float = fase(_tempo, 0.1, 0.67)
	var perda: float = fase(_tempo, 0.7, 1.7)
	var residual: float = 1.0 - perda
	var lado: float = minf(tamanho * 1.85, size.x * 0.92)
	draw_texture_rect(_luz, Rect2(centro - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), false,
		Color(1.0, 1.0, 1.0, entrada * (0.38 * residual + 0.045)))

	var posicao: Vector2 = centro + Vector2(0.0, -12.0 + 14.0 * perda + 13.0 * (1.0 - entrada))
	posicao.x += sin(20.0 * perda) * 3.3 * residual
	var altura: float = tamanho * (0.94 + 0.06 * entrada)
	_sprite(_brasao, posicao, altura, -0.023 * perda, entrada)
	_sprite(_brasao_aceso, posicao, altura, -0.023 * perda, entrada * 0.66 * (1.0 - fase(_tempo, 0.565, 1.2)))
	draw_set_transform(Vector2.ZERO)

	var largura_neve: float = minf(size.x * 0.94, 1090.0)
	for ponto: Vector4 in _particulas:
		var deriva: float = fase(_tempo, 0.12 + ponto.y * 0.44, 2.6)
		var deslocamento: Vector2 = Vector2((ponto.x - 0.5) * largura_neve + (26.0 + ponto.w * 59.0) * deriva,
			(ponto.y - 0.52) * tamanho * 2.1 + 43.0 * deriva)
		draw_circle(centro + deslocamento, 0.45 + 1.05 * ponto.w,
			Color(0.71, 0.81, 0.88, (0.09 + ponto.z * 0.27) * deriva), true, -1.0, true)

	var espaco: float = minf(1.0, size.x / (tamanho * 2.25))
	for i: int in range(ESTILHACOS_DERROTA.size()):
		var ancora: Vector4 = ESTILHACOS_DERROTA[i]
		var inicio: float = 0.69 + i * 0.039
		var trecho: float = (_tempo - inicio) / (0.93 + i * 0.031)
		if trecho <= 0.0 or trecho >= 1.0:
			continue
		var visivel: float = fase(trecho, 0.0, 0.12) * (1.0 - fase(trecho, 0.5, 1.0))
		var queda: float = 0.69 * trecho * trecho + 0.19 * trecho
		var deslocamento: Vector2 = Vector2((ancora.x + ancora.z * fase(trecho, 0.0, 1.0)) * espaco,
			ancora.y + queda) * tamanho
		var giro: float = INCLINACOES[i] + signf(ancora.z) * trecho * 2.1
		_sprite(_fragmentos[i % _fragmentos.size()], Vector2(centro.x, posicao.y) + deslocamento,
			tamanho * ancora.w * (0.92 - 0.11 * trecho), giro, visivel * 0.91)
	draw_set_transform(Vector2.ZERO)
	var pulso: float = sin(PI * fase(_tempo, 0.615, 1.08)) * 0.35
	var nucleo: Vector2 = Vector2.ONE * lado * 0.55
	draw_texture_rect(_luz, Rect2(posicao - nucleo * 0.5, nucleo), false, Color(1.0, 1.0, 1.0, pulso))


func _sprite(textura: Texture2D, centro: Vector2, altura: float, angulo: float, alfa: float) -> void:
	if textura == null or alfa <= 0.0:
		return
	var dimensao: Vector2 = Vector2(altura * float(textura.get_width()) / float(textura.get_height()), altura)
	draw_set_transform(centro, angulo)
	draw_texture_rect(textura, Rect2(-dimensao * 0.5, dimensao), false, Color(1.0, 1.0, 1.0, alfa))


static func fase(tempo: float, inicio: float, fim: float) -> float:
	var t: float = clampf((tempo - inicio) / (fim - inicio), 0.0, 1.0)
	return 1.0 - pow(1.0 - t, 3.0)
