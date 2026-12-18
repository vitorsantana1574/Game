class_name SistemaClube
extends RefCounted
## Vida do clube do jogador (08/12): torcida, coletiva depois do jogo, memória do clube, caixa de entrada
## e relatório do olheiro sobre um rival. Ver docs/GDD.md, seção 8.15, e o CONTRATO 2.10.
## Regras em data/config/clube.json. Tudo fica em carreira.clube (vai para o save).

const NOMES_POSICAO: Dictionary = {"topo": "topo", "selva": "caçador", "meio": "meio", "atirador": "atirador", "suporte": "suporte"}
const NOMES_POSICAO_FEMININO: Dictionary = {"topo": "topo", "selva": "caçadora", "meio": "meio", "atirador": "atiradora", "suporte": "suporte"}


## Nome da posição concordando com o sexo ("caçador" / "caçadora").
static func nome_posicao(posicao: String, sexo: String = "masculino") -> String:
	return str((NOMES_POSICAO_FEMININO if sexo == "feminino" else NOMES_POSICAO).get(posicao, posicao))


static func regras() -> Dictionary:
	return Dados.clube()


## Estado do clube, com os valores iniciais preenchidos.
static func estado(carreira: Carreira) -> Dictionary:
	var c: Dictionary = carreira.clube
	if not c.has("torcida"):
		c["torcida"] = float(regras()["torcida"]["inicial"])
		c["torcida_mes"] = c["torcida"]
	if not c.has("memoria"):
		c["memoria"] = {"recordes": {}, "ex_jogadores": [], "acessos": 0, "sequencia_atual": 0, "destaques_etapa": {}}
	if not c.has("caixa"):
		c["caixa"] = []
		c["contador_mensagens"] = 0
	if not c.has("coletiva"):
		c["coletiva"] = {}
	if not c.has("fas"):
		c["fas"] = float(regras()["fas"]["inicial"])
		c["fas_mes"] = c["fas"]
	return c


## Alvo de fãs: cresce com o quadrado da reputação, com a torcida e com a liga.
static func alvo_de_fas(carreira: Carreira) -> float:
	var r: Dictionary = regras()["fas"]
	var rep: float = carreira.organizacao.reputacao
	var torcida: float = float(estado(carreira)["torcida"])
	var liga: float = float(r["liga"].get(carreira.liga_do_time(Organizacao.ID_JOGADOR), 1.0))
	return float(r["base"]) + rep * rep * float(r["por_reputacao2"]) * (1.0 + torcida / 100.0) * liga


## Salto de fãs na hora (título, acesso, Mundial): fração dos fãs atuais.
static func salto_de_fas(carreira: Carreira, motivo: String) -> void:
	var c: Dictionary = estado(carreira)
	c["fas"] = float(c["fas"]) * (1.0 + float(regras()["fas"]["salto"].get(motivo, 0.0)))


# --- Dia a dia ---------------------------------------------------------------------------------

## Chamado no começo de cada dia: a coletiva de um dia que passou expira; no 1º dia do mês, fecha o mês.
static func processar_dia(carreira: Carreira) -> void:
	var c: Dictionary = estado(carreira)
	if not (c["coletiva"] as Dictionary).is_empty() and int(c["coletiva"]["dia"]) < carreira.dia:
		_encerrar_coletiva(carreira)
	if (carreira.dia - 1) % Dados.dias_por_mes() == 0 and carreira.dia > 1:
		fechar_mes(carreira)


## Fecha o mês: torcida muito alta sobe a reputação um pouco; muito baixa, desce. Zera a variação do mês.
static func fechar_mes(carreira: Carreira) -> void:
	var c: Dictionary = estado(carreira)
	var r: Dictionary = regras()["torcida"]
	var time: Organizacao = carreira.organizacao
	if float(c["torcida"]) >= float(r["reputacao_alta"]):
		time.reputacao = clampf(time.reputacao + float(r["reputacao_mes"]), 0.0, 100.0)
	elif float(c["torcida"]) <= float(r["reputacao_baixa"]):
		time.reputacao = clampf(time.reputacao - float(r["reputacao_mes"]), 0.0, 100.0)
	c["torcida_mes"] = c["torcida"]
	c["fas_mes"] = c["fas"]
	c["fas"] = float(c["fas"]) + (alvo_de_fas(carreira) - float(c["fas"])) * float(regras()["fas"]["aproximacao"])


