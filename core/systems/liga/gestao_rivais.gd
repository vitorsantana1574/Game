class_name GestaoRivais
extends RefCounted
## A diretoria e o técnico de cada time rival: receitas e salários do mês, escalação, renovação de contratos,
## treino (evolução no plano do técnico) e troca de técnico depois de etapas ruins.
## Valores em data/config/liga.json ("perfis", "tecnicos_rivais").


static func perfil(time: Organizacao) -> Dictionary:
	return Dados.liga()["perfis"][time.perfil]


static func patrocinio(time: Organizacao, nivel: String) -> int:
	return int(perfil(time)["patrocinio"].get(nivel, 0))


## Verba da liga (mesma regra do jogador) + patrocínio do perfil, vezes o fator da dificuldade.
static func receita_mensal(time: Organizacao, nivel: String) -> int:
	return roundi((Financas.verba_mensal(nivel, time.ultima_posicao) + patrocinio(time, nivel)) * time.fator_receita)


## Quanto a diretoria aceita gastar por mês com salários: parte da receita, mais o caixa guardado acima da
## reserva, diluído em alguns meses (time com dinheiro sobrando paga mais).
static func teto_folha(time: Organizacao, nivel: String) -> int:
	var base: float = receita_mensal(time, nivel) * float(perfil(time)["folha_maxima"])
	var sobra: int = maxi(0, time.dinheiro - reserva_caixa(time))
	return roundi(base + float(sobra) / float(Dados.liga()["perfis"]["meses_para_gastar_sobra"]))


## Caixa que a diretoria não mexe (meses de folha).
static func reserva_caixa(time: Organizacao) -> int:
	return time.folha_mensal() * int(perfil(time)["reserva_meses"])


## Primeiro dia do mês: receitas, salários e, se faltar, o dono cobre (só nos times ricos).
## Devolve as notícias/avisos do mês para o registro.
static func processar_mes(carreira: Carreira, time: Organizacao) -> void:
	var nivel: String = carreira.liga_do_time(time.id)
	time.dinheiro += receita_mensal(time, nivel)
	time.dinheiro -= time.folha_mensal()
	if time.dinheiro < 0 and bool(perfil(time)["aporte_do_dono"]):
		time.dinheiro = reserva_caixa(time)
	for jogador: Jogador in time.elenco:
		SistemaEvolucao.evoluir_mes(jogador, time.tecnico)
		jogador.salario_pedido = GeradorJogadores.calcular_salario_pedido(jogador)
	_renovar_contratos(carreira, time, nivel)
	_cortar_se_endividado(carreira, time)
	_cortar_se_acima_do_teto(carreira, time, nivel)
	escolher_titulares(time)


## Escalação: o melhor de cada posição, pesando a energia do dia (um titular esgotado dá lugar ao reserva).
static func escolher_titulares(time: Organizacao) -> void:
	time.titulares.clear()
	var usados: Array[String] = []
	# Posições com menos opções primeiro, para ninguém ficar sem jogador.
	var ordem: Array[String] = Jogador.POSICOES.duplicate()
	ordem.sort_custom(func(a: String, b: String) -> bool: return _opcoes(time, a) < _opcoes(time, b))
	for posicao: String in ordem:
		var melhor: Jogador = null
		var melhor_nota: float = -1.0
		for jogador: Jogador in time.elenco:
			if usados.has(jogador.id):
				continue
			var nota: float = jogador.nivel_geral(posicao) * SistemaEnergia.fator_rendimento(jogador.energia)
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = jogador
		if melhor != null:
			time.titulares[posicao] = melhor.id
			usados.append(melhor.id)


static func _opcoes(time: Organizacao, posicao: String) -> int:
	var n: int = 0
	for jogador: Jogador in time.elenco:
		if jogador.posicao_principal == posicao:
			n += 1
	return n


## Melhor nível disponível no elenco para uma posição (sem contar `exceto`).
static func melhor_na_posicao(time: Organizacao, posicao: String, exceto: String = "") -> float:
	var melhor: float = 0.0
	for jogador: Jogador in time.elenco:
		if jogador.id != exceto:
			melhor = maxf(melhor, jogador.nivel_geral(posicao))
	return melhor


## O time quer manter o jogador? Titular, ou reserva perto do titular, e ainda sem cair pela idade.
static func quer_manter(time: Organizacao, jogador: Jogador) -> bool:
	if jogador.idade >= 32:
		return false
	var posicao: String = jogador.posicao_principal
	var titular_atual: float = melhor_na_posicao(time, posicao, jogador.id)
	return time.eh_titular(jogador.id) or jogador.nivel_geral(posicao) >= titular_atual - 3.0


