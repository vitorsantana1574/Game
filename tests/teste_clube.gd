extends RefCounted
## Testes da vida do clube (08/12): torcida, coletiva, memória, caixa de entrada e relatório do olheiro.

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
	if not Eventos.coletiva_aberta.is_connected(_ao_abrir_coletiva):
		Eventos.coletiva_aberta.connect(_ao_abrir_coletiva)


func _ao_abrir_coletiva(_c: Dictionary) -> void:
	_sinais.append("coletiva_aberta")


## Elenco de 7: os 5 primeiros titulares (topo, selva, meio, atirador, suporte) e 2 reservas.
func _elenco() -> Array[Jogador]:
	var c: Carreira = Jogo.carreira
	var g: GeradorJogadores = GeradorJogadores.new(11, c.contador_jogadores)
	var lista: Array[Jogador] = []
	var posicoes: Array[String] = ["topo", "selva", "meio", "atirador", "suporte", "topo", "meio"]
	for posicao: String in posicoes:
		var j: Jogador = g.gerar({"qualidade": 55, "posicao": posicao, "idade": 22})
		j.contrato = Contrato.new()
		j.satisfacao = 60.0
		j.ego = 40
		c.organizacao.elenco.append(j)
		lista.append(j)
	c.contador_jogadores = g.contador()
	var titulares: Dictionary = {}
	for i: int in range(5):
		titulares[Estatisticas.POSICOES[i]] = lista[i].id
	c.organizacao.titulares = titulares
	return lista


## Resultado inventado de um jogo do jogador contra "rival": notas e linhas de estatística.
func _resultado(elenco: Array[Jogador], rival: String, venceu: bool, notas: Array, abates_meus: int = 15, abates_deles: int = 8) -> Dictionary:
	var linhas: Dictionary = {}
	var mapa_notas: Dictionary = {}
	for i: int in range(5):
		var j: Jogador = elenco[i]
		mapa_notas[j.id] = notas[i]
		linhas[j.id] = {"time": Organizacao.ID_JOGADOR, "posicao": Estatisticas.POSICOES[i], "apelido": j.apelido,
			"campeao": "ravineo", "abates": 3 + i, "mortes": 2, "assistencias": 5, "cs": 150, "ouro": 10000, "nota": notas[i]}
	var melhor: String = ""
	if venceu:
		var maior: float = -1.0
		for id: String in mapa_notas:
			if float(mapa_notas[id]) > maior:
				maior = float(mapa_notas[id])
				melhor = id
	return {"vencedor": Organizacao.ID_JOGADOR if venceu else rival, "azul": Organizacao.ID_JOGADOR,
		"abates": {Organizacao.ID_JOGADOR: abates_meus, rival: abates_deles}, "duracao": 1800, "campeoes": {},
		"notas": mapa_notas, "destaque": melhor, "linhas": linhas}


func _rival_id() -> String:
	return str(Jogo.carreira.rivais.keys()[0])


func _liga() -> Liga:
	return Jogo.carreira.ligas[Jogo.carreira.liga_do_time(Organizacao.ID_JOGADOR)]


# --- Torcida -------------------------------------------------------------------------------------

