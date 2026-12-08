extends RefCounted
## Testes da etapa 6: rivais, ligas (rodadas, tabela, playoffs, fim de etapa), gestão dos rivais,
## evolução dos jogadores, olheiros e mercado entre times.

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
	if not Eventos.dia_de_jogo.is_connected(_ao_dia_de_jogo):
		Eventos.dia_de_jogo.connect(_ao_dia_de_jogo)
		Eventos.jogo_automatico.connect(func(_j: Dictionary) -> void: _sinais.append("automatico"))
		Eventos.etapa_encerrada.connect(func(_r: Dictionary) -> void: _sinais.append("etapa_encerrada"))
		Eventos.proposta_recebida.connect(func(_p: Dictionary) -> void: _sinais.append("proposta"))


func _ao_dia_de_jogo(_c: Dictionary) -> void:
	_sinais.append("dia_de_jogo")


func _montar_titulares() -> void:
	var titulares: Dictionary = {}
	for posicao: String in Draft.POSICOES:
		var opcoes: Array = Jogo.carreira.mercado.filter(func(j: Jogador) -> bool: return j.posicao_principal == posicao)
		opcoes.sort_custom(func(a: Jogador, b: Jogador) -> bool: return a.nivel_geral() > b.nivel_geral())
		for jogador: Jogador in opcoes:
			jogador.ego = 0
			var resposta: Dictionary = Jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido * 2, "duracao_meses": 36})
			if resposta.get("aceita", false):
				titulares[posicao] = jogador.id
				break
	Jogo.definir_titulares(titulares)
	Jogo.carreira.organizacao.dinheiro = 500000
	# Nos testes, os rivais não tentam levar os titulares (um rival rico pode pagar a multa na pré-temporada).
	for jogador: Jogador in Jogo.carreira.organizacao.elenco:
		Jogo.carreira.bloqueios_proposta[jogador.id] = 99999


# --- Mundo -------------------------------------------------------------------------------

func teste_mundo_criado() -> void:
	var c: Carreira = Jogo.carreira
	executor.igual(c.rivais.size(), 15, "15 rivais")
	executor.igual((c.ligas["regional"] as Liga).times.size(), 8, "8 times na regional")
	executor.igual((c.ligas["nacional"] as Liga).times.size(), 8, "8 times na nacional")
	executor.verificar((c.ligas["regional"] as Liga).times.has(Organizacao.ID_JOGADOR), "você começa na regional")
	var completos: bool = true
	var soma: Dictionary = {"regional": 0.0, "nacional": 0.0}
	var por_perfil: Dictionary = {"rico": [], "modesto": []}
	for time: Organizacao in c.rivais.values():
		completos = completos and time.titulares.size() == 5 and time.tecnico != null and time.dinheiro > 0
		completos = completos and time.folha_mensal() <= GestaoRivais.teto_folha(time, c.liga_do_time(time.id))
		soma[c.liga_do_time(time.id)] += time.forca_titulares()
		if por_perfil.has(time.perfil):
			por_perfil[time.perfil].append(time.forca_titulares() - GeradorRivais.qualidade_da_liga(c, c.liga_do_time(time.id)))
	executor.verificar(completos, "cada rival tem 5 titulares, técnico, caixa e folha dentro do teto")
	executor.verificar(soma["nacional"] / 8.0 > soma["regional"] / 7.0 + 6.0, "a nacional é bem mais forte que a regional")
	var media: Callable = func(lista: Array) -> float: return lista.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / lista.size()
	executor.verificar(media.call(por_perfil["rico"]) > media.call(por_perfil["modesto"]), "times ricos começam mais fortes que os modestos")
	executor.igual(Jogo.listar_mercado().size(), 40, "o mercado não recebe sobras dos rivais na criação")


func teste_calendario_da_etapa() -> void:
	var liga: Liga = Jogo.carreira.ligas["regional"]
	executor.igual(liga.jogos.size(), 56, "56 jogos na fase de pontos")
	var por_time: Dictionary = {}
	var pares: Dictionary = {}
	var por_rodada: Dictionary = {}
	for jogo: Dictionary in liga.jogos:
		for id: String in [jogo["a"], jogo["b"]]:
			por_time[id] = int(por_time.get(id, 0)) + 1
		var chave: String = ":".join([jogo["a"], jogo["b"]] if jogo["a"] < jogo["b"] else [jogo["b"], jogo["a"]])
		pares[chave] = int(pares.get(chave, 0)) + 1
		por_rodada[jogo["rodada"]] = int(por_rodada.get(jogo["rodada"], 0)) + 1
	executor.verificar(por_time.values().all(func(n: int) -> bool: return n == 14), "cada time joga 14 vezes")
	executor.verificar(pares.size() == 28 and pares.values().all(func(n: int) -> bool: return n == 2), "turno e returno: cada par se enfrenta 2 vezes")
	executor.verificar(por_rodada.size() == 14 and por_rodada.values().all(func(n: int) -> bool: return n == 4), "14 rodadas de 4 jogos")
	executor.igual(liga.jogos[0]["dia"], 35, "primeira rodada no dia 35")
	executor.igual(SistemaLiga.dia_semifinal(liga), 136, "semifinal no dia 136")


