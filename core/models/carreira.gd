class_name Carreira
extends RefCounted
## Uma carreira inteira: é o que vai para o save.

## Aumente quando o formato do save mudar, para converter saves antigos.
const VERSAO_SAVE: int = 2

var config: Dictionary = {}
var organizacao: Organizacao = Organizacao.new()
var dia: int = 1
var nivel_liga: String = "regional"
## Semente dos sorteios desta carreira (gerador de jogadores, simulação etc.).
var semente: int = 0
## Quantos jogadores e técnicos já foram gerados (garante ids únicos).
var contador_jogadores: int = 0
var contador_tecnicos: int = 0

## Agentes livres disponíveis para contratação.
var mercado: Array[Jogador] = []
## Estado das negociações: id do jogador -> {"paciencia": int, "bloqueado_ate": int}
var negociacoes: Dictionary = {}
## Anúncio de técnico em andamento: {"tamanho", "oferta_minima", "dia_chegada"} ou {}.
var anuncio_tecnico: Dictionary = {}
## Candidatos a técnico que já responderam: lista de {"tecnico": Tecnico, "expira_em": int}
var candidatos_tecnico: Array[Dictionary] = []
## Avisos de contrato já enviados, para não repetir: "id_jogador:dias".
var avisos_enviados: Array[String] = []
## Carreira encerrada (ex.: falência). Nenhuma ação é aceita depois disso.
var encerrada: bool = false
var motivo_encerramento: String = ""
## Patch de Crystal Legends em vigor e a força escondida de cada campeão (nunca vai para a interface).
var patch_numero: int = 1
var forcas_patch: Dictionary = {}

## Times rivais (id -> Organizacao). A organização do jogador fica em `organizacao`.
var rivais: Dictionary = {}
## Etapa atual de cada liga: "regional" e "nacional" -> Liga.
var ligas: Dictionary = {}
## Notícias do mercado (contratações, vendas, saídas), da mais antiga para a mais nova.
## Cada item: {"dia", "tipo", "jogador_id", "apelido", "de", "para", "valor"}. Guarda as últimas MAXIMO_NOTICIAS.
var transferencias: Array[Dictionary] = []
const MAXIMO_NOTICIAS: int = 300
## Propostas de rivais pelos jogadores do seu elenco, aguardando resposta.
## Cada item: {"id", "time_id", "jogador_id", "valor", "salario", "pela_multa", "dia", "expira_em"}.
var propostas: Array[Dictionary] = []
var contador_propostas: int = 0
## Depois de uma proposta, os rivais deixam o jogador em paz por um tempo: id do jogador -> último dia do bloqueio.
var bloqueios_proposta: Dictionary = {}
## Campeões e vices de cada etapa: [{"ano", "etapa", "liga", "campeao", "vice"}].
var campeoes: Array[Dictionary] = []

## Livro de lançamentos (entradas e saídas de dinheiro), do mais antigo para o mais novo.
## Cada item: {"dia", "descricao", "valor", "categoria"}. Guarda só os últimos MAXIMO_LANCAMENTOS.
## Vida do clube do jogador (SistemaClube, 08/12): torcida, memória, caixa de entrada e coletiva.
var clube: Dictionary = {}
## Mundial: times das outras regiões (id -> Organizacao; ficam fora do mercado e das ligas), a região de cada um
## ({"regiao_do_time": {id: regiao}, "ano_renovado": n}), o torneio deste ano (Liga com nivel "mundial", ou null)
## e o histórico [{"ano", "campeao", "vice", "colocacao": {id: fase}, "mvp", ...}]. Ver SistemaMundial.
var estrangeiros: Dictionary = {}
var mundo: Dictionary = {}
var mundial: Liga = null
var mundiais: Array[Dictionary] = []
var lancamentos: Array[Dictionary] = []
## O que cada jogador fez no último dia processado (Jogo.treino_do_dia). Só para a tela: não vai para o save.
var treino_do_dia: Array[Dictionary] = []
const MAXIMO_LANCAMENTOS: int = 200


func registrar_lancamento(descricao: String, valor: int, categoria: String) -> void:
	lancamentos.append({"dia": dia, "descricao": descricao, "valor": valor, "categoria": categoria})
	if lancamentos.size() > MAXIMO_LANCAMENTOS:
		lancamentos = lancamentos.slice(lancamentos.size() - MAXIMO_LANCAMENTOS)


## Mês atual da carreira (começa em 1).
func mes() -> int:
	return int((dia - 1) / Dados.dias_por_mes()) + 1


## Organização pelo id ("jogador" = a sua). null se não existir.
func organizacao_por_id(id: String) -> Organizacao:
	if id == Organizacao.ID_JOGADOR:
		return organizacao
	if rivais.has(id):
		return rivais[id]
	return estrangeiros.get(id)


