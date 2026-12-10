class_name SistemaLiga
extends RefCounted
## Regras de uma etapa de liga: calendário de jogos, tabela, desempates, playoffs e colocação final.
## GDD 8.10: 8 times, turno e returno (14 rodadas, MD1), vitória vale 5 pontos; os 4 primeiros vão aos
## playoffs com confrontos sorteados, semifinal e final em MD5 com draft fearless.
## Não sabe nada de dinheiro nem de elencos: isso fica com GestaoLiga.

const PONTOS_VITORIA: int = 5
const VITORIAS_SERIE: int = 3


## Dia da carreira (que nunca reinicia) a partir do ano e do dia dentro do ano.
static func dia_absoluto(ano: int, dia_do_ano: int) -> int:
	return (ano - 1) * int(Calendario.dados()["dias_por_ano"]) + dia_do_ano


## Monta a etapa: 14 rodadas (método do círculo; o returno repete o turno) e os dias dos playoffs.
static func criar_etapa(nivel: String, times: Array[String], ano: int, etapa: int, semente: int) -> Liga:
	var liga: Liga = Liga.new()
	liga.nivel = nivel
	liga.ano = ano
	liga.etapa = etapa
	liga.times = times.duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([semente, nivel, ano, etapa, "tabela"])
	var ordem: Array[String] = times.duplicate()
	for i: int in range(ordem.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var temp: String = ordem[i]
		ordem[i] = ordem[j]
		ordem[j] = temp
	var dias: Array[int] = Calendario.dias_de_jogo_da_etapa(etapa)
	var n: int = ordem.size()
	var turno: Array = []
	var roda: Array[String] = ordem.duplicate()
	for rodada: int in range(n - 1):
		var pares: Array = []
		for i: int in range(n / 2):
			pares.append([roda[i], roda[n - 1 - i]])
		turno.append(pares)
		# O primeiro fica parado; os outros giram uma casa.
		var ultimo: String = roda.pop_back()
		roda.insert(1, ultimo)
	for volta: int in range(2):
		for indice: int in range(turno.size()):
			var rodada: int = volta * turno.size() + indice
			for par: Array in turno[indice]:
				liga.jogos.append({"rodada": rodada + 1, "dia": dia_absoluto(ano, dias[rodada]), "a": par[volta],
					"b": par[1 - volta], "resultado": {}})
	return liga


## Dias (da carreira) da semifinal e da final desta etapa.
static func dia_semifinal(liga: Liga) -> int:
	return dia_absoluto(liga.ano, Calendario.dias_de_jogo_da_etapa(liga.etapa)[-2])


static func dia_final(liga: Liga) -> int:
	return dia_absoluto(liga.ano, Calendario.dias_de_jogo_da_etapa(liga.etapa)[-1])


static func dia_ultimo_jogo(liga: Liga) -> int:
	return dia_final(liga)


## Tabela da fase de pontos, já ordenada pelos critérios do GDD:
## pontos; confronto direto entre os empatados; saldo de abates; tempo médio das vitórias (menor é melhor).
## anterior: {id: colocação na etapa anterior}, só para desempatar no começo (quando tudo está zerado).
## Cada linha: {"id", "posicao", "jogos", "vitorias", "derrotas", "pontos", "abates", "abates_sofridos",
## "saldo", "tempo_medio_vitorias"}.
static func tabela(liga: Liga, anterior: Dictionary = {}) -> Array[Dictionary]:
	if not liga.tabela_final.is_empty():
		return liga.tabela_final.duplicate(true)
	var linhas: Dictionary = {}
	for id: String in liga.times:
		linhas[id] = {"id": id, "jogos": 0, "vitorias": 0, "derrotas": 0, "pontos": 0, "abates": 0,
			"abates_sofridos": 0, "saldo": 0, "tempo_vitorias": 0, "tempo_medio_vitorias": 0.0}
	for jogo: Dictionary in liga.jogos:
		var r: Dictionary = jogo["resultado"]
		if r.is_empty():
			continue
		for id: String in [jogo["a"], jogo["b"]]:
			var outro: String = jogo["b"] if id == jogo["a"] else jogo["a"]
			var linha: Dictionary = linhas[id]
			linha["jogos"] += 1
			linha["abates"] += int(r["abates"].get(id, 0))
			linha["abates_sofridos"] += int(r["abates"].get(outro, 0))
			if r["vencedor"] == id:
				linha["vitorias"] += 1
				linha["pontos"] += PONTOS_VITORIA
				linha["tempo_vitorias"] += int(r["duracao"])
			else:
				linha["derrotas"] += 1
	var lista: Array[Dictionary] = []
	for id: String in liga.times:
		var linha: Dictionary = linhas[id]
		linha["saldo"] = linha["abates"] - linha["abates_sofridos"]
		linha["tempo_medio_vitorias"] = float(linha["tempo_vitorias"]) / linha["vitorias"] if linha["vitorias"] > 0 else 0.0
		linha.erase("tempo_vitorias")
		lista.append(linha)
	lista = _ordenar(liga, lista, anterior)
	for i: int in range(lista.size()):
		lista[i]["posicao"] = i + 1
	return lista


static func _ordenar(liga: Liga, lista: Array[Dictionary], anterior: Dictionary) -> Array[Dictionary]:
	lista.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["pontos"] > y["pontos"])
	var saida: Array[Dictionary] = []
	var i: int = 0
	while i < lista.size():
		var grupo: Array[Dictionary] = [lista[i]]
		var j: int = i + 1
		while j < lista.size() and lista[j]["pontos"] == lista[i]["pontos"]:
			grupo.append(lista[j])
			j += 1
		if grupo.size() > 1:
			var ids: Array[String] = []
			for linha: Dictionary in grupo:
				ids.append(linha["id"])
			var diretos: Dictionary = _pontos_entre(liga, ids)
			grupo.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
				if diretos[x["id"]] != diretos[y["id"]]:
					return diretos[x["id"]] > diretos[y["id"]]
				if x["saldo"] != y["saldo"]:
					return x["saldo"] > y["saldo"]
				var tx: float = x["tempo_medio_vitorias"] if x["vitorias"] > 0 else INF
				var ty: float = y["tempo_medio_vitorias"] if y["vitorias"] > 0 else INF
				if tx != ty:
					return tx < ty
				var ax: int = int(anterior.get(x["id"], 99))
				var ay: int = int(anterior.get(y["id"], 99))
				if ax != ay:
					return ax < ay
				return String(x["id"]) < String(y["id"]))
		saida.append_array(grupo)
		i = j
	return saida


