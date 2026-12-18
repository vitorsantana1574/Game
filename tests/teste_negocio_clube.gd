extends RefCounted
## Bootcamp, leitura do meta, patrocinador principal e convites (decisões do dono em 18/12).

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object
var _sinais: Array[String] = []


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal"})
	_sinais.clear()
	for nome: String in ["bootcamp_iniciado", "bootcamp_encerrado", "patrocinio_propostas", "patrocinio_assinado", "patrocinio_encerrado", "evento_novo"]:
		Eventos.connect(nome, func(_a: Variant = null, _b: Variant = null) -> void: _sinais.append(nome))


func _elenco() -> Array[Jogador]:
	var c: Carreira = Jogo.carreira
	var g: GeradorJogadores = GeradorJogadores.new(41, c.contador_jogadores)
	var lista: Array[Jogador] = []
	for posicao: String in Jogador.POSICOES + ["topo"]:
		var j: Jogador = g.gerar({"qualidade": 55, "posicao": posicao, "idade": 20})
		j.contrato = Contrato.new()
		j.contrato.dia_fim = c.dia + 3000
		j.contrato.salario = 1500
		j.satisfacao = 70.0
		c.organizacao.elenco.append(j)
		lista.append(j)
		if not c.organizacao.titulares.has(posicao):
			c.organizacao.titulares[posicao] = j.id
	c.contador_jogadores = g.contador()
	return lista


func _tecnico(conhecimento: int) -> Tecnico:
	var c: Carreira = Jogo.carreira
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3
	var falso: Organizacao = Organizacao.new()
	falso.perfil = "estavel"
	var t: Tecnico = GeradorRivais.criar_tecnico(c, falso, rng)
	t.contrato.dia_fim = c.dia + 5000
	t.atributos = {"macro": 60, "conhecimento": conhecimento, "olheiro": 60}
	c.organizacao.tecnico = t
	return t


# --- Bootcamp -----------------------------------------------------------------------------------

func teste_bootcamp_na_pausa_de_junho() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	_tecnico(60)
	executor.igual(Jogo.bootcamp(), {}, "fora da janela, nada")
	executor.verificar(not Jogo.iniciar_bootcamp().get("ok", false), "não começa fora da janela")
	c.dia = SistemaLiga.dia_absoluto(1, 160)
	c.organizacao.dinheiro = 100000
	var b: Dictionary = Jogo.bootcamp()
	executor.igual(b["id"], "junho", "janela de junho")
	executor.igual(b["custo"], 7 * 3000, "R$ 3 mil por pessoa (6 jogadores + técnico)")
	executor.igual(b["motivo"], "", "pode fazer")
	for j: Jogador in elenco:
		j.energia = 40.0
	var r: Dictionary = Jogo.iniciar_bootcamp()
	executor.verificar(r.get("ok", false), "começou")
	executor.igual(c.organizacao.dinheiro, 100000 - 21000, "cobrou")
	executor.verificar(SistemaTreino.bootcamp_ativo(c.organizacao, c.dia), "ativo hoje")
	executor.verificar(_sinais.has("bootcamp_iniciado"), "sinal de início")
	executor.verificar(not Jogo.iniciar_bootcamp().get("ok", false), "não começa outro")
	Jogo.avancar_dia(6)
	executor.verificar(SistemaTreino.bootcamp_ativo(c.organizacao, c.dia), "ainda no 7º dia")
	executor.verificar(_sinais.has("bootcamp_encerrado"), "sinal de fim no último dia")
	executor.verificar(elenco.all(func(j: Jogador) -> bool: return j.energia >= 99.9), "elenco com energia cheia no fim")
	Jogo.avancar_dia(1)
	executor.verificar(not SistemaTreino.bootcamp_ativo(c.organizacao, c.dia), "acabou")
	executor.igual(Jogo.bootcamp()["motivo"], "ja_feito", "um por janela")


func teste_bootcamp_rende_mais() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	_tecnico(60)
	c.dia = SistemaLiga.dia_absoluto(1, 160)
	var normal: float = SistemaTreino.fator_tecnico_do_time(c.organizacao, c.dia)
	c.organizacao.dinheiro = 100000
	Jogo.iniciar_bootcamp()
	executor.verificar(SistemaTreino.bootcamp_ativo(c.organizacao, c.dia), "ativo")
	executor.igual(float(SistemaTreino.regras()["bootcamp"]["bonus_treino"]), 0.5, "+50% nos treinos")
	executor.igual(SistemaTreino.fator_tecnico_do_time(c.organizacao, c.dia), normal, "o fator base não muda (o bônus entra no dia)")