static func mudar_torcida(carreira: Carreira, delta: float) -> void:
	var c: Dictionary = estado(carreira)
	var r: Dictionary = regras()["torcida"]
	c["torcida"] = clampf(float(c["torcida"]) + delta, float(r["minimo"]), float(r["maximo"]))


# --- Jogos e etapas ----------------------------------------------------------------------------

## Depois de cada jogo oficial do time do jogador (pela tela ou no automático), antes de as linhas
## de estatística saírem do resultado: torcida, sequência, recordes e coletiva.
static func jogo_do_jogador(carreira: Carreira, liga: Liga, resultado: Dictionary) -> void:
	var c: Dictionary = estado(carreira)
	var r: Dictionary = regras()["torcida"]
	var venceu: bool = resultado["vencedor"] == Organizacao.ID_JOGADOR
	mudar_torcida(carreira, float(r["vitoria"] if venceu else r["derrota"]))
	var derrotas: int = int(carreira.organizacao.convivencia.get("derrotas_seguidas", 0))
	if not venceu and derrotas > 0 and derrotas % int(r["derrotas_seguidas"]) == 0:
		mudar_torcida(carreira, float(r["derrotas_seguidas_extra"]))
	var memoria: Dictionary = c["memoria"]
	memoria["sequencia_atual"] = int(memoria["sequencia_atual"]) + 1 if venceu else 0
	var recordes: Dictionary = memoria["recordes"]
	if int(memoria["sequencia_atual"]) >= int(regras()["memoria"]["sequencia_minima"]) \
			and int(memoria["sequencia_atual"]) > int(recordes.get("sequencia", {}).get("jogos", 0)):
		recordes["sequencia"] = {"jogos": int(memoria["sequencia_atual"]), "dia": carreira.dia}
	if bool(resultado.get("wo", false)) or not resultado.has("linhas"):
		return
	var rival: String = _rival_do_resultado(resultado)
	var meus: int = int(resultado["abates"].get(Organizacao.ID_JOGADOR, 0))
	var deles: int = int(resultado["abates"].get(rival, 0))
	if venceu and meus - deles > int(recordes.get("maior_vitoria", {}).get("saldo", -1)):
		recordes["maior_vitoria"] = {"saldo": meus - deles, "abates": meus, "sofridos": deles, "rival": rival,
			"dia": carreira.dia, "ano": liga.ano, "etapa": liga.etapa, "liga": liga.nivel}
	for id: String in resultado["linhas"]:
		var linha: Dictionary = resultado["linhas"][id]
		if linha["time"] == Organizacao.ID_JOGADOR and int(linha["abates"]) > int(recordes.get("mais_abates", {}).get("abates", 0)):
			recordes["mais_abates"] = {"jogador_id": id, "apelido": linha["apelido"], "abates": int(linha["abates"]),
				"campeao": linha["campeao"], "dia": carreira.dia}
	abrir_coletiva(carreira, resultado)


## Fim de etapa do time do jogador: torcida pelo título ou vice e o destaque do clube na etapa.
static func fim_de_etapa(carreira: Carreira, liga: Liga, colocacao: int) -> void:
	var c: Dictionary = estado(carreira)
	var r: Dictionary = regras()["torcida"]
	if colocacao == 1:
		mudar_torcida(carreira, float(r["titulo"]))
		salto_de_fas(carreira, "titulo")
	elif colocacao == 2:
		mudar_torcida(carreira, float(r["vice"]))
	var melhor: Dictionary = {}
	for id: String in liga.estatisticas:
		var e: Dictionary = liga.estatisticas[id]
		if e["time"] == Organizacao.ID_JOGADOR and int(e["abates"]) > int(melhor.get("abates", -1)):
			melhor = {"jogador_id": id, "apelido": e.get("apelido", ""), "abates": int(e["abates"]), "kda": Estatisticas.kda(e)}
	c["memoria"]["destaques_etapa"]["%d-%d" % [liga.ano, liga.etapa]] = melhor


