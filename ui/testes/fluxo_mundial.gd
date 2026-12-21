extends SceneTree
## Exercita as telas com um Mundial completo e a navegação nos compromissos do jogador.

var _jogo: Node
var _sede: Control
var _mundial: Control
var _checagens: int
var _falhas: int
var _md3_na_sede: bool


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_jogo.saves.pasta = "user://teste_mundial_visual_%d" % OS.get_process_id()
	_checagem(_jogo.nova_carreira({"nome": "Aurora", "slot": 0, "dificuldade": "normal"})["ok"], "cria carreira")
	_preparar_elenco()
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await process_frame
	await process_frame
	_sede = current_scene
	_checagem(not _sede._botao_mundial.visible, "atalho invisível antes de existir o Mundial")
	var carreira: Carreira = _jogo.carreira
	carreira.dia = SistemaLiga.dia_absoluto(1, 288)
	for i: int in range(12):
		if carreira.mundial != null:
			break
		_jogo.avancar_dia(1)
		while not GestaoLiga.compromisso_pendente(carreira).is_empty():
			if not _jogo.jogar_compromisso_automatico()["ok"]:
				break
	_jogo._emitir_avisos(SistemaMundial.montar(carreira, Organizacao.ID_JOGADOR, 1))
	_sede._atualizar_sede()
	_sede._proximo_jogo.pressed.emit()
	_checagem(_tem_texto(_sede._ficha, "Mundial · Fase suíça") and _tem_texto(_sede._ficha, "A definir"), "sede mostra a próxima fase antes do sorteio")
	_checagem(_botao_texto(_sede._ficha, "Relatório do olheiro") == null and _botao_texto(_sede._ficha, "Ir ao draft") == null,
		"sem ações de jogo ou olheiro até conhecer o rival")
	_sede._abrir_liga()
	_clicar(_botao_texto(_sede._liga_visual, "Mundial"), "atalho da Liga")
	_mundial = _sede._mundial_visual
	_checagem(_mundial._pagina == "geral" and _tem_texto(_mundial, "Sua equipe · Classificada"), "abre na visão geral e destaca a vaga")
	_checagem(_tem_texto(_mundial, "Prêmios por fase") and _tem_texto(_mundial, "Quem ainda está vivo"), "visão geral mostra a escada de prêmios e as regiões vivas")
	var giros: Array[Node] = _mundial.find_children("*", "TextureRect", true, false).filter(func(no: Node) -> bool:
		return no.get_script() == preload("res://ui/componentes/giro_trofeu.gd"))
	if _checagem(not giros.is_empty(), "troféu do Mundial na visão geral"):
		_conferir_giro(giros[0])
	var arenas: Array[Node] = _mundial.find_children("*", "Control", true, false).filter(func(no: Node) -> bool:
		return no.get_script() == preload("res://ui/componentes/arena_prisma.gd"))
	if _checagem(arenas.size() == 1, "palco recebe uma camada animada do holograma"):
		_checagem(arenas[0]._holograma.is_processing() == not preload("res://ui/temas/movimento.gd").reduzido(),
			"holograma respeita a configuração de movimento")
	await _capturar("geral")
	_clicar(_botao_texto(_mundial, "Abrir play-in"), "atalho do palco abre a fase atual")
	_checagem(_mundial._pagina == "play_in", "atalho exibe o play-in")
	_checagem(_contar(_mundial, "MD3") == 4 and _tem_texto(_mundial, "Grupo A") and _tem_texto(_mundial, "Grupo B"),
		"play-in mostra quatro séries MD3 de abertura e os dois grupos")
	await _capturar("play_in")
	_aba("regioes")
	for regiao: Dictionary in _jogo.regioes_mundiais():
		_checagem(_tem_texto(_mundial, regiao["nome"]) and _tem_texto(_mundial, regiao["estilo"]), "região " + str(regiao["nome"]))
	_checagem(not _tem_texto(_mundial, "Força"), "regiões não exibem a força dos times")
	await _capturar("regioes")
	var time: Dictionary = _jogo.regioes_mundiais()[1]["times"][0]
	_clicar(_mundial.find_child("Equipe_" + time["id"], true, false) as Button, "abre uma equipe estrangeira")
	_checagem(_tem_texto(_mundial, time["nome"]) and _tem_texto(_mundial, "O clube não negocia"), "ficha identifica a restrição de mercado")
	_checagem(_botao_texto(_mundial, "Comprar") == null, "ficha de estrangeiro não oferece compra")
	_clicar(_mundial.find_child("VoltarMundial", true, false) as Button, "volta à lista de regiões")
	_clicar(_mundial.find_child("VoltarMundial", true, false) as Button, "retorna à Liga")
	_checagem(_sede._liga_visual.visible and _sede._mundial_visual == null, "preserva o caminho de volta à Liga")
	_sede._fechar_liga()
	_aba_pela_sede("historico")
	_checagem(_tem_texto(_mundial, "primeiro Mundial terminar"), "histórico vazio antes da final")
	_aba("premios")
	_checagem(_tem_texto(_mundial, "R$ 350.000"), "premiação vem do contrato")
	_sede._fechar_mundial()
	_jogo.avancar_dia(SistemaLiga.dia_absoluto(1, 308) - carreira.dia)
	_sede._proximo_jogo.pressed.emit()
	var hoje: Dictionary = _jogo.proximo_compromisso()
	if not _checagem(hoje.get("hoje", false) and hoje.get("liga") == "mundial", "carreira chega ao primeiro jogo do seu Mundial"):
		quit(1)
		return
	_checagem(_tem_texto(_sede._ficha, "Fase suíça · MD1") and not _tem_texto(_sede._ficha, "Jogo 1 de até"),
		"MD1 aparece como jogo único na sede")
	_checagem(_botao_texto(_sede._ficha, "Relatório do olheiro") != null, "rival definido libera o olheiro")
	_sede._jogar_automatico(hoje)
	_mundial = _sede._mundial_visual
	_checagem(_mundial != null and _mundial._pagina == "suica", "automático do Mundial abre o resultado na fase suíça")
	_checagem(_tem_texto(_mundial, "Placar da série") and _tem_texto(_mundial, "Jogo 1"), "automático abre o placar do compromisso recém-jogado")
	_clicar(_mundial.find_child("VoltarMundial", true, false) as Button, "volta à rodada do resultado")
	_checagem(_tem_texto(_mundial, "0–0") and _contar(_mundial, "MD1") > 0, "primeira rodada agrupa pelo 0–0")
	_sede._fechar_mundial()
	_avancar_ate(312)
	_aba_pela_sede("suica")
	_clicar(_mundial.find_child("RodadaSuica3", true, false) as Button, "abre a terceira rodada")
	_checagem(_tem_texto(_mundial, "Decisiva") and _contar(_mundial, "MD3") > 0, "MD3 aparece nos confrontos decisivos")
	_checagem(_contar(_mundial, "MD1") > 0, "a mesma rodada conserva confrontos MD1")
	await _capturar("suica")
	_clicar(_botao_texto(_mundial, "Ver jogos"), "abre resultados de uma série")
	_checagem(_tem_texto(_mundial, "Placar da série") and _tem_texto(_mundial, "Jogo 1"), "detalhe mostra o placar por jogo")
	_sede._fechar_mundial()
	_avancar_ate(330)
	_checagem(_md3_na_sede, "confronto decisivo do jogador mostra MD3 e limite de três jogos na sede")
	_aba_pela_sede("mata_mata")
	_checagem(_contar(_mundial, "MD5") == 7 and _tem_texto(_mundial, "Campeão mundial"), "chave apresenta as sete séries MD5 e o campeão")
	await _capturar("mata_mata")
	_checagem(_tem_texto(_mundial, "GRANDE FINAL"), "mata-mata abre com o palco da final")
	var placar: Dictionary = _jogo.estado_mundial()["mata_mata"]["final"][0]["vitorias"]
	for lado: String in ["a", "b"]:
		var placar_lado: Label = _mundial.find_child("VitoriasFinal" + lado.to_upper(), true, false) as Label
		_checagem(placar_lado != null and placar_lado.text == str(placar[lado]), "palco da final mostra as vitórias de " + lado)
	_aba("lideres")
	var lider: Dictionary = _jogo.estado_mundial()["lideres"]["abates"][0]
	_checagem(_tem_texto(_mundial, lider["apelido"]), "líderes mostram os nomes emitidos pela lógica")
	_aba("historico")
	var resultado: Dictionary = _jogo.historico_mundial()[0]
	_checagem(_tem_texto(_mundial, "Seleção do Mundial") and _tem_texto(_mundial, "MVP do torneio")
		and _tem_texto(_mundial, resultado["mvp"]["apelido"]), "histórico mostra MVP e seleção")
	_checagem(_botao_texto(_mundial, resultado["campeao"]["nome"]) != null and _tem_texto(_mundial, "Sua equipe"),
		"histórico mostra campeão e campanha da sua equipe")
	await _capturar("historico")
	_sede._fechar_mundial()
	if is_instance_valid(_sede._cerimonia):
		_sede._fechar_cerimonia()
	_sede._abrir_cerimonia(resultado)
	var cerimonia: Control = _sede._cerimonia
	_checagem(cerimonia != null and _tem_texto(cerimonia, "CAMPEÃO") and _tem_texto(cerimonia, resultado["campeao"]["nome"]),
		"cerimônia mostra o campeão")
	_checagem(_tem_texto(cerimonia, "CONQUISTA DO CLUBE") == (resultado["seu_resultado"] == "campeao"),
		"conquista do clube só aparece quando a carreira vence")
	_checagem(_tem_texto(cerimonia, "Final  ·  " + resultado["campeao"]["nome"]),
		"placar da cerimônia começa pelo vencedor")
	await _capturar("cerimonia")
	_clicar(cerimonia.find_child("ContinuarCerimonia", true, false) as Button, "continua depois da cerimônia")
	_checagem(not is_instance_valid(_sede._cerimonia), "cerimônia fecha")
	var aviso: Dictionary = _jogo.caixa_de_entrada()["mensagens"].filter(func(item: Dictionary) -> bool:
		return item["tipo"] == "mundial_encerrado").front()
	_sede._abrir_caixa(aviso["id"])
	_clicar(_botao_texto(_sede._caixa_visual, "Abrir Mundial"), "notícia de encerramento abre o Mundial")
	_checagem(_sede._mundial_visual._pagina == "historico", "aviso de encerramento abre o histórico")
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	if DisplayServer.get_name() != "headless":
		await create_timer(0.9).timeout
	print("Mundial visual: %d verificações, %d falhas." % [_checagens, _falhas])
	quit(1 if _falhas else 0)


