class_name GestaoLiga
extends RefCounted
## Faz o mundo andar a cada dia: jogos entre rivais, playoffs, fim de etapa (prêmios, verba, reputação,
## acesso e rebaixamento), gestão mensal dos rivais, evolução de todos os jogadores, janelas de transferência
## e aposentadorias. O jogo do próprio jogador fica pendente até ele jogar (ou é jogado no automático se
## ele passar do dia).
##
## Devolve os avisos do dia como [{"sinal": nome em Eventos, "args": [...]}]; quem emite é o Jogo.


## Processa o dia `carreira.dia` (já avançado). Ordem: idade, contratos, mês, jogos, fases, mercado.
static func processar_dia(carreira: Carreira) -> Array[Dictionary]:
	var avisos: Array[Dictionary] = []
	if carreira.ligas.size() < 2:
		return avisos
	var no_ano: int = Calendario.dia_do_ano(carreira.dia)
	if carreira.dia > 1:
		_aniversarios(carreira, no_ano)
	if no_ano == 1 and carreira.dia > 1:
		var anuncios: Array[Dictionary] = Transferencias.anunciar_aposentadorias(carreira)
		if not anuncios.is_empty():
			avisos.append({"sinal": "aposentadoria_anunciada", "args": [anuncios]})
	SistemaMundial.descansar(carreira)
	for time: Organizacao in carreira.rivais.values():
		for jogador: Jogador in time.elenco:
			SistemaEnergia.descansar_dia(jogador)
		GestaoRivais.processar_contratos(carreira, time)
		if time.elenco.size() < 5:
			GestaoRivais.cobrir_vagas(carreira, time)
	if (carreira.dia - 1) % Dados.dias_por_mes() == 0 and carreira.dia > 1:
		_processar_mes(carreira)
	_jogar_pendentes(carreira, avisos)
	_atualizar_fases(carreira, avisos)
	for proposta: Dictionary in Transferencias.processar_dia(carreira):
		avisos.append({"sinal": "proposta_recebida", "args": [proposta_publica(carreira, proposta)]})
	_vencer_propostas(carreira, avisos)
	if no_ano == int(Calendario.dados()["fases"][5]["inicio"]):
		var saidas: Array[Dictionary] = Transferencias.aposentadorias(carreira)
		if not saidas.is_empty():
			avisos.append({"sinal": "aposentadorias", "args": [saidas]})
	var compromisso: Dictionary = compromisso_pendente(carreira)
	if not compromisso.is_empty():
		avisos.append({"sinal": "dia_de_jogo", "args": [compromisso_publico(carreira, compromisso)]})
	return avisos


## Cada jogador fica um ano mais velho no próprio aniversário; os técnicos, no dia 1 do ano.
static func _aniversarios(carreira: Carreira, no_ano: int) -> void:
	for time: Organizacao in carreira.todas_organizacoes():
		for jogador: Jogador in time.elenco:
			if jogador.aniversario == no_ano:
				SistemaEvolucao.envelhecer(jogador)
		if time.tecnico and no_ano == 1:
			time.tecnico.idade += 1
	for jogador: Jogador in carreira.mercado:
		if jogador.aniversario == no_ano:
			SistemaEvolucao.envelhecer(jogador)


## Primeiro dia do mês: diretoria dos rivais, treino do seu elenco (plano do seu técnico) e dos agentes livres.
static func _processar_mes(carreira: Carreira) -> void:
	for time: Organizacao in carreira.rivais.values():
		GestaoRivais.processar_mes(carreira, time)
		Transferencias.busca_mensal(carreira, time)
	for jogador: Jogador in carreira.organizacao.elenco:
		# O elenco do jogador evolui pela agenda (SistemaTreino); aqui só a queda da idade.
		SistemaEvolucao.queda_mes(jogador)
		jogador.salario_pedido = GeradorJogadores.calcular_salario_pedido(jogador)
	for jogador: Jogador in carreira.mercado:
		SistemaEvolucao.evoluir_mes(jogador, null, true)
		jogador.salario_pedido = GeradorJogadores.calcular_salario_pedido(jogador)


# --- Jogos ------------------------------------------------------------------------------

