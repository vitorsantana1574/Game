class_name Estatisticas
extends RefCounted
## Notas, destaque da partida e estatísticas acumuladas na etapa (líderes da liga).
## Ver docs/GDD.md, seção 8.15, e o CONTRATO 2.8. Regras em data/config/clube.json ("notas", "lideres").

const POSICOES: Array[String] = ["topo", "selva", "meio", "atirador", "suporte"]


## Nota de 0 a 10 de cada jogador numa partida simulada: {jogador_id: nota com 1 casa}.
static func notas(partida: Dictionary) -> Dictionary:
	var regras: Dictionary = Dados.clube()["notas"]
	var lista: Array = partida.get("jogadores", [])
	var ouro_por_rota: Dictionary = {}
	for linha: Dictionary in lista:
		ouro_por_rota[[int(linha["time"]), str(linha["posicao"])]] = int(linha.get("ouro", 0))
	var saida: Dictionary = {}
	for linha: Dictionary in lista:
		var id: String = str(linha.get("jogador", ""))
		if id.is_empty():
			continue
		var posicao: String = str(linha["posicao"])
		var pesos: Dictionary = regras["pesos"].get(posicao, regras["pesos"]["meio"])
		var impacto: float = float(linha.get("abates", 0)) * float(pesos["abates"]) \
			+ float(linha.get("assistencias", 0)) * float(pesos["assistencias"]) \
			- float(linha.get("mortes", 0)) * float(pesos["mortes"])
		var nota: float = float(regras["base"]) + (impacto - float(pesos["esperado"])) * float(regras["escala_impacto"])
		var venceu: bool = int(linha["time"]) == int(partida.get("vencedor", -1))
		nota += float(regras["vitoria"]) if venceu else float(regras["derrota"])
		var rival: int = int(ouro_por_rota.get([1 - int(linha["time"]), posicao], int(linha.get("ouro", 0))))
		var bonus_ouro: float = float(int(linha.get("ouro", 0)) - rival) * float(regras["escala_ouro"])
		nota += clampf(bonus_ouro, -float(regras["ouro_limite"]), float(regras["ouro_limite"]))
		saida[id] = snappedf(clampf(nota, float(regras["minimo"]), float(regras["maximo"])), 0.1)
	return saida


## Destaque da partida: a maior nota do time vencedor. "" se não houver jogadores.
static func destaque(partida: Dictionary, notas_da_partida: Dictionary) -> String:
	var melhor: String = ""
	var melhor_nota: float = -1.0
	for linha: Dictionary in partida.get("jogadores", []):
		if int(linha["time"]) != int(partida.get("vencedor", -1)):
			continue
		var id: String = str(linha.get("jogador", ""))
		var nota: float = float(notas_da_partida.get(id, -1.0))
		if nota > melhor_nota:
			melhor_nota = nota
			melhor = id
	return melhor


## Linhas de estatística de cada jogador, com o id da organização: {jogador_id: {...}}.
## times: [id do time azul, id do time vermelho].
static func linhas(partida: Dictionary, times: Array, notas_da_partida: Dictionary) -> Dictionary:
	var saida: Dictionary = {}
	for linha: Dictionary in partida.get("jogadores", []):
		var id: String = str(linha.get("jogador", ""))
		if id.is_empty():
			continue
		saida[id] = {"time": str(times[int(linha["time"])]), "posicao": str(linha["posicao"]), "apelido": str(linha.get("apelido", "")),
			"campeao": str(linha.get("campeao", "")), "abates": int(linha.get("abates", 0)),
			"mortes": int(linha.get("mortes", 0)), "assistencias": int(linha.get("assistencias", 0)),
			"cs": int(linha.get("cs", 0)), "ouro": int(linha.get("ouro", 0)), "nota": float(notas_da_partida.get(id, 0.0))}
	return saida