func teste_bootcamp_do_mundial_so_para_classificado() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	c.organizacao.dinheiro = 100000
	c.dia = SistemaLiga.dia_absoluto(1, 296)
	executor.igual(Jogo.bootcamp()["motivo"], "nao_classificado", "sem Mundial, sem bootcamp antes dele")
	c.dia = SistemaLiga.dia_absoluto(1, 295)
	SistemaMundial.montar(c, Organizacao.ID_JOGADOR, 1)
	c.dia = SistemaLiga.dia_absoluto(1, 296)
	executor.igual(Jogo.bootcamp()["motivo"], "", "classificado pode")
	c.dia = SistemaLiga.dia_absoluto(1, 302)
	executor.igual(Jogo.bootcamp(), {}, "depois do último dia de começo, a janela fechou")
	c.dia = SistemaLiga.dia_absoluto(1, 301)
	executor.verificar(Jogo.iniciar_bootcamp().get("ok", false), "começa no último dia e termina antes da suíça")


# --- Meta ---------------------------------------------------------------------------------------

func teste_tecnico_estuda_o_meta() -> void:
	var c: Carreira = Jogo.carreira
	_tecnico(100)
	SistemaMeta.processar_dia(c)
	executor.igual(Jogo.meta_conhecido()["conhecidos"], 1, "com Conhecimento 100: ~1,2 campeão por dia")
	for i: int in range(40):
		c.dia += 1
		SistemaMeta.processar_dia(c)
	var m: Dictionary = Jogo.meta_conhecido()
	executor.verificar(m["conhecidos"] >= 45, "em 6 semanas conhece quase tudo (%d de %d)" % [m["conhecidos"], m["total"]])
	var certas: int = 0
	for id: String in m["campeoes"]:
		certas += 1 if m["campeoes"][id]["leitura"] == SistemaMeta.leitura_real(c, id) else 0
	executor.verificar(float(certas) / float(m["conhecidos"]) > 0.8, "com Conhecimento 100 acerta quase sempre (%d de %d)" % [certas, m["conhecidos"]])
	var leituras: Dictionary = {}
	for id: String in m["campeoes"]:
		leituras[m["campeoes"][id]["leitura"]] = true
	executor.igual(leituras.keys().size(), 3, "há campeões em alta, estáveis e em baixa")
	executor.verificar(m["estudando"], "estudando")


func teste_tecnico_fraco_erra_mais_e_e_mais_lento() -> void:
	var c: Carreira = Jogo.carreira
	_tecnico(20)
	for i: int in range(30):
		c.dia += 1
		SistemaMeta.processar_dia(c)
	var m: Dictionary = Jogo.meta_conhecido()
	executor.verificar(m["conhecidos"] >= 5 and m["conhecidos"] <= 9, "Conhecimento 20: ~7 em um mês (%d)" % m["conhecidos"])


func teste_sem_tecnico_so_o_uso_revela() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	var campeao: String = Draft.ids_campeoes()[0]
	SistemaTreino.estado(elenco[0])["uso_campeao"][campeao] = c.dia
	SistemaMeta.processar_dia(c)
	SistemaMeta.processar_dia(c)   # o mesmo dia não conta duas vezes
	executor.igual(Jogo.meta_conhecido()["conhecidos"], 0, "um dia de uso ainda não revela")
	for i: int in range(2):
		c.dia += 1
		SistemaTreino.estado(elenco[1])["uso_campeao"][campeao] = c.dia
		SistemaMeta.processar_dia(c)
	var m: Dictionary = Jogo.meta_conhecido()
	executor.igual(m["conhecidos"], 1, "três dias de uso revelam o campeão")
	executor.igual(m["campeoes"][campeao]["fonte"], "uso", "revelado pelo uso")
	executor.igual(m["campeoes"][campeao]["leitura"], SistemaMeta.leitura_real(c, campeao), "e certo")
	executor.verificar(not m["estudando"], "sem técnico, ninguém estuda")


