extends RefCounted
## Testes da agenda, do treino, da energia, das indisposições, da convivência (satisfação, ego e lealdade) e dos
## ajustes da IA de draft de 03/12 (histórico recente, olheiro em degraus e proteção dos próprios favoritos).

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "facil"})


## Contrata `quantidade` agentes livres (os mais baratos que aceitarem) e escala os 5 primeiros por posição.
func _montar_elenco(quantidade: int = 7) -> Array[Jogador]:
	var c: Carreira = Jogo.carreira
	var contratados: Array[Jogador] = []
	var opcoes: Array = c.mercado.duplicate()
	opcoes.sort_custom(func(a: Jogador, b: Jogador) -> bool: return a.salario_pedido < b.salario_pedido)
	for jogador: Jogador in opcoes:
		if contratados.size() >= quantidade:
			break
		jogador.ego = 10
		jogador.aposentadoria_anunciada = false
		var resposta: Dictionary = Jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido * 2, "duracao_meses": 12})
		if resposta.get("aceita", false):
			contratados.append(jogador)
	var titulares: Dictionary = {}
	var usados: Array[String] = []
	for posicao: String in Jogador.POSICOES:
		for jogador: Jogador in contratados:
			if not usados.has(jogador.id):
				titulares[posicao] = jogador.id
				usados.append(jogador.id)
				break
	Jogo.definir_titulares(titulares)
	return contratados


func _dia_sem_jogo() -> void:
	Jogo.carreira.dia = 2  # pré-temporada: nenhum jogo oficial


# --- Agenda -------------------------------------------------------------------------------------

func teste_agenda_comeca_vazia_e_so_o_tecnico_preenche() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	var time: Organizacao = Jogo.carreira.organizacao
	time.tecnico = null
	time.agenda = {}
	var agenda: Dictionary = Jogo.agenda()
	executor.igual(agenda["modelo"], "vazia", "a carreira começa com a agenda vazia")
	executor.igual(agenda["jogadores"][0]["turnos"], SistemaTreino.semana_vazia(), "14 turnos sem nada marcado")
	executor.verificar(not agenda["tecnico_monta"], "sem técnico, ninguém monta a semana")
	executor.verificar(Jogo.definir_agenda("do_tecnico").get("erros", {}).has("modelo"), "sem técnico não há modelo do técnico")
	var dinheiro: int = time.dinheiro
	_dia_sem_jogo()
	for i: int in range(6):
		Jogo.carreira.dia += 1
		SistemaTreino.processar_dia(Jogo.carreira)
	executor.igual(int(SistemaTreino.estado(elenco[0])["carga"]), 0, "agenda vazia: ninguém treina")
	executor.igual(time.dinheiro, dinheiro, "agenda vazia não custa nada")
	var contratou: bool = false
	for candidato: Dictionary in Jogo.listar_candidatos_tecnico():
		if Jogo.contratar_tecnico(candidato["id"], 12).get("ok", false):
			contratou = true
			break
	if contratou:
		executor.igual(Jogo.agenda()["modelo"], "do_tecnico", "o técnico contratado monta a semana vazia")
		var turnos: Array = Jogo.agenda()["jogadores"][0]["turnos"]
		executor.verificar(turnos.has("x1") and not turnos.has("relaxar"), "o plano do técnico treina e não gasta dinheiro")
	else:
		executor.verificar(true, "nenhum candidato a técnico disponível neste mundo")


func teste_definir_agenda_valida() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	executor.verificar(not Jogo.definir_agenda("inexistente").get("ok", false), "modelo desconhecido é recusado")
	executor.verificar(not Jogo.definir_agenda(["x1"]).get("ok", false), "semana com menos de 14 turnos é recusada")
	var semana: Array = []
	for i: int in range(14):
		semana.append("x1" if i % 2 == 0 else "descanso")
	executor.verificar(Jogo.definir_agenda("intenso", {elenco[0].id: semana}).get("ok", false), "modelo e semana própria")
	executor.igual(SistemaTreino.turnos_da_semana(Jogo.carreira.organizacao, elenco[0]), semana, "o jogador usa a semana dele")
	executor.igual(SistemaTreino.turnos_da_semana(Jogo.carreira.organizacao, elenco[1]), SistemaTreino.modelos()["intenso"], "os outros usam o modelo")
	Jogo.copiar_agenda(elenco[0].id, [elenco[1].id])
	executor.igual(SistemaTreino.turnos_da_semana(Jogo.carreira.organizacao, elenco[1]), semana, "copiar a semana de um para outro")
	Jogo.definir_agenda(null, {elenco[0].id: null})
	executor.igual(SistemaTreino.turnos_da_semana(Jogo.carreira.organizacao, elenco[0]), SistemaTreino.modelos()["intenso"], "null volta ao modelo")