## Todas as organizações: a sua primeiro, depois os rivais.
## Apelidos em uso no mundo (minúsculas -> true): elencos e mercado. Os geradores evitam repetir.
func apelidos_em_uso() -> Dictionary:
	var usados: Dictionary = {}
	for time: Organizacao in todas_organizacoes():
		for jogador: Jogador in time.elenco:
			usados[jogador.apelido.to_lower()] = true
	for jogador: Jogador in mercado:
		usados[jogador.apelido.to_lower()] = true
	for time: Organizacao in estrangeiros.values():
		for jogador: Jogador in time.elenco:
			usados[jogador.apelido.to_lower()] = true
	return usados


func todas_organizacoes() -> Array[Organizacao]:
	var lista: Array[Organizacao] = [organizacao]
	for id: String in rivais:
		lista.append(rivais[id])
	return lista


## Time (Organizacao) que tem o jogador no elenco, ou null se ele estiver no mercado.
func time_do_jogador(id_jogador: String) -> Organizacao:
	for time: Organizacao in todas_organizacoes():
		if time.jogador_por_id(id_jogador) != null:
			return time
	return null


## Liga em que um time está agora ("regional" | "nacional"), ou "" se não estiver em nenhuma.
func liga_do_time(id: String) -> String:
	for nivel: String in ligas:
		if (ligas[nivel] as Liga).times.has(id):
			return nivel
	return ""


func registrar_noticia(noticia: Dictionary) -> void:
	noticia["dia"] = dia
	transferencias.append(noticia)
	if transferencias.size() > MAXIMO_NOTICIAS:
		transferencias = transferencias.slice(transferencias.size() - MAXIMO_NOTICIAS)


## Um jogador em qualquer lugar do mundo (times e mercado); null se não existe mais.
func pessoa(id: String) -> Jogador:
	for time: Organizacao in todas_organizacoes() + estrangeiros.values():
		var jogador: Jogador = time.jogador_por_id(id)
		if jogador:
			return jogador
	return jogador_do_mercado(id)


func jogador_do_mercado(id: String) -> Jogador:
	for jogador: Jogador in mercado:
		if jogador.id == id:
			return jogador
	return null


## Texto curto da fase atual, usado no resumo dos saves.
func descricao_fase() -> String:
	var nomes_liga: Dictionary = {"regional": "Regional", "nacional": "Nacional", "mundial": "Mundial"}
	var data: Dictionary = Calendario.data(dia)
	return "%s · %s · %d/%s, ano %d" % [nomes_liga.get(nivel_liga, nivel_liga), data["fase_nome"],
		data["dia_do_mes"], data["nome_mes"].substr(0, 3), data["ano"]]


func para_dicionario() -> Dictionary:
	return {
		"versao": VERSAO_SAVE,
		"config": config,
		"organizacao": organizacao.para_dicionario(),
		"dia": dia,
		"nivel_liga": nivel_liga,
		"semente": semente,
		"contador_jogadores": contador_jogadores,
		"contador_tecnicos": contador_tecnicos,
		"mercado": mercado.map(func(j: Jogador) -> Dictionary: return j.para_dicionario()),
		"negociacoes": negociacoes,
		"anuncio_tecnico": anuncio_tecnico,
		"candidatos_tecnico": candidatos_tecnico.map(func(c: Dictionary) -> Dictionary:
			return {"tecnico": (c["tecnico"] as Tecnico).para_dicionario(), "expira_em": c["expira_em"]}),
		"avisos_enviados": avisos_enviados,
		"encerrada": encerrada,
		"motivo_encerramento": motivo_encerramento,
		"lancamentos": lancamentos,
		"patch_numero": patch_numero,
		"forcas_patch": forcas_patch,
		"rivais": rivais.values().map(func(o: Organizacao) -> Dictionary: return o.para_dicionario()),
		"ligas": {"regional": (ligas["regional"] as Liga).para_dicionario(), "nacional": (ligas["nacional"] as Liga).para_dicionario()} if ligas.size() == 2 else {},
		"transferencias": transferencias,
		"propostas": propostas,
		"contador_propostas": contador_propostas,
		"bloqueios_proposta": bloqueios_proposta,
		"campeoes": campeoes,
		"clube": clube,
		"estrangeiros": estrangeiros.values().map(func(o: Organizacao) -> Dictionary: return o.para_dicionario()),
		"mundo": mundo,
		"mundial": mundial.para_dicionario() if mundial else {},
		"mundiais": mundiais,
	}