static func mudou_de_liga(carreira: Carreira, subiu: bool) -> void:
	var c: Dictionary = estado(carreira)
	mudar_torcida(carreira, float(regras()["torcida"]["acesso" if subiu else "rebaixamento"]))
	if subiu:
		c["memoria"]["acessos"] = int(c["memoria"]["acessos"]) + 1
		salto_de_fas(carreira, "acesso")


## Jogador que deixou o clube (venda, dispensa, fim de contrato, aposentadoria).
static func registrar_saida(carreira: Carreira, jogador: Jogador, motivo: String, para: String = "", valor: int = 0) -> void:
	marcar_pedidos_do_jogador(carreira, jogador.id)
	var memoria: Dictionary = estado(carreira)["memoria"]
	var lista: Array = memoria["ex_jogadores"]
	lista.push_front({"jogador_id": jogador.id, "apelido": jogador.apelido, "posicao": jogador.posicao_principal,
		"idade": jogador.idade, "motivo": motivo, "para": para, "valor": valor, "dia": carreira.dia})
	memoria["ex_jogadores"] = lista.slice(0, int(regras()["memoria"]["ex_jogadores_maximo"]))
	if motivo == "vendido" and valor > int(memoria["recordes"].get("maior_venda", {}).get("valor", 0)):
		memoria["recordes"]["maior_venda"] = {"valor": valor, "jogador_id": jogador.id, "apelido": jogador.apelido,
			"para": para, "dia": carreira.dia}


static func _rival_do_resultado(resultado: Dictionary) -> String:
	for id: String in resultado["abates"]:
		if id != Organizacao.ID_JOGADOR:
			return id
	return ""


# --- Coletiva -----------------------------------------------------------------------------------

static func abrir_coletiva(carreira: Carreira, resultado: Dictionary) -> void:
	var c: Dictionary = estado(carreira)
	var r: Dictionary = regras()["coletiva"]["perguntas"]
	var venceu: bool = resultado["vencedor"] == Organizacao.ID_JOGADOR
	var rival_id: String = _rival_do_resultado(resultado)
	var rival: Organizacao = carreira.organizacao_por_id(rival_id)
	var placar: String = "%d–%d" % [int(resultado["abates"].get(Organizacao.ID_JOGADOR, 0)), int(resultado["abates"].get(rival_id, 0))]
	var notas: Dictionary = resultado.get("notas", {})
	var meus: Array[String] = []
	for id: String in resultado["linhas"]:
		if resultado["linhas"][id]["time"] == Organizacao.ID_JOGADOR and carreira.organizacao.jogador_por_id(id) != null:
			meus.append(id)
	if meus.is_empty():
		return
	var perguntas: Array = []
	var citados: Dictionary = {}
	var base: Dictionary = {"rival": rival.nome if rival else "", "placar": placar}
	perguntas.append(_pergunta("vitoria" if venceu else "derrota", r["vitoria" if venceu else "derrota"], base))
	var destaque: String = str(resultado.get("destaque", ""))
	var tipo: String = "destaque" if meus.has(destaque) else "pior_nota"
	var citado: String = destaque
	if tipo == "pior_nota":
		meus.sort_custom(func(a: String, b: String) -> bool: return float(notas.get(a, 0.0)) < float(notas.get(b, 0.0)))
		citado = meus[0]
	var jogador: Jogador = carreira.organizacao.jogador_por_id(citado)
	var campos: Dictionary = base.duplicate()
	campos.merge(Aparencia.pronomes(jogador.sexo()))
	campos["citado"] = jogador.apelido
	campos["nota"] = _nota_texto(float(notas.get(citado, 0.0)))
	campos["posicao"] = nome_posicao(str(resultado["linhas"][citado]["posicao"]), jogador.sexo())
	perguntas.append(_pergunta(tipo, r[tipo], campos))
	citados[tipo] = citado
	c["coletiva"] = {"dia": carreira.dia, "rival": base["rival"], "placar": placar, "venceu": venceu,
		"perguntas": perguntas, "citados": citados, "respostas": {}}
	c["coletiva_nova"] = true
	mensagem(carreira, "coletiva", {}, "coletiva:%d" % carreira.dia)