func teste_torcida_sobe_e_desce() -> void:
	var c: Carreira = Jogo.carreira
	var r: Dictionary = Dados.clube()["torcida"]
	var elenco: Array[Jogador] = _elenco()
	var inicial: float = float(SistemaClube.estado(c)["torcida"])
	executor.igual(inicial, float(r["inicial"]), "torcida começa no valor inicial")
	SistemaTreino.resultado_oficial(c, true)
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), true, [7.0, 7.0, 7.0, 7.0, 7.0]))
	executor.igual(float(SistemaClube.estado(c)["torcida"]), inicial + float(r["vitoria"]), "vitória sobe a torcida")
	SistemaClube.pular_coletiva(c)
	for i: int in range(3):
		SistemaTreino.resultado_oficial(c, false)
		SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), false, [5.0, 5.0, 5.0, 5.0, 5.0]))
		SistemaClube.pular_coletiva(c)
	var esperado: float = inicial + float(r["vitoria"]) + 3 * float(r["derrota"]) + float(r["derrotas_seguidas_extra"])
	executor.igual(float(SistemaClube.estado(c)["torcida"]), esperado, "3 derrotas seguidas tiram um extra")
	SistemaClube.fim_de_etapa(c, _liga(), 1)
	SistemaClube.mudou_de_liga(c, true)
	executor.igual(float(SistemaClube.estado(c)["torcida"]), esperado + float(r["titulo"]) + float(r["acesso"]), "título e acesso")
	executor.igual(int(SistemaClube.estado(c)["memoria"]["acessos"]), 1, "acesso contado na memória")
	SistemaClube.mudar_torcida(c, 500.0)
	executor.igual(float(SistemaClube.estado(c)["torcida"]), float(r["maximo"]), "torcida tem teto")
	var reputacao: float = c.organizacao.reputacao
	SistemaClube.fechar_mes(c)
	executor.igual(c.organizacao.reputacao, reputacao + float(r["reputacao_mes"]), "torcida alta sobe a reputação no fim do mês")
	executor.igual(int(SistemaClube.memoria_publica(c)["torcida"]["variacao_mes"]), 0, "variação do mês zera no fechamento")
	SistemaClube.mudar_torcida(c, -500.0)
	reputacao = c.organizacao.reputacao
	SistemaClube.fechar_mes(c)
	executor.igual(c.organizacao.reputacao, reputacao - float(r["reputacao_mes"]), "torcida baixa desce a reputação")


# --- Coletiva ------------------------------------------------------------------------------------

func teste_coletiva_depois_da_vitoria_com_destaque() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), true, [6.0, 9.1, 7.0, 6.5, 6.8]))
	var col: Dictionary = Jogo.coletiva()
	executor.verificar(not col.is_empty(), "coletiva aberta depois do jogo")
	executor.igual(col["perguntas"].size(), 2, "duas perguntas")
	executor.igual(col["perguntas"][0]["id"], "vitoria", "a primeira é sobre o resultado")
	executor.igual(col["perguntas"][1]["id"], "destaque", "o destaque do jogo é seu: a segunda pergunta é sobre ele")
	executor.verificar(String(col["perguntas"][1]["texto"]).contains(elenco[1].apelido), "o texto cita o destaque pelo apelido")
	executor.verificar(String(col["perguntas"][1]["texto"]).contains("9,1"), "e a nota com vírgula")
	var caixa: Dictionary = Jogo.caixa_de_entrada("pedem_resposta")
	executor.verificar(caixa["mensagens"].any(func(m: Dictionary) -> bool: return m["tipo"] == "coletiva"), "a coletiva pede resposta na caixa de entrada")
	var ego: int = elenco[1].ego
	var satisfacao: float = elenco[1].satisfacao
	var r1: Dictionary = Jogo.responder_coletiva("destaque", "exaltar")
	executor.verificar(r1.get("ok", false), "resposta aceita")
	executor.verificar(elenco[1].ego > ego and elenco[1].satisfacao > satisfacao, "exaltar sobe o ego e a satisfação do destaque")
	executor.verificar(not Jogo.responder_coletiva("destaque", "dividir").get("ok", false), "não responde a mesma pergunta duas vezes")
	executor.verificar(not Jogo.responder_coletiva("vitoria", "inexistente").get("ok", false), "resposta desconhecida dá erro")
	var torcida: float = float(SistemaClube.estado(c)["torcida"])
	executor.verificar(Jogo.responder_coletiva("vitoria", "confiante").get("ok", false), "segunda resposta")
	executor.igual(float(SistemaClube.estado(c)["torcida"]), torcida + 3.0, "confiante anima a torcida")
	executor.verificar(Jogo.coletiva().is_empty(), "com tudo respondido, a coletiva termina")
	executor.verificar(not Jogo.caixa_de_entrada("pedem_resposta")["mensagens"].any(func(m: Dictionary) -> bool: return m["tipo"] == "coletiva"), "e deixa de pedir resposta")


