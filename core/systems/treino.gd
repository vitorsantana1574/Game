class_name SistemaTreino
extends RefCounted
## Agenda semanal, treino, energia, indisposição, satisfação, ego e lealdade do elenco do jogador (GDD 6.1, 6.5 e
## 6.6; proposta aprovada em 03/12: docs/propostas/agenda_treino_ego.md). Regras em data/config/treino.json.
##
## Os rivais não usam a agenda: continuam no plano automático do técnico (SistemaEvolucao.evoluir_mes).
## processar_dia() é chamado por Jogo uma vez por dia e devolve avisos ({"sinal", "args"}) e o custo do dia.

const ESTADO_INICIAL: Dictionary = {
	"x1_principal": "", "x1_secundario": "",
	"indisposto_ate": 0, "motivo": "",
	"carga": 0, "carga_anterior": 0, "contagem": {}, "leves": 0, "relaxar": 0.0, "favorito": 0.0, "jogou_semana": false,
	"uso_campeao": {}, "maestria_frac": {}, "jogos_campeao": {},
	"ultimo_jogo": -999, "ultima_conversa": -999, "ultimo_elogio": -999, "cobrado_ate": -1,
	"promessa": {}, "premio_mes": -1, "ego_frac": 0.0,
	"internas_vencidas": 0, "pediu_vaga": false, "recusas_vaga": 0, "pediu_saida_desde": -1,
}
const ATIVIDADES_LEVES: Array[String] = ["descanso", "relaxar", "psicologico"]
const TIPOS_CONVERSA: Array[String] = ["elogiar", "cobrar", "prometer"]


static func regras() -> Dictionary:
	return Dados.treino()


## Estado de treino do jogador, com os campos que faltarem (saves antigos ou jogador novo).
static func estado(jogador: Jogador) -> Dictionary:
	for chave: String in ESTADO_INICIAL:
		if not jogador.treino.has(chave):
			var valor: Variant = ESTADO_INICIAL[chave]
			jogador.treino[chave] = valor.duplicate() if valor is Dictionary else valor
	return jogador.treino


## Dia da semana do jogo (0 = segunda ... 6 = domingo). O dia 1 da carreira é uma segunda.
static func dia_da_semana(dia: int) -> int:
	return (dia - 1) % 7


static func indisposto(jogador: Jogador, dia: int) -> bool:
	return int(estado(jogador)["indisposto_ate"]) >= dia


# --- Agenda --------------------------------------------------------------------------------------

static func modelos() -> Dictionary:
	var lista: Dictionary = {}
	for chave: String in regras()["modelos"]:
		if not chave.begins_with("_"):
			lista[chave] = regras()["modelos"][chave]
	return lista


## Os 14 turnos da semana do jogador: os dele, se o gestor mudou, ou os do modelo do time.
static func turnos_da_semana(time: Organizacao, jogador: Jogador) -> Array:
	var proprios: Variant = time.agenda.get("por_jogador", {}).get(jogador.id)
	if proprios is Array and (proprios as Array).size() == 14:
		return proprios
	var modelo: Variant = time.agenda.get("modelo", regras()["modelo_inicial"])
	if modelo is Array and (modelo as Array).size() == 14:
		return modelo
	return turnos_do_modelo(str(modelo), jogador, time)


## Semana vazia: 14 turnos sem nada marcado (a agenda começa assim; decisão do dono, 03/12).
static func semana_vazia() -> Array:
	var vazia: Array = []
	vazia.resize(14)
	vazia.fill("")
	return vazia


## Turnos de um modelo pronto. "vazia": nada marcado. "do_tecnico": só com técnico; o Equilibrado com os treinos
## trocados pelo foco do jogador e sem gastar dinheiro (o relaxar vira descanso). Sem técnico, vira a semana vazia;
## com o técnico fora treinando, o plano que ele deixou continua valendo.
static func turnos_do_modelo(modelo: String, jogador: Jogador, time: Organizacao) -> Array:
	var prontos: Dictionary = modelos()
	if prontos.has(modelo):
		return prontos[modelo]
	if modelo != "do_tecnico" or time.tecnico == null:
		return semana_vazia()
	var base: Array = (prontos["equilibrado"] as Array).map(func(a: Variant) -> String: return "descanso" if a == "relaxar" else str(a))
	var por_foco: Array = regras()["tecnico_por_foco"].get(SistemaEvolucao.foco_de_treino(jogador), [])
	var indice: int = 0
	for turno: int in range(base.size()):
		if indice < por_foco.size() and not str(base[turno]) in ATIVIDADES_LEVES:
			base[turno] = por_foco[indice]
			indice += 1
	return base


## Atividades do dia. Turno vazio ("") vale como descanso: o jogador fica livre, recupera energia e não treina.
## Nada marcado: modelo vazio e nenhum jogador com semana própria preenchida.
static func agenda_vazia(time: Organizacao) -> bool:
	if str(time.agenda.get("modelo", regras()["modelo_inicial"])) != "vazia":
		return false
	for turnos: Variant in time.agenda.get("por_jogador", {}).values():
		for atividade: Variant in turnos:
			if not str(atividade).is_empty():
				return false
	return true


static func atividades_do_dia(time: Organizacao, jogador: Jogador, dia: int) -> Array:
	var semana: Array = turnos_da_semana(time, jogador)
	var inicio: int = dia_da_semana(dia) * 2
	return [str(semana[inicio]), str(semana[inicio + 1])].map(func(a: String) -> String: return "descanso" if a.is_empty() else a)