## Renovações: a 90 dias do fim, a diretoria oferece o salário pedido (os ricos, um pouco mais) a quem quer manter.
static func _renovar_contratos(carreira: Carreira, time: Organizacao, nivel: String) -> void:
	var dias_regra: int = int(Dados.contratos()["renovacao"]["dias_restantes_para_renovar"])
	for jogador: Jogador in time.elenco:
		if jogador.contrato == null or jogador.contrato.dias_restantes(carreira.dia) > dias_regra:
			continue
		if not quer_manter(time, jogador):
			continue
		var salario: int = maxi(jogador.salario_pedido, jogador.contrato.salario)
		salario = int(ceil(salario * (1.08 if time.perfil == "rico" else 1.03) / 100.0) * 100)
		var folha_nova: int = time.folha_mensal() - jogador.contrato.salario + salario
		var limite: float = teto_folha(time, nivel) * (1.15 if time.eh_titular(jogador.id) else 1.0)
		if folha_nova > limite:
			continue
		var meses: int = 24 if jogador.idade <= 25 else 12
		var proposta: Dictionary = {"salario": salario, "duracao_meses": meses,
			"multa_rescisoria": salario * int(perfil(time)["multa_meses"]), "clausula_titular": time.eh_titular(jogador.id)}
		var avaliacao: Dictionary = Negociacao.avaliar(jogador, proposta, time.reputacao, true)
		if avaliacao["aceita"]:
			var inicio: int = jogador.contrato.dia_fim + 1
			jogador.contrato = Negociacao.criar_contrato(jogador, proposta, inicio)
			jogador.lealdade = minf(100.0, jogador.lealdade + 5.0)


## Sem dono para cobrir, um time com caixa negativo dispensa o reserva mais caro.
static func _cortar_se_endividado(carreira: Carreira, time: Organizacao) -> void:
	if time.dinheiro >= 0 or time.elenco.size() <= 5:
		return
	var mais_caro: Jogador = null
	for jogador: Jogador in time.elenco:
		if not time.eh_titular(jogador.id) and jogador.contrato and (mais_caro == null or jogador.contrato.salario > mais_caro.contrato.salario):
			mais_caro = jogador
	if mais_caro != null:
		liberar_jogador(carreira, time, mais_caro, "dispensado")


## Folha muito acima do teto (por exemplo, depois de cair de liga): dispensa o reserva mais caro.
## Os titulares caros ficam mais baratos para vender (Transferencias.preco_pedido) até a folha voltar ao normal.
static func _cortar_se_acima_do_teto(carreira: Carreira, time: Organizacao, nivel: String) -> void:
	if time.perfil == "rico" or time.folha_mensal() <= teto_folha(time, nivel) * 1.15 or time.elenco.size() <= 5:
		return
	var mais_caro: Jogador = null
	for jogador: Jogador in time.elenco:
		if not time.eh_titular(jogador.id) and jogador.contrato and (mais_caro == null or jogador.contrato.salario > mais_caro.contrato.salario):
			mais_caro = jogador
	if mais_caro != null:
		liberar_jogador(carreira, time, mais_caro, "dispensado")


## Menos de 5 jogadores (ou posição sem ninguém da posição): contrata na hora o agente livre mais em conta
## que aceitar, mesmo fora da janela (como o jogador pode fazer). Se ninguém aceitar, sobe um jovem da base.
static func cobrir_vagas(carreira: Carreira, time: Organizacao) -> void:
	for posicao: String in Jogador.POSICOES:
		if time.elenco.size() >= 5 and time.elenco.any(func(j: Jogador) -> bool: return j.posicao_principal == posicao):
			continue
		if time.elenco.size() >= Organizacao.MAXIMO_ELENCO:
			return
		var opcoes: Array[Jogador] = carreira.mercado.filter(func(j: Jogador) -> bool: return j.posicao_principal == posicao)
		opcoes.sort_custom(func(a: Jogador, b: Jogador) -> bool:
			return a.nivel_geral() / maxf(1.0, a.salario_pedido) > b.nivel_geral() / maxf(1.0, b.salario_pedido))
		var contratado: bool = false
		for jogador: Jogador in opcoes.slice(0, 6):
			var salario: int = int(ceil(jogador.salario_pedido * 1.05 / 100.0) * 100)
			var proposta: Dictionary = {"salario": salario, "duracao_meses": 12, "clausula_titular": true,
				"multa_rescisoria": salario * int(perfil(time)["multa_meses"])}
			if Negociacao.avaliar(jogador, proposta, time.reputacao)["aceita"]:
				Transferencias.transferir(carreira, jogador, null, time, 0, proposta)
				contratado = true
				break
		if not contratado:
			_subir_da_base(carreira, time, posicao)
	escolher_titulares(time)