func _liga_de_teste() -> Liga:
	var times: Array[String] = ["a", "b", "c", "d", "e", "f", "g", "h"]
	return SistemaLiga.criar_etapa("regional", times, 1, 1, 42)


func _resultado(vencedor: String, perdedor: String, abates_v: int, abates_p: int, duracao: int) -> Dictionary:
	return {"vencedor": vencedor, "azul": vencedor, "abates": {vencedor: abates_v, perdedor: abates_p}, "duracao": duracao, "campeoes": {}}


static func _achar(liga: Liga, x: String, y: String) -> Dictionary:
	for jogo: Dictionary in liga.jogos:
		if (jogo["a"] == x and jogo["b"] == y or jogo["a"] == y and jogo["b"] == x) and (jogo["resultado"] as Dictionary).is_empty():
			return jogo
	return {}


static func _posicao(tabela: Array[Dictionary], id: String) -> int:
	for linha: Dictionary in tabela:
		if linha["id"] == id:
			return linha["posicao"]
	return 0


func teste_tabela_e_desempates() -> void:
	# a e b com 10 pontos; a venceu o confronto direto, mas b tem saldo melhor: confronto direto vem antes.
	var liga: Liga = _liga_de_teste()
	_achar(liga, "a", "b")["resultado"] = _resultado("a", "b", 10, 9, 1800)
	_achar(liga, "b", "c")["resultado"] = _resultado("b", "c", 30, 0, 1800)
	_achar(liga, "a", "d")["resultado"] = _resultado("a", "d", 5, 4, 1800)
	var tabela: Array[Dictionary] = SistemaLiga.tabela(liga)
	executor.igual(tabela[0]["id"], "a", "confronto direto desempata antes do saldo")
	executor.igual(tabela[0]["pontos"], 10, "5 pontos por vitória")
	# e e f com 5 pontos e sem confronto entre eles: saldo igual, vence quem ganha mais rápido.
	var liga2: Liga = _liga_de_teste()
	_achar(liga2, "e", "g")["resultado"] = _resultado("e", "g", 10, 5, 2000)
	_achar(liga2, "f", "h")["resultado"] = _resultado("f", "h", 10, 5, 1500)
	tabela = SistemaLiga.tabela(liga2)
	executor.igual(tabela[0]["id"], "f", "saldo igual: vence quem tem vitórias mais rápidas")
	# Mesmos pontos e saldo diferente: saldo maior na frente.
	_achar(liga2, "e", "h")["resultado"] = _resultado("h", "e", 6, 5, 2400)
	_achar(liga2, "f", "g")["resultado"] = _resultado("g", "f", 13, 2, 2400)
	tabela = SistemaLiga.tabela(liga2)
	executor.verificar(_posicao(tabela, "e") < _posicao(tabela, "f"), "com os mesmos pontos, o saldo maior fica na frente")