func teste_prever_agenda_nao_grava_nada() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	_dia_sem_jogo()
	var avisos: Array = []
	var ouvir: Callable = func() -> void: avisos.append(true)
	Eventos.agenda_mudou.connect(ouvir)
	var antes: Dictionary = Jogo.carreira.organizacao.agenda.duplicate(true)
	var energia: float = elenco[0].energia
	var dia: int = Jogo.carreira.dia
	var vazia: Array = Jogo.previsao_semana()
	var r: Dictionary = Jogo.prever_agenda("intenso")
	executor.verificar(r.get("ok", false), "previsão de um rascunho")
	executor.igual(r["previsao"].size(), vazia.size(), "uma linha por jogador")
	executor.verificar(r["previsao"][0]["turnos_de_treino"] > vazia[0]["turnos_de_treino"], "o rascunho intenso treina mais que a semana vazia")
	executor.verificar(r["previsao"][0]["energia"] < vazia[0]["energia"], "e cansa mais")
	executor.igual(Jogo.carreira.organizacao.agenda, antes, "a agenda aplicada não muda")
	executor.igual(elenco[0].energia, energia, "ninguém gasta energia")
	executor.igual(Jogo.carreira.dia, dia, "o tempo não passa")
	executor.verificar(avisos.is_empty(), "agenda_mudou não é emitido")
	var semana: Array = []
	for i: int in range(14):
		semana.append("x1")
	var so_um: Dictionary = Jogo.prever_agenda(null, {elenco[1].id: semana})
	var linha: Dictionary = so_um["previsao"].filter(func(l: Dictionary) -> bool: return l["id"] == elenco[1].id)[0]
	executor.igual(linha["turnos_de_treino"], 14, "semana própria só no rascunho")
	executor.verificar(not Jogo.prever_agenda("inexistente").get("ok", false), "rascunho inválido devolve o erro de definir_agenda")
	executor.verificar(Jogo.prever_agenda()["previsao"] == Jogo.previsao_semana(), "sem parâmetros é a agenda aplicada")
	Eventos.agenda_mudou.disconnect(ouvir)


func teste_x1_treina_campeao_e_cansa() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var campeao: String = ""
	for id: String in jogador.dominio_campeoes:
		if int(jogador.dominio_campeoes[id]) < 60:
			campeao = id
			break
	jogador.dominio_campeoes[campeao] = 50
	executor.verificar(Jogo.escolher_campeoes_x1(jogador.id, campeao).get("ok", false), "campeão do X1 escolhido")
	jogador.energia = 100.0
	var time: Organizacao = Jogo.carreira.organizacao
	for i: int in range(20):
		SistemaTreino.estado(jogador)["contagem"] = {}
		SistemaTreino.aplicar_atividade(time, jogador, "x1", 10, 1.0)
		jogador.energia = 100.0
	executor.verificar(int(jogador.dominio_campeoes[campeao]) >= 58, "20 turnos de X1 sobem a maestria (%d)" % int(jogador.dominio_campeoes[campeao]))
	SistemaTreino.aplicar_atividade(time, jogador, "x1", 10, 1.0)
	executor.verificar(jogador.energia < 100.0, "X1 gasta energia")
	var antes: float = jogador.energia
	SistemaTreino.aplicar_atividade(time, jogador, "descanso", 10, 1.0)
	executor.verificar(jogador.energia > antes, "descanso recupera")


func teste_monotonia_e_cansaco_rendem_menos() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var st: Dictionary = SistemaTreino.estado(jogador)
	jogador.energia = 90.0
	jogador.satisfacao = 60.0
	st["contagem"] = {"x1": 3}
	executor.igual(SistemaTreino.rendimento_do_treino(jogador, "x1", 10), 1.0, "sem monotonia rende tudo")
	st["contagem"] = {"x1": 6}
	executor.igual(SistemaTreino.rendimento_do_treino(jogador, "x1", 10), 0.5, "do 6º turno igual em diante rende metade")
	st["contagem"] = {}
	jogador.energia = 30.0
	executor.igual(SistemaTreino.rendimento_do_treino(jogador, "x1", 10), 0.5, "cansado rende metade")


