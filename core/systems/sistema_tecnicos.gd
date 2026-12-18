class_name SistemaTecnicos
extends RefCounted
## Anúncios de vaga e geração de candidatos a técnico. Ver docs/GDD.md, seção 8.8.


## Tamanhos de anúncio disponíveis, para a interface.
static func listar_anuncios() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for anuncio: Dictionary in Dados.tecnicos()["anuncios"]:
		lista.append({
			"id": anuncio["id"],
			"nome": anuncio["nome"],
			"candidatos": int(anuncio["candidatos"]),
			"custo": int(anuncio["custo"]),
			"dias_espera": int(anuncio["dias_espera"]),
		})
	return lista


## Dias até os candidatos chegarem. Oferta maior que a referência acelera; menor atrasa.
static func dias_de_espera(tamanho: String, oferta_minima: int) -> int:
	var regra: Dictionary = Dados.tecnicos()
	var anuncio: Dictionary = Dados.por_id(regra["anuncios"], tamanho)
	var fator: float = float(regra["oferta"]["referencia"]) / maxf(float(oferta_minima), 1.0)
	fator = clampf(fator, float(regra["oferta"]["fator_espera_minimo"]), float(regra["oferta"]["fator_espera_maximo"]))
	return maxi(1, roundi(float(anuncio["dias_espera"]) * fator))


## Gera os candidatos que respondem ao anúncio.
## Melhor reputação e oferta maior atraem técnicos melhores. O número exato pode ser menor que o máximo.
static func gerar_candidatos(carreira: Carreira, tamanho: String, oferta_minima: int) -> Array[Tecnico]:
	var regra: Dictionary = Dados.tecnicos()
	var anuncio: Dictionary = Dados.por_id(regra["anuncios"], tamanho)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([carreira.semente, carreira.dia, carreira.contador_tecnicos, "tecnicos"])

	var maximo: int = int(anuncio["candidatos"])
	# Anúncio pequeno traz sempre 1; os maiores trazem "até" o máximo (pelo menos metade).
	var quantidade: int = maximo if maximo == 1 else rng.randi_range(ceili(maximo / 2.0), maximo)

	var qualidade: Dictionary = regra["qualidade"]
	var dobros_de_oferta: float = log(maxf(float(oferta_minima), 1.0) / float(regra["oferta"]["referencia"])) / log(2.0)
	var media: float = float(qualidade["base"]) + carreira.organizacao.reputacao * float(qualidade["por_ponto_reputacao"])
	media += dobros_de_oferta * float(qualidade["por_dobro_da_oferta"])

	var nomes: Dictionary = Dados.nomes_jogadores()
	var candidatos: Array[Tecnico] = []
	for indice: int in range(quantidade):
		carreira.contador_tecnicos += 1
		var tecnico: Tecnico = Tecnico.new()
		tecnico.id = "t%05d" % carreira.contador_tecnicos
		tecnico.aparencia = Aparencia.gerar(tecnico.id, "tecnico")
		tecnico.nome = "%s %s" % [
			Aparencia.primeiro_nome(rng, str(tecnico.aparencia["sexo"])),
			nomes["sobrenomes"][rng.randi() % nomes["sobrenomes"].size()],
		]
		tecnico.idade = rng.randi_range(int(regra["idade_minima"]), int(regra["idade_maxima"]))
		for atributo: String in Tecnico.ATRIBUTOS:
			tecnico.atributos[atributo] = clampi(roundi(rng.randfn(media, float(qualidade["desvio"]))), 1, 100)
		tecnico.salario_pedido = maxi(oferta_minima, calcular_salario(tecnico))
		candidatos.append(tecnico)
	return candidatos


## Salário mensal que um técnico pede, em reais.
static func calcular_salario(tecnico: Tecnico) -> int:
	var regra: Dictionary = Dados.tecnicos()["salario"]
	var valor: float = float(regra["base"]) * pow(maxf(tecnico.nivel_geral(), 1.0) / float(regra["referencia"]), float(regra["expoente"]))
	valor = maxf(valor, float(regra["minimo"]))
	return int(round(valor / 100.0) * 100.0)


# --- Cansaço e férias (decisões do dono em 18/12) ---------------------------------------------

static func regras_cansaco() -> Dictionary:
	return Dados.tecnicos()["cansaco"]


## O técnico está de férias neste dia?
static func de_ferias(time: Organizacao, dia: int) -> bool:
	var f: Dictionary = time.convivencia.get("tecnico_ferias", {})
	return not f.is_empty() and int(f["ate"]) >= dia