## Última rodada da fase de pontos com algum resultado (0 se nenhuma foi jogada).
static func ultima_rodada_jogada(liga: Liga) -> int:
	var ultima: int = 0
	for jogo: Dictionary in liga.jogos:
		if not (jogo["resultado"] as Dictionary).is_empty():
			ultima = maxi(ultima, int(jogo["rodada"]))
	return ultima


## Tabela como estava antes da rodada indicada (só conta os jogos das rodadas anteriores).
static func tabela_antes_da_rodada(liga: Liga, rodada: int, anterior: Dictionary = {}) -> Array[Dictionary]:
	var copia: Liga = Liga.new()
	copia.nivel = liga.nivel
	copia.times = liga.times.duplicate()
	for jogo: Dictionary in liga.jogos:
		if int(jogo["rodada"]) < rodada:
			copia.jogos.append(jogo)
	return tabela(copia, anterior)


## Posição de cada time antes da última rodada jogada: {id: posição}. Com uma rodada ou menos jogada,
## devolve a posição atual (não há "antes" que faça sentido).
static func posicoes_anteriores(liga: Liga, atual: Array[Dictionary], anterior: Dictionary = {}) -> Dictionary:
	var saida: Dictionary = {}
	var ultima: int = ultima_rodada_jogada(liga)
	var base: Array[Dictionary] = atual if ultima <= 1 else tabela_antes_da_rodada(liga, ultima, anterior)
	for linha: Dictionary in base:
		saida[linha["id"]] = int(linha["posicao"])
	return saida


## Forma recente de cada time na fase de pontos: {id: ["V", "D", ...]}, do jogo mais antigo ao mais recente, no máximo n.
static func forma(liga: Liga, n: int = 5) -> Dictionary:
	var jogados: Array[Dictionary] = liga.jogos.filter(func(j: Dictionary) -> bool: return not (j["resultado"] as Dictionary).is_empty())
	jogados.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["rodada"]) < int(y["rodada"]))
	var saida: Dictionary = {}
	for id: String in liga.times:
		saida[id] = []
	for jogo: Dictionary in jogados:
		for id: String in [jogo["a"], jogo["b"]]:
			(saida[id] as Array).append("V" if jogo["resultado"]["vencedor"] == id else "D")
	for id: String in saida:
		var lista: Array = saida[id]
		saida[id] = lista.slice(maxi(0, lista.size() - n))
	return saida


