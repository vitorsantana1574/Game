extends RefCounted
## Cansaço e férias do técnico (decisões do dono em 18/12) e fãs do clube.

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object
var _sinais: Array = []


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal"})
	_sinais.clear()
	for nome: String in ["tecnico_cansado", "tecnico_esgotado", "tecnico_saiu_de_ferias", "tecnico_voltou_das_ferias"]:
		Eventos.connect(nome, func(_a: Variant = null, _b: Variant = null) -> void: _sinais.append(nome))


func _tecnico(sexo: String = "masculino") -> Tecnico:
	var c: Carreira = Jogo.carreira
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var falso: Organizacao = Organizacao.new()
	falso.perfil = "estavel"
	var t: Tecnico = GeradorRivais.criar_tecnico(c, falso, rng)
	t.contrato.dia_fim = c.dia + 5000
	t.atributos = {"macro": 70, "conhecimento": 70, "olheiro": 70}
	t.aparencia["sexo"] = sexo
	c.organizacao.tecnico = t
	return t


func _elenco() -> void:
	var c: Carreira = Jogo.carreira
	var g: GeradorJogadores = GeradorJogadores.new(31, c.contador_jogadores)
	for posicao: String in Jogador.POSICOES + ["topo", "meio"]:
		var j: Jogador = g.gerar({"qualidade": 55, "posicao": posicao, "idade": 21})
		j.contrato = Contrato.new()
		j.contrato.dia_fim = c.dia + 2000
		j.contrato.salario = 2000
		j.satisfacao = 70.0
		c.organizacao.elenco.append(j)
		if not c.organizacao.titulares.has(posicao):
			c.organizacao.titulares[posicao] = j.id
	c.contador_jogadores = g.contador()


func teste_rendimento_pelo_cansaco() -> void:
	var t: Tecnico = _tecnico()
	t.cansaco = 40.0
	executor.igual(SistemaTecnicos.rendimento(t), 1.0, "descansado rende tudo")
	t.cansaco = 60.0
	executor.igual(SistemaTecnicos.rendimento(t), 1.0, "até o limiar, nada muda")
	t.cansaco = 80.0
	executor.verificar(absf(SistemaTecnicos.rendimento(t) - 0.8) < 0.001, "em 80, rende 80%")
	t.cansaco = 100.0
	executor.verificar(absf(SistemaTecnicos.rendimento(t) - 0.6) < 0.001, "em 100, rende 60%")
	t.cansaco = 80.0
	var hoje: Tecnico = SistemaTecnicos.efetivo(Jogo.carreira.organizacao, Jogo.carreira.dia)
	executor.igual(hoje.atributos["macro"], 56, "o técnico de hoje trabalha com 80% do Macro")
	executor.igual(t.atributos["macro"], 70, "o técnico de verdade não muda")
	t.cansaco = 10.0
	executor.verificar(SistemaTecnicos.efetivo(Jogo.carreira.organizacao, Jogo.carreira.dia) == t, "descansado, é ele mesmo")


func teste_ferias_proporcionais_ao_cansaco() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	t.cansaco = 0.0
	executor.igual(Jogo.tirar_ferias_tecnico()["erros"].keys()[0], "tecnico", "descansado não precisa de férias")
	t.cansaco = 50.0
	executor.igual(SistemaTecnicos.dias_de_ferias(t), 15, "metade do cansaço: 15 dias")
	t.cansaco = 100.0
	executor.igual(SistemaTecnicos.dias_de_ferias(t), 30, "no máximo 1 mês")
	t.cansaco = 5.0
	executor.igual(SistemaTecnicos.dias_de_ferias(t), 3, "mínimo de 3 dias")
	t.cansaco = 50.0
	var dia: int = c.dia
	var r: Dictionary = Jogo.tirar_ferias_tecnico()
	executor.verificar(r.get("ok", false), "mandou de férias")
	executor.igual(r["dias"], 15, "15 dias")
	executor.igual(r["volta_no_dia"], dia + 15, "volta no 16º dia")
	executor.verificar(_sinais.has("tecnico_saiu_de_ferias"), "sinal de saída")
	executor.verificar(SistemaTecnicos.efetivo(c.organizacao, c.dia) == null, "de férias, o time fica sem técnico")
	executor.igual(Jogo.tecnico_atual()["ferias"]["volta_no_dia"], dia + 15, "a ficha mostra a volta")
	executor.verificar(not Jogo.tirar_ferias_tecnico().get("ok", false), "não sai de férias duas vezes")
	executor.verificar(not Jogo.treinar_tecnico("macro", 7).get("ok", false), "não treina de férias")
	executor.verificar(SistemaTreino.fator_tecnico_do_time(c.organizacao, c.dia) == SistemaEvolucao.fator_tecnico(null), "treino como sem técnico")
	Jogo.avancar_dia(14)
	executor.verificar(SistemaTecnicos.de_ferias(c.organizacao, c.dia), "ainda de férias no 15º dia")
	Jogo.avancar_dia(1)
	executor.verificar(not SistemaTecnicos.de_ferias(c.organizacao, c.dia), "voltou no dia marcado")
	executor.igual(t.cansaco, 0.0, "cansaço zerado")
	executor.verificar(_sinais.has("tecnico_voltou_das_ferias"), "sinal de volta")
	executor.verificar(Jogo.caixa_de_entrada()["mensagens"].any(func(m: Dictionary) -> bool: return m["tipo"] == "tecnico_voltou_das_ferias"), "mensagem de volta")