static func _pergunta(id: String, modelo: Dictionary, campos: Dictionary) -> Dictionary:
	var respostas: Array = []
	for resposta: Dictionary in modelo["respostas"]:
		respostas.append({"id": resposta["id"], "tom": resposta["tom"], "texto": str(resposta["texto"]).format(campos),
			"dica": str(resposta["dica"]).format(campos)})
	return {"id": id, "texto": str(modelo["texto"]).format(campos), "respostas": respostas}


static func _nota_texto(nota: float) -> String:
	return ("%.1f" % nota).replace(".", ",")


## A coletiva de hoje para a tela ({} se não houver).
static func coletiva_publica(carreira: Carreira) -> Dictionary:
	var col: Dictionary = estado(carreira)["coletiva"]
	if col.is_empty():
		return {}
	var perguntas: Array = []
	for p: Dictionary in col["perguntas"]:
		var copia: Dictionary = p.duplicate(true)
		copia["respondida"] = str(col["respostas"].get(p["id"], ""))
		perguntas.append(copia)
	return {"dia": int(col["dia"]), "rival": col["rival"], "placar": col["placar"], "venceu": bool(col["venceu"]),
		"perguntas": perguntas, "torcida": int(round(float(estado(carreira)["torcida"]))),
		"reputacao": int(round(carreira.organizacao.reputacao))}


## Responde uma pergunta da coletiva e aplica os efeitos. {"ok": true, "coletiva": ...} ou {"erro": motivo}.
static func responder_coletiva(carreira: Carreira, pergunta_id: String, resposta_id: String) -> Dictionary:
	var c: Dictionary = estado(carreira)
	var col: Dictionary = c["coletiva"]
	if col.is_empty():
		return {"erro": "sem_coletiva"}
	if col["respostas"].has(pergunta_id):
		return {"erro": "ja_respondida"}
	var modelo: Dictionary = regras()["coletiva"]["perguntas"].get(pergunta_id, {})
	var existe: bool = col["perguntas"].any(func(p: Dictionary) -> bool: return p["id"] == pergunta_id)
	if modelo.is_empty() or not existe:
		return {"erro": "pergunta_invalida"}
	var resposta: Dictionary = {}
	for item: Dictionary in modelo["respostas"]:
		if item["id"] == resposta_id:
			resposta = item
	if resposta.is_empty():
		return {"erro": "resposta_invalida"}
	col["respostas"][pergunta_id] = resposta_id
	mudar_torcida(carreira, float(resposta.get("torcida", 0)))
	var citado: Jogador = carreira.organizacao.jogador_por_id(str(col["citados"].get(pergunta_id, "")))
	for efeito: Dictionary in resposta["efeitos"]:
		for jogador: Jogador in _alvos(carreira, str(efeito["alvo"]), citado):
			if efeito.has("satisfacao"):
				SistemaTreino.mudar_satisfacao(carreira.organizacao, jogador, float(efeito["satisfacao"]))
			if efeito.has("ego"):
				SistemaTreino.mudar_ego(carreira, jogador, float(efeito["ego"]))
			if efeito.has("lealdade"):
				SistemaTreino.mudar_lealdade(jogador, float(efeito["lealdade"]))
	if col["respostas"].size() == (col["perguntas"] as Array).size():
		_encerrar_coletiva(carreira)
	return {"ok": true, "coletiva": coletiva_publica(carreira)}


## Encerra a coletiva (respondida, pulada ou vencida): some da tela e a mensagem conta como respondida.
static func _encerrar_coletiva(carreira: Carreira) -> void:
	var c: Dictionary = estado(carreira)
	if (c["coletiva"] as Dictionary).is_empty():
		return
	marcar_ref(carreira, "coletiva:%d" % int(c["coletiva"]["dia"]))
	c["coletiva"] = {}


