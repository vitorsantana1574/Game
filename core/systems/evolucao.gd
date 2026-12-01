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


## Um ano a mais (no primeiro dia de cada ano).
static func envelhecer(jogador: Jogador) -> void:
	jogador.idade += 1


## Agente livre (ou quem acabou de ficar sem contrato) se aposenta no fim da temporada?
static func vai_se_aposentar(jogador: Jogador, semente: int) -> bool:
	var regra: Dictionary = regras()["aposentadoria"]
	if jogador.nivel_geral() < float(regra["nivel_minimo_para_seguir"]) and jogador.idade >= 24:
		return true
	if jogador.idade < int(regra["idade_minima"]):
		return false
	var chance: float = minf(float(regra["chance_maxima"]), float(regra["chance_por_ano"]) * float(jogador.idade - int(regra["idade_minima"]) + 1))
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([semente, jogador.id, "aposentadoria"])
	return rng.randf() < chance