func teste_salario_pago_nas_ferias() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	t.contrato.salario = 4321
	t.cansaco = 99.0
	c.organizacao.dinheiro = 1000000
	var avisos: Array[Dictionary] = []
	SistemaTecnicos.cansar(c, 5.0, avisos)   # esgotado: 2 meses fora, atravessando a virada do mês
	var dia_mes: int = (c.dia - 1) / Dados.dias_por_mes() * Dados.dias_por_mes() + Dados.dias_por_mes() + 1
	Jogo.avancar_dia(dia_mes - c.dia)
	executor.verificar(SistemaTecnicos.de_ferias(c.organizacao, c.dia), "virou o mês ainda de férias")
	var pago: Array = c.lancamentos.filter(func(l: Dictionary) -> bool: return int(l["dia"]) == c.dia and str(l["descricao"]) == "Salários")
	executor.verificar(not pago.is_empty() and -int(pago[0]["valor"]) >= 4321, "o salário do técnico entra na folha do mês das férias")
	executor.verificar(c.organizacao.folha_mensal() >= 4321, "folha com o técnico")


func teste_esgotar_tira_dois_meses() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico("feminino")
	t.cansaco = 99.5
	c.organizacao.convivencia["tecnico_treino"] = {"atributo": "macro", "ate": c.dia + 7, "ganho": 1}
	var avisos: Array[Dictionary] = []
	SistemaTecnicos.cansar(c, 1.0, avisos)
	Jogo._emitir_avisos(avisos)
	executor.igual(t.cansaco, 100.0, "chegou a 100")
	executor.verificar(SistemaTecnicos.de_ferias(c.organizacao, c.dia), "férias forçadas")
	executor.igual(Jogo.tecnico_atual()["ferias"]["volta_no_dia"], c.dia + 60, "por 2 meses")
	executor.verificar(Jogo.tecnico_atual()["ferias"]["forcadas"], "marcadas como forçadas")
	executor.verificar(not c.organizacao.convivencia.has("tecnico_treino"), "o treino dela acabou")
	var m: Dictionary = Jogo.caixa_de_entrada()["mensagens"][0]
	executor.igual(m["tipo"], "tecnico_esgotado", "mensagem na caixa")
	executor.verificar(m["texto"].contains("ela sai de férias por 60 dias"), "texto no feminino: %s" % m["texto"])
	SistemaTecnicos.cansar(c, 5.0, avisos)
	executor.igual(t.cansaco, 100.0, "de férias, não cansa mais")
	Jogo.avancar_dia(60)
	executor.verificar(not SistemaTecnicos.de_ferias(c.organizacao, c.dia), "voltou depois de 60 dias")
	executor.igual(t.cansaco, 0.0, "descansada")


func teste_aviso_ao_passar_do_limiar() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	t.cansaco = 59.5
	var avisos: Array[Dictionary] = []
	SistemaTecnicos.cansar(c, 1.0, avisos)
	Jogo._emitir_avisos(avisos)
	executor.verificar(_sinais.has("tecnico_cansado"), "avisa quando começa a render menos")
	t.cansaco = 70.0
	executor.igual(Jogo.tecnico_atual()["rendimento"], 90, "rendimento na ficha")
	executor.verificar(Jogo.caixa_de_entrada()["mensagens"][0]["titulo"].ends_with("está cansado"), "mensagem")


