class_name Aparencia
extends RefCounted
## Aparência das pessoas por partes: sexo, corpo, pele, cabelo, cor do cabelo, barba e óculos.
## O sexo é sorteado primeiro e decide o nome e as outras partes: uma opção com "sexo" só serve para esse
## sexo (barba só masculino, por regra, não por chance). O resto é só apresentação; a arte desenha.
## Cada pessoa tem sempre a mesma aparência (sorteio pela semente do id). Opções em data/config/aparencia.json.

const PARTES: Array[String] = ["sexo", "biotipo", "pele", "cabelo", "cor_cabelo", "barba", "oculos"]
const SEXOS: Array[String] = ["masculino", "feminino"]


static func regras() -> Dictionary:
	return Dados.aparencia()


## Aparência nova, sempre a mesma para o mesmo id. tipo: "jogador" ou "tecnico" (outras frequências).
## extra muda o sorteio sem mudar o id (converte o número dos saves antigos). sexo: força o sexo ("" sorteia).
static func gerar(id: String, tipo: String = "jogador", extra: int = 0, sexo: String = "") -> Dictionary:
	var saida: Dictionary = {}
	saida["sexo"] = sexo if SEXOS.has(sexo) else _sortear("sexo", id, tipo, extra, "")
	for parte: String in PARTES:
		if parte != "sexo":
			saida[parte] = _sortear(parte, id, tipo, extra, saida["sexo"])
	return saida


## Confere uma aparência vinda do save. Aceita o número antigo (0 a 19) e aparências sem sexo; nesses casos o
## sexo sai do primeiro nome da pessoa (nome), para não contradizer o nome que ela já tem. Partes que não
## existem mais, ou que não servem para o sexo (barba numa mulher), são sorteadas de novo, sempre iguais.
static func normalizar(dados: Variant, id: String, tipo: String = "jogador", nome: String = "") -> Dictionary:
	var atual: Dictionary = dados if dados is Dictionary else {}
	var sexo: String = str(atual.get("sexo", ""))
	if not SEXOS.has(sexo):
		sexo = sexo_do_nome(nome)
	if dados is int or dados is float:
		return gerar(id, tipo, int(dados) + 1, sexo)
	if not SEXOS.has(sexo):
		sexo = _sortear("sexo", id, tipo, 0, "")
	var saida: Dictionary = {"sexo": sexo}
	for parte: String in PARTES:
		if parte == "sexo":
			continue
		var valor: String = str(atual.get(parte, ""))
		saida[parte] = valor if serve(parte, valor, sexo) else _sortear(parte, id, tipo, 0, sexo)
	return saida


## A opção existe na configuração?
static func existe(parte: String, valor: String) -> bool:
	return not _opcao(parte, valor).is_empty()


## A opção existe e serve para esse sexo?
static func serve(parte: String, valor: String, sexo: String) -> bool:
	var opcao: Dictionary = _opcao(parte, valor)
	return not opcao.is_empty() and (not opcao.has("sexo") or str(opcao["sexo"]) == sexo)


## "feminino" ou "masculino" pelo primeiro nome (listas de data/nomes/jogadores.json); "" se o nome não está lá.
static func sexo_do_nome(nome: String) -> String:
	var primeiro: String = nome.strip_edges().get_slice(" ", 0)
	if primeiro.is_empty():
		return ""
	var listas: Dictionary = Dados.nomes_jogadores()["primeiros_nomes"]
	for sexo: String in SEXOS:
		if (listas[sexo] as Array).has(primeiro):
			return sexo
	return ""


## Primeiro nome sorteado da lista do sexo.
static func primeiro_nome(rng: RandomNumberGenerator, sexo: String) -> String:
	var lista: Array = Dados.nomes_jogadores()["primeiros_nomes"][sexo if SEXOS.has(sexo) else "masculino"]
	return str(lista[rng.randi() % lista.size()])


## Concordância dos textos: artigo, pronomes e a terminação "fim" ("vendid{fim}") do sexo da pessoa.
static func pronomes(sexo: String) -> Dictionary:
	if sexo == "feminino":
		return {"o": "a", "O": "A", "ele": "ela", "Ele": "Ela", "dele": "dela", "do": "da", "ao": "à", "pelo": "pela",
			"nosso": "nossa", "fim": "a"}
	return {"o": "o", "O": "O", "ele": "ele", "Ele": "Ele", "dele": "dele", "do": "do", "ao": "ao", "pelo": "pelo",
		"nosso": "nosso", "fim": "o"}


## Opções de cada parte para a tela: {parte: [{"id", "nome", ...campos de arte}]}, sem os pesos.
static func catalogo() -> Dictionary:
	var saida: Dictionary = {}
	for parte: String in PARTES:
		var lista: Array[Dictionary] = []
		for opcao: Dictionary in regras()["partes"][parte]:
			var copia: Dictionary = opcao.duplicate()
			for chave: String in ["peso", "peso_tecnico", "peso_feminino", "peso_tecnico_feminino"]:
				copia.erase(chave)
			lista.append(copia)
		saida[parte] = lista
	return saida


static func _opcao(parte: String, valor: String) -> Dictionary:
	for opcao: Dictionary in regras()["partes"].get(parte, []):
		if opcao["id"] == valor:
			return opcao
	return {}


static func _sortear(parte: String, id: String, tipo: String, extra: int, sexo: String) -> String:
	var opcoes: Array = regras()["partes"][parte]
	var pesos: Array[float] = []
	var total: float = 0.0
	for opcao: Dictionary in opcoes:
		var peso: float = 0.0 if opcao.has("sexo") and str(opcao["sexo"]) != sexo else _peso(opcao, tipo, sexo)
		pesos.append(peso)
		total += peso
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([id, parte, extra, "aparencia"])
	var alvo: float = rng.randf() * total
	for i: int in range(opcoes.size()):
		alvo -= pesos[i]
		if pesos[i] > 0.0 and alvo < 0.0:
			return str(opcoes[i]["id"])
	# Pesos todos zerados: a primeira opção que serve.
	for opcao: Dictionary in opcoes:
		if not opcao.has("sexo") or str(opcao["sexo"]) == sexo:
			return str(opcao["id"])
	return str(opcoes[0]["id"])


## O peso mais específico que existir: técnico feminino → feminino → técnico → geral.
static func _peso(opcao: Dictionary, tipo: String, sexo: String) -> float:
	var chaves: Array[String] = []
	if tipo == "tecnico" and sexo == "feminino":
		chaves.append("peso_tecnico_feminino")
	if sexo == "feminino":
		chaves.append("peso_feminino")
	if tipo == "tecnico":
		chaves.append("peso_tecnico")
	chaves.append("peso")
	for chave: String in chaves:
		if opcao.has(chave):
			return maxf(0.0, float(opcao[chave]))
	return 1.0