## Jovem da categoria de base: fraco hoje, salário mínimo, potencial a descobrir.
static func _subir_da_base(carreira: Carreira, time: Organizacao, posicao: String) -> void:
	var nivel: String = carreira.liga_do_time(time.id)
	var qualidade: float = GeradorRivais.qualidade_da_liga(carreira, nivel) - 10.0
	var gerador: GeradorJogadores = GeradorJogadores.new(hash([carreira.semente, carreira.dia, time.id, posicao, "base"]), carreira.contador_jogadores)
	var jovem: Jogador = gerador.gerar({"posicao": posicao, "qualidade": qualidade, "idade": 17})
	carreira.contador_jogadores = gerador.contador()
	var proposta: Dictionary = {"salario": jovem.salario_pedido, "duracao_meses": 24, "multa_rescisoria": jovem.salario_pedido * 24}
	jovem.contrato = Negociacao.criar_contrato(jovem, proposta, carreira.dia)
	time.elenco.append(jovem)
	carreira.registrar_noticia({"tipo": "base", "jogador_id": jovem.id, "apelido": jovem.apelido, "de": "", "para": time.id, "valor": 0})


## Tira o jogador do time e manda para o mercado de agentes livres.
static func liberar_jogador(carreira: Carreira, time: Organizacao, jogador: Jogador, motivo: String) -> void:
	time.elenco.erase(jogador)
	var posicao: Variant = time.titulares.find_key(jogador.id)
	if posicao != null:
		time.titulares.erase(posicao)
	jogador.contrato = null
	jogador.lealdade = float(Dados.balanceamento()["geracao"]["lealdade_inicial"])
	if not carreira.mercado.has(jogador):
		carreira.mercado.append(jogador)
	carreira.registrar_noticia({"tipo": motivo, "jogador_id": jogador.id, "apelido": jogador.apelido,
		"de": time.id, "para": "", "valor": 0})


## Contratos que terminam: a saída só acontece fora das competições (quem vence no meio de uma etapa
## joga até o fim dela). Vale também para o técnico rival, que é renovado se a diretoria estiver satisfeita.
static func processar_contratos(carreira: Carreira, time: Organizacao) -> void:
	if Calendario.em_competicao(carreira.dia):
		return
	for jogador: Jogador in time.elenco.duplicate():
		if jogador.contrato and carreira.dia > jogador.contrato.dia_fim:
			liberar_jogador(carreira, time, jogador, "contrato_encerrado")
	var tecnico: Tecnico = time.tecnico
	if tecnico and tecnico.contrato and carreira.dia > tecnico.contrato.dia_fim:
		if time.etapas_ruins == 0:
			tecnico.contrato.dia_inicio = carreira.dia
			tecnico.contrato.dia_fim = carreira.dia + 24 * Dados.dias_por_mes() - 1
		else:
			trocar_tecnico(carreira, time)


## Fim de etapa: a diretoria compara a colocação com o que esperava. Etapas ruins seguidas derrubam o técnico.
static func avaliar_etapa(carreira: Carreira, time: Organizacao, colocacao: int) -> void:
	if colocacao > int(perfil(time)["ambicao"]) + 1:
		time.etapas_ruins += 1
	else:
		time.etapas_ruins = 0
	if time.etapas_ruins >= int(Dados.liga()["tecnicos_rivais"]["etapas_ruins_para_demitir"]):
		trocar_tecnico(carreira, time)


static func trocar_tecnico(carreira: Carreira, time: Organizacao) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, carreira.dia, time.id, "tecnico"])
	var antigo: String = time.tecnico.nome if time.tecnico else ""
	time.tecnico = GeradorRivais.criar_tecnico(carreira, time, rng)
	time.etapas_ruins = 0
	carreira.registrar_noticia({"tipo": "tecnico_trocado", "jogador_id": time.tecnico.id, "apelido": time.tecnico.nome,
		"de": antigo, "para": time.id, "valor": 0})