static func de_dicionario(dados: Dictionary) -> Carreira:
	var carreira: Carreira = Carreira.new()
	carreira.config = dados["config"].duplicate(true)
	# O JSON devolve todo número como decimal: os campos inteiros da configuração voltam a ser int.
	for campo: String in ["capital_valor", "qualidade_rivais"]:
		if carreira.config.has(campo):
			carreira.config[campo] = int(carreira.config[campo])
	carreira.organizacao = Organizacao.de_dicionario(dados["organizacao"])
	carreira.dia = int(dados["dia"])
	carreira.nivel_liga = str(dados["nivel_liga"])
	carreira.semente = int(dados["semente"])
	carreira.contador_jogadores = int(dados.get("contador_jogadores", 0))
	carreira.contador_tecnicos = int(dados.get("contador_tecnicos", 0))
	for jogador: Dictionary in dados.get("mercado", []):
		carreira.mercado.append(Jogador.de_dicionario(jogador))
	for id: String in dados.get("negociacoes", {}):
		var estado: Dictionary = dados["negociacoes"][id]
		carreira.negociacoes[id] = {"paciencia": int(estado["paciencia"]), "bloqueado_ate": int(estado["bloqueado_ate"])}
	var anuncio: Dictionary = dados.get("anuncio_tecnico", {})
	if not anuncio.is_empty():
		carreira.anuncio_tecnico = {
			"tamanho": str(anuncio["tamanho"]),
			"oferta_minima": int(anuncio["oferta_minima"]),
			"dia_chegada": int(anuncio["dia_chegada"]),
		}
	for candidato: Dictionary in dados.get("candidatos_tecnico", []):
		carreira.candidatos_tecnico.append({
			"tecnico": Tecnico.de_dicionario(candidato["tecnico"]),
			"expira_em": int(candidato["expira_em"]),
		})
	for aviso: Variant in dados.get("avisos_enviados", []):
		carreira.avisos_enviados.append(str(aviso))
	carreira.encerrada = bool(dados.get("encerrada", false))
	carreira.motivo_encerramento = str(dados.get("motivo_encerramento", ""))
	carreira.patch_numero = int(dados.get("patch_numero", Patch.numero_no_dia(carreira.dia)))
	for id_campeao: String in dados.get("forcas_patch", {}):
		carreira.forcas_patch[id_campeao] = float(dados["forcas_patch"][id_campeao])
	if carreira.forcas_patch.is_empty():
		carreira.forcas_patch = Patch.gerar_forcas(carreira.semente, carreira.patch_numero)
	for item: Dictionary in dados.get("lancamentos", []):
		carreira.lancamentos.append({"dia": int(item["dia"]), "descricao": str(item["descricao"]),
			"valor": int(item["valor"]), "categoria": str(item["categoria"])})
	for time: Dictionary in dados.get("rivais", []):
		var org: Organizacao = Organizacao.de_dicionario(time)
		carreira.rivais[org.id] = org
	for nivel: String in dados.get("ligas", {}):
		carreira.ligas[nivel] = Liga.de_dicionario(dados["ligas"][nivel])
	for noticia: Dictionary in dados.get("transferencias", []):
		carreira.transferencias.append({"dia": int(noticia["dia"]), "tipo": str(noticia["tipo"]),
			"jogador_id": str(noticia["jogador_id"]), "apelido": str(noticia["apelido"]), "de": str(noticia["de"]),
			"para": str(noticia["para"]), "valor": int(noticia["valor"])})
	for proposta: Dictionary in dados.get("propostas", []):
		carreira.propostas.append({"id": str(proposta["id"]), "time_id": str(proposta["time_id"]),
			"jogador_id": str(proposta["jogador_id"]), "valor": int(proposta["valor"]), "salario": int(proposta["salario"]),
			"pela_multa": bool(proposta["pela_multa"]), "dia": int(proposta["dia"]), "expira_em": int(proposta["expira_em"])})
	carreira.contador_propostas = int(dados.get("contador_propostas", 0))
	for id: String in dados.get("bloqueios_proposta", {}):
		carreira.bloqueios_proposta[id] = int(dados["bloqueios_proposta"][id])
	carreira.clube = (dados.get("clube", {}) as Dictionary).duplicate(true)
	for time: Dictionary in dados.get("estrangeiros", []):
		var estrangeiro: Organizacao = Organizacao.de_dicionario(time)
		carreira.estrangeiros[estrangeiro.id] = estrangeiro
	carreira.mundo = (dados.get("mundo", {}) as Dictionary).duplicate(true)
	if not (dados.get("mundial", {}) as Dictionary).is_empty():
		carreira.mundial = Liga.de_dicionario(dados["mundial"])
	for item: Dictionary in dados.get("mundiais", []):
		carreira.mundiais.append(item.duplicate(true))
	for item: Dictionary in dados.get("campeoes", []):
		carreira.campeoes.append({"ano": int(item["ano"]), "etapa": int(item["etapa"]), "liga": str(item["liga"]),
			"campeao": str(item["campeao"]), "vice": str(item["vice"])})
	if carreira.rivais.is_empty() or carreira.ligas.size() < 2:
		# Save de antes da liga (versão 1): cria os rivais e as ligas agora.
		GeradorRivais.criar_mundo(carreira)
	if not dados.has("lancamentos"):
		# Save de antes do livro: abre com o saldo do dia, sem inventar o histórico anterior.
		carreira.lancamentos.append({"dia": carreira.dia, "descricao": "Saldo na abertura do livro",
			"valor": carreira.organizacao.dinheiro, "categoria": "capital"})
	return carreira
