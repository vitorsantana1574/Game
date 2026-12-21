class_name PartidaOficial
extends RefCounted
## Jogos oficiais entre dois times: monta os times para o draft, joga (draft da IA + simulação) quando
## nenhum dos dois é controlado pelo jogador, e aplica o efeito no elenco (energia, histórico de campeões,
## experiência). O jogo do próprio jogador passa por Jogo.iniciar_draft / simular_partida_do_draft.


## Time no formato do Draft. olheiro e qualidade vêm do técnico (sem técnico: qualidade mínima e olheiro 0).
## dia: para levar em conta férias e cansaço do técnico (-1: o técnico como está).
static func time_para_draft(time: Organizacao, controlado: bool, dia: int = -1) -> Dictionary:
	var jogadores: Dictionary = {}
	for posicao: String in Draft.POSICOES:
		jogadores[posicao] = time.jogador_por_id(str(time.titulares.get(posicao, "")))
	var tecnico: Tecnico = time.tecnico if dia < 0 else SistemaTecnicos.efetivo(time, dia)
	var qualidade: float = float(Dados.draft()["ia"]["qualidade_sem_tecnico"])
	if tecnico != null:
		qualidade = clampf((float(tecnico.atributos.get("macro", 50)) + float(tecnico.atributos.get("conhecimento", 50))) / 200.0, 0.0, 1.0)
	return {"id": time.id, "nome": time.nome, "jogadores": jogadores, "qualidade": qualidade, "controlado": controlado,
		"olheiro": int(tecnico.atributos.get("olheiro", 0)) if tecnico != null else 0,
		"macro_tecnico": int(tecnico.atributos.get("macro", 50)) if tecnico != null else -1}


## O time tem os 5 titulares para entrar em campo?
static func pode_jogar(time: Organizacao) -> bool:
	for posicao: String in Draft.POSICOES:
		if time.jogador_por_id(str(time.titulares.get(posicao, ""))) == null:
			return false
	return true


## Joga um jogo oficial entre dois times sem o jogador (ou com o jogador no automático, quando ele pula o dia).
## azul: id do time que fica do lado azul (escolhe primeiro). indisponiveis: {id do time: [campeões]} (fearless).
## Devolve o resultado no formato da Liga: {"vencedor", "azul", "abates", "duracao", "campeoes"}.
static func jogar(carreira: Carreira, time_a: Organizacao, time_b: Organizacao, azul: String, indisponiveis: Dictionary,
		semente: int, playoff: bool, mundial: bool = false) -> Dictionary:
	var lado_azul: Organizacao = time_a if time_a.id == azul else time_b
	var lado_vermelho: Organizacao = time_b if lado_azul == time_a else time_a
	if not lado_azul.eh_jogador():
		GestaoRivais.escolher_titulares(lado_azul)
	if not lado_vermelho.eh_jogador():
		GestaoRivais.escolher_titulares(lado_vermelho)
	var pode_azul: bool = pode_jogar(lado_azul)
	var pode_vermelho: bool = pode_jogar(lado_vermelho)
	if not pode_azul or not pode_vermelho:
		return wo(lado_azul.id, lado_vermelho.id, lado_vermelho.id if not pode_azul and pode_vermelho else lado_azul.id)
	var azul_draft: Dictionary = time_para_draft(lado_azul, false, carreira.dia)
	var vermelho_draft: Dictionary = time_para_draft(lado_vermelho, false, carreira.dia)
	var bloqueios: Dictionary = {"azul": indisponiveis.get(lado_azul.id, []), "vermelho": indisponiveis.get(lado_vermelho.id, [])}
	var draft: Draft = Draft.criar(azul_draft, vermelho_draft, carreira.forcas_patch, semente, bloqueios)
	draft.dia = carreira.dia
	draft.avancar_ia()
	var partida: Dictionary = SimuladorPartida.simular({"times": times_para_simulacao(draft), "forcas_patch": carreira.forcas_patch,
		"semente": semente, "resumida": true, "decisiva": playoff})
	var resultado: Dictionary = resultado_de(partida, draft)
	aplicar_ao_elenco(draft.times["azul"]["jogadores"], draft.posicoes["azul"], playoff, carreira.dia, mundial)
	aplicar_ao_elenco(draft.times["vermelho"]["jogadores"], draft.posicoes["vermelho"], playoff, carreira.dia, mundial)
	return resultado


