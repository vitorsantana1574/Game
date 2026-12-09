extends PanelContainer
## Monta o retrato a partir dos IDs que a carreira guarda para cada pessoa.

const Tema = preload("res://ui/temas/estilo.gd")
const TINGIMENTO = preload("res://ui/componentes/retrato_pessoa.gdshader")
const CORPOS: Dictionary = {
	"feminino": preload("res://assets/sprites/pessoas/corpos_femininos.webp"),
	"masculino": preload("res://assets/sprites/pessoas/corpos_masculinos.webp"),
}
const MASCARAS: Dictionary = {
	"feminino": preload("res://assets/sprites/pessoas/mascaras_femininos.webp"),
	"masculino": preload("res://assets/sprites/pessoas/mascaras_masculinos.webp"),
}
const PECAS = preload("res://assets/sprites/pessoas/pecas_realistas.webp")
const QUADRO: float = 240.0
const CORPO_PIXELS: int = 414
const PASSO_CORPO: int = 424
const PASSO_PECA: int = 368
const BIOTIPOS: Array[String] = [
	"baixo_magro", "baixo_medio", "baixo_forte",
	"medio_magro", "medio_medio", "medio_forte",
	"alto_magro", "alto_medio", "alto_forte",
]

# Mesma ordem das células dos atlas. Os pontos usam o quadro de 240 unidades.
# Em `rosto`, x e y marcam os olhos, z marca o queixo e w marca a boca.
const ROSTOS: Dictionary = {
	"feminino": [
		{"rosto": Vector4(120.74, 77.54, 149.54, 130.71), "topo": 18.83, "largura": 88.62, "pele": "tom_2"},
		{"rosto": Vector4(120.74, 77.54, 152.86, 129.6), "topo": 19.94, "largura": 95.26, "pele": "tom_2"},
		{"rosto": Vector4(121.85, 78.65, 153.97, 127.38), "topo": 18.83, "largura": 99.69, "pele": "tom_3"},
		{"rosto": Vector4(120.74, 75.32, 170.58, 134.03), "topo": 19.94, "largura": 88.62, "pele": "tom_4"},
		{"rosto": Vector4(119.63, 73.11, 157.29, 131.82), "topo": 18.83, "largura": 95.26, "pele": "tom_2"},
		{"rosto": Vector4(118.52, 73.11, 151.75, 124.06), "topo": 16.62, "largura": 97.48, "pele": "tom_5"},
		{"rosto": Vector4(122.95, 75.32, 165.05, 124.06), "topo": 16.62, "largura": 90.83, "pele": "tom_6"},
		{"rosto": Vector4(119.63, 77.54, 163.94, 129.6), "topo": 18.83, "largura": 93.05, "pele": "tom_4"},
		{"rosto": Vector4(119.63, 78.65, 160.62, 125.17), "topo": 18.83, "largura": 103.02, "pele": "tom_5"},
	],
	"masculino": [
		{"rosto": Vector4(119.63, 74.22, 155.08, 127.38), "topo": 15.51, "largura": 91.94, "pele": "tom_2"},
		{"rosto": Vector4(118.52, 74.22, 150.65, 122.95), "topo": 17.72, "largura": 98.58, "pele": "tom_3"},
		{"rosto": Vector4(122.95, 73.11, 153.97, 122.95), "topo": 17.72, "largura": 105.23, "pele": "tom_3"},
		{"rosto": Vector4(119.63, 76.43, 167.26, 136.25), "topo": 15.51, "largura": 93.05, "pele": "tom_3"},
		{"rosto": Vector4(119.63, 75.32, 166.15, 127.38), "topo": 17.72, "largura": 96.37, "pele": "tom_2"},
		{"rosto": Vector4(119.63, 70.89, 156.18, 121.85), "topo": 18.83, "largura": 95.26, "pele": "tom_5"},
		{"rosto": Vector4(121.85, 73.11, 167.26, 120.74), "topo": 16.62, "largura": 96.37, "pele": "tom_6"},
		{"rosto": Vector4(120.74, 75.32, 167.26, 121.85), "topo": 14.4, "largura": 94.15, "pele": "tom_3"},
		{"rosto": Vector4(118.52, 74.22, 156.18, 126.28), "topo": 14.4, "largura": 99.69, "pele": "tom_3"},
	],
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

	var sexo: String = "feminino" if dados.get("sexo") == "feminino" else "masculino"
	var indice: int = BIOTIPOS.find(dados.get("biotipo", ""))
	if indice == -1:
		indice = BIOTIPOS.find("medio_medio")
	var biotipo: Dictionary = ROSTOS[sexo][indice]
	var base: Color = _cor("pele", biotipo["pele"], Color("#C99A74"))
	var pele: Color = _cor("pele", dados.get("pele", ""), base)
	var pigmento: Color = _cor("cor_cabelo", dados.get("cor_cabelo", ""), Color("#3B2A1E"))
	var tamanho_corpo: Vector2 = Vector2.ONE * CORPO_PIXELS
	var pele_material: ShaderMaterial = _material(0, uniforme)
	pele_material.set_shader_parameter("mascara", MASCARAS[sexo])
	pele_material.set_shader_parameter("proporcao_pele", Vector3(
		pow((pele.r8 + 25.0) / (base.r8 + 25.0), 0.82),
		pow((pele.g8 + 25.0) / (base.g8 + 25.0), 0.82),
		pow((pele.b8 + 25.0) / (base.b8 + 25.0), 0.82)))
	pele_material.set_shader_parameter("tingir_uniforme", uniforme.a > 0.0)
	var corpo: TextureRect = _camada("corpo", _atlas(CORPOS[sexo], indice, 3, PASSO_CORPO, 5, tamanho_corpo),
		Rect2(Vector2.ZERO, Vector2.ONE * QUADRO))
	corpo.material = pele_material

	_adicionar_cabelo(biotipo, dados.get("cabelo", ""), pigmento)
	if sexo == "masculino":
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