func teste_relaxar_custa_e_recupera_mais_que_descanso() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var time: Organizacao = Jogo.carreira.organizacao
	jogador.energia = 50.0
	SistemaTreino.aplicar_atividade(time, jogador, "descanso", 10, 1.0)
	var descanso: float = jogador.energia - 50.0
	jogador.energia = 50.0
	var custo: int = SistemaTreino.aplicar_atividade(time, jogador, "relaxar", 10, 1.0)
	executor.verificar(jogador.energia - 50.0 > descanso, "relaxar recupera mais que descansar")
	executor.igual(custo, 60, "relaxar custa R$ 60 por turno")


func teste_dia_de_jogo_ninguem_treina() -> void:
	_montar_elenco(5)
	var c: Carreira = Jogo.carreira
	var liga: Liga = c.ligas[c.liga_do_time(Organizacao.ID_JOGADOR)]
	var dia_jogo: int = 0
	for jogo: Dictionary in liga.jogos:
		if jogo["a"] == Organizacao.ID_JOGADOR or jogo["b"] == Organizacao.ID_JOGADOR:
			dia_jogo = int(jogo["dia"])
			break
	c.dia = dia_jogo
	Jogo.definir_agenda("intenso")
	SistemaTreino.processar_dia(c)
	for jogador: Jogador in c.organizacao.elenco:
		executor.igual(int(SistemaTreino.estado(jogador)["carga"]), 0, "%s não treinou no dia de jogo" % jogador.apelido)


# --- Indisposição ----------------------------------------------------------------------------

func teste_titular_indisposto_da_lugar_ao_reserva_e_volta() -> void:
	var elenco: Array[Jogador] = _montar_elenco(7)
	var time: Organizacao = Jogo.carreira.organizacao
	var c: Carreira = Jogo.carreira
	c.dia = 20
	var posicao: String = "meio"
	var titular: Jogador = time.jogador_por_id(str(time.titulares[posicao]))
	SistemaTreino.estado(titular)["indisposto_ate"] = 22
	var trocas: Array[Dictionary] = SistemaTreino.substituir_indispostos(time, 20)
	executor.igual(trocas.size(), 1, "uma troca")
	executor.verificar(str(time.titulares[posicao]) != titular.id, "o reserva entrou")
	c.dia = 23
	SistemaTreino.processar_dia(c)
	executor.igual(str(time.titulares[posicao]), titular.id, "o titular volta quando melhora")
	executor.verificar(elenco.size() == 7, "elenco de 7")


func teste_escalacao_prevista_do_proximo_jogo() -> void:
	_montar_elenco(7)
	var c: Carreira = Jogo.carreira
	var time: Organizacao = c.organizacao
	var proximo: Dictionary = Jogo.proximo_compromisso()
	executor.verificar(proximo.has("escalacao"), "o próximo compromisso traz a escalação")
	executor.igual(proximo["escalacao"]["substituicoes"].size(), 0, "todos bem: nenhuma troca")
	var dia_jogo: int = int(proximo["dia"])
	var titular: Jogador = time.jogador_por_id(str(time.titulares["meio"]))
	SistemaTreino.estado(titular)["indisposto_ate"] = dia_jogo
	SistemaTreino.estado(titular)["motivo"] = "gripe"
	var titulares_antes: Dictionary = time.titulares.duplicate()
	var esc: Dictionary = Jogo.proximo_compromisso()["escalacao"]
	executor.igual(time.titulares, titulares_antes, "prever não muda os titulares")
	executor.igual(c.dia, Jogo.carreira.dia, "nem o dia")
	executor.igual(esc["indispostos"].size(), 1, "um indisposto")
	executor.igual(esc["indispostos"][0]["motivo"], "gripe", "com o motivo")
	executor.igual(esc["indispostos"][0]["volta_no_dia"], dia_jogo + 1, "e quando volta")
	executor.verificar(esc["indispostos"][0]["titular"], "é titular")
	executor.igual(esc["substituicoes"].size(), 1, "uma troca prevista")
	executor.igual(esc["substituicoes"][0]["posicao"], "meio", "no meio")
	executor.igual(esc["substituicoes"][0]["saiu"]["jogador_id"], titular.id, "sai o indisposto")
	var entra: String = str(esc["substituicoes"][0]["entrou"]["jogador_id"])
	executor.verificar(not titulares_antes.values().has(entra), "entra um reserva")
	executor.igual(esc["wo"], false, "sem W.O.")
	# No dia do jogo, a troca real é a prevista; depois de feita, a previsão continua mostrando a mesma troca.
	c.dia = dia_jogo
	esc = Jogo.proximo_compromisso()["escalacao"]
	GestaoLiga._preparar_time_do_jogador(c, time)
	executor.igual(str(time.titulares["meio"]), entra, "a troca real é a prevista")
	esc = Jogo.proximo_compromisso()["escalacao"]
	executor.igual(esc["substituicoes"].size(), 1, "confirmada, segue na lista")
	executor.igual(esc["substituicoes"][0]["saiu"]["jogador_id"], titular.id, "com quem saiu")
	# Fora do dia, ele melhorou: nenhuma troca no jogo seguinte.
	executor.igual(GestaoLiga.escalacao_do_jogo(c, time, dia_jogo + 7)["substituicoes"].size(), 0, "recuperado no jogo seguinte")