func teste_patch_novo_zera() -> void:
	var c: Carreira = Jogo.carreira
	_tecnico(100)
	for i: int in range(10):
		c.dia += 1
		SistemaMeta.processar_dia(c)
	var antes: int = Jogo.meta_conhecido()["conhecidos"]
	executor.verificar(antes > 5, "sabia alguma coisa")
	c.patch_numero += 1
	c.forcas_patch = Patch.gerar_forcas(c.semente, c.patch_numero)
	c.dia = (c.patch_numero - 1) * int(Patch.regras()["dias_por_patch"]) + 1
	SistemaMeta.processar_dia(c)
	var m: Dictionary = Jogo.meta_conhecido()
	executor.verificar(m["conhecidos"] <= 2, "patch novo: quase tudo desconhecido de novo")
	executor.igual(m["anterior"].size(), antes, "o que sabia vira 'patch anterior'")


func teste_draft_mostra_a_seta() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	var campeao: String = Draft.ids_campeoes()[3]
	SistemaMeta.estado(c)["leituras"][campeao] = {"leitura": "alta", "fonte": "tecnico"}
	var inicio: Dictionary = Jogo.iniciar_draft()
	executor.verificar(inicio.get("ok", false), "draft de treino abriu")
	var campeoes: Array = Jogo.estado_draft()["campeoes"]
	var item: Dictionary = campeoes.filter(func(x: Dictionary) -> bool: return x["id"] == campeao)[0]
	executor.igual(item["meta"], "alta", "a lista do draft traz a seta")
	executor.igual(item["meta_fonte"], "tecnico", "e de onde veio")
	var outro: Dictionary = campeoes.filter(func(x: Dictionary) -> bool: return x["id"] == Draft.ids_campeoes()[4])[0]
	executor.igual(outro["meta"], "", "desconhecido fica vazio")
	Jogo.encerrar_draft()


# --- Patrocínio ---------------------------------------------------------------------------------

func teste_propostas_pela_reputacao() -> void:
	var c: Carreira = Jogo.carreira
	executor.verificar(absf(SistemaPatrocinio.mensal_base(10.0) - 1940.0) < 1.0, "reputação 10: ~R$ 2 mil")
	executor.verificar(absf(SistemaPatrocinio.mensal_base(80.0) - 29660.0) < 1.0, "reputação 80: ~R$ 30 mil")
	c.organizacao.reputacao = 10.0
	var avisos: Array[Dictionary] = []
	SistemaPatrocinio.gerar_propostas(c, avisos)
	Jogo._emitir_avisos(avisos)
	var p: Dictionary = Jogo.patrocinio()
	executor.igual(p["propostas"].size(), 2, "duas propostas com reputação baixa")
	executor.verificar(p["propostas"].all(func(x: Dictionary) -> bool: return int(x["mensal"]) >= 1200 and int(x["mensal"]) <= 2400), "valores perto da referência")
	executor.verificar(p["propostas"][0]["marca"] != p["propostas"][1]["marca"], "marcas diferentes")
	executor.verificar(_sinais.has("patrocinio_propostas"), "sinal")
	var msg: Dictionary = Jogo.caixa_de_entrada()["mensagens"][0]
	executor.verificar(msg["tipo"] == "patrocinio_propostas" and msg["pede_resposta"], "mensagem pedindo resposta")
	c.organizacao.reputacao = 40.0
	SistemaPatrocinio.gerar_propostas(c, avisos)
	executor.igual(Jogo.patrocinio()["propostas"].size(), 3, "três propostas com reputação 30+")


func teste_assinar_receber_e_bonus() -> void:
	var c: Carreira = Jogo.carreira
	c.organizacao.reputacao = 30.0
	var avisos: Array[Dictionary] = []
	SistemaPatrocinio.gerar_propostas(c, avisos)
	var proposta: Dictionary = Jogo.patrocinio()["propostas"][0]
	var r: Dictionary = Jogo.aceitar_patrocinio(proposta["id"])
	executor.verificar(r.get("ok", false), "assinou")
	executor.igual(Jogo.patrocinio()["atual"]["marca"], proposta["marca"], "patrocinador atual")
	executor.igual(Jogo.patrocinio()["propostas"].size(), 0, "as outras saem")
	executor.verificar(Jogo.caixa_de_entrada("pedem_resposta")["mensagens"].all(func(m: Dictionary) -> bool: return m["tipo"] != "patrocinio_propostas"), "mensagem respondida")
	executor.verificar(_sinais.has("patrocinio_assinado"), "sinal")
	var dinheiro: int = c.organizacao.dinheiro
	var dia_mes: int = (c.dia - 1) / Dados.dias_por_mes() * Dados.dias_por_mes() + Dados.dias_por_mes() + 1
	Jogo.avancar_dia(dia_mes - c.dia)
	var pago: Array = c.lancamentos.filter(func(l: Dictionary) -> bool: return str(l["descricao"]).begins_with("Patrocínio ("))
	executor.igual(pago.size(), 1, "mensalidade paga no dia de pagamento")
	executor.igual(int(pago[0]["valor"]), int(proposta["mensal"]), "no valor do contrato")
	var antes: int = c.organizacao.dinheiro
	var av: Array[Dictionary] = []
	GestaoLiga._pagar_bonus_titulo(c, c.organizacao, 1, av)
	executor.igual(c.organizacao.dinheiro - antes, int(proposta["bonus_titulo"]), "bônus de título do patrocinador")