static func pular_coletiva(carreira: Carreira) -> bool:
	if (estado(carreira)["coletiva"] as Dictionary).is_empty():
		return false
	_encerrar_coletiva(carreira)
	return true


static func _alvos(carreira: Carreira, alvo: String, citado: Jogador) -> Array[Jogador]:
	var time: Organizacao = carreira.organizacao
	var lista: Array[Jogador] = []
	for jogador: Jogador in time.elenco:
		match alvo:
			"todos":
				lista.append(jogador)
			"outros":
				if citado == null or jogador != citado:
					lista.append(jogador)
			"citado":
				if jogador == citado:
					lista.append(jogador)
			"reservas_do_citado":
				if citado != null and jogador != citado and not time.eh_titular(jogador.id) and jogador.posicao_principal == citado.posicao_principal:
					lista.append(jogador)
			"ego_alto":
				if jogador.ego >= int(regras()["coletiva"]["ego_alto"]):
					lista.append(jogador)
	return lista


# --- Caixa de entrada --------------------------------------------------------------------------

## Cria uma mensagem a partir do modelo do tipo (clube.json, "caixa"). ref liga a mensagem a algo que
## pede resposta (proposta, coletiva), para marcá-la como respondida depois.
## Mensagem nova na caixa. jogador_id: de quem a mensagem fala (o texto concorda com o sexo da pessoa).
## dados: detalhes estruturados para a tela (ex.: o resumo da semana).
static func mensagem(carreira: Carreira, tipo: String, campos: Dictionary, ref: String = "", jogador_id: String = "",
		dados: Dictionary = {}) -> Dictionary:
	var modelos: Dictionary = regras()["caixa"]["tipos"]
	if not modelos.has(tipo):
		return {}
	campos = campos.duplicate()
	var pessoa: Jogador = carreira.pessoa(jogador_id) if not jogador_id.is_empty() else null
	var sexo: String = pessoa.sexo() if pessoa else str(campos.get("sexo", "masculino"))
	for chave: String in Aparencia.pronomes(sexo):
		if not campos.has(chave):
			campos[chave] = Aparencia.pronomes(sexo)[chave]
	var c: Dictionary = estado(carreira)
	var modelo: Dictionary = modelos[tipo]
	c["contador_mensagens"] = int(c["contador_mensagens"]) + 1
	var nova: Dictionary = {"id": "m%06d" % int(c["contador_mensagens"]), "dia": carreira.dia, "tipo": tipo,
		"categoria": modelo["categoria"], "titulo": str(modelo["titulo"]).format(campos), "texto": str(modelo["texto"]).format(campos),
		"lida": false, "pede_resposta": bool(modelo.get("pede_resposta", false)), "respondida": false, "ref": ref,
		"jogador_id": jogador_id, "dados": dados.duplicate(true)}
	var caixa: Array = c["caixa"]
	caixa.push_front(nova)
	c["caixa"] = caixa.slice(0, int(regras()["caixa"]["maximo"]))
	return nova


## Quem saiu do clube não espera mais resposta: pedido de saída, de vaga e contrato vencendo.
static func marcar_pedidos_do_jogador(carreira: Carreira, jogador_id: String) -> void:
	for prefixo: String in ["saida", "vaga", "contrato"]:
		marcar_ref(carreira, "%s:%s" % [prefixo, jogador_id])


## Marca como respondidas (e lidas) as mensagens ligadas a uma referência.
static func marcar_ref(carreira: Carreira, ref: String) -> void:
	for m: Dictionary in estado(carreira)["caixa"]:
		if m["ref"] == ref:
			m["respondida"] = true
			m["lida"] = true


