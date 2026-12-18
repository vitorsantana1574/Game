class_name SistemaMundial
extends RefCounted
## Mundial (GDD 8.10; decisões do dono em 10/12). Regras em data/config/mundial.json.
##
## Quem vai: o campeão da Nacional na etapa 2 (direto à fase suíça) e 19 times de 5 regiões fictícias.
## Formato: play-in em dois grupos de 4, dupla eliminação em MD3 (4 vagas) → fase suíça com 16 times
## (3 vitórias classificam, 3 derrotas eliminam; MD1, MD3 quando a série classifica ou elimina) → mata-mata
## com 8 em MD5 (quartas, semifinal, final).
##
## Os times estrangeiros ficam em carreira.estrangeiros (fora das ligas e do mercado) e são permanentes:
## a cada ano envelhecem, treinam e trocam quem se aposenta por jovens da região. O torneio do ano é uma
## Liga com nivel "mundial" em carreira.mundial: cada confronto é uma série (o MD1 é uma série de 1 vitória),
## então o draft, o fearless, o jogo automático e a escalação funcionam como nos playoffs da liga.

const NIVEL: String = "mundial"
## Colocação pela fase em que o time parou, da melhor para a pior.
const FASES_FINAIS: Array[String] = ["campeao", "vice", "semifinal", "quartas", "suica", "play_in"]


static func regras() -> Dictionary:
	return Dados.mundial()


static func em_andamento(carreira: Carreira) -> bool:
	return carreira.mundial != null and carreira.mundial.fase != "encerrada"


# --- Regiões e times estrangeiros ---------------------------------------------------------------

## Região de um time: a de um estrangeiro, ou a sua (o jogador e os rivais das ligas).
static func regiao_do_time(carreira: Carreira, id: String) -> String:
	return str((carreira.mundo.get("regiao_do_time", {}) as Dictionary).get(id, regras()["sua_regiao"]["id"]))


static func regiao(id: String) -> Dictionary:
	if id == str(regras()["sua_regiao"]["id"]):
		var sua: Dictionary = regras()["sua_regiao"].duplicate()
		sua["nivel"] = "sua"
		return sua
	return Dados.por_id(regras()["regioes"], id)


## Cria os times estrangeiros (uma vez por carreira; saves antigos ganham na primeira vez que precisarem).
static func garantir_mundo(carreira: Carreira) -> void:
	if not carreira.estrangeiros.is_empty():
		return
	var r: Dictionary = regras()
	var gerador: GeradorJogadores = GeradorJogadores.new(hash([carreira.semente, "mundial"]), carreira.contador_jogadores,
		carreira.apelidos_em_uso())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "mundial", "times"])
	var regiao_do: Dictionary = {}
	for reg: Dictionary in r["regioes"]:
		var modelos: Array = reg["times"]
		for indice: int in range(modelos.size()):
			var time: Organizacao = _criar_time(carreira, reg, modelos[indice], indice, modelos.size(), gerador, rng)
			carreira.estrangeiros[time.id] = time
			regiao_do[time.id] = reg["id"]
	carreira.contador_jogadores = gerador.contador()
	carreira.mundo["regiao_do_time"] = regiao_do
	carreira.mundo["ano_renovado"] = Calendario.ano(carreira.dia)


## Qualidade-alvo de um time: nível da região (ajustado à dificuldade) com uma escada do 1º ao último da lista.
static func _qualidade_alvo(carreira: Carreira, reg: Dictionary, indice: int, total: int) -> float:
	var f: Dictionary = regras()["forca"]
	var ajuste: float = float(carreira.config.get("qualidade_rivais", 50)) - 50.0
	var escada: float = float(f["escada"]) * (0.5 - float(indice) / float(maxi(1, total - 1)))
	return float(f[reg["nivel"]]) + ajuste + escada


static func _favoritos(reg: Dictionary) -> Dictionary:
	var fav: Dictionary = (reg.get("favoritos", {}) as Dictionary).duplicate()
	fav["fator"] = float(regras()["forca"]["favoritos_fator"])
	return fav