func teste_cansa_no_treino_e_nos_jogos() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	_elenco()
	Jogo.definir_agenda("intenso")
	t.cansaco = 0.0
	Jogo.avancar_dia(7)
	executor.verificar(t.cansaco > 0.5 and t.cansaco < 3.0, "uma semana intensa cansa um pouco (%.2f)" % t.cansaco)
	var r: Dictionary = SistemaTecnicos.regras_cansaco()
	var liga: Liga = c.ligas["regional"]
	executor.igual(SistemaTecnicos.cansaco_do_jogo(liga, false), float(r["jogo"]), "jogo da liga")
	executor.igual(SistemaTecnicos.cansaco_do_jogo(liga, true), float(r["jogo_playoff"]), "jogo de playoff")
	var mundial: Liga = Liga.new()
	mundial.nivel = "mundial"
	executor.igual(SistemaTecnicos.cansaco_do_jogo(mundial, true), float(r["jogo_mundial"]), "jogo de Mundial")
	executor.verificar(float(r["jogo_mundial"]) > float(r["jogo_playoff"]) and float(r["jogo_playoff"]) > float(r["jogo"]), "Mundial > playoff > liga")


func teste_dispensar_de_ferias_limpa() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	t.cansaco = 40.0
	t.contrato.multa_rescisoria = 0
	c.organizacao.dinheiro = 1000000
	Jogo.tirar_ferias_tecnico()
	executor.verificar(Jogo.dispensar_tecnico().get("ok", false), "dispensou de férias")
	executor.verificar(not c.organizacao.convivencia.has("tecnico_ferias"), "as férias saem junto")


func teste_draft_sem_tecnico_nas_ferias() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	t.cansaco = 30.0
	var com: Dictionary = PartidaOficial.time_para_draft(c.organizacao, true, c.dia)
	Jogo.tirar_ferias_tecnico()
	var sem: Dictionary = PartidaOficial.time_para_draft(c.organizacao, true, c.dia)
	executor.verificar(sem["qualidade"] < com["qualidade"], "de férias, o draft fica com a qualidade de sem técnico")
	executor.igual(sem["olheiro"], 0, "sem olheiro")


func teste_save_guarda_as_ferias() -> void:
	var c: Carreira = Jogo.carreira
	var t: Tecnico = _tecnico()
	t.cansaco = 70.0
	Jogo.tirar_ferias_tecnico()
	executor.verificar(Jogo.salvar().get("ok", false), "salvou")
	executor.verificar(Jogo.carregar(Jogo.slot_atual).get("ok", false), "carregou")
	executor.verificar(SistemaTecnicos.de_ferias(Jogo.carreira.organizacao, Jogo.carreira.dia), "continua de férias")
	executor.igual(Jogo.carreira.organizacao.tecnico.cansaco, 70.0, "cansaço volta igual")


# --- Fãs ----------------------------------------------------------------------------------------

func teste_fas_seguem_a_reputacao() -> void:
	var c: Carreira = Jogo.carreira
	var inicial: int = Jogo.resumo_carreira()["fas"]
	executor.igual(inicial, int(SistemaClube.regras()["fas"]["inicial"]), "começa com os fãs iniciais")
	c.organizacao.reputacao = 60.0
	var alvo: float = SistemaClube.alvo_de_fas(c)
	SistemaClube.fechar_mes(c)
	var depois: float = float(SistemaClube.estado(c)["fas"])
	executor.verificar(depois > float(inicial) and depois < alvo, "reputação alta: fãs sobem em direção ao alvo")
	c.organizacao.reputacao = 5.0
	for _i: int in range(40):
		SistemaClube.fechar_mes(c)
	executor.verificar(absf(float(SistemaClube.estado(c)["fas"]) - SistemaClube.alvo_de_fas(c)) < 50.0, "reputação baixa: os fãs caem até o alvo")
	var antes: float = float(SistemaClube.estado(c)["fas"])
	SistemaClube.salto_de_fas(c, "titulo")
	executor.verificar(absf(float(SistemaClube.estado(c)["fas"]) - antes * 1.10) < 1.0, "título dá um salto de 10%")
	var memoria: Dictionary = Jogo.memoria_do_clube()
	executor.verificar(memoria["fas"].has("valor") and memoria["fas"].has("variacao_mes"), "memória mostra os fãs")
	c.organizacao.reputacao = 40.0
	var regional: float = SistemaClube.alvo_de_fas(c)
	c.organizacao.reputacao = 40.0
	executor.verificar(regional > 10000.0, "reputação 40 já é um clube conhecido (%d)" % roundi(regional))