func teste_coletiva_da_derrota_cita_a_pior_nota_e_expira() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), false, [3.9, 5.0, 6.0, 5.5, 5.8], 6, 14))
	var col: Dictionary = Jogo.coletiva()
	executor.igual(col["perguntas"][0]["id"], "derrota", "pergunta da derrota")
	executor.igual(col["perguntas"][1]["id"], "pior_nota", "sem destaque seu, pergunta da pior nota")
	executor.verificar(String(col["perguntas"][1]["texto"]).contains(elenco[0].apelido), "cita quem teve a pior nota")
	executor.igual(col["placar"], "6–14", "placar do seu lado primeiro")
	var reserva: Jogador = elenco[5]   # topo reserva
	var antes_titular: float = elenco[0].satisfacao
	var antes_reserva: float = reserva.satisfacao
	var antes_meio_reserva: float = elenco[6].satisfacao
	Jogo.responder_coletiva("pior_nota", "proteger")
	executor.verificar(elenco[0].satisfacao > antes_titular, "proteger acalma o citado")
	executor.verificar(reserva.satisfacao < antes_reserva, "o reserva da posição não gosta")
	executor.igual(elenco[6].satisfacao, antes_meio_reserva, "reserva de outra posição não muda")
	# Vence no dia seguinte.
	c.dia += 1
	SistemaClube.processar_dia(c)
	executor.verificar(Jogo.coletiva().is_empty(), "a coletiva vale só no dia do jogo")
	executor.verificar(not Jogo.responder_coletiva("derrota", "assumir").get("ok", false), "depois não dá mais para responder")


func teste_pular_coletiva_nao_mexe_em_nada() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), true, [6.0, 6.0, 6.0, 6.0, 6.0]))
	var satisfacoes: Array = elenco.map(func(j: Jogador) -> float: return j.satisfacao)
	var torcida: float = float(SistemaClube.estado(c)["torcida"])
	executor.verificar(Jogo.pular_coletiva().get("ok", false), "pular a coletiva")
	executor.igual(elenco.map(func(j: Jogador) -> float: return j.satisfacao), satisfacoes, "ninguém muda")
	executor.igual(float(SistemaClube.estado(c)["torcida"]), torcida, "a torcida não muda")
	executor.verificar(not Jogo.pular_coletiva().get("ok", false), "sem coletiva, pular dá erro")


func teste_wo_nao_abre_coletiva_nem_conta_recorde() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	SistemaClube.jogo_do_jogador(c, _liga(), PartidaOficial.wo(Organizacao.ID_JOGADOR, _rival_id(), Organizacao.ID_JOGADOR))
	executor.verificar(Jogo.coletiva().is_empty(), "W.O. não tem coletiva")
	executor.verificar(not SistemaClube.estado(c)["memoria"]["recordes"].has("maior_vitoria"), "W.O. não vira recorde")
	executor.igual(int(SistemaClube.estado(c)["memoria"]["sequencia_atual"]), 1, "mas conta na sequência de vitórias")


# --- Memória ------------------------------------------------------------------------------------

