extends SceneTree
## Laboratório de temporadas: cria uma carreira, monta o seu time com agentes livres e deixa o mundo andar
## por várias temporadas (o seu time joga no automático). No fim, mostra se as ligas e o mercado ficaram
## equilibrados: força dos campeões, concentração de títulos, dinheiro dos times, transferências,
## evolução dos jogadores e trocas de técnico.
##
## Uso (na pasta do projeto):
##   godot --headless --path . -s res://tools/calibracao/calibrar_temporadas.gd -- [anos] [dificuldade]
## Exemplo: ... -- 4 normal

var _anos: int = 3
var _dificuldade: String = "normal"
var _propostas: Array[String] = []


var _torcida_mes: Array = []
var _cansaco_mes: Array = []
var _fas_mes: Array = []
var _eventos: Dictionary = {}
var _meta_mes: Array = []
var _reputacao_mes: Array = []
var _coletivas: int = 0
var _respostas: Dictionary = {}


func _initialize() -> void:
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() >= 1:
		_anos = int(args[0])
	if args.size() >= 2:
		_dificuldade = args[1]
	var jogo: Node = root.get_node("Jogo")
	jogo.saves.pasta = "user://calibracao_temporadas"
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		jogo.saves.excluir(slot)
	var r: Dictionary = jogo.nova_carreira({"nome": "Laboratório", "dificuldade": _dificuldade})
	if not r.get("ok", false):
		printerr("Não criou a carreira: ", r)
		quit(1)
		return
	var c: Carreira = jogo.carreira
	_montar_time(jogo, c)
	print("Dificuldade %s · %d anos · semente %d" % [_dificuldade, _anos, c.semente])
	_mostrar_times(c, "Início")
	var titulos: Dictionary = {}
	var etapas: Array[Dictionary] = []
	var dinheiro_minimo: Dictionary = {}
	var noticias_antes: int = 0
	var inicio: int = Time.get_ticks_msec()
	var forca_inicial: Dictionary = _forca_media_por_liga(c)
	var evolucao: Array = []
	root.get_node("Eventos").etapa_encerrada.connect(func(resumo: Dictionary) -> void: etapas.append(resumo))
	root.get_node("Eventos").proposta_recebida.connect(func(p: Dictionary) -> void:
		_propostas.append("%s por %s: R$ %d%s" % [p["time"]["sigla"], p["apelido"], p["valor"], " (multa)" if p["pela_multa"] else ""]))
	var acaso: RandomNumberGenerator = RandomNumberGenerator.new()
	acaso.seed = 7
	root.get_node("Eventos").coletiva_aberta.connect(func(col: Dictionary) -> void:
		_coletivas += 1
		if acaso.randf() < 0.25:
			jogo.pular_coletiva()
			return
		for pergunta: Dictionary in col["perguntas"]:
			var respostas: Array = pergunta["respostas"]
			var escolha: Dictionary = respostas[acaso.randi_range(0, respostas.size() - 1)]
			_respostas[escolha["id"]] = int(_respostas.get(escolha["id"], 0)) + 1
			jogo.responder_coletiva(pergunta["id"], escolha["id"]))
	var total_dias: int = _anos * 360
	for dia: int in range(total_dias):
		jogo.avancar_dia(1)
		_reforcar_meu_time(jogo, c)
		# Negócios do clube: assina a melhor proposta de patrocínio e responde aos convites ao acaso.
		var propostas: Array = jogo.patrocinio()["propostas"]
		if not propostas.is_empty() and jogo.patrocinio()["atual"].is_empty():
			propostas.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["mensal"]) > int(y["mensal"]))
			jogo.aceitar_patrocinio(propostas[0]["id"])
		for evento: Dictionary in jogo.eventos_pendentes():
			var opcao: Dictionary = evento["opcoes"][acaso.randi_range(0, evento["opcoes"].size() - 1)]
			if jogo.responder_evento(evento["id"], opcao["id"]).get("ok", false):
				_eventos[evento["tipo"]] = int(_eventos.get(evento["tipo"], 0)) + 1
		for time: Organizacao in c.rivais.values():
			dinheiro_minimo[time.id] = mini(int(dinheiro_minimo.get(time.id, time.dinheiro)), time.dinheiro)
		if Calendario.dia_do_ano(c.dia) % 30 == 0:
			_torcida_mes.append(int(round(float(SistemaClube.estado(c)["torcida"]))))
			if c.organizacao.tecnico:
				_cansaco_mes.append(roundi(c.organizacao.tecnico.cansaco) if not SistemaTecnicos.de_ferias(c.organizacao, c.dia) else -1)
			_fas_mes.append(roundi(float(SistemaClube.estado(c)["fas"])))
			_meta_mes.append(int(jogo.meta_conhecido()["conhecidos"]))
			_reputacao_mes.append(int(round(c.organizacao.reputacao)))
		if Calendario.dia_do_ano(c.dia) == 360:
			evolucao.append(_forca_media_por_liga(c))
			_mostrar_times(c, "Fim do ano %d" % Calendario.ano(c.dia))
	print("\nTempo: %.1f s" % ((Time.get_ticks_msec() - inicio) / 1000.0))
	_relatorio_etapas(c, etapas)
	print("\n== Força média dos titulares por liga (início, depois cada fim de ano)")
	print("  regional: %s" % _serie([forca_inicial["regional"]] + evolucao.map(func(e: Dictionary) -> float: return e["regional"])))
	print("  nacional: %s" % _serie([forca_inicial["nacional"]] + evolucao.map(func(e: Dictionary) -> float: return e["nacional"])))
	_relatorio_dinheiro(c, dinheiro_minimo)
	_relatorio_mercado(c)
	_relatorio_jogadores(c)
	_relatorio_clube(jogo, c)
	quit()


