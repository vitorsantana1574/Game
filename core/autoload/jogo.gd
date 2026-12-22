extends Node
## Estado da carreira e todas as ações que a interface pode chamar.
## A interface nunca altera o estado diretamente: usa as funções públicas daqui.
## Documentação para a interface: docs/CONTRATO.md.

const ERRO_SEM_SLOT: String = "sem_slot"
const ERRO_SLOT_INVALIDO: String = "slot_invalido"
const ERRO_SLOT_VAZIO: String = "slot_vazio"
const ERRO_FALHA_GRAVACAO: String = "falha_gravacao"
const ERRO_SEM_CARREIRA: String = "sem_carreira"

## Carreira ativa, ou null antes de começar/carregar.
var carreira: Carreira = null
## Espaço de save da carreira ativa (0 a 3), ou -1.
var slot_atual: int = -1

var saves: SistemaSaves = SistemaSaves.new()


# --- Leitura -----------------------------------------------------------------


func _ready() -> void:
	_ligar_caixa()


func tem_carreira() -> bool:
	return carreira != null


## Resumo da carreira ativa para a interface. {} se não houver carreira.
func resumo_carreira() -> Dictionary:
	if carreira == null:
		return {}
	return {
		"nome": carreira.organizacao.nome,
		"dinheiro": carreira.organizacao.dinheiro,
		"reputacao": roundi(carreira.organizacao.reputacao),
		"fas": roundi(float(carreira.clube.get("fas", SistemaClube.regras()["fas"]["inicial"]))),   # sem criar nada no save
		"dificuldade": carreira.config.get("dificuldade", ""),
		"nivel_liga": carreira.nivel_liga,
		"dia": carreira.dia,
		"fase": carreira.descricao_fase(),
		"mes": carreira.mes(),
		"data": Calendario.data(carreira.dia),
		"slot": slot_atual,
		"folha_mensal": carreira.organizacao.folha_mensal(),
		"salarios_atrasados": carreira.organizacao.salarios_atrasados,
		"meses_em_atraso": carreira.organizacao.meses_em_atraso,
		"tamanho_elenco": carreira.organizacao.elenco.size(),
		"tem_tecnico": carreira.organizacao.tecnico != null,
		"verba_mensal": Financas.verba_mensal(carreira.nivel_liga, carreira.organizacao.ultima_posicao),
		"tem_emprestimo": not carreira.organizacao.emprestimo.is_empty(),
		"encerrada": carreira.encerrada,
		"motivo_encerramento": carreira.motivo_encerramento,
		"bandeira_png": carreira.organizacao.bandeira_png,
	}


## Dificuldades para a tela Criar Equipe, com o estado de bloqueio.
func listar_dificuldades() -> Array[Dictionary]:
	return ConfiguracaoCarreira.listar_dificuldades(pesadelo_desbloqueado())


## Opções de capital e rivais do modo Personalizado.
func opcoes_personalizado() -> Dictionary:
	return ConfiguracaoCarreira.opcoes_personalizado()


## Resumos dos 4 espaços de save. Espaço vazio = {}.
func listar_saves() -> Array[Dictionary]:
	return saves.listar_resumos()


## Último espaço jogado (para o botão Continuar), ou -1.
func ultimo_slot() -> int:
	return saves.ultimo_slot()


func pesadelo_desbloqueado() -> bool:
	return bool(saves.ler_progresso().get("pesadelo_desbloqueado", false))


## Valida só o nome, para a tela avisar enquanto o jogador digita.
## Devolve "" se estiver certo, ou a mensagem de erro pronta para exibir.
func validar_nome_organizacao(nome: String) -> String:
	var codigo: String = ConfiguracaoCarreira.validar_nome(nome)
	return "" if codigo.is_empty() else ConfiguracaoCarreira.mensagem_erro(codigo)


# --- Ações -------------------------------------------------------------------

## Cria uma carreira nova e grava no espaço de save.
## escolhas: {"nome", "dificuldade", "capital" e "rivais" (só no Personalizado), "slot" (opcional)}
## Sem "slot" (ou -1), usa o primeiro espaço vazio.
## Retorno: {"ok": true, "slot": int, "resumo": {...}}
##       ou {"ok": false, "erros": {"campo": "mensagem"}}
func nova_carreira(escolhas: Dictionary) -> Dictionary:
	var resolucao: Dictionary = ConfiguracaoCarreira.resolver(escolhas, pesadelo_desbloqueado())
	if not resolucao["ok"]:
		var mensagens: Dictionary = {}
		for campo: String in resolucao["erros"]:
			mensagens[campo] = ConfiguracaoCarreira.mensagem_erro(resolucao["erros"][campo])
		return {"ok": false, "erros": mensagens}

	var slot: int = int(escolhas.get("slot", -1))
	if slot == -1:
		slot = saves.primeiro_slot_vazio()
		if slot == -1:
			return _erro("slot", ERRO_SEM_SLOT, "Todos os espaços estão ocupados. Escolha um para substituir.")
	elif not SistemaSaves.slot_valido(slot):
		return _erro("slot", ERRO_SLOT_INVALIDO, "Espaço de save inválido.")

	var bandeira: String = str(escolhas.get("bandeira_png", ""))
	var erro_bandeira: String = Bandeira.validar(bandeira)
	if not erro_bandeira.is_empty():
		return {"ok": false, "erros": {"bandeira": Bandeira.mensagem_erro(erro_bandeira)}}

	var config: Dictionary = resolucao["config"]
	var nova: Carreira = Carreira.new()
	nova.config = config
	nova.semente = randi() & 0x7fffffff
	nova.organizacao.nome = config["nome"]
	nova.organizacao.dinheiro = int(config["capital_valor"])
	nova.organizacao.bandeira_png = bandeira
	nova.forcas_patch = Patch.gerar_forcas(nova.semente, 1)
	nova.registrar_lancamento("Capital inicial", nova.organizacao.dinheiro, "capital")
	SistemaMercado.gerar_inicial(nova)
	GeradorRivais.criar_mundo(nova)

	if not saves.salvar(slot, nova):
		return _erro("slot", ERRO_FALHA_GRAVACAO, "Não foi possível gravar o save.")

	_limpar_sessao()
	carreira = nova
	slot_atual = slot
	var resumo: Dictionary = resumo_carreira()
	Eventos.carreira_iniciada.emit(resumo)
	_avisar_saves()
	return {"ok": true, "slot": slot, "resumo": resumo}


## Carrega a carreira de um espaço (0 a 3) e a torna ativa.
## Retorno: {"ok": true, "resumo": {...}} ou {"ok": false, "erros": {"slot": "mensagem"}}
func carregar(slot: int) -> Dictionary:
	if not SistemaSaves.slot_valido(slot):
		return _erro("slot", ERRO_SLOT_INVALIDO, "Espaço de save inválido.")
	var carregada: Carreira = saves.carregar(slot)
	if carregada == null:
		return _erro("slot", ERRO_SLOT_VAZIO, "Este espaço está vazio.")
	_limpar_sessao()
	carreira = carregada
	slot_atual = slot
	saves.marcar_ultimo(slot)
	var resumo: Dictionary = resumo_carreira()
	Eventos.carreira_carregada.emit(resumo)
	_avisar_saves()
	return {"ok": true, "resumo": resumo}


## Carrega o último save jogado (botão Continuar).
## Draft e partida pertencem à carreira aberta: trocar de carreira descarta os dois.
func _limpar_sessao() -> void:
	draft_atual = null
	_draft_oficial = false
	ultima_partida = {}


func continuar() -> Dictionary:
	var slot: int = saves.ultimo_slot()
	if slot == -1:
		return _erro("slot", ERRO_SLOT_VAZIO, "Não há carreira para continuar.")
	return carregar(slot)


## Grava a carreira ativa no espaço dela.
func salvar() -> Dictionary:
	if carreira == null:
		return _erro("carreira", ERRO_SEM_CARREIRA, "Não há carreira ativa.")
	if not saves.salvar(slot_atual, carreira):
		return _erro("slot", ERRO_FALHA_GRAVACAO, "Não foi possível gravar o save.")
	Eventos.carreira_salva.emit(slot_atual)
	_avisar_saves()
	return {"ok": true}


## Apaga um save. Se for o da carreira ativa, a carreira continua em memória até ser salva em outro espaço.
func excluir_save(slot: int) -> Dictionary:
	if not saves.excluir(slot):
		return _erro("slot", ERRO_SLOT_VAZIO, "Este espaço já está vazio.")
	if slot == slot_atual:
		slot_atual = -1
	_avisar_saves()
	return {"ok": true}


## Desbloqueia o Pesadelo para todas as carreiras. Chamado pela lógica do mundial.
func desbloquear_pesadelo() -> void:
	if pesadelo_desbloqueado():
		return
	var progresso: Dictionary = saves.ler_progresso()
	progresso["pesadelo_desbloqueado"] = true
	saves.gravar_progresso(progresso)
	Eventos.dificuldade_desbloqueada.emit("pesadelo")


# --- Catálogo de Crystal Legends (campeões e itens) ---------------------------
# Leitura pura: funciona com ou sem carreira. Não expõe a força no patch (meta) nem a mecânica interna da simulação.

## Campeões para listas e grades. filtros (opcionais): {"classe": "mago", "posicao": "meio", "curva": "fim"}.
func listar_campeoes(filtros: Dictionary = {}) -> Array[Dictionary]:
	return CatalogoCampeoes.listar(filtros)


## Ficha completa de um campeão pelo ID estável (ex.: "veluria"). {} se não existir.
func detalhe_campeao(id: String) -> Dictionary:
	return CatalogoCampeoes.detalhe(id)


## Atributos de um campeão num nível de 1 a 16, sem itens. {} se não existir.
func atributos_campeao(id: String, nivel: int) -> Dictionary:
	return CatalogoCampeoes.atributos(id, nivel)


## Itens e botas. filtros (opcional): {"classe": "suporte"} mostra só o que a classe pode comprar.
func listar_itens(filtros: Dictionary = {}) -> Array[Dictionary]:
	return CatalogoCampeoes.listar_itens(filtros)


## Ficha de um item pelo ID (ex.: "orbe_da_tempestade"). {} se não existir.
func detalhe_item(id: String) -> Dictionary:
	return CatalogoCampeoes.detalhe_item(id)


# --- Draft (GDD seção 8) --------------------------------------------------------
# O draft fica só na memória: não vai para o save. Em dia de jogo oficial (liga ou série de playoff), o
# adversário é o rival da tabela; nos outros dias, um time de treino.

var draft_atual: Draft = null
var _lado_jogador: String = "azul"
## O draft atual é de um jogo oficial (o resultado entra na liga)?
var _draft_oficial: bool = false


## Patch em vigor: {"numero", "dias_ate_proximo"}. A força dos campeões nunca é informada.
func patch_atual() -> Dictionary:
	if carreira == null:
		return {}
	return {"numero": carreira.patch_numero, "dias_ate_proximo": Patch.proximo_dia(carreira.dia) - carreira.dia}


## Começa um draft. opcoes (todas opcionais):
##   "primeira_escolha": true (padrão) = seu time é o azul e escolhe primeiro. Num jogo oficial, só vale
##       quando é você quem escolhe o lado (melhor colocado; nas séries, alterna); senão, o rival fica com o azul;
##   "indisponiveis": {"azul": [ids], "vermelho": [ids]} para o "fearless" (só no treino; na série é automático).
## Em dia de jogo oficial (ver proximo_compromisso()), o adversário é o rival da tabela e o resultado conta.
## Exige os 5 titulares definidos. Retorno: {"ok": true, "estado": {...}} ou erro em "titulares".
func iniciar_draft(opcoes: Dictionary = {}) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var meus: Dictionary = {}
	if not GestaoLiga.compromisso_pendente(carreira).is_empty():
		# Jogo oficial: titular indisposto dá lugar a um reserva.
		GestaoLiga._preparar_time_do_jogador(carreira, carreira.organizacao)
	for posicao: String in Draft.POSICOES:
		var jogador: Jogador = carreira.organizacao.jogador_por_id(str(carreira.organizacao.titulares.get(posicao, "")))
		if jogador == null:
			if carreira.organizacao.elenco.size() >= 5 and SistemaTreino.disponiveis(carreira.organizacao, carreira.dia) < 5:
				return _erro("titulares", "sem_jogadores", "Não há 5 jogadores disponíveis hoje. Jogue no automático (W.O.) ou contrate.")
			return _erro("titulares", "titulares_incompletos", "Defina os 5 titulares antes do draft.")
		if SistemaTreino.indisposto(jogador, carreira.dia):
			return _erro("titulares", "titular_indisposto", "%s está indispost%s hoje." % [jogador.apelido, Aparencia.pronomes(jogador.sexo())["fim"]])
		meus[posicao] = jogador
	var tecnico_meu: Tecnico = SistemaTecnicos.efetivo(carreira.organizacao, carreira.dia)   # de férias: sem técnico
	var meu_time: Dictionary = {"id": Organizacao.ID_JOGADOR, "nome": carreira.organizacao.nome, "jogadores": meus,
		"qualidade": _qualidade_draft(tecnico_meu), "controlado": true,
		"olheiro": int(tecnico_meu.atributos.get("olheiro", 0)) if tecnico_meu else 0,
		"macro_tecnico": int(tecnico_meu.atributos.get("macro", 50)) if tecnico_meu else -1}
	var compromisso: Dictionary = GestaoLiga.compromisso_pendente(carreira)
	var rival: Dictionary
	var indisponiveis: Dictionary = opcoes.get("indisponiveis", {})
	_draft_oficial = not compromisso.is_empty()
	if _draft_oficial:
		var adversario: Organizacao = carreira.organizacao_por_id(GestaoLiga.adversario(compromisso))
		GestaoRivais.escolher_titulares(adversario)
		rival = PartidaOficial.time_para_draft(adversario, false, carreira.dia)
		var escolhe: String = GestaoLiga.quem_escolhe_lado(carreira, compromisso)
		var quero_azul: bool = bool(opcoes.get("primeira_escolha", true)) if escolhe == Organizacao.ID_JOGADOR else false
		_lado_jogador = "azul" if quero_azul else "vermelho"
		indisponiveis = {}
		if compromisso.has("serie"):
			indisponiveis[_lado_jogador] = SistemaLiga.usados_na_serie(compromisso["serie"], Organizacao.ID_JOGADOR)
			indisponiveis[Draft.outro(_lado_jogador)] = SistemaLiga.usados_na_serie(compromisso["serie"], adversario.id)
	else:
		rival = _time_de_treino(meus)
		_lado_jogador = "azul" if bool(opcoes.get("primeira_escolha", true)) else "vermelho"
	var azul: Dictionary = meu_time if _lado_jogador == "azul" else rival
	var vermelho: Dictionary = rival if _lado_jogador == "azul" else meu_time
	draft_atual = Draft.criar(azul, vermelho, carreira.forcas_patch,
		hash("%d:draft:%d:%d" % [carreira.semente, carreira.dia, randi()]), indisponiveis)
	draft_atual.dia = carreira.dia
	draft_atual.avancar_ia()
	var estado: Dictionary = estado_draft()
	Eventos.draft_mudou.emit(estado)
	return {"ok": true, "estado": estado}


## Estado do draft para a tela (ver docs/CONTRATO.md). {} se não houver draft.
func estado_draft() -> Dictionary:
	if draft_atual == null:
		return {}
	var d: Draft = draft_atual
	var meu: String = _lado_jogador
	var rival: String = Draft.outro(meu)
	var atual: Dictionary = d.vez()
	var passos: Array[Dictionary] = []
	var feitos: Dictionary = {"azul": {"ban": 0, "pick": 0}, "vermelho": {"ban": 0, "pick": 0}}
	for indice: int in range(d.ordem.size()):
		var item: Dictionary = d.ordem[indice]
		var lista: Array = d.bans[item["time"]] if item["acao"] == "ban" else d.picks[item["time"]]
		var n: int = feitos[item["time"]][item["acao"]]
		feitos[item["time"]][item["acao"]] = n + 1
		passos.append({"acao": item["acao"], "time": item["time"], "campeao": lista[n] if n < lista.size() else ""})
	var tecnico: Tecnico = SistemaTecnicos.efetivo(carreira.organizacao, carreira.dia)
	var olheiro: int = int(tecnico.atributos.get("olheiro", 0)) if tecnico != null else 0
	# Favoritos do rival: todos com olheiro a partir de 60; com 40 a 59, só os descobertos por acaso (mesma regra da IA).
	var revela: bool = olheiro >= int(ConhecimentoOlheiro.regras()["revela_parcial"])
	var semente_olheiro: int = hash([Organizacao.ID_JOGADOR, carreira.dia / 7])
	var campeoes: Array[Dictionary] = []
	for id: String in Draft.ids_campeoes():
		var uso: Dictionary = d.usado_por(id)
		var estado_campeao: String = uso.get("estado", "livre")
		if estado_campeao == "livre" and d.indisponiveis[meu].has(id):
			estado_campeao = "indisponivel"
		var dominio: Dictionary = {}
		for posicao: String in Draft.POSICOES:
			var jogador: Jogador = d.times[meu]["jogadores"][posicao]
			var maestria: int = int(jogador.dominio_campeoes.get(id, 0))
			var nivel: Dictionary = DominioCampeoes.nivel(maestria)
			dominio[posicao] = {"jogador_id": jogador.id, "apelido": jogador.apelido, "nivel": nivel["id"],
				"nivel_nome": nivel["nome"], "conhecimento": maestria}
		var item_campeao: Dictionary = {"id": id, "estado": estado_campeao, "por": uso.get("por", ""), "dominio": dominio}
		var leitura_meta: Dictionary = SistemaMeta.leitura(carreira, id)
		item_campeao["meta"] = leitura_meta["leitura"]
		item_campeao["meta_fonte"] = leitura_meta["fonte"]
		if revela:
			var favoritos: Array[String] = []
			for posicao: String in Draft.POSICOES:
				var adversario: Jogador = d.times[rival]["jogadores"][posicao]
				if DominioCampeoes.e_principal(int(adversario.dominio_campeoes.get(id, 0))) and (ConhecimentoOlheiro.revela_favoritos(olheiro)
						or ConhecimentoOlheiro.descobre_por_acaso(olheiro, adversario, id, semente_olheiro)):
					favoritos.append(posicao)
			item_campeao["favorito_do_rival"] = favoritos
		campeoes.append(item_campeao)
	var times_publico: Dictionary = {}
	for lado: String in Draft.LADOS:
		var jogadores: Dictionary = {}
		for posicao: String in Draft.POSICOES:
			var j: Jogador = d.times[lado]["jogadores"][posicao]
			jogadores[posicao] = {"id": j.id, "apelido": j.apelido}
		times_publico[lado] = {"nome": d.times[lado]["nome"], "bans": d.bans[lado].duplicate(),
			"picks": d.picks[lado].duplicate(), "posicoes": d.posicoes[lado].duplicate(), "jogadores": jogadores}
	return {
		"lado_jogador": meu,
		"concluido": d.concluido(),
		"vez": {} if atual.is_empty() else {"acao": atual["acao"], "time": atual["time"],
			"do_jogador": atual["time"] == meu, "numero": d.passo + 1, "total": d.ordem.size()},
		"passos": passos,
		"times": times_publico,
		"campeoes": campeoes,
		"favoritos_do_rival_revelados": revela,
		"oficial": _draft_oficial,
		"indisponiveis": d.indisponiveis[meu].duplicate(),
	}


