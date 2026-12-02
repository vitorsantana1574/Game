extends RefCounted
## Testes de aniversário, idade, contrato por idade e aposentadoria (02/12), e de nomes e renomear.

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal"})


func _todos() -> Array[Jogador]:
	var lista: Array[Jogador] = []
	for time: Organizacao in Jogo.carreira.todas_organizacoes():
		lista.append_array(time.elenco)
	lista.append_array(Jogo.carreira.mercado)
	return lista


func _agente_livre() -> Jogador:
	var jogador: Jogador = Jogo.carreira.mercado[0]
	jogador.ego = 0
	jogador.aposentadoria_anunciada = false
	return jogador


# --- Aniversário -------------------------------------------------------------------------------

func teste_aniversarios_espalhados_pelo_ano() -> void:
	var dias: Dictionary = {}
	var validos: bool = true
	for jogador: Jogador in _todos():
		validos = validos and jogador.aniversario >= 1 and jogador.aniversario <= 360
		dias[jogador.aniversario] = true
	executor.verificar(validos, "todo aniversário cai entre os dias 1 e 360")
	executor.verificar(dias.size() > 60, "aniversários espalhados (%d dias diferentes)" % dias.size())


func teste_idade_sobe_no_aniversario() -> void:
	var c: Carreira = Jogo.carreira
	var jogador: Jogador = c.mercado[0]
	jogador.aniversario = 200
	var idade: int = jogador.idade
	GestaoLiga._aniversarios(c, 199)
	executor.igual(jogador.idade, idade, "antes do aniversário a idade não muda")
	GestaoLiga._aniversarios(c, 200)
	executor.igual(jogador.idade, idade + 1, "no aniversário a idade sobe")


func teste_idade_no_fim_da_temporada() -> void:
	var jogador: Jogador = _agente_livre()
	jogador.idade = 30
	jogador.aniversario = 150
	executor.igual(SistemaEvolucao.idade_no_fim_da_temporada(jogador, 100), 31, "antes do aniversário: conta o ano que vem")
	executor.igual(SistemaEvolucao.idade_no_fim_da_temporada(jogador, 150), 30, "no aniversário a idade já subiu")
	executor.igual(SistemaEvolucao.idade_no_fim_da_temporada(jogador, 360 + 10), 31, "ano seguinte, antes do aniversário")


func teste_save_mantem_aniversario() -> void:
	var jogador: Jogador = _agente_livre()
	jogador.aniversario = 77
	jogador.aposentadoria_anunciada = true
	var copia: Jogador = Jogador.de_dicionario(jogador.para_dicionario())
	executor.igual(copia.aniversario, 77, "aniversário salvo")
	executor.verificar(copia.aposentadoria_anunciada, "anúncio de aposentadoria salvo")
	var antigo: Dictionary = jogador.para_dicionario()
	antigo.erase("aniversario")
	executor.igual(Jogador.de_dicionario(antigo).aniversario, Jogador.aniversario_do_id(jogador.id), "save antigo ganha aniversário estável")


# --- Contrato por idade --------------------------------------------------------------------------

func teste_duracao_maxima_por_idade() -> void:
	var jogador: Jogador = _agente_livre()
	jogador.aniversario = 1
	jogador.idade = 30
	executor.igual(SistemaEvolucao.duracao_maxima_meses(jogador, 10), 36, "até 31 anos: qualquer duração")
	jogador.idade = 33
	executor.igual(SistemaEvolucao.duracao_maxima_meses(jogador, 10), 24, "32 a 35 anos: até 2 anos")
	jogador.idade = 37
	executor.igual(SistemaEvolucao.duracao_maxima_meses(jogador, 10), 12, "36 anos ou mais: só 1 ano")
	jogador.idade = 39
	executor.igual(SistemaEvolucao.ultimo_dia_de_contrato(jogador, 340), 720, "aos 39, o contrato vai no máximo até o fim da temporada dos 40")
	jogador.aposentadoria_anunciada = true
	executor.igual(SistemaEvolucao.ultimo_dia_de_contrato(jogador, 100), 360, "quem anunciou: nada passa do fim desta temporada")


func teste_contrato_criado_respeita_o_limite() -> void:
	var jogador: Jogador = _agente_livre()
	jogador.aniversario = 1
	jogador.idade = 40
	var contrato: Contrato = Negociacao.criar_contrato(jogador, {"salario": 1000, "duracao_meses": 36}, 10)
	executor.verificar(contrato.dia_fim <= 360, "contrato de rival nunca passa da temporada dos 40 (fim no dia %d)" % contrato.dia_fim)


func teste_proposta_acima_da_idade_recusada() -> void:
	var jogador: Jogador = _agente_livre()
	jogador.aniversario = 1
	jogador.idade = 34
	var resposta: Dictionary = Jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido * 2, "duracao_meses": 36})
	executor.verificar(resposta.get("erros", {}).has("duracao_meses"), "proposta de 3 anos a quem tem 34 é recusada")
	executor.igual(Jogo.opcoes_contrato(jogador.id)["duracoes_meses"], [6, 12, 24], "opções de contrato já vêm limitadas")
	jogador.aposentadoria_anunciada = true
	resposta = Jogo.fazer_proposta(jogador.id, {"salario": jogador.salario_pedido * 2, "duracao_meses": 6})
	executor.verificar(str(resposta.get("erros", {}).get("jogador", "")).contains("aposentadoria")
		or str(resposta.get("erros", {}).get("jogador", "")).contains("aposenta"), "quem anunciou a aposentadoria não assina")


