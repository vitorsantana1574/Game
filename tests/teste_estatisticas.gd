extends RefCounted
## Testes das notas, do destaque da partida e das estatísticas da etapa (líderes da liga). 08/12.

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal"})


## Partida inventada: time 0 vence. "linhas" na ordem topo, selva, meio, atirador, suporte de cada time.
func _partida(linhas_azul: Array, linhas_vermelho: Array, vencedor: int = 0) -> Dictionary:
	var jogadores: Array = []
	for t: int in range(2):
		var fonte: Array = linhas_azul if t == 0 else linhas_vermelho
		for i: int in range(5):
			var l: Array = fonte[i]
			jogadores.append({"jogador": "t%d_%d" % [t, i], "apelido": "J%d%d" % [t, i], "time": t,
				"posicao": Estatisticas.POSICOES[i], "campeao": "c%d%d" % [t, i],
				"abates": l[0], "mortes": l[1], "assistencias": l[2], "cs": 150, "ouro": l[3]})
	return {"vencedor": vencedor, "jogadores": jogadores}


func _media() -> Array:
	return [[3, 3, 4, 10000], [3, 3, 5, 10000], [3, 3, 4, 10000], [4, 3, 4, 10000], [1, 3, 8, 8000]]


func teste_nota_premia_quem_joga_bem() -> void:
	var azul: Array = _media()
	azul[2] = [9, 1, 6, 13500]   # meio do azul jogou muito
	var vermelho: Array = _media()
	vermelho[2] = [1, 8, 2, 7500]
	var notas: Dictionary = Estatisticas.notas(_partida(azul, vermelho))
	executor.igual(notas.size(), 10, "uma nota para cada jogador")
	executor.verificar(notas["t0_2"] > notas["t0_0"], "o meio que jogou muito tem nota maior que o colega médio")
	executor.verificar(notas["t0_2"] >= 8.0, "nota alta para uma partida dominante")
	executor.verificar(notas["t1_2"] <= 4.5, "nota baixa para uma partida ruim")
	executor.verificar(notas["t0_0"] > notas["t1_0"], "com o mesmo jogo, quem venceu tem nota maior")
	for id: String in notas:
		executor.verificar(notas[id] >= 2.0 and notas[id] <= 10.0, "nota entre os limites (%s)" % id)
	var extrema: Array = _media()
	extrema[0] = [30, 0, 30, 40000]
	var notas_extremas: Dictionary = Estatisticas.notas(_partida(extrema, _media()))
	executor.igual(notas_extremas["t0_0"], 10.0, "a nota não passa de 10")


func teste_suporte_vale_pelas_assistencias() -> void:
	var azul: Array = _media()
	azul[4] = [0, 2, 16, 8000]
	var notas: Dictionary = Estatisticas.notas(_partida(azul, _media()))
	executor.verificar(notas["t0_4"] >= 7.0, "suporte com muitas assistências e sem abates ainda tem nota boa")


func teste_destaque_e_do_time_vencedor() -> void:
	var azul: Array = _media()
	azul[1] = [8, 1, 7, 12000]
	var vermelho: Array = _media()
	vermelho[3] = [12, 1, 3, 15000]   # o melhor da partida perdeu
	var partida: Dictionary = _partida(azul, vermelho)
	var notas: Dictionary = Estatisticas.notas(partida)
	executor.igual(Estatisticas.destaque(partida, notas), "t0_1", "o destaque é o melhor do time que venceu")


