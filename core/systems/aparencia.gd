class_name Aparencia
extends RefCounted
## Aparência das pessoas por partes: corpo, pele, cabelo, cor do cabelo, barba e óculos.
## Só apresentação. A lógica sorteia e guarda o id de cada parte (estável por pessoa); a arte desenha.
## Opções e frequências em data/config/aparencia.json.

const PARTES: Array[String] = ["biotipo", "pele", "cabelo", "cor_cabelo", "barba", "oculos"]


static func regras() -> Dictionary:
	return Dados.aparencia()


## Aparência nova, sempre a mesma para o mesmo id. tipo: "jogador" ou "tecnico" (técnicos têm outras frequências).
## extra muda o sorteio sem mudar o id (usado para converter o número dos saves antigos).
static func gerar(id: String, tipo: String = "jogador", extra: int = 0) -> Dictionary:
	var saida: Dictionary = {}
	for parte: String in PARTES:
		saida[parte] = _sortear(parte, id, tipo, extra)
	return saida


## Confere uma aparência vinda do save. Aceita o número antigo (0 a 19) e completa ou troca partes que
## não existem mais na configuração, sempre do mesmo jeito para a mesma pessoa.
static func normalizar(dados: Variant, id: String, tipo: String = "jogador") -> Dictionary:
	if dados is int or dados is float:
		return gerar(id, tipo, int(dados) + 1)
	var saida: Dictionary = {}
	var atual: Dictionary = dados if dados is Dictionary else {}
	for parte: String in PARTES:
		var valor: String = str(atual.get(parte, ""))
		saida[parte] = valor if existe(parte, valor) else _sortear(parte, id, tipo, 0)
	return saida


static func existe(parte: String, valor: String) -> bool:
	for opcao: Dictionary in regras()["partes"].get(parte, []):
		if opcao["id"] == valor:
			return true
	return false


## Opções de cada parte para a tela: {parte: [{"id", "nome", ...campos de arte}]}, sem os pesos.
static func catalogo() -> Dictionary:
	var saida: Dictionary = {}
	for parte: String in PARTES:
		var lista: Array[Dictionary] = []
		for opcao: Dictionary in regras()["partes"][parte]:
			var copia: Dictionary = opcao.duplicate()
			copia.erase("peso")
			copia.erase("peso_tecnico")
			lista.append(copia)
		saida[parte] = lista
	return saida


static func _sortear(parte: String, id: String, tipo: String, extra: int) -> String:
	var opcoes: Array = regras()["partes"][parte]
	var total: float = 0.0
	for opcao: Dictionary in opcoes:
		total += _peso(opcao, tipo)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([id, parte, extra, "aparencia"])
	var alvo: float = rng.randf() * total
	for opcao: Dictionary in opcoes:
		alvo -= _peso(opcao, tipo)
		if alvo < 0.0:
			return str(opcao["id"])
	return str(opcoes.back()["id"])


static func _peso(opcao: Dictionary, tipo: String) -> float:
	if tipo == "tecnico" and opcao.has("peso_tecnico"):
		return maxf(0.0, float(opcao["peso_tecnico"]))
	return maxf(0.0, float(opcao.get("peso", 1)))