static func caixa_publica(carreira: Carreira, categoria: String = "", limite: int = 100) -> Dictionary:
	var todas: Array = estado(carreira)["caixa"]
	var lista: Array[Dictionary] = []
	var nao_lidas: int = 0
	var pendentes: int = 0
	for m: Dictionary in todas:
		if not bool(m["lida"]):
			nao_lidas += 1
		if bool(m["pede_resposta"]) and not bool(m["respondida"]):
			pendentes += 1
		if (categoria.is_empty() or m["categoria"] == categoria or categoria == "pedem_resposta" and bool(m["pede_resposta"]) and not bool(m["respondida"])) and lista.size() < limite:
			var copia: Dictionary = m.duplicate(true)
			copia["dia"] = int(m["dia"])
			copia["jogador_id"] = str(m.get("jogador_id", ""))   # mensagens de saves anteriores não tinham
			copia["dados"] = m.get("dados", {})
			lista.append(copia)
	return {"mensagens": lista, "nao_lidas": nao_lidas, "pedem_resposta": pendentes}


static func marcar_lida(carreira: Carreira, id: String) -> bool:
	for m: Dictionary in estado(carreira)["caixa"]:
		if m["id"] == id:
			m["lida"] = true
			return true
	return false


static func marcar_todas_lidas(carreira: Carreira) -> void:
	for m: Dictionary in estado(carreira)["caixa"]:
		m["lida"] = true


# --- Memória do clube --------------------------------------------------------------------------

static func memoria_publica(carreira: Carreira) -> Dictionary:
	var c: Dictionary = estado(carreira)
	var memoria: Dictionary = c["memoria"]
	var time: Organizacao = carreira.organizacao
	var temporadas: Array[Dictionary] = []
	var titulos: Array[Dictionary] = []
	for h: Dictionary in time.historico:
		var item: Dictionary = {"ano": int(h["ano"]), "etapa": int(h["etapa"]), "liga": h["liga"], "posicao": int(h["posicao"]),
			"em_andamento": false, "destaque": memoria["destaques_etapa"].get("%d-%d" % [int(h["ano"]), int(h["etapa"])], {})}
		temporadas.append(item)
		if int(h["posicao"]) == 1:
			titulos.append(item)
	# Mundiais disputados: entram como "etapa 3" do ano, com a fase em que o time parou.
	var lugar: Dictionary = {"campeao": 1, "vice": 2, "semifinal": 3, "quartas": 5, "suica": 9, "play_in": 17}
	for m: Dictionary in carreira.mundiais:
		var fase: String = str(m.get("colocacao", {}).get(Organizacao.ID_JOGADOR, ""))
		if fase.is_empty():
			continue
		var item_m: Dictionary = {"ano": int(m["ano"]), "etapa": 3, "liga": "mundial", "posicao": int(lugar.get(fase, 9)), "fase": fase,
			"em_andamento": false, "destaque": {}}
		temporadas.append(item_m)
		if fase == "campeao":
			titulos.append(item_m)
	if SistemaMundial.em_andamento(carreira) and carreira.mundial.times.has(Organizacao.ID_JOGADOR):
		temporadas.append({"ano": carreira.mundial.ano, "etapa": 3, "liga": "mundial", "posicao": 0,
			"fase": str(carreira.mundial.extra["eliminados"].get(Organizacao.ID_JOGADOR, "ativo")), "em_andamento": true, "destaque": {}})
	temporadas.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["ano"] < b["ano"] or a["ano"] == b["ano"] and a["etapa"] < b["etapa"])
	var liga: Liga = carreira.ligas.get(carreira.liga_do_time(Organizacao.ID_JOGADOR))
	if liga != null and liga.fase != "encerrada":
		var posicao: int = 0
		for linha: Dictionary in SistemaLiga.tabela(liga):
			if linha["id"] == Organizacao.ID_JOGADOR:
				posicao = int(linha["posicao"])
		temporadas.append({"ano": liga.ano, "etapa": liga.etapa, "liga": liga.nivel, "posicao": posicao, "em_andamento": true, "destaque": {}})
	var recordes: Dictionary = memoria["recordes"].duplicate(true)
	# Saves de antes de 10/12 guardavam sequências de 1 ou 2 vitórias.
	if int(recordes.get("sequencia", {}).get("jogos", 0)) < int(regras()["memoria"]["sequencia_minima"]):
		recordes.erase("sequencia")
	if recordes.has("maior_vitoria"):
		recordes["maior_vitoria"]["rival"] = GestaoLiga.nome_do_time(carreira, str(recordes["maior_vitoria"]["rival"]))
	if recordes.has("maior_venda"):
		recordes["maior_venda"]["para"] = GestaoLiga.nome_do_time(carreira, str(recordes["maior_venda"]["para"]))
	for chave: String in recordes:
		for campo: String in recordes[chave]:
			if campo == "kda":
				continue
			if recordes[chave][campo] is float:
				recordes[chave][campo] = int(recordes[chave][campo])
	var ex: Array[Dictionary] = []
	for e: Dictionary in memoria["ex_jogadores"]:
		var copia: Dictionary = e.duplicate()
		for campo: String in ["idade", "valor", "dia"]:
			copia[campo] = int(e[campo])
		copia["para"] = GestaoLiga.nome_do_time(carreira, str(e["para"])) if not str(e["para"]).is_empty() else {}
		ex.append(copia)
	return {"nome": time.nome, "etapas_disputadas": time.historico.size(), "titulos": titulos, "acessos": int(memoria["acessos"]),
		"temporadas": temporadas, "recordes": recordes, "ex_jogadores": ex,
		"torcida": {"valor": int(round(float(c["torcida"]))), "variacao_mes": int(round(float(c["torcida"]) - float(c["torcida_mes"])))},
		"reputacao": int(round(time.reputacao)),
		"fas": {"valor": roundi(float(c["fas"])), "variacao_mes": roundi(float(c["fas"]) - float(c["fas_mes"]))}}