## Seu time no laboratório: os 5 melhores agentes livres que cabem no caixa (1 por posição) e um técnico médio.
func _montar_time(jogo: Node, c: Carreira) -> void:
	for posicao: String in Jogador.POSICOES:
		var opcoes: Array[Jogador] = c.mercado.filter(func(j: Jogador) -> bool: return j.posicao_principal == posicao)
		opcoes.sort_custom(func(a: Jogador, b: Jogador) -> bool: return a.nivel_geral() > b.nivel_geral())
		for jogador: Jogador in opcoes:
			if jogador.salario_pedido > 3600:
				continue
			jogador.ego = 0
			var resposta: Dictionary = jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido, "duracao_meses": 36})
			if resposta.get("aceita", false):
				c.organizacao.titulares[posicao] = jogador.id
				break
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var falso: Organizacao = Organizacao.new()
	falso.perfil = "estavel"
	falso.reputacao = 25.0
	c.organizacao.tecnico = GeradorRivais.criar_tecnico(c, falso, rng)
	c.organizacao.tecnico.contrato.dia_fim = 99999
	jogo.definir_agenda("equilibrado")   # uso normal do treino (o cansaço do técnico depende dele)


## Mantém o seu time jogável: se alguém sair, contrata o melhor agente livre barato da posição.
func _reforcar_meu_time(jogo: Node, c: Carreira) -> void:
	for proposta: Dictionary in c.propostas.duplicate():
		jogo.responder_proposta(proposta["id"], "igualar" if proposta["pela_multa"] else "recusar")
	for posicao: String in Jogador.POSICOES:
		if c.organizacao.jogador_por_id(str(c.organizacao.titulares.get(posicao, ""))) != null:
			continue
		var opcoes: Array[Jogador] = c.mercado.filter(func(j: Jogador) -> bool: return j.posicao_principal == posicao and j.salario_pedido <= 4000)
		opcoes.sort_custom(func(a: Jogador, b: Jogador) -> bool: return a.nivel_geral() > b.nivel_geral())
		for jogador: Jogador in opcoes:
			jogador.ego = 0
			if jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido, "duracao_meses": 24}).get("aceita", false):
				c.organizacao.titulares[posicao] = jogador.id
				break
	if c.organizacao.dinheiro < 20000:
		c.organizacao.dinheiro += 20000   # o laboratório não testa a falência do jogador


func _forca_media_por_liga(c: Carreira) -> Dictionary:
	var saida: Dictionary = {}
	for nivel: String in ["regional", "nacional"]:
		var soma: float = 0.0
		for id: String in (c.ligas[nivel] as Liga).times:
			soma += c.organizacao_por_id(id).forca_titulares()
		saida[nivel] = soma / 8.0
	return saida


func _mostrar_times(c: Carreira, titulo: String) -> void:
	print("\n== %s" % titulo)
	for nivel: String in ["nacional", "regional"]:
		var linhas: Array[String] = []
		var ids: Array[String] = (c.ligas[nivel] as Liga).times.duplicate()
		ids.sort_custom(func(a: String, b: String) -> bool: return c.organizacao_por_id(a).forca_titulares() > c.organizacao_por_id(b).forca_titulares())
		for id: String in ids:
			var t: Organizacao = c.organizacao_por_id(id)
			linhas.append("%s %.0f (%s, R$%dk, rep %.0f, %d jog.)" % [t.sigla_ou_iniciais(), t.forca_titulares(),
				t.perfil if not t.perfil.is_empty() else "você", t.dinheiro / 1000, t.reputacao, t.elenco.size()])
		print("  %s: %s" % [nivel, " · ".join(linhas)])


func _relatorio_etapas(c: Carreira, etapas: Array[Dictionary]) -> void:
	print("\n== Etapas")
	var por_perfil: Dictionary = {"rico": 0, "estavel": 0, "modesto": 0, "você": 0}
	var correlacoes: Array[float] = []
	for resumo: Dictionary in etapas:
		var partes: Array[String] = []
		for nivel: String in ["nacional", "regional"]:
			var campeao: Organizacao = c.organizacao_por_id(resumo["ligas"][nivel]["campeao"])
			var perfil: String = campeao.perfil if not campeao.perfil.is_empty() else "você"
			por_perfil[perfil] += 1
			partes.append("%s: %s (%s)" % [nivel, campeao.sigla_ou_iniciais(), perfil])
		print("  ano %d etapa %d · %s · sobem %s · caem %s" % [resumo["ano"], resumo["etapa"], " · ".join(partes),
			str(resumo["sobem"]), str(resumo["caem"])])
	print("  títulos por perfil: %s" % str(por_perfil))
	for registro: Dictionary in c.campeoes:
		pass


