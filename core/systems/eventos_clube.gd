class_name SistemaEventosClube
extends RefCounted
## Convites e acontecimentos com escolha (decisão do dono em 18/12). Regras em data/config/eventos.json.
## Estado em carreira.clube["eventos"]: {"pendentes": [evento], "contador"}.
## Evento: {"id", "tipo", "dia", "expira", "titulo", "texto", "alvo", "valores": {"valor", "custo"},
## "opcoes": [{"id", "texto", "efeitos", "resumo"}]}.


static func regras() -> Dictionary:
	return Dados.eventos()


static func estado(carreira: Carreira) -> Dictionary:
	var c: Dictionary = carreira.clube
	if not c.has("eventos"):
		c["eventos"] = {"pendentes": [], "contador": 0}
	return c["eventos"]


## Chance por dia: média mensal, multiplicada pela reputação (0 → mínimo; 80 → máximo).
static func chance_do_dia(reputacao: float) -> float:
	var r: Dictionary = regras()
	var fator: float = lerpf(float(r["fator_reputacao_minimo"]), float(r["fator_reputacao_maximo"]), clampf(reputacao / 80.0, 0.0, 1.0))
	return float(r["por_mes"]) / float(Dados.dias_por_mes()) * fator


## Um dia: o que expirou sai (aplicando "ao_expirar") e talvez chegue um evento novo.
static func processar_dia(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	var e: Dictionary = estado(carreira)
	for evento: Dictionary in (e["pendentes"] as Array).duplicate():
		if carreira.dia > int(evento["expira"]):
			(e["pendentes"] as Array).erase(evento)
			var tipo: Dictionary = Dados.por_id(regras()["tipos"], evento["tipo"])
			_aplicar(carreira, evento, tipo.get("ao_expirar", {}), avisos)
			SistemaClube.marcar_ref(carreira, "evento:%s" % evento["id"])
	if (e["pendentes"] as Array).size() >= int(regras()["maximo_pendentes"]):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "eventos", carreira.dia])
	if rng.randf() >= chance_do_dia(carreira.organizacao.reputacao):
		return
	var evento: Dictionary = criar(carreira, rng)
	if not evento.is_empty():
		avisos.append({"sinal": "evento_novo", "args": [publico(carreira, evento)]})