func teste_romper_e_fim_do_contrato() -> void:
	var c: Carreira = Jogo.carreira
	c.organizacao.reputacao = 30.0
	c.organizacao.dinheiro = 200000
	var avisos: Array[Dictionary] = []
	SistemaPatrocinio.gerar_propostas(c, avisos)
	var proposta: Dictionary = Jogo.patrocinio()["propostas"][0]
	Jogo.aceitar_patrocinio(proposta["id"])
	executor.igual(Jogo.patrocinio()["atual"]["multa_para_romper"], int(proposta["multa"]), "multa de 2 mensalidades")
	var r: Dictionary = Jogo.romper_patrocinio()
	executor.igual(r["multa_paga"], int(proposta["multa"]), "rompeu pagando a multa")
	executor.verificar(Jogo.patrocinio()["atual"].is_empty(), "sem patrocinador")
	# Fim natural do contrato.
	SistemaPatrocinio.gerar_propostas(c, avisos)
	Jogo.aceitar_patrocinio(Jogo.patrocinio()["propostas"][0]["id"])
	var fim: int = int(Jogo.patrocinio()["atual"]["fim"])
	executor.igual(Jogo.patrocinio()["atual"]["multa_para_romper"], 0 if fim - c.dia <= 60 else int(Jogo.patrocinio()["atual"]["multa"]), "multa só fora da janela de renovação")
	c.dia = fim + 1
	var av: Array[Dictionary] = []
	SistemaPatrocinio.processar_dia(c, av)
	executor.verificar(Jogo.patrocinio()["atual"].is_empty(), "o contrato acabou")
	executor.verificar(av.any(func(a: Dictionary) -> bool: return a["sinal"] == "patrocinio_encerrado"), "aviso de fim")


func teste_propostas_chegam_nas_pausas() -> void:
	var c: Carreira = Jogo.carreira
	c.dia = SistemaLiga.dia_absoluto(1, 150)
	Jogo.avancar_dia(1)
	executor.igual(Calendario.dia_do_ano(c.dia), 151, "dia 151")
	executor.verificar(not Jogo.patrocinio()["propostas"].is_empty(), "propostas na pausa do meio do ano")
	c.dia += 30
	Jogo.avancar_dia(1)
	executor.verificar(Jogo.patrocinio()["propostas"].is_empty(), "venceram em 21 dias")


func teste_save_guarda_patrocinio_e_eventos() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	var avisos: Array[Dictionary] = []
	SistemaPatrocinio.gerar_propostas(c, avisos)
	Jogo.aceitar_patrocinio(Jogo.patrocinio()["propostas"][0]["id"])
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	SistemaEventosClube.criar(c, rng, "encontro_fas")
	executor.verificar(Jogo.salvar().get("ok", false), "salvou")
	executor.verificar(Jogo.carregar(Jogo.slot_atual).get("ok", false), "carregou")
	executor.verificar(not Jogo.patrocinio()["atual"].is_empty(), "patrocinador volta")
	executor.igual(Jogo.eventos_pendentes().size(), 1, "evento pendente volta")


# --- Eventos ------------------------------------------------------------------------------------

