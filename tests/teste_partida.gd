extends RefCounted
## Testes do simulador de partidas, da narração e da partida depois do draft.

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object
var _sinais: int = 0


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "facil"})


## Dois times gerados com a qualidade pedida; cada jogador joga o campeão principal da posição que mais domina.
func _entrada(qualidade_azul: float, qualidade_vermelho: float, semente: int) -> Dictionary:
	var gerador: GeradorJogadores = GeradorJogadores.new(semente)
	var por_posicao: Dictionary = {}
	for campeao: Dictionary in Dados.campeoes()["campeoes"]:
		var principal: String = str(campeao["posicoes"][0])
		if not por_posicao.has(principal):
			por_posicao[principal] = []
		por_posicao[principal].append(campeao["id"])
	var times: Array[Dictionary] = []
	for indice: int in range(2):
		var jogadores: Array[Dictionary] = []
		for posicao: String in SimuladorPartida.POSICOES:
			var j: Jogador = gerador.gerar({"qualidade": [qualidade_azul, qualidade_vermelho][indice], "posicao": posicao})
			var melhor: String = ""
			for id: String in por_posicao[posicao]:
				if melhor == "" or int(j.dominio_campeoes.get(id, 0)) > int(j.dominio_campeoes.get(melhor, 0)):
					melhor = id
			jogadores.append({"posicao": posicao, "jogador": j, "campeao": melhor})
		times.append({"nome": ["Azul FC", "Rubro EC"][indice], "jogadores": jogadores})
	return {"times": times, "forcas_patch": {}, "semente": semente}


func _concluir_draft() -> void:
	# Contrata o mais barato de cada posição que aceitar (a negociação pode recusar).
	var titulares: Dictionary = {}
	for posicao: String in Draft.POSICOES:
		var opcoes: Array = Jogo.carreira.mercado.filter(func(j: Jogador) -> bool: return j.posicao_principal == posicao)
		opcoes.sort_custom(func(a: Jogador, b: Jogador) -> bool: return a.salario_pedido < b.salario_pedido)
		for jogador: Jogador in opcoes:
			var resposta: Dictionary = Jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido * 2, "duracao_meses": 6})
			if resposta.get("ok", false) and resposta.get("aceita", true):
				titulares[posicao] = jogador.id
				break
	Jogo.definir_titulares(titulares)
	Jogo.iniciar_draft()
	var vezes: int = 0
	while not Jogo.estado_draft()["concluido"] and vezes < 30:
		Jogo.delegar_vez_ao_tecnico()
		vezes += 1


# --- Simulador ----------------------------------------------------------------------

func teste_mesma_semente_mesma_partida() -> void:
	var a: Dictionary = SimuladorPartida.simular(_entrada(50, 50, 77))
	var b: Dictionary = SimuladorPartida.simular(_entrada(50, 50, 77))
	executor.igual([a["vencedor"], a["duracao"], a["eventos"].size()], [b["vencedor"], b["duracao"], b["eventos"].size()], "mesma semente, mesma partida")
	executor.verificar(JSON.stringify(a["eventos"]) == JSON.stringify(b["eventos"]), "mesmos lances e mesmas falas")
	var c: Dictionary = SimuladorPartida.simular(_entrada(50, 50, 78))
	executor.verificar(JSON.stringify(a["eventos"]) != JSON.stringify(c["eventos"]), "outra semente, outra partida")