## Sorteia um tipo possível hoje e monta o evento. tipo_forcado: para testes.
static func criar(carreira: Carreira, rng: RandomNumberGenerator, tipo_forcado: String = "") -> Dictionary:
	var r: Dictionary = regras()
	var reputacao: float = carreira.organizacao.reputacao
	var possiveis: Array[Dictionary] = []
	var total: float = 0.0
	for tipo: Dictionary in r["tipos"]:
		if not tipo_forcado.is_empty() and tipo["id"] != tipo_forcado:
			continue
		if tipo_forcado.is_empty() and reputacao < float(tipo.get("reputacao_minima", 0)):
			continue
		if tipo.has("alvo") and _candidatos(carreira, str(tipo["alvo"])).is_empty():
			continue
		possiveis.append(tipo)
		total += float(tipo.get("peso", 1))
	if possiveis.is_empty():
		return {}
	var alvo_sorteio: float = rng.randf() * total
	var escolhido: Dictionary = possiveis[-1]
	for tipo: Dictionary in possiveis:
		alvo_sorteio -= float(tipo.get("peso", 1))
		if alvo_sorteio < 0.0:
			escolhido = tipo
			break
	var e: Dictionary = estado(carreira)
	e["contador"] = int(e["contador"]) + 1
	var jogador: Jogador = null
	if escolhido.has("alvo"):
		var candidatos: Array[Jogador] = _candidatos(carreira, str(escolhido["alvo"]))
		jogador = candidatos[rng.randi() % candidatos.size()]
	var campos: Dictionary = Aparencia.pronomes(jogador.sexo() if jogador else "masculino")
	campos["apelido"] = jogador.apelido if jogador else ""
	campos["cidade"] = str(r["cidades"][rng.randi() % (r["cidades"] as Array).size()])
	campos["streamer"] = str(r["streamers"][rng.randi() % (r["streamers"] as Array).size()])
	var valor: int = 0
	var custo: int = 0
	var opcoes: Array[Dictionary] = []
	for opcao: Dictionary in escolhido["opcoes"]:
		var efeitos: Dictionary = (opcao["efeitos"] as Dictionary).duplicate()
		var dinheiro: int = int(efeitos.get("dinheiro", 0)) + roundi(float(efeitos.get("dinheiro_por_reputacao", 0)) * reputacao)
		efeitos.erase("dinheiro_por_reputacao")
		if dinheiro != 0:
			efeitos["dinheiro"] = dinheiro
		if dinheiro > 0:
			valor = maxi(valor, dinheiro)
		elif dinheiro < 0:
			custo = maxi(custo, -dinheiro)
		opcoes.append({"id": opcao["id"], "texto": str(opcao["texto"]), "efeitos": efeitos})
	campos["valor"] = _reais(valor)
	campos["custo"] = _reais(custo)
	for opcao: Dictionary in opcoes:
		opcao["texto"] = opcao["texto"].format(campos)
		opcao["resumo"] = resumo_efeitos(opcao["efeitos"], campos["apelido"])
	var evento: Dictionary = {"id": "ev%04d" % int(e["contador"]), "tipo": escolhido["id"], "dia": carreira.dia,
		"expira": carreira.dia + int(r["validade_dias"]) - 1, "titulo": str(escolhido["titulo"]).format(campos),
		"texto": str(escolhido["texto"]).format(campos), "alvo": jogador.id if jogador else "",
		"valores": {"valor": valor, "custo": custo}, "opcoes": opcoes,
		"ao_expirar": resumo_efeitos(escolhido.get("ao_expirar", {}), campos["apelido"])}
	(e["pendentes"] as Array).append(evento)
	SistemaClube.mensagem(carreira, "evento", {"titulo": evento["titulo"], "texto": evento["texto"]}, "evento:%s" % evento["id"],
		evento["alvo"], {"evento_id": evento["id"]})
	return evento


static func _candidatos(carreira: Carreira, alvo: String) -> Array[Jogador]:
	var time: Organizacao = carreira.organizacao
	var lista: Array[Jogador] = []
	for jogador: Jogador in time.elenco:
		if alvo == "qualquer" or time.eh_titular(jogador.id):
			lista.append(jogador)
	return lista


static func _reais(valor: int) -> String:
	return "R$ " + Negociacao._formatar(valor)


## Texto curto dos efeitos, para os botões: "+R$ 4.500 · +3% de fãs · −15 de energia no elenco".
static func resumo_efeitos(efeitos: Dictionary, apelido: String) -> String:
	var partes: Array[String] = []
	var sinal: Callable = func(v: float) -> String: return "+" if v > 0 else "−"
	if efeitos.has("dinheiro"):
		var d: int = int(efeitos["dinheiro"])
		partes.append("%s%s" % [sinal.call(d), _reais(absi(d))])
	if efeitos.has("fas"):
		partes.append("+%d%% de fãs" % roundi(float(efeitos["fas"]) * 100.0))
	if efeitos.has("torcida"):
		partes.append("%s%d de torcida" % [sinal.call(float(efeitos["torcida"])), absi(int(efeitos["torcida"]))])
	if efeitos.has("reputacao"):
		partes.append("%s%d de reputação" % [sinal.call(float(efeitos["reputacao"])), absi(int(efeitos["reputacao"]))])
	if efeitos.has("energia_elenco"):
		partes.append("%s%d de energia no elenco" % [sinal.call(float(efeitos["energia_elenco"])), absi(int(efeitos["energia_elenco"]))])
	if efeitos.has("energia_alvo"):
		partes.append("%s%d de energia para %s" % [sinal.call(float(efeitos["energia_alvo"])), absi(int(efeitos["energia_alvo"])), apelido])
	if efeitos.has("satisfacao_alvo"):
		partes.append("%s%d de satisfação para %s" % [sinal.call(float(efeitos["satisfacao_alvo"])), absi(int(efeitos["satisfacao_alvo"])), apelido])
	if efeitos.has("ego_alvo"):
		partes.append("%s%d de ego para %s" % [sinal.call(float(efeitos["ego_alvo"])), absi(int(efeitos["ego_alvo"])), apelido])
	return " · ".join(partes) if not partes.is_empty() else "Nada muda"


