extends RefCounted
## Testes do Mundial (decisões do dono em 10/12): regiões e times estrangeiros, play-in, fase suíça,
## mata-mata, prêmios, histórico, save e o caminho do jogo do jogador.

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object
var _sinais: Array[String] = []


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal"})
	_sinais.clear()
	for nome: String in ["mundial_definido", "mundial_fase", "mundial_encerrado"]:
		if not Eventos.is_connected(nome, _ao_sinal.bind(nome)):
			Eventos.connect(nome, _ao_sinal.bind(nome))


func _ao_sinal(_a: Variant, nome: String) -> void:
	_sinais.append(nome)


func _elenco() -> Array[Jogador]:
	var c: Carreira = Jogo.carreira
	var g: GeradorJogadores = GeradorJogadores.new(21, c.contador_jogadores)
	var lista: Array[Jogador] = []
	for posicao: String in ["topo", "selva", "meio", "atirador", "suporte", "topo", "suporte"]:
		var j: Jogador = g.gerar({"qualidade": 62, "posicao": posicao, "idade": 22})
		j.contrato = Contrato.new()
		j.contrato.dia_fim = c.dia + 2000
		j.contrato.salario = 3000
		j.contrato.bonus_mundial = 1000
		j.satisfacao = 60.0
		c.organizacao.elenco.append(j)
		lista.append(j)
	c.contador_jogadores = g.contador()
	for i: int in range(5):
		c.organizacao.titulares[Jogador.POSICOES[i]] = lista[i].id
	return lista


## Leva a carreira ao fim do ano 1: as duas etapas se resolvem (no automático) e o Mundial é montado
## sozinho com o campeão real da Nacional.
func _ate_o_mundial() -> void:
	var c: Carreira = Jogo.carreira
	c.dia = SistemaLiga.dia_absoluto(1, 288)
	for _i: int in range(12):
		if c.mundial != null:
			return
		Jogo.avancar_dia(1)
		while not GestaoLiga.compromisso_pendente(c).is_empty():
			Jogo.jogar_compromisso_automatico()


## Monta o Mundial com o campeão dado (depois de as etapas do ano terem acabado).
func _montar(campeao: String) -> Liga:
	var c: Carreira = Jogo.carreira
	if c.mundial == null:
		_ate_o_mundial()
	if not c.mundial.times.has(campeao) or campeao == Organizacao.ID_JOGADOR:
		Jogo._emitir_avisos(SistemaMundial.montar(c, campeao, 1))
	return c.mundial


## Avança dia a dia até o fim do Mundial (jogando no automático o que for do jogador).
func _ate_o_fim() -> void:
	var c: Carreira = Jogo.carreira
	var fim: int = SistemaLiga.dia_absoluto(1, 330)
	while c.dia < fim:
		Jogo.avancar_dia(1)
		if not GestaoLiga.compromisso_pendente(c).is_empty():
			Jogo.coletiva()
			while not GestaoLiga.compromisso_pendente(c).is_empty():
				Jogo.jogar_compromisso_automatico()
			if not Jogo.coletiva().is_empty():
				Jogo.pular_coletiva()


## Um time da Nacional diferente do campeão (para montar com outro brasileiro).
func _rival_da_nacional() -> String:
	if Jogo.carreira.mundial == null:
		_ate_o_mundial()
	return str(Jogo.carreira.mundial.extra["diretos"][0])


# --- Mundo -------------------------------------------------------------------------------------