## Valida uma lista de 14 atividades. Devolve "" se estiver tudo certo, ou a mensagem do erro.
static func validar_turnos(turnos: Variant) -> String:
	if not turnos is Array or (turnos as Array).size() != 14:
		return "A semana precisa de 14 turnos (manhã e tarde de 7 dias)."
	for atividade: Variant in turnos:
		if not str(atividade).is_empty() and not regras()["atividades"].has(str(atividade)):
			return "Atividade desconhecida: %s." % str(atividade)
	return ""


# --- Dia ---------------------------------------------------------------------------------------

## Um dia do elenco do jogador. Retorno: {"avisos": [{"sinal", "args"}], "custo": int (reais)}.
static func processar_dia(carreira: Carreira) -> Dictionary:
	var time: Organizacao = carreira.organizacao
	var dia: int = carreira.dia
	var avisos: Array[Dictionary] = []
	var custo: int = 0
	var jogo_hoje: bool = not GestaoLiga.compromisso_pendente(carreira).is_empty()
	SistemaTecnicos.conferir_ferias(carreira, avisos)
	var f_tecnico: float = fator_tecnico_do_time(time, dia)
	if bootcamp_ativo(time, dia):
		f_tecnico *= 1.0 + float(regras()["bootcamp"]["bonus_treino"])
	var turnos_treinados: int = 0
	var disponiveis: int = 0
	for jogador: Jogador in time.elenco:
		if not indisposto(jogador, dia):
			disponiveis += 1
	var tem_interna: bool = false
	carreira.treino_do_dia.clear()
	for jogador: Jogador in time.elenco:
		_restaurar_titular(time, jogador, dia, avisos)
		var feito: Dictionary = {"id": jogador.id, "apelido": jogador.apelido, "jogo": jogo_hoje, "energia_antes": snappedf(jogador.energia, 0.1), "turnos": []}
		var cheios: Dictionary = jogador.atributos.duplicate()
		if jogo_hoje and not indisposto(jogador, dia):
			_concentracao(jogador, f_tecnico)
		else:
			for atividade: String in atividades_do_dia(time, jogador, dia):
				if indisposto(jogador, dia):
					atividade = "descanso"
				elif regras()["atividades"][atividade]["tipo"] == "treino" and jogador.satisfacao < float(regras()["satisfacao"]["recusa_treinar"]):
					atividade = "descanso"  # recusa treinar
				var regra_atividade: Dictionary = regras()["atividades"][atividade]
				if int(regra_atividade.get("exige_elenco", 0)) > disponiveis:
					atividade = str(regra_atividade["sem_elenco"])
				if atividade == "interna":
					tem_interna = true
				var antes: Dictionary = _retrato(jogador)
				custo += aplicar_atividade(time, jogador, atividade, dia, f_tecnico)
				feito["turnos"].append({"atividade": atividade, "ganhos": _ganhos_entre(antes, _retrato(jogador)), "energia": snappedf(jogador.energia, 0.1)})
				if regras()["atividades"][atividade]["tipo"] == "treino":
					turnos_treinados += 1
		_noite(jogador)
		feito["energia"] = snappedf(jogador.energia, 0.1)
		feito["subiu"] = (jogador.atributos.keys() as Array).filter(func(a: String) -> bool: return int(jogador.atributos[a]) > int(cheios.get(a, 0)))
		carreira.treino_do_dia.append(feito)
		_sortear_indisposicao(carreira, jogador, dia, avisos)
		_conferir_promessa(jogador, dia, avisos)
	if tem_interna:
		_duelos_da_interna(carreira, time, dia, avisos)
	_conferir_tecnico_treinando(carreira, time, dia, avisos)
	SistemaTecnicos.cansar(carreira, SistemaTecnicos.cansaco_do_treino(turnos_treinados, time.elenco.size()), avisos)
	_conferir_fim_do_bootcamp(time, dia, avisos)
	if dia_da_semana(dia) == 6:
		_fechar_semana(carreira, time, dia, avisos)
	if (dia - 1) % Dados.dias_por_mes() == 0 and dia > 1:
		_fechar_mes(carreira, time, dia, avisos)
	return {"avisos": avisos, "custo": custo}


## Fator do técnico no treino: enquanto ele está fora treinando, o time treina como se não tivesse técnico.
## De férias, também; cansado demais, rende menos (SistemaTecnicos.efetivo).
static func fator_tecnico_do_time(time: Organizacao, dia: int) -> float:
	if tecnico_treinando(time, dia):
		return float(regras()["tecnico_treino"]["fator_time"])
	return SistemaEvolucao.fator_tecnico(SistemaTecnicos.efetivo(time, dia))


static func tecnico_treinando(time: Organizacao, dia: int) -> bool:
	var tt: Dictionary = time.convivencia.get("tecnico_treino", {})
	return not tt.is_empty() and (dia < 0 or int(tt["ate"]) >= dia)


