class_name Transferencias
extends RefCounted
## Mercado entre times (GDD 8.11 e 8.13), igual para o jogador e para os rivais:
## - valor de mercado de um jogador e o preço que o time dele pede (os ricos resistem muito mais);
## - os rivais reforçam o elenco nas janelas, conforme a necessidade, o desempenho e o caixa (não é obrigatório);
## - propostas dos rivais pelos jogadores do seu elenco, e as suas compras de jogadores de rivais.
## Regras em data/config/liga.json ("mercado").


static func regras() -> Dictionary:
	return Dados.liga()["mercado"]


# --- Valor e preço ---------------------------------------------------------------------

## Valor de mercado (reais): um ano do salário pedido, ajustado por idade, potencial e tempo de contrato.
static func valor_mercado(jogador: Jogador, dia: int) -> int:
	var r: Dictionary = regras()
	var valor: float = float(jogador.salario_pedido) * 12.0
	valor *= SistemaEvolucao._curva_idade(jogador.idade, r["valor_idade"])
	valor *= 1.0 + maxf(0.0, float(jogador.potencial) - jogador.nivel_geral()) * float(r["valor_potencial_por_ponto"])
	if jogador.contrato != null:
		var meses: float = float(jogador.contrato.dias_restantes(dia)) / float(Dados.dias_por_mes())
		valor *= lerpf(float(r["valor_contrato_minimo"]), 1.0, clampf(meses / 12.0, 0.0, 1.0))
	return int(round(valor / 500.0) * 500.0)


## O que o time pede para vender: {"preco": int, "disposicao": "a_venda" | "negociavel" | "nao_vende", "multa": int}.
## "nao_vende": só sai pela multa rescisória. Nunca pede mais que a multa.
static func preco_pedido(carreira: Carreira, time: Organizacao, jogador: Jogador) -> Dictionary:
	var r: Dictionary = regras()
	var multa: int = jogador.contrato.multa_rescisoria if jogador.contrato else 0
	var valor: float = float(valor_mercado(jogador, carreira.dia))
	var resistencia: float = float(r["resistencia"].get(time.perfil, r["resistencia"]["estavel"]))
	var titular: bool = time.eh_titular(jogador.id)
	if titular:
		resistencia += float(r["extra_titular"])
	if _e_o_melhor(time, jogador):
		resistencia += float(r["extra_melhor_do_time"])
	if time.dinheiro < 0:
		resistencia -= float(r["desconto_caixa_negativo"])
	if not time.eh_jogador() and time.folha_mensal() > GestaoRivais.teto_folha(time, carreira.liga_do_time(time.id)):
		resistencia -= float(r["desconto_folha_acima_do_teto"])
	if jogador.contrato and jogador.contrato.dias_restantes(carreira.dia) <= 6 * Dados.dias_por_mes():
		resistencia -= float(r["desconto_fim_de_contrato"])
	var preco: int = int(round(valor * maxf(0.5, 1.0 + resistencia) / 500.0) * 500.0)
	var disposicao: String = "negociavel"
	if time.perfil == "rico" and titular:
		disposicao = "nao_vende"
		preco = multa
	elif not titular and resistencia < 0.3:
		disposicao = "a_venda"
	if multa > 0:
		preco = mini(preco, multa)
	return {"preco": preco, "disposicao": disposicao, "multa": multa}


static func _e_o_melhor(time: Organizacao, jogador: Jogador) -> bool:
	for outro: Jogador in time.elenco:
		if outro.nivel_geral() > jogador.nivel_geral():
			return false
	return true


## Salário mínimo para um jogador com contrato aceitar mudar de time: o que já ganha, mais um aumento.
static func salario_minimo_para_mudar(jogador: Jogador) -> int:
	if jogador.contrato == null:
		return 0
	return int(ceil(jogador.contrato.salario * (1.0 + float(regras()["aumento_minimo_para_mudar"])) / 100.0) * 100)