func teste_regioes_e_times_estrangeiros() -> void:
	var c: Carreira = Jogo.carreira
	SistemaMundial.garantir_mundo(c)
	var total: int = 0
	for reg: Dictionary in SistemaMundial.regras()["regioes"]:
		total += (reg["times"] as Array).size()
	executor.igual(c.estrangeiros.size(), total, "todos os times das cinco regiões")
	executor.igual(SistemaMundial.regras()["regioes"].size(), 5, "cinco regiões fictícias")
	var ok: bool = true
	for time: Organizacao in c.estrangeiros.values():
		ok = ok and time.elenco.size() >= 5 and time.titulares.size() == 5 and time.tecnico != null
		ok = ok and c.organizacao_por_id(time.id) == time
	executor.verificar(ok, "cada time com elenco, cinco titulares e técnico")
	executor.verificar(not c.todas_organizacoes().has(c.estrangeiros.values()[0]), "estrangeiros fora das ligas e do mercado")
	var regioes: Array[Dictionary] = Jogo.regioes_mundiais()
	executor.igual(regioes.size(), 6, "seis regiões para a tela (com a sua)")
	executor.igual(regioes[0]["nivel"], "sua", "a sua primeiro")
	var forte: float = 0.0
	var fraca: float = 0.0
	for reg: Dictionary in regioes:
		var media: float = (reg["times"] as Array).reduce(func(s: float, t: Dictionary) -> float: return s + float(t["forca"]), 0.0) / maxf(1.0, (reg["times"] as Array).size())
		if reg["id"] == "kaigen":
			forte = media
		if reg["id"] == "ilhas_corais":
			fraca = media
	executor.verificar(forte > fraca + 6.0, "região forte bem acima da fraca (%.1f contra %.1f)" % [forte, fraca])
	var ficha: Dictionary = Jogo.detalhe_time(c.estrangeiros.values()[0].id)
	executor.verificar(ficha["estrangeiro"] and ficha["regiao_nome"] == "Kaigen", "detalhe_time de um estrangeiro, com a região")
	executor.verificar(ficha["elenco"].all(func(j: Dictionary) -> bool: return j["disposicao"] == "nao_vende"), "estrangeiros não estão à venda")
	executor.verificar(not Jogo.propor_compra(ficha["elenco"][0]["id"], 100000, {}).get("ok", false), "não dá para comprar um estrangeiro")
	executor.igual(Jogo.detalhe_time(Organizacao.ID_JOGADOR)["regiao"], "brasil", "o seu time é da sua região")
	# Salvar e carregar mantém o mundo.
	var antes: Dictionary = c.estrangeiros.values()[3].para_dicionario()
	var de_novo: Carreira = Carreira.de_dicionario(c.para_dicionario())
	executor.igual(de_novo.estrangeiros.size(), c.estrangeiros.size(), "estrangeiros no save")
	executor.igual(de_novo.organizacao_por_id(c.estrangeiros.values()[3].id).para_dicionario(), antes, "time igual depois do save")


func teste_estilo_da_regiao_aparece_nos_campeoes() -> void:
	var c: Carreira = Jogo.carreira
	SistemaMundial.garantir_mundo(c)
	var catalogo: Array = Dados.campeoes()["campeoes"]
	var contagem: Dictionary = {}
	for time: Organizacao in c.estrangeiros.values():
		var reg: String = SistemaMundial.regiao_do_time(c, time.id)
		var favs: Dictionary = SistemaMundial.regiao(reg)["favoritos"]
		for jogador: Jogador in time.elenco:
			var top: Array = jogador.dominio_campeoes.keys()
			top.sort_custom(func(a: String, b: String) -> bool: return int(jogador.dominio_campeoes[a]) > int(jogador.dominio_campeoes[b]))
			for id: String in top.slice(0, 3):
				var chave: String = reg
				contagem[chave + ":total"] = int(contagem.get(chave + ":total", 0)) + 1
				if DominioCampeoes.eh_favorito(Dados.por_id(catalogo, id), favs):
					contagem[chave + ":fav"] = int(contagem.get(chave + ":fav", 0)) + 1
	for reg: String in ["kaigen", "nordhal", "valtoria", "solmira"]:
		var parte: float = float(contagem.get(reg + ":fav", 0)) / float(maxi(1, int(contagem.get(reg + ":total", 0))))
		executor.verificar(parte > 0.35, "%s joga o próprio estilo (%d%% dos principais)" % [reg, roundi(parte * 100)])
	var tanques_nordhal: float = float(contagem.get("nordhal:fav", 0)) / float(contagem.get("nordhal:total", 1))
	var tanques_em_kaigen: int = 0
	var total_kaigen: int = 0
	for time: Organizacao in c.estrangeiros.values():
		if SistemaMundial.regiao_do_time(c, time.id) != "kaigen":
			continue
		for jogador: Jogador in time.elenco:
			for id: String in jogador.dominio_campeoes:
				if int(jogador.dominio_campeoes[id]) >= 60:
					total_kaigen += 1
					tanques_em_kaigen += 1 if ["tanque", "lutador"].has(Dados.por_id(catalogo, id).get("classe", "")) else 0
	executor.verificar(tanques_nordhal > float(tanques_em_kaigen) / maxf(1.0, total_kaigen), "Nordhal joga mais tanques e lutadores que Kaigen")