## Aplica um turno. Devolve o custo em reais.
static func aplicar_atividade(time: Organizacao, jogador: Jogador, atividade: String, dia: int, f_tecnico: float) -> int:
	var r: Dictionary = regras()
	var st: Dictionary = estado(jogador)
	var regra: Dictionary = r["atividades"][atividade]
	var resistencia: float = float(jogador.atributos.get("resistencia", 50)) / 100.0
	if regra["tipo"] == "treino":
		var contagem: Dictionary = st["contagem"]
		contagem[atividade] = int(contagem.get(atividade, 0)) + 1
		st["carga"] = int(st["carga"]) + 1
		var fator: float = rendimento_do_treino(jogador, atividade, dia)
		for atributo: String in regra["ganhos"]:
			SistemaEvolucao.treinar(jogador, atributo, float(regra["ganhos"][atributo]) * fator * float(r["fator_ganho"]), f_tecnico)
		if regra.has("maestria_principal"):
			_treinar_maestria(jogador, str(st["x1_principal"]), float(regra["maestria_principal"]) * fator, dia, true)
			_treinar_maestria(jogador, str(st["x1_secundario"]), float(regra["maestria_secundario"]) * fator, dia, false)
		jogador.energia = maxf(0.0, jogador.energia + float(regra["energia"]) * _fator_custo(resistencia))
		return 0
	st["leves"] = int(st["leves"]) + 1
	for atributo: String in regra["ganhos"]:
		SistemaEvolucao.treinar(jogador, atributo, float(regra["ganhos"][atributo]) * float(r["fator_ganho"]), f_tecnico)
	var bonus: float = 1.0 + float(r["energia"]["leve_bonus_resistencia"]) * (resistencia - 0.5)
	jogador.energia = minf(100.0, jogador.energia + float(regra["energia"]) * bonus)
	st["relaxar"] = float(st["relaxar"]) + float(regra.get("satisfacao", 0.0))
	if regra.has("ego"):
		mudar_ego(null, jogador, float(regra["ego"]))
	return int(regra["custo"])


## Quanto o próximo turno de treino rende (monotonia, energia, insatisfação e cobrança).
static func rendimento_do_treino(jogador: Jogador, atividade: String, dia: int) -> float:
	var r: Dictionary = regras()
	var st: Dictionary = estado(jogador)
	var fator: float = 1.0
	if int(st["contagem"].get(atividade, 0)) > int(r["monotonia"]["turnos_livres"]):
		fator *= float(r["monotonia"]["fator"])
	if jogador.energia < float(r["energia"]["treino_abaixo_de"]):
		fator *= float(r["energia"]["fator_treino_cansado"])
	if jogador.satisfacao < float(r["satisfacao"]["pede_para_sair"]):
		fator *= float(r["satisfacao"]["rendimento_insatisfeito"])
	if int(st["cobrado_ate"]) >= dia:
		fator *= float(r["conversa"]["cobrar"]["bonus_treino"])
	return fator


static func _fator_custo(resistencia: float) -> float:
	var energia: Dictionary = Dados.balanceamento()["energia"]
	return float(energia["custo_resistencia_base"]) - float(energia["custo_resistencia_reducao"]) * resistencia


## Dia de jogo oficial: ninguém treina; quem está concentrado (titular ou reserva) aprende vendo.
static func _concentracao(jogador: Jogador, f_tecnico: float) -> void:
	var r: Dictionary = regras()
	var analise: Dictionary = r["atividades"]["analise"]["ganhos"]
	for atributo: String in analise:
		SistemaEvolucao.treinar(jogador, atributo, float(analise[atributo]) * float(r["jogo_oficial"]["analise_por_dia"]) * float(r["fator_ganho"]), f_tecnico)


## Recuperação de toda noite: quem está mais cansado dorme melhor (a energia se acomoda num nível que depende do plano).
static func _noite(jogador: Jogador) -> void:
	var e: Dictionary = regras()["energia"]
	var resistencia: float = float(jogador.atributos.get("resistencia", 50)) / 100.0
	var ganho: float = float(e["noite_base"]) + float(e["noite_por_resistencia"]) * resistencia
	ganho += float(e["noite_fracao_falta"]) * (100.0 - jogador.energia)
	jogador.energia = clampf(jogador.energia + ganho, 0.0, 100.0)


## Chance de indisposição do dia (gripe, dor no punho...). Sorteio estável por semente, dia e jogador.
static func chance_indisposicao(jogador: Jogador) -> float:
	var r: Dictionary = regras()["indisposicao"]
	var st: Dictionary = estado(jogador)
	var chance: float = float(r["base"])
	chance += float(r["energia_maxima"]) * clampf((float(r["energia_limite"]) - jogador.energia) / float(r["energia_limite"]), 0.0, 1.0)
	chance += float(r["por_turno_de_carga"]) * maxf(0.0, float(int(st["carga_anterior"]) - int(regras()["carga"]["turnos_livres"])))
	return chance


static func _sortear_indisposicao(carreira: Carreira, jogador: Jogador, dia: int, avisos: Array[Dictionary]) -> void:
	if indisposto(jogador, dia):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, dia, jogador.id, "indisposicao"])
	if rng.randf() >= chance_indisposicao(jogador):
		return
	var r: Dictionary = regras()["indisposicao"]
	var longa: bool = rng.randf() < float(r["chance_longa"])
	var faixa: Array = r["longa"] if longa else r["curta"]
	var dias: int = rng.randi_range(int(faixa[0]), int(faixa[1]))
	var motivos: Array = r["motivos_longos"] if longa else r["motivos_curtos"]
	var st: Dictionary = estado(jogador)
	st["indisposto_ate"] = dia + dias
	st["motivo"] = str(motivos[rng.randi() % motivos.size()])
	avisos.append({"sinal": "indisposicao", "args": [jogador.id, jogador.apelido, dias, st["motivo"]]})