## Rendimento do técnico pelo cansaço: 1 até o limiar; depois cai em linha reta até o mínimo em 100.
static func rendimento(tecnico: Tecnico) -> float:
	var r: Dictionary = regras_cansaco()
	var limiar: float = float(r["limiar_efeito"])
	if tecnico == null or tecnico.cansaco <= limiar:
		return 1.0
	var t: float = clampf((tecnico.cansaco - limiar) / maxf(1.0, float(r["esgotado_em"]) - limiar), 0.0, 1.0)
	return lerpf(1.0, float(r["rendimento_no_maximo"]), t)


## O técnico como ele trabalha hoje: null se o time não tem técnico ou ele está de férias; com o cansaço
## acima do limiar, uma cópia com os atributos reduzidos pelo rendimento. Use em tudo que o técnico influencia
## (partida, draft, olheiro, treino), nunca para mudar o técnico de verdade.
static func efetivo(time: Organizacao, dia: int) -> Tecnico:
	var tecnico: Tecnico = time.tecnico
	if tecnico == null or de_ferias(time, dia):
		return null
	var fator: float = rendimento(tecnico)
	if fator >= 1.0:
		return tecnico
	var copia: Tecnico = Tecnico.new()
	copia.id = tecnico.id
	copia.nome = tecnico.nome
	copia.idade = tecnico.idade
	copia.cansaco = tecnico.cansaco
	copia.aparencia = tecnico.aparencia
	for atributo: String in tecnico.atributos:
		copia.atributos[atributo] = maxi(1, roundi(float(tecnico.atributos[atributo]) * fator))
	return copia


## Dias de férias que ele precisa agora: proporcionais ao cansaço, até o máximo (mínimo de alguns dias).
static func dias_de_ferias(tecnico: Tecnico) -> int:
	var r: Dictionary = regras_cansaco()
	if tecnico == null:
		return 0
	var dias: int = ceili(float(r["ferias_max_dias"]) * clampf(tecnico.cansaco / float(r["esgotado_em"]), 0.0, 1.0))
	return clampi(dias, int(r["ferias_minimo_dias"]), int(r["ferias_max_dias"]))


## Soma cansaço ao técnico do time do jogador. Chegando ao máximo, ele se esgota e sai de férias forçadas.
static func cansar(carreira: Carreira, quanto: float, avisos: Array[Dictionary]) -> void:
	var time: Organizacao = carreira.organizacao
	var tecnico: Tecnico = time.tecnico
	if tecnico == null or quanto <= 0.0 or de_ferias(time, carreira.dia):
		return
	var r: Dictionary = regras_cansaco()
	var antes: float = tecnico.cansaco
	tecnico.cansaco = minf(float(r["esgotado_em"]), tecnico.cansaco + quanto)
	if tecnico.cansaco >= float(r["esgotado_em"]):
		var dias: int = int(r["esgotado_dias"])
		time.convivencia["tecnico_ferias"] = {"inicio": carreira.dia, "ate": carreira.dia + dias - 1, "forcadas": true}
		time.convivencia.erase("tecnico_treino")   # o treino dele acaba ali
		avisos.append({"sinal": "tecnico_esgotado", "args": [dias, carreira.dia + dias]})
	elif antes < float(r["limiar_efeito"]) and tecnico.cansaco >= float(r["limiar_efeito"]):
		avisos.append({"sinal": "tecnico_cansado", "args": [roundi(tecnico.cansaco)]})


## Cansaço de um dia de treino: proporcional aos turnos de treino feitos pelo elenco (2 por jogador).
static func cansaco_do_treino(turnos_treinados: int, elenco: int) -> float:
	if turnos_treinados <= 0 or elenco <= 0:
		return 0.0
	return float(regras_cansaco()["treino_dia_cheio"]) * clampf(float(turnos_treinados) / float(elenco * 2), 0.0, 1.0)


## Cansaço de um jogo oficial do time do jogador.
static func cansaco_do_jogo(liga: Liga, serie: bool) -> float:
	var r: Dictionary = regras_cansaco()
	if liga.nivel == SistemaMundial.NIVEL:
		return float(r["jogo_mundial"])
	return float(r["jogo_playoff"] if serie else r["jogo"])


## Fim das férias: cansaço zerado, aviso de volta.
static func conferir_ferias(carreira: Carreira, avisos: Array[Dictionary]) -> void:
	var time: Organizacao = carreira.organizacao
	var f: Dictionary = time.convivencia.get("tecnico_ferias", {})
	if f.is_empty() or int(f["ate"]) >= carreira.dia:
		return
	time.convivencia.erase("tecnico_ferias")
	if time.tecnico != null:
		time.tecnico.cansaco = 0.0
		avisos.append({"sinal": "tecnico_voltou_das_ferias", "args": [bool(f.get("forcadas", false))]})