# --- Montagem ------------------------------------------------------------------------------------

func teste_montagem_com_campeao_da_nacional() -> void:
	var rival: String = _rival_da_nacional()
	var liga: Liga = Jogo.carreira.mundial
	executor.igual(liga.times.size(), 20, "20 times")
	executor.igual((liga.extra["diretos"] as Array).size(), 12, "12 direto na suíça")
	executor.igual((liga.extra["play_in"] as Array).size(), 8, "8 no play-in")
	executor.verificar((liga.extra["diretos"] as Array).has(rival), "o campeão da Nacional vai direto")
	var por_regiao: Dictionary = {}
	for id: String in liga.times:
		var reg: String = str(liga.extra["regiao"][id])
		por_regiao[reg] = int(por_regiao.get(reg, 0)) + 1
	executor.igual(por_regiao, {"brasil": 1, "kaigen": 4, "nordhal": 4, "valtoria": 4, "solmira": 4, "ilhas_corais": 3}, "vagas por região")
	var abertura: Array = liga.series.filter(func(s: Dictionary) -> bool: return s["fase"] == "play_in")
	executor.igual(abertura.size(), 4, "quatro séries na abertura do play-in")
	executor.verificar(abertura.all(func(s: Dictionary) -> bool: return int(s["vitorias_necessarias"]) == 2), "play-in em MD3")
	executor.igual(Calendario.dia_do_ano(int(abertura[0]["dia"])), 302, "começa no dia 302")
	executor.verificar(_sinais.has("mundial_definido"), "sinal mundial_definido")
	var estado: Dictionary = Jogo.estado_mundial()
	executor.igual(estado["fase"], "play_in", "estado público na fase do play-in")
	executor.verificar(not estado["seu_time"]["classificado"], "você não foi")
	executor.verificar(Jogo.caixa_de_entrada()["mensagens"].any(func(m: Dictionary) -> bool: return m["tipo"] == "mundial_definido"), "mensagem na caixa")


func _jogos_no_mundial(liga: Liga, id: String) -> int:
	var jogos: int = 0
	for serie: Dictionary in liga.series:
		if serie["a"] == id or serie["b"] == id:
			jogos += (serie["jogos"] as Array).size()
	return jogos


