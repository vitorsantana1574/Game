extends SceneTree
## Teste de interface com perfil isolado (comando e casos no registro da etapa).
## As carreiras deste roteiro usam uma pasta temporária de saves.

const SEDE: String = "res://ui/telas/sede_carreira.tscn"
const Tabela = preload("res://ui/componentes/classificacao_liga.gd")
const RODADAS_ESTRESSE: int = 40

var _jogo: Node
var _checagens: int
var _falhas: int
var _pasta: String


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_pasta = "user://teste_interface_liga_%d" % OS.get_process_id()
	_jogo.saves.pasta = _pasta
	root.size = Vector2i(1920, 1080)
	await _oficial_manual()
	await _oficial_automatico_sem_elenco()
	await _escalar_reserva()
	await _modo_treino()
	await _fase_de_pontos()
	await _estresse()
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_pasta))
	print("Interface da liga: %d verificações, %d falhas." % [_checagens, _falhas])
	quit(1 if _falhas else 0)


func _nova_carreira(semente: int, elenco: int) -> void:
	seed(semente)
	_confere(_jogo.nova_carreira({"nome": "Vale Rift Beta", "dificuldade": "normal", "slot": 0})["ok"],
		"carreira %d disponível" % semente)
	var titulares: Dictionary = {}
	var gerador: GeradorJogadores = GeradorJogadores.new(semente)
	for i: int in range(elenco):
		var posicao: String = SimuladorPartida.POSICOES[i]
		var pessoa: Jogador = gerador.gerar({"qualidade": 55, "posicao": posicao})
		pessoa.contrato = Contrato.new()
		pessoa.contrato.multa_rescisoria = 99000000
		_jogo.carreira.organizacao.elenco.append(pessoa)
		titulares[posicao] = pessoa.id
	_confere(_jogo.definir_titulares(titulares)["ok"], "escalação de teste")


func _abrir_sede() -> Control:
	change_scene_to_file(SEDE)
	await _quadros()
	return current_scene


