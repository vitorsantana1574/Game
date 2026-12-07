extends SceneTree
## Com XDG_DATA_HOME isolado, valida as preferências e a aplicação do tema.

const Estilo = preload("res://ui/temas/estilo.gd")
const Movimento = preload("res://ui/temas/movimento.gd")

var _falhas: int
var _verificacoes: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var jogo: Node = root.get_node("Jogo")
	jogo.saves.pasta = "user://teste_base_visual_%d" % OS.get_process_id()
	var anterior: ConfigFile = ConfigFile.new()
	var existe: bool = anterior.load(Movimento.ARQUIVO) == OK
	change_scene_to_file("res://ui/telas/tela_inicial.tscn")
	await process_frame
	await process_frame
	var menu: Control = current_scene
	var opcoes: Button = _botao(menu, "Opções")
	_checar(opcoes != null, "menu dá acesso às opções")
	if opcoes:
		opcoes.pressed.emit()
		await process_frame
		var reducao: CheckButton = _botao(menu, "Reduzir animações") as CheckButton
		_checar(reducao != null, "controle de redução de movimento")
		if reducao:
			reducao.button_pressed = true
		_checar(Movimento.reduzido(), "redução é persistida")
		var volume: HSlider = menu.find_child("Volume_efeitos", true, false) as HSlider
		_checar(volume != null, "controle de efeitos")
		if volume:
			volume.value = 0.0
		_checar(AudioServer.is_bus_mute(AudioServer.get_bus_index("Efeitos")), "volume zero silencia efeitos")
		if volume:
			volume.value = 0.65
		_checar(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Efeitos")), "efeitos retornam")
		_checar(menu.find_child("Volume_geral", true, false) != null and menu.find_child("Volume_musica", true, false) != null, "três controles de volume")
		var config: ConfigFile = ConfigFile.new()
		config.load(Movimento.ARQUIVO)
		_checar(is_equal_approx(config.get_value("audio", "efeitos", -1.0), 0.65), "volume persiste em arquivo")
		await _capturar("opcoes")
	var competicao: Theme = Estilo.criar(true)
	_checar(competicao.get_font("font", "TituloTela") is FontVariation, "título usa fonte do sistema")
	_checar(competicao.default_font.get_string_size("222", HORIZONTAL_ALIGNMENT_LEFT, -1, 24) ==
		competicao.default_font.get_string_size("999", HORIZONTAL_ALIGNMENT_LEFT, -1, 24), "dígitos de mesma largura")
	var alvo: Control = Control.new()
	root.add_child(alvo)
	var animacao: Tween = Movimento.entrada(alvo, Movimento.PAINEL, Vector2(30, 30))
	_checar(alvo.scale == Vector2.ONE, "redução mantém a posição e a escala")
	await animacao.finished
	_checar(is_equal_approx(alvo.modulate.a, 1.0), "esmaecimento chega a opacidade total")
	alvo.queue_free()
	_checar(jogo.nova_carreira({"nome": "Rift Beta", "dificuldade": "normal", "slot": 0})["ok"], "carreira de teste")
	await process_frame
	await process_frame
	var sede: Control = current_scene
	if _checar(sede.scene_file_path.ends_with("sede_carreira.tscn"), "transição à sede"):
		sede._proximo_jogo.pressed.emit()
		await _capturar("sede")
		var acesso: Button = _botao(sede, "Abrir Liga")
		_checar(acesso != null, "base visual preserva a entrada da Liga")
		if acesso:
			acesso.pressed.emit()
			await _capturar("liga")
	jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(jogo.saves.pasta))
	if existe:
		anterior.save(Movimento.ARQUIVO)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Movimento.ARQUIVO))
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
	print("Base visual: %d verificações, %d falhas." % [_verificacoes, _falhas])
	quit(1 if _falhas else 0)


func _botao(no: Node, texto: String) -> Button:
	if no is Button and no.text == texto:
		return no
	for filho: Node in no.get_children():
		var encontrado: Button = _botao(filho, texto)
		if encontrado:
			return encontrado
	return null


func _capturar(nome: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	await create_timer(0.65).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(args[0].path_join(nome + ".png"))


func _checar(condicao: bool, mensagem: String) -> bool:
	_verificacoes += 1
	if not condicao:
		_falhas += 1
		printerr("FALHA: ", mensagem)
	return condicao