## Contrato que um time rival oferece: a multa do perfil dele e o salário que o jogador exige para essa
## proposta (multa alta encarece, reputação conta, quem já tem contrato quer aumento). Repete a conta porque a
## multa acompanha o salário.
static func contrato_para(jogador: Jogador, destino: Organizacao, meses: int, renovacao: bool = false, margem: float = 1.0) -> Dictionary:
	var multa_meses: int = int(GestaoRivais.perfil(destino)["multa_meses"]) if not destino.eh_jogador() \
		else int(Dados.contratos().get("multa_padrao_meses", 12))
	var minimo: int = 0 if renovacao else salario_minimo_para_mudar(jogador)
	var salario: int = maxi(jogador.salario_pedido, minimo)
	var proposta: Dictionary = {}
	for volta: int in range(3):
		proposta = Negociacao.normalizar({"salario": salario, "duracao_meses": meses, "multa_rescisoria": salario * multa_meses,
			"clausula_titular": true}, jogador)
		var exigencia: float = Negociacao.exigencia_mensal(jogador, proposta, destino.reputacao, renovacao, minimo) * margem
		salario = int(ceil(exigencia / 100.0) * 100)
	proposta["salario"] = salario
	proposta["multa_rescisoria"] = salario * multa_meses
	return proposta


## Salário que o jogador exige para assinar com `destino`.
static func salario_exigido(jogador: Jogador, destino: Organizacao) -> int:
	return int(contrato_para(jogador, destino, 24 if jogador.idade <= 24 else 12)["salario"])


# --- Execução --------------------------------------------------------------------------

## Leva o jogador para o novo time com o contrato da proposta. vendedor = null se for agente livre.
## Paga a taxa ao vendedor e registra a notícia. Não confere nada: quem chama já decidiu.
static func transferir(carreira: Carreira, jogador: Jogador, vendedor: Organizacao, comprador: Organizacao,
		taxa: int, proposta: Dictionary) -> void:
	if vendedor != null:
		vendedor.elenco.erase(jogador)
		var posicao: Variant = vendedor.titulares.find_key(jogador.id)
		if posicao != null:
			vendedor.titulares.erase(posicao)
		vendedor.dinheiro += taxa
	else:
		carreira.mercado.erase(jogador)
	carreira.negociacoes.erase(jogador.id)
	carreira.propostas = carreira.propostas.filter(func(p: Dictionary) -> bool: return p["jogador_id"] != jogador.id)
	comprador.dinheiro -= taxa + int(proposta.get("luvas", 0))
	jogador.contrato = Negociacao.criar_contrato(jogador, proposta, carreira.dia)
	jogador.lealdade = float(Dados.balanceamento()["geracao"]["lealdade_inicial"])
	comprador.elenco.append(jogador)
	carreira.registrar_noticia({"tipo": "transferencia" if vendedor != null else "contratacao", "jogador_id": jogador.id,
		"apelido": jogador.apelido, "de": vendedor.id if vendedor != null else "", "para": comprador.id, "valor": taxa})


# --- IA dos rivais ---------------------------------------------------------------------

## Chamado todo dia: nos dias de ação das janelas, cada rival talvez se mexa. Devolve as propostas criadas
## para o elenco do jogador (para a interface avisar).
static func processar_dia(carreira: Carreira) -> Array[Dictionary]:
	var novas: Array[Dictionary] = []
	if not Calendario.janela_aberta(carreira.dia):
		return novas
	var fase: Dictionary = Calendario.fase_do_dia(carreira.dia)
	var dia_na_janela: int = Calendario.dia_do_ano(carreira.dia) - int(fase["inicio"])
	if not regras()["dias_de_acao"].has(float(dia_na_janela)) and not regras()["dias_de_acao"].has(dia_na_janela):
		return novas
	var janela: String = "%d:%s" % [Calendario.ano(carreira.dia), fase["id"]]
	var ids: Array = carreira.rivais.keys()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, carreira.dia, "janela"])
	for i: int in range(ids.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var temp: Variant = ids[i]
		ids[i] = ids[j]
		ids[j] = temp
	var ultimo_dia: bool = dia_na_janela == int(regras()["dias_de_acao"][-1])
	# Reforços por vontade própria só depois da temporada; na pausa do meio do ano, só quem tem vaga.
	var so_vagas: bool = not regras()["janelas_ativas"].has(fase["id"])
	for id: Variant in ids:
		var time: Organizacao = carreira.rivais[id]
		if time.janela_atual != janela:
			time.janela_atual = janela
			time.contratacoes_janela = 0
		if ultimo_dia:
			_aliviar_folha(carreira, time)
		var proposta: Dictionary = _agir(carreira, time, rng, so_vagas)
		if not proposta.is_empty():
			novas.append(proposta)
	return novas


## Todo dia 1, fora das janelas: o rival com dinheiro e espaço na folha olha os agentes livres e contrata
## se aparecer alguém bem melhor que o titular (no máximo um por fase do calendário).
static func busca_mensal(carreira: Carreira, time: Organizacao) -> void:
	var r: Dictionary = regras()
	if Calendario.janela_aberta(carreira.dia):
		return
	var fase: String = "%d:%s" % [Calendario.ano(carreira.dia), Calendario.fase_do_dia(carreira.dia)["id"]]
	if time.janela_atual != fase:
		time.janela_atual = fase
		time.contratacoes_janela = 0
	if time.contratacoes_janela >= int(r["contratacoes_fora_da_janela"]):
		return
	var nivel: String = carreira.liga_do_time(time.id)
	if time.folha_mensal() >= GestaoRivais.teto_folha(time, nivel):
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, carreira.dia, time.id, "busca_mensal"])
	if rng.randf() >= float(r["chance_mensal"]) + float(r["chance_pressao"]) * pressao(time):
		return
	var carencia: Dictionary = posicao_carente(carreira, time)
	if carencia["posicao"] == "":
		return
	var candidatos: Array[Dictionary] = _candidatos(carreira, time, carencia["posicao"], float(carencia["atual"]),
		true, float(r["melhora_minima_mensal"]))
	for indice: int in range(mini(int(r["tentativas_por_vez"]), candidatos.size())):
		if _tentar(carreira, time, candidatos[indice], rng).get("feito", false):
			time.contratacoes_janela += 1
			_ajustar_elenco(carreira, time)
			GestaoRivais.escolher_titulares(time)
			return