## Joga tudo o que está marcado até hoje e não aconteceu: os jogos entre rivais de hoje e, se o jogador
## deixou passar um dia de jogo, o dele no automático (o técnico decide o draft).
static func _jogar_pendentes(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	for nivel: String in ["regional", "nacional"]:
		var liga: Liga = carreira.ligas[nivel]
		var jogados: Array[Dictionary] = []
		for jogo: Dictionary in liga.jogos:
			if not (jogo["resultado"] as Dictionary).is_empty() or int(jogo["dia"]) > carreira.dia:
				continue
			var do_jogador: bool = jogo["a"] == Organizacao.ID_JOGADOR or jogo["b"] == Organizacao.ID_JOGADOR
			if do_jogador and int(jogo["dia"]) == carreira.dia:
				continue   # hoje o jogador joga pela tela
			jogo["resultado"] = _jogar_md1(carreira, liga, jogo)
			jogados.append(jogo)
			if do_jogador:
				SistemaTreino.resultado_oficial(carreira, jogo["resultado"]["vencedor"] == Organizacao.ID_JOGADOR)
				avisos.append({"sinal": "jogo_automatico", "args": [jogo_publico(carreira, liga, jogo)]})
			_registrar_resultado(carreira, liga, jogo["resultado"], do_jogador, false, avisos)
		_atualizar_fase_de_liga(carreira, liga, avisos)
		_jogar_series_pendentes(carreira, liga, avisos)
		if not jogados.is_empty():
			avisos.append({"sinal": "rodada_jogada", "args": [nivel]})
	# Mundial: várias rodadas podem acontecer no mesmo dia em sequência (cada uma abre a próxima).
	if SistemaMundial.em_andamento(carreira):
		for _volta: int in range(8):
			var antes: int = carreira.mundial.series.size()
			_jogar_series_pendentes(carreira, carreira.mundial, avisos)
			SistemaMundial.atualizar(carreira, avisos)
			if carreira.mundial.series.size() == antes:
				break


## Séries marcadas até hoje que ainda não acabaram. A do jogador de hoje fica para a tela; a de um dia que
## ele deixou passar é jogada no automático.
static func _jogar_series_pendentes(carreira: Carreira, liga: Liga, avisos: Array[Dictionary]) -> void:
	for serie: Dictionary in liga.series:
		if not String(serie["vencedor"]).is_empty() or int(serie["dia"]) > carreira.dia:
			continue
		var do_jogador: bool = serie["a"] == Organizacao.ID_JOGADOR or serie["b"] == Organizacao.ID_JOGADOR
		if do_jogador and int(serie["dia"]) == carreira.dia:
			continue
		while String(serie["vencedor"]).is_empty():
			var resultado_serie: Dictionary = _jogar_jogo_de_serie(carreira, serie, liga == carreira.mundial)
			if do_jogador:
				SistemaTreino.resultado_oficial(carreira, resultado_serie["vencedor"] == Organizacao.ID_JOGADOR)
			_registrar_resultado(carreira, liga, resultado_serie, do_jogador, true, avisos)
			SistemaLiga.registrar_jogo_serie(serie, resultado_serie)
		if do_jogador:
			avisos.append({"sinal": "jogo_automatico", "args": [serie_publica(carreira, serie)]})


## Depois de um jogo oficial: a vida do clube (se for do jogador) e o acumulado da etapa, nessa ordem
## (as linhas de estatística saem do resultado ao serem somadas).
static func _registrar_resultado(carreira: Carreira, liga: Liga, resultado: Dictionary, do_jogador: bool, serie: bool = false,
		avisos: Array[Dictionary] = []) -> void:
	if do_jogador:
		SistemaTecnicos.cansar(carreira, SistemaTecnicos.cansaco_do_jogo(liga, serie), avisos)
	if do_jogador:
		SistemaClube.jogo_do_jogador(carreira, liga, resultado)
	Estatisticas.somar(liga, resultado)


static func _jogar_md1(carreira: Carreira, liga: Liga, jogo: Dictionary) -> Dictionary:
	var a: Organizacao = carreira.organizacao_por_id(jogo["a"])
	var b: Organizacao = carreira.organizacao_por_id(jogo["b"])
	_preparar_time_do_jogador(carreira, a)
	_preparar_time_do_jogador(carreira, b)
	var escolhe: String = SistemaLiga.melhor_colocado(liga, a.id, b.id, _anteriores(carreira, liga))
	var semente: int = hash([carreira.semente, liga.nivel, jogo["dia"], jogo["a"], jogo["b"]])
	return PartidaOficial.jogar(carreira, a, b, escolhe, {}, semente, false)


static func _jogar_jogo_de_serie(carreira: Carreira, serie: Dictionary, mundial: bool = false) -> Dictionary:
	var a: Organizacao = carreira.organizacao_por_id(serie["a"])
	var b: Organizacao = carreira.organizacao_por_id(serie["b"])
	_preparar_time_do_jogador(carreira, a)
	_preparar_time_do_jogador(carreira, b)
	var escolhe: String = SistemaLiga.escolhe_lado_na_serie(serie)
	var bloqueios: Dictionary = {a.id: SistemaLiga.usados_na_serie(serie, a.id), b.id: SistemaLiga.usados_na_serie(serie, b.id)}
	var semente: int = hash([carreira.semente, serie["fase"], serie["dia"], serie["a"], serie["b"], (serie["jogos"] as Array).size()])
	return PartidaOficial.jogar(carreira, a, b, escolhe, bloqueios, semente, true, mundial)


## No automático, o time do jogador entra com os titulares dele; posição vazia é preenchida pelo melhor do elenco.
static func _preparar_time_do_jogador(carreira: Carreira, time: Organizacao) -> void:
	if not time.eh_jogador():
		return
	SistemaTreino.substituir_indispostos(time, carreira.dia)
	var usados: Array = time.titulares.values()
	for posicao: String in Jogador.POSICOES:
		if time.jogador_por_id(str(time.titulares.get(posicao, ""))) != null:
			continue
		var melhor: Jogador = null
		for jogador: Jogador in time.elenco:
			if SistemaTreino.indisposto(jogador, carreira.dia):
				continue
			if not usados.has(jogador.id) and (melhor == null or jogador.nivel_geral(posicao) > melhor.nivel_geral(posicao)):
				melhor = jogador
		if melhor != null:
			time.titulares[posicao] = melhor.id
			usados.append(melhor.id)


## Escalação de um dia de jogo, sem mudar nada: quem está indisposto e quem entra no lugar de quem.
## Parte dos titulares que você escolheu (os que voltam da indisposição contam como titulares) e aplica numa
## cópia a mesma regra do dia de jogo (_preparar_time_do_jogador).
static func escalacao_do_jogo(carreira: Carreira, time: Organizacao, dia: int) -> Dictionary:
	var escolhidos: Dictionary = time.titulares.duplicate()
	var originais: Dictionary = time.convivencia.get("titular_original", {})
	for posicao: String in originais:
		if time.jogador_por_id(str(originais[posicao])) != null:
			escolhidos[posicao] = originais[posicao]
	var titulares_salvos: Dictionary = time.titulares
	var convivencia_salva: Dictionary = time.convivencia
	var dia_salvo: int = carreira.dia
	time.titulares = escolhidos.duplicate()
	time.convivencia = time.convivencia.duplicate(true)
	time.convivencia.erase("titular_original")
	carreira.dia = dia
	_preparar_time_do_jogador(carreira, time)
	var finais: Dictionary = time.titulares
	time.titulares = titulares_salvos
	time.convivencia = convivencia_salva
	carreira.dia = dia_salvo
	var substituicoes: Array[Dictionary] = []
	for posicao: String in Jogador.POSICOES:
		var saiu: String = str(escolhidos.get(posicao, ""))
		var entrou: String = str(finais.get(posicao, ""))
		if saiu != entrou:
			substituicoes.append({"posicao": posicao, "saiu": _pessoa(time, saiu), "entrou": _pessoa(time, entrou)})
	var indispostos: Array[Dictionary] = []
	for jogador: Jogador in time.elenco:
		if SistemaTreino.indisposto(jogador, dia):
			var st: Dictionary = SistemaTreino.estado(jogador)
			indispostos.append({"jogador_id": jogador.id, "apelido": jogador.apelido, "motivo": str(st["motivo"]),
				"volta_no_dia": int(st["indisposto_ate"]) + 1, "titular": escolhidos.values().has(jogador.id)})
	var disponiveis: int = time.elenco.size() - indispostos.size()
	return {"dia": dia, "indispostos": indispostos, "substituicoes": substituicoes, "disponiveis": disponiveis,
		"wo": disponiveis < Jogador.POSICOES.size()}


static func _pessoa(time: Organizacao, id: String) -> Dictionary:
	var jogador: Jogador = time.jogador_por_id(id)
	return {"jogador_id": jogador.id, "apelido": jogador.apelido} if jogador else {}


## Colocações da etapa anterior (só desempatam a tabela enquanto tudo está zerado).
static func _anteriores(carreira: Carreira, liga: Liga) -> Dictionary:
	var anteriores: Dictionary = {}
	for id: String in liga.times:
		var time: Organizacao = carreira.organizacao_por_id(id)
		if time:
			anteriores[id] = time.ultima_posicao if time.ultima_posicao > 0 else 9
	return anteriores


# --- Jogo do jogador --------------------------------------------------------------------

## O jogo de hoje do jogador que ainda não aconteceu: {"liga": Liga, "jogo": Dictionary} na fase de pontos ou
## {"liga": Liga, "serie": Dictionary} nos playoffs. {} se não houver.
static func compromisso_pendente(carreira: Carreira) -> Dictionary:
	var nivel: String = carreira.liga_do_time(Organizacao.ID_JOGADOR)
	if nivel.is_empty():
		return {}
	if SistemaMundial.em_andamento(carreira):
		for serie: Dictionary in SistemaLiga.series_do_dia(carreira.mundial, carreira.dia):
			if String(serie["vencedor"]).is_empty() and (serie["a"] == Organizacao.ID_JOGADOR or serie["b"] == Organizacao.ID_JOGADOR):
				return {"liga": carreira.mundial, "serie": serie}
	var liga: Liga = carreira.ligas[nivel]
	for jogo: Dictionary in SistemaLiga.jogos_do_dia(liga, carreira.dia):
		if (jogo["resultado"] as Dictionary).is_empty() and (jogo["a"] == Organizacao.ID_JOGADOR or jogo["b"] == Organizacao.ID_JOGADOR):
			return {"liga": liga, "jogo": jogo}
	for serie: Dictionary in SistemaLiga.series_do_dia(liga, carreira.dia):
		if String(serie["vencedor"]).is_empty() and (serie["a"] == Organizacao.ID_JOGADOR or serie["b"] == Organizacao.ID_JOGADOR):
			return {"liga": liga, "serie": serie}
	return {}


static func adversario(compromisso: Dictionary) -> String:
	var item: Dictionary = compromisso.get("jogo", compromisso.get("serie", {}))
	return item["b"] if item["a"] == Organizacao.ID_JOGADOR else item["a"]


## Quem escolhe o lado no jogo pendente do jogador.
static func quem_escolhe_lado(carreira: Carreira, compromisso: Dictionary) -> String:
	if compromisso.has("serie"):
		return SistemaLiga.escolhe_lado_na_serie(compromisso["serie"])
	var jogo: Dictionary = compromisso["jogo"]
	return SistemaLiga.melhor_colocado(compromisso["liga"], jogo["a"], jogo["b"], _anteriores(carreira, compromisso["liga"]))


## Registra o resultado do jogo do jogador (vindo da tela). Devolve os avisos (fim de série, de etapa etc.).
static func registrar_jogo_do_jogador(carreira: Carreira, resultado: Dictionary) -> Array[Dictionary]:
	var avisos: Array[Dictionary] = []
	var compromisso: Dictionary = compromisso_pendente(carreira)
	if compromisso.is_empty():
		return avisos
	SistemaTreino.resultado_oficial(carreira, resultado["vencedor"] == Organizacao.ID_JOGADOR)
	_registrar_resultado(carreira, compromisso["liga"], resultado, true, compromisso.has("serie"), avisos)
	if compromisso.has("jogo"):
		compromisso["jogo"]["resultado"] = resultado
		avisos.append({"sinal": "rodada_jogada", "args": [(compromisso["liga"] as Liga).nivel]})
	else:
		if SistemaLiga.registrar_jogo_serie(compromisso["serie"], resultado):
			avisos.append({"sinal": "serie_encerrada", "args": [serie_publica(carreira, compromisso["serie"])]})
	_atualizar_fases(carreira, avisos)
	return avisos


# --- Fases ------------------------------------------------------------------------------

static func _atualizar_fase_de_liga(carreira: Carreira, liga: Liga, avisos: Array[Dictionary]) -> void:
	if liga.fase == "pontos" and SistemaLiga.fase_de_pontos_completa(liga):
		SistemaLiga.iniciar_playoffs(liga, carreira.semente, _anteriores(carreira, liga))
		avisos.append({"sinal": "playoffs_definidos", "args": [liga.nivel]})
	SistemaLiga.avancar_playoffs(liga)


static func _atualizar_fases(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	for nivel: String in ["regional", "nacional"]:
		_atualizar_fase_de_liga(carreira, carreira.ligas[nivel], avisos)
	var regional: Liga = carreira.ligas["regional"]
	var nacional: Liga = carreira.ligas["nacional"]
	if regional.fase == "encerrada" and nacional.fase == "encerrada":
		_fechar_etapa(carreira, avisos)
	SistemaMundial.atualizar(carreira, avisos)


## Fim da etapa nas duas ligas: prêmios, colocação (verba), reputação, diretoria, acesso e rebaixamento,
## e a próxima etapa já marcada.
static func _fechar_etapa(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	var r: Dictionary = Dados.liga()
	var regional: Liga = carreira.ligas["regional"]
	var nacional: Liga = carreira.ligas["nacional"]
	var resumo: Dictionary = {"ano": regional.ano, "etapa": regional.etapa, "ligas": {}}
	for liga: Liga in [regional, nacional]:
		var premios: Dictionary = r["premios"][liga.nivel]
		carreira.campeoes.append({"ano": liga.ano, "etapa": liga.etapa, "liga": liga.nivel,
			"campeao": liga.classificacao_final[0], "vice": liga.classificacao_final[1]})
		if liga.classificacao_final[0] == Organizacao.ID_JOGADOR:
			SistemaTreino.titulo(carreira)
		for i: int in range(liga.classificacao_final.size()):
			var time: Organizacao = carreira.organizacao_por_id(liga.classificacao_final[i])
			var colocacao: int = i + 1
			var premio: int = int(premios["campeao"]) if colocacao == 1 else (int(premios["vice"]) if colocacao == 2 else 0)
			if premio > 0:
				_pagar(carreira, time, premio, "Prêmio de %s da etapa %d (%s)" % ["campeão" if colocacao == 1 else "vice",
					liga.etapa, liga.nivel], avisos)
				_pagar_bonus_titulo(carreira, time, colocacao, avisos)
			time.ultima_posicao = colocacao
			var base: float = _reputacao_base(time, liga.nivel)
			var nova: float = time.reputacao + float(r["reputacao"]["por_colocacao"][i])
			nova += (base - nova) * float(r["reputacao"]["volta_ao_normal"])
			time.reputacao = clampf(nova, float(r["reputacao"]["minima"]), float(r["reputacao"]["maxima"]))
			time.historico.append({"ano": liga.ano, "etapa": liga.etapa, "liga": liga.nivel, "posicao": colocacao})
			if time.eh_jogador():
				SistemaClube.fim_de_etapa(carreira, liga, colocacao)
			if not time.eh_jogador():
				GestaoRivais.avaliar_etapa(carreira, time, colocacao)
		resumo["ligas"][liga.nivel] = {"classificacao": liga.classificacao_final.duplicate(),
			"campeao": liga.classificacao_final[0], "vice": liga.classificacao_final[1]}
	# Acesso e rebaixamento.
	var sobem: Array[String] = regional.classificacao_final.slice(0, int(r["acesso"]["sobem"]))
	var caem: Array[String] = SistemaLiga.ultimos_da_fase_de_pontos(nacional, int(r["acesso"]["caem"]))
	var novos_regional: Array[String] = []
	var novos_nacional: Array[String] = []
	for id: String in regional.times:
		if not sobem.has(id):
			novos_regional.append(id)
	for id: String in nacional.times:
		if not caem.has(id):
			novos_nacional.append(id)
	novos_regional.append_array(caem)
	novos_nacional.append_array(sobem)
	for id: String in sobem + caem:
		var time: Organizacao = carreira.organizacao_por_id(id)
		var subiu: bool = sobem.has(id)
		time.reputacao = clampf(time.reputacao + float(r["reputacao"]["subir"] if subiu else r["reputacao"]["cair"]),
			float(r["reputacao"]["minima"]), float(r["reputacao"]["maxima"]))
		time.ultima_posicao = 0   # numa liga nova, a verba começa no multiplicador neutro
		if time.eh_jogador():
			SistemaClube.mudou_de_liga(carreira, subiu)
			carreira.nivel_liga = "nacional" if subiu else "regional"
			avisos.append({"sinal": "liga_mudou", "args": [carreira.nivel_liga, "acesso" if subiu else "rebaixamento"]})
	resumo["sobem"] = sobem
	resumo["caem"] = caem

	# Próxima etapa.
	var ano: int = regional.ano + (1 if regional.etapa == 2 else 0)
	var etapa: int = 1 if regional.etapa == 2 else 2
	carreira.ligas = {
		"regional": SistemaLiga.criar_etapa("regional", novos_regional, ano, etapa, carreira.semente),
		"nacional": SistemaLiga.criar_etapa("nacional", novos_nacional, ano, etapa, carreira.semente),
	}
	avisos.append({"sinal": "etapa_encerrada", "args": [resumo]})
	# Fim do ano: o campeão da Nacional na etapa 2 vai ao Mundial.
	if nacional.etapa == 2:
		avisos.append_array(SistemaMundial.montar(carreira, nacional.classificacao_final[0], nacional.ano))


## Reputação "normal" de um time: a do perfil (ou a base do jogador), mais o bônus da nacional.
static func _reputacao_base(time: Organizacao, nivel: String) -> float:
	var r: Dictionary = Dados.liga()
	var base: float = float(r["reputacao"]["base_jogador"]) if time.eh_jogador() else float(r["perfis"][time.perfil]["reputacao_inicial"])
	return base + (float(r["perfis"]["reputacao_nacional_acima"]) if nivel == "nacional" else 0.0)


static func _pagar(carreira: Carreira, time: Organizacao, valor: int, descricao: String, avisos: Array[Dictionary]) -> void:
	time.dinheiro += valor
	if time.eh_jogador():
		carreira.registrar_lancamento(descricao, valor, "premio")
		avisos.append({"sinal": "premio_recebido", "args": [valor, descricao]})
		avisos.append({"sinal": "dinheiro_mudou", "args": [time.dinheiro]})


## Bônus de título previstos nos contratos (pagos quando a conquista acontece).
static func _pagar_bonus_titulo(carreira: Carreira, time: Organizacao, colocacao: int, avisos: Array[Dictionary]) -> void:
	if colocacao != 1:
		return
	# Bônus de título do patrocinador (só o seu clube tem patrocinador principal).
	if time.eh_jogador() and SistemaPatrocinio.bonus_titulo(carreira) > 0:
		_pagar(carreira, time, SistemaPatrocinio.bonus_titulo(carreira), "Bônus de título do patrocinador", avisos)
	var total: int = 0
	for jogador: Jogador in time.elenco:
		if jogador.contrato:
			total += jogador.contrato.bonus_titulo
	if total <= 0:
		return
	time.dinheiro -= total
	if time.eh_jogador():
		carreira.registrar_lancamento("Bônus de título dos jogadores", -total, "salarios")
		avisos.append({"sinal": "dinheiro_mudou", "args": [time.dinheiro]})


# --- Propostas --------------------------------------------------------------------------

## Propostas vencidas: as normais caem; as pela multa ficam com a decisão do atleta.
static func _vencer_propostas(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	for proposta: Dictionary in carreira.propostas.duplicate():
		if int(proposta["expira_em"]) >= carreira.dia:
			continue
		carreira.propostas.erase(proposta)
		var jogador: Jogador = carreira.organizacao.jogador_por_id(proposta["jogador_id"])
		var time: Organizacao = carreira.rivais.get(proposta["time_id"])
		if jogador == null or time == null:
			continue
		if bool(proposta["pela_multa"]) and Transferencias.atleta_aceita(jogador, time, int(proposta["salario"])):
			var publica: Dictionary = proposta_publica(carreira, proposta)
			if Transferencias.concluir_proposta(carreira, proposta):
				avisos.append({"sinal": "jogador_vendido", "args": [publica]})
				avisos.append({"sinal": "dinheiro_mudou", "args": [carreira.organizacao.dinheiro]})
				avisos.append({"sinal": "elenco_mudou", "args": []})
		else:
			avisos.append({"sinal": "proposta_expirou", "args": [proposta_publica(carreira, proposta)]})


# --- Formatos para a interface ----------------------------------------------------------

static func nome_do_time(carreira: Carreira, id: String) -> Dictionary:
	var time: Organizacao = carreira.organizacao_por_id(id)
	if time == null:
		return {"id": id, "nome": id, "sigla": id.substr(0, 3).to_upper(), "cor": ""}
	return {"id": id, "nome": time.nome, "sigla": time.sigla_ou_iniciais(), "cor": time.cor, "eh_jogador": time.eh_jogador()}


static func jogo_publico(carreira: Carreira, liga: Liga, jogo: Dictionary) -> Dictionary:
	var r: Dictionary = jogo["resultado"]
	var saida: Dictionary = {"liga": liga.nivel, "rodada": jogo["rodada"], "dia": jogo["dia"],
		"a": nome_do_time(carreira, jogo["a"]), "b": nome_do_time(carreira, jogo["b"]), "jogado": not r.is_empty()}
	if not r.is_empty():
		saida["vencedor"] = r["vencedor"]
		saida["abates"] = {"a": int(r["abates"].get(jogo["a"], 0)), "b": int(r["abates"].get(jogo["b"], 0))}
		saida["duracao"] = int(r["duracao"])
		saida["azul"] = r["azul"]
		saida["wo"] = bool(r.get("wo", false))
	return saida


static func serie_publica(carreira: Carreira, serie: Dictionary) -> Dictionary:
	var jogos: Array[Dictionary] = []
	for r: Dictionary in serie["jogos"]:
		jogos.append({"vencedor": r["vencedor"], "azul": r["azul"], "duracao": int(r["duracao"]),
			"abates": {"a": int(r["abates"].get(serie["a"], 0)), "b": int(r["abates"].get(serie["b"], 0))}})
	return {"fase": serie["fase"], "dia": serie["dia"], "a": nome_do_time(carreira, serie["a"]),
		"b": nome_do_time(carreira, serie["b"]), "vitorias": {"a": int(serie["vitorias"][serie["a"]]),
		"b": int(serie["vitorias"][serie["b"]])}, "vencedor": serie["vencedor"], "jogos": jogos,
		"escolhe_lado": SistemaLiga.escolhe_lado_na_serie(serie) if String(serie["vencedor"]).is_empty() else "",
		"melhor_de": int(serie.get("vitorias_necessarias", 3)) * 2 - 1}


static func compromisso_publico(carreira: Carreira, compromisso: Dictionary) -> Dictionary:
	var liga: Liga = compromisso["liga"]
	var adv: String = adversario(compromisso)
	var saida: Dictionary = {"liga": liga.nivel, "etapa": liga.etapa, "dia": carreira.dia,
		"adversario": nome_do_time(carreira, adv), "escolhe_lado": quem_escolhe_lado(carreira, compromisso)}
	if compromisso.has("jogo"):
		saida["tipo"] = "liga"
		saida["rodada"] = compromisso["jogo"]["rodada"]
		saida["formato"] = "MD1"
	else:
		var serie: Dictionary = compromisso["serie"]
		saida["tipo"] = serie["fase"]
		saida["formato"] = "MD%d" % (int(serie.get("vitorias_necessarias", 3)) * 2 - 1)
		saida["serie"] = serie_publica(carreira, serie)
		saida["jogo_da_serie"] = (serie["jogos"] as Array).size() + 1
		saida["indisponiveis"] = SistemaLiga.usados_na_serie(serie, Organizacao.ID_JOGADOR)
		saida["indisponiveis_rival"] = SistemaLiga.usados_na_serie(serie, adv)
	return saida


static func proposta_publica(carreira: Carreira, proposta: Dictionary) -> Dictionary:
	var jogador: Jogador = carreira.organizacao.jogador_por_id(proposta["jogador_id"])
	return {"id": proposta["id"], "time": nome_do_time(carreira, proposta["time_id"]), "jogador_id": proposta["jogador_id"],
		"apelido": jogador.apelido if jogador else "", "valor": proposta["valor"], "salario": proposta["salario"],
		"salario_atual": jogador.contrato.salario if jogador and jogador.contrato else 0,
		"multa": jogador.contrato.multa_rescisoria if jogador and jogador.contrato else 0,
		"pela_multa": proposta["pela_multa"], "expira_em": proposta["expira_em"],
		"dias_para_responder": maxi(0, int(proposta["expira_em"]) - carreira.dia)}