func teste_sem_cinco_disponiveis_nao_entra_no_draft() -> void:
	_montar_elenco(5)
	var c: Carreira = Jogo.carreira
	var liga: Liga = c.ligas[c.liga_do_time(Organizacao.ID_JOGADOR)]
	for jogo: Dictionary in liga.jogos:
		if jogo["a"] == Organizacao.ID_JOGADOR or jogo["b"] == Organizacao.ID_JOGADOR:
			c.dia = int(jogo["dia"])
			break
	SistemaTreino.estado(c.organizacao.elenco[0])["indisposto_ate"] = c.dia + 3
	var resposta: Dictionary = Jogo.iniciar_draft()
	executor.verificar(resposta.get("erros", {}).has("titulares"), "sem 5 disponíveis o draft oficial não começa")


func teste_chance_de_indisposicao_sobe_com_cansaco_e_carga() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	jogador.energia = 100.0
	SistemaTreino.estado(jogador)["carga_anterior"] = 8
	var descansado: float = SistemaTreino.chance_indisposicao(jogador)
	jogador.energia = 10.0
	SistemaTreino.estado(jogador)["carga_anterior"] = 12
	executor.verificar(SistemaTreino.chance_indisposicao(jogador) > descansado * 5, "cansado e sobrecarregado adoece muito mais")


# --- Satisfação, ego e lealdade -----------------------------------------------------------------

func teste_carga_irrita_mais_quem_tem_ego_alto() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	var time: Organizacao = Jogo.carreira.organizacao
	var calmo: Jogador = elenco[0]
	var estrela: Jogador = elenco[1]
	calmo.ego = 20
	estrela.ego = 80
	for jogador: Jogador in [calmo, estrela]:
		jogador.satisfacao = 60.0
		SistemaTreino.estado(jogador)["carga"] = 12
	time.capitao_id = ""
	SistemaTreino._fechar_semana(Jogo.carreira, time, 7, [] as Array[Dictionary])
	executor.verificar(calmo.satisfacao < 60.0, "carga acima de 8 turnos irrita")
	executor.verificar(estrela.satisfacao < calmo.satisfacao, "ego alto irrita mais")


func teste_insatisfeito_recusa_treinar() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	jogador.satisfacao = 5.0
	Jogo.definir_agenda("intenso")
	_dia_sem_jogo()
	SistemaTreino.processar_dia(Jogo.carreira)
	executor.igual(int(SistemaTreino.estado(jogador)["carga"]), 0, "abaixo de 10 de satisfação não treina")


func teste_conversas() -> void:
	var elenco: Array[Jogador] = _montar_elenco(6)
	var jogador: Jogador = elenco[0]
	jogador.satisfacao = 50.0
	executor.verificar(Jogo.conversar(jogador.id, "elogiar").get("ok", false), "elogio")
	executor.verificar(jogador.satisfacao > 54.0, "elogio sobe a satisfação")
	executor.verificar(Jogo.conversar(jogador.id, "cobrar").get("erros", {}).has("jogador"), "uma conversa a cada 14 dias")
	var reserva: Jogador = elenco[5]
	executor.verificar(not Jogo.carreira.organizacao.eh_titular(reserva.id), "o sexto é reserva")
	executor.verificar(Jogo.conversar(elenco[1].id, "prometer").get("erros", {}).has("tipo"), "titular não recebe promessa")
	reserva.satisfacao = 50.0
	executor.verificar(Jogo.conversar(reserva.id, "prometer").get("ok", false), "promessa ao reserva")
	executor.verificar(reserva.satisfacao > 56.0, "a promessa anima na hora")
	# Três jogos sem ele: promessa quebrada no fim do prazo.
	for i: int in range(3):
		SistemaTreino.resultado_oficial(Jogo.carreira, true)
	var avisos: Array[Dictionary] = []
	SistemaTreino._conferir_promessa(reserva, Jogo.carreira.dia + 61, avisos)
	executor.verificar(avisos.any(func(a: Dictionary) -> bool: return a["sinal"] == "promessa_quebrada"), "promessa quebrada")


