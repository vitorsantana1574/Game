extends Node
## Memória visual da carreira aberta. As propostas pendentes vêm de Jogo.

signal mudou

var mensagens: Array[Dictionary]
var _lidos: Dictionary
var _sequencia: int


static func instalar(arvore: SceneTree) -> Node:
	var raiz: Window = arvore.root
	if raiz.has_meta("avisos_elenco"):
		return raiz.get_meta("avisos_elenco")
	var instancia: Node = load("res://ui/componentes/avisos_elenco.gd").new()
	raiz.set_meta("avisos_elenco", instancia)
	instancia.ligar_sinais()
	raiz.add_child.call_deferred(instancia)
	return instancia


func ligar_sinais() -> void:
	Eventos.carreira_iniciada.connect(_limpar)
	Eventos.carreira_carregada.connect(_limpar)
	Eventos.indisposicao.connect(func(id: String, nome: String, dias: int, motivo: String) -> void:
		var duracao: String = "1 dia" if dias == 1 else "%d dias" % dias
		_registrar(nome + " está indisposto", "%s · Afastamento de %s." % [motivo, duracao], "agenda", id, true))
	Eventos.resumo_semana.connect(func(resumo: Dictionary) -> void:
		var data: String = Calendario.data(resumo["dia"])["texto"]
		_registrar("Resumo da semana", data, "agenda", "", false, resumo["jogadores"]))
	Eventos.pede_para_sair.connect(func(id: String, nome: String) -> void:
		_registrar(nome + " pediu para sair", "Abra a ficha para conversar sobre a situação no elenco.", "conversa", id, true))
	Eventos.pede_vaga.connect(func(id: String, nome: String, posicao: String) -> void:
		_registrar(nome + " pediu uma vaga de titular", "Posição: %s." % posicao.capitalize(), "conversa", id, true))
	Eventos.promessa_cumprida.connect(func(id: String, nome: String) -> void:
		_registrar("Promessa cumprida para " + nome, "O prazo da promessa de tempo de jogo terminou.", "conversa", id))
	Eventos.promessa_quebrada.connect(func(id: String, nome: String) -> void:
		_registrar("Promessa quebrada para " + nome, "O tempo de jogo prometido não foi cumprido.", "conversa", id, true))
	Eventos.maestria_mudou_de_faixa.connect(func(id: String, nome: String, campeao: String, faixa: String) -> void:
		var campeao_nome: String = Jogo.detalhe_campeao(campeao).get("nome", campeao)
		_registrar("%s mudou de faixa com %s" % [nome, campeao_nome], "Nova faixa: %s." % faixa, "campeoes", id))
	Eventos.tecnico_voltou_do_treino.connect(func(atributo: String, valor: int) -> void:
		_registrar("O técnico voltou do treino", "%s agora está em %d." % [atributo.capitalize(), valor], "tecnico"))
	Eventos.proposta_recebida.connect(func(_proposta: Dictionary) -> void: mudou.emit())
	Eventos.proposta_expirou.connect(func(p: Dictionary) -> void:
		_registrar("Proposta por %s expirou" % p["apelido"], "O prazo para responder terminou.", "", "", false, [], "propostas"))
	Eventos.jogador_vendido.connect(func(p: Dictionary) -> void:
		_registrar("%s foi vendido" % p["apelido"], "Destino: %s." % p["time"]["nome"], "", "", false, [], "propostas"))


func listar() -> Array[Dictionary]:
	var itens: Array[Dictionary] = []
	for proposta: Dictionary in Jogo.listar_propostas():
		itens.append({"id": "proposta:" + str(proposta["id"]), "tipo": "propostas",
			"titulo": "%s quer contratar %s" % [proposta["time"]["nome"], proposta["apelido"]],
			"texto": "Proposta pela multa" if proposta["pela_multa"] else "Proposta de transferência",
			"acao": "", "alvo": "", "atencao": true, "proposta": proposta})
	itens.append_array(mensagens)
	return itens


func lido(id: String) -> bool:
	return _lidos.has(id)


func ler(id: String) -> void:
	if not lido(id):
		_lidos[id] = true
		mudou.emit()


func total_novos() -> int:
	var total: int = 0
	for item: Dictionary in listar():
		if not lido(item["id"]):
			total += 1
	return total


func _registrar(titulo: String, texto: String, acao: String, alvo: String = "", atencao: bool = false,
		resumo: Array = [], tipo: String = "elenco") -> void:
	_sequencia += 1
	mensagens.push_front({"id": "aviso:%d" % _sequencia, "titulo": titulo, "texto": texto,
		"tipo": tipo, "acao": acao, "alvo": alvo, "atencao": atencao, "resumo": resumo.duplicate(true)})
	mudou.emit()


func _limpar(_resumo: Dictionary) -> void:
	mensagens.clear()
	_lidos.clear()
	_sequencia = 0
	mudou.emit()