static func _criar_time(carreira: Carreira, reg: Dictionary, modelo: Dictionary, indice: int, total: int,
		gerador: GeradorJogadores, rng: RandomNumberGenerator) -> Organizacao:
	var f: Dictionary = regras()["forca"]
	var time: Organizacao = Organizacao.new()
	time.id = str(modelo["id"])
	time.nome = str(modelo["nome"])
	time.sigla = str(modelo["sigla"])
	time.cor = str(modelo["cor"])
	time.perfil = "estavel"
	time.reputacao = 50.0
	var qualidade: float = _qualidade_alvo(carreira, reg, indice, total) + rng.randf_range(-float(f["variacao_time"]), float(f["variacao_time"]))
	for posicao: String in Jogador.POSICOES:
		var q: float = qualidade + rng.randf_range(-float(f["variacao_jogador"]), float(f["variacao_jogador"]))
		var jogador: Jogador = gerador.gerar({"posicao": posicao, "qualidade": q, "favoritos": _favoritos(reg)})
		_vincular(carreira, jogador)
		time.elenco.append(jogador)
		time.titulares[posicao] = jogador.id
	for i: int in range(int(f["reservas"])):
		var posicao: String = Jogador.POSICOES[rng.randi() % Jogador.POSICOES.size()]
		var reserva: Jogador = gerador.gerar({"posicao": posicao, "qualidade": qualidade - float(f["reserva_abaixo"]),
			"favoritos": _favoritos(reg)})
		_vincular(carreira, reserva)
		time.elenco.append(reserva)
	time.tecnico = GeradorRivais.criar_tecnico(carreira, time, rng)
	return time


## Contrato simbólico (os estrangeiros não entram no mercado): só para as telas terem o que mostrar.
static func _vincular(carreira: Carreira, jogador: Jogador) -> void:
	var contrato: Contrato = Contrato.new()
	contrato.salario = jogador.salario_pedido
	contrato.duracao_meses = 12
	contrato.dia_inicio = carreira.dia
	contrato.dia_fim = carreira.dia + 12 * Dados.dias_por_mes() - 1
	jogador.contrato = contrato


## Uma vez por ano: os estrangeiros envelhecem, treinam um ano, e quem se aposenta dá lugar a um jovem da região.
static func renovar(carreira: Carreira) -> void:
	var ano: int = Calendario.ano(carreira.dia)
	if int(carreira.mundo.get("ano_renovado", 0)) >= ano:
		return
	var anos: int = ano - int(carreira.mundo.get("ano_renovado", ano - 1))
	var r: Dictionary = regras()["renovacao"]
	var f: Dictionary = regras()["forca"]
	var gerador: GeradorJogadores = GeradorJogadores.new(hash([carreira.semente, "mundial", ano]), carreira.contador_jogadores,
		carreira.apelidos_em_uso())
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "mundial", "renovacao", ano])
	for reg: Dictionary in regras()["regioes"]:
		var modelos: Array = reg["times"]
		for indice: int in range(modelos.size()):
			var time: Organizacao = carreira.estrangeiros.get(str(modelos[indice]["id"]))
			if time == null:
				continue
			var alvo: float = _qualidade_alvo(carreira, reg, indice, modelos.size())
			for _a: int in range(anos):
				for jogador: Jogador in time.elenco.duplicate():
					SistemaEvolucao.envelhecer(jogador)
					for _m: int in range(12):
						SistemaEvolucao.evoluir_mes(jogador, time.tecnico)
					var acima: int = jogador.idade - int(r["idade_aposentadoria"])
					if acima >= 0 and rng.randf() < float(r["chance_por_ano_acima"]) * float(acima + 1):
						var jovem: Jogador = gerador.gerar({"posicao": jogador.posicao_principal,
							"qualidade": alvo - float(r["jovem_abaixo"]) + rng.randf_range(-float(f["variacao_jogador"]), float(f["variacao_jogador"])),
							"idade": rng.randi_range(int(r["jovem_idade"][0]), int(r["jovem_idade"][1])), "favoritos": _favoritos(reg)})
						_vincular(carreira, jovem)
						time.elenco.erase(jogador)
						time.elenco.append(jovem)
			GestaoRivais.escolher_titulares(time)
			_puxar_ao_alvo(time, alvo)
	carreira.contador_jogadores = gerador.contador()
	carreira.mundo["ano_renovado"] = ano


## Segura a força do time perto do seu lugar na região: passando da margem, volta parte do excesso
## (somado ou tirado igualmente de todos os atributos de todos, para o time não perder a identidade).
static func _puxar_ao_alvo(time: Organizacao, alvo: float) -> void:
	var r: Dictionary = regras()["renovacao"]
	var excesso: float = forca_do_time(time) - alvo
	var margem: float = float(r["margem_alvo"])
	if absf(excesso) <= margem:
		return
	var ajuste: float = -(excesso - signf(excesso) * margem) * float(r["puxada"])
	for jogador: Jogador in time.elenco:
		for atributo: String in jogador.atributos:
			jogador.atributos[atributo] = clampi(roundi(float(jogador.atributos[atributo]) + ajuste), 1, 100)


## Força de um time: média do nível dos titulares na posição.
static func forca_do_time(time: Organizacao) -> float:
	var soma: float = 0.0
	var n: int = 0
	for posicao: String in Jogador.POSICOES:
		var jogador: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
		if jogador:
			soma += jogador.nivel_geral(posicao)
			n += 1
	return soma / maxf(1.0, float(n)) if n > 0 else 0.0


# --- Montagem --------------------------------------------------------------------------------