# --- Maestria ----------------------------------------------------------------------------------

static func _treinar_maestria(jogador: Jogador, campeao_id: String, bruto: float, dia: int, principal: bool) -> void:
	if campeao_id.is_empty() or not jogador.dominio_campeoes.has(campeao_id):
		return
	var r: Dictionary = regras()["maestria"]
	var atual: int = int(jogador.dominio_campeoes[campeao_id])
	if principal and DominioCampeoes.e_principal(atual):
		var st: Dictionary = estado(jogador)
		st["favorito"] = minf(float(r["satisfacao_favorito_teto_semana"]), float(st["favorito"]) + float(r["satisfacao_favorito"]))
	var fator: float = clampf((100.0 - atual) / float(r["divisor"]), float(r["fator_minimo"]), float(r["fator_maximo"]))
	somar_maestria(jogador, campeao_id, bruto * fator, dia)


## Soma maestria (com frações acumuladas) e marca o uso do campeão (que adia o desgaste).
static func somar_maestria(jogador: Jogador, campeao_id: String, valor: float, dia: int) -> void:
	var st: Dictionary = estado(jogador)
	st["uso_campeao"][campeao_id] = dia
	var fracoes: Dictionary = st["maestria_frac"]
	var total: float = float(fracoes.get(campeao_id, 0.0)) + valor
	var inteiro: int = int(total) if total >= 0.0 else -int(ceil(-total))
	fracoes[campeao_id] = total - inteiro
	if inteiro != 0:
		jogador.dominio_campeoes[campeao_id] = clampi(int(jogador.dominio_campeoes.get(campeao_id, 0)) + inteiro, 0, 100)


## Jogo oficial com um campeão (todos os times): maestria sobe um pouco e o uso fica registrado.
static func jogo_oficial(jogador: Jogador, campeao_id: String, dia: int) -> void:
	var st: Dictionary = estado(jogador)
	st["ultimo_jogo"] = dia
	st["jogou_semana"] = true
	if not campeao_id.is_empty():
		somar_maestria(jogador, campeao_id, float(regras()["maestria"]["por_jogo_oficial"]), dia)
		# Histórico público com data (os rivais pesam mais os jogos recentes): guarda os últimos 20 por campeão.
		var jogos: Array = st["jogos_campeao"].get(campeao_id, [])
		jogos.append(dia)
		st["jogos_campeao"][campeao_id] = jogos.slice(maxi(0, jogos.size() - 20))
	SistemaEvolucao.treinar(jogador, "mental", float(regras()["jogo_oficial"]["mental_por_jogo"]), 1.0)


## Desgaste semanal: Main e Mono sem jogo nem X1 há mais de 45 dias perdem 1 por semana, até 60.
static func _desgastar_maestria(jogador: Jogador, dia: int, avisos: Array[Dictionary]) -> void:
	var r: Dictionary = regras()["maestria"]
	var st: Dictionary = estado(jogador)
	for campeao_id: String in jogador.dominio_campeoes:
		var atual: int = int(jogador.dominio_campeoes[campeao_id])
		if not DominioCampeoes.e_principal(atual):
			continue
		if not st["uso_campeao"].has(campeao_id):
			st["uso_campeao"][campeao_id] = dia  # o desgaste começa a contar a partir de agora
			continue
		if dia - int(st["uso_campeao"][campeao_id]) <= int(r["desgaste_apos_dias"]):
			continue
		var novo: int = maxi(int(r["desgaste_piso"]), atual - int(r["desgaste_por_semana"]))
		jogador.dominio_campeoes[campeao_id] = novo
		var antes: String = DominioCampeoes.nivel(atual)["id"]
		var depois: Dictionary = DominioCampeoes.nivel(novo)
		if antes != depois["id"]:
			avisos.append({"sinal": "maestria_mudou_de_faixa", "args": [jogador.id, jogador.apelido, campeao_id, depois["nome"]]})


# --- Satisfação, ego e lealdade ---------------------------------------------------------------

static func capitao_bom(time: Organizacao) -> bool:
	var capitao: Jogador = time.jogador_por_id(time.capitao_id)
	var r: Dictionary = regras()["capitao"]
	return capitao != null and capitao.ego <= int(r["ego_maximo"]) and int(capitao.atributos.get("mental", 0)) >= int(r["mental_minimo"])


## Muda a satisfação. Quedas ficam menores com um capitão bom (menos para o próprio capitão).
static func mudar_satisfacao(time: Organizacao, jogador: Jogador, delta: float) -> void:
	if delta < 0.0 and time != null and jogador.id != time.capitao_id and capitao_bom(time):
		delta *= 1.0 - float(regras()["capitao"]["reducao_quedas"])
	jogador.satisfacao = clampf(jogador.satisfacao + delta, 0.0, 100.0)


## Muda o ego. As subidas são multiplicadas pelo tamanho do palco (regional 0,5, nacional 1); as descidas, não.
static func mudar_ego(carreira: Carreira, jogador: Jogador, delta: float) -> void:
	if delta > 0.0 and carreira != null:
		var liga: String = carreira.liga_do_time(Organizacao.ID_JOGADOR)
		delta *= float(regras()["ego"]["palco"].get(liga, 1.0))
	var st: Dictionary = estado(jogador)
	var total: float = float(st["ego_frac"]) + delta
	var inteiro: int = int(total) if total >= 0.0 else -int(ceil(-total))
	st["ego_frac"] = total - inteiro
	jogador.ego = clampi(jogador.ego + inteiro, 1, 100)


