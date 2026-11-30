extends RefCounted

const ATLAS = preload("res://assets/sprites/transmissao/itens/pictogramas.svg")
const NOMES: Array[String] = ["espada", "machado", "orbe", "cajado", "livro", "lanterna", "manto", "escudo",
	"botas", "amuleto", "chama", "gota", "cristal", "rota", "luta", "bandeira"]


static func obter(nome: String) -> AtlasTexture:
	var i: int = maxi(0, NOMES.find(nome))
	var recorte: AtlasTexture = AtlasTexture.new()
	recorte.atlas = ATLAS
	recorte.filter_clip = true
	recorte.region = Rect2((i % 4) * 28, (i >> 2) * 28, 28, 28)
	return recorte