func teste_acumulado_e_lideres_da_etapa() -> void:
	var liga: Liga = SistemaLiga.criar_etapa("regional", ["a", "b", "c", "d", "e", "f", "g", "h"], 1, 1, 42)
	var azul: Array = _media()
	azul[0] = [7, 1, 3, 12000]
	var partida: Dictionary = _partida(azul, _media())
	var notas: Dictionary = Estatisticas.notas(partida)
	var resultado: Dictionary = {"vencedor": "a", "notas": notas, "destaque": Estatisticas.destaque(partida, notas),
		"linhas": Estatisticas.linhas(partida, ["a", "b"], notas)}
	Estatisticas.somar(liga, resultado)
	executor.verificar(not resultado.has("linhas"), "as linhas saem do resultado depois de somadas")
	executor.verificar(resultado.has("notas") and resultado.has("destaque"), "notas e destaque ficam no resultado")
	Estatisticas.somar(liga, {"linhas": Estatisticas.linhas(partida, ["a", "b"], notas), "destaque": "t0_0"})
	var acumulado: Dictionary = liga.estatisticas["t0_0"]
	executor.igual(acumulado["jogos"], 2, "dois jogos somados")
	executor.igual(acumulado["abates"], 14, "abates somados")
	executor.igual(acumulado["time"], "a", "guarda o id do time")
	executor.igual(int(acumulado["campeoes"]["c00"]), 2, "conta os campeões escolhidos")
	var resumo: Dictionary = Estatisticas.resumo(liga, "t0_0")
	executor.igual(resumo["kda"], 10.0, "KDA = (abates + assistências) / mortes")
	executor.verificar(Estatisticas.resumo(liga, "ninguem").is_empty(), "quem não jogou não tem resumo")
	var lideres: Dictionary = Estatisticas.lideres(liga)
	executor.igual(lideres["abates"][0]["jogador_id"], "t0_0", "líder de abates")
	executor.igual(lideres["destaques"][0]["jogador_id"], "t0_0", "líder de destaques")
	executor.verificar(lideres["abates"].size() <= int(Dados.clube()["lideres"]["quantos"]), "lista curta")
	executor.verificar(lideres["campeoes"][0]["valor"] == 2, "campeão mais escolhido")
	# Save: o acumulado e as notas do resultado voltam iguais.
	liga.jogos[0]["resultado"] = {"vencedor": "a", "azul": "a", "abates": {"a": 10, "b": 5}, "duracao": 1800,
		"campeoes": {}, "notas": notas, "destaque": "t0_0"}
	var volta: Liga = Liga.de_dicionario(JSON.parse_string(JSON.stringify(liga.para_dicionario())))
	executor.igual(volta.estatisticas["t0_0"]["abates"], 14, "acumulado sobrevive ao save")
	executor.igual(volta.estatisticas["t0_0"]["apelido"], "J00", "apelido guardado")
	executor.igual(volta.jogos[0]["resultado"]["destaque"], "t0_0", "destaque do jogo sobrevive ao save")
	executor.igual(volta.jogos[0]["resultado"]["notas"]["t0_0"], notas["t0_0"], "nota do jogo sobrevive ao save")


func teste_wo_sobrevive_ao_save() -> void:
	var liga: Liga = SistemaLiga.criar_etapa("regional", ["a", "b", "c", "d", "e", "f", "g", "h"], 1, 1, 42)
	liga.jogos[0]["resultado"] = PartidaOficial.wo("a", "b", "a")
	var volta: Liga = Liga.de_dicionario(JSON.parse_string(JSON.stringify(liga.para_dicionario())))
	executor.verificar(bool(volta.jogos[0]["resultado"].get("wo", false)), "W.O. continua marcado depois de carregar")


func teste_rodada_real_preenche_lideres_e_fichas() -> void:
	var c: Carreira = Jogo.carreira
	var liga: Liga = c.ligas["nacional"]
	var dia_primeira: int = int(liga.jogos[0]["dia"])
	Jogo.avancar_dia(dia_primeira - c.dia)
	executor.verificar(SistemaLiga.ultima_rodada_jogada(liga) >= 1, "a primeira rodada da Nacional foi jogada")
	var jogado: Dictionary = liga.jogos.filter(func(j: Dictionary) -> bool: return not (j["resultado"] as Dictionary).is_empty())[0]
	executor.verificar((jogado["resultado"] as Dictionary).has("notas") and not (jogado["resultado"] as Dictionary).has("linhas"), "o jogo guarda notas, sem as linhas")
	executor.verificar(not liga.estatisticas.is_empty(), "o acumulado da etapa começou")
	var estado: Dictionary = Jogo.estado_liga("nacional")
	var lideres: Dictionary = estado["lideres"]
	executor.verificar(not lideres["abates"].is_empty(), "há líder de abates")
	executor.verificar(lideres["abates"][0].has("apelido") and (lideres["abates"][0]["time"] as Dictionary).has("nome"), "líder com apelido e time")
	executor.verificar(not lideres["campeoes"].is_empty() and lideres["campeoes"][0].has("nome"), "campeão mais escolhido com nome")
	var id_lider: String = lideres["abates"][0]["jogador_id"]
	var time_lider: String = lideres["abates"][0]["time"]["id"]
	var ficha: Dictionary = {}
	for f: Dictionary in Jogo.detalhe_time(time_lider)["elenco"]:
		if f["id"] == id_lider:
			ficha = f
	executor.verificar(not ficha.is_empty() and int(ficha["estatisticas_etapa"].get("jogos", 0)) >= 1, "a ficha do líder mostra as estatísticas da etapa")