static func mudar_lealdade(jogador: Jogador, delta: float) -> void:
	jogador.lealdade = clampf(jogador.lealdade + delta, 0.0, 100.0)


## Resultado de um jogo oficial do jogador (liga ou série), pela tela ou no automático.
static func resultado_oficial(carreira: Carreira, venceu: bool) -> void:
	var time: Organizacao = carreira.organizacao
	var r: Dictionary = regras()
	var derrotas: int = 0 if venceu else int(time.convivencia.get("derrotas_seguidas", 0)) + 1
	time.convivencia["derrotas_seguidas"] = derrotas
	var sequencia: bool = derrotas > 0 and derrotas % int(r["satisfacao"]["derrotas_seguidas"]) == 0
	for jogador: Jogador in time.elenco:
		mudar_satisfacao(time, jogador, float(r["satisfacao"]["vitoria"] if venceu else r["satisfacao"]["derrota"]))
		if sequencia:
			mudar_satisfacao(time, jogador, float(r["satisfacao"]["derrotas_seguidas_extra"]))
			mudar_ego(carreira, jogador, float(r["ego"]["derrotas_seguidas"]))
		if bool(estado(jogador)["pediu_vaga"]) and int(estado(jogador)["ultimo_jogo"]) != carreira.dia:
			vaga_recusada(time, jogador)
		var promessa: Dictionary = estado(jogador)["promessa"]
		if not promessa.is_empty():
			promessa["jogos"] = int(promessa["jogos"]) + 1
			if int(estado(jogador)["ultimo_jogo"]) == carreira.dia:
				promessa["titular"] = int(promessa["titular"]) + 1


## Título do time do jogador.
static func titulo(carreira: Carreira) -> void:
	var r: Dictionary = regras()
	for jogador: Jogador in carreira.organizacao.elenco:
		mudar_satisfacao(carreira.organizacao, jogador, float(r["satisfacao"]["titulo"]))
		mudar_ego(carreira, jogador, float(r["ego"]["titulo"]))
		mudar_lealdade(jogador, float(r["lealdade"]["titulo"]))


## Proposta de rival recebida por um jogador seu: o ego sobe (com o palco).
static func proposta_recebida(carreira: Carreira, jogador: Jogador) -> void:
	mudar_ego(carreira, jogador, float(regras()["ego"]["proposta"]))


static func _fechar_semana(carreira: Carreira, time: Organizacao, dia: int, avisos: Array[Dictionary]) -> void:
	var r: Dictionary = regras()
	var s: Dictionary = r["satisfacao"]
	var resumo: Array[Dictionary] = []
	for jogador: Jogador in time.elenco:
		var st: Dictionary = estado(jogador)
		mudar_satisfacao(time, jogador, (float(s["normal"]) - jogador.satisfacao) * float(s["volta_ao_normal"]))
		var excesso: int = maxi(0, int(st["carga"]) - int(r["carga"]["turnos_livres"]))
		if excesso > 0:
			var mult: float = float(r["carga"]["multiplicador_ego_alto"]) if jogador.ego > int(r["carga"]["ego_alto"]) else 1.0
			mudar_satisfacao(time, jogador, -excesso * float(r["carga"]["satisfacao_por_turno"]) * mult)
		if int(st["leves"]) >= int(s["semana_leve_turnos"]):
			mudar_satisfacao(time, jogador, float(s["semana_leve"]))
		mudar_satisfacao(time, jogador, minf(float(s["relaxar_teto_semana"]), float(st["relaxar"])))
		mudar_satisfacao(time, jogador, float(st["favorito"]))
		if bool(st["jogou_semana"]):
			mudar_satisfacao(time, jogador, float(s["jogou_na_semana"]))
		_desgastar_maestria(jogador, dia, avisos)
		resumo.append({"id": jogador.id, "apelido": jogador.apelido, "energia": snappedf(jogador.energia, 0.1),
			"satisfacao": snappedf(jogador.satisfacao, 0.1), "carga": int(st["carga"]),
			"indisposto": indisposto(jogador, dia + 1), "motivo": st["motivo"] if indisposto(jogador, dia + 1) else ""})
		st["carga_anterior"] = st["carga"]
		st["carga"] = 0
		st["contagem"] = {}
		st["leves"] = 0
		st["relaxar"] = 0.0
		st["favorito"] = 0.0
		st["jogou_semana"] = false
	avisos.append({"sinal": "resumo_semana", "args": [{"dia": dia, "jogadores": resumo}]})