func _oficial_manual() -> void:
	_nova_carreira(31, 5)
	var sede: Control = await _abrir_sede()
	_confere(sede._proximo_jogo.text.begins_with("Próximo jogo"), "cabeçalho mostra a partida futura")
	_confere(sede._proximo_jogo.text.contains(_jogo.proximo_compromisso()["adversario"]["nome"]), "rival no cabeçalho")
	if DisplayServer.get_name() == "headless":
		sede._proximo_jogo.pressed.emit()
	else:
		# Usa o caminho real de entrada do mouse no teste gráfico.
		var origem: Vector2 = sede._proximo_jogo.get_global_rect().get_center()
		_clicar(origem)
	await _quadros()
	_confere(sede._ficha.visible and sede._alvo == "calendario", "cabeçalho abre o quadro da temporada")
	var dia_oficial: int = int(_jogo.proximo_compromisso()["dia"])
	for i: int in range(10):
		if _jogo.proximo_compromisso().get("hoje", false):
			break
		_pressionar(sede, "Avançar até o próximo evento")
		await _quadros()
	var hoje: Dictionary = _jogo.proximo_compromisso()
	_confere(hoje.get("hoje", false) and _jogo.resumo_carreira()["dia"] == dia_oficial,
		"avanço para no dia da primeira rodada")
	_confere(_quantidade_jogos() == 0, "a rodada não é jogada ao chegar")
	_confere(_botao(sede, "Ir ao draft") != null and _botao(sede, "Jogar no automático") != null,
		"as duas escolhas aparecem")
	await _quadros()
	var acoes: Rect2 = _botao(sede, "Jogar no automático").get_global_rect()
	_confere(sede._ficha._rolagem.get_global_rect().has_point(acoes.get_center()),
		"automático alcançável sem rolagem ao chegar à rodada")
	await _capturar("dia-de-jogo")
	_pressionar(sede, "Ir ao draft")
	var escolhe: bool = hoje.get("escolhe_lado", "") == "jogador"
	if escolhe:
		_pressionar(sede, "Vermelho · segunda escolha")
	await _quadros()
	var draft: Control = current_scene
	if not _confere(draft.scene_file_path.ends_with("tela_draft.tscn"), "entrou no draft"):
		return
	var estado: Dictionary = _jogo.estado_draft()
	_confere(estado.get("oficial", false), "o draft foi marcado como oficial")
	_confere(estado.get("lado_jogador") == "vermelho", "lado vermelho escolhido ou determinado pelo rival")
	var rival: String = estado["times"][Draft.outro(estado["lado_jogador"])]["nome"]
	_confere(rival == hoje["adversario"]["nome"], "rival do draft vem da rodada")
	draft._delegar()
	await _quadros()
	var passos: Array = _jogo.estado_draft()["passos"]
	draft._voltar()
	await _quadros()
	sede = current_scene
	sede._proximo_jogo.pressed.emit()
	_pressionar(sede, "Retomar draft")
	await _quadros()
	draft = current_scene
	_confere(draft.scene_file_path.ends_with("tela_draft.tscn") and passos == _jogo.estado_draft()["passos"],
		"voltar à sede conserva as escolhas")
	await _capturar("draft-oficial")
	for i: int in range(20):
		var dados: Dictionary = _jogo.estado_draft()
		if dados.get("concluido", false):
			break
		_jogo.escolher_automatico_no_draft()
		await process_frame
	if not _confere(_jogo.estado_draft().get("concluido", false), "draft concluído"):
		return
	var jogar: Button = _achar(draft, "Jogar partida")
	if not _confere(jogar != null, "botão da formação"):
		return
	for i: int in range(8):
		jogar.pressed.emit()
	await _quadros()
	var partida: Control = current_scene
	_confere(partida.scene_file_path.ends_with("tela_partida.tscn") and _jogo.ultima_partida["oficial"], "entrou na partida oficial")
	_confere(_quantidade_jogos() == 1, "oito cliques registram uma única partida")
	_confere(_jogo.estado_draft().is_empty(), "o draft oficial já consumido foi encerrado")
	partida._mostrar_resultado()
	await create_timer(0.82).timeout
	_confere(partida._resultado.visible, "o replay chega à tela de resultado")
	partida._resultado.rever_partida_pedido.emit()
	_confere(_quantidade_jogos() == 1, "rever a partida não duplica o resultado")
	partida._voltar()
	await _quadros()
	sede = current_scene
	sede._proximo_jogo.pressed.emit()
	_pressionar(sede, "Ver último resultado")
	await _quadros()
	var liga: Control = sede._liga_visual
	_confere(liga != null and liga._nivel == "regional" and liga._rodada == 1, "abre o último resultado na própria liga")
	_confere(_achar(liga, "Ir para a rodada atual") != null, "atalho da rodada atual disponível")
	await _nova_tela(liga)
	await _capturar("rodadas")
	_pressionar(sede, "Classificação")
	var atualizado: Dictionary = _jogo.estado_liga()
	_confere(_linha_jogador(atualizado)["pontos"] == (5 if _jogo.ultima_partida["venceu"] else 0), "pontos de acordo com o resultado")
	var jogos: Array = atualizado["jogos"].filter(func(j: Dictionary) -> bool: return j["dia"] == dia_oficial and j["jogado"])
	_confere(jogos.size() == 4, "os quatro jogos da rodada constam na liga")
	_confere(_jogo.proximo_compromisso()["rodada"] == 2, "sede avança para o próximo adversário")
	await _capturar("classificacao")
	_pressionar(sede, "Nacional")
	await _quadros()
	_confere(liga._nivel == "nacional" and _rotulo(liga, "Liga Nacional") != null, "alternância de liga")
	await _layouts(sede)
	_pressionar(sede, "Voltar à sede")
	await _quadros()
	_confere(sede._ficha.is_visible_in_tree() and _botao(sede, "Abrir Liga") != null, "volta à agenda original")
	_confere(_jogo.salvar()["ok"] and _jogo.carregar(0)["ok"], "salvamento e recarga")
	sede = await _abrir_sede()
	_confere(_quantidade_jogos() == 1 and sede._proximo_jogo.text.contains(_jogo.proximo_compromisso()["adversario"]["nome"]),
		"resultado e próximo adversário sobrevivem à recarga")


