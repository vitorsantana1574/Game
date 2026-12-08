class_name GeradorRivais
extends RefCounted
## Cria os 15 times rivais da carreira (7 na regional, 8 na nacional) e as duas ligas da primeira etapa.
## Força, dinheiro e técnico seguem o perfil de cada time (data/config/liga.json) e a dificuldade escolhida.


static func regras() -> Dictionary:
	return Dados.liga()


## Qualidade média dos titulares de uma liga, a partir da dificuldade ("qualidade_rivais" da configuração).
static func qualidade_da_liga(carreira: Carreira, nivel: String) -> float:
	var forca: Dictionary = regras()["forca"]
	var media: float = float(carreira.config.get("qualidade_rivais", 50))
	return media - float(forca["regional_abaixo"]) if nivel == "regional" else media + float(forca["nacional_acima"])


## Cria rivais e ligas. O jogador começa na regional.
static func criar_mundo(carreira: Carreira) -> void:
	var r: Dictionary = regras()
	var gerador: GeradorJogadores = GeradorJogadores.new(hash([carreira.semente, "rivais"]), carreira.contador_jogadores, carreira.apelidos_em_uso())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "rivais", "sorteios"])
	carreira.rivais.clear()
	var ids_por_liga: Dictionary = {"regional": [], "nacional": []}
	for nivel: String in ["regional", "nacional"]:
		for modelo: Dictionary in r["times"][nivel]:
			var time: Organizacao = criar_time(carreira, modelo, nivel, gerador, rng)
			carreira.rivais[time.id] = time
			ids_por_liga[nivel].append(time.id)
	carreira.contador_jogadores = gerador.contador()
	var regionais: Array[String] = [Organizacao.ID_JOGADOR]
	for id: String in ids_por_liga["regional"]:
		regionais.append(id)
	var nacionais: Array[String] = []
	for id: String in ids_por_liga["nacional"]:
		nacionais.append(id)
	carreira.nivel_liga = "regional"
	var ano: int = Calendario.ano(carreira.dia)
	carreira.ligas = {
		"regional": SistemaLiga.criar_etapa("regional", regionais, ano, 1, carreira.semente),
		"nacional": SistemaLiga.criar_etapa("nacional", nacionais, ano, 1, carreira.semente),
	}


static func criar_time(carreira: Carreira, modelo: Dictionary, nivel: String, gerador: GeradorJogadores,
		rng: RandomNumberGenerator) -> Organizacao:
	var r: Dictionary = regras()
	var perfil: Dictionary = r["perfis"][modelo["perfil"]]
	var forca: Dictionary = r["forca"]
	var time: Organizacao = Organizacao.new()
	time.id = str(modelo["id"])
	time.nome = str(modelo["nome"])
	time.sigla = str(modelo["sigla"])
	time.cor = str(modelo["cor"])
	time.perfil = str(modelo["perfil"])
	# Salário cresce com o nível (expoente do salário): na dificuldade alta, os rivais precisam de mais receita
	# para manter os elencos fortes; na baixa, menos.
	var media: float = float(carreira.config.get("qualidade_rivais", 50))
	time.fator_receita = pow(media / 50.0, float(Dados.balanceamento()["salario"]["expoente"]))
	time.reputacao = float(perfil["reputacao_inicial"]) + (float(r["perfis"]["reputacao_nacional_acima"]) if nivel == "nacional" else 0.0)
	var qualidade: float = qualidade_da_liga(carreira, nivel) + float(forca["ajuste_perfil"][time.perfil])
	qualidade += rng.randf_range(-float(forca["variacao_time"]), float(forca["variacao_time"]))
	for posicao: String in Jogador.POSICOES:
		var q: float = qualidade + rng.randf_range(-float(forca["variacao_jogador"]), float(forca["variacao_jogador"]))
		var jogador: Jogador = gerador.gerar({"posicao": posicao, "qualidade": q})
		_contratar_inicial(carreira, time, jogador, rng)
		time.titulares[posicao] = jogador.id
	time.tecnico = criar_tecnico(carreira, time, rng)
	var receita: int = GestaoRivais.receita_mensal(time, nivel)
	var teto: int = roundi(receita * float(perfil["folha_maxima"]))
	# Titulares assinaram quando valiam menos: se a folha passar do teto, os contratos atuais são mais baratos.
	if time.folha_mensal() > teto:
		var dos_jogadores: int = time.folha_mensal() - time.tecnico.contrato.salario
		var fator: float = float(teto - time.tecnico.contrato.salario) / float(maxi(1, dos_jogadores))
		for jogador: Jogador in time.elenco:
			jogador.contrato.salario = int(floor(jogador.contrato.salario * fator / 100.0) * 100)
			jogador.contrato.multa_rescisoria = jogador.contrato.salario * int(perfil["multa_meses"])
	# Reservas só enquanto couberem no teto de folha do perfil.
	for indice: int in range(int(forca["reservas"][time.perfil])):
		var posicao: String = Jogador.POSICOES[rng.randi() % Jogador.POSICOES.size()]
		var reserva: Jogador = gerador.gerar({"posicao": posicao, "qualidade": qualidade - float(forca["reserva_abaixo"])})
		if time.folha_mensal() + reserva.salario_pedido > teto:
			break
		_contratar_inicial(carreira, time, reserva, rng)
	time.dinheiro = receita * int(perfil["caixa_inicial_meses"])
	return time