static func _fechar_mes(carreira: Carreira, time: Organizacao, dia: int, avisos: Array[Dictionary]) -> void:
	var r: Dictionary = regras()
	var media: float = 0.0
	var com_salario: int = 0
	for jogador: Jogador in time.elenco:
		if jogador.contrato:
			media += float(jogador.contrato.salario)
			com_salario += 1
	media = media / maxf(1.0, float(com_salario))
	var time_jogou: bool = false
	for jogador: Jogador in time.elenco:
		if dia - int(estado(jogador)["ultimo_jogo"]) <= Dados.dias_por_mes():
			time_jogou = true
	var briga: bool = time.jogador_por_id(time.capitao_id) != null and time.jogador_por_id(time.capitao_id).ego > int(r["capitao"]["ego_briga"])
	for jogador: Jogador in time.elenco:
		var st: Dictionary = estado(jogador)
		# Lealdade pelo tempo de casa
		if jogador.lealdade < float(r["lealdade"]["teto_tempo"]):
			mudar_lealdade(jogador, minf(float(r["lealdade"]["por_mes"]), float(r["lealdade"]["teto_tempo"]) - jogador.lealdade))
		# Banco: reserva sem jogo oficial num mês em que o time jogou
		if time_jogou and dia - int(st["ultimo_jogo"]) > Dados.dias_por_mes():
			var mult: float = float(r["satisfacao"]["multiplicador_ego_alto_banco"]) if jogador.ego > int(r["carga"]["ego_alto"]) else 1.0
			mudar_satisfacao(time, jogador, float(r["satisfacao"]["reserva_sem_jogo_mes"]) * mult)
		# Salário bem acima do elenco
		if jogador.contrato and com_salario > 1:
			if float(jogador.contrato.salario) >= media * float(r["satisfacao"]["salario_acima_da_media"]):
				mudar_satisfacao(time, jogador, float(r["satisfacao"]["salario_acima"]))
			if float(jogador.contrato.salario) >= media * float(r["ego"]["salario_muito_acima"]):
				mudar_ego(carreira, jogador, float(r["ego"]["salario_muito_acima_ganho"]))
		# Briga de egos com capitão de ego alto
		if briga and jogador.id != time.capitao_id and jogador.ego > int(r["capitao"]["ego_briga"]):
			mudar_satisfacao(null, jogador, float(r["capitao"]["briga_por_mes"]))
		# Pedido para sair
		if jogador.satisfacao < float(r["satisfacao"]["pede_para_sair"]):
			if int(st["pediu_saida_desde"]) < 0:
				st["pediu_saida_desde"] = dia
				avisos.append({"sinal": "pede_para_sair", "args": [jogador.id, jogador.apelido]})
				carreira.registrar_noticia({"tipo": "pede_para_sair", "jogador_id": jogador.id, "apelido": jogador.apelido,
					"de": Organizacao.ID_JOGADOR, "para": "", "valor": 0})
			elif dia - int(st["pediu_saida_desde"]) >= int(r["lealdade"]["pedido_ignorado_meses"]) * Dados.dias_por_mes():
				mudar_lealdade(jogador, float(r["lealdade"]["pedido_ignorado"]))
				st["pediu_saida_desde"] = dia
		else:
			st["pediu_saida_desde"] = -1


# --- Promessas e partidas internas ---------------------------------------------------------------

static func _conferir_promessa(jogador: Jogador, dia: int, avisos: Array[Dictionary]) -> void:
	var st: Dictionary = estado(jogador)
	var promessa: Dictionary = st["promessa"]
	if promessa.is_empty() or int(promessa["ate"]) > dia:
		return
	var r: Dictionary = regras()["conversa"]["prometer"]
	var jogos: int = int(promessa["jogos"])
	var cumprida: bool = jogos == 0 or float(promessa["titular"]) / float(jogos) >= float(r["fracao_titular"])
	st["promessa"] = {}
	if cumprida:
		mudar_satisfacao(null, jogador, float(r["cumprida"]))
		mudar_lealdade(jogador, float(regras()["lealdade"]["promessa_cumprida"]))
		avisos.append({"sinal": "promessa_cumprida", "args": [jogador.id, jogador.apelido]})
	else:
		mudar_satisfacao(null, jogador, float(r["quebrada"]))
		mudar_lealdade(jogador, float(regras()["lealdade"]["promessa_quebrada"]))
		avisos.append({"sinal": "promessa_quebrada", "args": [jogador.id, jogador.apelido]})


## Duelos da partida interna: cada titular contra o melhor reserva disponível da mesma posição.
static func _duelos_da_interna(carreira: Carreira, time: Organizacao, dia: int, avisos: Array[Dictionary]) -> void:
	var r: Dictionary = regras()["interna"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, dia, "interna"])
	for posicao: String in Jogador.POSICOES:
		var titular: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
		if titular == null or indisposto(titular, dia):
			continue
		var reserva: Jogador = null
		for jogador: Jogador in time.elenco:
			if jogador.posicao_principal != posicao or time.eh_titular(jogador.id) or indisposto(jogador, dia):
				continue
			if reserva == null or jogador.nivel_geral(posicao) > reserva.nivel_geral(posicao):
				reserva = jogador
		if reserva == null:
			continue
		var diferenca: float = reserva.nivel_geral(posicao) - titular.nivel_geral(posicao)
		var chance: float = 1.0 / (1.0 + exp(-diferenca / 5.0))
		var st: Dictionary = estado(reserva)
		if rng.randf() < chance:
			mudar_satisfacao(time, reserva, float(r["satisfacao_reserva_venceu"]))
			st["internas_vencidas"] = int(st["internas_vencidas"]) + 1
			if int(st["internas_vencidas"]) >= int(r["vitorias_para_pedir_vaga"]) and not bool(st["pediu_vaga"]):
				st["pediu_vaga"] = true
				avisos.append({"sinal": "pede_vaga", "args": [reserva.id, reserva.apelido, posicao]})
		else:
			st["internas_vencidas"] = 0