func teste_posicao_anterior_forma_e_jogo_da_rodada() -> void:
	var liga: Liga = _liga_de_teste()
	executor.igual(SistemaLiga.ultima_rodada_jogada(liga), 0, "nenhuma rodada jogada")
	var tabela0: Array[Dictionary] = SistemaLiga.tabela(liga)
	var antes0: Dictionary = SistemaLiga.posicoes_anteriores(liga, tabela0)
	executor.verificar(tabela0.all(func(l: Dictionary) -> bool: return antes0[l["id"]] == l["posicao"]), "sem jogos, posição anterior = atual")
	# Joga a rodada 1 inteira com o primeiro de cada jogo vencendo.
	for jogo: Dictionary in liga.jogos.filter(func(j: Dictionary) -> bool: return int(j["rodada"]) == 1):
		jogo["resultado"] = _resultado(jogo["a"], jogo["b"], 10, 5, 1800)
	var tabela1: Array[Dictionary] = SistemaLiga.tabela(liga)
	var antes1: Dictionary = SistemaLiga.posicoes_anteriores(liga, tabela1)
	executor.verificar(tabela1.all(func(l: Dictionary) -> bool: return antes1[l["id"]] == l["posicao"]), "depois só da 1ª rodada, sem setas")
	# Rodada 2: o último colocado vence com folga e sobe.
	var ultimo: String = tabela1[7]["id"]
	for jogo: Dictionary in liga.jogos.filter(func(j: Dictionary) -> bool: return int(j["rodada"]) == 2):
		var vence: String = ultimo if (jogo["a"] == ultimo or jogo["b"] == ultimo) else jogo["a"]
		var perde: String = jogo["b"] if vence == jogo["a"] else jogo["a"]
		jogo["resultado"] = _resultado(vence, perde, 30 if vence == ultimo else 10, 2 if vence == ultimo else 5, 1800)
	var tabela2: Array[Dictionary] = SistemaLiga.tabela(liga)
	var antes2: Dictionary = SistemaLiga.posicoes_anteriores(liga, tabela2)
	executor.igual(antes2[ultimo], 8, "antes da rodada 2 ele era o 8º")
	executor.verificar(_posicao(tabela2, ultimo) < 8, "e subiu na tabela")
	var igual_antes: Array[Dictionary] = SistemaLiga.tabela_antes_da_rodada(liga, 2)
	executor.igual(_posicao(igual_antes, ultimo), 8, "tabela antes da rodada 2 = tabela depois da rodada 1")
	var forma: Dictionary = SistemaLiga.forma(liga)
	executor.igual(forma[ultimo], ["D", "V"], "forma em ordem do mais antigo ao mais recente")
	executor.verificar(forma.values().all(func(f: Array) -> bool: return f.size() == 2), "dois jogos para cada um")
	# Jogo da rodada 3: o de menor soma de posições entre os jogos ainda não jogados.
	var destaque: Dictionary = SistemaLiga.jogo_da_rodada(liga, 3, tabela2)
	executor.verificar(not destaque.is_empty() and int(destaque["rodada"]) == 3, "há um jogo da rodada 3")
	var soma_destaque: int = _posicao(tabela2, destaque["a"]) + _posicao(tabela2, destaque["b"])
	for jogo: Dictionary in liga.jogos.filter(func(j: Dictionary) -> bool: return int(j["rodada"]) == 3):
		executor.verificar(_posicao(tabela2, jogo["a"]) + _posicao(tabela2, jogo["b"]) >= soma_destaque, "nenhum jogo da rodada reúne times mais bem colocados")
	executor.verificar(SistemaLiga.jogo_da_rodada(liga, 2, tabela2).is_empty(), "rodada já jogada não tem jogo da rodada")
	# Forma guarda no máximo 5 jogos.
	for r: int in range(3, 9):
		for jogo: Dictionary in liga.jogos.filter(func(j: Dictionary) -> bool: return int(j["rodada"]) == r):
			jogo["resultado"] = _resultado(jogo["a"], jogo["b"], 10, 5, 1800)
	executor.verificar(SistemaLiga.forma(liga).values().all(func(f: Array) -> bool: return f.size() == 5), "forma com no máximo 5 jogos")


func teste_estado_liga_traz_os_dados_novos() -> void:
	var estado: Dictionary = Jogo.estado_liga()
	executor.verificar(estado["tabela"].all(func(l: Dictionary) -> bool: return l.has("posicao_anterior") and l.has("forma")), "cada linha tem posicao_anterior e forma")
	executor.verificar(estado.has("jogo_da_rodada"), "estado_liga traz o jogo da rodada")
	var jr: Dictionary = estado["jogo_da_rodada"]
	executor.verificar(not jr.is_empty() and jr.has("posicao_a") and jr.has("pontos_b") and int(jr["rodada"]) == int(estado["rodada_atual"]), "jogo da rodada é da próxima rodada, com posição e pontos")