## Monta o Mundial do ano com o campeão da Nacional (fim da etapa 2). Devolve os avisos.
static func montar(carreira: Carreira, campeao_nacional: String, ano: int) -> Array[Dictionary]:
	var avisos: Array[Dictionary] = []
	garantir_mundo(carreira)
	renovar(carreira)
	var r: Dictionary = regras()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, "mundial", "classificacao", ano])
	var diretos: Array[String] = [campeao_nacional]
	var play_in: Array[String] = []
	var forca: Dictionary = {campeao_nacional: forca_do_time(carreira.organizacao_por_id(campeao_nacional))}
	var regiao_de: Dictionary = {campeao_nacional: str(r["sua_regiao"]["id"])}
	for reg: Dictionary in r["regioes"]:
		var candidatos: Array[Dictionary] = []
		for modelo: Dictionary in reg["times"]:
			var time: Organizacao = carreira.estrangeiros.get(str(modelo["id"]))
			if time == null:
				continue
			GestaoRivais.escolher_titulares(time)
			var f: float = forca_do_time(time)
			forca[time.id] = f
			regiao_de[time.id] = reg["id"]
			var sorteio: float = float(r["renovacao"]["sorteio_classificacao"])
			candidatos.append({"id": time.id, "nota": f + rng.randf_range(-sorteio, sorteio)})
		candidatos.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["nota"] > b["nota"])
		var n_suica: int = int(reg["vagas"]["suica"])
		var n_play_in: int = int(reg["vagas"]["play_in"])
		for i: int in range(mini(candidatos.size(), n_suica + n_play_in)):
			(diretos if i < n_suica else play_in).append(str(candidatos[i]["id"]))
	var liga: Liga = Liga.new()
	liga.nivel = NIVEL
	liga.ano = ano
	liga.etapa = 3
	liga.times.append_array(diretos)
	liga.times.append_array(play_in)
	liga.fase = "play_in"
	var campanhas: Dictionary = {}
	for id: String in liga.times:
		campanhas[id] = {"v": 0, "d": 0}
	liga.extra = {"regiao": regiao_de, "forca": forca, "diretos": diretos, "play_in": play_in, "campanhas": campanhas,
		"grupos": {}, "classificados_play_in": [], "eliminados": {}, "avancaram_suica": [], "rodada_suica": 0}
	# Play-in: dois grupos de 4 em "serpentina" pela força (1-4-5-8 e 2-3-6-7); 1º x 4º e 2º x 3º de cada grupo.
	var ordem: Array[String] = play_in.duplicate()
	ordem.sort_custom(func(a: String, b: String) -> bool: return float(forca[a]) > float(forca[b]))
	var grupos: Dictionary = {"A": [], "B": []}
	for i: int in range(ordem.size()):
		var grupo: String = "A" if [0, 3, 4, 7].has(i) else "B"
		(grupos[grupo] as Array).append(ordem[i])
	liga.extra["grupos"] = grupos
	var dia: int = _dia(liga, "play_in", 0)
	for grupo: String in grupos:
		var g: Array = grupos[grupo]
		if g.size() < 4:
			continue
		liga.series.append(_serie(liga, "play_in", dia, g[0], g[3], _vitorias("play_in"), {"grupo": grupo, "rodada": 1, "jogo": "abertura"}))
		liga.series.append(_serie(liga, "play_in", dia, g[1], g[2], _vitorias("play_in"), {"grupo": grupo, "rodada": 1, "jogo": "abertura"}))
	carreira.mundial = liga
	# Bônus de classificação para o Mundial previsto nos contratos.
	var brasileiro: Organizacao = carreira.organizacao_por_id(campeao_nacional)
	if brasileiro and brasileiro.eh_jogador():
		SistemaClube.salto_de_fas(carreira, "mundial_classificado")
	if brasileiro:
		var bonus: int = 0
		for jogador: Jogador in brasileiro.elenco:
			if jogador.contrato:
				bonus += jogador.contrato.bonus_mundial
		if bonus > 0:
			brasileiro.dinheiro -= bonus
			if brasileiro.eh_jogador():
				carreira.registrar_lancamento("Bônus de classificação para o Mundial", -bonus, "salarios")
				avisos.append({"sinal": "dinheiro_mudou", "args": [brasileiro.dinheiro]})
	for id: String in liga.times:
		var time: Organizacao = carreira.organizacao_por_id(id)
		if time and carreira.estrangeiros.has(id):
			for jogador: Jogador in time.elenco:
				jogador.energia = float(Dados.balanceamento()["geracao"]["energia_inicial"])
	avisos.append({"sinal": "mundial_definido", "args": [estado_publico(carreira)]})
	return avisos