## Aplica a escolha. Devolve {"ok"} ou {"erro": motivo}.
static func responder(carreira: Carreira, id: String, opcao_id: String, avisos: Array[Dictionary]) -> Dictionary:
	var e: Dictionary = estado(carreira)
	for evento: Dictionary in e["pendentes"]:
		if evento["id"] != id:
			continue
		for opcao: Dictionary in evento["opcoes"]:
			if opcao["id"] == opcao_id:
				var dinheiro: int = int(opcao["efeitos"].get("dinheiro", 0))
				if dinheiro < 0 and -dinheiro > carreira.organizacao.dinheiro:
					return {"erro": "sem_dinheiro"}
				(e["pendentes"] as Array).erase(evento)
				_aplicar(carreira, evento, opcao["efeitos"], avisos, evento["titulo"])
				SistemaClube.marcar_ref(carreira, "evento:%s" % id)
				return {"ok": true, "resumo": opcao["resumo"]}
		return {"erro": "opcao_invalida"}
	return {"erro": "evento_inexistente"}


static func _aplicar(carreira: Carreira, evento: Dictionary, efeitos: Dictionary, avisos: Array[Dictionary], descricao: String = "") -> void:
	var time: Organizacao = carreira.organizacao
	if efeitos.has("dinheiro"):
		var d: int = int(efeitos["dinheiro"])
		time.dinheiro += d
		carreira.registrar_lancamento(descricao if not descricao.is_empty() else "Evento", d, "eventos")
		avisos.append({"sinal": "dinheiro_mudou", "args": [time.dinheiro]})
	if efeitos.has("fas"):
		var c: Dictionary = SistemaClube.estado(carreira)
		c["fas"] = float(c["fas"]) * (1.0 + float(efeitos["fas"]))
	if efeitos.has("torcida"):
		SistemaClube.mudar_torcida(carreira, float(efeitos["torcida"]))
	if efeitos.has("reputacao"):
		time.reputacao = clampf(time.reputacao + float(efeitos["reputacao"]), 0.0, 100.0)
	if efeitos.has("energia_elenco"):
		for jogador: Jogador in time.elenco:
			jogador.energia = clampf(jogador.energia + float(efeitos["energia_elenco"]), 0.0, 100.0)
	var alvo: Jogador = time.jogador_por_id(str(evento.get("alvo", "")))
	if alvo:
		if efeitos.has("energia_alvo"):
			alvo.energia = clampf(alvo.energia + float(efeitos["energia_alvo"]), 0.0, 100.0)
		if efeitos.has("satisfacao_alvo"):
			alvo.satisfacao = clampf(alvo.satisfacao + float(efeitos["satisfacao_alvo"]), 0.0, 100.0)
		if efeitos.has("ego_alvo"):
			alvo.ego = clampi(alvo.ego + int(efeitos["ego_alvo"]), 0, 100)


static func publico(_carreira: Carreira, evento: Dictionary) -> Dictionary:
	var copia: Dictionary = evento.duplicate(true)
	for opcao: Dictionary in copia["opcoes"]:
		opcao.erase("efeitos")
	return copia


static func pendentes_publicos(carreira: Carreira) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	for evento: Dictionary in estado(carreira)["pendentes"]:
		saida.append(publico(carreira, evento))
	return saida