func teste_playoffs_e_colocacao() -> void:
	var liga: Liga = _liga_de_teste()
	var forca: Dictionary = {"a": 8, "b": 7, "c": 6, "d": 5, "e": 4, "f": 3, "g": 2, "h": 1}
	for jogo: Dictionary in liga.jogos:
		var v: String = jogo["a"] if forca[jogo["a"]] > forca[jogo["b"]] else jogo["b"]
		var p: String = jogo["b"] if v == jogo["a"] else jogo["a"]
		jogo["resultado"] = _resultado(v, p, 15, 10, 1900)
	executor.verificar(SistemaLiga.fase_de_pontos_completa(liga), "fase de pontos completa")
	SistemaLiga.iniciar_playoffs(liga, 7)
	executor.igual(liga.series.size(), 2, "duas semifinais")
	var classificados: Array = []
	for serie: Dictionary in liga.series:
		classificados.append_array([serie["a"], serie["b"]])
	classificados.sort()
	executor.igual(classificados, ["a", "b", "c", "d"], "os 4 primeiros vão aos playoffs")
	for serie: Dictionary in liga.series:
		var escolhe: Array[String] = []
		while String(serie["vencedor"]).is_empty():
			escolhe.append(SistemaLiga.escolhe_lado_na_serie(serie))
			var v: String = serie["a"] if forca[serie["a"]] > forca[serie["b"]] else serie["b"]
			var p: String = serie["b"] if v == serie["a"] else serie["a"]
			SistemaLiga.registrar_jogo_serie(serie, _resultado(v, p, 10, 5, 1800))
		executor.igual(escolhe[0], serie["melhor"], "o mais bem colocado escolhe o lado no jogo 1")
		executor.verificar(escolhe[1] != escolhe[0], "depois, alterna")
		executor.igual((serie["jogos"] as Array).size(), 3, "MD5: quem vence 3 leva")
	SistemaLiga.avancar_playoffs(liga)
	executor.igual(liga.series.size(), 3, "final criada depois das semis")
	var final: Dictionary = liga.series[2]
	while String(final["vencedor"]).is_empty():
		SistemaLiga.registrar_jogo_serie(final, _resultado("a" if final["a"] == "a" or final["b"] == "a" else final["a"],
			final["b"] if final["a"] == "a" else final["a"], 10, 5, 1800))
	SistemaLiga.avancar_playoffs(liga)
	executor.igual(liga.fase, "encerrada", "etapa encerrada depois da final")
	executor.igual(liga.classificacao_final.size(), 8, "colocação de 1º a 8º")
	executor.igual(liga.classificacao_final[0], "a", "campeão em 1º")
	executor.igual(liga.classificacao_final.slice(4), ["e", "f", "g", "h"], "fora dos playoffs: ordem da fase de pontos")
	executor.igual(SistemaLiga.ultimos_da_fase_de_pontos(liga, 2), ["g", "h"], "os dois últimos da fase de pontos")


func teste_fearless_da_serie() -> void:
	var serie: Dictionary = {"a": "x", "b": "y", "melhor": "x", "jogos": [], "vitorias": {"x": 0, "y": 0}, "vencedor": ""}
	for jogo: int in range(3):
		var campeoes: Array[String] = []
		for i: int in range(5):
			campeoes.append("c%d_%d" % [jogo, i])
		serie["jogos"].append({"vencedor": "x", "azul": "x", "abates": {}, "duracao": 1, "campeoes": {"x": campeoes, "y": []}})
	var bloqueados: Array[String] = SistemaLiga.usados_na_serie(serie, "x")
	var janela: int = SistemaLiga.jogos_bloqueados_no_fearless()
	if Draft.ids_campeoes().size() < int(Dados.draft()["fearless_completo_a_partir_de"]):
		executor.igual(janela, int(Dados.draft()["fearless_jogos_anteriores"]), "catálogo pequeno: fearless dos últimos jogos")
	else:
		executor.verificar(janela >= 5, "catálogo grande: fearless da série inteira")
	executor.igual(bloqueados.size(), 5 * mini(3, janela), "bloqueia os campeões dos últimos jogos da série")
	executor.verificar(not bloqueados.has("c0_0") or janela >= 3, "o primeiro jogo já não bloqueia com janela de 2")


# --- O seu jogo ---------------------------------------------------------------------------

func teste_dia_de_jogo_e_draft_oficial() -> void:
	_montar_titulares()
	Jogo.avancar_dia(33)
	executor.verificar(not bool(Jogo.proximo_compromisso().get("hoje", true)), "antes da rodada: próximo jogo no futuro")
	executor.igual(int(Jogo.proximo_compromisso()["dias_ate"]), 1, "falta 1 dia")
	Jogo.avancar_dia(1)
	executor.verificar(_sinais.has("dia_de_jogo"), "sinal de dia de jogo")
	var compromisso: Dictionary = Jogo.proximo_compromisso()
	executor.verificar(bool(compromisso.get("hoje", false)), "hoje tem jogo")
	executor.igual(compromisso["formato"], "MD1", "fase de pontos em MD1")
	var r: Dictionary = Jogo.iniciar_draft()
	executor.verificar(r["ok"] and bool(r["estado"]["oficial"]), "draft oficial")
	var lado_rival: String = Draft.outro(r["estado"]["lado_jogador"])
	executor.igual(r["estado"]["times"][lado_rival]["nome"], compromisso["adversario"]["nome"], "o adversário do draft é o da tabela")
	while not Jogo.draft_atual.concluido():
		Jogo.escolher_automatico_no_draft()
	var partida: Dictionary = Jogo.simular_partida_do_draft()["partida"]
	executor.verificar(bool(partida["oficial"]) and not bool(partida["treino"]), "partida oficial")
	var minha_linha: Dictionary = {}
	for linha: Dictionary in Jogo.estado_liga()["tabela"]:
		if linha["id"] == Organizacao.ID_JOGADOR:
			minha_linha = linha
	executor.igual(minha_linha["jogos"], 1, "o resultado entrou na tabela")
	executor.igual(minha_linha["pontos"], 5 if partida["venceu"] else 0, "pontos conforme o resultado")
	var jogados_hoje: int = 0
	for jogo: Dictionary in Jogo.estado_liga()["jogos"]:
		if jogo["dia"] == 35 and jogo["jogado"]:
			jogados_hoje += 1
	executor.igual(jogados_hoje, 4, "os outros 3 jogos da rodada também aconteceram")
	executor.verificar(Jogo.proximo_compromisso().get("hoje", false) == false, "sem jogo pendente depois de jogar")