## Bane um campeão na sua vez. Depois, a IA do rival joga até a sua próxima vez.
func banir_no_draft(campeao_id: String) -> Dictionary:
	return _acao_draft(campeao_id, "ban")


## Escolhe um campeão na sua vez. Depois, a IA do rival joga até a sua próxima vez.
func escolher_no_draft(campeao_id: String) -> Dictionary:
	return _acao_draft(campeao_id, "pick")


## O técnico faz a sua vez atual (com a qualidade dele; sem técnico, a escolha é fraca).
func delegar_vez_ao_tecnico() -> Dictionary:
	if draft_atual == null or draft_atual.concluido():
		return _erro("draft", Draft.ERRO_CONCLUIDO, "Não há vez para jogar.")
	return _acao_draft(draft_atual.decidir_ia(), str(draft_atual.vez()["acao"]))


## Botão "Automático". Na escolha, posicao (opcional) diz de qual rota é a escolha: o titular dela
## escolhe com o apoio do técnico (o campeão que ele melhor joga ali, pesando o meta conforme o técnico).
## Sem posição, ou no banimento, a decisão é da equipe, como em delegar_vez_ao_tecnico().
## A atribuição final das posições continua automática e pode ser trocada no fim.
func escolher_automatico_no_draft(posicao: String = "") -> Dictionary:
	if draft_atual == null or draft_atual.concluido():
		return _erro("draft", Draft.ERRO_CONCLUIDO, "Não há vez para jogar.")
	var atual: Dictionary = draft_atual.vez()
	if posicao.is_empty() or atual["acao"] != "pick":
		return delegar_vez_ao_tecnico()
	if atual["time"] != _lado_jogador:
		return _erro("draft", Draft.ERRO_NAO_E_SUA_VEZ, "Aguarde a vez do seu time.")
	if not draft_atual.posicoes_abertas(_lado_jogador).has(posicao):
		return _erro("posicao", "posicao_preenchida", "Essa rota já tem campeão.")
	return _acao_draft(draft_atual.decidir_ia(posicao), "pick")


## Troca a posição final dos seus campeões depois do draft. mapa: {posicao: id do campeão} com os 5 escolhidos.
func definir_posicoes_draft(mapa: Dictionary) -> Dictionary:
	if draft_atual == null:
		return _erro("draft", "sem_draft", "Não há draft em andamento.")
	var codigo: String = draft_atual.definir_posicoes(_lado_jogador, mapa)
	if not codigo.is_empty():
		return _erro("posicoes", codigo, "Distribua os seus 5 campeões, um por posição.")
	var estado: Dictionary = estado_draft()
	Eventos.draft_mudou.emit(estado)
	return {"ok": true, "estado": estado}


## Descarta o draft atual.
func encerrar_draft() -> void:
	draft_atual = null


# --- Etapa 5: partida simulada ------------------------------------------------
# A partida é simulada inteira de uma vez e devolvida como linha do tempo (docs/CONTRATO.md, seção 2.7).
# Fica só na memória. Partida de treino não conta no histórico de campeões dos jogadores.

var ultima_partida: Dictionary = {}


## Simula a partida do draft concluído. Retorno: {"ok": true, "partida": {...}} ou erro em "draft".
## opcoes: {"semente": int} para repetir uma partida (opcional).
func simular_partida_do_draft(opcoes: Dictionary = {}) -> Dictionary:
	if draft_atual == null:
		return _erro("draft", "sem_draft", "Não há draft para jogar.")
	if not draft_atual.concluido():
		return _erro("draft", "draft_em_andamento", "Termine o draft antes da partida.")
	if draft_atual.partida_jogada and not opcoes.has("semente"):
		# Cada draft vale uma partida: chamar de novo devolve a mesma, sem gastar energia outra vez.
		return {"ok": true, "partida": ultima_partida}
	var times: Array[Dictionary] = []
	for lado: String in Draft.LADOS:
		var time: Dictionary = draft_atual.times[lado]
		var jogadores: Array[Dictionary] = []
		for posicao: String in Draft.POSICOES:
			jogadores.append({"posicao": posicao, "jogador": time["jogadores"][posicao],
				"campeao": draft_atual.posicoes[lado][posicao]})
		times.append({"nome": time["nome"], "macro_tecnico": _macro_tecnico_de(time), "jogadores": jogadores})
	var semente: int = int(opcoes.get("semente", hash("%d:partida:%d:%d" % [carreira.semente, carreira.dia, randi()])))
	var decisiva: bool = _draft_oficial and GestaoLiga.compromisso_pendente(carreira).has("serie")
	var partida: Dictionary = SimuladorPartida.simular({"times": times, "forcas_patch": carreira.forcas_patch, "semente": semente,
		"decisiva": decisiva})
	partida["lado_jogador"] = _lado_jogador
	partida["venceu"] = Draft.LADOS[int(partida["vencedor"])] == _lado_jogador
	partida["notas"] = Estatisticas.notas(partida)
	partida["destaque"] = Estatisticas.destaque(partida, partida["notas"])
	partida["treino"] = not _draft_oficial
	partida["oficial"] = _draft_oficial
	var avisos: Array[Dictionary] = []
	if not draft_atual.partida_jogada:
		draft_atual.partida_jogada = true
		if _draft_oficial:
			var compromisso: Dictionary = GestaoLiga.compromisso_pendente(carreira)
			var playoff: bool = compromisso.has("serie")
			var mundial: bool = compromisso.get("liga") == carreira.mundial and carreira.mundial != null
			for lado: String in Draft.LADOS:
				PartidaOficial.aplicar_ao_elenco(draft_atual.times[lado]["jogadores"], draft_atual.posicoes[lado], playoff, carreira.dia, mundial)
			avisos = GestaoLiga.registrar_jogo_do_jogador(carreira, PartidaOficial.resultado_de(partida, draft_atual))
			Eventos.elenco_mudou.emit()
		else:
			_aplicar_partida_ao_elenco(draft_atual.times[_lado_jogador]["jogadores"], draft_atual.posicoes[_lado_jogador], false)
	ultima_partida = partida
	Eventos.partida_simulada.emit(partida)
	_emitir_avisos(avisos)
	return {"ok": true, "partida": partida}


## Depois de uma partida: cada titular gasta energia (oficial = o dobro do treino) e,
## só na oficial, o campeão jogado entra no histórico.
func _aplicar_partida_ao_elenco(jogadores: Dictionary, campeoes: Dictionary, oficial: bool) -> void:
	for posicao: String in jogadores:
		var jogador: Jogador = jogadores[posicao]
		SistemaEnergia.gastar_partida(jogador, oficial)
		if oficial:
			var id: String = str(campeoes[posicao])
			jogador.partidas_por_campeao[id] = int(jogador.partidas_por_campeao.get(id, 0)) + 1
	Eventos.elenco_mudou.emit()


## Geometria do mapa para desenhar a partida (coordenadas de 0 a 1). Ver docs/CONTRATO.md, seção 2.7.
func mapa_partida() -> Dictionary:
	return Dados.mapa().duplicate(true)


## Macro do técnico (0 a 100) que entra na leitura de jogo do time; -1 quando não há técnico.
func _macro_tecnico_de(time: Dictionary) -> int:
	if time.has("macro_tecnico"):
		return int(time["macro_tecnico"])
	if time.get("id", "") == "treino":
		return roundi(float(Dados.draft()["treino"]["qualidade_tecnico"]) * 100.0)
	var tecnico: Tecnico = carreira.organizacao.tecnico
	return int(tecnico.atributos.get("macro", 50)) if tecnico != null else -1


func _acao_draft(campeao_id: String, acao: String) -> Dictionary:
	if draft_atual == null:
		return _erro("draft", "sem_draft", "Não há draft em andamento.")
	var d: Draft = draft_atual
	if d.concluido():
		return _erro("draft", Draft.ERRO_CONCLUIDO, "O draft já terminou.")
	var atual: Dictionary = d.vez()
	if atual["time"] != _lado_jogador:
		return _erro("draft", Draft.ERRO_NAO_E_SUA_VEZ, "Aguarde a vez do seu time.")
	if atual["acao"] != acao:
		return _erro("draft", Draft.ERRO_ACAO_ERRADA, "Agora é hora de %s." % ("banir" if atual["acao"] == "ban" else "escolher"))
	var codigo: String = d.aplicar(campeao_id)
	if not codigo.is_empty():
		var mensagens: Dictionary = {Draft.ERRO_INDISPONIVEL: "Este campeão não está disponível.",
			Draft.ERRO_CAMPEAO: "Campeão desconhecido."}
		return _erro("campeao", codigo, str(mensagens.get(codigo, "Ação inválida.")))
	d.avancar_ia()
	var estado: Dictionary = estado_draft()
	Eventos.draft_mudou.emit(estado)
	if d.concluido():
		Eventos.draft_concluido.emit(estado)
	return {"ok": true, "estado": estado}


func _qualidade_draft(tecnico: Tecnico) -> float:
	if tecnico == null:
		return float(Dados.draft()["ia"]["qualidade_sem_tecnico"])
	return clampf((float(tecnico.atributos.get("macro", 50)) + float(tecnico.atributos.get("conhecimento", 50))) / 200.0, 0.0, 1.0)


func _time_de_treino(meus: Dictionary) -> Dictionary:
	var regra: Dictionary = Dados.draft()["treino"]
	var media: float = 0.0
	for jogador: Jogador in meus.values():
		media += jogador.nivel_geral()
	media /= meus.size()
	var gerador: GeradorJogadores = GeradorJogadores.new(hash("%d:treino:%d" % [carreira.semente, carreira.dia]), 900000)
	var jogadores: Dictionary = {}
	for posicao: String in Draft.POSICOES:
		var qualidade: float = media + gerador.sortear_float(-float(regra["variacao_qualidade"]), float(regra["variacao_qualidade"]))
		jogadores[posicao] = gerador.gerar({"posicao": posicao, "qualidade": qualidade})
	return {"id": "treino", "nome": str(regra["nome"]), "jogadores": jogadores,
		"qualidade": float(regra["qualidade_tecnico"]), "controlado": false, "olheiro": 0}


# --- Etapa 6: liga, rivais e mercado entre times -----------------------------
# Regras em core/systems/liga/ (ver docs/CONTRATO.md, seção 2.8).

## Estado de uma liga ("regional" ou "nacional"; vazio = a sua). Ver docs/CONTRATO.md.
func estado_liga(nivel: String = "") -> Dictionary:
	if carreira == null or carreira.ligas.size() < 2:
		return {}
	var alvo: String = nivel if not nivel.is_empty() else carreira.nivel_liga
	var liga: Liga = carreira.ligas.get(alvo)
	if liga == null:
		return {}
	var tabela: Array[Dictionary] = []
	var anteriores: Dictionary = GestaoLiga._anteriores(carreira, liga)
	var tabela_atual: Array[Dictionary] = SistemaLiga.tabela(liga, anteriores)
	var antes: Dictionary = SistemaLiga.posicoes_anteriores(liga, tabela_atual, anteriores)
	var forma: Dictionary = SistemaLiga.forma(liga)
	for linha: Dictionary in tabela_atual:
		var item: Dictionary = linha.duplicate()
		item["time"] = GestaoLiga.nome_do_time(carreira, linha["id"])
		item["posicao_anterior"] = int(antes.get(linha["id"], linha["posicao"]))
		item["forma"] = forma.get(linha["id"], [])
		tabela.append(item)
	var jogos: Array[Dictionary] = []
	var rodada_atual: int = 0
	for jogo: Dictionary in liga.jogos:
		jogos.append(GestaoLiga.jogo_publico(carreira, liga, jogo))
		if (jogo["resultado"] as Dictionary).is_empty() and rodada_atual == 0:
			rodada_atual = int(jogo["rodada"])
	var series: Array[Dictionary] = []
	for serie: Dictionary in liga.series:
		series.append(GestaoLiga.serie_publica(carreira, serie))
	var classificacao: Array[Dictionary] = []
	for id: String in liga.classificacao_final:
		classificacao.append(GestaoLiga.nome_do_time(carreira, id))
	var premios: Dictionary = Dados.liga()["premios"][liga.nivel]
	var destaque: Dictionary = {}
	if rodada_atual > 0:
		var jogo_destaque: Dictionary = SistemaLiga.jogo_da_rodada(liga, rodada_atual, tabela_atual)
		if not jogo_destaque.is_empty():
			destaque = GestaoLiga.jogo_publico(carreira, liga, jogo_destaque)
			for lado: String in ["a", "b"]:
				var linha_lado: Array = tabela_atual.filter(func(l: Dictionary) -> bool: return l["id"] == jogo_destaque[lado])
				destaque["posicao_" + lado] = int(linha_lado[0]["posicao"]) if not linha_lado.is_empty() else 0
				destaque["pontos_" + lado] = int(linha_lado[0]["pontos"]) if not linha_lado.is_empty() else 0
	return {"nivel": liga.nivel, "jogo_da_rodada": destaque, "lideres": _lideres_publicos(liga), "ano": liga.ano, "etapa": liga.etapa, "fase": liga.fase, "minha_liga": liga.times.has(Organizacao.ID_JOGADOR),
		"tabela": tabela, "rodada_atual": rodada_atual, "rodadas": 14, "jogos": jogos, "series": series,
		"dia_semifinal": SistemaLiga.dia_semifinal(liga), "dia_final": SistemaLiga.dia_final(liga),
		"classificacao_final": classificacao, "premios": {"campeao": int(premios["campeao"]), "vice": int(premios["vice"])},
		"sobem": int(Dados.liga()["acesso"]["sobem"]), "caem": int(Dados.liga()["acesso"]["caem"])}


# --- Vida do clube (08/12): coletiva, relatório do olheiro, memória, torcida e caixa de entrada -------

## A coletiva de hoje, depois de um jogo oficial seu: {"dia", "rival", "placar", "venceu", "torcida", "reputacao",
## "perguntas": [{"id", "texto", "respondida": id da resposta ou "", "respostas": [{"id", "tom", "texto", "dica"}]}]}.
## {} se não houver. Vale só no dia do jogo.
func coletiva() -> Dictionary:
	if carreira == null:
		return {}
	return SistemaClube.coletiva_publica(carreira)