## Contrato dos jogadores que já estão no time quando a carreira começa: terminam em janelas de transferência
## diferentes, para os elencos não mudarem todos de uma vez.
static func _contratar_inicial(carreira: Carreira, time: Organizacao, jogador: Jogador, rng: RandomNumberGenerator) -> void:
	var perfil: Dictionary = regras()["perfis"][time.perfil]
	var contrato: Contrato = Contrato.new()
	contrato.salario = int(round(jogador.salario_pedido * (1.1 if time.perfil == "rico" else 1.0) / 100.0) * 100)
	contrato.multa_rescisoria = contrato.salario * int(perfil["multa_meses"])
	var fins: Array[int] = [184, 360, 360, 544, 720, 720, 1080]
	contrato.dia_fim = carreira.dia - 1 + fins[rng.randi() % fins.size()]
	contrato.duracao_meses = 12
	contrato.dia_inicio = maxi(1, contrato.dia_fim - 12 * Dados.dias_por_mes() + 1)
	jogador.contrato = contrato
	jogador.lealdade = rng.randf_range(20.0, 55.0)
	time.elenco.append(jogador)


static func criar_tecnico(carreira: Carreira, time: Organizacao, rng: RandomNumberGenerator) -> Tecnico:
	var regra: Dictionary = regras()["tecnicos_rivais"]
	var nomes: Dictionary = Dados.nomes_jogadores()
	carreira.contador_tecnicos += 1
	var tecnico: Tecnico = Tecnico.new()
	tecnico.id = "t%05d" % carreira.contador_tecnicos
	tecnico.aparencia = Aparencia.gerar(tecnico.id, "tecnico")
	tecnico.nome = "%s %s" % [nomes["primeiros_nomes"][rng.randi() % nomes["primeiros_nomes"].size()],
		nomes["sobrenomes"][rng.randi() % nomes["sobrenomes"].size()]]
	tecnico.idade = rng.randi_range(30, 58)
	var media: float = float(regra["qualidade"][time.perfil]) + (time.reputacao - 25.0) * 0.2
	for atributo: String in Tecnico.ATRIBUTOS:
		tecnico.atributos[atributo] = clampi(roundi(rng.randfn(media, float(regra["desvio"]))), 15, 95)
	tecnico.salario_pedido = SistemaTecnicos.calcular_salario(tecnico)
	var contrato: Contrato = Contrato.new()
	contrato.salario = tecnico.salario_pedido
	contrato.duracao_meses = 24
	contrato.dia_inicio = carreira.dia
	contrato.dia_fim = carreira.dia + 24 * Dados.dias_por_mes() - 1
	tecnico.contrato = contrato
	return tecnico