func teste_pular_o_dia_joga_no_automatico() -> void:
	_montar_titulares()
	Jogo.avancar_dia(34)
	Jogo.avancar_dia(1)
	executor.verificar(_sinais.has("automatico"), "o técnico jogou no automático")
	var linha: Dictionary = Jogo.estado_liga()["tabela"].filter(func(l: Dictionary) -> bool: return l["id"] == Organizacao.ID_JOGADOR)[0]
	executor.igual(linha["jogos"], 1, "o jogo contou")


func teste_sem_cinco_jogadores_perde_por_wo() -> void:
	Jogo.avancar_dia(35)
	var linha: Dictionary = Jogo.estado_liga()["tabela"].filter(func(l: Dictionary) -> bool: return l["id"] == Organizacao.ID_JOGADOR)[0]
	executor.igual(linha["derrotas"], 1, "sem elenco, derrota por W.O.")


func teste_etapa_completa_premios_e_acesso() -> void:
	_montar_titulares()
	var c: Carreira = Jogo.carreira
	var dinheiro_rivais: Dictionary = {}
	Jogo.avancar_dia(141)   # até o dia 142, véspera da final
	for time: Organizacao in c.rivais.values():
		dinheiro_rivais[time.id] = time.dinheiro
	var regional_antes: Array[String] = (c.ligas["regional"] as Liga).times.duplicate()
	var nacional_antes: Array[String] = (c.ligas["nacional"] as Liga).times.duplicate()
	Jogo.avancar_dia(2)
	executor.verificar(_sinais.has("etapa_encerrada"), "etapa encerrada")
	executor.igual(c.campeoes.size(), 2, "campeão e vice das duas ligas registrados")
	var campeao_nacional: Organizacao = c.organizacao_por_id(c.campeoes[1]["campeao"])
	executor.verificar(campeao_nacional.historico.size() == 1 and campeao_nacional.historico[0]["posicao"] == 1, "histórico do campeão")
	var subiram: Array[String] = []
	for id: String in (c.ligas["nacional"] as Liga).times:
		if regional_antes.has(id):
			subiram.append(id)
	executor.igual(subiram.size(), 2, "dois times sobem")
	executor.verificar(subiram.has(c.campeoes[0]["campeao"]) and subiram.has(c.campeoes[0]["vice"]), "sobem o campeão e o vice da regional")
	var caíram: int = (c.ligas["regional"] as Liga).times.filter(func(id: String) -> bool: return nacional_antes.has(id)).size()
	executor.igual(caíram, 2, "dois times caem")
	executor.igual((c.ligas["regional"] as Liga).etapa, 2, "a etapa 2 já está marcada")
	executor.igual((c.ligas["regional"] as Liga).jogos[0]["dia"], 185, "começa no dia 185")
	executor.verificar(c.nivel_liga == c.liga_do_time(Organizacao.ID_JOGADOR), "nível da sua liga atualizado")


func teste_contrato_que_vence_na_etapa_vai_ate_o_fim_dela() -> void:
	var jogador: Jogador = Jogo.carreira.mercado[0]
	jogador.ego = 0
	Jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido * 2, "duracao_meses": 6})
	jogador.contrato.dia_fim = 100
	Jogo.avancar_dia(110)
	executor.verificar(Jogo.carreira.organizacao.jogador_por_id(jogador.id) != null, "dia 111: segue no time durante a etapa")
	Jogo.avancar_dia(50)
	executor.verificar(Jogo.carreira.organizacao.jogador_por_id(jogador.id) == null, "sai na pausa depois da etapa")


# --- Olheiro -----------------------------------------------------------------------------