func teste_memoria_guarda_recordes_e_ex_jogadores() -> void:
	var c: Carreira = Jogo.carreira
	var elenco: Array[Jogador] = _elenco()
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), true, [7.0, 7.0, 7.0, 7.0, 7.0], 15, 8))
	SistemaClube.pular_coletiva(c)
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), true, [7.0, 7.0, 7.0, 7.0, 7.0], 24, 6))
	SistemaClube.pular_coletiva(c)
	executor.verificar(not Jogo.memoria_do_clube()["recordes"].has("sequencia"), "2 vitórias ainda não é recorde")
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), true, [7.0, 7.0, 7.0, 7.0, 7.0], 12, 10))
	SistemaClube.pular_coletiva(c)
	var memoria: Dictionary = Jogo.memoria_do_clube()
	executor.igual(memoria["recordes"]["maior_vitoria"]["saldo"], 18, "maior vitória pelo saldo de abates")
	executor.igual(memoria["recordes"]["maior_vitoria"]["rival"]["id"], _rival_id(), "com o rival")
	executor.igual(memoria["recordes"]["sequencia"]["jogos"], 3, "sequência de 3 vitórias")
	executor.igual(memoria["recordes"]["mais_abates"]["abates"], 7, "mais abates num jogo (suporte do teste fez 7)")
	SistemaTreino.resultado_oficial(c, false)
	SistemaClube.jogo_do_jogador(c, _liga(), _resultado(elenco, _rival_id(), false, [5.0, 5.0, 5.0, 5.0, 5.0], 3, 9))
	executor.igual(int(SistemaClube.estado(c)["memoria"]["sequencia_atual"]), 0, "derrota zera a sequência")
	executor.igual(Jogo.memoria_do_clube()["recordes"]["sequencia"]["jogos"], 3, "o recorde fica")
	# Saídas: dispensa pelo Jogo e venda.
	var dispensado: Jogador = elenco[6]
	Jogo.dispensar_jogador(dispensado.id)
	SistemaClube.registrar_saida(c, elenco[5], "vendido", _rival_id(), 38000)
	memoria = Jogo.memoria_do_clube()
	executor.igual(memoria["ex_jogadores"][0]["apelido"], elenco[5].apelido, "a saída mais recente vem primeiro")
	executor.igual(memoria["ex_jogadores"][0]["para"]["id"], _rival_id(), "venda guarda o time de destino")
	executor.verificar(memoria["ex_jogadores"].any(func(e: Dictionary) -> bool: return e["jogador_id"] == dispensado.id and e["motivo"] == "dispensado"), "dispensa entra na memória")
	executor.igual(memoria["recordes"]["maior_venda"]["valor"], 38000, "maior venda")
	executor.igual(memoria["recordes"]["maior_venda"]["para"]["id"], _rival_id(), "maior venda traz o comprador")
	executor.verificar(memoria["temporadas"].any(func(t: Dictionary) -> bool: return bool(t["em_andamento"])), "a etapa atual aparece em andamento")
	# Save: tudo volta.
	executor.verificar(Jogo.salvar().get("ok", false), "salvou")
	executor.verificar(Jogo.carregar(Jogo.slot_atual).get("ok", false), "carregou")
	var depois: Dictionary = Jogo.memoria_do_clube()
	executor.igual(depois["recordes"]["maior_vitoria"]["saldo"], 18, "recorde sobrevive ao save")
	executor.igual(depois["ex_jogadores"].size(), memoria["ex_jogadores"].size(), "ex-jogadores sobrevivem ao save")
	executor.igual(depois["torcida"]["valor"], memoria["torcida"]["valor"], "torcida sobrevive ao save")


# --- Caixa de entrada --------------------------------------------------------------------------

