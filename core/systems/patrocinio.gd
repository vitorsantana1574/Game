class_name SistemaPatrocinio
extends RefCounted
## Patrocinador principal do clube do jogador (decisão do dono em 18/12). Regras em data/config/patrocinio.json.
## Estado em carreira.clube["patrocinio"]: {"atual": {} ou contrato, "propostas": [proposta], "contador", "lote"}.
## Proposta/contrato: {"id", "marca", "setor", "mensal", "duracao_meses", "bonus_titulo", "multa", "expira"} e,
## no contrato, "inicio" e "fim".


static func regras() -> Dictionary:
	return Dados.patrocinio()


static func estado(carreira: Carreira) -> Dictionary:
	var c: Dictionary = carreira.clube
	if not c.has("patrocinio"):
		c["patrocinio"] = {"atual": {}, "propostas": [], "contador": 0, "lote": 0}
	return c["patrocinio"]


## Valor mensal de referência pela reputação.
static func mensal_base(reputacao: float) -> float:
	var r: Dictionary = regras()
	return float(r["base"]) + reputacao * reputacao * float(r["por_reputacao2"])


## Um dia: contrato que acabou sai; propostas vencidas somem; nos dias de oferta chegam propostas novas.
static func processar_dia(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	var p: Dictionary = estado(carreira)
	var r: Dictionary = regras()
	if not (p["atual"] as Dictionary).is_empty() and carreira.dia > int(p["atual"]["fim"]):
		var antigo: Dictionary = p["atual"]
		p["atual"] = {}
		avisos.append({"sinal": "patrocinio_encerrado", "args": [antigo.duplicate(), "fim_do_contrato"]})
	var vencidas: bool = false
	for proposta: Dictionary in (p["propostas"] as Array).duplicate():
		if carreira.dia > int(proposta["expira"]):
			(p["propostas"] as Array).erase(proposta)
			vencidas = true
	if vencidas and (p["propostas"] as Array).is_empty():
		SistemaClube.marcar_ref(carreira, "patrocinio:%d" % int(p["lote"]))
	var dias_de_oferta: Array = (r["dias_de_oferta"] as Array).map(func(d: Variant) -> int: return int(d))   # o JSON traz float
	if dias_de_oferta.has(Calendario.dia_do_ano(carreira.dia)) and _precisa(carreira):
		gerar_propostas(carreira, avisos)


static func _precisa(carreira: Carreira) -> bool:
	var atual: Dictionary = estado(carreira)["atual"]
	return atual.is_empty() or int(atual["fim"]) - carreira.dia <= int(regras()["renovar_com_dias"])


## Propostas novas pela reputação (substituem as que estavam abertas).
static func gerar_propostas(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	var p: Dictionary = estado(carreira)
	var r: Dictionary = regras()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "patrocinio", carreira.dia])
	var reputacao: float = carreira.organizacao.reputacao
	var quantas: int = int(r["propostas"]) + (1 if reputacao >= float(r["proposta_extra_reputacao"]) else 0)
	var marcas: Array = (r["marcas"] as Array).duplicate()
	var atual_marca: String = str(p["atual"].get("marca", ""))
	marcas = marcas.filter(func(m: Dictionary) -> bool: return m["nome"] != atual_marca)
	p["propostas"] = []
	p["lote"] = int(p["lote"]) + 1
	for i: int in range(mini(quantas, marcas.size())):
		var marca: Dictionary = marcas.pop_at(rng.randi() % marcas.size())
		var duracao: int = int(r["duracoes"][rng.randi() % (r["duracoes"] as Array).size()])
		var mensal: float = mensal_base(reputacao) * rng.randf_range(1.0 - float(r["variacao"]), 1.0 + float(r["variacao"]))
		if duracao >= 12:
			mensal *= float(r["fator_12_meses"])
		var valor: int = maxi(100, roundi(mensal / 100.0) * 100)
		p["contador"] = int(p["contador"]) + 1
		(p["propostas"] as Array).append({"id": "pt%04d" % int(p["contador"]), "marca": marca["nome"], "setor": marca["setor"],
			"mensal": valor, "duracao_meses": duracao,
			"bonus_titulo": valor * rng.randi_range(int(r["bonus_titulo_mensalidades"][0]), int(r["bonus_titulo_mensalidades"][1])),
			"multa": valor * int(r["multa_mensalidades"]), "expira": carreira.dia + int(r["validade_dias"]) - 1})
	avisos.append({"sinal": "patrocinio_propostas", "args": [publico(carreira)["propostas"]]})


## Assina a proposta. Se havia contrato, ele é substituído (sem multa só se estiver no fim; senão quem chama cobra).
static func aceitar(carreira: Carreira, id: String) -> Dictionary:
	var p: Dictionary = estado(carreira)
	for proposta: Dictionary in p["propostas"]:
		if proposta["id"] == id:
			var contrato: Dictionary = proposta.duplicate()
			contrato.erase("expira")
			contrato["inicio"] = carreira.dia
			contrato["fim"] = carreira.dia + int(proposta["duracao_meses"]) * Dados.dias_por_mes() - 1
			p["atual"] = contrato
			p["propostas"] = []
			SistemaClube.marcar_ref(carreira, "patrocinio:%d" % int(p["lote"]))
			return contrato
	return {}


## Multa para romper agora: zero quando o contrato já está na janela de renovação.
static func multa_para_romper(carreira: Carreira) -> int:
	var atual: Dictionary = estado(carreira)["atual"]
	if atual.is_empty() or _precisa(carreira):
		return 0
	return int(atual["multa"])


## Mensalidade do mês (no dia de pagamento). 0 sem contrato.
static func mensalidade(carreira: Carreira) -> int:
	var atual: Dictionary = estado(carreira)["atual"]
	return 0 if atual.is_empty() else int(atual["mensal"])


## Bônus de título previsto no contrato (etapa ou Mundial).
static func bonus_titulo(carreira: Carreira) -> int:
	var atual: Dictionary = estado(carreira)["atual"]
	return 0 if atual.is_empty() else int(atual["bonus_titulo"])


static func publico(carreira: Carreira) -> Dictionary:
	var p: Dictionary = estado(carreira)
	var atual: Dictionary = (p["atual"] as Dictionary).duplicate()
	if not atual.is_empty():
		atual["meses_restantes"] = maxi(0, ceili(float(int(atual["fim"]) - carreira.dia + 1) / float(Dados.dias_por_mes())))
		atual["multa_para_romper"] = multa_para_romper(carreira)
	return {"atual": atual, "propostas": (p["propostas"] as Array).duplicate(true),
		"referencia_mensal": roundi(mensal_base(carreira.organizacao.reputacao))}