## Folha bem acima do teto e caixa curto (por exemplo, depois de cair de liga): no fim da janela, se ninguém
## comprou, a diretoria rescinde com o titular mais caro e repõe com alguém mais barato.
static func _aliviar_folha(carreira: Carreira, time: Organizacao) -> void:
	var r: Dictionary = regras()
	if time.perfil == "rico":
		return
	var teto: int = GestaoRivais.teto_folha(time, carreira.liga_do_time(time.id))
	if time.folha_mensal() <= teto * float(r["folha_critica"]) or time.dinheiro > time.folha_mensal() * int(r["caixa_critico_meses"]):
		return
	var mais_caro: Jogador = null
	for jogador: Jogador in time.elenco:
		if jogador.contrato and (mais_caro == null or jogador.contrato.salario > mais_caro.contrato.salario):
			mais_caro = jogador
	if mais_caro == null:
		return
	GestaoRivais.liberar_jogador(carreira, time, mais_caro, "dispensado")
	GestaoRivais.cobrir_vagas(carreira, time)


## Pressão da diretoria: 0 (satisfeita) a 1 (cobrando reforços).
static func pressao(time: Organizacao) -> float:
	var ambicao: int = int(GestaoRivais.perfil(time)["ambicao"])
	var ultima: int = time.ultima_posicao
	var p: float = 0.0
	if ultima > ambicao:
		p += clampf(float(ultima - ambicao) / 4.0, 0.0, 1.0)
	if time.etapas_ruins > 0:
		p += 0.3
	return clampf(p, 0.0, 1.0)


static func orcamento(time: Organizacao) -> int:
	var livre: int = time.dinheiro - GestaoRivais.reserva_caixa(time)
	if livre <= 0:
		return 0
	return roundi(livre * float(GestaoRivais.perfil(time)["agressividade"]) * (1.0 + 0.5 * pressao(time)))


## Posição mais carente: vazia, ou com o titular mais abaixo do nível que a diretoria quer.
static func posicao_carente(carreira: Carreira, time: Organizacao) -> Dictionary:
	var alvo: float = _nivel_alvo(carreira, time)
	var pior: String = ""
	var pior_falta: float = -INF
	for posicao: String in Jogador.POSICOES:
		var atual: float = GestaoRivais.melhor_na_posicao(time, posicao)
		var falta: float = alvo - atual
		var titular: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
		if titular and titular.idade >= 30:
			falta += 3.0
		if titular and titular.contrato and titular.contrato.dias_restantes(carreira.dia) < 120 and not GestaoRivais.quer_manter(time, titular):
			falta += 5.0
		# Sem ninguém da posição (mesmo que alguém improvise nela), a vaga vem antes de tudo.
		if atual < 1.0 or _sem_jogador_da_posicao(time, posicao):
			falta += 30.0
		if falta > pior_falta:
			pior_falta = falta
			pior = posicao
	return {"posicao": pior, "falta": pior_falta, "atual": GestaoRivais.melhor_na_posicao(time, pior)}