func teste_premio_confraternizacao_e_capitao() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	var jogador: Jogador = elenco[0]
	jogador.satisfacao = 50.0
	var lealdade: float = jogador.lealdade
	executor.verificar(Jogo.dar_premio(jogador.id, jogador.contrato.salario / 2).get("ok", false), "prêmio pago")
	executor.verificar(jogador.satisfacao >= 55.0 and jogador.lealdade > lealdade, "prêmio sobe satisfação e lealdade")
	executor.verificar(not Jogo.dar_premio(jogador.id, 100).get("ok", false), "um prêmio por mês")
	var festa: Dictionary = Jogo.agenda()["confraternizacao"]
	executor.igual(festa["custo"], int(SistemaTreino.regras()["confraternizacao"]["custo"]), "a agenda mostra o custo da confraternização")
	executor.verificar(festa["disponivel"] and festa["dinheiro_suficiente"], "disponível antes de acontecer")
	var antes: float = elenco[1].satisfacao
	executor.verificar(Jogo.confraternizar().get("ok", false), "confraternização")
	executor.verificar(not Jogo.agenda()["confraternizacao"]["disponivel"], "depois dela, indisponível até o mês seguinte")
	executor.verificar(elenco[1].satisfacao > antes, "todos ficam mais satisfeitos")
	executor.verificar(not Jogo.confraternizar().get("ok", false), "uma por mês")
	elenco[2].ego = 20
	elenco[2].atributos["mental"] = 70
	Jogo.definir_capitao(elenco[2].id)
	executor.verificar(SistemaTreino.capitao_bom(Jogo.carreira.organizacao), "capitão calmo e de Mental alto")
	elenco[3].satisfacao = 50.0
	SistemaTreino.mudar_satisfacao(Jogo.carreira.organizacao, elenco[3], -10.0)
	executor.igual(snappedf(elenco[3].satisfacao, 0.01), 42.0, "com capitão bom as quedas são 20% menores")


func teste_ego_cresce_com_o_palco() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	jogador.ego = 50
	SistemaTreino.estado(jogador)["ego_frac"] = 0.0
	SistemaTreino.mudar_ego(Jogo.carreira, jogador, 2.0)
	executor.igual(jogador.ego, 51, "na regional, +2 de ego vira +1")
	SistemaTreino.mudar_ego(Jogo.carreira, jogador, -2.0)
	executor.igual(jogador.ego, 49, "as descidas não mudam")


func teste_lealdade_segura_contra_rival() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var rival: Organizacao = Jogo.carreira.rivais.values()[0]
	jogador.satisfacao = 70.0
	jogador.lealdade = 0.0
	var salario: int = int(jogador.contrato.salario * 1.3)
	jogador.lealdade = 100.0
	executor.verificar(not Transferencias.atleta_aceita(jogador, rival, salario), "lealdade 100: 30% de aumento não basta (exige 60%)")


func teste_tecnico_treina_fora_de_jogo() -> void:
	_montar_elenco(5)
	var time: Organizacao = Jogo.carreira.organizacao
	var contratou: bool = false
	for candidato: Dictionary in Jogo.listar_candidatos_tecnico():
		contratou = Jogo.contratar_tecnico(candidato["id"], 12).get("ok", false)
		if contratou:
			break
	if time.tecnico == null:
		time.tecnico = Tecnico.new()
		time.tecnico.atributos = {"macro": 50, "conhecimento": 50, "olheiro": 40}
	time.tecnico.atributos["olheiro"] = 40
	Jogo.carreira.dia = 5
	var resposta: Dictionary = Jogo.treinar_tecnico("olheiro", 7)
	executor.verificar(resposta.get("ok", false), "técnico treina na pré-temporada")
	executor.verificar(SistemaTreino.fator_tecnico_do_time(time, 6) < SistemaEvolucao.fator_tecnico(time.tecnico), "o time treina pior sem ele")
	Jogo.carreira.dia = 13
	SistemaTreino._conferir_tecnico_treinando(Jogo.carreira, time, 13, [] as Array[Dictionary])
	executor.igual(int(time.tecnico.atributos["olheiro"]), 41, "volta com +1")