func teste_estrutura_do_resultado() -> void:
	var r: Dictionary = SimuladorPartida.simular(_entrada(55, 50, 5))
	executor.verificar(r["vencedor"] in [0, 1], "tem vencedor")
	executor.igual(r["jogadores"].size(), 10, "10 jogadores na estatística final")
	executor.igual(r["eventos"][0]["tipo"], "inicio", "a linha do tempo começa no início")
	executor.igual(r["eventos"][-1]["tipo"], "vitoria", "e termina na vitória")
	var ordenado: bool = true
	for i: int in range(1, r["eventos"].size()):
		ordenado = ordenado and int(r["eventos"][i]["t"]) >= int(r["eventos"][i - 1]["t"]) and int(r["eventos"][i]["indice"]) == i
	executor.verificar(ordenado, "lances em ordem de tempo, com índice sequencial")
	var quadros_ok: bool = true
	for q: Dictionary in r["quadros"]:
		quadros_ok = quadros_ok and q["campeoes"].size() == 10
		for c: Dictionary in q["campeoes"]:
			quadros_ok = quadros_ok and float(c["x"]) >= 0.0 and float(c["x"]) <= 1.0 and float(c["y"]) >= 0.0 and float(c["y"]) <= 1.0
	executor.verificar(quadros_ok, "cada quadro tem os 10 campeões dentro do mapa")
	executor.verificar(int(r["quadros"][1]["t"]) - int(r["quadros"][0]["t"]) == 5, "um quadro a cada 5 segundos")
	# O último quadro bate com a estatística final (placar individual do painel de transmissão).
	var ultimo: Dictionary = r["quadros"][-1]
	var confere: bool = ultimo["hydra"] == r["placar"]["hydra"] and ultimo["cerbero"] == r["placar"]["cerbero"]
	for i: int in range(10):
		var c: Dictionary = ultimo["campeoes"][i]
		var j: Dictionary = r["jogadores"][i]
		confere = confere and c["jogador"] == j["jogador"] and int(c["abates"]) == int(j["abates"]) \
			and int(c["mortes"]) == int(j["mortes"]) and int(c["assistencias"]) == int(j["assistencias"]) \
			and int(c["itens"]) == j["itens"].size() and int(c["cs"]) == int(j["cs"])
	executor.verificar(confere, "último quadro traz K/D/A, farm, itens, Hydras e Cérberos iguais ao resultado")
	var abates_eventos: Array[int] = [0, 0]
	for e: Dictionary in r["eventos"]:
		if e["tipo"] == "abate":
			abates_eventos[int(e["time"])] += 1
	var abates_jogadores: Array[int] = [0, 0]
	var mortes: int = 0
	for j: Dictionary in r["jogadores"]:
		abates_jogadores[int(j["time"])] += int(j["abates"])
		mortes += int(j["mortes"])
	executor.igual(abates_eventos, [int(r["placar"]["abates"][0]), int(r["placar"]["abates"][1])], "placar de abates bate com os lances")
	executor.igual(abates_jogadores, abates_eventos, "e com a estatística dos jogadores")
	executor.igual(mortes, abates_eventos[0] + abates_eventos[1], "cada abate é uma morte")


func teste_narracao_limpa() -> void:
	var problemas: Array[String] = []
	for semente: int in range(6):
		var r: Dictionary = SimuladorPartida.simular(_entrada(50, 50, 300 + semente))
		for e: Dictionary in r["eventos"]:
			for fala: Dictionary in e["narracao"]:
				var texto: String = fala["texto"]
				if texto.contains("{") or texto.contains("}"):
					problemas.append("marcador sobrando: " + texto)
				if texto.is_empty() or texto[0] != texto[0].to_upper():
					problemas.append("começa minúscula: " + texto)
				if fala["voz"] not in ["narrador", "comentarista"]:
					problemas.append("voz desconhecida: " + fala["voz"])
	executor.verificar(problemas.is_empty(), "narração sem marcador sobrando e com maiúscula: %s" % str(problemas.slice(0, 3)))


func teste_frases_seguem_regras_de_escrita() -> void:
	var ruins: Array[String] = []
	var marcadores_validos: Array[String] = ["jogador", "campeao", "alvo", "alvo_campeao", "time", "rival", "rota",
		"na_rota", "da_rota", "local", "minuto", "ouro", "quantidade", "abates_texto", "cacador", "objetivo", "pelo_objetivo"]
	var regex: RegEx = RegEx.create_from_string("\\{([a-z_]+)\\}")
	var artigo: RegEx = RegEx.create_from_string("(\\b[dn]?[oa]s? |\\bd)\\{(jogador|alvo|time|rival|cacador|campeao|alvo_campeao)\\}")
	for tipo: String in Narracao.dados()["eventos"]:
		var evento: Dictionary = Narracao.dados()["eventos"][tipo]
		for lista: String in evento:
			for frase: Variant in evento[lista]:
				for achado: RegExMatch in regex.search_all(str(frase)):
					if not marcadores_validos.has(achado.get_string(1)):
						ruins.append("marcador desconhecido em %s: %s" % [tipo, frase])
				if artigo.search(str(frase)) != null:
					ruins.append("artigo antes de nome em %s: %s" % [tipo, frase])
	executor.verificar(ruins.is_empty(), "frases sem artigo antes de nome e só com marcadores conhecidos: %s" % str(ruins.slice(0, 3)))


func teste_preencher_poe_maiuscula() -> void:
	executor.igual(Narracao.preencher("{objetivo} vai para {time}!", {"objetivo": "a Hydra", "time": "Vale Rift"}),
		"A Hydra vai para Vale Rift!", "maiúscula quando o marcador abre a frase")
	executor.igual(Narracao.preencher("Ninguém acredita! {objetivo} caiu.", {"objetivo": "o Cérbero"}),
		"Ninguém acredita! O Cérbero caiu.", "maiúscula depois de exclamação")
	executor.igual(Narracao.preencher("Todo mundo posicionado... e começa!", {}),
		"Todo mundo posicionado... e começa!", "reticências não pedem maiúscula")