## Nível que a diretoria quer nos titulares: a média da liga, mais para quem tem mais ambição.
static func _nivel_alvo(carreira: Carreira, time: Organizacao) -> float:
	var nivel: String = carreira.liga_do_time(time.id)
	var soma: float = 0.0
	var n: int = 0
	for id: String in (carreira.ligas[nivel] as Liga).times:
		var outro: Organizacao = carreira.organizacao_por_id(id)
		if outro:
			soma += outro.forca_titulares()
			n += 1
	var media: float = soma / maxf(1.0, float(n))
	var ambicao: int = int(GestaoRivais.perfil(time)["ambicao"])
	return media + float(4 - ambicao) * 1.5


static func _agir(carreira: Carreira, time: Organizacao, rng: RandomNumberGenerator, so_vagas: bool = false) -> Dictionary:
	var r: Dictionary = regras()
	if time.contratacoes_janela >= int(GestaoRivais.perfil(time)["contratacoes_por_janela"]):
		return {}
	var carencia: Dictionary = posicao_carente(carreira, time)
	if carencia["posicao"] == "":
		return {}
	if so_vagas and not _sem_jogador_da_posicao(time, carencia["posicao"]):
		return {}
	var chance: float = float(r["chance_base"]) + float(r["chance_pressao"]) * pressao(time)
	if carencia["atual"] < 1.0 or _sem_jogador_da_posicao(time, carencia["posicao"]):
		chance += float(r["chance_vaga"])
	if time.perfil == "rico":
		chance += float(r["chance_rico"])
	if rng.randf() >= chance:
		return {}
	var candidatos: Array[Dictionary] = _candidatos(carreira, time, carencia["posicao"], float(carencia["atual"]))
	for indice: int in range(mini(int(r["tentativas_por_vez"]), candidatos.size())):
		var alvo: Dictionary = candidatos[indice]
		var resultado: Dictionary = _tentar(carreira, time, alvo, rng)
		if resultado.get("feito", false):
			time.contratacoes_janela += 1
			_ajustar_elenco(carreira, time)
			GestaoRivais.escolher_titulares(time)
			return {}
		if resultado.has("proposta"):
			return resultado["proposta"]
	return {}


static func _sem_jogador_da_posicao(time: Organizacao, posicao: String) -> bool:
	return not time.elenco.any(func(j: Jogador) -> bool: return j.posicao_principal == posicao)


## Candidatos para a posição, do mais para o menos interessante: melhora sobre o titular (com bônus pelo
## potencial dos jovens, como o olheiro enxerga) dividida pelo custo (taxa e salário).
static func _candidatos(carreira: Carreira, time: Organizacao, posicao: String, atual: float,
		so_agentes_livres: bool = false, melhora_minima: float = -1.0) -> Array[Dictionary]:
	var r: Dictionary = regras()
	if melhora_minima < 0.0:
		melhora_minima = float(r["melhora_minima"])
	var tecnico: Tecnico = SistemaTecnicos.efetivo(time, carreira.dia)
	var olheiro: int = int(tecnico.atributos.get("olheiro", 0)) if tecnico else 0
	var nivel: String = carreira.liga_do_time(time.id)
	var teto: int = GestaoRivais.teto_folha(time, nivel)
	var caixa: int = orcamento(time)
	var lista: Array[Dictionary] = []
	# Quem chega para ser titular libera o salário de quem ele substitui (que será vendido ou dispensado).
	var substituido: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
	var folha_livre: int = time.folha_mensal() - (substituido.contrato.salario if substituido and substituido.contrato else 0)
	var fontes: Array = [[null, carreira.mercado]]
	if not so_agentes_livres:
		for outro: Organizacao in carreira.todas_organizacoes():
			if outro != time:
				fontes.append([outro, outro.elenco])
	for fonte: Array in fontes:
		var vendedor: Organizacao = fonte[0]
		for jogador: Jogador in fonte[1]:
			if jogador.posicao_principal != posicao or jogador.aposentadoria_anunciada:
				continue
			# Quem acabou de chegar a um time não é revendido logo em seguida (evita o vaivém entre ricos).
			if vendedor != null and jogador.contrato and carreira.dia - jogador.contrato.dia_inicio < int(r.get("dias_sem_revenda", 0)):
				continue
			var nota_nivel: float = jogador.nivel_geral(posicao) - atual
			if jogador.idade <= int(r["idade_jovem"]):
				var potencial: int = ConhecimentoOlheiro.potencial_estimado(olheiro, time.id, jogador)
				nota_nivel += float(r["peso_potencial_jovem"]) * maxf(0.0, float(potencial) - jogador.nivel_geral(posicao))
			if nota_nivel < melhora_minima and atual >= 1.0:
				continue
			var salario: int = salario_exigido(jogador, time)
			if folha_livre + salario > teto:
				continue
			var taxa: int = 0
			if vendedor != null:
				var preco: Dictionary = preco_pedido(carreira, vendedor, jogador)
				taxa = preco["preco"]
				if taxa <= 0 or taxa > caixa:
					continue
			var nota: float = nota_nivel * 10000.0 / (10000.0 + taxa * 0.5 + salario * 6.0)
			lista.append({"jogador": jogador, "vendedor": vendedor, "taxa": taxa, "salario": salario, "nota": nota})
	lista.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["nota"] > b["nota"])
	return lista