func _relatorio_dinheiro(c: Carreira, minimo: Dictionary) -> void:
	print("\n== Dinheiro dos rivais (agora / mínimo no período / folha / teto)")
	var negativos: int = 0
	for time: Organizacao in c.rivais.values():
		var nivel: String = c.liga_do_time(time.id)
		print("  %s %-8s R$ %6dk / %6dk · folha %5d · teto %5d" % [time.sigla, time.perfil, time.dinheiro / 1000,
			int(minimo.get(time.id, 0)) / 1000, time.folha_mensal(), GestaoRivais.teto_folha(time, nivel)])
		if int(minimo.get(time.id, 0)) < 0:
			negativos += 1
	print("  times que ficaram no vermelho em algum momento: %d" % negativos)


func _relatorio_mercado(c: Carreira) -> void:
	print("\n== Mercado")
	var contagem: Dictionary = {}
	var por_ano: Dictionary = {}
	for noticia: Dictionary in c.transferencias:
		contagem[noticia["tipo"]] = int(contagem.get(noticia["tipo"], 0)) + 1
		var chave: String = "%d" % Calendario.ano(int(noticia["dia"]))
		por_ano[chave] = int(por_ano.get(chave, 0)) + (1 if noticia["tipo"] in ["contratacao", "transferencia"] else 0)
	print("  notícias por tipo: %s" % str(contagem))
	print("  contratações + transferências por ano: %s" % str(por_ano))
	var maiores: Array[Dictionary] = c.transferencias.filter(func(n: Dictionary) -> bool: return n["tipo"] == "transferencia")
	maiores.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["valor"] > b["valor"])
	for n: Dictionary in maiores.slice(0, 6):
		print("  R$ %d: %s de %s para %s (ano %d)" % [n["valor"], n["apelido"], n["de"], n["para"], Calendario.ano(int(n["dia"]))])
	print("  agentes livres agora: %d" % c.mercado.size())
	print("  propostas recebidas pelo seu time: %d %s" % [_propostas.size(), str(_propostas.slice(0, 5))])


func _relatorio_jogadores(c: Carreira) -> void:
	print("\n== Jogadores nos times")
	var idades: Array[int] = []
	var niveis: Array[float] = []
	for time: Organizacao in c.rivais.values():
		for j: Jogador in time.elenco:
			idades.append(j.idade)
			niveis.append(j.nivel_geral())
	idades.sort()
	niveis.sort()
	print("  idade: mediana %d (min %d, max %d) · nível: mediana %.0f (min %.0f, max %.0f) · %d jogadores" % [
		idades[idades.size() / 2], idades[0], idades[-1], niveis[niveis.size() / 2], niveis[0], niveis[-1], idades.size()])


func _relatorio_clube(jogo: Node, c: Carreira) -> void:
	print("\n== Vida do clube")
	print("  torcida por mês: %s" % str(_torcida_mes))
	print("  cansaço do técnico por mês (-1 = de férias): %s" % str(_cansaco_mes))
	print("  fãs por mês: %s" % str(_fas_mes))
	print("  convites respondidos: %s" % str(_eventos))
	print("  meta conhecido por mês: %s" % str(_meta_mes))
	var por_categoria: Dictionary = {}
	for l: Dictionary in c.lancamentos:
		por_categoria[l["categoria"]] = int(por_categoria.get(l["categoria"], 0)) + int(l["valor"])
	print("  livro-caixa por categoria (últimos lançamentos guardados): %s" % str(por_categoria))
	print("  (o 'fim' cai no 1º dia de um patch, quando tudo zera)")
	print("  reputação por mês: %s" % str(_reputacao_mes))
	print("  coletivas abertas: %d · respostas: %s" % [_coletivas, str(_respostas)])
	var satisfacao: Array = c.organizacao.elenco.map(func(j: Jogador) -> int: return int(round(j.satisfacao)))
	print("  satisfação do elenco no fim: %s" % str(satisfacao))
	var memoria: Dictionary = jogo.memoria_do_clube()
	print("  recordes: %s" % str(memoria["recordes"]))
	print("  ex-jogadores: %d · acessos: %d · títulos: %d" % [memoria["ex_jogadores"].size(), memoria["acessos"], memoria["titulos"].size()])
	var caixa_dados: Dictionary = jogo.caixa_de_entrada("", 1000)
	var caixa: Array = caixa_dados["mensagens"]
	var por_tipo: Dictionary = {}
	for m: Dictionary in caixa:
		por_tipo[m["tipo"]] = int(por_tipo.get(m["tipo"], 0)) + 1
	print("  caixa: %d mensagens (%d não lidas) · por tipo: %s" % [caixa.size(),
		caixa.filter(func(m: Dictionary) -> bool: return not m["lida"]).size(), str(por_tipo)])


func _serie(valores: Array) -> String:
	return " → ".join(valores.map(func(v: float) -> String: return "%.1f" % v))
