class_name SistemaEvolucao
extends RefCounted
## Evolução dos jogadores com o tempo (GDD 6.6 e 8.14). Vale igual para todo mundo: elenco do jogador,
## rivais e agentes livres. Regras em data/config/balanceamento.json ("evolucao").
##
## Enquanto a agenda de treino não existe, cada time treina no plano padrão do técnico: o foco do mês é o
## atributo que mais pesa na posição e que mais falta ao jogador. Quando a agenda chegar, o jogador escolhe
## o próprio treino e os rivais continuam neste plano automático.


static func regras() -> Dictionary:
	return Dados.balanceamento()["evolucao"]


## Atributo que o técnico escolhe treinar no mês: o de maior "peso na posição × quanto falta".
static func foco_de_treino(jogador: Jogador) -> String:
	var pesos: Dictionary = Dados.balanceamento()["pesos_por_posicao"][jogador.posicao_principal]
	var melhor: String = "micro"
	var melhor_nota: float = -1.0
	for atributo: String in Jogador.ATRIBUTOS:
		var nota: float = float(pesos[atributo]) * (100.0 - float(jogador.atributos.get(atributo, 50)))
		if nota > melhor_nota:
			melhor_nota = nota
			melhor = atributo
	return melhor


## Um mês de treino e de idade. tecnico = técnico do time (null se não tiver);
## sem_time = agente livre (treina sozinho, sem foco).
static func evoluir_mes(jogador: Jogador, tecnico: Tecnico, sem_time: bool = false) -> void:
	var r: Dictionary = regras()
	var margem: float = float(jogador.potencial) - jogador.nivel_geral()
	var f_margem: float = clampf(margem / float(r["margem_cheia"]), 0.0, float(r["margem_maxima"]))
	var f_idade: float = _curva_idade(jogador.idade, r["idade"])
	var f_tecnico: float
	if sem_time:
		f_tecnico = float(r["sem_time"])
	elif tecnico == null:
		f_tecnico = float(r["sem_tecnico"])
	else:
		var qualidade: float = (float(tecnico.atributos.get("macro", 50)) + float(tecnico.atributos.get("conhecimento", 50))) / 200.0
		f_tecnico = lerpf(float(r["tecnico_minimo"]), float(r["tecnico_maximo"]), qualidade)
	var foco: String = "" if sem_time else foco_de_treino(jogador)
	for atributo: String in Jogador.ATRIBUTOS:
		var valor: float = float(jogador.atributos.get(atributo, 50))
		var f_valor: float = clampf((100.0 - valor) / float(r["valor_referencia"]), float(r["valor_minimo"]), float(r["valor_maximo"]))
		var ganho: float = float(r["base_mensal"]) * f_idade * f_margem * f_valor * f_tecnico
		ganho *= float(r["lentos"].get(atributo, 1.0))
		if atributo == foco:
			ganho *= float(r["foco"])
		var queda: Dictionary = r["queda"].get(atributo, {})
		if not queda.is_empty() and jogador.idade >= int(queda["a_partir_de"]):
			ganho -= float(queda["por_ano_de_idade"]) * float(jogador.idade - int(queda["a_partir_de"]) + 1)
		_somar(jogador, atributo, ganho)


## Acumula a fração do mês; o atributo (inteiro) só muda quando a soma passa de um ponto inteiro.
static func _somar(jogador: Jogador, atributo: String, variacao: float) -> void:
	var total: float = float(jogador.progresso.get(atributo, 0.0)) + variacao
	var inteiro: int = int(total) if total >= 0.0 else -int(ceil(-total))
	if inteiro != 0:
		total -= inteiro
		jogador.atributos[atributo] = clampi(int(jogador.atributos.get(atributo, 50)) + inteiro, 1, 100)
	jogador.progresso[atributo] = snappedf(total, 0.0001)


static func _curva_idade(idade: int, pontos: Array) -> float:
	if idade <= int(pontos[0][0]):
		return float(pontos[0][1])
	for i: int in range(1, pontos.size()):
		var x0: float = float(pontos[i - 1][0])
		var x1: float = float(pontos[i][0])
		if float(idade) <= x1:
			return lerpf(float(pontos[i - 1][1]), float(pontos[i][1]), (float(idade) - x0) / (x1 - x0))
	return float(pontos[-1][1])


## Um ano a mais (no aniversário).
static func envelhecer(jogador: Jogador) -> void:
	jogador.idade += 1