## Tenta fechar com um candidato. Com o time do jogador, vira uma proposta para ele responder.
static func _tentar(carreira: Carreira, time: Organizacao, alvo: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var jogador: Jogador = alvo["jogador"]
	var vendedor: Organizacao = alvo["vendedor"]
	var proposta_contrato: Dictionary = contrato_para(jogador, time, 24 if jogador.idade <= 24 else 12)
	var salario: int = int(proposta_contrato["salario"])
	if vendedor != null and vendedor.eh_jogador():
		return {"proposta": criar_proposta(carreira, time, jogador, alvo["taxa"], salario, rng)}
	var avaliacao: Dictionary = Negociacao.avaliar(jogador, proposta_contrato, time.reputacao, false, salario_minimo_para_mudar(jogador))
	if not avaliacao["aceita"]:
		return {}
	var posicao: String = jogador.posicao_principal
	var substituido: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
	transferir(carreira, jogador, vendedor, time, int(alvo["taxa"]), proposta_contrato)
	if vendedor != null:
		GestaoRivais.escolher_titulares(vendedor)
	GestaoRivais.escolher_titulares(time)
	var teto: int = GestaoRivais.teto_folha(time, carreira.liga_do_time(time.id))
	if substituido != null and not time.eh_titular(substituido.id) and time.folha_mensal() > teto:
		_vender_ou_dispensar(carreira, time, substituido, rng)
	return {"feito": true}


## O titular que perdeu a vaga, com a folha estourada: oferecido aos outros rivais (a quem ele melhora o
## time e cabe no caixa); se ninguém quiser, é dispensado.
static func _vender_ou_dispensar(carreira: Carreira, time: Organizacao, jogador: Jogador, rng: RandomNumberGenerator) -> void:
	var r: Dictionary = regras()
	var preco: int = int(round(valor_mercado(jogador, carreira.dia) * 0.8 / 500.0) * 500.0)
	var posicao: String = jogador.posicao_principal
	var compradores: Array = carreira.rivais.values().filter(func(o: Organizacao) -> bool: return o != time)
	compradores.sort_custom(func(a: Organizacao, b: Organizacao) -> bool:
		return GestaoRivais.melhor_na_posicao(a, posicao) < GestaoRivais.melhor_na_posicao(b, posicao))
	for comprador: Organizacao in compradores:
		if jogador.nivel_geral(posicao) < GestaoRivais.melhor_na_posicao(comprador, posicao) + float(r["melhora_minima"]):
			continue
		var salario: int = salario_exigido(jogador, comprador)
		var substituido: Jogador = comprador.jogador_por_id(str(comprador.titulares.get(posicao, "")))
		var folha_livre: int = comprador.folha_mensal() - (substituido.contrato.salario if substituido and substituido.contrato else 0)
		if folha_livre + salario > GestaoRivais.teto_folha(comprador, carreira.liga_do_time(comprador.id)) or preco > orcamento(comprador):
			continue
		var contrato: Dictionary = contrato_para(jogador, comprador, 12)
		if Negociacao.avaliar(jogador, contrato, comprador.reputacao, false, salario_minimo_para_mudar(jogador))["aceita"]:
			transferir(carreira, jogador, time, comprador, preco, contrato)
			_ajustar_elenco(carreira, comprador)
			GestaoRivais.escolher_titulares(comprador)
			return
	GestaoRivais.liberar_jogador(carreira, time, jogador, "dispensado")


## Elenco cheio depois de contratar: libera o reserva menos útil (mais fraco em relação ao salário).
static func _ajustar_elenco(carreira: Carreira, time: Organizacao) -> void:
	var maximo: int = 5 + int(Dados.liga()["forca"]["reservas"][time.perfil]) + int(regras()["elenco_maximo_extra"])
	while time.elenco.size() > maximo:
		GestaoRivais.escolher_titulares(time)
		var pior: Jogador = null
		for jogador: Jogador in time.elenco:
			if time.eh_titular(jogador.id):
				continue
			if pior == null or jogador.nivel_geral() < pior.nivel_geral():
				pior = jogador
		if pior == null:
			return
		GestaoRivais.liberar_jogador(carreira, time, pior, "dispensado")


# --- Propostas pelos jogadores do seu elenco ------------------------------------------

## Um rival quer um jogador seu. Se o caixa dele cobrir a multa e for um time rico, paga a multa (e você
## não pode recusar; só igualar o salário para tentar segurar o jogador).
static func criar_proposta(carreira: Carreira, time: Organizacao, jogador: Jogador, preco: int, salario: int,
		rng: RandomNumberGenerator) -> Dictionary:
	var r: Dictionary = regras()
	for existente: Dictionary in carreira.propostas:
		if existente["jogador_id"] == jogador.id:
			return {}
	if int(carreira.bloqueios_proposta.get(jogador.id, 0)) >= carreira.dia:
		return {}
	var multa: int = jogador.contrato.multa_rescisoria if jogador.contrato else 0
	var valor: int = int(round(valor_mercado(jogador, carreira.dia) * rng.randf_range(float(r["proposta_oferta_minima"]),
		float(r["proposta_oferta_maxima"])) / 500.0) * 500.0)
	valor = maxi(valor, mini(preco, orcamento(time)))
	# Time rico com caixa paga a multa quando ela não passa muito do valor de mercado.
	var pela_multa: bool = multa > 0 and time.perfil == "rico" and orcamento(time) >= multa \
		and multa <= valor * float(r["rico_paga_multa_ate_vezes_valor"])
	if pela_multa or (multa > 0 and valor >= multa):
		valor = multa
		pela_multa = true
	if valor > orcamento(time):
		return {}
	carreira.contador_propostas += 1
	var proposta: Dictionary = {"id": "p%05d" % carreira.contador_propostas, "time_id": time.id, "jogador_id": jogador.id,
		"valor": valor, "salario": maxi(salario, salario_minimo_para_mudar(jogador)), "pela_multa": pela_multa,
		"dia": carreira.dia, "expira_em": carreira.dia + int(r["proposta_validade_dias"])}
	carreira.propostas.append(proposta)
	carreira.bloqueios_proposta[jogador.id] = carreira.dia + int(r["bloqueio_depois_de_proposta_dias"])
	SistemaTreino.mudar_ego(carreira, jogador, float(r["proposta_ego"]))
	return proposta


## O jogador (atleta) aceita ir para o rival com o salário oferecido? Pesa a reputação do rival e a lealdade.
static func atleta_aceita(jogador: Jogador, time: Organizacao, salario: int) -> bool:
	var proposta: Dictionary = contrato_para(jogador, time, 12)
	var meses_de_multa: float = float(proposta["multa_rescisoria"]) / maxf(1.0, float(proposta["salario"]))
	proposta["salario"] = salario
	proposta["multa_rescisoria"] = roundi(salario * meses_de_multa)
	if not Negociacao.avaliar(jogador, proposta, time.reputacao, false, salario_minimo_para_mudar(jogador))["aceita"]:
		return false
	if jogador.contrato == null:
		return true
	# Lealdade alta exige um aumento maior para trocar de time (até +60% com lealdade 100); insatisfeito aceita mais fácil.
	var regra: Dictionary = SistemaTreino.regras()["lealdade"]
	var aumento: float = float(regra["aumento_exigido_maximo"]) * jogador.lealdade / 100.0
	if jogador.satisfacao < float(SistemaTreino.regras()["satisfacao"]["nao_renova"]):
		aumento -= float(regra["insatisfeito_desconto"])
	return salario >= int(jogador.contrato.salario * (1.0 + maxf(0.0, aumento)))


## Executa uma proposta aceita (por você ou pela multa).
static func concluir_proposta(carreira: Carreira, proposta: Dictionary) -> bool:
	var time: Organizacao = carreira.rivais.get(proposta["time_id"])
	var jogador: Jogador = carreira.organizacao.jogador_por_id(proposta["jogador_id"])
	if time == null or jogador == null:
		return false
	var contrato: Dictionary = contrato_para(jogador, time, 24 if jogador.idade <= 24 else 12)
	contrato["salario"] = maxi(int(contrato["salario"]), int(proposta["salario"]))
	contrato["multa_rescisoria"] = int(contrato["salario"]) * int(GestaoRivais.perfil(time)["multa_meses"])
	SistemaClube.registrar_saida(carreira, jogador, "vendido", time.id, int(proposta["valor"]))
	transferir(carreira, jogador, carreira.organizacao, time, int(proposta["valor"]), contrato)
	carreira.registrar_lancamento("Venda de %s para %s" % [jogador.apelido, time.nome], int(proposta["valor"]), "transferencia")
	time.contratacoes_janela += 1
	_ajustar_elenco(carreira, time)
	GestaoRivais.escolher_titulares(time)
	return true


# --- Fim de temporada ------------------------------------------------------------------

## Dia 1 do ano: quem termina a temporada com 32 anos ou mais pode anunciar que se aposenta no fim dela (100% aos
## 40). Joga a temporada inteira; ninguém sai no meio de um campeonato.
static func anunciar_aposentadorias(carreira: Carreira) -> Array[Dictionary]:
	var anuncios: Array[Dictionary] = []
	var semente: int = carreira.semente
	var fontes: Array = [[null, carreira.mercado]]
	for time: Organizacao in carreira.todas_organizacoes():
		fontes.append([time, time.elenco])
	for fonte: Array in fontes:
		var time: Organizacao = fonte[0]
		for jogador: Jogador in fonte[1]:
			if jogador.aposentadoria_anunciada:
				continue
			if SistemaEvolucao.anuncia_aposentadoria(jogador, carreira.dia, time == null, semente):
				jogador.aposentadoria_anunciada = true
				var idade_fim: int = SistemaEvolucao.idade_no_fim_da_temporada(jogador, carreira.dia)
				anuncios.append({"id": jogador.id, "apelido": jogador.apelido, "idade": idade_fim,
					"time": time.id if time else ""})
				carreira.registrar_noticia({"tipo": "aposentadoria_anunciada", "jogador_id": jogador.id,
					"apelido": jogador.apelido, "de": time.id if time else "", "para": "", "valor": idade_fim})
	return anuncios


## Fim de temporada (dia 331): saem os que anunciaram a aposentadoria (o contrato termina sem multa) e os agentes
## livres fracos demais para seguir. Também é o que enxuga o mercado.
static func aposentadorias(carreira: Carreira) -> Array[Dictionary]:
	var saidas: Array[Dictionary] = []
	for time: Organizacao in carreira.todas_organizacoes():
		for jogador: Jogador in time.elenco.duplicate():
			if jogador.aposentadoria_anunciada:
				time.elenco.erase(jogador)
				var posicao: Variant = time.titulares.find_key(jogador.id)
				if posicao != null:
					time.titulares.erase(posicao)
				jogador.contrato = null
				if time.eh_jogador():
					SistemaClube.registrar_saida(carreira, jogador, "aposentado")
				_registrar_saida(carreira, jogador, time.id, saidas)
	for jogador: Jogador in carreira.mercado.duplicate():
		if jogador.aposentadoria_anunciada or SistemaEvolucao.desiste_da_carreira(jogador):
			carreira.mercado.erase(jogador)
			_registrar_saida(carreira, jogador, "", saidas)
	return saidas


static func _registrar_saida(carreira: Carreira, jogador: Jogador, time_id: String, saidas: Array[Dictionary]) -> void:
	carreira.negociacoes.erase(jogador.id)
	carreira.propostas = carreira.propostas.filter(func(p: Dictionary) -> bool: return p["jogador_id"] != jogador.id)
	saidas.append({"id": jogador.id, "apelido": jogador.apelido, "idade": jogador.idade, "time": time_id})
	carreira.registrar_noticia({"tipo": "aposentadoria", "jogador_id": jogador.id, "apelido": jogador.apelido,
		"de": time_id, "para": "", "valor": 0})