## Jogo de maior peso da rodada: entre os jogos ainda não jogados dela, o de menor soma de posições na tabela;
## empate na soma, o de mais pontos somados; depois, a ordem do calendário. {} se não houver.
static func jogo_da_rodada(liga: Liga, rodada: int, tabela_atual: Array[Dictionary]) -> Dictionary:
	var posicao: Dictionary = {}
	var pontos: Dictionary = {}
	for linha: Dictionary in tabela_atual:
		posicao[linha["id"]] = int(linha["posicao"])
		pontos[linha["id"]] = int(linha["pontos"])
	var melhor: Dictionary = {}
	var melhor_chave: Array = []
	for jogo: Dictionary in liga.jogos:
		if int(jogo["rodada"]) != rodada or not (jogo["resultado"] as Dictionary).is_empty():
			continue
		var chave: Array = [int(posicao.get(jogo["a"], 99)) + int(posicao.get(jogo["b"], 99)),
			-(int(pontos.get(jogo["a"], 0)) + int(pontos.get(jogo["b"], 0)))]
		if melhor.is_empty() or chave[0] < melhor_chave[0] or chave[0] == melhor_chave[0] and chave[1] < melhor_chave[1]:
			melhor = jogo
			melhor_chave = chave
	return melhor


## Pontos de cada time só nos jogos entre os times do grupo (confronto direto).
static func _pontos_entre(liga: Liga, ids: Array[String]) -> Dictionary:
	var pontos: Dictionary = {}
	for id: String in ids:
		pontos[id] = 0
	for jogo: Dictionary in liga.jogos:
		var r: Dictionary = jogo["resultado"]
		if r.is_empty() or not ids.has(jogo["a"]) or not ids.has(jogo["b"]):
			continue
		pontos[r["vencedor"]] += PONTOS_VITORIA
	return pontos


