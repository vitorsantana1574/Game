extends RefCounted
## Caminhos da Caldeira Glacial: as fichas andam pelas rotas, pontes e trilhas da arte em vez de
## cortar penhascos em linha reta. A malha vem de assets/sprites/mapa/caldeira_caminhos.png
## (gerada por tools/arte/gerar_malha_caldeira.py): 250 x 250 células de 4 unidades, onde o tom
## diz quão perto do meio do caminho a célula está (o trajeto prefere o meio).

const MALHA: String = "res://assets/sprites/mapa/caldeira_caminhos.png"
const CELULA: float = 4.0
const BUSCA_MAXIMA: int = 24

var pronta: bool = false
var _astar: AStarGrid2D
var _livre: PackedByteArray
var _lado: int


func carregar() -> bool:
	# O PNG vai no pacote como está (importador "keep"), sem compressão de textura.
	var imagem: Image = Image.new()
	var dados_arquivo: PackedByteArray = FileAccess.get_file_as_bytes(MALHA)
	if dados_arquivo.is_empty() or imagem.load_png_from_buffer(dados_arquivo) != OK:
		push_error("Não foi possível carregar a malha de caminhos.")
		return false
	imagem.convert(Image.FORMAT_L8)
	_lado = imagem.get_width()
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _lado, _lado)
	_astar.cell_size = Vector2(CELULA, CELULA)
	_astar.offset = Vector2(CELULA, CELULA) * 0.5
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_astar.update()
	_livre = PackedByteArray()
	_livre.resize(_lado * _lado)
	var dados: PackedByteArray = imagem.get_data()
	for i: int in range(_lado * _lado):
		var tom: int = dados[i]
		var celula: Vector2i = Vector2i(i % _lado, i / _lado)
		if tom < 64:
			_astar.set_point_solid(celula, true)
		else:
			_livre[i] = 1
			# Perto da borda custa mais: o trajeto corre pelo meio da pedra.
			_astar.set_point_weight_scale(celula, 1.0 + 2.5 * (1.0 - float(tom - 128) / 127.0))
	pronta = true
	return true


## Trajeto entre dois pontos da arte (unidades de 0 a 1000), já suavizado.
func caminho(de: Vector2, para: Vector2) -> PackedVector2Array:
	var saida: PackedVector2Array = PackedVector2Array([de, para])
	if not pronta:
		return saida
	var a: Vector2i = _mais_proxima(_celula(de))
	var b: Vector2i = _mais_proxima(_celula(para))
	if a.x < 0 or b.x < 0:
		return saida
	if a == b:
		return saida
	var pontos: PackedVector2Array = _astar.get_point_path(a, b)
	if pontos.size() < 2:
		return saida
	pontos[0] = de if _livre_em(_celula(de)) else pontos[0]
	pontos[pontos.size() - 1] = para if _livre_em(_celula(para)) else pontos[pontos.size() - 1]
	var simples: PackedVector2Array = _encurtar(pontos)
	if not _livre_em(_celula(de)):
		simples.insert(0, de)
	if not _livre_em(_celula(para)):
		simples.append(para)
	return simples


static func comprimento(trilha: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in range(1, trilha.size()):
		total += trilha[i - 1].distance_to(trilha[i])
	return total


## Ponto a uma fração do comprimento da trilha (0 = início, 1 = fim).
static func ponto_na_trilha(trilha: PackedVector2Array, fracao: float, total: float = -1.0) -> Vector2:
	if trilha.size() == 1:
		return trilha[0]
	if total < 0.0:
		total = comprimento(trilha)
	var alvo: float = clampf(fracao, 0.0, 1.0) * total
	for i: int in range(1, trilha.size()):
		var trecho: float = trilha[i - 1].distance_to(trilha[i])
		if alvo <= trecho or i == trilha.size() - 1:
			return trilha[i - 1].lerp(trilha[i], clampf(alvo / maxf(trecho, 0.0001), 0.0, 1.0))
		alvo -= trecho
	return trilha[trilha.size() - 1]


func _celula(p: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(p.x / CELULA), 0, _lado - 1), clampi(floori(p.y / CELULA), 0, _lado - 1))


func _livre_em(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _lado and c.y < _lado and _livre[c.y * _lado + c.x] == 1


## Célula andável mais próxima (busca em anéis); (-1, -1) se não houver perto.
func _mais_proxima(c: Vector2i) -> Vector2i:
	if _livre_em(c):
		return c
	for raio: int in range(1, BUSCA_MAXIMA + 1):
		var melhor: Vector2i = Vector2i(-1, -1)
		var melhor_d: int = 1 << 30
		for dx: int in range(-raio, raio + 1):
			for dy: int in [-raio, raio]:
				var p: Vector2i = c + Vector2i(dx, dy)
				if _livre_em(p) and dx * dx + dy * dy < melhor_d:
					melhor = p
					melhor_d = dx * dx + dy * dy
		for dy: int in range(-raio + 1, raio):
			for dx: int in [-raio, raio]:
				var p: Vector2i = c + Vector2i(dx, dy)
				if _livre_em(p) and dx * dx + dy * dy < melhor_d:
					melhor = p
					melhor_d = dx * dx + dy * dy
		if melhor.x >= 0:
			return melhor
	return Vector2i(-1, -1)


## Tira os pontos intermediários quando dá para ir em linha reta sem sair da pedra.
func _encurtar(pontos: PackedVector2Array) -> PackedVector2Array:
	var saida: PackedVector2Array = PackedVector2Array([pontos[0]])
	var i: int = 0
	while i < pontos.size() - 1:
		# Olha até 40 pontos à frente (trilhas longas viram poucos segmentos sem custar caro).
		var j: int = mini(pontos.size() - 1, i + 40)
		while j > i + 1 and not _reta_livre(pontos[i], pontos[j]):
			j -= 1
		saida.append(pontos[j])
		i = j
	return saida


func _reta_livre(a: Vector2, b: Vector2) -> bool:
	var passos: int = maxi(1, ceili(a.distance_to(b) / CELULA))
	for k: int in range(passos + 1):
		if not _livre_em(_celula(a.lerp(b, float(k) / passos))):
			return false
	return true