## Soma no acumulado da etapa as linhas que vieram no resultado e tira as linhas do resultado (não vão para o save).
static func somar(liga: Liga, resultado: Dictionary) -> void:
	var dados: Dictionary = resultado.get("linhas", {})
	resultado.erase("linhas")
	var destaque_id: String = str(resultado.get("destaque", ""))
	for id: String in dados:
		var linha: Dictionary = dados[id]
		var acumulado: Dictionary = liga.estatisticas.get(id, {"time": linha["time"], "posicao": linha["posicao"], "apelido": linha.get("apelido", ""),
			"jogos": 0, "abates": 0, "mortes": 0, "assistencias": 0, "cs": 0, "soma_notas": 0.0, "destaques": 0, "campeoes": {}})
		acumulado["time"] = linha["time"]
		acumulado["posicao"] = linha["posicao"]
		acumulado["apelido"] = linha.get("apelido", acumulado.get("apelido", ""))
		acumulado["jogos"] = int(acumulado["jogos"]) + 1
		for chave: String in ["abates", "mortes", "assistencias", "cs"]:
			acumulado[chave] = int(acumulado[chave]) + int(linha[chave])
		acumulado["soma_notas"] = float(acumulado["soma_notas"]) + float(linha["nota"])
		if id == destaque_id:
			acumulado["destaques"] = int(acumulado["destaques"]) + 1
		var campeao: String = str(linha["campeao"])
		if not campeao.is_empty():
			var campeoes: Dictionary = acumulado["campeoes"]
			campeoes[campeao] = int(campeoes.get(campeao, 0)) + 1
		liga.estatisticas[id] = acumulado


## Resumo público do acumulado de um jogador na etapa ({} se ele não jogou).
static func resumo(liga: Liga, jogador_id: String) -> Dictionary:
	if not liga.estatisticas.has(jogador_id):
		return {}
	var a: Dictionary = liga.estatisticas[jogador_id]
	var jogos: int = maxi(1, int(a["jogos"]))
	return {"liga": liga.nivel, "ano": liga.ano, "etapa": liga.etapa, "jogos": int(a["jogos"]),
		"abates": int(a["abates"]), "mortes": int(a["mortes"]), "assistencias": int(a["assistencias"]),
		"kda": kda(a), "nota_media": snappedf(float(a["soma_notas"]) / jogos, 0.1), "destaques": int(a["destaques"]),
		"cs_medio": int(round(float(a["cs"]) / jogos))}


static func kda(acumulado: Dictionary) -> float:
	return snappedf(float(int(acumulado["abates"]) + int(acumulado["assistencias"])) / maxi(1, int(acumulado["mortes"])), 0.1)


## Líderes da etapa: {"abates", "kda", "destaques", "nota", "campeoes"}. Cada lista tem até N entradas:
## jogadores {"jogador_id", "time" (id), "valor"}; campeões {"campeao", "valor"} (vezes escolhido na etapa).
## KDA e nota só contam quem jogou pelo menos metade das rodadas já jogadas.
static func lideres(liga: Liga) -> Dictionary:
	var quantos: int = int(Dados.clube()["lideres"]["quantos"])
	var minimo: int = maxi(1, int(ceil(SistemaLiga.ultima_rodada_jogada(liga) / 2.0)))
	var listas: Dictionary = {"abates": [], "kda": [], "destaques": [], "nota": []}
	var campeoes: Dictionary = {}
	for id: String in liga.estatisticas:
		var a: Dictionary = liga.estatisticas[id]
		var base: Dictionary = {"jogador_id": id, "apelido": str(a.get("apelido", "")), "time": a["time"]}
		listas["abates"].append(_com(base, int(a["abates"])))
		listas["destaques"].append(_com(base, int(a["destaques"])))
		if int(a["jogos"]) >= minimo:
			listas["kda"].append(_com(base, kda(a)))
			listas["nota"].append(_com(base, snappedf(float(a["soma_notas"]) / int(a["jogos"]), 0.1)))
		for campeao: String in a["campeoes"]:
			campeoes[campeao] = int(campeoes.get(campeao, 0)) + int(a["campeoes"][campeao])
	var saida: Dictionary = {}
	for chave: String in listas:
		var lista: Array = listas[chave].filter(func(x: Dictionary) -> bool: return float(x["valor"]) > 0.0)
		lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
			return float(x["valor"]) > float(y["valor"]) or float(x["valor"]) == float(y["valor"]) and String(x["jogador_id"]) < String(y["jogador_id"]))
		saida[chave] = lista.slice(0, quantos)
	var lista_campeoes: Array = []
	for campeao: String in campeoes:
		lista_campeoes.append({"campeao": campeao, "valor": campeoes[campeao]})
	lista_campeoes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return int(x["valor"]) > int(y["valor"]) or int(x["valor"]) == int(y["valor"]) and String(x["campeao"]) < String(y["campeao"]))
	saida["campeoes"] = lista_campeoes.slice(0, quantos)
	return saida


static func _com(base: Dictionary, valor: Variant) -> Dictionary:
	var d: Dictionary = base.duplicate()
	d["valor"] = valor
	return d
