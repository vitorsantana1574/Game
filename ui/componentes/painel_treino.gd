extends Control
## Ganhos do dia de treino, por atributo. As esferas voam até estas linhas.

const Tema = preload("res://ui/temas/estilo.gd")
const Pecas = preload("res://ui/componentes/pecas_sede.gd")
const Efeitos = preload("res://ui/componentes/efeitos_sede.gd")
const ORDEM: Array[String] = ["micro", "farm", "macro", "mental", "resistencia"]
const PASSO: float = 34.0
const TOPO: float = 56.0

var titulo: String = ""
var detalhe: String = ""
var efeitos: Efeitos
var _contagem: Dictionary = {}
var _previsto: Dictionary = {}
var _mostra: Dictionary = {}
var _pulo: Dictionary = {}
var _fonte: Font = Tema.tipografia(Tema.INTER)
var _numero: Font = Tema.tipografia(Tema.BARLOW_BOLD, true)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(170, TOPO + PASSO * 5)


func zerar(previsto: Dictionary) -> void:
	_previsto = previsto
	_contagem.clear()
	_mostra.clear()
	queue_redraw()


func somar(atributo: String) -> void:
	_contagem[atributo] = int(_contagem.get(atributo, 0)) + 1
	_pulo[atributo] = 1.0


func escrever(novo_titulo: String, novo_detalhe: String) -> void:
	if titulo != novo_titulo or detalhe != novo_detalhe:
		titulo = novo_titulo
		detalhe = novo_detalhe
		queue_redraw()


## Centro da bolinha de cada atributo, nas coordenadas do pai.
func alvos() -> Dictionary:
	var pontos: Dictionary = {}
	for i: int in range(ORDEM.size()):
		pontos[ORDEM[i]] = position + Vector2(13, TOPO + 13 + PASSO * i)
	return pontos


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var mudou: bool = false
	for id: String in ORDEM:
		var alvo: float = float(_contagem.get(id, 0)) / maxf(1.0, float(_previsto.get(id, 4)))
		var atual: float = _mostra.get(id, 0.0)
		if absf(alvo - atual) > 0.002:
			_mostra[id] = lerpf(atual, alvo, 1.0 - exp(-delta * 7.0))
			mudou = true
		if _pulo.get(id, 0.0) > 0.0:
			_pulo[id] = maxf(0.0, _pulo[id] - delta * 2.8)
			mudou = true
	if mudou:
		queue_redraw()


func _draw() -> void:
	draw_string_outline(_numero, Vector2(0, 20), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 6, Color(0, 0, 0, 0.6))
	draw_string(_numero, Vector2(0, 20), titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
	draw_string_outline(_fonte, Vector2(0, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, 210, 12, 5, Color(0, 0, 0, 0.6))
	draw_string(_fonte, Vector2(0, 38), detalhe, HORIZONTAL_ALIGNMENT_LEFT, 210, 12, Color("#C5D6CE"))
	for i: int in range(ORDEM.size()):
		var id: String = ORDEM[i]
		var y: float = TOPO + PASSO * i
		var salto: float = 1.0 + 0.35 * sin(_pulo.get(id, 0.0) * PI)
		_bola(Vector2(13, y + 13), 12.0 * salto, id)
		draw_string_outline(_fonte, Vector2(34, y + 11), Efeitos.NOMES[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.6))
		draw_string(_fonte, Vector2(34, y + 11), Efeitos.NOMES[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
		var texto: String = str(int(_contagem.get(id, 0)))
		var largura: float = _numero.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(_numero, Vector2(150 - largura, y + 12), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		draw_style_box(Pecas.caixa(Color(1, 1, 1, 0.16), 3, 0), Rect2(34, y + 18, 116, 5))
		var cheio: float = 116.0 * clampf(_mostra.get(id, 0.0), 0.0, 1.0)
		if cheio > 1.0:
			draw_style_box(Pecas.caixa(Efeitos.ATRIBUTOS[id], 3, 0), Rect2(34, y + 18, maxf(cheio, 5.0), 5))


func _bola(centro: Vector2, raio: float, id: String) -> void:
	var cor: Color = Efeitos.ATRIBUTOS[id]
	draw_circle(centro, raio * 1.45, Color(cor, 0.14), true, -1.0, true)
	draw_circle(centro, raio, cor, true, -1.0, true)
	draw_circle(centro - Vector2(raio, raio) * 0.32, raio * 0.36, Color(1, 1, 1, 0.42), true, -1.0, true)
	for traco: Array in Efeitos.TRACOS[id]:
		var linha: PackedVector2Array = []
		for k: int in range(0, traco.size(), 2):
			linha.append(centro + (Vector2(traco[k], traco[k + 1]) - Vector2(12, 12)) * raio * 1.25 / 24.0)
		draw_polyline(linha, Color("#06120D"), 1.7, true)