## Quando um titular que pediu vaga não é escalado, conta como recusa; duas recusas = banco prolongado.
static func vaga_recusada(time: Organizacao, jogador: Jogador) -> void:
	var r: Dictionary = regras()["interna"]
	var st: Dictionary = estado(jogador)
	if not bool(st["pediu_vaga"]):
		return
	st["recusas_vaga"] = int(st["recusas_vaga"]) + 1
	st["pediu_vaga"] = false
	st["internas_vencidas"] = 0
	if int(st["recusas_vaga"]) >= int(r["recusas_para_banco"]):
		st["recusas_vaga"] = 0
		mudar_satisfacao(time, jogador, float(r["banco_prolongado"]))


# --- Dia de jogo: substitutos ------------------------------------------------------------------

## Antes de um jogo oficial: titular indisposto sai e entra o melhor reserva disponível (da posição, se houver).
## O titular original volta sozinho quando melhorar (_restaurar_titular).
static func substituir_indispostos(time: Organizacao, dia: int) -> Array[Dictionary]:
	var trocas: Array[Dictionary] = []
	var originais: Dictionary = time.convivencia.get("titular_original", {})
	for posicao: String in Jogador.POSICOES:
		var titular: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
		if titular == null or not indisposto(titular, dia):
			continue
		var melhor: Jogador = null
		for jogador: Jogador in time.elenco:
			if time.eh_titular(jogador.id) or indisposto(jogador, dia):
				continue
			var nota: float = jogador.nivel_geral(posicao) + (5.0 if jogador.posicao_principal == posicao else 0.0)
			if melhor == null or nota > melhor.nivel_geral(posicao) + (5.0 if melhor.posicao_principal == posicao else 0.0):
				melhor = jogador
		if melhor == null:
			time.titulares.erase(posicao)
		else:
			time.titulares[posicao] = melhor.id
		if not originais.has(posicao):
			originais[posicao] = titular.id
		trocas.append({"posicao": posicao, "saiu": titular.id, "entrou": melhor.id if melhor else ""})
	time.convivencia["titular_original"] = originais
	return trocas


static func _restaurar_titular(time: Organizacao, jogador: Jogador, dia: int, avisos: Array[Dictionary]) -> void:
	var originais: Dictionary = time.convivencia.get("titular_original", {})
	for posicao: String in originais.keys():
		if originais[posicao] != jogador.id or indisposto(jogador, dia):
			continue
		originais.erase(posicao)
		if time.jogador_por_id(jogador.id) != null and not time.eh_titular(jogador.id):
			time.titulares[posicao] = jogador.id
			avisos.append({"sinal": "elenco_mudou", "args": []})


## Jogadores disponíveis para jogo hoje.
static func disponiveis(time: Organizacao, dia: int) -> int:
	var total: int = 0
	for jogador: Jogador in time.elenco:
		if not indisposto(jogador, dia):
			total += 1
	return total


# --- Técnico ----------------------------------------------------------------------------------

static func _conferir_tecnico_treinando(carreira: Carreira, time: Organizacao, dia: int, avisos: Array[Dictionary]) -> void:
	var tt: Dictionary = time.convivencia.get("tecnico_treino", {})
	if tt.is_empty() or int(tt["ate"]) >= dia:
		return
	time.convivencia.erase("tecnico_treino")
	if time.tecnico == null:
		return
	var atributo: String = str(tt["atributo"])
	time.tecnico.atributos[atributo] = mini(100, int(time.tecnico.atributos.get(atributo, 50)) + int(tt["ganho"]))
	avisos.append({"sinal": "tecnico_voltou_do_treino", "args": [atributo, int(time.tecnico.atributos[atributo])]})


## Ganho do treino do técnico: +1 em 7 dias, +2 em 14 (+1 acima de 45 anos ou com o atributo a partir de 85).
static func ganho_tecnico(tecnico: Tecnico, atributo: String, dias: int) -> int:
	var r: Dictionary = regras()["tecnico_treino"]
	var ganho: int = int(r["opcoes"][str(dias)]["ganho"])
	if tecnico.idade > int(r["idade_reduz"]) or int(tecnico.atributos.get(atributo, 50)) >= int(r["valor_alto"]):
		ganho = mini(ganho, 1)
	return ganho


# --- Previsão -------------------------------------------------------------------------------

## Energia, carga, risco de indisposição e custo previstos de cada jogador ao fim dos próximos 7 dias, sem mexer
## em nada (simula cópias). dias_de_jogo: dias com jogo oficial do time nesse período.
static func previsao_semana(carreira: Carreira, dias_de_jogo: Array) -> Array[Dictionary]:
	var time: Organizacao = carreira.organizacao
	var f_tecnico: float = fator_tecnico_do_time(time, carreira.dia + 1)
	var lista: Array[Dictionary] = []
	for original: Jogador in time.elenco:
		var jogador: Jogador = Jogador.de_dicionario(original.para_dicionario())
		var st: Dictionary = estado(jogador)
		var custo: int = 0
		var risco: float = 0.0
		var treinos: int = 0
		var pela_metade: int = 0
		var curva: Array[float] = [snappedf(jogador.energia, 0.1)]
		for passo: int in range(1, 8):
			var dia: int = carreira.dia + passo
			if dias_de_jogo.has(dia):
				SistemaEnergia.gastar_partida(jogador, true)
				curva.append(snappedf(jogador.energia, 0.1))
			else:
				var turno: int = 0
				for atividade: String in atividades_do_dia(time, jogador, dia):
					if indisposto(jogador, dia):
						atividade = "descanso"
					if regras()["atividades"][atividade]["tipo"] == "treino":
						treinos += 1
						if jogador.energia < float(regras()["energia"]["treino_abaixo_de"]):
							pela_metade += 1
					custo += aplicar_atividade(time, jogador, atividade, dia, f_tecnico)
					turno += 1
					if turno == 1:
						curva.append(snappedf(jogador.energia, 0.1))
			_noite(jogador)
			curva.append(snappedf(jogador.energia, 0.1))
			risco = 1.0 - (1.0 - risco) * (1.0 - chance_indisposicao(jogador))
		lista.append({"id": original.id, "apelido": original.apelido, "energia": snappedf(jogador.energia, 0.1),
			"turnos_de_treino": treinos, "acima_da_carga": maxi(0, treinos - int(regras()["carga"]["turnos_livres"])),
			"risco_indisposicao": snappedf(risco, 0.001), "custo": custo,
			"curva": curva, "pela_metade": pela_metade, "ganhos": _ganhos_entre(_retrato(original), _retrato(jogador))})
	return lista