static func _dia(liga: Liga, fase: String, indice: int) -> int:
	var m: Dictionary = Calendario.dados()["mundial"]
	var dia_do_ano: int
	match fase:
		"play_in":
			dia_do_ano = int(m["play_in"][indice])
		"suica":
			dia_do_ano = int(m["fase_suica"][indice])
		_:
			dia_do_ano = int(m[fase])
	return SistemaLiga.dia_absoluto(liga.ano, dia_do_ano)


static func _vitorias(fase: String, decisiva: bool = false) -> int:
	var f: Dictionary = regras()["formato"]
	var melhor_de: int
	match fase:
		"play_in":
			melhor_de = int(f["play_in"]["melhor_de"])
		"suica":
			melhor_de = int(f["suica"]["melhor_de_decisiva" if decisiva else "melhor_de"])
		_:
			melhor_de = int(f["mata_mata"]["melhor_de"])
	return (melhor_de + 1) / 2


## Série nova. "melhor" (escolhe o lado no jogo 1): melhor campanha; empate, o mais forte.
static func _serie(liga: Liga, fase: String, dia: int, a: String, b: String, vitorias: int, info: Dictionary) -> Dictionary:
	var melhor: String = a if _semente_de(liga, a) >= _semente_de(liga, b) else b
	return {"fase": fase, "dia": dia, "a": a, "b": b, "melhor": melhor, "jogos": [], "vitorias": {a: 0, b: 0},
		"vencedor": "", "vitorias_necessarias": vitorias, "info": info}


static func _semente_de(liga: Liga, id: String) -> float:
	var c: Dictionary = liga.extra["campanhas"].get(id, {"v": 0, "d": 0})
	return float(int(c["v"]) - int(c["d"])) * 1000.0 + float(liga.extra["forca"].get(id, 0.0))


# --- Dia a dia -------------------------------------------------------------------------------

## Descanso dos estrangeiros que estão no torneio (os da sua região descansam pela liga).
static func descansar(carreira: Carreira) -> void:
	if not em_andamento(carreira):
		return
	for id: String in carreira.mundial.times:
		if carreira.estrangeiros.has(id):
			for jogador: Jogador in (carreira.estrangeiros[id] as Organizacao).elenco:
				SistemaEnergia.descansar_dia(jogador)