func teste_torneio_inteiro_sem_o_jogador() -> void:
	var c: Carreira = Jogo.carreira
	var rival: String = _rival_da_nacional()
	var liga: Liga = c.mundial
	Jogo.avancar_dia(SistemaLiga.dia_absoluto(1, 302) - c.dia)   # depois dos salários do dia 301
	var dinheiro_rival: int = c.organizacao_por_id(rival).dinheiro
	var experiencia_antes: Dictionary = {}
	var jogos_antes: Dictionary = {}
	for id: String in liga.times:
		jogos_antes[id] = _jogos_no_mundial(liga, id)
		var soma: int = 0
		for j: Jogador in c.organizacao_por_id(id).elenco:
			soma += j.experiencia
		experiencia_antes[id] = soma
	_ate_o_fim()
	executor.igual(liga.fase, "encerrada", "o Mundial acabou até o dia 330")
	# Experiência: +2 por jogo do Mundial para cada um dos cinco em campo (decidido em 21/12).
	executor.igual(PartidaOficial.ganho_de_experiencia(true, true), 2, "Mundial dá +2 por jogo")
	for id: String in liga.times:
		var jogos: int = _jogos_no_mundial(liga, id) - int(jogos_antes[id])
		var soma: int = 0
		for j: Jogador in c.organizacao_por_id(id).elenco:
			soma += j.experiencia
		executor.igual(soma - int(experiencia_antes[id]), jogos * 5 * 2, "%s ganhou 2 de experiência por jogador em campo em cada jogo" % id)
	executor.verificar(liga.series.all(func(s: Dictionary) -> bool: return not String(s["vencedor"]).is_empty()), "toda série terminou")
	var contagem: Dictionary = {}
	for id: String in liga.times:
		var fase: String = str(liga.extra["eliminados"].get(id, "?"))
		contagem[fase] = int(contagem.get(fase, 0)) + 1
	executor.igual(contagem, {"campeao": 1, "vice": 1, "semifinal": 2, "quartas": 4, "suica": 8, "play_in": 4}, "colocação de todos")
	# Play-in: quem passou venceu duas séries; quem caiu perdeu duas.
	var play_in: Array = liga.series.filter(func(s: Dictionary) -> bool: return s["fase"] == "play_in")
	executor.igual(play_in.size(), 10, "play-in: 4 + 4 + 2 séries")
	for id: String in liga.extra["classificados_play_in"]:
		var vitorias: int = play_in.filter(func(s: Dictionary) -> bool: return s["vencedor"] == id).size()
		executor.igual(vitorias, 2, "%s passou com duas vitórias" % id)
	# Suíça: 3 vitórias ou 3 derrotas, sem repetir confronto; MD3 só quando decide.
	var suica: Array = liga.series.filter(func(s: Dictionary) -> bool: return s["fase"] == "suica")
	executor.igual(suica.size(), 33, "suíça: 8 + 8 + 8 + 6 + 3 séries")
	var confrontos: Dictionary = {}
	var repetidos: int = 0
	for s: Dictionary in suica:
		var chave: String = "|".join([s["a"], s["b"]].map(func(x: Variant) -> String: return str(x)) if s["a"] < s["b"] else [s["b"], s["a"]])
		repetidos += 1 if confrontos.has(chave) else 0
		confrontos[chave] = true
	executor.igual(repetidos, 0, "ninguém se enfrenta duas vezes na suíça")
	var md3_erradas: int = 0
	for s: Dictionary in suica:
		md3_erradas += 1 if (int(s["vitorias_necessarias"]) == 2) != bool(s["info"]["decisiva"]) else 0
	executor.igual(md3_erradas, 0, "MD3 exatamente nas séries decisivas")
	executor.verificar(suica.filter(func(s: Dictionary) -> bool: return int(s["info"]["rodada"]) <= 2).all(
		func(s: Dictionary) -> bool: return int(s["vitorias_necessarias"]) == 1), "rodadas 1 e 2 em MD1")
	for id: String in liga.extra["campanhas"]:
		var camp: Dictionary = liga.extra["campanhas"][id]
		if (liga.extra["avancaram_suica"] as Array).has(id):
			executor.igual(int(camp["v"]), 3, "%s avançou com 3 vitórias" % id)
	executor.igual((liga.extra["avancaram_suica"] as Array).size(), 8, "8 avançam")
	# Mata-mata em MD5; 1 dia livre entre séries do mesmo time.
	executor.verificar(liga.series.filter(func(s: Dictionary) -> bool: return ["quartas", "semifinal", "final"].has(s["fase"])).all(
		func(s: Dictionary) -> bool: return int(s["vitorias_necessarias"]) == 3), "mata-mata em MD5")
	var dias_por_time: Dictionary = {}
	for s: Dictionary in liga.series:
		for id: String in [s["a"], s["b"]]:
			if not dias_por_time.has(id):
				dias_por_time[id] = []
			(dias_por_time[id] as Array).append(int(s["dia"]))
	var colado: int = 0
	for id: String in dias_por_time:
		var dias: Array = dias_por_time[id]
		dias.sort()
		for i: int in range(1, dias.size()):
			colado += 1 if dias[i] - dias[i - 1] < 2 else 0
	executor.igual(colado, 0, "sempre pelo menos 1 dia livre entre séries")
	# Encerramento: prêmio do time brasileiro, histórico, prêmios individuais, sinais.
	var fase_rival: String = str(liga.extra["eliminados"][rival])
	executor.igual(c.organizacao_por_id(rival).dinheiro - dinheiro_rival >= int(SistemaMundial.regras()["premios"][fase_rival]), true,
		"o brasileiro recebeu o prêmio (%s)" % fase_rival)
	executor.igual(c.mundiais.size(), 1, "histórico do ano")
	var hist: Array[Dictionary] = Jogo.historico_mundial()
	executor.verificar(not hist[0]["mvp"].is_empty(), "teve MVP")
	executor.igual(hist[0]["selecao"].size(), 5, "seleção com as cinco posições")
	executor.igual(hist[0]["campeao"]["id"], liga.extra["eliminados"].keys().filter(func(k: String) -> bool: return liga.extra["eliminados"][k] == "campeao")[0], "campeão no histórico")
	executor.verificar(_sinais.has("mundial_fase") and _sinais.has("mundial_encerrado"), "sinais de fase e de fim")
	var estado: Dictionary = Jogo.estado_mundial()
	executor.igual(estado["fase"], "encerrada", "estado mostra o encerrado")
	executor.verificar(estado.has("resultado"), "com o resultado")
	executor.igual(estado["mata_mata"]["final"].size(), 1, "a final no estado")


