extends RefCounted
## Converte a arte do save e lê bandeiras gravadas pela versão anterior da interface.

const Arte = preload("res://ui/componentes/arte_bandeira.gd")
const ARQUIVO: String = "user://bandeiras_apresentacao.cfg"
const MAXIMO_BASE64: int = 349528 # 256 KiB codificados.


static func codificar(imagem: Image) -> String:
	return Marshalls.raw_to_base64(imagem.save_png_to_buffer())


static func ler_legado(slot: int, registro: Dictionary) -> String:
	if slot < 0 or registro.is_empty():
		return ""
	var arquivo: ConfigFile = ConfigFile.new()
	if arquivo.load(ARQUIVO) != OK:
		return ""
	var secao: String = str(slot)
	var metadados: Variant = arquivo.get_value(secao, "registro", {})
	if not metadados is Dictionary:
		return ""
	var antigo: Dictionary = metadados.duplicate()
	var atual: Dictionary = registro.duplicate()
	antigo.erase("bandeira_png")
	atual.erase("bandeira_png")
	return str(arquivo.get_value(secao, "png", "")) if antigo == atual else ""


static func decodificar(base64: String) -> Image:
	if not base64.begins_with("iVBORw0KGgo") or base64.length() > MAXIMO_BASE64 or base64.length() % 4 != 0:
		return null
	var formato: RegEx = RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")
	if formato.search(base64) == null:
		return null
	var png: PackedByteArray = Marshalls.base64_to_raw(base64)
	if png.is_empty():
		return null
	var imagem: Image = Image.new()
	if imagem.load_png_from_buffer(png) != OK or imagem.get_size() != Arte.TAMANHO:
		return null
	return imagem


static func cor_uniforme(imagem: Image) -> Color:
	if imagem == null or imagem.is_empty():
		return Color.TRANSPARENT
	# Uma cor discreta pode pertencer só ao emblema. Agrupe os tons pela área colorida da bandeira.
	var pesos: PackedFloat32Array = []
	pesos.resize(12)
	var somas: PackedVector3Array = []
	somas.resize(12)
	for y: int in range(2, imagem.get_height(), 6):
		for x: int in range(2, imagem.get_width(), 6):
			var pixel: Color = imagem.get_pixel(x, y)
			if pixel.a < 0.6 or pixel.v < 0.18 or pixel.s < 0.20:
				continue
			var grupo: int = posmod(roundi(pixel.h * 12.0), 12)
			var peso: float = pixel.a * pixel.s
			pesos[grupo] += peso
			somas[grupo] += Vector3(pixel.r, pixel.g, pixel.b) * peso
	var melhor: int = 0
	for indice: int in range(1, pesos.size()):
		if pesos[indice] > pesos[melhor]:
			melhor = indice
	if pesos[melhor] == 0.0:
		return Color.TRANSPARENT
	var media: Vector3 = somas[melhor] / pesos[melhor]
	var cor: Color = Color(media.x, media.y, media.z)
	return Color.from_hsv(cor.h, clampf(cor.s, 0.25, 0.74), clampf(cor.v, 0.34, 0.62))