func teste_time_mais_forte_vence_mais() -> void:
	var vitorias: int = 0
	var n: int = 40
	for i: int in range(n):
		var forte_azul: bool = i % 2 == 0
		var r: Dictionary = SimuladorPartida.simular(_entrada(70 if forte_azul else 45, 45 if forte_azul else 70, 900 + i))
		if (int(r["vencedor"]) == 0) == forte_azul:
			vitorias += 1
	executor.verificar(vitorias >= 30, "time 25 pontos melhor vence a maioria (%d de %d)" % [vitorias, n])


func teste_dominio_pesa_no_micro_mas_nao_vira_o_jogo() -> void:
	# Alguém de Micro 80 num campeão que não conhece ainda rende um pouco mais que alguém de Micro 55 no favorito.
	var sim: SimuladorPartida = SimuladorPartida.new()
	sim.cfg = Dados.partida()
	sim.sim = sim.cfg["simulacao"]
	var micro_alto: float = 0.0
	var micro_baixo: float = 0.0
	var farm_desconhecido: float = 0.0
	var gerador: GeradorJogadores = GeradorJogadores.new(4)
	for i: int in range(60):
		sim.rng.seed = i
		var alto: Jogador = gerador.gerar({"qualidade": 60, "posicao": "meio"})
		alto.atributos["micro"] = 80
		alto.atributos["farm"] = 70
		alto.atributos["mental"] = 70
		alto.dominio_campeoes["prismora"] = 0
		var baixo: Jogador = gerador.gerar({"qualidade": 60, "posicao": "meio"})
		baixo.atributos["micro"] = 55
		baixo.atributos["mental"] = 70
		baixo.dominio_campeoes["prismora"] = 95
		var p_alto: SimuladorPartida.Participante = sim._criar_participante(0, {"jogador": alto, "posicao": "meio", "campeao": "prismora"}, {}, {})
		var p_baixo: SimuladorPartida.Participante = sim._criar_participante(1, {"jogador": baixo, "posicao": "meio", "campeao": "prismora"}, {}, {})
		micro_alto += p_alto.micro
		micro_baixo += p_baixo.micro
		farm_desconhecido += p_alto.farm
	executor.verificar(micro_alto > micro_baixo, "habilidade alta segura uma leve vantagem (%.1f contra %.1f)" % [micro_alto / 60.0, micro_baixo / 60.0])
	executor.verificar(micro_alto / micro_baixo < 1.25, "mas a vantagem é leve")
	executor.verificar(farm_desconhecido / 60.0 > 70.0 * 0.85, "o domínio pesa menos no Farm que no Micro")


# --- Integração com o Jogo -----------------------------------------------------------

func teste_partida_depois_do_draft() -> void:
	var r: Dictionary = Jogo.simular_partida_do_draft()
	executor.verificar(not r["ok"] and r["erros"].has("draft"), "sem draft não há partida")
	_concluir_draft()
	var historico_antes: Dictionary = {}
	for jogador: Jogador in Jogo.carreira.organizacao.elenco:
		historico_antes[jogador.id] = jogador.partidas_por_campeao.duplicate()
	_sinais = 0
	var ao_simular: Callable = func(_p: Dictionary) -> void: _sinais += 1
	Eventos.partida_simulada.connect(ao_simular)
	r = Jogo.simular_partida_do_draft()
	Eventos.partida_simulada.disconnect(ao_simular)
	executor.verificar(r["ok"], "partida simulada")
	executor.igual(_sinais, 1, "sinal partida_simulada emitido")
	var p: Dictionary = r["partida"]
	executor.verificar(p["treino"] and p["lado_jogador"] == "azul", "partida de treino, jogador no azul")
	executor.igual(p["venceu"], int(p["vencedor"]) == 0, "venceu bate com o vencedor")
	executor.igual(p["times"][0]["nome"], "Vale Rift", "nome do time do jogador")
	var mudou: bool = false
	for jogador: Jogador in Jogo.carreira.organizacao.elenco:
		mudou = mudou or jogador.partidas_por_campeao != historico_antes[jogador.id]
	executor.verificar(not mudou, "treino não conta no histórico de campeões")
	var repetida: Dictionary = Jogo.simular_partida_do_draft({"semente": int(p["semente"])})["partida"]
	executor.igual(repetida["duracao"], p["duracao"], "a semente devolvida repete a partida")
	executor.verificar(not JSON.stringify(p).contains("forca"), "a partida não revela a força de patch")


# --- Energia --------------------------------------------------------------------------