# --- Aposentadoria -------------------------------------------------------------------------------

func teste_anuncio_pela_idade() -> void:
	var jogador: Jogador = _agente_livre()
	jogador.aniversario = 200
	jogador.idade = 39
	executor.verificar(SistemaEvolucao.anuncia_aposentadoria(jogador, 1, false, 1), "quem faz 40 nesta temporada anuncia sempre")
	jogador.idade = 25
	executor.igual(SistemaEvolucao.chance_de_anunciar(jogador, 1, true), 0.0, "aos 26 ninguém anuncia")
	jogador.idade = 34
	executor.verificar(SistemaEvolucao.chance_de_anunciar(jogador, 1, true) > SistemaEvolucao.chance_de_anunciar(jogador, 1, false),
		"agente livre desiste mais que quem tem time")


func teste_quem_anunciou_joga_a_temporada_e_sai_no_fim() -> void:
	var c: Carreira = Jogo.carreira
	var jogador: Jogador = _agente_livre()
	jogador.salario_pedido = 1000
	var resposta: Dictionary = Jogo.fazer_proposta(jogador.id, {"salario": 50000, "duracao_meses": 12})
	executor.verificar(resposta.get("aceita", false), "contratado")
	Jogo.definir_titulares({jogador.posicao_principal: jogador.id})
	jogador.idade = 39
	jogador.aniversario = 300
	c.dia = 361
	var anuncios: Array[Dictionary] = Transferencias.anunciar_aposentadorias(c)
	executor.verificar(anuncios.any(func(a: Dictionary) -> bool: return a["id"] == jogador.id and a["time"] == Organizacao.ID_JOGADOR),
		"o anúncio sai no dia 1 do ano, com o time")
	executor.verificar(c.organizacao.jogador_por_id(jogador.id) != null, "continua no elenco durante a temporada")
	var saidas: Array[Dictionary] = Transferencias.aposentadorias(c)
	executor.verificar(saidas.any(func(s: Dictionary) -> bool: return s["id"] == jogador.id), "sai no fim da temporada")
	executor.verificar(c.organizacao.jogador_por_id(jogador.id) == null, "deixa o elenco")
	executor.verificar(not c.organizacao.eh_titular(jogador.id), "a vaga de titular fica livre")
	executor.verificar(jogador.contrato == null, "o contrato termina sem multa")


# --- Nomes -----------------------------------------------------------------------------------------

func teste_apelidos_unicos_e_variados() -> void:
	var vistos: Dictionary = {}
	var repetidos: int = 0
	var palavras: int = 0
	var com_numero: int = 0
	var lista_palavras: Array = Dados.nomes_jogadores()["palavras"]
	for jogador: Jogador in _todos():
		var chave: String = jogador.apelido.to_lower()
		if vistos.has(chave):
			repetidos += 1
		vistos[chave] = true
		if jogador.apelido in lista_palavras:
			palavras += 1
		if RegEx.create_from_string("\\d$").search(jogador.apelido) != null:
			com_numero += 1
	executor.igual(repetidos, 0, "nenhum apelido repetido entre %d jogadores" % vistos.size())
	executor.verificar(palavras > 0 and com_numero > 0, "estratégias variadas (%d palavras, %d com número)" % [palavras, com_numero])


func teste_renomear_vale_em_outro_time_e_no_save() -> void:
	var c: Carreira = Jogo.carreira
	var jogador: Jogador = _agente_livre()
	var resposta: Dictionary = Jogo.renomear_jogador(jogador.id, "Ômega_7", "Matheus Teste")
	executor.verificar(resposta.get("ok", false), "renomeado")
	executor.igual(jogador.apelido, "Ômega_7", "apelido novo")
	executor.igual(jogador.nome_real, "Matheus Teste", "nome real novo")
	executor.verificar(jogador.nome_editado, "marcado como editado")
	var rival: Organizacao = c.rivais.values()[0]
	Transferencias.transferir(c, jogador, null, rival, 0, {"salario": 1000, "duracao_meses": 12})
	executor.igual(rival.jogador_por_id(jogador.id).apelido, "Ômega_7", "o nome vai junto para o outro time")
	executor.verificar(Jogo.listar_noticias().any(func(n: Dictionary) -> bool: return str(n.get("texto", "")).contains("Ômega_7")),
		"as notícias mostram o nome novo")
	var copia: Carreira = Carreira.de_dicionario(c.para_dicionario())
	var salvo: Jogador = copia.rivais[rival.id].jogador_por_id(jogador.id)
	executor.igual(salvo.apelido, "Ômega_7", "o nome fica salvo na carreira")


func teste_renomear_valida() -> void:
	var c: Carreira = Jogo.carreira
	var jogador: Jogador = c.mercado[0]
	var outro: Jogador = c.mercado[1]
	executor.verificar(Jogo.renomear_jogador(jogador.id, outro.apelido.to_upper()).get("erros", {}).has("apelido"), "apelido de outro jogador é recusado")
	executor.verificar(Jogo.renomear_jogador(jogador.id, "a").get("erros", {}).has("apelido"), "apelido curto demais")
	executor.verificar(Jogo.renomear_jogador(jogador.id, "nome com espaço").get("erros", {}).has("apelido"), "apelido com espaço")
	executor.verificar(Jogo.renomear_jogador(jogador.id, "Novo", "X").get("erros", {}).has("nome_real"), "nome real curto demais")
	executor.verificar(Jogo.renomear_jogador(jogador.id, jogador.apelido.to_lower()).get("ok", false), "pode manter o próprio apelido mudando maiúsculas")