func teste_cursos_do_tecnico_dizem_custo_e_motivo() -> void:
	_montar_elenco(5)
	var time: Organizacao = Jogo.carreira.organizacao
	time.tecnico = null
	executor.igual(Jogo.cursos_do_tecnico()[0]["motivo"], "sem_tecnico", "sem técnico não há curso")
	time.tecnico = Tecnico.new()
	time.tecnico.atributos = {"macro": 50, "conhecimento": 50, "olheiro": 40}
	Jogo.carreira.dia = 5
	time.dinheiro = 1000000
	var cursos: Array[Dictionary] = Jogo.cursos_do_tecnico()
	executor.igual(cursos.size(), 2, "cursos de 7 e 14 dias")
	executor.igual(cursos[0]["motivo"], "", "na pré-temporada pode")
	var caixa: int = time.dinheiro
	var r: Dictionary = Jogo.treinar_tecnico("olheiro", int(cursos[0]["dias"]))
	executor.igual(caixa - time.dinheiro, int(cursos[0]["custo"]), "o custo mostrado é o cobrado")
	executor.igual(int(r["ganho"]), int(cursos[0]["ganhos"]["olheiro"]), "o ganho mostrado é o recebido")
	executor.igual(Jogo.cursos_do_tecnico()[0]["motivo"], "ja_treinando", "fora treinando, não abre outro")


func teste_treino_do_dia_conta_o_que_aconteceu() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	_dia_sem_jogo()
	var semana: Array = []
	for i: int in range(14):
		semana.append("x1" if i % 2 == 0 else "")
	Jogo.definir_agenda(null, {elenco[0].id: semana})
	elenco[0].progresso["micro"] = 0.9999
	var micro: int = int(elenco[0].atributos["micro"])
	Jogo.avancar_dia()
	var dia: Dictionary = Jogo.treino_do_dia().filter(func(l: Dictionary) -> bool: return l["id"] == elenco[0].id)[0]
	executor.igual(dia["turnos"].size(), 2, "manhã e tarde")
	executor.igual(dia["turnos"][0]["atividade"], "x1", "x1 de manhã")
	executor.verificar(float(dia["turnos"][0]["ganhos"].get("micro", 0.0)) > 0.0, "com ganho de Micro")
	executor.igual(dia["turnos"][1]["atividade"], "descanso", "tarde livre")
	executor.verificar(dia["subiu"].has("micro") and int(elenco[0].atributos["micro"]) == micro + 1, "avisa o ponto inteiro que subiu")
	executor.verificar(not Jogo.carreira.para_dicionario().has("treino_do_dia"), "não pesa no save")


func teste_previsao_traz_curva_e_ganhos() -> void:
	var elenco: Array[Jogador] = _montar_elenco(5)
	_dia_sem_jogo()
	var forte: Dictionary = Jogo.prever_agenda("intenso")["previsao"][0]
	var vazia: Dictionary = Jogo.previsao_semana()[0]
	executor.igual(forte["curva"].size(), 15, "hoje e dois pontos por dia")
	executor.igual(forte["curva"][0], snappedf(elenco[0].energia, 0.1), "começa na energia de hoje")
	executor.igual(forte["curva"][14], forte["energia"], "termina na energia prevista")
	executor.verificar(forte["ganhos"]["micro"] > 0.0, "a semana intensa rende Micro")
	executor.igual(float(vazia["ganhos"].get("micro", 0.0)), 0.0, "a semana vazia não rende")
	elenco[0].energia = 20.0
	executor.verificar(int(Jogo.prever_agenda("intenso")["previsao"][0]["pela_metade"]) > 0, "cansado, os turnos rendem metade")


