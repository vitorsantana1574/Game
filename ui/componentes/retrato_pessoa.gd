extends PanelContainer
## Monta o retrato a partir dos IDs que a carreira guarda para cada pessoa.

const Tema = preload("res://ui/temas/estilo.gd")
const TINGIMENTO = preload("res://ui/componentes/retrato_pessoa.gdshader")
const CORPOS = preload("res://assets/sprites/pessoas/corpos_realistas.webp")
const MASCARAS = preload("res://assets/sprites/pessoas/mascaras_realistas.webp")
const PECAS = preload("res://assets/sprites/pessoas/pecas_realistas.webp")
const QUADRO: float = 240.0
const CORPO_PIXELS: int = 414
const PASSO_CORPO: int = 424
const PASSO_PECA: int = 368

# Os pontos estão no quadro de 240 unidades. X e Y marcam o centro dos olhos.
# Z e W marcam a altura do queixo e da boca.
const BIOTIPOS: Dictionary = {
	"baixo_magro": {"celula": 0, "rosto": Vector4(119, 90, 158, 136), "topo": 27.0, "largura": 79.0, "pele": "tom_2"},
	"baixo_medio": {"celula": 1, "rosto": Vector4(121, 87, 153, 131), "topo": 24.0, "largura": 89.0, "pele": "tom_2"},
	"baixo_forte": {"celula": 2, "rosto": Vector4(120, 84, 153, 129), "topo": 21.0, "largura": 93.0, "pele": "tom_3"},
	"medio_magro": {"celula": 3, "rosto": Vector4(117, 82, 166, 130), "topo": 15.0, "largura": 84.0, "pele": "tom_3"},
	"medio_medio": {"celula": 4, "rosto": Vector4(120, 82, 163, 133), "topo": 19.0, "largura": 91.0, "pele": "tom_2"},
	"medio_forte": {"celula": 5, "rosto": Vector4(121, 76, 156, 125), "topo": 17.0, "largura": 89.0, "pele": "tom_5"},
	"alto_magro": {"celula": 6, "rosto": Vector4(120, 83, 167, 130), "topo": 18.0, "largura": 88.0, "pele": "tom_6"},
	"alto_medio": {"celula": 7, "rosto": Vector4(121, 82, 162, 129), "topo": 17.0, "largura": 90.0, "pele": "tom_3"},
	"alto_forte": {"celula": 8, "rosto": Vector4(123, 82, 160, 129), "topo": 17.0, "largura": 95.0, "pele": "tom_4"},
}
const CABELOS: Dictionary = {
	"curto": {"celula": 0, "linha": Vector2(108, 105), "largura": 138.0, "topo": 34.0, "volume": 9.0, "ajuste": 1.14},
	"degrade": {"celula": 1, "linha": Vector2(108, 102), "largura": 132.0, "topo": 31.0, "volume": 8.0, "ajuste": 1.15},
	"topete": {"celula": 2, "linha": Vector2(108, 107), "largura": 154.0, "topo": 29.0, "volume": 17.0, "ajuste": 1.18},
	"cacheado": {"celula": 3, "linha": Vector2(108, 109), "largura": 148.0, "topo": 21.0, "volume": 15.0, "ajuste": 1.18},
	"crespo": {"celula": 4, "linha": Vector2(108, 107), "largura": 132.0, "topo": 36.0, "volume": 8.0, "ajuste": 1.18},
	"black": {"celula": 5, "linha": Vector2(108, 115), "largura": 122.0, "topo": 9.0, "volume": 28.0, "ajuste": 1.13},
	"longo_preso": {"celula": 6, "linha": Vector2(100, 84), "largura": 121.0, "topo": 21.0, "volume": 8.0, "ajuste": 1.18},
	"longo_solto": {"celula": 7, "linha": Vector2(104, 60), "largura": 123.0, "topo": 11.0, "volume": 7.0, "ajuste": 1.46},
	"raspado": {"celula": 8, "linha": Vector2(105, 87), "largura": 123.0, "topo": 34.0, "volume": 2.0, "ajuste": 1.12},
}
const BARBAS: Dictionary = {
	"rala": {"celula": 9, "boca": Vector2(124, 141), "largura": 216.0, "ponta": 211.0},
	"cavanhaque": {"celula": 10, "boca": Vector2(124, 136), "largura": 142.0, "ponta": 214.0},
	"cheia": {"celula": 11, "boca": Vector2(125, 137), "largura": 222.0, "ponta": 217.0},
}
const OCULOS: Dictionary = {"redondo": 12, "retangular": 13}

static var _catalogo: Dictionary
var _quadro: Control