## Depois de cada jogo ou dia: fecha rodadas, monta as próximas e encerra o torneio. Pode avançar várias
## fases de uma vez se nada depender do jogador.
static func atualizar(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	if not em_andamento(carreira):
		return
	var liga: Liga = carreira.mundial
	for _volta: int in range(8):
		var mudou: bool = false
		match liga.fase:
			"play_in":
				mudou = _avancar_play_in(liga, avisos)
			"suica":
				mudou = _avancar_suica(carreira, liga, avisos)
			"mata_mata":
				mudou = _avancar_mata_mata(carreira, liga, avisos)
		if not mudou:
			return


static func _series(liga: Liga, fase: String, filtro: Dictionary = {}) -> Array[Dictionary]:
	var saida: Array[Dictionary] = []
	for serie: Dictionary in liga.series:
		if serie["fase"] != fase:
			continue
		var ok: bool = true
		for chave: String in filtro:
			if serie["info"].get(chave) != filtro[chave]:
				ok = false
		if ok:
			saida.append(serie)
	return saida


static func _terminadas(series: Array[Dictionary]) -> bool:
	return series.all(func(s: Dictionary) -> bool: return not String(s["vencedor"]).is_empty())


static func _eliminar(liga: Liga, id: String, fase: String) -> void:
	liga.extra["eliminados"][id] = fase


static func _avancar_play_in(liga: Liga, avisos: Array[Dictionary]) -> bool:
	var mudou: bool = false
	for grupo: String in liga.extra["grupos"]:
		var r1: Array[Dictionary] = _series(liga, "play_in", {"grupo": grupo, "rodada": 1})
		var r2: Array[Dictionary] = _series(liga, "play_in", {"grupo": grupo, "rodada": 2})
		var r3: Array[Dictionary] = _series(liga, "play_in", {"grupo": grupo, "rodada": 3})
		if r1.is_empty():
			continue
		if r2.is_empty() and _terminadas(r1):
			var vencedores: Array[String] = [r1[0]["vencedor"], r1[1]["vencedor"]]
			var perdedores: Array[String] = [SistemaLiga.perdedor_da_serie(r1[0]), SistemaLiga.perdedor_da_serie(r1[1])]
			var dia: int = _dia(liga, "play_in", 1)
			liga.series.append(_serie(liga, "play_in", dia, vencedores[0], vencedores[1], _vitorias("play_in"),
				{"grupo": grupo, "rodada": 2, "jogo": "vencedores"}))
			liga.series.append(_serie(liga, "play_in", dia, perdedores[0], perdedores[1], _vitorias("play_in"),
				{"grupo": grupo, "rodada": 2, "jogo": "eliminacao"}))
			mudou = true
		elif not r2.is_empty() and r3.is_empty() and _terminadas(r2):
			var dos_vencedores: Dictionary = r2[0] if r2[0]["info"]["jogo"] == "vencedores" else r2[1]
			var da_eliminacao: Dictionary = r2[1] if dos_vencedores == r2[0] else r2[0]
			(liga.extra["classificados_play_in"] as Array).append(dos_vencedores["vencedor"])
			_eliminar(liga, SistemaLiga.perdedor_da_serie(da_eliminacao), "play_in")
			liga.series.append(_serie(liga, "play_in", _dia(liga, "play_in", 2), SistemaLiga.perdedor_da_serie(dos_vencedores),
				da_eliminacao["vencedor"], _vitorias("play_in"), {"grupo": grupo, "rodada": 3, "jogo": "decisiva"}))
			mudou = true
		elif not r3.is_empty() and _terminadas(r3) and not (liga.extra["classificados_play_in"] as Array).has(r3[0]["vencedor"]):
			(liga.extra["classificados_play_in"] as Array).append(r3[0]["vencedor"])
			_eliminar(liga, SistemaLiga.perdedor_da_serie(r3[0]), "play_in")
			mudou = true
	if (liga.extra["classificados_play_in"] as Array).size() >= 4 and _terminadas(_series(liga, "play_in")):
		liga.fase = "suica"
		_rodada_suica(liga)
		avisos.append({"sinal": "mundial_fase", "args": ["suica"]})
		return true
	return mudou


## Ativos na suíça: os 16 que entraram e ainda não fecharam 3 vitórias nem 3 derrotas.
static func _ativos_suica(liga: Liga) -> Array[String]:
	var f: Dictionary = regras()["formato"]["suica"]
	var saida: Array[String] = []
	for id: String in liga.extra["diretos"] + liga.extra["classificados_play_in"]:
		var c: Dictionary = liga.extra["campanhas"][id]
		if int(c["v"]) < int(f["vitorias"]) and int(c["d"]) < int(f["derrotas"]):
			saida.append(id)
	return saida


## Monta a próxima rodada da suíça: cada time enfrenta outro com a mesma campanha, sem repetir confronto
## (e, na 1ª rodada, sem dois da mesma região quando der). MD3 quando a série classifica ou elimina alguém.
static func _rodada_suica(liga: Liga) -> void:
	var f: Dictionary = regras()["formato"]["suica"]
	var rodada: int = int(liga.extra["rodada_suica"]) + 1
	liga.extra["rodada_suica"] = rodada
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([liga.ano, "suica", rodada, liga.times])
	var por_campanha: Dictionary = {}
	for id: String in _ativos_suica(liga):
		var c: Dictionary = liga.extra["campanhas"][id]
		var chave: String = "%d-%d" % [int(c["v"]), int(c["d"])]
		if not por_campanha.has(chave):
			por_campanha[chave] = []
		(por_campanha[chave] as Array).append(id)
	var jogaram: Dictionary = {}
	for serie: Dictionary in _series(liga, "suica"):
		jogaram["%s|%s" % [serie["a"], serie["b"]]] = true
		jogaram["%s|%s" % [serie["b"], serie["a"]]] = true
	var chaves: Array = por_campanha.keys()
	chaves.sort()
	var sobra: Array[String] = []
	for chave: String in chaves:
		var grupo: Array = (por_campanha[chave] as Array).duplicate()
		grupo.append_array(sobra)
		sobra.clear()
		grupo.sort_custom(func(a: String, b: String) -> bool: return _semente_de(liga, a) > _semente_de(liga, b))
		var pares: Array = _parear(liga, grupo, jogaram, rodada == 1, rng)
		for par: Array in pares:
			var ca: Dictionary = liga.extra["campanhas"][par[0]]
			var cb: Dictionary = liga.extra["campanhas"][par[1]]
			var decisiva: bool = [ca, cb].any(func(c: Dictionary) -> bool:
				return int(c["v"]) == int(f["vitorias"]) - 1 or int(c["d"]) == int(f["derrotas"]) - 1)
			liga.series.append(_serie(liga, "suica", _dia(liga, "suica", rodada - 1), par[0], par[1], _vitorias("suica", decisiva),
				{"rodada": rodada, "campanha": chave, "decisiva": decisiva}))
		if grupo.size() % 2 == 1:
			sobra.append(grupo[-1])


## Pareia uma lista (ordenada pela semente) sem repetir confronto; na 1ª rodada, metade de cima contra a de
## baixo, evitando a mesma região. Tenta em ordem; se travar, aceita repetição (nunca acontece com 16 times).
static func _parear(liga: Liga, grupo: Array, jogaram: Dictionary, primeira: bool, rng: RandomNumberGenerator) -> Array:
	var pares: Array = []
	if primeira:
		var metade: int = grupo.size() / 2
		var cima: Array = grupo.slice(0, metade)
		var baixo: Array = grupo.slice(metade)
		for i: int in range(baixo.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var t: Variant = baixo[i]
			baixo[i] = baixo[j]
			baixo[j] = t
		for a: Variant in cima:
			var escolhido: int = 0
			for j: int in range(baixo.size()):
				if liga.extra["regiao"].get(a) != liga.extra["regiao"].get(baixo[j]):
					escolhido = j
					break
			pares.append([a, baixo[escolhido]])
			baixo.remove_at(escolhido)
		return pares
	var sem_repetir: Array = _parear_sem_repetir(grupo.duplicate(), jogaram)
	if not sem_repetir.is_empty() or grupo.size() < 2:
		return sem_repetir
	# Impossível sem repetir (não acontece com 16 times): pareia em ordem.
	for i: int in range(0, grupo.size() - 1, 2):
		pares.append([grupo[i], grupo[i + 1]])
	return pares


## Pareamento com volta atrás: o primeiro da lista pega o adversário mais próximo na ordem que ainda não
## enfrentou; se isso travar o resto, tenta o seguinte. [] se não houver jeito.
static func _parear_sem_repetir(restantes: Array, jogaram: Dictionary) -> Array:
	if restantes.size() < 2:
		return []
	var a: Variant = restantes[0]
	for j: int in range(1, restantes.size()):
		if jogaram.has("%s|%s" % [a, restantes[j]]):
			continue
		var resto: Array = restantes.duplicate()
		var b: Variant = resto[j]
		resto.remove_at(j)
		resto.remove_at(0)
		if resto.is_empty():
			return [[a, b]]
		var sub: Array = _parear_sem_repetir(resto, jogaram)
		if not sub.is_empty():
			return [[a, b]] + sub
	return []


static func _avancar_suica(carreira: Carreira, liga: Liga, avisos: Array[Dictionary]) -> bool:
	var rodada: int = int(liga.extra["rodada_suica"])
	var atuais: Array[Dictionary] = _series(liga, "suica", {"rodada": rodada})
	if atuais.is_empty() or not _terminadas(atuais) or bool(atuais[0]["info"].get("contada", false)):
		return false
	var f: Dictionary = regras()["formato"]["suica"]
	for serie: Dictionary in atuais:
		serie["info"]["contada"] = true
		var vencedor: String = serie["vencedor"]
		var perdedor: String = SistemaLiga.perdedor_da_serie(serie)
		liga.extra["campanhas"][vencedor]["v"] = int(liga.extra["campanhas"][vencedor]["v"]) + 1
		liga.extra["campanhas"][perdedor]["d"] = int(liga.extra["campanhas"][perdedor]["d"]) + 1
		if int(liga.extra["campanhas"][vencedor]["v"]) == int(f["vitorias"]):
			(liga.extra["avancaram_suica"] as Array).append(vencedor)
		if int(liga.extra["campanhas"][perdedor]["d"]) == int(f["derrotas"]):
			_eliminar(liga, perdedor, "suica")
	if _ativos_suica(liga).is_empty():
		liga.fase = "mata_mata"
		_montar_quartas(liga)
		avisos.append({"sinal": "mundial_fase", "args": ["mata_mata"]})
	else:
		_rodada_suica(liga)
	return true


## Chave fixa: 3-0 primeiro, depois 3-1 e 3-2 (empate pela força). 1x8 e 4x5 de um lado; 2x7 e 3x6 do outro.
static func _montar_quartas(liga: Liga) -> void:
	var lista: Array = (liga.extra["avancaram_suica"] as Array).duplicate()
	lista.sort_custom(func(a: String, b: String) -> bool: return _semente_de(liga, a) > _semente_de(liga, b))
	liga.extra["cabecas"] = lista
	var dia: int = _dia(liga, "quartas", 0)
	var chave: Array = [[0, 7], [3, 4], [1, 6], [2, 5]]
	for i: int in range(chave.size()):
		liga.series.append(_serie(liga, "quartas", dia, lista[chave[i][0]], lista[chave[i][1]], _vitorias("mata_mata"),
			{"chave": i}))


static func _avancar_mata_mata(carreira: Carreira, liga: Liga, avisos: Array[Dictionary]) -> bool:
	var quartas: Array[Dictionary] = _series(liga, "quartas")
	var semis: Array[Dictionary] = _series(liga, "semifinal")
	var finais: Array[Dictionary] = _series(liga, "final")
	if semis.is_empty() and _terminadas(quartas):
		for serie: Dictionary in quartas:
			_eliminar(liga, SistemaLiga.perdedor_da_serie(serie), "quartas")
		var dia: int = _dia(liga, "semifinal", 0)
		quartas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["info"]["chave"]) < int(b["info"]["chave"]))
		for i: int in range(2):
			liga.series.append(_serie(liga, "semifinal", dia, quartas[i * 2]["vencedor"], quartas[i * 2 + 1]["vencedor"],
				_vitorias("mata_mata"), {"chave": i}))
		return true
	if not semis.is_empty() and finais.is_empty() and _terminadas(semis):
		for serie: Dictionary in semis:
			_eliminar(liga, SistemaLiga.perdedor_da_serie(serie), "semifinal")
		liga.series.append(_serie(liga, "final", _dia(liga, "final", 0), semis[0]["vencedor"], semis[1]["vencedor"],
			_vitorias("mata_mata"), {"chave": 0}))
		return true
	if not finais.is_empty() and _terminadas(finais):
		_encerrar(carreira, liga, finais[0], avisos)
		return true
	return false