func teste_maestria_desgasta_ate_60() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var campeao: String = jogador.dominio_campeoes.keys()[0]
	jogador.dominio_campeoes[campeao] = 81
	var st: Dictionary = SistemaTreino.estado(jogador)
	st["uso_campeao"][campeao] = 10
	var avisos: Array[Dictionary] = []
	SistemaTreino._desgastar_maestria(jogador, 50, avisos)
	executor.igual(int(jogador.dominio_campeoes[campeao]), 81, "até 45 dias sem uso não desgasta")
	SistemaTreino._desgastar_maestria(jogador, 60, avisos)
	SistemaTreino._desgastar_maestria(jogador, 67, avisos)
	executor.igual(int(jogador.dominio_campeoes[campeao]), 79, "depois, 1 por semana")
	executor.verificar(avisos.any(func(a: Dictionary) -> bool: return a["sinal"] == "maestria_mudou_de_faixa"), "Main virou Conhecido")
	jogador.dominio_campeoes[campeao] = 80
	for semana: int in range(40):
		SistemaTreino._desgastar_maestria(jogador, 70 + semana * 7, avisos)
	executor.verificar(int(jogador.dominio_campeoes[campeao]) >= 60, "nunca abaixo de 60 por desgaste")


# --- IA de draft -------------------------------------------------------------------------------

func teste_historico_recente_pesa_mais() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var campeao: String = ""
	for id: String in jogador.dominio_campeoes:
		if int(jogador.dominio_campeoes[id]) < 60:
			campeao = id
			break
	jogador.partidas_por_campeao[campeao] = 3
	SistemaTreino.estado(jogador)["jogos_campeao"][campeao] = [10, 11, 12]
	var recente: int = ConhecimentoOlheiro.maestria_estimada(0, jogador, campeao, 30)
	var antigo: int = ConhecimentoOlheiro.maestria_estimada(0, jogador, campeao, 400)
	executor.verificar(recente > antigo and antigo > int(ConhecimentoOlheiro.regras()["maestria_suposta"]),
		"jogos recentes pesam mais (%d recente, %d antigo)" % [recente, antigo])


func teste_olheiro_em_degraus() -> void:
	var jogador: Jogador = _montar_elenco(5)[0]
	var mains: Array[String] = []
	for id: String in jogador.dominio_campeoes.keys().slice(0, 40):
		jogador.dominio_campeoes[id] = 90
		mains.append(id)
	var conta: Callable = func(olheiro: int) -> int:
		var achados: int = 0
		for id: String in mains:
			if ConhecimentoOlheiro.maestria_estimada(olheiro, jogador, id, 10, 7) == 90:
				achados += 1
		return achados
	executor.igual(conta.call(30), 0, "olheiro 30 não descobre nada")
	executor.verificar(conta.call(55) > 0 and conta.call(55) < mains.size(), "olheiro 55 descobre parte (%d de %d)" % [conta.call(55), mains.size()])
	executor.igual(conta.call(60), mains.size(), "olheiro 60 descobre todos")


func teste_ia_nao_bane_o_proprio_favorito() -> void:
	var gerador: GeradorJogadores = GeradorJogadores.new(99, 0, {})
	var ids: Array[String] = Draft.ids_campeoes()
	var x: String = ""
	var y: String = ""
	for id: String in ids:
		if DominioCampeoes.adequacao(id, "meio") >= 0.99:
			if x.is_empty():
				x = id
			elif y.is_empty():
				y = id
	var montar: Callable = func(favoritos: Array) -> Dictionary:
		var jogadores: Dictionary = {}
		for posicao: String in Draft.POSICOES:
			var j: Jogador = gerador.gerar({"posicao": posicao})
			for id: String in ids:
				j.dominio_campeoes[id] = 10
			if posicao == "meio":
				for id: String in favoritos:
					j.dominio_campeoes[id] = 100
			jogadores[posicao] = j
		return jogadores
	var forcas: Dictionary = {}
	for id: String in ids:
		forcas[id] = 1.0
	var banidos_x: int = 0
	for semente: int in range(10):
		var azul: Dictionary = {"id": "a", "nome": "A", "jogadores": montar.call([x]), "qualidade": 1.0, "controlado": false, "olheiro": 100}
		var vermelho: Dictionary = {"id": "b", "nome": "B", "jogadores": montar.call([x, y]), "qualidade": 1.0, "controlado": false, "olheiro": 100}
		var draft: Draft = Draft.criar(azul, vermelho, forcas, semente)
		var ban: String = draft.decidir_ia()
		if ban == x:
			banidos_x += 1
	executor.verificar(banidos_x <= 2, "a IA prefere banir o favorito só do rival e deixar o dela aberto (baniu o próprio %d de 10)" % banidos_x)