## Responde uma pergunta da coletiva. Os efeitos (satisfação, ego, lealdade, torcida) valem na hora.
func responder_coletiva(pergunta_id: String, resposta_id: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var r: Dictionary = SistemaClube.responder_coletiva(carreira, pergunta_id, resposta_id)
	match str(r.get("erro", "")):
		"sem_coletiva":
			return _erro("coletiva", "sem_coletiva", "Não há coletiva hoje.")
		"ja_respondida":
			return _erro("pergunta", "ja_respondida", "Esta pergunta já foi respondida.")
		"pergunta_invalida":
			return _erro("pergunta", "pergunta_invalida", "Pergunta desconhecida.")
		"resposta_invalida":
			return _erro("resposta", "resposta_invalida", "Resposta desconhecida.")
	Eventos.elenco_mudou.emit()
	Eventos.caixa_mudou.emit()
	return r


## Opções de cada parte da aparência (corpo, pele, cabelo, cor do cabelo, barba, óculos), para a arte.
## {parte: [{"id", "nome", ...}]}. Ver data/config/aparencia.json.
# --- Patrocínio (CONTRATO 2.14) -------------------------------------------------------------

## {"atual": {} ou {"id", "marca", "setor", "mensal", "duracao_meses", "bonus_titulo", "multa", "inicio", "fim",
## "meses_restantes", "multa_para_romper"}, "propostas": [{"id", "marca", "setor", "mensal", "duracao_meses",
## "bonus_titulo", "multa", "expira"}], "referencia_mensal"}.
func patrocinio() -> Dictionary:
	if carreira == null:
		return {}
	return SistemaPatrocinio.publico(carreira)


## Assina uma proposta. Trocar de patrocinador antes da janela de renovação paga a multa do atual.
func aceitar_patrocinio(proposta_id: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var p: Dictionary = SistemaPatrocinio.estado(carreira)
	if not (p["propostas"] as Array).any(func(x: Dictionary) -> bool: return x["id"] == proposta_id):
		return _erro("proposta", "proposta_inexistente", "Esta proposta não existe mais.")
	var multa: int = SistemaPatrocinio.multa_para_romper(carreira)
	if multa > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para a multa do patrocinador atual (R$ %s)." % Negociacao._formatar(multa))
	if multa > 0:
		_mudar_dinheiro(-multa, "Multa do patrocinador %s" % p["atual"]["marca"], "patrocinio")
	var contrato: Dictionary = SistemaPatrocinio.aceitar(carreira, proposta_id)
	Eventos.patrocinio_assinado.emit(SistemaPatrocinio.publico(carreira)["atual"])
	Eventos.caixa_mudou.emit()
	return {"ok": true, "contrato": SistemaPatrocinio.publico(carreira)["atual"], "multa_paga": multa}


## Rompe o patrocínio atual (paga a multa, se ainda não está na janela de renovação).
func romper_patrocinio() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var p: Dictionary = SistemaPatrocinio.estado(carreira)
	if (p["atual"] as Dictionary).is_empty():
		return _erro("patrocinio", "sem_patrocinio", "O clube não tem patrocinador.")
	var multa: int = SistemaPatrocinio.multa_para_romper(carreira)
	if multa > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para a multa (R$ %s)." % Negociacao._formatar(multa))
	var antigo: Dictionary = (p["atual"] as Dictionary).duplicate()
	if multa > 0:
		_mudar_dinheiro(-multa, "Multa do patrocinador %s" % antigo["marca"], "patrocinio")
	p["atual"] = {}
	Eventos.patrocinio_encerrado.emit(antigo, "rompido")
	return {"ok": true, "multa_paga": multa}


# --- Convites e acontecimentos (CONTRATO 2.14) ------------------------------------------------

## Eventos esperando sua escolha: [{"id", "tipo", "dia", "expira", "titulo", "texto", "alvo" (jogador_id ou ""),
## "valores": {"valor", "custo"}, "opcoes": [{"id", "texto", "resumo"}], "ao_expirar" (resumo do que acontece sem resposta)}].
func eventos_pendentes() -> Array[Dictionary]:
	if carreira == null:
		return []
	return SistemaEventosClube.pendentes_publicos(carreira)


## Escolhe uma opção de um evento. Retorno: {"ok", "resumo"}. Erros em "evento": evento_inexistente, opcao_invalida, sem_dinheiro.
func responder_evento(evento_id: String, opcao_id: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var avisos: Array[Dictionary] = []
	var r: Dictionary = SistemaEventosClube.responder(carreira, evento_id, opcao_id, avisos)
	if r.has("erro"):
		var textos: Dictionary = {"evento_inexistente": "Este evento não existe mais.", "opcao_invalida": "Opção desconhecida.",
			"sem_dinheiro": "Não há dinheiro em caixa para isso."}
		return _erro("evento", str(r["erro"]), str(textos.get(r["erro"], "")))
	_emitir_avisos(avisos)
	Eventos.caixa_mudou.emit()
	return r


## O que o time sabe do meta do patch: {"patch", "conhecidos", "total", "campeoes": {id: {"leitura", "fonte"}},
## "anterior": {id: leitura do patch passado}, "estudando", "por_semana"}. leitura: "alta" | "estavel" | "baixa".
func meta_conhecido() -> Dictionary:
	if carreira == null:
		return {}
	return SistemaMeta.estado_publico(carreira)


func catalogo_aparencia() -> Dictionary:
	return Aparencia.catalogo()


# --- Mundial (CONTRATO 2.12) ----------------------------------------------------------------

## O Mundial do ano: o em andamento ou o último que acabou. {} antes do primeiro (fim da etapa 2 do ano 1).
func estado_mundial() -> Dictionary:
	if carreira == null:
		return {}
	return SistemaMundial.estado_publico(carreira)


## As seis regiões: a sua e as cinco estrangeiras, com estilo, vagas e times (força atual).
func regioes_mundiais() -> Array[Dictionary]:
	if carreira == null:
		return []
	return SistemaMundial.regioes_publicas(carreira)


## Campeões de cada ano, com MVP, seleção e até onde o seu time foi.
func historico_mundial() -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	if carreira == null:
		return saida
	for item: Dictionary in carreira.mundiais:
		saida.append(SistemaMundial.historico_publico(carreira, item))
	return saida


## Pula a coletiva de hoje (sem efeito nenhum).
func pular_coletiva() -> Dictionary:
	if carreira == null or not SistemaClube.pular_coletiva(carreira):
		return _erro("coletiva", "sem_coletiva", "Não há coletiva hoje.")
	Eventos.caixa_mudou.emit()
	return {"ok": true}


## O que o seu olheiro sabe de um rival (sem id: o adversário do próximo jogo). {} se não houver rival.
## Formato no CONTRATO 2.10. Nunca mostra o que o rival sabe de você.
func relatorio_olheiro(time_id: String = "") -> Dictionary:
	if carreira == null or carreira.ligas.size() < 2:
		return {}
	var id: String = time_id
	if id.is_empty():
		var proximo: Dictionary = proximo_compromisso()
		if proximo.is_empty():
			return {}
		id = str(proximo["adversario"]["id"])
	var time: Organizacao = carreira.organizacao_por_id(id)   # rival da liga ou estrangeiro do Mundial
	if time == null or time.eh_jogador():
		return {}
	return SistemaClube.relatorio(carreira, time)


## Memória do clube: temporadas, títulos, acessos, recordes, ex-jogadores, torcida e reputação.
func memoria_do_clube() -> Dictionary:
	if carreira == null:
		return {}
	return SistemaClube.memoria_publica(carreira)


## Caixa de entrada: {"mensagens": [{"id", "dia", "tipo", "categoria", "titulo", "texto", "lida", "pede_resposta",
## "respondida", "ref"}], "nao_lidas", "pedem_resposta"}. categoria: "" (todas), "pedem_resposta", "proposta",
## "elenco", "liga", "mercado", "financas" ou "clube". Da mais nova para a mais antiga.
func caixa_de_entrada(categoria: String = "", limite: int = 100) -> Dictionary:
	if carreira == null:
		return {"mensagens": [], "nao_lidas": 0, "pedem_resposta": 0}
	return SistemaClube.caixa_publica(carreira, categoria, limite)


func marcar_mensagem_lida(id: String) -> Dictionary:
	if carreira == null or not SistemaClube.marcar_lida(carreira, id):
		return _erro("mensagem", "mensagem_inexistente", "Mensagem não encontrada.")
	Eventos.caixa_mudou.emit()
	return {"ok": true}


func marcar_todas_lidas() -> Dictionary:
	if carreira == null:
		return _erro("carreira", "sem_carreira", "Nenhuma carreira aberta.")
	SistemaClube.marcar_todas_lidas(carreira)
	Eventos.caixa_mudou.emit()
	return {"ok": true}


## Avisos do jogo viram mensagens na caixa de entrada (ligados em _ready).
func _ligar_caixa() -> void:
	Eventos.proposta_recebida.connect(_cx_proposta_recebida)
	Eventos.proposta_expirou.connect(_cx_proposta_expirou)
	Eventos.jogador_vendido.connect(_cx_jogador_vendido)
	Eventos.pede_para_sair.connect(func(id: String, apelido: String) -> void:
		_caixa("pede_para_sair", {"apelido": apelido}, "saida:%s" % id, id))
	Eventos.pede_vaga.connect(_cx_pede_vaga)
	Eventos.promessa_cumprida.connect(func(id: String, apelido: String) -> void: _caixa("promessa_cumprida", {"apelido": apelido}, "", id))
	Eventos.promessa_quebrada.connect(func(id: String, apelido: String) -> void: _caixa("promessa_quebrada", {"apelido": apelido}, "", id))
	Eventos.indisposicao.connect(func(id: String, apelido: String, dias: int, motivo: String) -> void:
		_caixa("indisposicao", {"apelido": apelido, "dias": dias}, "", id, {"dias": dias, "motivo": motivo}))
	Eventos.maestria_mudou_de_faixa.connect(_cx_maestria)
	Eventos.resumo_semana.connect(_cx_resumo_semana)
	Eventos.tecnico_voltou_do_treino.connect(func(atributo: String, valor: int) -> void:
		_caixa("tecnico_voltou_do_treino", {"atributo": atributo.capitalize(), "valor": valor}))
	Eventos.aposentadoria_anunciada.connect(_cx_aposentadoria_anunciada)
	Eventos.aposentadorias.connect(_cx_aposentadorias)
	Eventos.jogador_saiu.connect(func(j: Dictionary, motivo: String) -> void:
		_caixa("jogador_saiu", {"apelido": j.get("apelido", ""), "motivo": "Contrato encerrado." if motivo == "contrato_encerrado" else "Dispensado."},
			"", str(j.get("id", "")), {"motivo": motivo}))
	Eventos.contrato_vencendo.connect(_cx_contrato_vencendo)
	Eventos.jogo_automatico.connect(_cx_jogo_automatico)
	Eventos.etapa_encerrada.connect(_cx_etapa_encerrada)
	Eventos.mundial_definido.connect(_cx_mundial_definido)
	Eventos.mundial_encerrado.connect(_cx_mundial_encerrado)
	Eventos.tecnico_cansado.connect(func(cansaco: int) -> void:
		_caixa("tecnico_cansado", {"tecnico": _nome_tecnico(), "sexo": _sexo_tecnico(), "cansaco": cansaco,
			"dias": SistemaTecnicos.dias_de_ferias(carreira.organizacao.tecnico) if carreira else 0}))
	Eventos.tecnico_esgotado.connect(func(dias: int, _volta: int) -> void:
		_caixa("tecnico_esgotado", {"tecnico": _nome_tecnico(), "sexo": _sexo_tecnico(), "dias": dias}, "", "", {"dias": dias}))
	Eventos.patrocinio_propostas.connect(func(lista: Array) -> void:
		_caixa("patrocinio_propostas", {"quantas": lista.size(), "melhor": _reais(lista.map(func(x: Dictionary) -> int: return int(x["mensal"])).max())},
			"patrocinio:%d" % int(SistemaPatrocinio.estado(carreira)["lote"]), "", {"propostas": lista.size()}))
	Eventos.patrocinio_encerrado.connect(func(antigo: Dictionary, motivo: String) -> void:
		if motivo == "fim_do_contrato":
			_caixa("patrocinio_encerrado", {"marca": antigo.get("marca", "")}))
	Eventos.evento_novo.connect(func(_evento: Dictionary) -> void: Eventos.caixa_mudou.emit())
	Eventos.bootcamp_encerrado.connect(func(_janela: String) -> void:
		_caixa("bootcamp_encerrado", {}))
	Eventos.tecnico_voltou_das_ferias.connect(func(_forcadas: bool) -> void:
		_caixa("tecnico_voltou_das_ferias", {"tecnico": _nome_tecnico(), "sexo": _sexo_tecnico()}))
	Eventos.liga_mudou.connect(func(nivel: String, motivo: String) -> void:
		_caixa("liga_mudou", {"texto": "Acesso à Liga Nacional!" if motivo == "acesso" else "Rebaixado para a Liga Regional", "nivel": nivel.capitalize()}))
	Eventos.premio_recebido.connect(func(valor: int, descricao: String) -> void: _caixa("premio_recebido", {"descricao": descricao, "valor": _reais(valor)}))
	Eventos.salarios_atrasados.connect(func(devido: int, _meses: int) -> void: _caixa("salarios_atrasados", {"valor": _reais(devido)}))
	Eventos.parcela_atrasada.connect(func(_divida: int, parcelas: int) -> void: _caixa("parcela_atrasada", {"parcelas": parcelas}))
	Eventos.patch_novo.connect(func(numero: int) -> void: _caixa("patch_novo", {"numero": numero}))


func _cx_proposta_recebida(p: Dictionary) -> void:
	var data: Dictionary = Calendario.data(int(p["expira_em"]))
	_caixa("proposta_recebida", {"time": p["time"]["nome"], "apelido": p["apelido"], "valor": _reais(int(p["valor"])),
		"expira_em": "%d de %s" % [int(data["dia_do_mes"]), data["nome_mes"]]}, "proposta:%s" % p["id"], str(p["jogador_id"]))


func _cx_proposta_expirou(p: Dictionary) -> void:
	if carreira != null:
		SistemaClube.marcar_ref(carreira, "proposta:%s" % p["id"])
	_caixa("proposta_expirou", {"time": p["time"]["nome"], "apelido": p["apelido"]}, "", str(p["jogador_id"]))


func _cx_jogador_vendido(p: Dictionary) -> void:
	if carreira != null:
		SistemaClube.marcar_ref(carreira, "proposta:%s" % p["id"])
	_caixa("jogador_vendido", {"time": p["time"]["nome"], "apelido": p["apelido"], "valor": _reais(int(p["valor"]))}, "", str(p["jogador_id"]))


func _cx_pede_vaga(id: String, apelido: String, posicao: String) -> void:
	var jogador: Jogador = carreira.pessoa(id) if carreira else null
	_caixa("pede_vaga", {"apelido": apelido, "posicao": SistemaClube.nome_posicao(posicao, jogador.sexo() if jogador else "masculino")},
		"vaga:%s" % id, id, {"posicao": posicao})


func _cx_maestria(id: String, apelido: String, campeao: String, faixa: String) -> void:
	_caixa("maestria_mudou_de_faixa", {"apelido": apelido, "faixa": faixa.capitalize(),
		"campeao": str(Dados.por_id(Dados.campeoes()["campeoes"], campeao).get("nome", campeao))}, "", id,
		{"campeao": campeao, "faixa": faixa})


## Resumo da semana: o texto resume; "dados" traz cada jogador (energia, satisfação, carga, indisposição).
func _cx_resumo_semana(resumo: Dictionary) -> void:
	var livres: int = int(SistemaTreino.regras()["carga"]["turnos_livres"])
	var jogadores: Array[Dictionary] = []
	var acima: int = 0
	var indispostos: int = 0
	var satisfacao: float = 0.0
	for j: Dictionary in resumo.get("jogadores", []):
		var linha: Dictionary = j.duplicate()
		linha["jogador_id"] = str(linha.get("id", ""))
		linha["acima_da_carga"] = maxi(0, int(j.get("carga", 0)) - livres)
		acima += 1 if int(linha["acima_da_carga"]) > 0 else 0
		indispostos += 1 if bool(j.get("indisposto", false)) else 0
		satisfacao += float(j.get("satisfacao", 0.0))
		jogadores.append(linha)
	var partes: Array[String] = []
	partes.append("%d jogador(es) acima da carga de treino." % acima if acima > 0 else "Ninguém passou da carga de treino.")
	if indispostos > 0:
		partes.append("%d indisposto(s) para a próxima semana." % indispostos)
	var media: float = snappedf(satisfacao / jogadores.size(), 0.1) if not jogadores.is_empty() else 0.0
	_caixa("resumo_semana", {"texto": " ".join(partes)}, "", "",
		{"jogadores": jogadores, "acima_da_carga": acima, "indispostos": indispostos, "satisfacao_media": media,
		"turnos_livres": livres})


func _cx_aposentadoria_anunciada(lista: Array[Dictionary]) -> void:
	for j: Dictionary in lista:
		if carreira != null and carreira.organizacao.jogador_por_id(str(j.get("id", ""))) != null:
			_caixa("aposentadoria_anunciada", {"apelido": j.get("apelido", "")}, "", str(j.get("id", "")))


func _cx_aposentadorias(lista: Array[Dictionary]) -> void:
	for j: Dictionary in lista:
		if str(j.get("time", "")) == Organizacao.ID_JOGADOR:
			_caixa("aposentadorias", {"apelido": j.get("apelido", ""), "idade": int(j.get("idade", 0))}, "", str(j.get("id", "")))


func _cx_contrato_vencendo(pessoa: Dictionary, tipo: String, dias: int) -> void:
	if tipo == "jogador":
		var id: String = str(pessoa.get("id", pessoa.get("jogador_id", "")))
		_caixa("contrato_vencendo", {"apelido": pessoa.get("apelido", ""), "dias": dias}, "contrato:%s" % id, id, {"dias": dias})


func _cx_jogo_automatico(jogo: Dictionary) -> void:
	var a: Variant = jogo.get("a", {})
	var b: Variant = jogo.get("b", {})
	_caixa("jogo_automatico", {"texto": "%s x %s." % [(a as Dictionary).get("nome", "") if a is Dictionary else "", (b as Dictionary).get("nome", "") if b is Dictionary else ""]})


func _cx_etapa_encerrada(_r: Dictionary) -> void:
	if carreira == null:
		return
	var h: Array = carreira.organizacao.historico
	_caixa("etapa_encerrada", {"texto": "Você terminou em %dº." % int(h[-1]["posicao"]) if not h.is_empty() else "A etapa terminou."})


func _sexo_tecnico() -> String:
	return carreira.organizacao.tecnico.sexo() if carreira and carreira.organizacao.tecnico else "masculino"


func _nome_tecnico() -> String:
	return carreira.organizacao.tecnico.nome if carreira and carreira.organizacao.tecnico else "O técnico"


func _cx_mundial_definido(estado: Dictionary) -> void:
	var classificado: bool = bool(estado.get("seu_time", {}).get("classificado", false))
	var titulo: String = "Estamos no Mundial!" if classificado else "Mundial definido"
	var texto: String = "Campeões da Nacional, vamos direto à fase suíça. O torneio começa em novembro." if classificado \
		else "O campeão da Nacional representa a nossa região. Só o campeão da etapa 2 vai."
	_caixa("mundial_definido", {"titulo": titulo, "texto": texto}, "", "", {"classificado": classificado})


func _cx_mundial_encerrado(resumo: Dictionary) -> void:
	var seu: String = str(resumo.get("seu_resultado", ""))
	var texto: String = "Somos campeões do mundo!" if seu == "campeao" else (
		"Nossa campanha terminou: %s." % SistemaMundial.nome_da_fase(seu) if not seu.is_empty() else
		"Vitória de %s, da região %s." % [resumo["campeao"]["nome"], resumo.get("campeao_regiao", "")])
	var mvp: Dictionary = resumo.get("mvp", {})
	if not mvp.is_empty():
		texto += " MVP: %s (%s)." % [mvp["apelido"], mvp["time"]["nome"]]
	_caixa("mundial_encerrado", {"campeao": resumo["campeao"]["nome"], "texto": texto}, "", "", {"seu_resultado": seu})


func _caixa(tipo: String, campos: Dictionary, ref: String = "", jogador_id: String = "", dados: Dictionary = {}) -> void:
	if carreira == null:
		return
	SistemaClube.mensagem(carreira, tipo, campos, ref, jogador_id, dados)
	Eventos.caixa_mudou.emit()


static func _reais(valor: int) -> String:
	var texto: String = str(absi(valor))
	var saida: String = ""
	while texto.length() > 3:
		saida = "." + texto.substr(texto.length() - 3) + saida
		texto = texto.substr(0, texto.length() - 3)
	return ("-" if valor < 0 else "") + "R$ " + texto + saida


## Líderes da etapa no formato público: jogadores com apelido e time; campeões com nome.
func _lideres_publicos(liga: Liga) -> Dictionary:
	var brutos: Dictionary = Estatisticas.lideres(liga)
	var saida: Dictionary = {}
	for chave: String in brutos:
		var lista: Array[Dictionary] = []
		for item: Dictionary in brutos[chave]:
			var novo: Dictionary = item.duplicate()
			if chave == "campeoes":
				novo["nome"] = str(Dados.por_id(Dados.campeoes()["campeoes"], item["campeao"]).get("nome", item["campeao"]))
			else:
				novo["time"] = GestaoLiga.nome_do_time(carreira, item["time"])
			lista.append(novo)
		saida[chave] = lista
	return saida


## Estatísticas do jogador na etapa atual da liga do time dele ({} se ainda não jogou).
func _estatisticas_etapa(time_id: String, jogador_id: String) -> Dictionary:
	var liga: Liga = carreira.ligas.get(carreira.liga_do_time(time_id))
	return Estatisticas.resumo(liga, jogador_id) if liga != null else {}


## Seu próximo jogo oficial. Hoje: o compromisso completo (adversário, quem escolhe o lado, série...) com
## "hoje": true. Num dia futuro: {"hoje": false, "dia", "dias_ate", "adversario", "tipo"}. {} se não houver.
func proximo_compromisso() -> Dictionary:
	if carreira == null or carreira.ligas.size() < 2:
		return {}
	var pendente: Dictionary = GestaoLiga.compromisso_pendente(carreira)
	if not pendente.is_empty():
		var hoje: Dictionary = GestaoLiga.compromisso_publico(carreira, pendente)
		hoje["hoje"] = true
		hoje["escalacao"] = GestaoLiga.escalacao_do_jogo(carreira, carreira.organizacao, carreira.dia)
		return hoje
	var mundial: Dictionary = _proximo_do_mundial()
	if not mundial.is_empty():
		return mundial
	var liga: Liga = carreira.ligas.get(carreira.liga_do_time(Organizacao.ID_JOGADOR))
	if liga == null:
		return {}
	for jogo: Dictionary in liga.jogos:
		if int(jogo["dia"]) > carreira.dia and (jogo["a"] == Organizacao.ID_JOGADOR or jogo["b"] == Organizacao.ID_JOGADOR):
			var adv: String = jogo["b"] if jogo["a"] == Organizacao.ID_JOGADOR else jogo["a"]
			return {"hoje": false, "dia": jogo["dia"], "dias_ate": int(jogo["dia"]) - carreira.dia, "tipo": "liga",
				"rodada": jogo["rodada"], "adversario": GestaoLiga.nome_do_time(carreira, adv), "liga": liga.nivel,
				"escalacao": GestaoLiga.escalacao_do_jogo(carreira, carreira.organizacao, int(jogo["dia"]))}
	for serie: Dictionary in liga.series:
		if int(serie["dia"]) > carreira.dia and (serie["a"] == Organizacao.ID_JOGADOR or serie["b"] == Organizacao.ID_JOGADOR):
			var adv2: String = serie["b"] if serie["a"] == Organizacao.ID_JOGADOR else serie["a"]
			return {"hoje": false, "dia": serie["dia"], "dias_ate": int(serie["dia"]) - carreira.dia, "tipo": serie["fase"],
				"adversario": GestaoLiga.nome_do_time(carreira, adv2), "liga": liga.nivel,
				"escalacao": GestaoLiga.escalacao_do_jogo(carreira, carreira.organizacao, int(serie["dia"]))}
	return {}


## Próximo jogo seu no Mundial em andamento. Se a próxima rodada ainda não foi sorteada, o adversário vem
## "A definir" e o dia é o da próxima fase. {} se você não está (ou não está mais) no torneio.
func _proximo_do_mundial() -> Dictionary:
	if not SistemaMundial.em_andamento(carreira) or not carreira.mundial.times.has(Organizacao.ID_JOGADOR):
		return {}
	var liga: Liga = carreira.mundial
	if liga.extra["eliminados"].has(Organizacao.ID_JOGADOR):
		return {}
	for serie: Dictionary in liga.series:
		if String(serie["vencedor"]).is_empty() and int(serie["dia"]) > carreira.dia and (serie["a"] == Organizacao.ID_JOGADOR or serie["b"] == Organizacao.ID_JOGADOR):
			var adv: String = serie["b"] if serie["a"] == Organizacao.ID_JOGADOR else serie["a"]
			return {"hoje": false, "dia": serie["dia"], "dias_ate": int(serie["dia"]) - carreira.dia, "tipo": serie["fase"],
				"adversario": GestaoLiga.nome_do_time(carreira, adv), "liga": SistemaMundial.NIVEL,
				"formato": "MD%d" % (int(serie["vitorias_necessarias"]) * 2 - 1),
				"escalacao": GestaoLiga.escalacao_do_jogo(carreira, carreira.organizacao, int(serie["dia"]))}
	# Próxima rodada ainda sem sorteio: o dia da próxima fase que você joga.
	var m: Dictionary = Calendario.dados()["mundial"]
	var candidatos: Array = []   # [[dia do ano, fase]]
	var avancou: bool = (liga.extra["avancaram_suica"] as Array).has(Organizacao.ID_JOGADOR)
	if liga.fase == "play_in" or (liga.fase == "suica" and not avancou):
		for d: Variant in m["fase_suica"]:
			candidatos.append([int(d), "suica"])
	for fase_mm: String in ["quartas", "semifinal", "final"]:
		candidatos.append([int(m[fase_mm]), fase_mm])
	for par: Array in candidatos:
		var dia: int = SistemaLiga.dia_absoluto(liga.ano, int(par[0]))
		if dia > carreira.dia:
			var fase: String = str(par[1])
			return {"hoje": false, "dia": dia, "dias_ate": dia - carreira.dia, "tipo": fase, "liga": SistemaMundial.NIVEL,
				"adversario": {"id": "", "nome": "A definir", "sigla": "?", "cor": "", "eh_jogador": false},
				"escalacao": GestaoLiga.escalacao_do_jogo(carreira, carreira.organizacao, dia)}
	return {}


## Joga o seu compromisso de hoje no automático (o técnico faz o draft). Numa série, joga só o próximo jogo.
## Retorno: {"ok": true, "jogo": resultado no formato de estado_liga()} ou erro em "compromisso".
func jogar_compromisso_automatico() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var compromisso: Dictionary = GestaoLiga.compromisso_pendente(carreira)
	if compromisso.is_empty():
		return _erro("compromisso", "sem_jogo", "Não há jogo seu hoje.")
	encerrar_draft()
	var liga: Liga = compromisso["liga"]
	var adversario: Organizacao = carreira.organizacao_por_id(GestaoLiga.adversario(compromisso))
	GestaoLiga._preparar_time_do_jogador(carreira, carreira.organizacao)
	var escolhe: String = GestaoLiga.quem_escolhe_lado(carreira, compromisso)
	var bloqueios: Dictionary = {}
	var playoff: bool = compromisso.has("serie")
	if playoff:
		var serie: Dictionary = compromisso["serie"]
		bloqueios = {Organizacao.ID_JOGADOR: SistemaLiga.usados_na_serie(serie, Organizacao.ID_JOGADOR),
			adversario.id: SistemaLiga.usados_na_serie(serie, adversario.id)}
	var semente: int = hash([carreira.semente, carreira.dia, "automatico", randi()])
	var resultado: Dictionary = PartidaOficial.jogar(carreira, carreira.organizacao, adversario, escolhe, bloqueios, semente, playoff)
	var publico: Dictionary
	if playoff:
		publico = {}
	else:
		publico = GestaoLiga.jogo_publico(carreira, liga, compromisso["jogo"])
	var avisos: Array[Dictionary] = GestaoLiga.registrar_jogo_do_jogador(carreira, resultado)
	if playoff:
		publico = GestaoLiga.serie_publica(carreira, compromisso["serie"])
	else:
		publico = GestaoLiga.jogo_publico(carreira, liga, compromisso["jogo"])
	Eventos.elenco_mudou.emit()
	_emitir_avisos(avisos)
	return {"ok": true, "jogo": publico, "venceu": resultado["vencedor"] == Organizacao.ID_JOGADOR}


## Todas as organizações (a sua e as 15 rivais), com liga, força dos titulares e reputação.
func listar_times() -> Array[Dictionary]:
	if carreira == null:
		return []
	var lista: Array[Dictionary] = []
	for time: Organizacao in carreira.todas_organizacoes():
		lista.append(_resumo_time(time))
	return lista


## Detalhe de um time: resumo, técnico, elenco (com a disposição para vender cada jogador) e histórico.
func detalhe_time(id: String) -> Dictionary:
	if carreira == null:
		return {}
	var time: Organizacao = carreira.organizacao_por_id(id)
	if time == null:
		return {}
	var resumo: Dictionary = _resumo_time(time)
	var elenco: Array[Dictionary] = []
	for jogador: Jogador in time.elenco:
		elenco.append(_resumo_jogador_de_time(time, jogador))
	resumo["elenco"] = elenco
	resumo["tecnico"] = time.tecnico.resumo(carreira.dia) if time.tecnico else {}
	resumo["historico"] = time.historico.duplicate(true)
	return resumo


## Jogadores dos times rivais (para buscar reforços). filtros: {"posicao", "time", "ordenar": "nivel"|"idade"|"salario"}.
func listar_jogadores_de_rivais(filtros: Dictionary = {}) -> Array[Dictionary]:
	if carreira == null:
		return []
	var lista: Array[Dictionary] = []
	for time: Organizacao in carreira.rivais.values():
		if filtros.has("time") and str(filtros["time"]) != time.id:
			continue
		for jogador: Jogador in time.elenco:
			if filtros.has("posicao") and jogador.posicao_principal != str(filtros["posicao"]):
				continue
			lista.append(_resumo_jogador_de_time(time, jogador))
	var chave: String = str(filtros.get("ordenar", "nivel"))
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		match chave:
			"idade":
				return a["idade"] < b["idade"]
			"salario":
				return int(a["contrato"].get("salario", 0)) < int(b["contrato"].get("salario", 0))
		return a["nivel_geral"] > b["nivel_geral"])
	return lista


## Notícias do mercado (contratações, transferências, dispensas, aposentadorias, troca de técnico), da mais nova
## para a mais antiga. Cada item: {"dia", "tipo", "jogador_id", "apelido", "de", "para", "valor", "texto"}.
func listar_noticias(limite: int = 50) -> Array[Dictionary]:
	if carreira == null:
		return []
	var lista: Array[Dictionary] = []
	for indice: int in range(carreira.transferencias.size() - 1, -1, -1):
		var noticia: Dictionary = carreira.transferencias[indice].duplicate()
		noticia["texto"] = _texto_noticia(noticia)
		var atual: Jogador = _jogador_em_qualquer_lugar(str(noticia.get("jogador_id", "")))
		if atual:
			noticia["apelido"] = atual.apelido
		lista.append(noticia)
		if lista.size() >= limite:
			break
	return lista


## Propostas de rivais pelos seus jogadores, aguardando resposta.
func listar_propostas() -> Array[Dictionary]:
	if carreira == null:
		return []
	var lista: Array[Dictionary] = []
	for proposta: Dictionary in carreira.propostas:
		lista.append(GestaoLiga.proposta_publica(carreira, proposta))
	return lista


## Responde a uma proposta. acao: "aceitar" | "recusar" | "igualar".
## "igualar" sobe o salário do jogador ao valor oferecido pelo rival para segurá-lo (direito de preferência).
## Proposta pela multa rescisória não pode ser recusada: só aceitar ou igualar (e aí o jogador decide se fica).
## Retorno: {"ok": true, "resultado": "vendido" | "ficou" | "recusada"} ou erro.
func responder_proposta(id: String, acao: String) -> Dictionary:
	var resposta: Dictionary = _responder_proposta(id, acao)
	if resposta.get("ok", false) and carreira != null:
		SistemaClube.marcar_ref(carreira, "proposta:%s" % id)
		Eventos.caixa_mudou.emit()
	return resposta


func _responder_proposta(id: String, acao: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var proposta: Dictionary = {}
	for item: Dictionary in carreira.propostas:
		if item["id"] == id:
			proposta = item
	if proposta.is_empty():
		return _erro("proposta", "proposta_inexistente", "Esta proposta não existe mais.")
	var jogador: Jogador = carreira.organizacao.jogador_por_id(proposta["jogador_id"])
	var time: Organizacao = carreira.rivais.get(proposta["time_id"])
	var publica: Dictionary = GestaoLiga.proposta_publica(carreira, proposta)
	match acao:
		"aceitar":
			if not Transferencias.atleta_aceita(jogador, time, int(proposta["salario"])):
				carreira.propostas.erase(proposta)
				return {"ok": true, "resultado": "ficou", "mensagem": "%s preferiu ficar." % jogador.apelido}
			Transferencias.concluir_proposta(carreira, proposta)
			Eventos.dinheiro_mudou.emit(carreira.organizacao.dinheiro)
			Eventos.jogador_vendido.emit(publica)
			Eventos.elenco_mudou.emit()
			return {"ok": true, "resultado": "vendido", "mensagem": "%s foi vendid%s para %s." % [jogador.apelido, Aparencia.pronomes(jogador.sexo())["fim"], time.nome]}
		"recusar":
			if bool(proposta["pela_multa"]):
				return _erro("proposta", "multa_paga", "O rival pagou a multa rescisória: não dá para recusar. Você pode igualar o salário.")
			carreira.propostas.erase(proposta)
			if int(proposta["salario"]) >= int(jogador.contrato.salario * 1.3):
				jogador.satisfacao = maxf(0.0, jogador.satisfacao - 8.0)
			return {"ok": true, "resultado": "recusada", "mensagem": "Proposta recusada. %s continua no time." % jogador.apelido}
		"igualar":
			carreira.propostas.erase(proposta)
			jogador.contrato.salario = maxi(jogador.contrato.salario, int(proposta["salario"]))
			jogador.lealdade = minf(100.0, jogador.lealdade + 5.0)
			Eventos.elenco_mudou.emit()
			return {"ok": true, "resultado": "ficou", "mensagem": "%s fica, agora ganhando R$ %s por mês." % [jogador.apelido,
				Negociacao._formatar(jogador.contrato.salario)]}
	return _erro("acao", "acao_invalida", "Ação inválida.")


## O que saber antes de propor a compra de um jogador de um rival:
## {"time", "disposicao": "a_venda" | "negociavel" | "nao_vende", "multa", "valor_estimado", "salario_atual",
##  "salario_minimo", "janela_aberta"}. O preço exato que o time pede não é revelado.
func consultar_compra(jogador_id: String) -> Dictionary:
	if carreira == null:
		return {}
	var time: Organizacao = carreira.time_do_jogador(jogador_id)
	if time == null or time.eh_jogador():
		return {}
	var jogador: Jogador = time.jogador_por_id(jogador_id)
	var preco: Dictionary = Transferencias.preco_pedido(carreira, time, jogador)
	return {"time": GestaoLiga.nome_do_time(carreira, time.id), "disposicao": preco["disposicao"], "multa": preco["multa"],
		"valor_estimado": Transferencias.valor_mercado(jogador, carreira.dia), "salario_atual": jogador.contrato.salario if jogador.contrato else 0,
		"salario_minimo": Transferencias.salario_minimo_para_mudar(jogador), "janela_aberta": Calendario.janela_aberta(carreira.dia)}


## Propõe comprar um jogador de um rival: `valor` vai para o time dele (pagar a multa rescisória obriga o time
## a aceitar) e `proposta` é o contrato oferecido ao jogador (mesmo formato de fazer_proposta()).
## Só com a janela de transferências aberta. Times ricos não vendem titulares (só pela multa).
## Retorno: {"ok": true, "aceita": bool, "etapa": "clube" | "jogador", "mensagem", "dica_salario"} ou erro.
func propor_compra(jogador_id: String, valor: int, proposta: Dictionary) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.time_do_jogador(jogador_id)
	if time == null or time.eh_jogador():
		return _erro("jogador", "jogador_inexistente", "Este jogador não está num time rival.")
	if not Calendario.janela_aberta(carreira.dia):
		return _erro("janela", "janela_fechada", "Transferências entre times só com a janela aberta.")
	if carreira.organizacao.elenco.size() >= Organizacao.MAXIMO_ELENCO:
		return _erro("elenco", "elenco_cheio", "O elenco já tem %d jogadores." % Organizacao.MAXIMO_ELENCO)
	var jogador: Jogador = time.jogador_por_id(jogador_id)
	var normalizada: Dictionary = Negociacao.normalizar(proposta, jogador)
	var erro_proposta: String = Negociacao.validar(normalizada)
	if not erro_proposta.is_empty():
		return _erro("proposta", Negociacao.MOTIVO_INVALIDA, erro_proposta)
	var erro_idade: Dictionary = _erro_de_idade(jogador, int(normalizada["duracao_meses"]))
	if not erro_idade.is_empty():
		return erro_idade
	if valor + int(normalizada["luvas"]) > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para a taxa e as luvas.")
	var estado: Dictionary = carreira.negociacoes.get(jogador.id, {"paciencia": Negociacao.paciencia_inicial(jogador), "bloqueado_ate": 0})
	if int(estado["bloqueado_ate"]) >= carreira.dia:
		return _erro("jogador", "negociacao_bloqueada", "%s não quer conversar até o dia %d." % [jogador.apelido, int(estado["bloqueado_ate"]) + 1])
	var preco: Dictionary = Transferencias.preco_pedido(carreira, time, jogador)
	var pela_multa: bool = preco["multa"] > 0 and valor >= int(preco["multa"])
	if not pela_multa and (preco["disposicao"] == "nao_vende" or valor < int(preco["preco"])):
		var recado: String = "%s não vende %s: só pela multa rescisória (R$ %s)." % [time.nome, jogador.apelido, Negociacao._formatar(preco["multa"])] \
			if preco["disposicao"] == "nao_vende" else "%s recusou. A oferta ficou abaixo do que pedem por %s." % [time.nome, jogador.apelido]
		return {"ok": true, "aceita": false, "etapa": "clube", "mensagem": recado, "dica_salario": 0}
	var avaliacao: Dictionary = Negociacao.avaliar(jogador, normalizada, carreira.organizacao.reputacao, false,
		Transferencias.salario_minimo_para_mudar(jogador))
	if not avaliacao["aceita"]:
		estado["paciencia"] = int(estado["paciencia"]) - (2 if avaliacao["ofensiva"] else 1)
		var mensagem: String = avaliacao["mensagem"]
		if int(estado["paciencia"]) <= 0:
			var dias: int = int(Dados.contratos()["negociacao"]["bloqueio_dias"])
			estado["bloqueado_ate"] = carreira.dia + dias - 1
			estado["paciencia"] = Negociacao.paciencia_inicial(jogador)
			mensagem += " %s encerrou a negociação por %d dias." % [Aparencia.pronomes(jogador.sexo())["Ele"], dias]
		carreira.negociacoes[jogador.id] = estado
		return {"ok": true, "aceita": false, "etapa": "jogador", "mensagem": mensagem, "dica_salario": avaliacao["dica_salario"]}
	Transferencias.transferir(carreira, jogador, time, carreira.organizacao, valor, normalizada)
	carreira.registrar_lancamento("Compra de %s (%s)" % [jogador.apelido, time.nome], -valor, "transferencia")
	if int(normalizada["luvas"]) > 0:
		carreira.registrar_lancamento("Luvas de %s" % jogador.apelido, -int(normalizada["luvas"]), "luvas")
	GestaoRivais.escolher_titulares(time)
	Eventos.dinheiro_mudou.emit(carreira.organizacao.dinheiro)
	Eventos.jogador_contratado.emit(_resumo_elenco(jogador))
	Eventos.elenco_mudou.emit()
	return {"ok": true, "aceita": true, "etapa": "jogador", "mensagem": "%s acertou com o seu time!" % jogador.apelido,
		"dica_salario": avaliacao["dica_salario"], "jogador": _resumo_elenco(jogador)}


func _resumo_time(time: Organizacao) -> Dictionary:
	var nivel: String = carreira.liga_do_time(time.id)
	var portes: Dictionary = {"rico": "alto", "estavel": "medio", "modesto": "baixo"}
	return {"id": time.id, "nome": time.nome, "sigla": time.sigla_ou_iniciais(), "cor": time.cor, "eh_jogador": time.eh_jogador(),
		"liga": nivel, "reputacao": roundi(time.reputacao), "forca": roundi(time.forca_titulares()),
		"investimento": portes.get(time.perfil, ""), "ultima_posicao": time.ultima_posicao, "tamanho_elenco": time.elenco.size(),
		"tecnico_nome": time.tecnico.nome if time.tecnico else "", "bandeira_png": time.bandeira_png,
		"regiao": SistemaMundial.regiao_do_time(carreira, time.id),
		"regiao_nome": str(SistemaMundial.regiao(SistemaMundial.regiao_do_time(carreira, time.id)).get("nome", "")),
		"estrangeiro": carreira.estrangeiros.has(time.id)}


func _resumo_jogador_de_time(time: Organizacao, jogador: Jogador) -> Dictionary:
	var resumo: Dictionary = jogador.resumo_publico(carreira.dia)
	resumo["time"] = GestaoLiga.nome_do_time(carreira, time.id)
	resumo["titular"] = time.eh_titular(jogador.id)
	resumo["posicao_titular"] = time.titulares.find_key(jogador.id) if resumo["titular"] else ""
	resumo["estatisticas_etapa"] = _estatisticas_etapa(time.id, jogador.id)
	if carreira.estrangeiros.has(time.id):
		resumo["disposicao"] = "nao_vende"   # times de outras regiões não negociam com a sua
		resumo["estatisticas_etapa"] = _estatisticas_do_mundial(jogador.id)
	elif not time.eh_jogador():
		resumo["disposicao"] = Transferencias.preco_pedido(carreira, time, jogador)["disposicao"]
	return resumo


func _estatisticas_do_mundial(jogador_id: String) -> Dictionary:
	if carreira.mundial == null:
		return {}
	return Estatisticas.resumo(carreira.mundial, jogador_id)


func _texto_noticia(noticia_original: Dictionary) -> String:
	# A notícia guarda o apelido da época; se o jogador ainda existe, mostra o nome atual (pode ter sido renomeado).
	var noticia: Dictionary = noticia_original.duplicate()
	var atual: Jogador = _jogador_em_qualquer_lugar(str(noticia.get("jogador_id", "")))
	if atual:
		noticia["apelido"] = atual.apelido
	var de: String = GestaoLiga.nome_do_time(carreira, str(noticia["de"]))["nome"] if not str(noticia["de"]).is_empty() else ""
	var para: String = GestaoLiga.nome_do_time(carreira, str(noticia["para"]))["nome"] if not str(noticia["para"]).is_empty() else ""
	var valor: String = "R$ " + Negociacao._formatar(int(noticia["valor"]))
	match str(noticia["tipo"]):
		"contratacao":
			return "%s acertou com %s (estava sem time)." % [noticia["apelido"], para]
		"transferencia":
			return "%s trocou %s por %s, por %s." % [noticia["apelido"], de, para, valor]
		"dispensado":
			return "%s dispensou %s." % [de, noticia["apelido"]]
		"contrato_encerrado":
			return "%s deixou %s ao fim do contrato." % [noticia["apelido"], de]
		"aposentadoria":
			return "%s se aposentou." % noticia["apelido"] if de.is_empty() else "%s se aposentou e deixa %s." % [noticia["apelido"], de]
		"aposentadoria_anunciada":
			return "%s anunciou que se aposenta no fim da temporada, aos %d anos." % [noticia["apelido"], int(noticia["valor"])]
		"tecnico_trocado":
			return "%s trocou de técnico: chega %s." % [para, noticia["apelido"]]
		"base":
			return "%s subiu %s da base." % [para, noticia["apelido"]]
	return str(noticia["apelido"])


# --- Etapa 2: leitura de elenco, mercado e técnico ---------------------------

## Opções para montar uma proposta de contrato. Com `jogador_id`, as durações já vêm limitadas pela idade dele
## (contratos encurtam a partir dos 32 e nunca passam da temporada dos 40); "aposentadoria_anunciada" = true
## quer dizer que ele não assina mais nada.
func opcoes_contrato(jogador_id: String = "") -> Dictionary:
	var regras: Dictionary = Dados.contratos()
	var duracoes: Array[int] = []
	for meses: Variant in regras["duracoes_meses"]:
		duracoes.append(int(meses))
	var jogador: Jogador = _jogador_em_qualquer_lugar(jogador_id) if carreira and not jogador_id.is_empty() else null
	if jogador:
		duracoes = [] as Array[int] if jogador.aposentadoria_anunciada else SistemaEvolucao.duracoes_permitidas(jogador, carreira.dia)
	return {
		"aposentadoria_anunciada": jogador.aposentadoria_anunciada if jogador else false,
		"duracoes_meses": duracoes,
		"multa_padrao_meses": int(regras["multa_padrao_meses"]),
		"ego_exige_titular": int(regras["negociacao"]["ego_exige_titular"]),
	}


## Agentes livres. filtros: {"posicao": "meio", "ordenar": "nivel" | "salario" | "idade"} (opcionais).
func listar_mercado(filtros: Dictionary = {}) -> Array[Dictionary]:
	if carreira == null:
		return []
	return SistemaMercado.listar(carreira, filtros)


## Jogadores do elenco, com contrato e indicação de titular.
func listar_elenco() -> Array[Dictionary]:
	if carreira == null:
		return []
	var lista: Array[Dictionary] = []
	for jogador: Jogador in carreira.organizacao.elenco:
		lista.append(_resumo_elenco(jogador))
	return lista


## Titulares atuais: posição -> id do jogador.
func titulares() -> Dictionary:
	return carreira.organizacao.titulares.duplicate() if carreira else {}


## Detalhe de um jogador do elenco ou do mercado. {} se não existir.
func detalhe_jogador(id: String) -> Dictionary:
	if carreira == null:
		return {}
	var jogador: Jogador = carreira.organizacao.jogador_por_id(id)
	if jogador:
		return _resumo_elenco(jogador)
	jogador = carreira.jogador_do_mercado(id)
	if jogador:
		var resumo: Dictionary = jogador.resumo_publico(carreira.dia)
		resumo["negociacao"] = SistemaMercado.estado_negociacao(carreira, jogador)
		resumo["no_elenco"] = false
		return resumo
	return {}


## Quanto custa dispensar um jogador do elenco agora. -1 se ele não estiver no elenco.
func custo_rescisao(id: String) -> int:
	if carreira == null:
		return -1
	var jogador: Jogador = carreira.organizacao.jogador_por_id(id)
	if jogador == null or jogador.contrato == null:
		return -1
	return _custo_rescisao(jogador.contrato)


## Resumo das finanças da organização.
func resumo_financeiro() -> Dictionary:
	if carreira == null:
		return {}
	var dias_por_mes: int = Dados.dias_por_mes()
	var proximo: int = carreira.mes() * dias_por_mes + 1
	return {
		"dinheiro": carreira.organizacao.dinheiro,
		"folha_mensal": carreira.organizacao.folha_mensal(),
		"salarios_atrasados": carreira.organizacao.salarios_atrasados,
		"meses_em_atraso": carreira.organizacao.meses_em_atraso,
		"proximo_pagamento_dia": proximo,
		"dias_ate_pagamento": proximo - carreira.dia,
		"verba_mensal": Financas.verba_mensal(carreira.nivel_liga, carreira.organizacao.ultima_posicao),
		"parcela_emprestimo": int(carreira.organizacao.emprestimo.get("parcela", 0)),
		"saldo_mensal_previsto": Financas.verba_mensal(carreira.nivel_liga, carreira.organizacao.ultima_posicao)
			- carreira.organizacao.folha_mensal() - int(carreira.organizacao.emprestimo.get("parcela", 0)),
		# Total a pagar no próximo dia 1: folha + parcela + tudo o que está atrasado.
		"gastos_previstos": carreira.organizacao.folha_mensal() + int(carreira.organizacao.emprestimo.get("parcela", 0))
			+ carreira.organizacao.salarios_atrasados + int(carreira.organizacao.emprestimo.get("divida_atrasada", 0)),
		"divida_atrasada": int(carreira.organizacao.emprestimo.get("divida_atrasada", 0)),
	}


## Livro de lançamentos, do mais novo para o mais antigo: [{dia, data_texto, descricao, valor, categoria}].
## valor > 0 é entrada; < 0 é saída. categoria: "capital", "verba", "salarios", "luvas", "rescisao", "tecnico", "emprestimo", "treino",
## "patrocinio", "eventos"
## (relaxar, psicólogo, prêmios, confraternização e treino do técnico).
func listar_lancamentos(limite: int = 50) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	if carreira == null:
		return saida
	for indice: int in range(carreira.lancamentos.size() - 1, -1, -1):
		if saida.size() >= limite:
			break
		var item: Dictionary = carreira.lancamentos[indice].duplicate()
		item["data_texto"] = String(Calendario.data(int(item["dia"]))["texto"])
		saida.append(item)
	return saida


## Troca a bandeira da organização (PNG 240×208 em base64; "" volta à arte padrão).
## Retorno: {"ok": true} ou {"ok": false, "erros": {"bandeira": "mensagem"}}. Vai para o save no próximo salvar().
func definir_bandeira(png_base64: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var codigo: String = Bandeira.validar(png_base64)
	if not codigo.is_empty():
		return _erro("bandeira", codigo, Bandeira.mensagem_erro(codigo))
	carreira.organizacao.bandeira_png = png_base64
	Eventos.bandeira_mudou.emit(png_base64)
	return {"ok": true}


## Tamanhos de anúncio para técnico: [{id, nome, candidatos, custo, dias_espera}].
func listar_anuncios() -> Array[Dictionary]:
	return SistemaTecnicos.listar_anuncios()


## Prévia de quantos dias os candidatos levariam para chegar com esta oferta.
func prever_espera_anuncio(tamanho: String, oferta_minima: int) -> int:
	return SistemaTecnicos.dias_de_espera(tamanho, oferta_minima)


## Anúncio em andamento: {} se não houver, ou {"tamanho", "oferta_minima", "dia_chegada", "dias_restantes"}.
func estado_anuncio() -> Dictionary:
	if carreira == null or carreira.anuncio_tecnico.is_empty():
		return {}
	var estado: Dictionary = carreira.anuncio_tecnico.duplicate()
	estado["dias_restantes"] = maxi(0, int(estado["dia_chegada"]) - carreira.dia)
	return estado


## Candidatos a técnico disponíveis (já responderam ao anúncio).
func listar_candidatos_tecnico() -> Array[Dictionary]:
	if carreira == null:
		return []
	var lista: Array[Dictionary] = []
	for candidato: Dictionary in carreira.candidatos_tecnico:
		var resumo: Dictionary = (candidato["tecnico"] as Tecnico).resumo(carreira.dia)
		resumo["expira_em"] = candidato["expira_em"]
		resumo["dias_para_expirar"] = maxi(0, int(candidato["expira_em"]) - carreira.dia)
		lista.append(resumo)
	return lista


## Técnico atual, ou {} se não houver.
func tecnico_atual() -> Dictionary:
	if carreira == null or carreira.organizacao.tecnico == null:
		return {}
	var time: Organizacao = carreira.organizacao
	var resumo: Dictionary = time.tecnico.resumo(carreira.dia)
	var f: Dictionary = time.convivencia.get("tecnico_ferias", {})
	resumo["ferias"] = {} if f.is_empty() else {"inicio": int(f["inicio"]), "volta_no_dia": int(f["ate"]) + 1, "forcadas": bool(f.get("forcadas", false))}
	resumo["rendimento"] = roundi(SistemaTecnicos.rendimento(time.tecnico) * 100.0)
	resumo["dias_de_ferias"] = SistemaTecnicos.dias_de_ferias(time.tecnico)
	resumo["treinando"] = SistemaTreino.tecnico_treinando(time, carreira.dia)
	return resumo


## Manda o técnico de férias agora. Os dias são proporcionais ao cansaço (até 1 mês); na volta, o cansaço zera.
## Enquanto isso o time fica sem ele (bônus de Macro, Conhecimento, Olheiro e treino), e o salário segue normal.
## Retorno: {"ok", "dias", "volta_no_dia"}.
func tirar_ferias_tecnico() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.organizacao
	if time.tecnico == null:
		return _erro("tecnico", "sem_tecnico", "O time não tem técnico.")
	if SistemaTecnicos.de_ferias(time, carreira.dia):
		return _erro("tecnico", "ja_de_ferias", "O técnico já está de férias.")
	if SistemaTreino.tecnico_treinando(time, carreira.dia):
		return _erro("tecnico", "treinando", "O técnico está treinando. Espere ele voltar.")
	if time.tecnico.cansaco < 1.0:
		return _erro("tecnico", "sem_cansaco", "O técnico está descansado e não precisa de férias.")
	var dias: int = SistemaTecnicos.dias_de_ferias(time.tecnico)
	time.convivencia["tecnico_ferias"] = {"inicio": carreira.dia, "ate": carreira.dia + dias - 1, "forcadas": false}
	Eventos.tecnico_saiu_de_ferias.emit(dias, carreira.dia + dias)
	return {"ok": true, "dias": dias, "volta_no_dia": carreira.dia + dias}


# --- Etapa 2: ações ----------------------------------------------------------

## Faz uma proposta de contrato a um agente livre.
## proposta: {"salario", "duracao_meses", "luvas", "multa_rescisoria", "bonus_titulo", "bonus_mundial", "clausula_titular"}
## Campos ausentes usam o padrão (salário pedido, 12 meses, sem luvas, multa de 12 salários, sem bônus).
## Retorno: {"ok": true, "aceita": bool, "mensagem": String, "dica_salario": int, "paciencia": int, "bloqueado": bool}
##       ou {"ok": false, "erros": {...}} para pedidos impossíveis (elenco cheio, sem dinheiro para as luvas...).
func fazer_proposta(jogador_id: String, proposta: Dictionary) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var jogador: Jogador = carreira.jogador_do_mercado(jogador_id)
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Este jogador não está no mercado.")
	if carreira.organizacao.elenco.size() >= Organizacao.MAXIMO_ELENCO:
		return _erro("elenco", "elenco_cheio", "O elenco já tem %d jogadores." % Organizacao.MAXIMO_ELENCO)
	return _negociar(jogador, proposta, false)


## Propõe a renovação do contrato de um jogador do elenco (a partir de 90 dias do fim).
## Mesmo formato de proposta e de retorno de fazer_proposta().
func renovar_contrato(jogador_id: String, proposta: Dictionary) -> Dictionary:
	var resposta: Dictionary = _renovar_contrato(jogador_id, proposta)
	if bool(resposta.get("aceita", false)) and carreira != null:
		SistemaClube.marcar_ref(carreira, "contrato:%s" % jogador_id)
		Eventos.caixa_mudou.emit()
	return resposta


func _renovar_contrato(jogador_id: String, proposta: Dictionary) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var jogador: Jogador = carreira.organizacao.jogador_por_id(jogador_id)
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Este jogador não está no elenco.")
	var regra: Dictionary = Dados.contratos()["renovacao"]
	var restantes: int = jogador.contrato.dias_restantes(carreira.dia) if jogador.contrato else 0
	if restantes > int(regra["dias_restantes_para_renovar"]):
		return _erro("jogador", "cedo_para_renovar",
			"A renovação só pode ser proposta a partir de %d dias do fim do contrato." % int(regra["dias_restantes_para_renovar"]))
	if jogador.satisfacao < float(regra["satisfacao_minima"]):
		return {"ok": true, "aceita": false, "mensagem": "%s está insatisfeit%s e não quer renovar." % [jogador.apelido, Aparencia.pronomes(jogador.sexo())["fim"]],
			"dica_salario": 0, "paciencia": 0, "bloqueado": false}
	return _negociar(jogador, proposta, true)


## Dispensa um jogador do elenco, pagando a rescisão (ver custo_rescisao()). Ele volta ao mercado.
func dispensar_jogador(jogador_id: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var jogador: Jogador = carreira.organizacao.jogador_por_id(jogador_id)
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Este jogador não está no elenco.")
	var custo: int = _custo_rescisao(jogador.contrato) if jogador.contrato else 0
	if custo > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para pagar a rescisão (R$ %s)." % Negociacao._formatar(custo))
	_mudar_dinheiro(-custo, "Rescisão de %s" % jogador.apelido, "rescisao")
	_remover_do_elenco(jogador, "dispensado")
	return {"ok": true, "custo": custo}


## Define os titulares. titulares: {"topo": id, "selva": id, ...}. Posições ausentes ficam sem titular.
## Um jogador pode ser titular fora da posição principal (rende conforme a afinidade).
func definir_titulares(novos: Dictionary) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var usados: Array[String] = []
	for posicao: String in novos:
		var id: String = str(novos[posicao])
		if not posicao in Jogador.POSICOES:
			return _erro("titulares", "posicao_invalida", "Posição inválida: %s." % posicao)
		if carreira.organizacao.jogador_por_id(id) == null:
			return _erro("titulares", "jogador_inexistente", "Um dos jogadores não está no elenco.")
		if id in usados:
			return _erro("titulares", "jogador_repetido", "Um jogador não pode ocupar duas posições.")
		usados.append(id)
	# Quem perde a vaga para um colega melhor na mesma posição sente no ego.
	for posicao: String in carreira.organizacao.titulares:
		var saindo: Jogador = carreira.organizacao.jogador_por_id(str(carreira.organizacao.titulares[posicao]))
		var entrando: Jogador = carreira.organizacao.jogador_por_id(str(novos.get(posicao, "")))
		if saindo and entrando and saindo != entrando and not usados.has(saindo.id) \
				and entrando.nivel_geral(posicao) > saindo.nivel_geral(posicao):
			SistemaTreino.mudar_ego(carreira, saindo, float(SistemaTreino.regras()["ego"]["perdeu_titularidade"]))
	carreira.organizacao.convivencia.erase("titular_original")
	carreira.organizacao.titulares.clear()
	for posicao: String in novos:
		carreira.organizacao.titulares[posicao] = str(novos[posicao])
	Eventos.elenco_mudou.emit()
	return {"ok": true}


## Publica um anúncio de vaga de técnico. Cobra o custo do anúncio na hora.
## tamanho: "pequeno" | "medio" | "grande". oferta_minima: salário mensal oferecido (reais).
func publicar_anuncio(tamanho: String, oferta_minima: int) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var regra: Dictionary = Dados.tecnicos()
	var anuncio: Dictionary = Dados.por_id(regra["anuncios"], tamanho)
	if anuncio.is_empty():
		return _erro("tamanho", "tamanho_invalido", "Escolha o tamanho do anúncio.")
	if not carreira.anuncio_tecnico.is_empty():
		return _erro("anuncio", "anuncio_ativo", "Já existe um anúncio em andamento.")
	if oferta_minima < int(regra["oferta"]["minima"]):
		return _erro("oferta_minima", "oferta_baixa", "A oferta mínima é R$ %s." % Negociacao._formatar(int(regra["oferta"]["minima"])))
	if int(anuncio["custo"]) > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para o anúncio.")
	_mudar_dinheiro(-int(anuncio["custo"]), "Anúncio de técnico (%s)" % str(anuncio.get("nome", tamanho)), "tecnico")
	var espera: int = SistemaTecnicos.dias_de_espera(tamanho, oferta_minima)
	carreira.anuncio_tecnico = {"tamanho": tamanho, "oferta_minima": oferta_minima, "dia_chegada": carreira.dia + espera}
	return {"ok": true, "dias_espera": espera}


## Contrata um candidato a técnico pelo salário que ele pede. Exige que não haja técnico atual.
func contratar_tecnico(candidato_id: String, duracao_meses: int) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	if carreira.organizacao.tecnico != null:
		return _erro("tecnico", "ja_tem_tecnico", "Dispense o técnico atual antes de contratar outro.")
	if not float(duracao_meses) in Dados.contratos()["duracoes_meses"]:
		return _erro("duracao_meses", "duracao_invalida", "Duração inválida.")
	for indice: int in range(carreira.candidatos_tecnico.size()):
		var tecnico: Tecnico = carreira.candidatos_tecnico[indice]["tecnico"]
		if tecnico.id == candidato_id:
			var contrato: Contrato = Contrato.new()
			contrato.salario = tecnico.salario_pedido
			contrato.duracao_meses = duracao_meses
			contrato.dia_inicio = carreira.dia
			contrato.dia_fim = carreira.dia + duracao_meses * Dados.dias_por_mes() - 1
			contrato.multa_rescisoria = tecnico.salario_pedido * int(Dados.contratos()["multa_padrao_meses"])
			tecnico.contrato = contrato
			carreira.organizacao.tecnico = tecnico
			carreira.organizacao.convivencia.erase("tecnico_ferias")
			carreira.candidatos_tecnico.clear()
			# Agenda ainda vazia: o técnico novo monta a semana (o gestor pode mudar quando quiser).
			if SistemaTreino.agenda_vazia(carreira.organizacao):
				carreira.organizacao.agenda["modelo"] = "do_tecnico"
				Eventos.agenda_mudou.emit()
			Eventos.tecnico_contratado.emit(tecnico.resumo(carreira.dia))
			return {"ok": true}
	return _erro("candidato", "candidato_inexistente", "Este candidato não está mais disponível.")


## Dispensa o técnico atual, pagando a rescisão.
func dispensar_tecnico() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	if carreira.organizacao.tecnico == null:
		return _erro("tecnico", "sem_tecnico", "Não há técnico para dispensar.")
	var tecnico: Tecnico = carreira.organizacao.tecnico
	var custo: int = _custo_rescisao(tecnico.contrato) if tecnico.contrato else 0
	if custo > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para pagar a rescisão (R$ %s)." % Negociacao._formatar(custo))
	_mudar_dinheiro(-custo, "Rescisão do técnico %s" % tecnico.nome, "rescisao")
	carreira.organizacao.tecnico = null
	carreira.organizacao.convivencia.erase("tecnico_ferias")
	Eventos.tecnico_saiu.emit(tecnico.resumo(carreira.dia), "dispensado")
	return {"ok": true, "custo": custo}


## Avança o calendário. Processa salários (início de cada mês), avisos e fim de contratos,
## chegada e validade dos candidatos a técnico e renovação do mercado.
func avancar_dia(dias: int = 1) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	for vez: int in range(maxi(1, dias)):
		carreira.dia += 1
		_processar_dia()
		Eventos.dia_avancou.emit(resumo_carreira())
		if carreira.encerrada:
			break
	return {"ok": true, "resumo": resumo_carreira()}


## Sinais que interrompem avancar_ate_evento(): algo que o jogador provavelmente quer ver.
const EVENTOS_QUE_PARAM: Array[String] = [
	"contrato_vencendo", "candidatos_chegaram", "jogador_saiu", "tecnico_saiu",
	"salarios_pagos", "salarios_atrasados", "verba_recebida", "parcela_paga",
	"parcela_atrasada", "emprestimo_quitado", "falencia",
	"dia_de_jogo", "proposta_recebida", "jogador_vendido", "etapa_encerrada", "liga_mudou", "jogo_automatico",
	"indisposicao", "pede_para_sair", "pede_vaga", "promessa_quebrada", "maestria_mudou_de_faixa", "tecnico_voltou_do_treino",
]
var _eventos_do_dia: Array[String] = []


## Avança dia a dia até acontecer algo relevante (aviso de contrato, candidatos, pagamentos, saída de jogador,
## falência) ou até `maximo` dias. Retorno: {"ok", "dias_avancados", "eventos": [nomes dos sinais], "resumo"}.
## Os sinais de cada dia continuam sendo emitidos normalmente.
func avancar_ate_evento(maximo: int = 30) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var observadores: Array[Callable] = []
	for nome: String in EVENTOS_QUE_PARAM:
		var observador: Callable = func(_a: Variant = null, _b: Variant = null, _c: Variant = null, _d: Variant = null) -> void:
			_eventos_do_dia.append(nome)
		Eventos.connect(nome, observador)
		observadores.append(observador)
	var dias: int = 0
	_eventos_do_dia.clear()
	while dias < maxi(1, maximo) and _eventos_do_dia.is_empty() and not carreira.encerrada:
		avancar_dia(1)
		dias += 1
	for indice: int in range(EVENTOS_QUE_PARAM.size()):
		Eventos.disconnect(EVENTOS_QUE_PARAM[indice], observadores[indice])
	var eventos: Array[String] = _eventos_do_dia.duplicate()
	_eventos_do_dia.clear()
	return {"ok": true, "dias_avancados": dias, "eventos": eventos, "resumo": resumo_carreira()}


# --- Etapa 2: interno --------------------------------------------------------

# --- Agenda, treino e convivência (03/12) --------------------------------------------------------

## Atividades da agenda com ganhos, energia e custo, para a tela montar a grade.
## [{"id", "nome", "tipo" ("treino" | "leve"), "ganhos": {atributo: valor por turno}, "energia", "custo",
##   "maestria_principal", "maestria_secundario", "exige_elenco", "aviso_suporte"}]
func atividades_treino() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var atividades: Dictionary = SistemaTreino.regras()["atividades"]
	for id: String in atividades:
		var a: Dictionary = atividades[id]
		lista.append({"id": id, "nome": a["nome"], "tipo": a["tipo"], "ganhos": (a["ganhos"] as Dictionary).duplicate(),
			"energia": a["energia"], "custo": int(a["custo"]), "maestria_principal": float(a.get("maestria_principal", 0.0)),
			"maestria_secundario": float(a.get("maestria_secundario", 0.0)), "exige_elenco": int(a.get("exige_elenco", 0)),
			"aviso_suporte": bool(a.get("aviso_suporte", false))})
	return lista


## Agenda da semana. A carreira começa com a semana vazia (turno "" = jogador livre: descansa e não treina);
## só um técnico monta a semana sozinho ("do_tecnico", que ele ativa ao ser contratado se a agenda estiver vazia).
## Retorno: {"modelo": id ("vazia" | "leve" | "equilibrado" | "intenso" | "do_tecnico") ou
## "personalizado", "tecnico_monta": bool (há técnico para o modelo "do_tecnico"), "modelos": {id: [14 turnos]}, "dia_da_semana": 0 a 6 (0 = segunda), "capitao_id",
## "jogadores": [{"id", "apelido", "turnos": [14], "proprios": bool, "x1_principal", "x1_secundario"}]}.
## Turnos: manhã e tarde de segunda a domingo; cada turno é o id de uma atividade (atividades_treino()).
func agenda() -> Dictionary:
	if carreira == null:
		return {}
	var time: Organizacao = carreira.organizacao
	var modelo: Variant = time.agenda.get("modelo", SistemaTreino.regras()["modelo_inicial"])
	var jogadores: Array[Dictionary] = []
	for jogador: Jogador in time.elenco:
		var st: Dictionary = SistemaTreino.estado(jogador)
		jogadores.append({"id": jogador.id, "apelido": jogador.apelido, "turnos": SistemaTreino.turnos_da_semana(time, jogador),
			"proprios": time.agenda.get("por_jogador", {}).has(jogador.id),
			"x1_principal": st["x1_principal"], "x1_secundario": st["x1_secundario"]})
	var modelos: Dictionary = SistemaTreino.modelos().duplicate(true)
	var festa: Dictionary = SistemaTreino.regras()["confraternizacao"]
	var confraternizacao: Dictionary = {"custo": int(festa["custo"]),
		"disponivel": int(time.convivencia.get("confraternizacao_mes", -1)) != _mes_atual(),
		"dinheiro_suficiente": int(festa["custo"]) <= time.dinheiro}
	return {"modelo": modelo if modelo is String else "personalizado", "modelos": modelos,
		"tecnico_monta": time.tecnico != null, "confraternizacao": confraternizacao,
		"dia_da_semana": SistemaTreino.dia_da_semana(carreira.dia), "capitao_id": time.capitao_id, "jogadores": jogadores}


## Define a agenda. modelo: id de modelo pronto ou lista de 14 turnos (null mantém o atual).
## por_jogador: {jogador_id: lista de 14 turnos, ou null para voltar ao modelo do time}.
func definir_agenda(modelo: Variant = null, por_jogador: Dictionary = {}) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.organizacao
	var erro: Dictionary = _validar_agenda(time, modelo, por_jogador)
	if not erro.is_empty():
		return erro
	time.agenda = _agenda_com(time.agenda, modelo, por_jogador)
	Eventos.agenda_mudou.emit()
	return {"ok": true, "agenda": agenda()}


## Previsão de 7 dias para um rascunho de agenda (mesmos parâmetros de definir_agenda), sem gravar nada,
## sem avançar o tempo e sem emitir agenda_mudou. Sem parâmetros, prevê a agenda aplicada.
## Retorno: {"ok": true, "previsao": [mesmo formato de previsao_semana()]} ou os erros de definir_agenda.
func prever_agenda(modelo: Variant = null, por_jogador: Dictionary = {}) -> Dictionary:
	if carreira == null:
		return _erro("carreira", "sem_carreira", "Nenhuma carreira aberta.")
	var time: Organizacao = carreira.organizacao
	var erro: Dictionary = _validar_agenda(time, modelo, por_jogador)
	if not erro.is_empty():
		return erro
	var aplicada: Dictionary = time.agenda
	time.agenda = _agenda_com(aplicada, modelo, por_jogador)
	var previsao: Array[Dictionary] = previsao_semana()
	time.agenda = aplicada
	return {"ok": true, "previsao": previsao}


func _validar_agenda(time: Organizacao, modelo: Variant, por_jogador: Dictionary) -> Dictionary:
	if modelo != null:
		if modelo is String:
			if not (SistemaTreino.modelos().has(modelo) or modelo == "do_tecnico" or modelo == "vazia"):
				return _erro("modelo", "modelo_invalido", "Modelo de semana desconhecido.")
			if modelo == "do_tecnico" and time.tecnico == null:
				return _erro("modelo", "sem_tecnico", "Só um técnico monta a semana sozinho. Contrate um técnico ou preencha a agenda.")
		else:
			var erro: String = SistemaTreino.validar_turnos(modelo)
			if not erro.is_empty():
				return _erro("modelo", "turnos_invalidos", erro)
	for id: String in por_jogador:
		if time.jogador_por_id(id) == null:
			return _erro("por_jogador", "jogador_inexistente", "Um dos jogadores não está no elenco.")
		if por_jogador[id] != null:
			var erro_jogador: String = SistemaTreino.validar_turnos(por_jogador[id])
			if not erro_jogador.is_empty():
				return _erro("por_jogador", "turnos_invalidos", erro_jogador)
	return {}


## Cópia da agenda com as mudanças aplicadas (não mexe na original).
func _agenda_com(base: Dictionary, modelo: Variant, por_jogador: Dictionary) -> Dictionary:
	var nova: Dictionary = base.duplicate(true)
	if modelo != null:
		nova["modelo"] = modelo if modelo is String else (modelo as Array).map(func(a: Variant) -> String: return str(a))
	var proprios: Dictionary = nova.get("por_jogador", {})
	for id: String in por_jogador:
		if por_jogador[id] == null:
			proprios.erase(id)
		else:
			proprios[id] = (por_jogador[id] as Array).map(func(a: Variant) -> String: return str(a))
	nova["por_jogador"] = proprios
	return nova


## Copia a semana de um jogador para outros.
func copiar_agenda(de_id: String, para_ids: Array) -> Dictionary:
	var time: Organizacao = carreira.organizacao if carreira else null
	if time == null or time.jogador_por_id(de_id) == null:
		return _erro("de", "jogador_inexistente", "Jogador não encontrado no elenco.")
	var turnos: Array = SistemaTreino.turnos_da_semana(time, time.jogador_por_id(de_id)).duplicate()
	var mapa: Dictionary = {}
	for id: Variant in para_ids:
		mapa[str(id)] = turnos.duplicate()
	return definir_agenda(null, mapa)


## Campeões que o jogador treina no X1 ("" para nenhum). O principal ganha o dobro do secundário.
func escolher_campeoes_x1(jogador_id: String, principal: String, secundario: String = "") -> Dictionary:
	var jogador: Jogador = carreira.organizacao.jogador_por_id(jogador_id) if carreira else null
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Jogador não encontrado no elenco.")
	for id: String in [principal, secundario]:
		if not id.is_empty() and not jogador.dominio_campeoes.has(id):
			return _erro("campeao", "campeao_inexistente", "Campeão desconhecido: %s." % id)
	if not principal.is_empty() and principal == secundario:
		return _erro("secundario", "repetido", "Escolha dois campeões diferentes.")
	var st: Dictionary = SistemaTreino.estado(jogador)
	st["x1_principal"] = principal
	st["x1_secundario"] = secundario
	Eventos.agenda_mudou.emit()
	return {"ok": true}


## Previsão dos próximos 7 dias com a agenda atual, sem mexer em nada:
## [{"id", "apelido", "energia", "turnos_de_treino", "acima_da_carga", "risco_indisposicao" (0 a 1), "custo",
## "curva": [15 energias: hoje, depois da manhã e no fim de cada dia], "pela_metade" (turnos cansados demais),
## "ganhos": {atributo: quanto anda na semana} (só os que mudam)}].
func previsao_semana() -> Array[Dictionary]:
	if carreira == null:
		return []
	return SistemaTreino.previsao_semana(carreira, _dias_de_jogo(carreira.dia + 1, carreira.dia + 7))


## O que o elenco fez no último dia que passou, para a tela animar os ganhos de verdade. Vazio antes do primeiro dia
## avançado e logo depois de carregar um save.
## [{"id", "apelido", "jogo" (dia de jogo oficial: ninguém treina), "energia_antes", "energia" (depois da noite),
##   "turnos": [{"atividade", "ganhos": {atributo: quanto andou}, "energia"}] (manhã e tarde; [] em dia de jogo),
##   "subiu": [atributos que ganharam um ponto inteiro no dia]}].
func treino_do_dia() -> Array[Dictionary]:
	return carreira.treino_do_dia.duplicate(true) if carreira else ([] as Array[Dictionary])


## Dias com jogo oficial do seu time entre dois dias (inclusive).
func _dias_de_jogo(inicio: int, fim: int) -> Array:
	var dias: Array = []
	var liga: Liga = carreira.ligas.get(carreira.liga_do_time(Organizacao.ID_JOGADOR))
	if liga == null:
		return dias
	for jogo: Dictionary in liga.jogos:
		var d: int = int(jogo["dia"])
		if d >= inicio and d <= fim and (jogo["a"] == Organizacao.ID_JOGADOR or jogo["b"] == Organizacao.ID_JOGADOR):
			dias.append(d)
	for serie: Dictionary in liga.series:
		var d2: int = int(serie["dia"])
		if d2 >= inicio and d2 <= fim and (serie["a"] == Organizacao.ID_JOGADOR or serie["b"] == Organizacao.ID_JOGADOR):
			dias.append(d2)
	# Mundial: os dias em que você pode jogar (rodadas ainda não sorteadas contam).
	if SistemaMundial.em_andamento(carreira) and carreira.mundial.times.has(Organizacao.ID_JOGADOR) \
			and not carreira.mundial.extra["eliminados"].has(Organizacao.ID_JOGADOR):
		var primeiro: int = int(Calendario.dados()["mundial"]["fase_suica"][0])   # você entra direto na suíça
		for dia_do_ano: int in Calendario.dias_de_jogo_do_mundial():
			var d3: int = SistemaLiga.dia_absoluto(carreira.mundial.ano, dia_do_ano)
			if dia_do_ano >= primeiro and d3 >= inicio and d3 <= fim:
				dias.append(d3)
	return dias


## Bootcamp: janela aberta hoje e se dá para fazer. {} fora das janelas (pausa de junho; antes do Mundial, se
## classificado). {"id", "nome", "dias", "custo", "pessoas", "ultimo_inicio", "feito", "motivo", "ativo": {} ou
## {"inicio", "ate", "janela"}}. motivo: "" (pode) | "ja_feito" | "em_andamento" | "nao_classificado" | "sem_elenco" | "sem_dinheiro".
func bootcamp() -> Dictionary:
	if carreira == null:
		return {}
	var saida: Dictionary = SistemaTreino.bootcamp_disponivel(carreira)
	var ativo: Dictionary = carreira.organizacao.convivencia.get("bootcamp", {})
	if saida.is_empty() and ativo.is_empty():
		return {}
	saida["ativo"] = ativo.duplicate()
	return saida


## Leva o elenco ao bootcamp hoje: 7 dias, treinos +50%, energia cheia no fim. Retorno: {"ok", "ate", "custo"}.
func iniciar_bootcamp() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var janela: Dictionary = SistemaTreino.bootcamp_disponivel(carreira)
	if janela.is_empty():
		return _erro("bootcamp", "fora_da_janela", "Bootcamp só na pausa de junho ou antes do Mundial.")
	var textos: Dictionary = {"ja_feito": "O bootcamp desta janela já foi feito.", "em_andamento": "O elenco já está no bootcamp.",
		"nao_classificado": "O bootcamp antes do Mundial é só para quem se classificou.",
		"sem_elenco": "É preciso ter pelo menos 5 jogadores.", "sem_dinheiro": "Não há dinheiro em caixa para o bootcamp."}
	if not str(janela["motivo"]).is_empty():
		return _erro("bootcamp", str(janela["motivo"]), str(textos.get(janela["motivo"], "")))
	var dias: int = int(janela["dias"])
	if not _dias_de_jogo(carreira.dia, carreira.dia + dias - 1).is_empty():
		return _erro("bootcamp", "dia_de_jogo", "O bootcamp não pode pegar dia de jogo oficial.")
	_mudar_dinheiro(-int(janela["custo"]), "Bootcamp (%s)" % janela["nome"], "treino")
	var b: Dictionary = SistemaTreino.iniciar_bootcamp(carreira, str(janela["id"]))
	Eventos.bootcamp_iniciado.emit(int(b["ate"]))
	return {"ok": true, "ate": int(b["ate"]), "custo": int(janela["custo"])}


## Conversa individual: "elogiar", "cobrar" ou "prometer" (tempo de jogo). Uma por jogador a cada 14 dias.
## Retorno: {"ok": true, "jogador": resumo} ou erro em "tipo" / "jogador".
func conversar(jogador_id: String, tipo: String) -> Dictionary:
	var resposta: Dictionary = _conversar(jogador_id, tipo)
	if bool(resposta.get("ok", false)) and carreira != null:
		# Conversar é responder ao pedido de vaga ou de saída.
		SistemaClube.marcar_ref(carreira, "vaga:%s" % jogador_id)
		SistemaClube.marcar_ref(carreira, "saida:%s" % jogador_id)
		Eventos.caixa_mudou.emit()
	return resposta


func _conversar(jogador_id: String, tipo: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.organizacao
	var jogador: Jogador = time.jogador_por_id(jogador_id)
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Jogador não encontrado no elenco.")
	if not tipo in SistemaTreino.TIPOS_CONVERSA:
		return _erro("tipo", "tipo_invalido", "Conversa desconhecida.")
	var r: Dictionary = SistemaTreino.regras()["conversa"]
	var st: Dictionary = SistemaTreino.estado(jogador)
	var espera: int = int(st["ultima_conversa"]) + int(r["intervalo_dias"]) - carreira.dia
	if espera > 0:
		return _erro("jogador", "conversa_recente", "Vocês conversaram há pouco. Espere mais %d dias." % espera)
	var ego_alto: bool = jogador.ego > int(SistemaTreino.regras()["carga"]["ego_alto"])
	match tipo:
		"elogiar":
			var ganho: float = float(r["elogiar"]["satisfacao"])
			if carreira.dia - int(st["ultimo_elogio"]) < int(r["elogiar"]["repeticao_dias"]):
				ganho *= float(r["elogiar"]["repeticao_fator"])
			SistemaTreino.mudar_satisfacao(time, jogador, ganho)
			if ego_alto:
				SistemaTreino.mudar_ego(carreira, jogador, float(SistemaTreino.regras()["ego"]["elogio_ego_alto"]))
			st["ultimo_elogio"] = carreira.dia
		"cobrar":
			var queda: float = float(r["cobrar"]["satisfacao"]) * (float(r["cobrar"]["multiplicador_ego_alto"]) if ego_alto else 1.0)
			SistemaTreino.mudar_satisfacao(time, jogador, queda)
			SistemaTreino.mudar_ego(carreira, jogador, float(SistemaTreino.regras()["ego"]["cobranca"]))
			if int(jogador.atributos.get("mental", 0)) >= int(r["cobrar"]["mental_minimo"]):
				st["cobrado_ate"] = carreira.dia + int(r["cobrar"]["bonus_dias"])
		"prometer":
			if time.eh_titular(jogador.id):
				return _erro("tipo", "ja_titular", "%s já é titular." % jogador.apelido)
			if not (st["promessa"] as Dictionary).is_empty():
				return _erro("tipo", "promessa_ativa", "Já existe uma promessa para %s." % jogador.apelido)
			SistemaTreino.mudar_satisfacao(time, jogador, float(r["prometer"]["satisfacao"]))
			st["promessa"] = {"ate": carreira.dia + int(r["prometer"]["dias"]), "jogos": 0, "titular": 0}
	st["ultima_conversa"] = carreira.dia
	Eventos.elenco_mudou.emit()
	return {"ok": true, "jogador": _resumo_elenco(jogador)}


## Prêmio por desempenho (o "bicho"): satisfação + (valor ÷ salário) × 20, até +6, e lealdade +1. Um por jogador por mês.
func dar_premio(jogador_id: String, valor: int) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var jogador: Jogador = carreira.organizacao.jogador_por_id(jogador_id)
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Jogador não encontrado no elenco.")
	if valor <= 0:
		return _erro("valor", "valor_invalido", "Informe um valor positivo.")
	if valor > carreira.organizacao.dinheiro:
		return _erro("valor", "sem_dinheiro", "Não há dinheiro em caixa para esse prêmio.")
	var st: Dictionary = SistemaTreino.estado(jogador)
	if int(st["premio_mes"]) == _mes_atual():
		return _erro("jogador", "premio_no_mes", "%s já recebeu um prêmio neste mês." % jogador.apelido)
	var r: Dictionary = SistemaTreino.regras()["premio"]
	var salario: float = maxf(1.0, float(jogador.contrato.salario if jogador.contrato else jogador.salario_pedido))
	SistemaTreino.mudar_satisfacao(carreira.organizacao, jogador, minf(float(r["teto"]), float(valor) / salario * float(r["multiplicador"])))
	SistemaTreino.mudar_lealdade(jogador, float(SistemaTreino.regras()["lealdade"]["premio"]))
	st["premio_mes"] = _mes_atual()
	_mudar_dinheiro(-valor, "Prêmio por desempenho para %s" % jogador.apelido, "treino")
	Eventos.elenco_mudou.emit()
	return {"ok": true, "jogador": _resumo_elenco(jogador)}


## Confraternização do time: +4 de satisfação para todos. Uma por mês.
func confraternizar() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.organizacao
	var r: Dictionary = SistemaTreino.regras()["confraternizacao"]
	if int(time.convivencia.get("confraternizacao_mes", -1)) == _mes_atual():
		return _erro("time", "confraternizacao_no_mes", "Já houve uma confraternização neste mês.")
	if int(r["custo"]) > time.dinheiro:
		return _erro("time", "sem_dinheiro", "Não há dinheiro em caixa para a confraternização.")
	for jogador: Jogador in time.elenco:
		SistemaTreino.mudar_satisfacao(time, jogador, float(r["satisfacao"]))
	time.convivencia["confraternizacao_mes"] = _mes_atual()
	_mudar_dinheiro(-int(r["custo"]), "Confraternização do elenco", "treino")
	Eventos.elenco_mudou.emit()
	return {"ok": true}


## Escolhe o capitão ("" para nenhum). O capitão destituído perde satisfação.
func definir_capitao(jogador_id: String) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.organizacao
	if not jogador_id.is_empty() and time.jogador_por_id(jogador_id) == null:
		return _erro("jogador", "jogador_inexistente", "Jogador não encontrado no elenco.")
	var antigo: Jogador = time.jogador_por_id(time.capitao_id)
	if antigo and antigo.id != jogador_id:
		SistemaTreino.mudar_satisfacao(null, antigo, float(SistemaTreino.regras()["capitao"]["destituido"]))
	time.capitao_id = jogador_id
	Eventos.elenco_mudou.emit()
	return {"ok": true}


## Manda o técnico treinar um atributo dele ("macro", "conhecimento" ou "olheiro") por 7 ou 14 dias, fora dos
## dias de jogo. Enquanto isso, o time treina como se não tivesse técnico. Retorno: {"ok", "volta_no_dia", "ganho"}.
func treinar_tecnico(atributo: String, dias: int) -> Dictionary:
	return _treinar_tecnico(atributo, dias)


## Cursos que o técnico pode fazer hoje: [{"dias", "custo", "ganhos": {atributo: quanto sobe}, "motivo"}].
## motivo "" = pode; senão "sem_tecnico", "ja_treinando", "de_ferias", "sem_dinheiro" ou "dia_de_jogo".
func cursos_do_tecnico() -> Array[Dictionary]:
	var cursos: Array[Dictionary] = []
	if carreira == null:
		return cursos
	var time: Organizacao = carreira.organizacao
	var opcoes: Dictionary = SistemaTreino.regras()["tecnico_treino"]["opcoes"]
	for chave: String in opcoes:
		var dias: int = int(chave)
		var custo: int = int(opcoes[chave]["custo"])
		var ganhos: Dictionary = {}
		var motivo: String = ""
		if time.tecnico == null:
			motivo = "sem_tecnico"
		else:
			for atributo: String in Tecnico.ATRIBUTOS:
				ganhos[atributo] = SistemaTreino.ganho_tecnico(time.tecnico, atributo, dias)
			if SistemaTreino.tecnico_treinando(time, carreira.dia):
				motivo = "ja_treinando"
			elif SistemaTecnicos.de_ferias(time, carreira.dia):
				motivo = "de_ferias"
			elif custo > time.dinheiro:
				motivo = "sem_dinheiro"
			elif not _dias_de_jogo(carreira.dia, carreira.dia + dias).is_empty():
				motivo = "dia_de_jogo"
		cursos.append({"dias": dias, "custo": custo, "ganhos": ganhos, "motivo": motivo})
	return cursos


func _treinar_tecnico(atributo: String, dias: int) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var time: Organizacao = carreira.organizacao
	var r: Dictionary = SistemaTreino.regras()["tecnico_treino"]
	if time.tecnico == null:
		return _erro("tecnico", "sem_tecnico", "O time não tem técnico.")
	if SistemaTreino.tecnico_treinando(time, carreira.dia):
		return _erro("tecnico", "ja_treinando", "O técnico já está treinando.")
	if SistemaTecnicos.de_ferias(time, carreira.dia):
		return _erro("tecnico", "de_ferias", "O técnico está de férias.")
	if not atributo in Tecnico.ATRIBUTOS:
		return _erro("atributo", "atributo_invalido", "Atributo do técnico desconhecido.")
	if not r["opcoes"].has(str(dias)):
		return _erro("dias", "duracao_invalida", "O treino do técnico dura 7 ou 14 dias.")
	var custo: int = int(r["opcoes"][str(dias)]["custo"])
	if custo > time.dinheiro:
		return _erro("dias", "sem_dinheiro", "Não há dinheiro em caixa para o treino do técnico.")
	if not _dias_de_jogo(carreira.dia, carreira.dia + dias).is_empty():
		return _erro("dias", "dia_de_jogo", "O técnico não pode treinar em período com jogo oficial do time.")
	var ganho: int = SistemaTreino.ganho_tecnico(time.tecnico, atributo, dias)
	time.convivencia["tecnico_treino"] = {"atributo": atributo, "ate": carreira.dia + dias, "ganho": ganho}
	_mudar_dinheiro(-custo, "Treino do técnico (%s)" % atributo, "treino")
	return {"ok": true, "volta_no_dia": carreira.dia + dias + 1, "ganho": ganho}


## Troca o apelido e, se vier, o nome real de qualquer jogador do mundo (seu elenco, rivais ou mercado). O nome
## fica no jogador: vai junto quando ele muda de time e fica salvo na carreira. Apelido: 2 a 16 caracteres (letras,
## números, ponto, hífen e sublinhado), sem repetir o de outro jogador. Nome real: 3 a 40 letras e espaços.
## Retorno: {"ok": true, "jogador": resumo público} ou {"ok": false, "erros": {campo: mensagem}}.
func renomear_jogador(jogador_id: String, apelido: String, nome_real: String = "") -> Dictionary:
	if carreira == null:
		return _erro("carreira", "sem_carreira", "Nenhuma carreira carregada.")
	var jogador: Jogador = _jogador_em_qualquer_lugar(jogador_id)
	if jogador == null:
		return _erro("jogador", "jogador_inexistente", "Jogador não encontrado.")
	var novo_apelido: String = apelido.strip_edges()
	var novo_nome: String = " ".join(nome_real.strip_edges().split(" ", false))
	var tamanhos: Dictionary = Dados.nomes_jogadores()
	var limite_apelido: Array = tamanhos["apelido_tamanho"]
	var limite_nome: Array = tamanhos["nome_real_tamanho"]
	var regex_apelido: RegEx = RegEx.create_from_string("^[\\p{L}\\p{N}][\\p{L}\\p{N}._-]*$")
	if novo_apelido.length() < int(limite_apelido[0]) or novo_apelido.length() > int(limite_apelido[1]):
		return _erro("apelido", "tamanho", "O apelido precisa ter de %d a %d caracteres." % [int(limite_apelido[0]), int(limite_apelido[1])])
	if regex_apelido.search(novo_apelido) == null:
		return _erro("apelido", "caracteres", "Use só letras, números, ponto, hífen e sublinhado, começando por letra ou número.")
	if novo_apelido.to_lower() != jogador.apelido.to_lower() and carreira.apelidos_em_uso().has(novo_apelido.to_lower()):
		return _erro("apelido", "repetido", "Já existe um jogador com o apelido %s." % novo_apelido)
	if not novo_nome.is_empty():
		var regex_nome: RegEx = RegEx.create_from_string("^[\\p{L}][\\p{L} '-]*$")
		if novo_nome.length() < int(limite_nome[0]) or novo_nome.length() > int(limite_nome[1]) or regex_nome.search(novo_nome) == null:
			return _erro("nome_real", "invalido", "O nome real precisa ter de %d a %d letras e espaços." % [int(limite_nome[0]), int(limite_nome[1])])
	jogador.apelido = novo_apelido
	if not novo_nome.is_empty():
		jogador.nome_real = novo_nome
	jogador.nome_editado = true
	Eventos.jogador_renomeado.emit(jogador.id, jogador.apelido, jogador.nome_real)
	return {"ok": true, "jogador": jogador.resumo_publico(carreira.dia)}


## Contrato que a idade não permite: quem anunciou a aposentadoria não assina; a duração encurta com a idade.
func _erro_de_idade(jogador: Jogador, duracao_meses: int) -> Dictionary:
	if jogador.aposentadoria_anunciada:
		return _erro("jogador", "aposentadoria_anunciada",
			"%s anunciou que se aposenta no fim da temporada e não assina mais contratos." % jogador.apelido)
	var maximo: int = SistemaEvolucao.duracao_maxima_meses(jogador, carreira.dia)
	if duracao_meses > maximo:
		return _erro("duracao_meses", "duracao_acima_da_idade",
			"Pela idade, %s só assina contratos de até %d meses." % [jogador.apelido, maximo])
	return {}


## Jogador em qualquer elenco ou no mercado (null se não existir).
func _jogador_em_qualquer_lugar(jogador_id: String) -> Jogador:
	for time: Organizacao in carreira.todas_organizacoes():
		var jogador: Jogador = time.jogador_por_id(jogador_id)
		if jogador:
			return jogador
	for jogador: Jogador in carreira.mercado:
		if jogador.id == jogador_id:
			return jogador
	return null

func _negociar(jogador: Jogador, proposta: Dictionary, renovacao: bool) -> Dictionary:
	var estado: Dictionary = carreira.negociacoes.get(jogador.id,
		{"paciencia": Negociacao.paciencia_inicial(jogador), "bloqueado_ate": 0})
	if int(estado["bloqueado_ate"]) >= carreira.dia:
		return _erro("jogador", "negociacao_bloqueada",
			"%s não quer conversar até o dia %d." % [jogador.apelido, int(estado["bloqueado_ate"]) + 1])

	var normalizada: Dictionary = Negociacao.normalizar(proposta, jogador)
	var erro_proposta: String = Negociacao.validar(normalizada)
	if not erro_proposta.is_empty():
		return _erro("proposta", Negociacao.MOTIVO_INVALIDA, erro_proposta)
	var erro_idade: Dictionary = _erro_de_idade(jogador, int(normalizada["duracao_meses"]))
	if not erro_idade.is_empty():
		return erro_idade
	if normalizada["luvas"] > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para pagar as luvas.")

	var avaliacao: Dictionary = Negociacao.avaliar(jogador, normalizada, carreira.organizacao.reputacao, renovacao)
	if avaliacao["aceita"]:
		carreira.negociacoes.erase(jogador.id)
		_mudar_dinheiro(-int(normalizada["luvas"]), "Luvas de %s" % jogador.apelido, "luvas")
		jogador.contrato = Negociacao.criar_contrato(jogador, normalizada, carreira.dia)
		_limpar_avisos(jogador.id)
		if not renovacao:
			carreira.mercado.erase(jogador)
			carreira.organizacao.elenco.append(jogador)
			carreira.registrar_noticia({"tipo": "contratacao", "jogador_id": jogador.id, "apelido": jogador.apelido,
				"de": "", "para": Organizacao.ID_JOGADOR, "valor": 0})
			Eventos.jogador_contratado.emit(_resumo_elenco(jogador))
		Eventos.elenco_mudou.emit()
		return {"ok": true, "aceita": true, "mensagem": avaliacao["mensagem"], "dica_salario": avaliacao["dica_salario"],
			"paciencia": 0, "bloqueado": false, "jogador": _resumo_elenco(jogador)}

	var custo_paciencia: int = 2 if avaliacao["ofensiva"] else 1
	estado["paciencia"] = int(estado["paciencia"]) - custo_paciencia
	var mensagem: String = avaliacao["mensagem"]
	var bloqueado: bool = false
	if int(estado["paciencia"]) <= 0:
		var dias_bloqueio: int = int(Dados.contratos()["negociacao"]["bloqueio_dias"])
		estado["bloqueado_ate"] = carreira.dia + dias_bloqueio - 1
		estado["paciencia"] = Negociacao.paciencia_inicial(jogador)
		mensagem += " %s encerrou a negociação por %d dias." % [Aparencia.pronomes(jogador.sexo())["Ele"], dias_bloqueio]
		bloqueado = true
	carreira.negociacoes[jogador.id] = estado
	return {"ok": true, "aceita": false, "mensagem": mensagem, "dica_salario": avaliacao["dica_salario"],
		"paciencia": 0 if bloqueado else int(estado["paciencia"]), "bloqueado": bloqueado}


func _custo_rescisao(contrato: Contrato) -> int:
	var fracao: float = float(Dados.contratos()["rescisao"]["fracao_salario_restante"])
	return int(round(float(contrato.salario_restante(carreira.dia)) * fracao / 100.0) * 100.0)


func _resumo_elenco(jogador: Jogador) -> Dictionary:
	var resumo: Dictionary = jogador.resumo_publico(carreira.dia)
	resumo["no_elenco"] = true
	resumo["titular"] = carreira.organizacao.eh_titular(jogador.id)
	resumo["posicao_titular"] = carreira.organizacao.titulares.find_key(jogador.id) if resumo["titular"] else ""
	resumo["custo_rescisao"] = _custo_rescisao(jogador.contrato) if jogador.contrato else 0
	if jogador.contrato:
		var dias_regra: int = int(Dados.contratos()["renovacao"]["dias_restantes_para_renovar"])
		var restantes: int = jogador.contrato.dias_restantes(carreira.dia)
		resumo["contrato"]["pode_renovar"] = restantes <= dias_regra
		resumo["contrato"]["dias_para_poder_renovar"] = maxi(0, restantes - dias_regra)
	# Só aparece quando o ego está revelado (senão entregaria o traço oculto).
	if jogador.traco_revelado("ego"):
		resumo["exige_titularidade"] = jogador.ego >= int(Dados.contratos()["negociacao"]["ego_exige_titular"])
	resumo["convivencia"] = _convivencia_publica(jogador)
	resumo["estatisticas_etapa"] = _estatisticas_etapa(Organizacao.ID_JOGADOR, jogador.id)
	return resumo


## Treino e convivência do jogador para a interface.
func _convivencia_publica(jogador: Jogador) -> Dictionary:
	var st: Dictionary = SistemaTreino.estado(jogador)
	var promessa: Dictionary = st["promessa"]
	return {
		"indisposto": SistemaTreino.indisposto(jogador, carreira.dia),
		"indisposto_ate": int(st["indisposto_ate"]) if SistemaTreino.indisposto(jogador, carreira.dia) else 0,
		"motivo": str(st["motivo"]) if SistemaTreino.indisposto(jogador, carreira.dia) else "",
		"x1_principal": st["x1_principal"], "x1_secundario": st["x1_secundario"],
		"capitao": carreira.organizacao.capitao_id == jogador.id,
		"promessa_ate": int(promessa.get("ate", 0)),
		"pede_para_sair": int(st["pediu_saida_desde"]) >= 0,
		"pede_vaga": bool(st["pediu_vaga"]),
		"recusa_treinar": jogador.satisfacao < float(SistemaTreino.regras()["satisfacao"]["recusa_treinar"]),
		"pode_conversar_em": maxi(0, int(st["ultima_conversa"]) + int(SistemaTreino.regras()["conversa"]["intervalo_dias"]) - carreira.dia),
		"premio_disponivel": int(st["premio_mes"]) != _mes_atual(),
	}


func _mes_atual() -> int:
	return (carreira.dia - 1) / Dados.dias_por_mes()


func _remover_do_elenco(jogador: Jogador, motivo: String) -> void:
	var resumo: Dictionary = _resumo_elenco(jogador)
	SistemaClube.registrar_saida(carreira, jogador, motivo)
	carreira.organizacao.elenco.erase(jogador)
	var posicao: Variant = carreira.organizacao.titulares.find_key(jogador.id)
	if posicao != null:
		carreira.organizacao.titulares.erase(posicao)
	jogador.contrato = null
	jogador.lealdade = float(Dados.balanceamento()["geracao"]["lealdade_inicial"])
	_limpar_avisos(jogador.id)
	carreira.mercado.append(jogador)
	carreira.propostas = carreira.propostas.filter(func(p: Dictionary) -> bool: return p["jogador_id"] != jogador.id)
	carreira.registrar_noticia({"tipo": motivo, "jogador_id": jogador.id, "apelido": jogador.apelido,
		"de": Organizacao.ID_JOGADOR, "para": "", "valor": 0})
	Eventos.jogador_saiu.emit(resumo, motivo)
	Eventos.elenco_mudou.emit()


func _mudar_dinheiro(variacao: int, descricao: String, categoria: String) -> void:
	if variacao == 0:
		return
	carreira.registrar_lancamento(descricao, variacao, categoria)
	carreira.organizacao.dinheiro += variacao
	Eventos.dinheiro_mudou.emit(carreira.organizacao.dinheiro)


func _limpar_avisos(id: String) -> void:
	carreira.avisos_enviados = carreira.avisos_enviados.filter(func(aviso: String) -> bool: return not aviso.begins_with(id + ":"))


func _processar_dia() -> void:
	SistemaClube.processar_dia(carreira)
	var patch: int = Patch.numero_no_dia(carreira.dia)
	if patch != carreira.patch_numero:
		carreira.patch_numero = patch
		carreira.forcas_patch = Patch.gerar_forcas(carreira.semente, patch)
		Eventos.patch_novo.emit(patch)
	_processar_anuncio()
	_processar_contratos()
	# Agenda do elenco: treinos, descanso, energia, indisposições, satisfação (SistemaTreino).
	var treino: Dictionary = SistemaTreino.processar_dia(carreira)
	if int(treino["custo"]) > 0:
		_mudar_dinheiro(-int(treino["custo"]), "Bem-estar do elenco (relaxar e psicólogo)", "treino")
	_emitir_avisos(treino["avisos"])
	SistemaMeta.processar_dia(carreira)
	var avisos_clube: Array[Dictionary] = []
	SistemaPatrocinio.processar_dia(carreira, avisos_clube)
	SistemaEventosClube.processar_dia(carreira, avisos_clube)
	_emitir_avisos(avisos_clube)
	if (carreira.dia - 1) % Dados.dias_por_mes() == 0:
		_dia_de_pagamento()
		SistemaMercado.renovar(carreira)
		Eventos.mercado_atualizado.emit()
	_emitir_avisos(GestaoLiga.processar_dia(carreira))


## Emite os avisos que os sistemas da liga devolvem ([{"sinal", "args"}]).
func _emitir_avisos(avisos: Array[Dictionary]) -> void:
	for aviso: Dictionary in avisos:
		Eventos.emit_signal.callv([StringName(aviso["sinal"])] + aviso["args"])
		# Vencer o Mundial no Difícil desbloqueia o Pesadelo para as próximas carreiras (GDD 2.1).
		if aviso["sinal"] == "mundial_encerrado" and carreira != null and str(aviso["args"][0].get("seu_resultado", "")) == "campeao" \
				and str(carreira.config.get("dificuldade", "")) == "dificil":
			desbloquear_pesadelo()
	if carreira != null and bool(carreira.clube.get("coletiva_nova", false)):
		carreira.clube.erase("coletiva_nova")
		Eventos.caixa_mudou.emit()
		Eventos.coletiva_aberta.emit(coletiva())


func _processar_anuncio() -> void:
	# Candidatos vencidos desistem.
	carreira.candidatos_tecnico = carreira.candidatos_tecnico.filter(
		func(candidato: Dictionary) -> bool: return int(candidato["expira_em"]) >= carreira.dia)
	if carreira.anuncio_tecnico.is_empty() or carreira.dia < int(carreira.anuncio_tecnico["dia_chegada"]):
		return
	var anuncio: Dictionary = carreira.anuncio_tecnico
	carreira.anuncio_tecnico = {}
	var validade: int = int(Dados.tecnicos()["validade_candidatos_dias"])
	var resumos: Array[Dictionary] = []
	for tecnico: Tecnico in SistemaTecnicos.gerar_candidatos(carreira, anuncio["tamanho"], int(anuncio["oferta_minima"])):
		carreira.candidatos_tecnico.append({"tecnico": tecnico, "expira_em": carreira.dia + validade})
		resumos.append(tecnico.resumo(carreira.dia))
	Eventos.candidatos_chegaram.emit(resumos)


func _processar_contratos() -> void:
	var avisos: Array = Dados.contratos()["avisos_dias_restantes"]
	for jogador: Jogador in carreira.organizacao.elenco.duplicate():
		if jogador.contrato == null:
			continue
		# Com etapa em andamento, o contrato vai até o fim dela (a saída acontece na próxima pausa).
		if carreira.dia > jogador.contrato.dia_fim and not Calendario.em_competicao(carreira.dia):
			_remover_do_elenco(jogador, "contrato_encerrado")
			continue
		_avisar_contrato(jogador.id, jogador.resumo_publico(carreira.dia), "jogador", jogador.contrato, avisos)
	var tecnico: Tecnico = carreira.organizacao.tecnico
	if tecnico and tecnico.contrato:
		if carreira.dia > tecnico.contrato.dia_fim:
			carreira.organizacao.tecnico = null
			carreira.organizacao.convivencia.erase("tecnico_ferias")
			_limpar_avisos(tecnico.id)
			Eventos.tecnico_saiu.emit(tecnico.resumo(carreira.dia), "contrato_encerrado")
		else:
			_avisar_contrato(tecnico.id, tecnico.resumo(carreira.dia), "tecnico", tecnico.contrato, avisos)


func _avisar_contrato(id: String, resumo: Dictionary, tipo: String, contrato: Contrato, avisos: Array) -> void:
	var restantes: int = contrato.dias_restantes(carreira.dia)
	for limite: Variant in avisos:
		var chave: String = "%s:%d" % [id, int(limite)]
		if restantes <= int(limite) and not chave in carreira.avisos_enviados:
			carreira.avisos_enviados.append(chave)
			# Envia só o aviso mais urgente que ainda não foi dado.
			if restantes <= int(avisos.min()) and int(limite) != int(avisos.min()):
				continue
			Eventos.contrato_vencendo.emit(resumo, tipo, restantes)


func _pagar_salarios() -> void:
	var organizacao: Organizacao = carreira.organizacao
	var devido: int = organizacao.folha_mensal() + organizacao.salarios_atrasados
	if devido == 0:
		return
	if organizacao.dinheiro >= devido:
		organizacao.salarios_atrasados = 0
		organizacao.meses_em_atraso = 0
		_mudar_dinheiro(-devido, "Salários", "salarios")
		Eventos.salarios_pagos.emit(devido)
		return
	var regra: Dictionary = Dados.contratos()["atraso_salarial"]
	organizacao.salarios_atrasados = devido
	organizacao.meses_em_atraso += 1
	organizacao.reputacao = maxf(0.0, organizacao.reputacao - float(regra["queda_reputacao"]))
	for jogador: Jogador in organizacao.elenco:
		jogador.satisfacao = maxf(0.0, jogador.satisfacao - float(regra["queda_satisfacao"]))
		SistemaTreino.mudar_lealdade(jogador, float(SistemaTreino.regras()["lealdade"]["salario_atrasado"]))
	Eventos.salarios_atrasados.emit(organizacao.salarios_atrasados, organizacao.meses_em_atraso)


# --- Economia: empréstimo -------------------------------------------------------

## Regras e limites para a tela de empréstimo.
## Retorno: {"juros_mensais", "prazos_meses", "valor_minimo", "limite", "pode_contratar", "motivo"}
func opcoes_emprestimo() -> Dictionary:
	if carreira == null:
		return {}
	var regra: Dictionary = Financas.regras()["emprestimo"]
	var prazos: Array[int] = []
	for meses: Variant in regra["prazos_meses"]:
		prazos.append(int(meses))
	var motivo: String = ""
	if not carreira.organizacao.emprestimo.is_empty():
		motivo = "Já existe um empréstimo ativo."
	return {
		"juros_mensais": float(regra["juros_mensais"]),
		"prazos_meses": prazos,
		"valor_minimo": int(regra["valor_minimo"]),
		"limite": Financas.limite_emprestimo(carreira.nivel_liga),
		"pode_contratar": motivo.is_empty(),
		"motivo": motivo,
	}


## Prévia de um empréstimo: {"valor", "meses", "parcela", "total", "juros_total"}.
func simular_emprestimo(valor: int, meses: int) -> Dictionary:
	return Financas.simular(valor, meses)


## Empréstimo ativo: {} ou {"valor", "meses", "parcela", "parcelas_restantes", "parcelas_atrasadas", "divida_atrasada", "saldo_para_quitar"}.
func estado_emprestimo() -> Dictionary:
	if carreira == null or carreira.organizacao.emprestimo.is_empty():
		return {}
	var estado: Dictionary = carreira.organizacao.emprestimo.duplicate()
	estado["saldo_para_quitar"] = Financas.saldo_devedor(int(estado["parcela"]), int(estado["parcelas_restantes"])) + int(estado["divida_atrasada"])
	return estado


## Contrata um empréstimo. O dinheiro entra na hora; as parcelas vencem no início de cada mês.
func contratar_emprestimo(valor: int, meses: int) -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var opcoes: Dictionary = opcoes_emprestimo()
	if not opcoes["pode_contratar"]:
		return _erro("emprestimo", "emprestimo_ativo", opcoes["motivo"])
	if not meses in opcoes["prazos_meses"]:
		return _erro("meses", "prazo_invalido", "Prazo inválido.")
	if valor < int(opcoes["valor_minimo"]) or valor > int(opcoes["limite"]):
		return _erro("valor", "valor_invalido", "O valor deve ficar entre R$ %s e R$ %s." % [
			Negociacao._formatar(int(opcoes["valor_minimo"])), Negociacao._formatar(int(opcoes["limite"]))])
	carreira.organizacao.emprestimo = {
		"valor": valor,
		"meses": meses,
		"parcela": Financas.parcela(valor, meses),
		"parcelas_restantes": meses,
		"parcelas_atrasadas": 0,
		"divida_atrasada": 0,
	}
	_mudar_dinheiro(valor, "Empréstimo bancário", "emprestimo")
	Eventos.emprestimo_contratado.emit(estado_emprestimo())
	return {"ok": true, "emprestimo": estado_emprestimo()}


## Quita o empréstimo de uma vez, pagando o saldo devedor (com desconto dos juros futuros).
func quitar_emprestimo() -> Dictionary:
	var bloqueio: Dictionary = _verificar_ativa()
	if not bloqueio.is_empty():
		return bloqueio
	var estado: Dictionary = estado_emprestimo()
	if estado.is_empty():
		return _erro("emprestimo", "sem_emprestimo", "Não há empréstimo ativo.")
	var saldo: int = int(estado["saldo_para_quitar"])
	if saldo > carreira.organizacao.dinheiro:
		return _erro("dinheiro", "sem_dinheiro", "Não há dinheiro para quitar (R$ %s)." % Negociacao._formatar(saldo))
	_mudar_dinheiro(-saldo, "Quitação do empréstimo", "emprestimo")
	carreira.organizacao.emprestimo = {}
	Eventos.emprestimo_quitado.emit()
	return {"ok": true, "pago": saldo}


func _verificar_ativa() -> Dictionary:
	if carreira == null:
		return _erro("carreira", ERRO_SEM_CARREIRA, "Não há carreira ativa.")
	if carreira.encerrada:
		return _erro("carreira", "carreira_encerrada", "Esta carreira terminou.")
	return {}


## Primeiro dia do mês: verba da liga, parcela do empréstimo e salários, nesta ordem.
func _dia_de_pagamento() -> void:
	var verba: int = Financas.verba_mensal(carreira.nivel_liga, carreira.organizacao.ultima_posicao)
	if verba > 0:
		_mudar_dinheiro(verba, "Verba da liga", "verba")
		Eventos.verba_recebida.emit(verba)
	var patrocinio: int = SistemaPatrocinio.mensalidade(carreira)
	if patrocinio > 0:
		_mudar_dinheiro(patrocinio, "Patrocínio (%s)" % SistemaPatrocinio.estado(carreira)["atual"]["marca"], "patrocinio")
	_cobrar_parcela()
	_pagar_salarios()
	_verificar_falencia()


func _cobrar_parcela() -> void:
	var emprestimo: Dictionary = carreira.organizacao.emprestimo
	if emprestimo.is_empty():
		return
	var devido: int = int(emprestimo["parcela"]) + int(emprestimo["divida_atrasada"])
	if carreira.organizacao.dinheiro >= devido:
		_mudar_dinheiro(-devido, "Parcela do empréstimo", "emprestimo")
		emprestimo["parcelas_restantes"] = int(emprestimo["parcelas_restantes"]) - 1
		emprestimo["parcelas_atrasadas"] = 0
		emprestimo["divida_atrasada"] = 0
		Eventos.parcela_paga.emit(devido, int(emprestimo["parcelas_restantes"]))
		if int(emprestimo["parcelas_restantes"]) <= 0:
			carreira.organizacao.emprestimo = {}
			Eventos.emprestimo_quitado.emit()
		return
	var regra: Dictionary = Financas.regras()["emprestimo"]
	var multa: int = int(ceil(float(emprestimo["parcela"]) * float(regra["multa_atraso"])))
	emprestimo["divida_atrasada"] = int(emprestimo["divida_atrasada"]) + int(emprestimo["parcela"]) + multa
	emprestimo["parcelas_restantes"] = int(emprestimo["parcelas_restantes"]) - 1
	emprestimo["parcelas_atrasadas"] = int(emprestimo["parcelas_atrasadas"]) + 1
	carreira.organizacao.reputacao = maxf(0.0, carreira.organizacao.reputacao - float(regra["queda_reputacao_atraso"]))
	Eventos.parcela_atrasada.emit(int(emprestimo["divida_atrasada"]), int(emprestimo["parcelas_atrasadas"]))


func _verificar_falencia() -> void:
	var emprestimo: Dictionary = carreira.organizacao.emprestimo
	if emprestimo.is_empty():
		return
	var limite: int = int(Financas.regras()["emprestimo"]["parcelas_atrasadas_para_falencia"])
	if int(emprestimo["parcelas_atrasadas"]) >= limite and carreira.organizacao.dinheiro < int(emprestimo["divida_atrasada"]):
		carreira.encerrada = true
		carreira.motivo_encerramento = "falencia"
		Eventos.falencia.emit(resumo_carreira())


# --- Interno -----------------------------------------------------------------

func _erro(campo: String, _codigo: String, mensagem: String) -> Dictionary:
	return {"ok": false, "erros": {campo: mensagem}}


func _avisar_saves() -> void:
	Eventos.saves_mudaram.emit(saves.listar_resumos(), saves.ultimo_slot())