# --- Encerramento ----------------------------------------------------------------------------

static func _encerrar(carreira: Carreira, liga: Liga, final: Dictionary, avisos: Array[Dictionary]) -> void:
	var r: Dictionary = regras()
	_eliminar(liga, SistemaLiga.perdedor_da_serie(final), "vice")
	_eliminar(liga, final["vencedor"], "campeao")
	liga.fase = "encerrada"
	for id: String in liga.times:
		var fase: String = str(liga.extra["eliminados"].get(id, "play_in"))
		var time: Organizacao = carreira.organizacao_por_id(id)
		if time == null or carreira.estrangeiros.has(id):
			continue   # estrangeiros não têm caixa nem reputação nesta liga
		var premio: int = int(r["premios"].get(fase, 0))
		if premio > 0:
			GestaoLiga._pagar(carreira, time, premio, "Prêmio do Mundial (%s)" % nome_da_fase(fase), avisos)
		time.reputacao = clampf(time.reputacao + float(r["reputacao"].get(fase, 0)), float(Dados.liga()["reputacao"]["minima"]),
			float(Dados.liga()["reputacao"]["maxima"]))
		if time.eh_jogador():
			SistemaClube.mudar_torcida(carreira, float(r["torcida"].get(fase, 0)))
			SistemaClube.salto_de_fas(carreira, "mundial_campeao" if fase == "campeao" else "")
			if fase == "campeao":
				SistemaTreino.titulo(carreira)
				GestaoLiga._pagar_bonus_titulo(carreira, time, 1, avisos)
	var premiados: Dictionary = premios_individuais(carreira, liga)
	var resumo: Dictionary = {"ano": liga.ano, "campeao": final["vencedor"], "vice": SistemaLiga.perdedor_da_serie(final),
		"colocacao": (liga.extra["eliminados"] as Dictionary).duplicate(), "regiao": (liga.extra["regiao"] as Dictionary).duplicate(),
		"mvp": premiados["mvp"], "selecao": premiados["selecao"]}
	carreira.mundiais.append(resumo)
	avisos.append({"sinal": "mundial_encerrado", "args": [historico_publico(carreira, resumo)]})


