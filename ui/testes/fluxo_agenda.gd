extends SceneTree
## Exercita a Agenda com a lógica real e uma carreira isolada.

var _jogo: Node
var _agenda: Control
var _checks: int
var _falhas: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_jogo.saves.pasta = "user://teste_agenda_%d" % OS.get_process_id()
	_checar(_jogo.nova_carreira({"nome": "Aurora Beta", "dificuldade": "normal", "slot": 0})["ok"], "cria carreira")
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await _quadros()
	var sede: Control = current_scene
	sede._proximo_jogo.pressed.emit()
	_botao(sede, "Agenda semanal").pressed.emit()
	_agenda = sede.get_node_or_null("Agenda")
	_checar(_agenda != null and _texto(_agenda, "Elenco vazio"), "abre pela sede e mostra estado sem elenco")
	_botao(_agenda, "Voltar à sede").pressed.emit()
	await _quadros()
	var gerador: GeradorJogadores = GeradorJogadores.new(1217)
	for posicao: String in ["topo", "meio", "atirador"]:
		var jogador: Jogador = gerador.gerar({"qualidade": 52, "posicao": posicao})
		jogador.contrato = Contrato.new()
		_jogo.carreira.organizacao.elenco.append(jogador)
	var jogadores: Array = _jogo.agenda()["jogadores"]
	_jogo.carreira.dia = int(_jogo.proximo_compromisso()["dia"])
	_botao(sede, "Agenda semanal").pressed.emit()
	_agenda = sede.get_node("Agenda")
	await _quadros()
	_checar(_texto(_agenda, "Agenda vazia."), "avisa sobre semana vazia")
	_checar(_texto(_agenda, "Jogo oficial"), "marca a data do jogo")
	_checar(_opcoes("ModeloAgenda").item_count == 4, "oculta modelo sem técnico")
	_checar(_texto(_agenda, "Agenda aplicada"), "mostra previsão da agenda salva")
	for i: int in range(14):
		_checar(_opcoes("Turno%d" % i) != null, "turno %d" % i)
	var dia_antes: int = _jogo.resumo_carreira()["dia"]
	_selecionar(_opcoes("Turno0"), 1)
	_checar(_jogo.agenda()["jogadores"][0]["turnos"][0] == "", "rascunho não altera a agenda")
	_checar(_botao(_agenda, "Voltar à sede").disabled, "preserva rascunho até salvar ou descartar")
	_checar(_texto(_agenda, "Prévia do rascunho") and not _texto(_agenda, "Agenda aplicada"), "mostra a previsão do rascunho")
	_checar(_jogo.resumo_carreira()["dia"] == dia_antes, "prévia não avança o dia")
	await _capturar("agenda-previa")
	_botao(_agenda, "Descartar").pressed.emit()
	_checar(_opcoes("Turno0").get_selected_metadata() == "", "descartar restaura o turno")
	_selecionar(_opcoes("Turno0"), 1)
	var atividade: String = _opcoes("Turno0").get_selected_metadata()
	_botao(_agenda, "Salvar turnos").pressed.emit()
	_checar(_jogo.agenda()["jogadores"][0]["turnos"][0] == atividade, "grava pelo contrato")
	_botao(_agenda, "Copiar para…").pressed.emit()
	await _quadros()
	var dialogo: ConfirmationDialog
	for filho: Node in _agenda.get_children():
		if filho is ConfirmationDialog:
			dialogo = filho
	if _checar(dialogo != null and dialogo.get_ok_button().disabled, "cópia pede confirmação e destino"):
		var alvos: Array[Node] = dialogo.find_children("*", "CheckBox", true, false)
		for alvo: CheckBox in alvos:
			alvo.button_pressed = true
		dialogo.confirmed.emit()
		_checar(_jogo.agenda()["jogadores"][1]["turnos"][0] == atividade and
			_jogo.agenda()["jogadores"][2]["turnos"][0] == atividade, "cópia para dois jogadores")
	_selecionar(_opcoes("ModeloAgenda"), 2)
	var id_modelo: String = _opcoes("ModeloAgenda").get_selected_metadata()
	_checar(_texto(_agenda, "Prévia do rascunho") and _jogo.agenda()["modelo"] != id_modelo, "modelo é previsto sem aplicar")
	_botao(_agenda, "Aplicar modelo").pressed.emit()
	_checar(_jogo.agenda()["modelo"] == id_modelo, "aplica modelo")
	_checar(_jogo.agenda()["jogadores"][0]["turnos"][0] == atividade, "modelo preserva agenda individual")
	_botao(_agenda, "Voltar ao modelo").pressed.emit()
	_checar(not _jogo.agenda()["jogadores"][0]["proprios"], "volta ao modelo da equipe")
	var ids: Dictionary = _jogo.carreira.organizacao.elenco.front().dominio_campeoes
	_checar(ids.size() >= 2, "jogador tem dois campeões disponíveis")
	_escolher_campeao(_opcoes("X1Principal"), ids.keys()[0])
	_escolher_campeao(_opcoes("X1Secundario"), ids.keys()[0])
	_botao(_agenda, "Salvar X1").pressed.emit()
	_checar(_texto(_agenda, "Escolha dois campeões diferentes."), "exibe o erro de validação vindo do contrato")
	_escolher_campeao(_opcoes("X1Secundario"), ids.keys()[1])
	_botao(_agenda, "Salvar X1").pressed.emit()
	_checar(_jogo.agenda()["jogadores"][0]["x1_principal"] == ids.keys()[0] and
		_jogo.agenda()["jogadores"][0]["x1_secundario"] == ids.keys()[1], "grava duas escolhas válidas")
	_selecionar(_opcoes("JogadorAgenda"), 1)
	_checar(_opcoes("JogadorAgenda").get_selected_metadata() == jogadores[1]["id"], "troca jogador da grade")
	await _capturar("agenda")
	_botao(_agenda, "Voltar à sede").pressed.emit()
	_checar(sede._agenda_visual == null and sede._espaco.visible, "volta ao quadro")
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
	print("Agenda semanal: %d verificações, %d falhas." % [_checks, _falhas])
	quit(1 if _falhas else 0)


func _quadros() -> void:
	await process_frame
	await process_frame


func _capturar(nome: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	_checar(root.get_texture().get_image().save_png(args[0].path_join(nome + ".png")) == OK, "registra captura de " + nome)
	await create_timer(0.5).timeout


func _opcoes(nome: String) -> OptionButton:
	return _agenda.find_child(nome, true, false) as OptionButton


func _escolher_campeao(seletor: OptionButton, id: Variant) -> void:
	for i: int in range(seletor.item_count):
		if seletor.get_item_metadata(i) == id:
			_selecionar(seletor, i)
			return


func _selecionar(seletor: OptionButton, indice: int) -> void:
	seletor.select(indice)
	seletor.item_selected.emit(indice)


func _texto(no: Node, texto: String) -> bool:
	if no is Label and no.text.contains(texto) and no.is_visible_in_tree():
		return true
	for filho: Node in no.get_children():
		if _texto(filho, texto):
			return true
	return false


func _botao(no: Node, texto: String) -> Button:
	if no is Button and no.text == texto:
		return no
	for filho: Node in no.get_children():
		var resultado: Button = _botao(filho, texto)
		if resultado:
			return resultado
	return null


func _checar(ok: bool, mensagem: String) -> bool:
	_checks += 1
	if not ok:
		_falhas += 1
		printerr("FALHA: ", mensagem)
	return ok