func teste_olheiro_revela_favoritos() -> void:
	var g: GeradorJogadores = GeradorJogadores.new(5, 0)
	var jogador: Jogador = g.gerar({"posicao": "meio", "qualidade": 60})
	var principal: String = ""
	for id: String in jogador.dominio_campeoes:
		if DominioCampeoes.e_principal(int(jogador.dominio_campeoes[id])):
			principal = id
	jogador.dominio_campeoes[principal] = 97
	jogador.partidas_por_campeao.clear()
	executor.igual(ConhecimentoOlheiro.maestria_estimada(75, jogador, principal), 97, "olheiro bom conhece o campeão principal")
	executor.igual(ConhecimentoOlheiro.maestria_estimada(40, jogador, principal), int(Dados.draft()["olheiro"]["maestria_suposta"]),
		"olheiro fraco não sabe do campeão principal sem partidas oficiais")
	jogador.partidas_por_campeao[principal] = 3
	executor.verificar(ConhecimentoOlheiro.maestria_estimada(40, jogador, principal) > int(Dados.draft()["olheiro"]["maestria_suposta"]),
		"partidas oficiais são públicas: o campeão jogado passa a ser respeitado")
	var cego: Draft = Draft.criar({"id": "x", "nome": "X", "jogadores": {"meio": jogador}, "olheiro": 30},
		{"id": "y", "nome": "Y", "jogadores": {"meio": jogador}, "olheiro": 80}, {}, 1)
	jogador.partidas_por_campeao.clear()
	var visto_cego: float = cego.valor_para("azul", principal, 1.0, ["meio"], "vermelho")
	var visto_real: float = cego.valor_para("azul", principal, 1.0, ["meio"], "azul")
	executor.verificar(absf(visto_cego - visto_real) < 0.0001, "com olheiro 80, o rival enxerga o domínio real")
	var visto_por_cego: float = cego.valor_para("vermelho", principal, 1.0, ["meio"], "azul")
	executor.verificar(visto_por_cego < visto_real, "com olheiro 30, o rival subestima o campeão principal")


# --- Evolução ----------------------------------------------------------------------------

func teste_evolucao_por_idade() -> void:
	var g: GeradorJogadores = GeradorJogadores.new(9, 0)
	var jovem: Jogador = g.gerar({"posicao": "meio", "qualidade": 45, "idade": 18})
	jovem.potencial = 75
	var veterano: Jogador = g.gerar({"posicao": "meio", "qualidade": 60, "idade": 31})
	veterano.potencial = int(veterano.nivel_geral())
	var tecnico: Tecnico = Tecnico.new()
	tecnico.atributos = {"macro": 70, "conhecimento": 70, "olheiro": 50}
	var antes_jovem: float = jovem.nivel_geral()
	var micro_veterano: int = int(veterano.atributos["micro"])
	for mes: int in range(12):
		SistemaEvolucao.evoluir_mes(jovem, tecnico)
		SistemaEvolucao.evoluir_mes(veterano, tecnico)
	executor.verificar(jovem.nivel_geral() - antes_jovem >= 3.0, "jovem com potencial evolui em um ano (+%.1f)" % (jovem.nivel_geral() - antes_jovem))
	executor.verificar(int(veterano.atributos["micro"]) < micro_veterano, "aos 31, o Micro cai")
	var sem_margem: Jogador = g.gerar({"posicao": "topo", "qualidade": 50, "idade": 20})
	sem_margem.potencial = int(sem_margem.nivel_geral())
	var antes: float = sem_margem.nivel_geral()
	for mes: int in range(12):
		SistemaEvolucao.evoluir_mes(sem_margem, tecnico)
	executor.verificar(sem_margem.nivel_geral() - antes < 1.0, "sem margem até o potencial, quase não evolui")


# --- Mercado entre times -------------------------------------------------------------------

func _rival(perfil: String, nivel: String = "") -> Organizacao:
	for time: Organizacao in Jogo.carreira.rivais.values():
		if time.perfil == perfil and (nivel.is_empty() or Jogo.carreira.liga_do_time(time.id) == nivel):
			return time
	return null


func teste_preco_e_disposicao_para_vender() -> void:
	var c: Carreira = Jogo.carreira
	var rico: Organizacao = _rival("rico", "nacional")
	var titular: Jogador = rico.jogador_por_id(str(rico.titulares["meio"]))
	var preco: Dictionary = Transferencias.preco_pedido(c, rico, titular)
	executor.igual(preco["disposicao"], "nao_vende", "time rico não vende titular")
	executor.igual(preco["preco"], titular.contrato.multa_rescisoria, "só pela multa")
	var modesto: Organizacao = _rival("modesto")
	var titular_modesto: Jogador = modesto.jogador_por_id(str(modesto.titulares["meio"]))
	var preco_modesto: Dictionary = Transferencias.preco_pedido(c, modesto, titular_modesto)
	executor.verificar(preco_modesto["disposicao"] != "nao_vende" and preco_modesto["preco"] <= preco_modesto["multa"],
		"time modesto negocia, sem pedir mais que a multa")
	executor.verificar(Transferencias.salario_minimo_para_mudar(titular_modesto) > titular_modesto.contrato.salario,
		"para mudar de time, o jogador quer ganhar mais do que já ganha")