func teste_montado_sozinho_no_fim_da_etapa_2() -> void:
	var c: Carreira = Jogo.carreira
	_ate_o_mundial()
	executor.verificar(c.mundial != null, "o fim da etapa 2 monta o Mundial")
	var campeao_etapa2: Array = c.campeoes.filter(func(x: Dictionary) -> bool: return x["liga"] == "nacional" and int(x["etapa"]) == 2)
	executor.igual((c.mundial.extra["diretos"] as Array)[0], campeao_etapa2[0]["campeao"], "com o campeão da Nacional na etapa 2")
	executor.igual(c.mundial.ano, 1, "do ano 1")
	var tipos: Array = Jogo.caixa_de_entrada()["mensagens"].map(func(m: Dictionary) -> String: return m["tipo"])
	executor.verificar(tipos.find("mundial_definido") < tipos.find("etapa_encerrada"), "a mensagem do Mundial chega depois do fim da etapa")


func teste_jogador_no_mundial() -> void:
	var c: Carreira = Jogo.carreira
	_ate_o_mundial()
	_elenco()
	var dinheiro: int = c.organizacao.dinheiro
	var liga: Liga = _montar(Organizacao.ID_JOGADOR)
	executor.verificar((liga.extra["diretos"] as Array).has(Organizacao.ID_JOGADOR), "você direto na suíça")
	executor.igual(c.organizacao.dinheiro, dinheiro - 7000, "bônus de classificação dos contratos pago")
	var estado: Dictionary = Jogo.estado_mundial()
	executor.verificar(estado["seu_time"]["classificado"], "classificado no estado")
	executor.verificar(Jogo.caixa_de_entrada()["mensagens"].any(func(m: Dictionary) -> bool: return m["titulo"] == "Estamos no Mundial!"), "mensagem de classificação")
	var proximo: Dictionary = Jogo.proximo_compromisso()
	executor.igual(proximo["liga"], "mundial", "o próximo compromisso é o Mundial")
	executor.igual(proximo["adversario"]["nome"], "A definir", "adversário a definir antes do sorteio da suíça")
	executor.igual(Calendario.dia_do_ano(int(proximo["dia"])), 308, "na primeira rodada da suíça")
	# Chega a rodada 1 da suíça: o jogo do dia é uma série MD1.
	var dia1: int = SistemaLiga.dia_absoluto(1, 308)
	Jogo.avancar_dia(dia1 - c.dia)
	var hoje: Dictionary = Jogo.proximo_compromisso()
	executor.verificar(hoje.get("hoje", false), "hoje tem jogo do Mundial")
	executor.igual(hoje["formato"], "MD1", "rodada 1 em MD1")
	executor.igual(hoje["tipo"], "suica", "fase suíça")
	executor.verificar(c.estrangeiros.has(hoje["adversario"]["id"]), "contra um estrangeiro")
	var relatorio: Dictionary = Jogo.relatorio_olheiro()
	executor.igual(relatorio["time"]["id"], hoje["adversario"]["id"], "o olheiro lê o estrangeiro")
	var draft: Dictionary = Jogo.iniciar_draft()
	executor.verificar(draft.get("ok", false), "o draft oficial abre contra o estrangeiro")
	Jogo.encerrar_draft()
	_ate_o_fim()
	executor.igual(liga.fase, "encerrada", "Mundial acabou")
	var fase: String = str(liga.extra["eliminados"][Organizacao.ID_JOGADOR])
	executor.verificar(["campeao", "vice", "semifinal", "quartas", "suica"].has(fase), "sua campanha: %s" % fase)
	executor.igual(Jogo.historico_mundial()[0]["seu_resultado"], fase, "no histórico")
	var premio: bool = c.lancamentos.any(func(l: Dictionary) -> bool: return str(l["descricao"]).begins_with("Prêmio do Mundial"))
	executor.verificar(premio, "prêmio no livro-caixa")
	var caixa: Array = Jogo.caixa_de_entrada()["mensagens"]
	executor.verificar(caixa.any(func(m: Dictionary) -> bool: return m["tipo"] == "mundial_encerrado"), "mensagem do fim do Mundial")
	executor.verificar(not liga.estatisticas.is_empty(), "notas e estatísticas do Mundial")
	var memoria: Dictionary = Jogo.memoria_do_clube()
	var no_mundial: Array = memoria["temporadas"].filter(func(t: Dictionary) -> bool: return t["liga"] == "mundial")
	executor.igual(no_mundial.size(), 1, "o Mundial entra nas temporadas da memória")
	executor.igual(no_mundial[0]["fase"], fase, "com a fase em que parou")
	executor.igual(memoria["titulos"].any(func(t: Dictionary) -> bool: return t["liga"] == "mundial"), fase == "campeao", "título mundial na vitrine só se venceu")