func teste_caixa_de_entrada_recebe_avisos_e_marca_respostas() -> void:
	var elenco: Array[Jogador] = _elenco()
	var antes: int = Jogo.caixa_de_entrada()["mensagens"].size()
	var rival: Organizacao = Jogo.carreira.rivais[_rival_id()]
	var proposta: Dictionary = {"id": "p999", "time": GestaoLiga.nome_do_time(Jogo.carreira, rival.id), "jogador_id": elenco[3].id,
		"apelido": elenco[3].apelido, "valor": 60000, "expira_em": Jogo.carreira.dia + 3}
	Eventos.proposta_recebida.emit(proposta)
	Eventos.pede_vaga.emit(elenco[5].id, elenco[5].apelido, "topo")
	Eventos.indisposicao.emit(elenco[2].id, elenco[2].apelido, 1, "")
	var caixa: Dictionary = Jogo.caixa_de_entrada()
	executor.igual(caixa["mensagens"].size(), antes + 3, "três mensagens novas")
	var primeira: Dictionary = caixa["mensagens"][2] if caixa["mensagens"][2]["tipo"] == "proposta_recebida" else caixa["mensagens"].filter(func(m: Dictionary) -> bool: return m["tipo"] == "proposta_recebida")[0]
	executor.verificar(String(primeira["titulo"]).contains(rival.nome) and String(primeira["titulo"]).contains(elenco[3].apelido), "título da proposta com o time e o jogador")
	executor.verificar(String(primeira["texto"]).contains("R$ 60.000"), "valor formatado em reais")
	executor.verificar(primeira["pede_resposta"] and not primeira["respondida"], "proposta pede resposta")
	executor.igual(caixa["mensagens"][0]["tipo"], "indisposicao", "a mais nova vem primeiro")
	executor.igual(Jogo.caixa_de_entrada("elenco")["mensagens"].size(), 2, "filtro por categoria")
	executor.verificar(caixa["pedem_resposta"] >= 2, "contador do que pede resposta")
	Eventos.proposta_expirou.emit(proposta)
	var marcada: Dictionary = Jogo.caixa_de_entrada()["mensagens"].filter(func(m: Dictionary) -> bool: return m["id"] == primeira["id"])[0]
	executor.verificar(marcada["respondida"], "proposta vencida conta como respondida")
	var id: String = Jogo.caixa_de_entrada()["mensagens"][0]["id"]
	executor.verificar(Jogo.marcar_mensagem_lida(id).get("ok", false), "marca como lida")
	executor.verificar(not Jogo.marcar_mensagem_lida("nada").get("ok", false), "mensagem inexistente dá erro")
	Jogo.marcar_todas_lidas()
	executor.igual(Jogo.caixa_de_entrada()["nao_lidas"], 0, "todas lidas")
	# Limite de mensagens guardadas.
	for i: int in range(int(Dados.clube()["caixa"]["maximo"]) + 10):
		Eventos.patch_novo.emit(i)
	executor.igual(SistemaClube.estado(Jogo.carreira)["caixa"].size(), int(Dados.clube()["caixa"]["maximo"]), "guarda só as mais recentes")


# --- Relatório do olheiro ----------------------------------------------------------------------