## Atributos com a fração acumulada: {atributo: valor}.
static func _retrato(jogador: Jogador) -> Dictionary:
	var valores: Dictionary = {}
	for atributo: String in jogador.atributos:
		valores[atributo] = float(jogador.atributos[atributo]) + float(jogador.progresso.get(atributo, 0.0))
	return valores


## Quanto cada atributo andou entre dois retratos; os que não mudaram ficam de fora.
static func _ganhos_entre(antes: Dictionary, depois: Dictionary) -> Dictionary:
	var ganhos: Dictionary = {}
	for atributo: String in depois:
		var valor: float = snappedf(float(depois[atributo]) - float(antes.get(atributo, 0.0)), 0.0001)
		if valor != 0.0:
			ganhos[atributo] = valor
	return ganhos


# --- Bootcamp (decisão do dono, 18/12) --------------------------------------------------------

static func bootcamp_ativo(time: Organizacao, dia: int) -> bool:
	var b: Dictionary = time.convivencia.get("bootcamp", {})
	return not b.is_empty() and int(b["inicio"]) <= dia and dia <= int(b["ate"])


## Janela aberta hoje (ou {}), e se o bootcamp ainda pode ser feito nela.
## {"id", "nome", "ultimo_inicio" (dia absoluto), "custo", "dias", "feito", "motivo"} — motivo "" quando pode.
static func bootcamp_disponivel(carreira: Carreira) -> Dictionary:
	var r: Dictionary = regras()["bootcamp"]
	var time: Organizacao = carreira.organizacao
	var dia_do_ano: int = Calendario.dia_do_ano(carreira.dia)
	var ano: int = Calendario.ano(carreira.dia)
	var pessoas: int = time.elenco.size() + (1 if time.tecnico else 0)
	for janela: Dictionary in r["janelas"]:
		if dia_do_ano < int(janela["inicio"]) or dia_do_ano > int(janela["ultimo_inicio"]):
			continue
		var chave: String = "%d:%s" % [ano, janela["id"]]
		var saida: Dictionary = {"id": janela["id"], "nome": janela["nome"], "dias": int(r["dias"]),
			"custo": pessoas * int(r["custo_por_pessoa"]), "pessoas": pessoas,
			"ultimo_inicio": SistemaLiga.dia_absoluto(ano, int(janela["ultimo_inicio"])),
			"feito": (time.convivencia.get("bootcamps_feitos", []) as Array).has(chave), "motivo": ""}
		if saida["feito"]:
			saida["motivo"] = "ja_feito"
		elif bootcamp_ativo(time, carreira.dia):
			saida["motivo"] = "em_andamento"
		elif bool(janela.get("so_classificado", false)) and not (SistemaMundial.em_andamento(carreira)
				and carreira.mundial.times.has(Organizacao.ID_JOGADOR)):
			saida["motivo"] = "nao_classificado"
		elif time.elenco.size() < Jogador.POSICOES.size():
			saida["motivo"] = "sem_elenco"
		elif int(saida["custo"]) > time.dinheiro:
			saida["motivo"] = "sem_dinheiro"
		return saida
	return {}


## Começa o bootcamp hoje (quem chamou já conferiu bootcamp_disponivel e cobrou).
static func iniciar_bootcamp(carreira: Carreira, janela: String) -> Dictionary:
	var r: Dictionary = regras()["bootcamp"]
	var time: Organizacao = carreira.organizacao
	var b: Dictionary = {"inicio": carreira.dia, "ate": carreira.dia + int(r["dias"]) - 1, "janela": janela}
	time.convivencia["bootcamp"] = b
	var feitos: Array = time.convivencia.get("bootcamps_feitos", [])
	feitos.append("%d:%s" % [Calendario.ano(carreira.dia), janela])
	time.convivencia["bootcamps_feitos"] = feitos.slice(maxi(0, feitos.size() - 6))
	return b


## No fim do último dia, o elenco fica com energia cheia; o registro sai no dia seguinte.
static func _conferir_fim_do_bootcamp(time: Organizacao, dia: int, avisos: Array[Dictionary]) -> void:
	var b: Dictionary = time.convivencia.get("bootcamp", {})
	if b.is_empty():
		return
	if dia > int(b["ate"]):
		time.convivencia.erase("bootcamp")
	elif dia == int(b["ate"]):
		for jogador: Jogador in time.elenco:
			jogador.energia = 100.0
		avisos.append({"sinal": "bootcamp_encerrado", "args": [str(b["janela"])]})