## Jogos da fase de pontos marcados para um dia (com ou sem resultado).
static func jogos_do_dia(liga: Liga, dia: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for jogo: Dictionary in liga.jogos:
		if int(jogo["dia"]) == dia:
			lista.append(jogo)
	return lista


## Séries de playoff marcadas para um dia.
static func series_do_dia(liga: Liga, dia: int) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for serie: Dictionary in liga.series:
		if int(serie["dia"]) == dia:
			lista.append(serie)
	return lista


static func fase_de_pontos_completa(liga: Liga) -> bool:
	for jogo: Dictionary in liga.jogos:
		if (jogo["resultado"] as Dictionary).is_empty():
			return false
	return true


## Quem escolhe o lado num jogo da fase de pontos: o mais bem colocado na tabela atual.
static func melhor_colocado(liga: Liga, a: String, b: String, anterior: Dictionary = {}) -> String:
	for linha: Dictionary in tabela(liga, anterior):
		if linha["id"] == a or linha["id"] == b:
			return linha["id"]
	return a


## Fecha a fase de pontos e sorteia as semifinais entre os 4 primeiros (sorteio totalmente aleatório).
static func iniciar_playoffs(liga: Liga, semente: int, anterior: Dictionary = {}) -> void:
	if liga.fase != "pontos":
		return
	liga.tabela_final = tabela(liga, anterior)
	var classificados: Array[String] = []
	for i: int in range(4):
		classificados.append(liga.tabela_final[i]["id"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([semente, liga.nivel, liga.ano, liga.etapa, "sorteio"])
	for i: int in range(classificados.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var temp: String = classificados[i]
		classificados[i] = classificados[j]
		classificados[j] = temp
	var dia: int = dia_semifinal(liga)
	for par: int in range(2):
		liga.series.append(_nova_serie(liga, "semifinal", dia, classificados[par * 2], classificados[par * 2 + 1]))
	liga.fase = "playoffs"


static func _nova_serie(liga: Liga, fase: String, dia: int, a: String, b: String) -> Dictionary:
	var melhor: String = a if posicao_na_fase_de_pontos(liga, a) < posicao_na_fase_de_pontos(liga, b) else b
	return {"fase": fase, "dia": dia, "a": a, "b": b, "melhor": melhor, "jogos": [], "vitorias": {a: 0, b: 0}, "vencedor": "",
		"vitorias_necessarias": VITORIAS_SERIE, "info": {}}


static func posicao_na_fase_de_pontos(liga: Liga, id: String) -> int:
	for linha: Dictionary in liga.tabela_final:
		if linha["id"] == id:
			return int(linha["posicao"])
	return 99


## Quem escolhe o lado no próximo jogo da série: o mais bem colocado no jogo 1; depois, alterna.
static func escolhe_lado_na_serie(serie: Dictionary) -> String:
	var jogo: int = (serie["jogos"] as Array).size()
	var outro: String = serie["b"] if serie["melhor"] == serie["a"] else serie["a"]
	return serie["melhor"] if jogo % 2 == 0 else outro


## Quantos jogos anteriores da série o fearless bloqueia. Com o catálogo pequeno (30 campeões), o completo
## não fecha numa MD5 (no jogo 5 sobrariam 10 campeões antes dos banimentos): valem só os últimos jogos.
## A partir de "fearless_completo_a_partir_de" campeões, bloqueia a série inteira.
static func jogos_bloqueados_no_fearless() -> int:
	var regra: Dictionary = Dados.draft()
	if Draft.ids_campeoes().size() >= int(regra["fearless_completo_a_partir_de"]):
		return 99
	return int(regra["fearless_jogos_anteriores"])


## Campeões que um time não pode usar no próximo jogo da série (fearless).
static func usados_na_serie(serie: Dictionary, id: String) -> Array[String]:
	var lista: Array[String] = []
	var janela: int = jogos_bloqueados_no_fearless()
	var jogos: Array = serie["jogos"]
	for indice: int in range(maxi(0, jogos.size() - janela), jogos.size()):
		var resultado: Dictionary = jogos[indice]
		for campeao: String in resultado.get("campeoes", {}).get(id, []):
			if not lista.has(campeao):
				lista.append(campeao)
	return lista


## Registra um jogo de série. Devolve true se a série acabou.
static func registrar_jogo_serie(serie: Dictionary, resultado: Dictionary) -> bool:
	if not String(serie["vencedor"]).is_empty():
		return true
	serie["jogos"].append(resultado)
	serie["vitorias"][resultado["vencedor"]] = int(serie["vitorias"][resultado["vencedor"]]) + 1
	if int(serie["vitorias"][resultado["vencedor"]]) >= int(serie.get("vitorias_necessarias", VITORIAS_SERIE)):
		serie["vencedor"] = resultado["vencedor"]
		return true
	return false


static func perdedor_da_serie(serie: Dictionary) -> String:
	if String(serie["vencedor"]).is_empty():
		return ""
	return serie["b"] if serie["vencedor"] == serie["a"] else serie["a"]


## Depois das semifinais, monta a final. Depois da final, fecha a etapa com a colocação de 1º a 8º:
## campeão, vice, os semifinalistas pela fase de pontos e os outros pela fase de pontos.
static func avancar_playoffs(liga: Liga) -> void:
	if liga.fase != "playoffs":
		return
	var semis: Array[Dictionary] = []
	var final: Dictionary = {}
	for serie: Dictionary in liga.series:
		if serie["fase"] == "semifinal":
			semis.append(serie)
		else:
			final = serie
	for serie: Dictionary in semis:
		if String(serie["vencedor"]).is_empty():
			return
	if final.is_empty():
		liga.series.append(_nova_serie(liga, "final", dia_final(liga), semis[0]["vencedor"], semis[1]["vencedor"]))
		return
	if String(final["vencedor"]).is_empty():
		return
	var ordem: Array[String] = [final["vencedor"], perdedor_da_serie(final)]
	var semifinalistas: Array[String] = [perdedor_da_serie(semis[0]), perdedor_da_serie(semis[1])]
	semifinalistas.sort_custom(func(x: String, y: String) -> bool:
		return posicao_na_fase_de_pontos(liga, x) < posicao_na_fase_de_pontos(liga, y))
	ordem.append_array(semifinalistas)
	for linha: Dictionary in liga.tabela_final:
		if not ordem.has(linha["id"]):
			ordem.append(linha["id"])
	liga.classificacao_final = ordem
	liga.fase = "encerrada"


## Os que caem da nacional: os últimos da fase de pontos.
static func ultimos_da_fase_de_pontos(liga: Liga, quantos: int) -> Array[String]:
	var lista: Array[String] = []
	var tabela_final: Array[Dictionary] = liga.tabela_final if not liga.tabela_final.is_empty() else tabela(liga)
	for i: int in range(tabela_final.size() - quantos, tabela_final.size()):
		lista.append(tabela_final[i]["id"])
	return lista