func teste_comprar_jogador_de_rival() -> void:
	var c: Carreira = Jogo.carreira
	c.organizacao.dinheiro = 2000000
	c.organizacao.reputacao = 60.0
	Jogo.avancar_dia(40)   # dia 41: etapa 1, janela fechada
	var modesto: Organizacao = _rival("modesto")
	var alvo: Jogador = modesto.jogador_por_id(str(modesto.titulares.values()[0]))
	var fechado: Dictionary = Jogo.propor_compra(alvo.id, 1, {})
	executor.verificar(not fechado["ok"] and fechado["erros"].has("janela"), "fora da janela não dá")
	Jogo.avancar_dia(115)   # dia 156: pausa do meio do ano, janela aberta
	modesto = _rival("modesto")
	alvo = modesto.jogador_por_id(str(modesto.titulares.values()[0]))
	alvo.ego = 0
	alvo.lealdade = 0.0
	var baixa: Dictionary = Jogo.propor_compra(alvo.id, 1000, {"salario": alvo.contrato.salario * 3})
	executor.verificar(baixa["ok"] and not baixa["aceita"] and baixa["etapa"] == "clube", "oferta baixa: o clube recusa")
	var dinheiro_antes: int = c.organizacao.dinheiro
	var caixa_rival: int = modesto.dinheiro
	var multa: int = alvo.contrato.multa_rescisoria
	var r: Dictionary = Jogo.propor_compra(alvo.id, multa, {"salario": alvo.contrato.salario * 3, "duracao_meses": 12})
	executor.verificar(r["ok"] and r["aceita"], "pela multa e com bom salário, fecha")
	executor.verificar(c.organizacao.jogador_por_id(alvo.id) != null and modesto.jogador_por_id(alvo.id) == null, "o jogador mudou de time")
	executor.igual(c.organizacao.dinheiro, dinheiro_antes - multa, "você pagou a multa")
	executor.igual(modesto.dinheiro, caixa_rival + multa, "o rival recebeu")


func teste_propostas_pelo_seu_jogador() -> void:
	_montar_titulares()
	var c: Carreira = Jogo.carreira
	var rico: Organizacao = _rival("rico")
	rico.dinheiro = 5000000
	var meu: Jogador = c.organizacao.jogador_por_id(str(c.organizacao.titulares["meio"]))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	c.bloqueios_proposta.clear()
	meu.contrato.multa_rescisoria = roundi(Transferencias.valor_mercado(meu, c.dia) * 1.5)
	var proposta: Dictionary = Transferencias.criar_proposta(c, rico, meu, 1000, meu.contrato.salario * 2, rng)
	executor.verificar(not proposta.is_empty() and c.propostas.size() == 1, "proposta registrada")
	executor.verificar(bool(proposta["pela_multa"]), "time rico com caixa paga a multa")
	var recusa: Dictionary = Jogo.responder_proposta(proposta["id"], "recusar")
	executor.verificar(not recusa["ok"], "pela multa não dá para recusar")
	var igualou: Dictionary = Jogo.responder_proposta(proposta["id"], "igualar")
	executor.verificar(igualou["ok"] and igualou["resultado"] == "ficou", "igualar segura o jogador")
	executor.igual(meu.contrato.salario, int(proposta["salario"]), "agora ganha o salário oferecido")
	executor.verificar(Transferencias.criar_proposta(c, rico, meu, 1000, meu.contrato.salario * 2, rng).is_empty(),
		"depois de uma proposta, o rival dá um tempo antes de insistir")
	c.bloqueios_proposta.clear()
	var outra: Dictionary = Transferencias.criar_proposta(c, rico, meu, 1000, meu.contrato.salario * 2, rng)
	meu.lealdade = 0.0
	var dinheiro_antes: int = c.organizacao.dinheiro
	var venda: Dictionary = Jogo.responder_proposta(outra["id"], "aceitar")
	executor.verificar(venda["ok"] and venda["resultado"] == "vendido", "aceitar vende")
	executor.verificar(rico.jogador_por_id(meu.id) != null, "o jogador foi para o rival")
	executor.igual(c.organizacao.dinheiro, dinheiro_antes + int(outra["valor"]), "o dinheiro entrou")


func teste_rival_com_vaga_contrata_na_janela() -> void:
	var c: Carreira = Jogo.carreira
	var time: Organizacao = _rival("estavel", "regional")
	var saiu: Jogador = time.jogador_por_id(str(time.titulares["suporte"]))
	GestaoRivais.liberar_jogador(c, time, saiu, "dispensado")
	for jogador: Jogador in time.elenco.duplicate():
		if jogador.posicao_principal == "suporte":
			GestaoRivais.liberar_jogador(c, time, jogador, "dispensado")
	time.dinheiro = 300000
	var g: GeradorJogadores = GeradorJogadores.new(91, c.contador_jogadores)
	var opcao: Jogador = g.gerar({"posicao": "suporte", "qualidade": 50, "idade": 23})
	opcao.ego = 0
	opcao.salario_pedido = 1000
	c.mercado.append(opcao)
	c.contador_jogadores = g.contador()
	var contratou: bool = false
	for tentativa: int in range(12):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = tentativa
		Transferencias._agir(c, time, rng)
		if time.elenco.any(func(j: Jogador) -> bool: return j.posicao_principal == "suporte"):
			contratou = true
			break
	executor.verificar(contratou, "um time sem suporte vai ao mercado e contrata um")
	executor.verificar(c.transferencias.any(func(n: Dictionary) -> bool: return n["para"] == time.id), "a contratação vira notícia")


