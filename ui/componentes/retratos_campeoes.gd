extends RefCounted

const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const PASTA: String = "res://assets/sprites/campeoes/"
const LADO_ICONE: float = 64.0


static func icone(id: String) -> Texture2D:
	return _carregar("icones/" + id)


static func carta(id: String) -> Texture2D:
	return _carregar(id)


static func sumario(id: String) -> Texture2D:
	return _carregar("sumario/" + id)


static func regiao_icone(abatido: bool = false) -> Rect2:
	return Rect2(0.0, LADO_ICONE if abatido else 0.0, LADO_ICONE, LADO_ICONE)


static func _carregar(recurso: String) -> Texture2D:
	var caminho: String = PASTA + recurso + ".webp"
	return Texturas.carregar(caminho) if FileAccess.file_exists(caminho) else null