# --- Idade, contrato e aposentadoria (aprovado em 02/12) ---------------------------------------
# A idade muda no aniversário, que cai em qualquer dia do ano. Para nada mudar no meio de um campeonato, todas
# as decisões usam a idade que o jogador terá no fim da temporada: quem completa 40 em junho joga a temporada
# inteira e só sai no fim de temporada (dia 331), como quem completa 40 em janeiro.

## Idade que o jogador terá no último dia da temporada de `dia` (todo aniversário cai entre os dias 1 e 360).
static func idade_no_fim_da_temporada(jogador: Jogador, dia: int) -> int:
	return jogador.idade + (1 if Calendario.dia_do_ano(dia) < jogador.aniversario else 0)


## Último dia em que um contrato assinado em `dia` pode valer: o fim da temporada dos 40 anos, ou o fim desta
## temporada se o jogador já anunciou a aposentadoria.
static func ultimo_dia_de_contrato(jogador: Jogador, dia: int) -> int:
	var regra: Dictionary = regras()["aposentadoria"]
	var ano: int = Calendario.ano(dia)
	if jogador.aposentadoria_anunciada:
		return ano * 360
	var anos_ate_teto: int = maxi(0, int(regra["idade_teto"]) - idade_no_fim_da_temporada(jogador, dia))
	return (ano + anos_ate_teto) * 360


## Duração máxima (meses) de um contrato que começa em `dia`: encurta com a idade e nunca passa do limite acima.
static func duracao_maxima_meses(jogador: Jogador, dia: int) -> int:
	var idade_fim: int = idade_no_fim_da_temporada(jogador, dia)
	var meses: int = 36
	for faixa: Array in regras()["aposentadoria"]["contrato_meses_maximo_por_idade"]:
		if idade_fim <= int(faixa[0]):
			meses = int(faixa[1])
			break
	var ate_limite: int = (ultimo_dia_de_contrato(jogador, dia) - dia + 1) / Dados.dias_por_mes()
	return mini(meses, ate_limite)


## Durações de contrato que o jogador aceita assinar hoje (subconjunto de duracoes_meses).
static func duracoes_permitidas(jogador: Jogador, dia: int) -> Array[int]:
	var maximo: int = duracao_maxima_meses(jogador, dia)
	var lista: Array[int] = []
	for meses: Variant in Dados.contratos()["duracoes_meses"]:
		if int(meses) <= maximo:
			lista.append(int(meses))
	return lista


## Corta um contrato que passaria do limite de idade (contratos de rivais e renovações automáticas).
static func limitar_contrato(jogador: Jogador, contrato: Contrato) -> void:
	var limite: int = ultimo_dia_de_contrato(jogador, contrato.dia_inicio)
	if contrato.dia_fim > limite:
		contrato.dia_fim = maxi(contrato.dia_inicio, limite)
		contrato.duracao_meses = maxi(1, int(ceil(float(contrato.dia_fim - contrato.dia_inicio + 1) / float(Dados.dias_por_mes()))))


## Chance de anunciar a aposentadoria no dia 1 do ano. Agentes livres desistem mais (fator_agente_livre).
static func chance_de_anunciar(jogador: Jogador, dia: int, agente_livre: bool) -> float:
	var regra: Dictionary = regras()["aposentadoria"]
	var idade_fim: int = idade_no_fim_da_temporada(jogador, dia)
	if idade_fim < int(regra["idade_anuncio"]):
		return 0.0
	if idade_fim >= int(regra["idade_teto"]):
		return 1.0
	var chance: float = _curva_idade(idade_fim, regra["chance_por_idade"])
	if agente_livre:
		chance *= float(regra["fator_agente_livre"])
	return minf(1.0, chance)


## Sorteio do anúncio (determinístico por semente, jogador e ano).
static func anuncia_aposentadoria(jogador: Jogador, dia: int, agente_livre: bool, semente: int) -> bool:
	var chance: float = chance_de_anunciar(jogador, dia, agente_livre)
	if chance <= 0.0:
		return false
	if chance >= 1.0:
		return true
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([semente, jogador.id, Calendario.ano(dia), "aposentadoria"])
	return rng.randf() < chance


## Agente livre fraco demais desiste da carreira no fim da temporada (não precisa de anúncio: não está em time).
static func desiste_da_carreira(jogador: Jogador) -> bool:
	return jogador.nivel_geral() < float(regras()["aposentadoria"]["nivel_minimo_para_seguir"]) and jogador.idade >= 24