func _conferir_giro(giro: TextureRect) -> void:
	var reduzido: bool = preload("res://ui/temas/movimento.gd").reduzido()
	_checagem(giro.is_processing() == not reduzido, "troféu respeita a configuração de movimento")
	_checagem(giro.material == null and giro.texture.get_size() == Vector2(336, 448),
		"giro usa quadros nítidos e conserva a área de desenho")
	giro._atualizar_quadro(23.5 / 30.0)
	var primeiro_atlas: Texture2D = giro.texture.atlas
	_checagem(giro._quadro == 23, "giro chega ao último quadro do atlas")
	giro._atualizar_quadro(24.5 / 30.0)
	_checagem(giro._quadro == 24 and giro.texture.atlas != primeiro_atlas, "giro avança ao atlas seguinte")
	giro._atualizar_quadro(167.5 / 30.0)
	_checagem(giro._quadro == 167, "giro chega ao último ângulo renderizado")
	giro._atualizar_quadro(5.6)
	_checagem(giro._quadro == 0 and giro.texture.atlas == primeiro_atlas, "volta termina sem repetir a pose da emenda")


func _preparar_elenco() -> void:
	var carreira: Carreira = _jogo.carreira
	var gerador: GeradorJogadores = GeradorJogadores.new(24, carreira.contador_jogadores)
	for posicao: String in Jogador.POSICOES:
		var jogador: Jogador = gerador.gerar({"qualidade": 63, "posicao": posicao})
		jogador.contrato = Contrato.new()
		jogador.contrato.dia_fim = 360
		carreira.organizacao.elenco.append(jogador)
		carreira.organizacao.titulares[posicao] = jogador.id
	carreira.contador_jogadores = gerador.contador()