func _nova_tela(liga: Control) -> void:
	var seletor: Button = liga._conteudo.find_child("SeletorRodada", true, false) as Button
	seletor.pressed.emit()
	await _quadros()
	var grade: Array[Node] = liga._caixa_janela.find_children("*", "GridContainer", true, false)
	_confere(grade.size() == 1 and grade[0].get_child_count() == 14, "seletor contém as 14 rodadas")
	await _capturar("seletor-rodadas")
	var quatorze: Button = liga._caixa_janela.find_child("Rodada14", true, false) as Button
	quatorze.pressed.emit()
	_confere(liga._rodada == 14 and liga._caixa_janela == null, "atalho da grade troca a rodada e fecha")
	_achar(liga, "Ir para a rodada atual").pressed.emit()
	_confere(liga._rodada == 2, "atalho abre a rodada pendente")
	liga._selecionar_rodada(1)
	await _quadros()
	var marcas: Array[Node] = liga._conteudo.find_children("Resultado*", "Button", true, false)
	if _confere(marcas.size() == 1, "últimos jogos da ficha vêm da campanha real"):
		(marcas[0] as Button).mouse_entered.emit()
		var jogo: Dictionary = Tabela.ultimo_resultado(_jogo.estado_liga())
		var lado: String = "a" if jogo["a"]["eh_jogador"] else "b"
		var outro: String = "b" if lado == "a" else "a"
		var esperado: String = "%d – %d" % [jogo["abates"][lado], jogo["abates"][outro]]
		_confere(_rotulo(liga._cartao, esperado) != null, "cartão mostra o placar com a equipe da ficha à esquerda")
		_confere(liga._cartao.find_children("*", "TextureRect", true, false).size() == 2, "cartão contém os dois escudos")
		_confere(liga._cartao.get_global_rect().get_center().x > root.get_visible_rect().size.x * 0.65,
			"cartão fica junto aos resultados da ficha no desktop")
		await _capturar("placar-recente")
		(marcas[0] as Button).mouse_exited.emit()
		_confere(liga._cartao == null, "cartão fecha ao afastar o mouse")
	_achar(liga, "Ver equipe  ›").pressed.emit()
	_confere(_rotulo(liga._caixa_janela, "Suporte") != null, "elenco da ficha inclui os titulares reais")
	_achar(liga._caixa_janela, "Histórico").pressed.emit()
	_confere(_rotulo(liga._caixa_janela, "Nenhuma etapa concluída.") != null, "histórico vazio na primeira etapa")
	liga._fechar_janela()
	_achar(liga, "Classificação").pressed.emit()
	_achar(liga, "Regras de pontuação").pressed.emit()
	for texto: String in ["Regras de pontuação", "Vitória", "5 pontos", "Derrota", "0 pontos",
			"Quando os times empatam em pontos", "1. Confronto direto entre os times empatados",
			"2. Saldo de abates da etapa", "3. Menor duração média nas vitórias"]:
		_confere(_rotulo(liga._caixa_janela, texto) != null, "texto aprovado: " + texto)
	await _capturar("regras-pontuacao")
	liga._fechar_janela()
	for nivel: String in ["regional", "nacional"]:
		liga._trocar_nivel(nivel)
		var premio: Button = liga._conteudo.find_child("Premiacao", true, false) as Button
		premio.pressed.emit()
		var premiacao: Dictionary = _jogo.estado_liga(nivel)["premios"]
		var estilo = preload("res://ui/componentes/estilo_liga.gd")
		_confere(_rotulo(liga._caixa_janela, estilo.moeda(premiacao["campeao"])) != null and
			_rotulo(liga._caixa_janela, estilo.moeda(premiacao["vice"])) != null, "premiação de " + nivel)
		if DisplayServer.get_name() != "headless":
			await create_timer(0.63).timeout
		await _capturar("premiacao-" + nivel)
		liga._fechar_janela()
	liga._trocar_nivel("regional")
	liga._trocar_pagina("rodadas")
	liga._selecionar_rodada(1)