func teste_energia_rendimento_e_custos() -> void:
	executor.igual(SistemaEnergia.fator_rendimento(100.0), 1.0, "energia cheia não perde rendimento")
	executor.igual(SistemaEnergia.fator_rendimento(70.0), 1.0, "até 70 também não")
	executor.verificar(absf(SistemaEnergia.fator_rendimento(0.0) - 0.85) < 0.0001, "energia zerada perde 15%")
	var jogador: Jogador = GeradorJogadores.new(8).gerar({"qualidade": 50})
	executor.verificar(absf(SistemaEnergia.custo_partida(jogador, true) - 2.0 * SistemaEnergia.custo_partida(jogador, false)) < 0.0001,
		"partida oficial gasta o dobro do treino")
	var forte: Jogador = GeradorJogadores.new(9).gerar({"qualidade": 50})
	forte.atributos["resistencia"] = 90
	jogador.atributos["resistencia"] = 20
	executor.verificar(SistemaEnergia.custo_partida(forte, true) < SistemaEnergia.custo_partida(jogador, true), "Resistência alta gasta menos")
	executor.verificar(SistemaEnergia.recuperacao_diaria(forte) > SistemaEnergia.recuperacao_diaria(jogador), "e recupera mais rápido")


func teste_partida_gasta_energia_e_oficial_conta_historico() -> void:
	_concluir_draft()
	var titulares: Dictionary = Jogo.draft_atual.times["azul"]["jogadores"]
	var antes: Dictionary = {}
	for posicao: String in titulares:
		antes[posicao] = titulares[posicao].energia
	Jogo.simular_partida_do_draft()
	var gastou_certo: bool = true
	for posicao: String in titulares:
		var j: Jogador = titulares[posicao]
		gastou_certo = gastou_certo and absf((antes[posicao] - j.energia) - SistemaEnergia.custo_partida(j, false)) < 0.0001
	executor.verificar(gastou_certo, "partida de treino gasta a energia de uma partida interna")
	# Oficial: o mesmo caminho, com histórico.
	var meio: Jogador = titulares["meio"]
	var campeao: String = Jogo.draft_atual.posicoes["azul"]["meio"]
	var energia_antes: float = meio.energia
	Jogo._aplicar_partida_ao_elenco(titulares, Jogo.draft_atual.posicoes["azul"], true)
	executor.verificar(absf((energia_antes - meio.energia) - SistemaEnergia.custo_partida(meio, true)) < 0.0001, "oficial gasta o dobro")
	executor.igual(int(meio.partidas_por_campeao.get(campeao, 0)), 1, "oficial conta no histórico de campeões")
	var cansado: float = meio.energia
	Jogo.avancar_dia()
	executor.verificar(meio.energia > cansado, "um dia de descanso recupera energia")


func teste_cada_draft_vale_uma_partida() -> void:
	_concluir_draft()
	var meio: Jogador = Jogo.draft_atual.times["azul"]["jogadores"]["meio"]
	var a: Dictionary = Jogo.simular_partida_do_draft()["partida"]
	var energia: float = meio.energia
	var b: Dictionary = Jogo.simular_partida_do_draft()["partida"]
	executor.igual(b["semente"], a["semente"], "chamar de novo devolve a mesma partida")
	executor.igual(meio.energia, energia, "sem gastar energia duas vezes")
	Jogo.nova_carreira({"nome": "Outra Org", "dificuldade": "facil"})
	executor.verificar(Jogo.estado_draft().is_empty() and Jogo.ultima_partida.is_empty(), "nova carreira descarta draft e partida")


func teste_um_quadro_por_segundo() -> void:
	var repetido: bool = false
	for semente: int in range(8):
		var r: Dictionary = SimuladorPartida.simular(_entrada(50, 50, 500 + semente))
		for i: int in range(1, r["quadros"].size()):
			repetido = repetido or int(r["quadros"][i]["t"]) <= int(r["quadros"][i - 1]["t"])
	executor.verificar(not repetido, "quadros com tempos estritamente crescentes")


func teste_surgimentos_dos_monstros() -> void:
	var ok: bool = true
	var detalhes: String = ""
	for semente: int in range(6):
		var r: Dictionary = SimuladorPartida.simular(_entrada(50, 50, 700 + semente))
		for id: String in ["cerbero", "hydra"]:
			var em_campo: bool = false
			var esperado: int = -1
			for e: Dictionary in r["eventos"]:
				if e["tipo"] == id + "_surge":
					ok = ok and not em_campo and (esperado == -1 or int(e["t"]) == esperado) and e["destaque"] and not e["narracao"].is_empty()
					em_campo = true
				elif e["tipo"] == id:
					if not em_campo:
						detalhes = "%s abatido sem ter surgido (semente %d)" % [id, 700 + semente]
					ok = ok and em_campo and e.has("renasce_em") and int(e["renasce_em"]) > int(e["t"])
					em_campo = false
					esperado = int(e["renasce_em"])
	executor.verificar(ok, "cada abate de Hydra e Cérbero vem depois do surgimento, e o próximo surge em renasce_em %s" % detalhes)