func configurar(dados: Dictionary, tamanho: int = 96, uniforme: Color = Color.TRANSPARENT) -> void:
	custom_minimum_size = Vector2(tamanho, tamanho)
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_theme_stylebox_override("panel", Tema.caixa(Color("#0D1C32"), Tema.BORDA, 0, 7))
	if _catalogo.is_empty():
		_catalogo = Jogo.catalogo_aparencia()
	for filho: Node in get_children():
		remove_child(filho)
		filho.queue_free()
	var proporcao: AspectRatioContainer = AspectRatioContainer.new()
	proporcao.stretch_mode = AspectRatioContainer.STRETCH_FIT
	proporcao.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(proporcao)
	_quadro = Control.new()
	_quadro.mouse_filter = MOUSE_FILTER_IGNORE
	_quadro.clip_contents = true
	proporcao.add_child(_quadro)

	var biotipo: Dictionary = BIOTIPOS.get(dados.get("biotipo"), BIOTIPOS["medio_medio"])
	var base: Color = _cor("pele", biotipo["pele"], Color("#C99A74"))
	var pele: Color = _cor("pele", dados.get("pele", ""), base)
	var pigmento: Color = _cor("cor_cabelo", dados.get("cor_cabelo", ""), Color("#3B2A1E"))
	var tamanho_corpo: Vector2 = Vector2.ONE * CORPO_PIXELS
	var pele_material: ShaderMaterial = _material(0, uniforme)
	pele_material.set_shader_parameter("mascara", MASCARAS)
	pele_material.set_shader_parameter("proporcao_pele", Vector3(
		pow((pele.r8 + 25.0) / (base.r8 + 25.0), 0.82),
		pow((pele.g8 + 25.0) / (base.g8 + 25.0), 0.82),
		pow((pele.b8 + 25.0) / (base.b8 + 25.0), 0.82)))
	pele_material.set_shader_parameter("tingir_uniforme", uniforme.a > 0.0)
	var corpo: TextureRect = _camada("corpo", _atlas(CORPOS, biotipo["celula"], 3, PASSO_CORPO, 5, tamanho_corpo),
		Rect2(Vector2.ZERO, Vector2.ONE * QUADRO))
	corpo.material = pele_material

	_adicionar_cabelo(biotipo, dados.get("cabelo", ""), pigmento)
	_adicionar_barba(biotipo, dados.get("barba", ""), pigmento)
	_adicionar_oculos(biotipo, dados.get("oculos", ""))


func _adicionar_cabelo(biotipo: Dictionary, id: String, pigmento: Color) -> void:
	if not CABELOS.has(id):
		return
	var peca: Dictionary = CABELOS[id]
	var rosto: Vector4 = biotipo["rosto"]
	var linha: Vector2 = peca["linha"]
	var altura: float = rosto.y - (31.0 if id == "raspado" else 28.0)
	var escala: Vector2 = Vector2(
		biotipo["largura"] * peca["ajuste"] / peca["largura"],
		(altura - biotipo["topo"] + peca["volume"]) / (linha.y - peca["topo"]))
	var destino: Rect2 = Rect2(Vector2(rosto.x, altura) - linha * escala, escala * (650.0 / 3.0))
	var cabelo: TextureRect = _peca("cabelo", peca["celula"], Vector2(345, 345), destino)
	cabelo.material = _material(1, pigmento)


func _adicionar_barba(biotipo: Dictionary, id: String, pigmento: Color) -> void:
	if not BARBAS.has(id):
		return
	var peca: Dictionary = BARBAS[id]
	var rosto: Vector4 = biotipo["rosto"]
	var boca: Vector2 = peca["boca"]
	var escala: Vector2 = Vector2(
		biotipo["largura"] * (0.59 if id == "cavanhaque" else 0.96) / peca["largura"],
		(rosto.z - rosto.w + (5.0 if id == "cheia" else 1.0)) / (peca["ponta"] - boca.y))
	var destino: Rect2 = Rect2(Vector2(rosto.x, rosto.w) - boca * escala, escala * 250.0)
	var barba: TextureRect = _peca("barba", peca["celula"], Vector2(250, 250), destino)
	barba.material = _material(2, pigmento)
	if id == "rala":
		barba.modulate.a = 0.58


func _adicionar_oculos(biotipo: Dictionary, id: String) -> void:
	if not OCULOS.has(id):
		return
	var rosto: Vector4 = biotipo["rosto"]
	var tamanho: Vector2 = Vector2(1.0, 132.0 / 360.0) * float(biotipo["largura"]) * 1.10
	var destino: Rect2 = Rect2(Vector2(rosto.x, rosto.y) - tamanho * Vector2(0.5, 0.51), tamanho)
	_peca("oculos", OCULOS[id], Vector2(360, 132), destino)


func _peca(nome: String, indice: int, pixels: Vector2, destino: Rect2) -> TextureRect:
	return _camada(nome, _atlas(PECAS, indice, 4, PASSO_PECA, 4, pixels), destino)


func _camada(nome: String, textura: Texture2D, destino: Rect2) -> TextureRect:
	var visual: TextureRect = TextureRect.new()
	visual.name = nome
	visual.texture = textura
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.mouse_filter = MOUSE_FILTER_IGNORE
	_quadro.add_child(visual)
	visual.anchor_left = destino.position.x / QUADRO
	visual.anchor_top = destino.position.y / QUADRO
	visual.anchor_right = destino.end.x / QUADRO
	visual.anchor_bottom = destino.end.y / QUADRO
	visual.offset_left = 0.0
	visual.offset_top = 0.0
	visual.offset_right = 0.0
	visual.offset_bottom = 0.0
	return visual


static func _atlas(textura: Texture2D, indice: int, colunas: int, passo: int, margem: int, pixels: Vector2) -> AtlasTexture:
	var quadro: AtlasTexture = AtlasTexture.new()
	quadro.atlas = textura
	var origem: Vector2 = Vector2(indice % colunas, floori(float(indice) / colunas)) * passo + Vector2.ONE * margem
	quadro.region = Rect2(origem, pixels)
	quadro.filter_clip = true
	return quadro


static func _material(modo: int, cor: Color) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = TINGIMENTO
	material.set_shader_parameter("modo", modo)
	material.set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
	return material


static func _cor(parte: String, id: String, padrao: Color) -> Color:
	for item: Dictionary in _catalogo.get(parte, []):
		if item["id"] == id:
			return Color.from_string(item["cor"], padrao)
	return padrao