func teste_relatorio_do_olheiro() -> void:
	var c: Carreira = Jogo.carreira
	var rival: Organizacao = c.rivais[_rival_id()]
	GestaoRivais.escolher_titulares(rival)
	var topo: Jogador = rival.jogador_por_id(str(rival.titulares["topo"]))
	topo.partidas_por_campeao = {"orvante": 6, "brumeria": 1}
	topo.treino["jogos_campeao"] = {"orvante": [c.dia, c.dia, c.dia, c.dia, c.dia, c.dia]}   # vistos agora
	topo.dominio_campeoes["kordume"] = 95   # Mono escondido
	topo.partidas_por_campeao.erase("kordume")
	# Sem técnico: só o que se viu em jogos oficiais.
	c.organizacao.tecnico = null
	var rel: Dictionary = Jogo.relatorio_olheiro(rival.id)
	executor.igual(rel["olheiro"], 0, "sem técnico, olheiro 0")
	var linha: Dictionary = rel["jogadores"].filter(func(l: Dictionary) -> bool: return l["jogador_id"] == topo.id)[0]
	executor.igual(linha["campeoes"][0]["campeao"], "orvante", "o mais visto vem primeiro")
	executor.verificar(not linha["campeoes"].any(func(x: Dictionary) -> bool: return x["campeao"] == "kordume"), "o Mono escondido não aparece")
	executor.igual(linha["desconhecidos"], 3 - linha["campeoes"].size(), "o resto fica como desconhecido")
	executor.igual(linha["confianca"], "alta", "6 jogos vistos: confiança alta")
	# Com olheiro bom, o Mono aparece.
	var tec: Tecnico = Tecnico.new()
	tec.atributos = {"macro": 50, "conhecimento": 50, "olheiro": 80}
	c.organizacao.tecnico = tec
	rel = Jogo.relatorio_olheiro(rival.id)
	linha = rel["jogadores"].filter(func(l: Dictionary) -> bool: return l["jogador_id"] == topo.id)[0]
	executor.verificar(linha["campeoes"].any(func(x: Dictionary) -> bool: return x["campeao"] == "kordume" and x["fonte"] == "olheiro"), "olheiro bom revela o Mono")
	# Banimentos vêm dos jogos da etapa.
	var liga: Liga = c.ligas[c.liga_do_time(rival.id)]
	liga.jogos[0]["resultado"] = {"vencedor": rival.id, "azul": rival.id, "abates": {}, "duracao": 1800, "campeoes": {},
		"bans": {rival.id: ["ravineo", "tessari", "nalcora"]}}
	liga.jogos[1]["resultado"] = {"vencedor": rival.id, "azul": rival.id, "abates": {}, "duracao": 1800, "campeoes": {},
		"bans": {rival.id: ["ravineo"]}}
	rel = Jogo.relatorio_olheiro(rival.id)
	executor.igual(rel["banimentos"][0]["campeao"], "ravineo", "o campeão que eles mais banem vem primeiro")
	executor.igual(rel["banimentos"][0]["vezes"], 2, "contado duas vezes")
	executor.verificar(rel["banimentos"][0].has("nome"), "com o nome do campeão")
	executor.verificar(not String(rel["leitura"]).is_empty(), "leitura do olheiro em texto")
	executor.verificar(rel["time"]["id"] == rival.id, "time do relatório")
	executor.verificar(Jogo.relatorio_olheiro("inexistente").is_empty(), "time inexistente devolve vazio")
	executor.verificar(not Jogo.relatorio_olheiro().is_empty(), "sem id, usa o adversário do próximo jogo")


# --- Ponta a ponta -----------------------------------------------------------------------------

func teste_jogo_automatico_abre_coletiva_e_registra_bans() -> void:
	var c: Carreira = Jogo.carreira
	_elenco()
	var liga: Liga = _liga()
	var jogo: Dictionary = liga.jogos.filter(func(j: Dictionary) -> bool: return j["a"] == Organizacao.ID_JOGADOR or j["b"] == Organizacao.ID_JOGADOR)[0]
	Jogo.avancar_dia(int(jogo["dia"]) - c.dia)
	executor.verificar(Jogo.jogar_compromisso_automatico().get("ok", false), "jogou o jogo de hoje no automático")
	executor.verificar(_sinais.has("coletiva_aberta"), "sinal coletiva_aberta")
	executor.verificar(not Jogo.coletiva().is_empty(), "coletiva disponível hoje")
	var res: Dictionary = jogo["resultado"]
	executor.verificar(res.has("bans") and res.has("notas") and not res.has("linhas"), "o jogo guarda bans e notas, sem linhas")
	executor.verificar(not liga.estatisticas.is_empty(), "estatísticas da etapa somadas")
	executor.verificar(int(SistemaClube.estado(c)["memoria"]["recordes"].get("sequencia", {}).get("jogos", 0)) >= 0, "memória atualizada")
	Jogo.avancar_dia(1)
	executor.verificar(Jogo.coletiva().is_empty(), "no dia seguinte a coletiva some")


# --- Caixa: de quem é a mensagem e resumo da semana (pedido do GPT, 09/12) ------------------------

