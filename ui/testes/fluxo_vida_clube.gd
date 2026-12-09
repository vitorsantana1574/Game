extends SceneTree
## Valida os caminhos reais da sede ao relatório, à memória, às notas e à coletiva.

var _jogo: Node
var _falhas: int
var _verificacoes: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_jogo.saves.pasta = "user://teste_vida_clube_%d" % OS.get_process_id()
	_checar(_jogo.nova_carreira({"nome": "Aurora", "slot": 0, "dificuldade": "normal"})["ok"], "abre carreira")
	var gerador: GeradorJogadores = GeradorJogadores.new(946)
	var escala: Dictionary = {}
	for posicao: String in ["topo", "selva", "meio", "atirador", "suporte"]:
		var jogador: Jogador = gerador.gerar({"qualidade": 59, "posicao": posicao})
		jogador.contrato = Contrato.new()
		_jogo.carreira.organizacao.elenco.append(jogador)
		escala[posicao] = jogador.id
	_jogo.definir_titulares(escala)
	var rival: Organizacao = _jogo.carreira.rivais[_jogo.proximo_compromisso()["adversario"]["id"]]
	var observado: Jogador = rival.jogador_por_id(rival.titulares["topo"])
	observado.partidas_por_campeao["orvante"] = 6
	observado.treino["jogos_campeao"] = {"orvante": [1, 1, 1, 1, 1, 1]}
	observado.dominio_campeoes["kordume"] = 95
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await process_frame
	await process_frame
	var sede: Control = current_scene
	sede._proximo_jogo.pressed.emit()
	_clicar(sede._ficha, "Relatório do olheiro")
	var tela: Control = sede._vida_visual
	var relatorio: Dictionary = _jogo.relatorio_olheiro()
	_checar(_texto(tela, relatorio["time"]["nome"]), "relatório mostra o adversário do compromisso")
	_checar(_texto(tela, relatorio["leitura"]), "relatório mostra leitura fornecida pela lógica")
	var faltantes: int = 0
	for linha: Dictionary in relatorio["jogadores"]:
		faltantes += int(linha["desconhecidos"])
		_checar(_texto(tela, linha["apelido"]), "mostra integrante observado")
	_checar(_quantidade(tela, "?") == faltantes, "só revela os campeões conhecidos pelo olheiro")
	_checar(_tem_icone(tela, "Orvante") and not _tem_icone(tela, "Kordume"), "mostra o campeão visto e preserva o Mono oculto")
	await _capturar("olheiro")
	_clicar(tela, "Abrir agenda semanal")
	_checar(sede._agenda_visual != null, "relatório abre a agenda")
	_clicar(sede._agenda_visual, "Voltar à sede")
	sede._abrir("equipe")
	_clicar(sede._ficha, "Memória do clube")
	tela = sede._vida_visual
	_checar(_texto(tela, "TORCIDA  30/100") and _texto(tela, "Em andamento"), "memória mostra torcida e etapa atuais")
	_clicar(tela, "Voltar")
	var dia: int = _jogo.proximo_compromisso()["dia"]
	_jogo.avancar_dia(dia - int(_jogo.resumo_carreira()["dia"]))
	_checar(_jogo.iniciar_draft({"primeira_escolha": true})["ok"], "abre draft oficial")
	for i: int in range(32):
		var estado: Dictionary = _jogo.estado_draft()
		if estado.get("concluido", false) or not _jogo.escolher_automatico_no_draft()["ok"]:
			break
	var retorno: Dictionary = _jogo.simular_partida_do_draft({"semente": 206})
	if not _checar(retorno.get("ok", false), "simula partida oficial"):
		_encerrar()
		return
	var partida: Dictionary = retorno["partida"]
	var resultado: Control = load("res://ui/partida/tela_resultado.gd").new()
	root.add_child(resultado)
	resultado.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resultado.preparar(partida, false)
	resultado.entrar()
	_clicar(resultado, "Notas e destaque")
	tela = resultado._vida_visual
	_checar(_texto(tela, "Destaque da partida"), "pós-jogo mostra o destaque oficial")
	for nota: Variant in partida["notas"].values():
		_checar(_texto(tela, ("%.1f" % float(nota)).replace(".", ",")), "pós-jogo mostra cada nota com vírgula")
	await _capturar("notas")
	_clicar(tela, "Coletiva de imprensa")
	tela = resultado._vida_visual
	var coletiva: Dictionary = _jogo.coletiva()
	_checar(_texto(tela, "Pergunta 1 de 2"), "abre a primeira pergunta da coletiva")
	for resposta: Dictionary in coletiva["perguntas"][0]["respostas"]:
		_checar(_texto(tela, resposta["dica"]), "mostra a dica pública da resposta")
	await _capturar("coletiva")
	_clicar(tela, "Escolher resposta")
	_checar(_texto(tela, "Pergunta 2 de 2"), "primeira resposta avança para a segunda pergunta")
	_clicar(tela, "Escolher resposta")
	_checar(_jogo.coletiva().is_empty() and resultado._vida_visual == null, "segunda resposta fecha a coletiva")
	_checar(_botao(resultado, "Coletiva de imprensa") == null, "pós-jogo retira o botão depois de responder")
	resultado.queue_free()
	await process_frame
	sede._abrir_vida("memoria")
	_checar(not _texto(sede._vida_visual, "O clube ainda não registrou recordes."), "memória passa a exibir os recordes")
	await _capturar("memoria")
	_encerrar()


func _encerrar() -> void:
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	if DisplayServer.get_name() != "headless":
		await create_timer(1.0).timeout
	print("Vida do clube: %d verificações, %d falhas." % [_verificacoes, _falhas])
	quit(1 if _falhas else 0)


func _capturar(nome: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	await process_frame
	await RenderingServer.frame_post_draw
	_checar(root.get_texture().get_image().save_png(args[0].path_join(nome + ".png")) == OK, "captura " + nome)


func _botao(no: Node, texto: String) -> Button:
	if no:
		for botao: Node in no.find_children("*", "Button", true, false):
			if botao.text == texto and botao.is_visible_in_tree() and not botao.disabled:
				return botao
	return null


func _clicar(no: Node, texto: String) -> void:
	var botao: Button = _botao(no, texto)
	if _checar(botao != null, "botão " + texto):
		botao.pressed.emit()


func _texto(no: Node, texto: String) -> bool:
	if no != null:
		for filho: Node in no.find_children("*", "Label", true, false):
			if filho.text.contains(texto) and filho.is_visible_in_tree():
				return true
	return false


func _quantidade(no: Node, texto: String) -> int:
	if no == null:
		return 0
	return no.find_children("*", "Label", true, false).filter(func(rotulo: Node) -> bool:
		return rotulo.text == texto and rotulo.is_visible_in_tree()).size()


func _tem_icone(no: Node, nome: String) -> bool:
	return no.find_children("*", "PanelContainer", true, false).any(func(painel: Node) -> bool:
		return painel.accessibility_name.begins_with(nome))


func _checar(condicao: bool, descricao: String) -> bool:
	_verificacoes += 1
	if not condicao:
		_falhas += 1
		printerr("FALHA: ", descricao)
	return condicao