## MVP (melhor nota média com jogos suficientes, desempate pelos destaques) e seleção (o melhor de cada posição).
static func premios_individuais(carreira: Carreira, liga: Liga) -> Dictionary:
	var minimo: int = 3
	var melhores: Dictionary = {}
	var mvp: Dictionary = {}
	for id: String in liga.estatisticas:
		var e: Dictionary = Estatisticas.resumo(liga, id)
		if e.is_empty() or int(e["jogos"]) < minimo:
			continue
		var bruto: Dictionary = liga.estatisticas[id]
		var linha: Dictionary = {"jogador_id": id, "apelido": str(bruto.get("apelido", "")), "time": GestaoLiga.nome_do_time(carreira, str(bruto["time"])),
			"posicao": str(bruto["posicao"]), "nota_media": e["nota_media"], "jogos": e["jogos"], "destaques": e["destaques"]}
		var chave: float = float(e["nota_media"]) * 100.0 + float(e["destaques"])
		if mvp.is_empty() or chave > float(mvp["_chave"]):
			mvp = linha.duplicate()
			mvp["_chave"] = chave
		var pos: String = str(bruto["posicao"])
		if not melhores.has(pos) or chave > float(melhores[pos]["_chave"]):
			melhores[pos] = linha.duplicate()
			melhores[pos]["_chave"] = chave
	mvp.erase("_chave")
	var selecao: Dictionary = {}
	for pos: String in melhores:
		var copia: Dictionary = melhores[pos]
		copia.erase("_chave")
		selecao[pos] = copia
	return {"mvp": mvp, "selecao": selecao}


static func nome_da_fase(fase: String) -> String:
	return {"campeao": "campeão", "vice": "vice-campeão", "semifinal": "semifinal", "quartas": "quartas de final",
		"suica": "fase suíça", "play_in": "play-in"}.get(fase, fase)