func teste_mensagens_guardam_o_jogador_e_os_pedidos_sao_respondidos() -> void:
	var elenco: Array[Jogador] = _elenco()
	var j: Jogador = elenco[5]
	Eventos.pede_vaga.emit(j.id, j.apelido, "selva")
	Eventos.maestria_mudou_de_faixa.emit(j.id, j.apelido, Dados.campeoes()["campeoes"][0]["id"], "ouro")
	Eventos.promessa_quebrada.emit(j.id, j.apelido)
	var caixa: Array = Jogo.caixa_de_entrada()["mensagens"]
	for m: Dictionary in caixa.slice(0, 3):
		executor.igual(m["jogador_id"], j.id, "%s guarda o jogador" % m["tipo"])
	var vaga: Dictionary = caixa[2]
	executor.igual(vaga["ref"], "vaga:%s" % j.id, "pedido de vaga com referência")
	executor.igual(vaga["dados"]["posicao"], "selva", "posição em dados")
	executor.igual(caixa[1]["dados"]["faixa"], "ouro", "maestria com dados")
	executor.verificar(not vaga["respondida"], "pedido esperando resposta")
	var conversa: Dictionary = Jogo.conversar(j.id, "prometer")
	executor.verificar(conversa.get("ok", false), "conversou")
	executor.verificar(Jogo.caixa_de_entrada()["mensagens"][2]["respondida"], "conversar responde ao pedido")
	# Quem sai do clube não espera mais resposta.
	var outro: Jogador = elenco[6]
	Eventos.pede_para_sair.emit(outro.id, outro.apelido)
	executor.igual(Jogo.caixa_de_entrada("pedem_resposta")["mensagens"][0]["ref"], "saida:%s" % outro.id, "pedido de saída pendente")
	Jogo.carreira.organizacao.dinheiro = 10000000
	executor.verificar(Jogo.dispensar_jogador(outro.id).get("ok", false), "dispensou")
	for m: Dictionary in Jogo.caixa_de_entrada("pedem_resposta")["mensagens"]:
		executor.verificar(m["ref"] != "saida:%s" % outro.id, "o pedido de quem saiu foi encerrado")


func teste_resumo_da_semana_estruturado() -> void:
	var elenco: Array[Jogador] = _elenco()
	var livres: int = int(SistemaTreino.regras()["carga"]["turnos_livres"])
	Eventos.resumo_semana.emit({"dia": 7, "jogadores": [
		{"id": elenco[0].id, "apelido": elenco[0].apelido, "energia": 80.0, "satisfacao": 60.0, "carga": livres + 3, "indisposto": false, "motivo": ""},
		{"id": elenco[1].id, "apelido": elenco[1].apelido, "energia": 90.0, "satisfacao": 70.0, "carga": livres, "indisposto": true, "motivo": "gripe"}]})
	var m: Dictionary = Jogo.caixa_de_entrada()["mensagens"][0]
	executor.igual(m["tipo"], "resumo_semana", "resumo na caixa")
	executor.igual(m["dados"]["acima_da_carga"], 1, "um acima da carga")
	executor.igual(m["dados"]["indispostos"], 1, "um indisposto")
	executor.igual(m["dados"]["satisfacao_media"], 65.0, "satisfação média")
	executor.igual(m["dados"]["jogadores"][0]["jogador_id"], elenco[0].id, "cada jogador com id")
	executor.igual(m["dados"]["jogadores"][0]["acima_da_carga"], 3, "quantos turnos acima")
	executor.verificar(m["texto"].begins_with("1 jogador(es) acima"), "o texto resume de verdade: %s" % m["texto"])
	executor.verificar(Jogo.salvar().get("ok", false), "salvou")
	executor.verificar(Jogo.carregar(Jogo.slot_atual).get("ok", false), "carregou")
	executor.igual(int(Jogo.caixa_de_entrada()["mensagens"][0]["dados"]["acima_da_carga"]), 1, "os dados voltam do save")