func teste_save_no_meio_do_mundial() -> void:
	var c: Carreira = Jogo.carreira
	_ate_o_mundial()
	Jogo.avancar_dia(SistemaLiga.dia_absoluto(1, 309) - c.dia)
	executor.igual(c.mundial.fase, "suica", "já na suíça")
	var antes: Dictionary = c.mundial.para_dicionario()
	executor.verificar(Jogo.salvar().get("ok", false), "salvou")
	executor.verificar(Jogo.carregar(Jogo.slot_atual).get("ok", false), "carregou")
	var depois: Liga = Jogo.carreira.mundial
	executor.igual(depois.fase, "suica", "fase volta igual")
	executor.igual(depois.series.size(), (antes["series"] as Array).size(), "séries voltam")
	executor.igual(int(depois.extra["rodada_suica"]), int(antes["extra"]["rodada_suica"]), "rodada da suíça volta")
	executor.igual(int(depois.series[-1]["vitorias_necessarias"]), int(antes["series"][-1]["vitorias_necessarias"]), "formato da série volta")
	_ate_o_fim()
	executor.igual(Jogo.carreira.mundial.fase, "encerrada", "termina depois de carregar")


func teste_renovacao_anual_dos_estrangeiros() -> void:
	var c: Carreira = Jogo.carreira
	SistemaMundial.garantir_mundo(c)
	var time: Organizacao = c.estrangeiros.values()[0]
	var idades: Dictionary = {}
	for j: Jogador in time.elenco:
		idades[j.id] = j.idade
	var tamanho: int = time.elenco.size()
	c.dia += 360 * 3
	SistemaMundial.renovar(c)
	executor.igual(time.elenco.size(), tamanho, "o elenco continua do mesmo tamanho")
	var envelheceram: int = 0
	var trocados: int = 0
	for j: Jogador in time.elenco:
		if idades.has(j.id):
			envelheceram += 1 if j.idade == int(idades[j.id]) + 3 else 0
		else:
			trocados += 1
	executor.igual(envelheceram + trocados, tamanho, "cada um envelheceu 3 anos ou foi trocado por um jovem")
	executor.igual(time.titulares.size(), 5, "titulares escolhidos de novo")
	executor.igual(int(c.mundo["ano_renovado"]), Calendario.ano(c.dia), "marca o ano")
	var antes: int = time.elenco[0].idade
	SistemaMundial.renovar(c)
	executor.igual(time.elenco[0].idade, antes, "não renova duas vezes no mesmo ano")


func teste_vencer_no_dificil_desbloqueia_o_pesadelo() -> void:
	Jogo.carreira.config["dificuldade"] = "dificil"
	var desbloqueado: bool = Jogo.pesadelo_desbloqueado()
	Jogo._emitir_avisos([{"sinal": "mundial_encerrado", "args": [{"ano": 1, "campeao": {"nome": "Vale Rift"}, "seu_resultado": "campeao", "mvp": {}}]}])
	executor.verificar(Jogo.pesadelo_desbloqueado(), "Pesadelo desbloqueado")
	if not desbloqueado:   # não deixa o desbloqueio vazar para outros testes
		var progresso: Dictionary = Jogo.saves.ler_progresso()
		progresso.erase("pesadelo_desbloqueado")
		Jogo.saves.gravar_progresso(progresso)