static func times_para_simulacao(draft: Draft) -> Array[Dictionary]:
	var times: Array[Dictionary] = []
	for lado: String in Draft.LADOS:
		var time: Dictionary = draft.times[lado]
		var jogadores: Array[Dictionary] = []
		for posicao: String in Draft.POSICOES:
			jogadores.append({"posicao": posicao, "jogador": time["jogadores"][posicao], "campeao": draft.posicoes[lado][posicao]})
		times.append({"nome": time["nome"], "macro_tecnico": int(time.get("macro_tecnico", -1)), "jogadores": jogadores})
	return times


## Resultado resumido de uma partida simulada a partir do draft que a gerou.
static func resultado_de(partida: Dictionary, draft: Draft) -> Dictionary:
	var azul: String = str(draft.times["azul"]["id"])
	var vermelho: String = str(draft.times["vermelho"]["id"])
	var campeoes: Dictionary = {azul: [], vermelho: []}
	for posicao: String in Draft.POSICOES:
		campeoes[azul].append(str(draft.posicoes["azul"][posicao]))
		campeoes[vermelho].append(str(draft.posicoes["vermelho"][posicao]))
	var notas: Dictionary = Estatisticas.notas(partida)
	# "linhas" é só de passagem: Estatisticas.somar soma no acumulado da etapa e tira do resultado.
	return {"vencedor": azul if int(partida["vencedor"]) == 0 else vermelho, "azul": azul,
		"abates": {azul: int(partida["placar"]["abates"][0]), vermelho: int(partida["placar"]["abates"][1])},
		"duracao": int(partida["duracao"]), "campeoes": campeoes, "notas": notas,
		"bans": {azul: draft.bans["azul"].duplicate(), vermelho: draft.bans["vermelho"].duplicate()},
		"destaque": Estatisticas.destaque(partida, notas), "linhas": Estatisticas.linhas(partida, [azul, vermelho], notas)}


## W.O.: o time sem 5 jogadores perde. Duração de 30 minutos para não mexer no desempate por tempo.
static func wo(azul: String, vermelho: String, vencedor: String) -> Dictionary:
	return {"vencedor": vencedor, "azul": azul, "abates": {azul: 0, vermelho: 0}, "duracao": 1800, "campeoes": {azul: [], vermelho: []}, "wo": true}


## Experiência por jogo oficial (GDD 8.14): liga +1, playoffs +2, Mundial +2 (decidido em 21/12).
static func ganho_de_experiencia(playoff: bool, mundial: bool = false) -> int:
	var regra: Dictionary = Dados.liga()["experiencia"]
	if mundial:
		return int(regra["partida_mundial"])
	return int(regra["partida_playoff"] if playoff else regra["partida_liga"])


## Depois de um jogo oficial: energia (o dobro de um treino), histórico de campeões e experiência.
static func aplicar_ao_elenco(jogadores: Dictionary, campeoes: Dictionary, playoff: bool, dia: int = -1, mundial: bool = false) -> void:
	var ganho: int = ganho_de_experiencia(playoff, mundial)
	for posicao: String in jogadores:
		var jogador: Jogador = jogadores[posicao]
		if jogador == null:
			continue
		SistemaEnergia.gastar_partida(jogador, true)
		var id: String = str(campeoes.get(posicao, ""))
		if not id.is_empty():
			jogador.partidas_por_campeao[id] = int(jogador.partidas_por_campeao.get(id, 0)) + 1
		jogador.experiencia += ganho
		if dia >= 0:
			SistemaTreino.jogo_oficial(jogador, id, dia)
