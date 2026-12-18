class_name SistemaMeta
extends RefCounted
## Leitura do meta pelo técnico (decisão do dono em 18/12). A força dos campeões no patch nunca aparece:
## a interface vê só setas ("alta", "estavel", "baixa") dos campeões que o time já conhece. Regras em
## data/config/draft.json ("meta"). Estado em carreira.clube["meta"]:
## {"patch", "desde", "progresso", "leituras": {campeao: {"leitura", "fonte"}}, "anterior": {campeao: leitura}}.
## Fontes: "tecnico" (estudo, pode errar) e "uso" (o elenco jogou o campeão em treino ou jogo: sempre certa).

const LEITURAS: Array[String] = ["baixa", "estavel", "alta"]


static func regras() -> Dictionary:
	return Dados.draft()["meta"]


static func estado(carreira: Carreira) -> Dictionary:
	var c: Dictionary = carreira.clube
	if not c.has("meta"):
		c["meta"] = {"patch": carreira.patch_numero, "desde": _inicio_do_patch(carreira.patch_numero), "progresso": 0.0,
			"leituras": {}, "anterior": {}}
	var m: Dictionary = c["meta"]
	if not m.has("usos"):
		m["usos"] = {}   # {campeao: {"dias", "ultimo"}}: dias diferentes em que o elenco usou o campeão no patch
	return m


static func _inicio_do_patch(numero: int) -> int:
	return (numero - 1) * int(Patch.regras()["dias_por_patch"]) + 1


## A leitura verdadeira de um campeão no patch.
static func leitura_real(carreira: Carreira, campeao: String) -> String:
	var r: Dictionary = regras()
	var forca: float = float(carreira.forcas_patch.get(campeao, 1.0))
	if forca >= float(r["alta_a_partir_de"]):
		return "alta"
	if forca <= float(r["baixa_ate"]):
		return "baixa"
	return "estavel"


## Um dia de estudo: patch novo zera o que se sabia; o técnico descobre campeões novos; o que o elenco
## usou desde o início do patch fica certo.
static func processar_dia(carreira: Carreira) -> void:
	var m: Dictionary = estado(carreira)
	if int(m["patch"]) != carreira.patch_numero:
		var anterior: Dictionary = {}
		for id: String in m["leituras"]:
			anterior[id] = str(m["leituras"][id]["leitura"])
		m["anterior"] = anterior
		m["leituras"] = {}
		m["patch"] = carreira.patch_numero
		m["desde"] = _inicio_do_patch(carreira.patch_numero)
		m["progresso"] = 0.0
		m["usos"] = {}
	var leituras: Dictionary = m["leituras"]
	# O que o elenco jogou em dias diferentes deste patch, em treino ou jogo oficial, ele sabe como está.
	var precisa: int = int(regras()["dias_de_uso_para_revelar"])
	for jogador: Jogador in carreira.organizacao.elenco:
		var usos: Dictionary = SistemaTreino.estado(jogador)["uso_campeao"]
		for id: String in usos:
			var dia_uso: int = int(usos[id])
			if dia_uso < int(m["desde"]):
				continue
			var u: Dictionary = m["usos"].get(id, {"dias": 0, "ultimo": 0})
			if dia_uso > int(u["ultimo"]):
				u["dias"] = int(u["dias"]) + 1
				u["ultimo"] = dia_uso
				m["usos"][id] = u
			if int(u["dias"]) >= precisa and str(leituras.get(id, {}).get("fonte", "")) != "uso":
				leituras[id] = {"leitura": leitura_real(carreira, id), "fonte": "uso"}
	# Estudo do técnico (o de hoje: sem ele de férias, menos com cansaço).
	var tecnico: Tecnico = SistemaTecnicos.efetivo(carreira.organizacao, carreira.dia)
	if tecnico == null:
		return
	var r: Dictionary = regras()
	var conhecimento: float = float(tecnico.atributos.get("conhecimento", 50))
	m["progresso"] = float(m["progresso"]) + float(r["por_dia_com_100"]) * conhecimento / 100.0
	var desconhecidos: Array[String] = []
	for id: String in Draft.ids_campeoes():
		if not leituras.has(id):
			desconhecidos.append(id)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "meta", carreira.dia])
	while float(m["progresso"]) >= 1.0 and not desconhecidos.is_empty():
		m["progresso"] = float(m["progresso"]) - 1.0
		var id: String = desconhecidos.pop_at(rng.randi() % desconhecidos.size())
		var leitura: String = leitura_real(carreira, id)
		if rng.randf() > float(r["precisao_base"]) + conhecimento * float(r["precisao_por_ponto"]):
			leitura = _vizinha(leitura, rng)
		leituras[id] = {"leitura": leitura, "fonte": "tecnico"}
	if desconhecidos.is_empty():
		m["progresso"] = 0.0


static func _vizinha(leitura: String, rng: RandomNumberGenerator) -> String:
	match leitura:
		"alta", "baixa":
			return "estavel"
		_:
			return "alta" if rng.randf() < 0.5 else "baixa"


## Leitura que a interface pode mostrar: "alta" | "estavel" | "baixa" | "" (ainda desconhecido).
static func leitura(carreira: Carreira, campeao: String) -> Dictionary:
	var item: Dictionary = estado(carreira)["leituras"].get(campeao, {})
	if item.is_empty():
		return {"leitura": "", "fonte": ""}
	return {"leitura": str(item["leitura"]), "fonte": str(item["fonte"])}


static func estado_publico(carreira: Carreira) -> Dictionary:
	var m: Dictionary = estado(carreira)
	var campeoes: Dictionary = {}
	for id: String in m["leituras"]:
		campeoes[id] = leitura(carreira, id)
	var tecnico: Tecnico = SistemaTecnicos.efetivo(carreira.organizacao, carreira.dia)
	return {"patch": int(m["patch"]), "conhecidos": campeoes.size(), "total": Draft.ids_campeoes().size(),
		"campeoes": campeoes, "anterior": (m["anterior"] as Dictionary).duplicate(), "estudando": tecnico != null,
		"por_semana": snappedf(float(regras()["por_dia_com_100"]) * 7.0 * float(tecnico.atributos.get("conhecimento", 0)) / 100.0, 0.1) if tecnico else 0.0}