# --- Relatório do olheiro ----------------------------------------------------------------------

## O que o seu clube sabe de um rival: campeões de cada titular (vistos em jogos oficiais ou descobertos
## pelo olheiro), confiança, boa fase, banimentos que eles costumam fazer e forma recente.
## Nunca mostra o que o rival sabe de você.
static func relatorio(carreira: Carreira, time: Organizacao) -> Dictionary:
	var r: Dictionary = regras()["relatorio"]
	var tecnico: Tecnico = SistemaTecnicos.efetivo(carreira.organizacao, carreira.dia)
	var olheiro: int = int(tecnico.atributos.get("olheiro", 0)) if tecnico else 0
	var semente: int = hash([Organizacao.ID_JOGADOR, carreira.dia / 7])
	var liga: Liga = carreira.ligas.get(carreira.liga_do_time(time.id))
	if SistemaMundial.em_andamento(carreira) and carreira.mundial.times.has(time.id):
		liga = carreira.mundial   # no Mundial, o que importa é o que eles fizeram no torneio
	var catalogo: Array = Dados.campeoes()["campeoes"]
	var jogadores: Array[Dictionary] = []
	var em_boa_fase: Array[Dictionary] = []
	for posicao: String in Estatisticas.POSICOES:
		var jogador: Jogador = time.jogador_por_id(str(time.titulares.get(posicao, "")))
		if jogador == null:
			continue
		var campeoes: Array[Dictionary] = []
		var pontos: float = 0.0
		for id: String in jogador.dominio_campeoes:
			if campeoes.size() >= int(r["campeoes_por_jogador"]):
				break
			if DominioCampeoes.e_principal(int(jogador.dominio_campeoes[id])) and (ConhecimentoOlheiro.revela_favoritos(olheiro)
					or ConhecimentoOlheiro.descobre_por_acaso(olheiro, jogador, id, semente)):
				campeoes.append({"campeao": id, "nome": str(Dados.por_id(catalogo, id).get("nome", id)), "fonte": "olheiro"})
				pontos += 3.0
		var vistos: Array = jogador.partidas_por_campeao.keys()
		vistos.sort_custom(func(a: String, b: String) -> bool:
			return ConhecimentoOlheiro.partidas_efetivas(jogador, a, carreira.dia) > ConhecimentoOlheiro.partidas_efetivas(jogador, b, carreira.dia))
		for id: String in vistos:
			if campeoes.size() >= int(r["campeoes_por_jogador"]):
				break
			if campeoes.any(func(x: Dictionary) -> bool: return x["campeao"] == id):
				continue
			var efetivas: float = ConhecimentoOlheiro.partidas_efetivas(jogador, id, carreira.dia)
			if efetivas <= 0.0:
				continue
			campeoes.append({"campeao": id, "nome": str(Dados.por_id(catalogo, id).get("nome", id)), "fonte": "jogos"})
			pontos += efetivas
		var confianca: String = "alta" if pontos >= float(r["confianca_alta"]) else ("media" if pontos >= float(r["confianca_media"]) else "baixa")
		var etapa: Dictionary = Estatisticas.resumo(liga, jogador.id) if liga != null else {}
		var boa_fase: bool = not etapa.is_empty() and int(etapa["jogos"]) >= int(r["boa_fase_jogos"]) and float(etapa["nota_media"]) >= float(r["boa_fase_nota"])
		var linha: Dictionary = {"jogador_id": jogador.id, "apelido": jogador.apelido, "sexo": jogador.sexo(), "posicao": posicao, "idade": jogador.idade,
			"campeoes": campeoes, "desconhecidos": int(r["campeoes_por_jogador"]) - campeoes.size(), "confianca": confianca,
			"boa_fase": boa_fase, "nota_media": float(etapa.get("nota_media", 0.0)), "jogos_oficiais": int(jogador.partidas_por_campeao.values().reduce(func(s: int, v: Variant) -> int: return s + int(v), 0))}
		jogadores.append(linha)
		if boa_fase:
			em_boa_fase.append(linha)
	var banidos: Dictionary = {}
	var forma: Array = []
	if liga != null:
		var resultados: Array = []
		for jogo: Dictionary in liga.jogos:
			resultados.append(jogo["resultado"])
		for serie: Dictionary in liga.series:
			resultados.append_array(serie["jogos"])
		for res: Dictionary in resultados:
			for campeao: Variant in (res.get("bans", {}) as Dictionary).get(time.id, []):
				banidos[str(campeao)] = int(banidos.get(str(campeao), 0)) + 1
		forma = SistemaLiga.forma(liga).get(time.id, [])
	var lista_bans: Array[Dictionary] = []
	for id: String in banidos:
		lista_bans.append({"campeao": id, "nome": str(Dados.por_id(catalogo, id).get("nome", id)), "vezes": banidos[id]})
	lista_bans.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["vezes"] > b["vezes"] or a["vezes"] == b["vezes"] and a["campeao"] < b["campeao"])
	return {"time": GestaoLiga.nome_do_time(carreira, time.id), "olheiro": olheiro, "jogadores": jogadores,
		"banimentos": lista_bans.slice(0, int(r["banimentos"])), "forma": forma,
		"leitura": _leitura(em_boa_fase, forma)}


static func _leitura(em_boa_fase: Array[Dictionary], forma: Array) -> String:
	if not em_boa_fase.is_empty():
		em_boa_fase.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["nota_media"] > b["nota_media"])
		var melhor: Dictionary = em_boa_fase[0]
		var p: Dictionary = Aparencia.pronomes(str(melhor.get("sexo", "masculino")))
		return "%s %s (%s) é o destaque deles: nota média %s na etapa." % [p["O"], melhor["apelido"],
			nome_posicao(str(melhor["posicao"]), str(melhor.get("sexo", "masculino"))), _nota_texto(melhor["nota_media"])]
	var derrotas: int = 0
	for i: int in range(forma.size() - 1, -1, -1):
		if forma[i] != "D":
			break
		derrotas += 1
	if derrotas >= 2:
		return "Chegam de %d derrotas seguidas." % derrotas
	var vitorias: int = 0
	for i: int in range(forma.size() - 1, -1, -1):
		if forma[i] != "V":
			break
		vitorias += 1
	if vitorias >= 2:
		return "Chegam de %d vitórias seguidas." % vitorias
	return "Ainda não há um destaque claro neles."
