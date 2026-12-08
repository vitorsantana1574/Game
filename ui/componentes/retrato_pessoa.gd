extends PanelContainer
## Compõe um retrato usando o mesmo cadastro que a carreira mantém para a pessoa.

const Tema = preload("res://ui/temas/estilo.gd")
const TINGIMENTO = preload("res://ui/componentes/retrato_pessoa.gdshader")
const CORPOS = preload("res://assets/sprites/pessoas/corpos.webp")
const TONS = preload("res://assets/sprites/pessoas/tons.webp")
const ACESSORIOS = preload("res://assets/sprites/pessoas/acessorios.webp")
const QUADRO: int = 240
const BIOTIPOS: Array[String] = ["baixo_magro", "baixo_medio", "baixo_forte", "medio_magro",
	"medio_medio", "medio_forte", "alto_magro", "alto_medio", "alto_forte"]
const PECAS: Array[String] = ["cabelo_raspado", "cabelo_curto", "cabelo_degrade", "cabelo_topete",
	"cabelo_cacheado", "cabelo_crespo", "cabelo_black", "cabelo_longo_preso", "cabelo_longo_solto",
	"barba_rala", "barba_cavanhaque", "barba_cheia", "oculos_redondo", "oculos_retangular"]

static var _catalogo: Dictionary

var _camadas: Control


func configurar(dados: Dictionary, tamanho: int = 96) -> void:
	custom_minimum_size = Vector2(tamanho, tamanho)
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Tema.caixa(Color("#0D1C32"), Tema.BORDA, 0, 7))
	if _catalogo.is_empty():
		_catalogo = Jogo.catalogo_aparencia()
	if is_instance_valid(_camadas):
		remove_child(_camadas)
		_camadas.queue_free()
	_camadas = Control.new()
	_camadas.mouse_filter = MOUSE_FILTER_IGNORE
	_camadas.clip_contents = true
	add_child(_camadas)
	var biotipo: int = BIOTIPOS.find(dados.get("biotipo", "medio_medio"))
	if biotipo < 0:
		biotipo = BIOTIPOS.find("medio_medio")
	var pele: Color = _cor("pele", dados.get("pele", ""), Color("#C99A74"))
	var cabelo: Color = _cor("cor_cabelo", dados.get("cor_cabelo", ""), Color("#3B2A1E"))
	var corpo: TextureRect = _camada(_atlas(CORPOS, biotipo, 3))
	corpo.material = _tingir(pele, 0.69, TONS)
	for parte: String in ["cabelo", "barba", "oculos"]:
		var indice: int = PECAS.find("%s_%s" % [parte, dados.get(parte, "")])
		if indice < 0:
			continue
		var acessorio: TextureRect = _camada(_atlas(ACESSORIOS, indice, 4))
		acessorio.name = parte
		if parte != "oculos":
			acessorio.material = _tingir(cabelo, 0.65)


func _camada(textura: Texture2D) -> TextureRect:
	var visual: TextureRect = TextureRect.new()
	visual.texture = textura
	visual.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	visual.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	visual.mouse_filter = MOUSE_FILTER_IGNORE
	_camadas.add_child(visual)
	visual.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return visual


static func _atlas(textura: Texture2D, indice: int, colunas: int) -> AtlasTexture:
	var quadro: AtlasTexture = AtlasTexture.new()
	quadro.atlas = textura
	quadro.region = Rect2(indice % colunas * QUADRO, floori(float(indice) / colunas) * QUADRO, QUADRO, QUADRO)
	quadro.filter_clip = true
	return quadro


static func _tingir(cor: Color, neutro: float, mascara: Texture2D = null) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = TINGIMENTO
	material.set_shader_parameter("cor", cor)
	material.set_shader_parameter("neutro", neutro)
	material.set_shader_parameter("mascara_de_pele", mascara != null)
	if mascara:
		material.set_shader_parameter("mascara", mascara)
	return material


static func _cor(parte: String, id: String, padrao: Color) -> Color:
	for item: Dictionary in _catalogo.get(parte, []):
		if item["id"] == id:
			return Color.from_string(item["cor"], padrao)
	return padrao
