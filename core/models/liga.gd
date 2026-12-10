class_name Liga
extends RefCounted
## Uma etapa de uma liga (regional ou nacional): fase de pontos e playoffs. Ver docs/GDD.md, seção 8.10.
## Regras em core/systems/liga/sistema_liga.gd. Aqui só ficam os dados (vão para o save).

var nivel: String = "regional"
var ano: int = 1
## 1 ou 2.
var etapa: int = 1
## Ids das 8 organizações (o jogador é Organizacao.ID_JOGADOR).
var times: Array[String] = []
## Fase de pontos: [{"rodada", "dia", "a", "b", "resultado"}]. "resultado" fica {} até o jogo acontecer;
## depois: {"vencedor", "azul", "abates": {id: n}, "duracao", "campeoes": {id: [5 ids]}}.
var jogos: Array[Dictionary] = []
## Playoffs: [{"fase": "semifinal" | "final", "dia", "a", "b", "melhor", "jogos": [resultado], "vitorias": {id: n}, "vencedor",
## "vitorias_necessarias" (3 = MD5; no Mundial também 1 = MD1 e 2 = MD3), "info" (dados da fase no Mundial)}].
## "melhor" = o mais bem colocado na fase de pontos (escolhe o lado no jogo 1).
var series: Array[Dictionary] = []
## "pontos" | "playoffs" | "encerrada"
var fase: String = "pontos"
## Colocação final (1º ao 8º) quando a etapa termina.
var classificacao_final: Array[String] = []
## Tabela da fase de pontos congelada ao fim dela (para desempates e para quem cai).
var tabela_final: Array[Dictionary] = []
## Acumulado da etapa por jogador (líderes da liga): {jogador_id: {"time", "posicao", "jogos", "abates", "mortes",
## "assistencias", "cs", "soma_notas", "destaques", "campeoes": {id: n}}}. Ver Estatisticas.
var estatisticas: Dictionary = {}
## Só no Mundial (nivel "mundial"): regiões, campanhas da suíça, eliminados e colocação. Ver SistemaMundial.
var extra: Dictionary = {}


func para_dicionario() -> Dictionary:
	return {
		"nivel": nivel,
		"ano": ano,
		"etapa": etapa,
		"times": times,
		"jogos": jogos,
		"series": series,
		"fase": fase,
		"classificacao_final": classificacao_final,
		"tabela_final": tabela_final,
		"estatisticas": estatisticas,
		"extra": extra,
	}


static func de_dicionario(dados: Dictionary) -> Liga:
	var liga: Liga = Liga.new()
	liga.nivel = str(dados["nivel"])
	liga.ano = int(dados["ano"])
	liga.etapa = int(dados["etapa"])
	for id: Variant in dados["times"]:
		liga.times.append(str(id))
	for jogo: Dictionary in dados["jogos"]:
		liga.jogos.append({"rodada": int(jogo["rodada"]), "dia": int(jogo["dia"]), "a": str(jogo["a"]),
			"b": str(jogo["b"]), "resultado": _resultado_de(jogo["resultado"])})
	for serie: Dictionary in dados["series"]:
		var vitorias: Dictionary = {}
		for id: String in serie["vitorias"]:
			vitorias[id] = int(serie["vitorias"][id])
		var jogos_serie: Array[Dictionary] = []
		for resultado: Dictionary in serie["jogos"]:
			jogos_serie.append(_resultado_de(resultado))
		liga.series.append({"fase": str(serie["fase"]), "dia": int(serie["dia"]), "a": str(serie["a"]),
			"b": str(serie["b"]), "melhor": str(serie["melhor"]), "jogos": jogos_serie, "vitorias": vitorias,
			"vencedor": str(serie["vencedor"]), "vitorias_necessarias": int(serie.get("vitorias_necessarias", 3)),
			"info": (serie.get("info", {}) as Dictionary).duplicate(true)})
	liga.fase = str(dados["fase"])
	for id: Variant in dados.get("classificacao_final", []):
		liga.classificacao_final.append(str(id))
	for linha: Dictionary in dados.get("tabela_final", []):
		liga.tabela_final.append(_linha_de(linha))
	var estatisticas: Dictionary = dados.get("estatisticas", {})
	for id: String in estatisticas:
		var e: Dictionary = estatisticas[id]
		var campeoes: Dictionary = {}
		for campeao: String in e.get("campeoes", {}):
			campeoes[campeao] = int(e["campeoes"][campeao])
		liga.estatisticas[id] = {"time": str(e["time"]), "posicao": str(e["posicao"]), "apelido": str(e.get("apelido", "")), "jogos": int(e["jogos"]),
			"abates": int(e["abates"]), "mortes": int(e["mortes"]), "assistencias": int(e["assistencias"]),
			"cs": int(e["cs"]), "soma_notas": float(e["soma_notas"]), "destaques": int(e["destaques"]), "campeoes": campeoes}
	liga.extra = (dados.get("extra", {}) as Dictionary).duplicate(true)
	return liga


## O JSON devolve números como decimais: volta os campos inteiros ao tipo certo.
static func _resultado_de(dados: Dictionary) -> Dictionary:
	if dados.is_empty():
		return {}
	var abates: Dictionary = {}
	for id: String in dados["abates"]:
		abates[id] = int(dados["abates"][id])
	var campeoes: Dictionary = {}
	for id: String in dados.get("campeoes", {}):
		var lista: Array[String] = []
		for campeao: Variant in dados["campeoes"][id]:
			lista.append(str(campeao))
		campeoes[id] = lista
	var saida: Dictionary = {"vencedor": str(dados["vencedor"]), "azul": str(dados["azul"]), "abates": abates,
		"duracao": int(dados["duracao"]), "campeoes": campeoes}
	if bool(dados.get("wo", false)):
		saida["wo"] = true
	if dados.has("bans"):
		var bans: Dictionary = {}
		for id: String in dados["bans"]:
			bans[id] = (dados["bans"][id] as Array).map(func(c: Variant) -> String: return str(c))
		saida["bans"] = bans
	if dados.has("notas"):
		var notas: Dictionary = {}
		for id: String in dados["notas"]:
			notas[id] = snappedf(float(dados["notas"][id]), 0.1)
		saida["notas"] = notas
		saida["destaque"] = str(dados.get("destaque", ""))
	return saida


static func _linha_de(dados: Dictionary) -> Dictionary:
	var linha: Dictionary = {}
	for chave: String in dados:
		var valor: Variant = dados[chave]
		linha[chave] = str(valor) if chave == "id" else (float(valor) if chave == "tempo_medio_vitorias" else int(valor))
	return linha