func _oficial_automatico_sem_elenco() -> void:
	_nova_carreira(42, 0)
	_jogo.avancar_dia(34)
	var sede: Control = await _abrir_sede()
	sede._proximo_jogo.pressed.emit()
	_pressionar(sede, "Ir ao draft")
	_confere(sede._aviso.text.contains("5 titulares") and _quantidade_jogos() == 0, "draft incompleto explica a ação necessária")
	_pressionar(sede, "Avançar dia")
	_confere(is_instance_valid(sede._confirmacao), "pular jogo pede confirmação")
	sede._confirmacao.canceled.emit()
	_confere(_jogo.proximo_compromisso()["hoje"] and _quantidade_jogos() == 0, "cancelar preserva o jogo de hoje")
	_pressionar(sede, "Jogar no automático")
	_confere(is_instance_valid(sede._confirmacao), "elenco incompleto pede confirmação no automático")
	sede._confirmacao.confirmed.emit()
	var resultado: Dictionary = Tabela.ultimo_resultado(_jogo.estado_liga())
	_confere(resultado.get("wo", false) and Tabela.resumo_jogo(resultado).contains("W.O."), "W.O. aparece na classificação")
	_confere(_quantidade_jogos() == 1, "W.O. conta uma derrota")
	await _quadros()
	var liga: Control = sede._liga_visual
	var marca: Button = _achar(liga, "D")
	if _confere(marca != null, "ficha mostra a derrota por W.O."):
		marca.mouse_entered.emit()
		_confere(_rotulo(liga._cartao, "W.O.") != null, "cartão do histórico exibe W.O.")


func _escalar_reserva() -> void:
	_nova_carreira(71, 5)
	var titulares: Dictionary = _jogo.titulares()
	titulares.erase("suporte")
	_jogo.definir_titulares(titulares)
	_jogo.avancar_dia(34)
	var sede: Control = await _abrir_sede()
	sede._proximo_jogo.pressed.emit()
	_pressionar(sede, "Jogar no automático")
	sede._confirmacao.confirmed.emit()
	var resultado: Dictionary = Tabela.ultimo_resultado(_jogo.estado_liga())
	_confere(_quantidade_jogos() == 1 and not resultado.get("wo", true),
		"automático aproveita um jogador elegível do elenco")


func _modo_treino() -> void:
	_nova_carreira(73, 5)
	var sede: Control = await _abrir_sede()
	sede._botoes["tecnico"].pressed.emit()
	_pressionar(sede, "Draft de treino")
	await _quadros()
	_confere(current_scene.scene_file_path.ends_with("tela_draft.tscn") and not _jogo.estado_draft().get("oficial", true),
		"treino antes da rodada fica disponível")
	current_scene._voltar()
	await _quadros()
	_confere(_quantidade_jogos() == 0, "sair do treino mantém classificação")


func _fase_de_pontos() -> void:
	_nova_carreira(77, 5)
	var sede: Control = await _abrir_sede()
	for rodada: int in range(1, 15):
		var compromisso: Dictionary = _jogo.proximo_compromisso()
		_jogo.avancar_dia(int(compromisso["dias_ate"]))
		sede._proximo_jogo.pressed.emit()
		_pressionar(sede, "Jogar no automático")
		await _quadros()
		if sede._liga_visual != null:
			_pressionar(sede, "Voltar à sede")
		var linha: Dictionary = _linha_jogador(_jogo.estado_liga("regional"))
		_confere(linha["jogos"] == rodada and linha["pontos"] == 5 * linha["vitorias"],
			"contagem após a rodada %d" % rodada)
		if rodada == 7:
			_confere(_jogo.salvar()["ok"] and _jogo.carregar(0)["ok"], "save e recarga no meio da etapa")
			sede = await _abrir_sede()
		await process_frame
	for nivel: String in ["regional", "nacional"]:
		var estado: Dictionary = _jogo.estado_liga(nivel)
		var jogados: Array = estado["jogos"].filter(func(jogo: Dictionary) -> bool: return jogo["jogado"])
		_confere(jogados.size() == 56, "%s registrou os 56 jogos da fase de pontos" % nivel)
	_pressionar(sede, "Abrir Liga")
	await _quadros()
	var liga: Control = sede._liga_visual
	_pressionar(sede, "Playoffs")
	_confere(_rotulo(liga, "Semifinal 1") != null and _rotulo(liga, "Final") != null, "chave de playoffs aparece após a fase de pontos")
	_confere(not liga._liga["series"].is_empty(), "chave usa as séries sorteadas no calendário")
	await _capturar("playoffs")


