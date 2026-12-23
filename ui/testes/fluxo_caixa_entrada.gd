extends SceneTree
## Exercita a caixa da carreira, as propostas e o destino das mensagens do elenco.

var _jogo: Node
var _sede: Control
var _caixa: Control
var _checks: int
var _falhas: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	var eventos: Node = root.get_node("Eventos")
	_jogo.saves.pasta = "user://teste_caixa_%d" % OS.get_process_id()
	_check(_jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal", "slot": 0})["ok"], "carreira de teste")
	var gerador: GeradorJogadores = GeradorJogadores.new(712)
	var jogador: Jogador = gerador.gerar({"qualidade": 56, "posicao": "atirador"})
	jogador.apelido = "Peds"
	jogador.aparencia["sexo"] = "feminino"
	jogador.contrato = Contrato.new()
	jogador.contrato.salario = 2500
	jogador.contrato.multa_rescisoria = 20000
	_jogo.carreira.organizacao.elenco.append(jogador)
	var titular: Jogador = gerador.gerar({"qualidade": 54, "posicao": "meio"})
	titular.apelido = "Nino"
	titular.contrato = Contrato.new()
	_jogo.carreira.organizacao.elenco.append(titular)
	_jogo.definir_titulares({"meio": titular.id})
	var turnos: Array = []
	turnos.resize(14)
	turnos.fill("")
	turnos[0] = "analise"
	_jogo.definir_agenda(null, {titular.id: turnos})
	var rival: String = str(_jogo.carreira.rivais.keys()[0])
	var outro_rival: String = str(_jogo.carreira.rivais.keys()[1])
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await _quadros()
	_sede = current_scene
	_check(_sede._botao_caixa.text == "Caixa de entrada", "contagem inicial vazia")
	_sede._proximo_jogo.pressed.emit()
	await _quadros()
	_check(not _sede._cena.area_livre().intersects(_sede._ficha.painel.get_global_rect()) or not _sede._ficha.lateral,
		"painel lateral não cobre a sede")
	_check(_sede._evento_rodape.visible == _sede._ficha.lateral, "avanço no rodapé nas janelas largas")
	_check(_sede._rotulos_estacoes["meio"].text.begins_with("Nino ·"), "estação exibe jogador e atividade real do turno")
	eventos.pede_vaga.emit(jogador.id, jogador.apelido, "atirador")
	eventos.pede_para_sair.emit(jogador.id, jogador.apelido)
	eventos.indisposicao.emit(jogador.id, jogador.apelido, 2, "Dor no punho")
	eventos.promessa_cumprida.emit(jogador.id, jogador.apelido)
	eventos.promessa_quebrada.emit(jogador.id, jogador.apelido)
	var campeao: Dictionary = _jogo.listar_campeoes().front()
	eventos.maestria_mudou_de_faixa.emit(jogador.id, jogador.apelido, campeao["id"], "Main")
	eventos.tecnico_voltou_do_treino.emit("macro", 71)
	eventos.resumo_semana.emit({"dia": 7, "jogadores": [{"id": jogador.id, "apelido": jogador.apelido,
		"energia": 71, "satisfacao": 57, "carga": 6, "indisposto": true, "motivo": "Dor no punho"}]})
	_ofertar("multa", outro_rival, jogador.id, true)
	_ofertar("normal", rival, jogador.id, false)
	_sede._proximo_jogo.pressed.emit()
	await _quadros()
	_check(_sede._botao_caixa.text.ends_with("10"), "o contador inclui avisos e propostas já registradas")
	_check(_botao(_sede._ficha, "Peds pede uma vaga de titular") == null, "quadro destaca só as primeiras prioridades")
	await _capturar("sede")
	if DisplayServer.get_name() == "headless":
		_sede._botao_caixa.pressed.emit()
	else:
		var ponto: Vector2 = _sede._botao_caixa.get_global_rect().get_center()
		for pressionado: bool in [true, false]:
			var evento: InputEventMouseButton = InputEventMouseButton.new()
			evento.button_index = MOUSE_BUTTON_LEFT
			evento.position = ponto
			evento.global_position = ponto
			evento.pressed = pressionado
			root.push_input(evento, true)
	await _quadros()
	_caixa = _sede._caixa_visual
	_check(_caixa != null and not _sede._espaco.visible, "caixa cobre a navegação da sede")
	_check(_botao(_caixa, "Recusar") != null, "proposta comum pode ser recusada")
	await _capturar("entrada")
	_clicar(_caixa, "Recusar")
	_check(_caixa._confirmacao != null, "recusa abre confirmação")
	_caixa._confirmacao.canceled.emit()
	_check(_jogo.listar_propostas().size() == 2, "cancelar não responde a proposta")
	_clicar(_caixa, "Recusar")
	_caixa._confirmacao.confirmed.emit()
	_check(_jogo.listar_propostas().size() == 1, "recusa chega à lógica")
	_check(_texto(_caixa, "Proposta recusada."), "mostra mensagem devolvida")
	_clicar(_caixa, "Propostas")
	_caixa._selecionar(_mensagem("proposta:multa")["id"])
	_check(_botao(_caixa, "Recusar") == null and _texto(_caixa, "O rival pagou a multa"), "pela multa só aceitar ou igualar")
	_clicar(_caixa, "Igualar salário · R$ 3.400")
	_caixa._confirmacao.confirmed.emit()
	_check(_jogo.listar_propostas().is_empty() and jogador.contrato.salario == 3400, "igualação atualiza salário")
	_clicar(_caixa, "Elenco")
	_check(_texto(_caixa, "Energia 71") and _texto(_caixa, "Dor no punho"), "cartão mostra os dados recebidos do resumo semanal")
	_clicar(_caixa, "Abrir agenda")
	_check(_sede._agenda_visual != null, "aviso leva à Agenda")
	_clicar(_sede._agenda_visual, "Voltar à sede")
	await _quadros()
	_sede._botao_caixa.pressed.emit()
	await _quadros()
	_caixa = _sede._caixa_visual
	var pedido: Button = _botao(_caixa, "Não lido · Peds pede uma vaga de titular")
	_check(pedido != null, "pedido de titularidade mantém marca de não lido")
	if pedido:
		pedido.pressed.emit()
		_clicar(_caixa, "Abrir conversa")
		_check(_sede._alvo == "equipe" and _sede._detalhe == "convivencia_jogador", "pedido leva à ficha de Convivência")
		_check(_jogo.conversar(jogador.id, "elogiar")["ok"] and _mensagem("vaga:" + jogador.id)["respondida"],
			"conversa responde ao pedido na caixa")
	_ofertar("vencida", rival, jogador.id, false)
	_sede._abrir_caixa(_mensagem("proposta:vencida")["id"])
	_caixa = _sede._caixa_visual
	_clicar(_caixa, "Recusar")
	_jogo.carreira.propostas.clear()
	_caixa._confirmacao.confirmed.emit()
	_check(_texto(_caixa, "Esta proposta não existe mais."), "trata erro se a proposta já saiu")
	_clicar(_caixa, "Voltar à sede")
	await _quadros()
	_check(_sede._espaco.visible, "voltar restaura a sede")
	var antes_da_venda: int = _jogo.resumo_carreira()["dinheiro"]
	_ofertar("aceitar", rival, jogador.id, false, 16000)
	_sede._abrir_caixa(_mensagem("proposta:aceitar")["id"])
	_caixa = _sede._caixa_visual
	_clicar(_caixa, "Aceitar · R$ 20.000")
	_caixa._confirmacao.confirmed.emit()
	_check(_jogo.resumo_carreira()["dinheiro"] == antes_da_venda + 20000 and
		_jogo.carreira.organizacao.jogador_por_id(jogador.id) == null, "aceitar conclui a transferência na lógica")
	_check(_texto(_caixa, "foi vendida"), "mostra o resultado da proposta aceita no feminino")
	_clicar(_caixa, "Marcar todas como lidas")
	await _quadros()
	_check(_jogo.caixa_de_entrada()["nao_lidas"] == 0, "marca toda a caixa como lida")
	_clicar(_caixa, "Voltar à sede")
	var mensagens: int = _jogo.caixa_de_entrada()["mensagens"].size()
	_check(_jogo.salvar()["ok"] and _jogo.carregar(0)["ok"] and _jogo.caixa_de_entrada()["mensagens"].size() == mensagens,
		"recarregar mantém mensagens no save")
	_check(_jogo.caixa_de_entrada()["nao_lidas"] == 0 and _mensagem("vaga:" + jogador.id)["respondida"],
		"recarregar mantém leitura e resposta")
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	if DisplayServer.get_name() != "headless":
		await create_timer(1.1).timeout
	print("Caixa de entrada: %d verificações, %d falhas." % [_checks, _falhas])
	quit(1 if _falhas else 0)


func _ofertar(id: String, time: String, jogador: String, multa: bool, salario: int = 3400) -> void:
	_jogo.carreira.propostas.append({"id": id, "time_id": time, "jogador_id": jogador, "valor": 20000,
		"salario": salario, "pela_multa": multa, "expira_em": 6})
	for proposta: Dictionary in _jogo.listar_propostas():
		if proposta["id"] == id:
			root.get_node("Eventos").proposta_recebida.emit(proposta)
			return


func _mensagem(ref: String) -> Dictionary:
	for mensagem: Dictionary in _jogo.caixa_de_entrada()["mensagens"]:
		if mensagem["ref"] == ref:
			return mensagem
	return {}


func _quadros() -> void:
	await process_frame
	await process_frame


func _capturar(nome: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	await create_timer(0.65).timeout
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png(args[0].path_join(nome + ".png")) == OK, "captura " + nome)


func _clicar(no: Node, texto: String) -> void:
	var botao: Button = _botao(no, texto)
	if _check(botao != null and not botao.disabled, "botão " + texto):
		botao.pressed.emit()


func _botao(no: Node, texto: String) -> Button:
	for filho: Node in no.find_children("*", "Button", true, false):
		if filho.text == texto or filho.accessibility_name == texto:
			return filho
	return null


func _texto(no: Node, texto: String) -> bool:
	for filho: Node in no.find_children("*", "Label", true, false):
		if filho.text.contains(texto) and filho.is_visible_in_tree():
			return true
	return false


func _check(condicao: bool, descricao: String) -> bool:
	_checks += 1
	if not condicao:
		_falhas += 1
		printerr("FALHA: ", descricao)
	return condicao