func teste_evento_com_escolha() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	c.organizacao.reputacao = 40.0
	c.organizacao.dinheiro = 50000
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var e: Dictionary = SistemaEventosClube.criar(c, rng, "exibicao")
	var lista: Array[Dictionary] = Jogo.eventos_pendentes()
	executor.igual(lista.size(), 1, "um evento esperando")
	executor.verificar(not lista[0]["opcoes"][0].has("efeitos"), "a tela vê o resumo, não os números internos")
	executor.verificar(lista[0]["opcoes"][0]["resumo"].contains("+R$ 7.500"), "resumo com o valor: %s" % lista[0]["opcoes"][0]["resumo"])
	executor.verificar(lista[0]["texto"].contains("R$ 7.500"), "texto com o valor")
	var msg: Dictionary = Jogo.caixa_de_entrada()["mensagens"][0]
	executor.igual(msg["ref"], "evento:%s" % e["id"], "mensagem ligada ao evento")
	for j: Jogador in elenco:
		j.energia = 80.0
	var fas: float = float(SistemaClube.estado(c)["fas"])
	var r: Dictionary = Jogo.responder_evento(e["id"], "aceitar")
	executor.verificar(r.get("ok", false), "aceitou")
	executor.igual(c.organizacao.dinheiro, 57500, "recebeu R$ 1.500 + 150 × reputação")
	executor.verificar(elenco.all(func(j: Jogador) -> bool: return absf(j.energia - 65.0) < 0.01), "elenco perdeu 15 de energia")
	executor.verificar(absf(float(SistemaClube.estado(c)["fas"]) - fas * 1.03) < 1.0, "+3% de fãs")
	executor.igual(Jogo.eventos_pendentes().size(), 0, "saiu da lista")
	executor.verificar(Jogo.caixa_de_entrada()["mensagens"][0]["respondida"], "mensagem respondida")
	executor.verificar(not Jogo.responder_evento(e["id"], "aceitar").get("ok", false), "não responde duas vezes")


func teste_evento_com_jogador_e_expiracao() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var e: Dictionary = SistemaEventosClube.criar(c, rng, "polemica")
	var alvo: Jogador = c.organizacao.jogador_por_id(e["alvo"])
	executor.verificar(alvo != null, "polêmica com alguém do elenco")
	executor.verificar(e["titulo"].contains(alvo.apelido), "título com o apelido")
	executor.verificar(e["opcoes"][0]["texto"].contains(alvo.apelido), "opção com o apelido")
	var torcida: float = float(SistemaClube.estado(c)["torcida"])
	c.dia = int(e["expira"]) + 1
	var av: Array[Dictionary] = []
	SistemaEventosClube.processar_dia(c, av)
	executor.verificar(not Jogo.eventos_pendentes().any(func(x: Dictionary) -> bool: return x["id"] == e["id"]), "expirou")
	executor.igual(float(SistemaClube.estado(c)["torcida"]), torcida - 2.0, "sem resposta, a torcida cai 2")


func teste_evento_custoso_sem_dinheiro() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	c.organizacao.dinheiro = 500
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var e: Dictionary = SistemaEventosClube.criar(c, rng, "encontro_fas")
	executor.igual(Jogo.responder_evento(e["id"], "aceitar")["erros"].keys()[0], "evento", "sem dinheiro para o encontro")
	executor.verificar(Jogo.responder_evento(e["id"], "recusar").get("ok", false), "recusar sempre pode")


func teste_frequencia_e_reputacao_minima() -> void:
	executor.verificar(SistemaEventosClube.chance_do_dia(80.0) > SistemaEventosClube.chance_do_dia(0.0) * 2.5, "reputação alta: bem mais convites")
	var c: Carreira = Jogo.carreira
	_elenco()
	c.organizacao.reputacao = 5.0
	var tipos: Dictionary = {}
	for i: int in range(60):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = i
		var e: Dictionary = SistemaEventosClube.criar(c, rng)
		tipos[e["tipo"]] = true
		SistemaEventosClube.estado(c)["pendentes"].clear()
	executor.verificar(not tipos.has("exibicao") and not tipos.has("streamer") and not tipos.has("beneficente"), "reputação baixa: sem convites de prestígio")
	# Um ano de dias: em média ~2 por mês com reputação 30.
	c.organizacao.reputacao = 30.0
	var total: int = 0
	for d: int in range(360):
		c.dia += 1
		var av: Array[Dictionary] = []
		var antes: int = SistemaEventosClube.estado(c)["contador"]
		SistemaEventosClube.processar_dia(c, av)
		total += int(SistemaEventosClube.estado(c)["contador"]) - antes
		SistemaEventosClube.estado(c)["pendentes"].clear()
	executor.verificar(total >= 14 and total <= 34, "cerca de 2 por mês com reputação 30 (%d no ano)" % total)