func teste_save_preserva_a_liga() -> void:
	_montar_titulares()
	Jogo.avancar_dia(42)
	var antes: Dictionary = Jogo.estado_liga()
	var rival_id: String = Jogo.carreira.rivais.keys()[3]
	var elenco_antes: int = Jogo.carreira.rivais[rival_id].elenco.size()
	Jogo.salvar()
	Jogo.carregar(Jogo.slot_atual)
	var depois: Dictionary = Jogo.estado_liga()
	executor.igual(depois["tabela"], antes["tabela"], "tabela igual depois de carregar")
	executor.igual(depois["jogos"], antes["jogos"], "jogos iguais depois de carregar")
	executor.igual(Jogo.carreira.rivais[rival_id].elenco.size(), elenco_antes, "elenco do rival preservado")
	executor.igual(Jogo.carreira.rivais.size(), 15, "15 rivais depois de carregar")


func teste_experiencia_da_estabilidade() -> void:
	var regras: Dictionary = Dados.partida()["simulacao"]
	var g: GeradorJogadores = GeradorJogadores.new(3, 0)
	var novato: Jogador = g.gerar({"posicao": "meio", "qualidade": 55})
	var veterano: Jogador = g.gerar({"posicao": "meio", "qualidade": 55})
	novato.atributos["mental"] = 50
	veterano.atributos["mental"] = 50
	novato.experiencia = 0
	veterano.experiencia = 999
	var ruim_novato: float = SimuladorPartida.forma_do_dia(novato, -2.0, false, regras)
	var ruim_veterano: float = SimuladorPartida.forma_do_dia(veterano, -2.0, false, regras)
	executor.verificar(ruim_veterano > ruim_novato, "no mesmo dia ruim, o veterano cai menos")
	var bom_novato: float = SimuladorPartida.forma_do_dia(novato, 2.0, false, regras)
	var bom_veterano: float = SimuladorPartida.forma_do_dia(veterano, 2.0, false, regras)
	executor.verificar(bom_novato > bom_veterano, "e no dia bom, o novato rende mais: experiência é estabilidade, não bônus")
	executor.verificar(SimuladorPartida.forma_do_dia(novato, -2.0, true, regras) < ruim_novato, "em jogo decisivo, o dia ruim do novato pesa mais")
	executor.verificar(is_equal_approx(SimuladorPartida.forma_do_dia(veterano, -2.0, true, regras), ruim_veterano), "o veterano não sente o jogo decisivo")
	executor.verificar(is_equal_approx(SimuladorPartida.forma_do_dia(novato, 2.0, true, regras), bom_novato), "o dia bom não muda no jogo decisivo")
	# Em média, numa final, o novato perde pouco (o GDD limita o efeito da experiência a uns 4%).
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var soma: float = 0.0
	for i: int in range(4000):
		soma += SimuladorPartida.forma_do_dia(novato, rng.randfn(0.0, 1.0), true, regras)
	var media: float = soma / 4000.0
	executor.verificar(media < 1.0 and media > 0.96, "na final, o novato rende %.1f%% a menos em média" % ((1.0 - media) * 100.0))


func teste_rival_busca_agente_livre_todo_mes() -> void:
	var c: Carreira = Jogo.carreira
	var time: Organizacao = _rival("modesto", "regional")
	time.dinheiro = 500000
	time.ultima_posicao = 8
	time.etapas_ruins = 1
	var g: GeradorJogadores = GeradorJogadores.new(77, c.contador_jogadores)
	var craques: Array[Jogador] = []
	for posicao: String in Jogador.POSICOES:
		var craque: Jogador = g.gerar({"posicao": posicao, "qualidade": 75, "idade": 24})
		craque.ego = 0
		craque.salario_pedido = 500
		c.mercado.append(craque)
		craques.append(craque)
	c.contador_jogadores = g.contador()
	var contratou: bool = false
	for dia: int in [61, 91, 121, 241, 271]:
		c.dia = dia
		Transferencias.busca_mensal(c, time)
		if craques.any(func(j: Jogador) -> bool: return time.jogador_por_id(j.id) != null):
			contratou = true
			break
	executor.verificar(contratou, "fora da janela, o rival com dinheiro contrata um agente livre bem melhor")
	var no_mes: int = time.elenco.filter(func(j: Jogador) -> bool: return craques.has(j)).size()
	executor.igual(no_mes, 1, "no máximo um por fase do calendário")
	c.dia = 1