# --- Leitura para a interface ---------------------------------------------------------------

static func _time_publico(carreira: Carreira, liga: Liga, id: String) -> Dictionary:
	var t: Dictionary = GestaoLiga.nome_do_time(carreira, id)
	var reg: String = str(liga.extra["regiao"].get(id, regras()["sua_regiao"]["id"]))
	t["regiao"] = reg
	t["regiao_nome"] = str(regiao(reg).get("nome", reg))
	var c: Dictionary = liga.extra["campanhas"].get(id, {"v": 0, "d": 0})
	t["campanha"] = {"v": int(c["v"]), "d": int(c["d"])}
	t["situacao"] = str(liga.extra["eliminados"].get(id, "ativo"))
	t["entrada"] = "suica" if (liga.extra["diretos"] as Array).has(id) else "play_in"
	return t


static func serie_publica(carreira: Carreira, serie: Dictionary) -> Dictionary:
	var s: Dictionary = GestaoLiga.serie_publica(carreira, serie)
	s["info"] = (serie.get("info", {}) as Dictionary).duplicate()
	s["info"].erase("contada")
	return s


## Estado do Mundial do ano (o em andamento ou o último). {} se ainda não houve nenhum.
static func estado_publico(carreira: Carreira) -> Dictionary:
	var liga: Liga = carreira.mundial
	if liga == null:
		return {}
	var times: Array[Dictionary] = []
	for id: String in liga.times:
		times.append(_time_publico(carreira, liga, id))
	var fases: Dictionary = {"play_in": [], "suica": [], "quartas": [], "semifinal": [], "final": []}
	for serie: Dictionary in liga.series:
		(fases[serie["fase"]] as Array).append(serie_publica(carreira, serie))
	var seu: Dictionary = {"classificado": liga.times.has(Organizacao.ID_JOGADOR)}
	if seu["classificado"]:
		seu["situacao"] = str(liga.extra["eliminados"].get(Organizacao.ID_JOGADOR, "ativo"))
		seu["campanha"] = _time_publico(carreira, liga, Organizacao.ID_JOGADOR)["campanha"]
	var saida: Dictionary = {"ano": liga.ano, "fase": liga.fase, "rodada_suica": int(liga.extra["rodada_suica"]), "times": times,
		"play_in": fases["play_in"], "grupos_play_in": (liga.extra["grupos"] as Dictionary).duplicate(true),
		"suica": fases["suica"], "mata_mata": {"quartas": fases["quartas"], "semifinal": fases["semifinal"], "final": fases["final"]},
		"seu_time": seu, "premios": (regras()["premios"] as Dictionary).duplicate(), "lideres": Estatisticas.lideres(liga)}
	if liga.fase == "encerrada" and not carreira.mundiais.is_empty():
		saida["resultado"] = historico_publico(carreira, carreira.mundiais[-1])
	return saida


static func historico_publico(carreira: Carreira, item: Dictionary) -> Dictionary:
	var colocacao: Dictionary = item.get("colocacao", {})
	return {"ano": int(item["ano"]), "campeao": GestaoLiga.nome_do_time(carreira, str(item["campeao"])),
		"vice": GestaoLiga.nome_do_time(carreira, str(item["vice"])),
		"campeao_regiao": str(regiao(str(item["regiao"].get(item["campeao"], regras()["sua_regiao"]["id"]))).get("nome", "")),
		"seu_resultado": str(colocacao.get(Organizacao.ID_JOGADOR, "")), "mvp": item.get("mvp", {}), "selecao": item.get("selecao", {})}


## Regiões para a interface: nome, nível, estilo, vagas e times (com a força atual).
static func regioes_publicas(carreira: Carreira) -> Array[Dictionary]:
	garantir_mundo(carreira)
	var r: Dictionary = regras()
	var saida: Array[Dictionary] = [{"id": r["sua_regiao"]["id"], "nome": r["sua_regiao"]["nome"], "nivel": "sua",
		"estilo": r["sua_regiao"]["estilo"], "vagas": {"suica": 1, "play_in": 0}, "times": []}]
	for reg: Dictionary in r["regioes"]:
		var times: Array[Dictionary] = []
		for modelo: Dictionary in reg["times"]:
			var time: Organizacao = carreira.estrangeiros.get(str(modelo["id"]))
			if time:
				var t: Dictionary = GestaoLiga.nome_do_time(carreira, time.id)
				t["forca"] = roundi(forca_do_time(time))
				times.append(t)
		times.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["forca"] > b["forca"])
		saida.append({"id": reg["id"], "nome": reg["nome"], "nivel": reg["nivel"], "estilo": reg["estilo"],
			"vagas": (reg["vagas"] as Dictionary).duplicate(), "times": times})
	return saida