func _estresse() -> void:
	var testou_azul: bool = false
	for ciclo: int in range(RODADAS_ESTRESSE):
		_nova_carreira(100 + ciclo, 5)
		_jogo.avancar_dia(34)
		var sede: Control = await _abrir_sede()
		sede._proximo_jogo.pressed.emit()
		var compromisso: Dictionary = _jogo.proximo_compromisso()
		if compromisso.get("escolhe_lado") == "jogador" and not testou_azul:
			_pressionar(sede, "Ir ao draft")
			_pressionar(sede, "Azul · primeira escolha")
			await _quadros()
			_confere(_jogo.estado_draft().get("lado_jogador") == "azul", "escolha de azul confirmada no draft")
			current_scene._voltar()
			await _quadros()
			sede = current_scene
			sede._proximo_jogo.pressed.emit()
			testou_azul = true
		if ciclo % 4 == 0:
			_pressionar(sede, "Avançar até o próximo evento")
			_pressionar(sede, "Avançar até o próximo evento")
			sede._confirmacao.confirmed.emit()
			_confere(int(_jogo.resumo_carreira()["dia"]) == int(compromisso["dia"]) + 1, "avanço confirmado passa um único dia")
		else:
			var automatico: Button = _botao(sede, "Jogar no automático")
			if not _confere(automatico != null, "automático disponível"):
				continue
			for i: int in range(10):
				automatico.pressed.emit()
		_confere(_quantidade_jogos() == 1, "rodada única sob repetição")
		_confere(not _jogo.proximo_compromisso().get("hoje", true), "compromisso de hoje foi consumido")
	_confere(testou_azul, "uma das carreiras testou a escolha de lado pelo jogador")


func _layouts(sede: Control) -> void:
	for dimensao: Vector2i in [Vector2i(1280, 720), Vector2i(720, 1000), Vector2i(1920, 1080)]:
		root.size = dimensao
		await _quadros()
		var liga: Control = sede._liga_visual
		var ficha: Rect2 = liga._conteudo.get_global_rect()
		_confere(ficha.position.x >= -1 and ficha.end.x <= root.get_visible_rect().size.x + 1,
			"classificação cabe na largura em %s" % dimensao)
		var grades: Array[Node] = liga._conteudo.find_children("*", "GridContainer", true, false)
		var tabela: GridContainer = grades[0] as GridContainer if not grades.is_empty() else null
		_confere(tabela != null and tabela.get_child_count() == 63, "oito equipes e cabeçalho em %s" % dimensao)
		if dimensao == Vector2i(720, 1000):
			await _capturar("classificacao-estreita")


func _clicar(posicao: Vector2) -> void:
	for pressionado: bool in [true, false]:
		var evento: InputEventMouseButton = InputEventMouseButton.new()
		evento.button_index = MOUSE_BUTTON_LEFT
		evento.position = posicao
		evento.global_position = posicao
		evento.pressed = pressionado
		root.push_input(evento, true)


func _linha_jogador(liga: Dictionary) -> Dictionary:
	for linha: Dictionary in liga["tabela"]:
		if linha["time"]["eh_jogador"]:
			return linha
	return {}


func _quantidade_jogos() -> int:
	return int(_linha_jogador(_jogo.estado_liga()).get("jogos", -1))


func _pressionar(sede: Control, texto: String) -> void:
	var botao: Button = _botao(sede, texto)
	if _confere(is_instance_valid(botao) and not botao.disabled, "botão " + texto):
		botao.pressed.emit()


func _botao(sede: Control, texto: String) -> Button:
	if is_instance_valid(sede._liga_visual):
		return _achar(sede._liga_visual, texto)
	if sede._ficha.lateral:
		if texto == "Avançar dia":
			return sede._avanco_rodape
		if texto == "Avançar até o próximo evento":
			return sede._evento_rodape
	return _achar(sede._ficha.corpo, texto)


func _rotulo(no: Node, texto: String) -> Label:
	if no is Label and no.text == texto:
		return no
	for filho: Node in no.get_children():
		var achado: Label = _rotulo(filho, texto)
		if achado != null:
			return achado
	return null


func _achar(no: Node, texto: String) -> Button:
	if no is Button and no.text == texto:
		return no
	for filho: Node in no.get_children():
		var achado: Button = _achar(filho, texto)
		if achado != null:
			return achado
	return null


func _quadros() -> void:
	await process_frame
	await process_frame


func _capturar(nome: String) -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or argumentos.is_empty():
		return
	await create_timer(0.32).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(argumentos[0].path_join(nome + ".png"))


func _confere(condicao: bool, caso: String) -> bool:
	_checagens += 1
	if not condicao:
		_falhas += 1
		printerr("FALHA: ", caso)
	return condicao