func _avancar_ate(dia: int) -> void:
	while int(_jogo.resumo_carreira()["dia"]) < SistemaLiga.dia_absoluto(1, dia):
		_jogo.avancar_dia(1)
		var compromisso: Dictionary = _jogo.proximo_compromisso()
		while compromisso.get("hoje", false) and compromisso["liga"] == "mundial":
			if compromisso["formato"] == "MD3" and not _md3_na_sede:
				_sede._proximo_jogo.pressed.emit()
				_md3_na_sede = _tem_texto(_sede._ficha, "Fase suíça · MD3") and _tem_texto(_sede._ficha, "de até 3")
			if not _jogo.jogar_compromisso_automatico()["ok"]:
				break
			compromisso = _jogo.proximo_compromisso()


func _aba_pela_sede(pagina: String) -> void:
	_sede._abrir_mundial(pagina)
	_mundial = _sede._mundial_visual


func _aba(pagina: String) -> void:
	_clicar(_mundial.find_child("Aba_" + pagina, true, false) as Button, "abre aba " + pagina)


func _clicar(botao: Button, descricao: String) -> void:
	if _checagem(botao != null and not botao.disabled, descricao):
		botao.pressed.emit()


func _botao_texto(pai: Node, texto: String) -> Button:
	if pai == null:
		return null
	for no: Node in pai.find_children("*", "Button", true, false):
		if no.text == texto and no.is_visible_in_tree():
			return no
	return null


func _tem_texto(pai: Node, texto: String) -> bool:
	if pai == null:
		return false
	return pai.find_children("*", "Label", true, false).any(func(no: Node) -> bool:
		return no.is_visible_in_tree() and no.text.contains(texto))


func _contar(pai: Node, texto: String) -> int:
	return pai.find_children("*", "Label", true, false).filter(func(no: Node) -> bool:
		return no.is_visible_in_tree() and no.text == texto).size()


func _checagem(ok: bool, descricao: String) -> bool:
	_checagens += 1
	if not ok:
		_falhas += 1
		printerr("FALHA: ", descricao)
	return ok


func _capturar(nome: String) -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or argumentos.is_empty():
		return
	await create_timer(1.8).timeout
	await process_frame
	await RenderingServer.frame_post_draw
	var imagem: Image = root.get_texture().get_image()
	_checagem(imagem.save_png(argumentos[0].path_join(nome + ".png")) == OK, "captura " + nome)
