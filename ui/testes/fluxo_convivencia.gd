extends SceneTree
## Testa a convivência na sede, usando as ações reais em uma carreira isolada.

var _jogo: Node
var _sede: Control
var _checks: int
var _falhas: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_jogo.saves.pasta = "user://teste_convivencia_%d" % OS.get_process_id()
	_checar(_jogo.nova_carreira({"nome": "Aurora Beta", "dificuldade": "normal", "slot": 0})["ok"], "cria carreira")
	var gerador: GeradorJogadores = GeradorJogadores.new(117)
	var titular: Jogador = _jogador_teste(gerador, "Aster")
	var reserva: Jogador = _jogador_teste(gerador, "Caju")
	_checar(_jogo.definir_titulares({"topo": titular.id})["ok"], "escala o titular de teste")
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await process_frame
	await process_frame
	_sede = current_scene
	_sede._botoes["topo"].pressed.emit()
	_apertar("Convivência")
	_checar(_localizar_botao(_sede._ficha, "Prometer tempo de jogo") == null, "titular não tem opção de promessa")
	_apertar("Cobrar")
	_checar(_sede._aviso.text == "Cobrança registrada." and _estado(titular.id)["pode_conversar_em"] > 0, "cobrança inicia intervalo")
	_checar(_localizar_botao(_sede._ficha, "Elogiar").disabled, "intervalo bloqueia próxima conversa")
	_sede._rotulo_equipe.pressed.emit()
	var nome_reserva: String = "%s · Nível %d" % [reserva.apelido, _jogo.detalhe_jogador(reserva.id)["nivel_geral"]]
	_apertar(nome_reserva)
	_apertar("Convivência")
	_checar(_localizar_botao(_sede._ficha, "Prometer tempo de jogo") != null, "reserva pode receber promessa")
	_sede._aviso.hide()
	await _capturar("convivencia")
	_apertar("Prometer tempo de jogo")
	_checar(_estado(reserva.id)["promessa_ate"] > 0, "grava a promessa")
	_checar(_localizar_botao(_sede._ficha, "Prometer tempo de jogo") == null, "não oferece segunda promessa")
	_apertar("Nomear capitão")
	_cancelar()
	_checar(not _estado(reserva.id)["capitao"], "cancelar preserva capitania")
	_apertar("Nomear capitão")
	_confirmar()
	_checar(_estado(reserva.id)["capitao"], "nomeia capitão")
	_apertar("Retirar da capitania")
	_confirmar()
	_checar(not _estado(reserva.id)["capitao"], "retira da capitania")
	var caixa: int = _jogo.resumo_carreira()["dinheiro"]
	_apertar("Dar prêmio")
	_confirmar()
	_checar(_sede._aviso.text == "Informe um valor positivo.", "exibe a validação de prêmio da lógica")
	var input: SpinBox = _sede._ficha.find_child("ValorPremio", true, false) as SpinBox
	input.value = 180
	_apertar("Dar prêmio")
	_confirmar()
	_checar(_jogo.resumo_carreira()["dinheiro"] == caixa - 180, "prêmio debita valor confirmado")
	_checar(not _estado(reserva.id)["premio_disponivel"], "prêmio do mês fica indisponível")
	_sede._rotulo_equipe.pressed.emit()
	var custo: int = _jogo.agenda()["confraternizacao"]["custo"]
	var evento: String = "Confraternizar · %s" % _sede._reais(custo)
	_apertar(evento)
	_checar(_sede._confirmacao.dialog_text.contains(_sede._reais(custo)), "exibe o custo real antes de confirmar")
	_cancelar()
	_checar(_jogo.resumo_carreira()["dinheiro"] == caixa - 180, "cancelamento mantém caixa")
	_apertar(evento)
	_confirmar()
	var depois: int = _jogo.resumo_carreira()["dinheiro"]
	_checar(depois == caixa - 180 - custo and _sede._aviso.text == "Confraternização realizada.", "lógica aplica o custo exibido")
	_checar(_localizar_botao(_sede._ficha, evento).disabled, "bloqueia o evento repetido")
	checar_caixa_insuficiente(reserva)
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	if DisplayServer.get_name() != "headless":
		await create_timer(0.5).timeout
	print("Convivência: %d verificações, %d falhas." % [_checks, _falhas])
	quit(1 if _falhas else 0)


func _jogador_teste(gerador: GeradorJogadores, apelido: String) -> Jogador:
	var jogador: Jogador = gerador.gerar({"qualidade": 56, "posicao": "topo"})
	jogador.apelido = apelido
	jogador.contrato = Contrato.new()
	jogador.contrato.salario = 1800
	_jogo.carreira.organizacao.elenco.append(jogador)
	return jogador


func _estado(id: String) -> Dictionary:
	return _jogo.detalhe_jogador(id)["convivencia"]


func checar_caixa_insuficiente(jogador: Jogador) -> void:
	_jogo.carreira.dia = 32
	_jogo.carreira.organizacao.dinheiro = 0
	_sede._rotulo_equipe.pressed.emit()
	var custo: int = _jogo.agenda()["confraternizacao"]["custo"]
	_checar(_estado(jogador.id)["premio_disponivel"], "carreira avançou para outro mês")
	_checar(_localizar_botao(_sede._ficha, "Confraternizar · %s" % _sede._reais(custo)).disabled, "sem caixa não abre a confirmação")


func _confirmar() -> void:
	if _checar(is_instance_valid(_sede._confirmacao), "abre confirmação"):
		_sede._confirmacao.confirmed.emit()


func _cancelar() -> void:
	if _checar(is_instance_valid(_sede._confirmacao), "abre opção de cancelar"):
		_sede._confirmacao.canceled.emit()


func _apertar(texto: String) -> void:
	var botao: Button = _localizar_botao(_sede._ficha, texto)
	if _checar(is_instance_valid(botao) and not botao.disabled, "acessa " + texto):
		botao.pressed.emit()


func _localizar_botao(pai: Node, texto: String) -> Button:
	for no: Node in pai.find_children("*", "Button", true, false):
		if no.text == texto:
			return no
	return null


func _capturar(nome: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	_checar(root.get_texture().get_image().save_png(args[0].path_join(nome + ".png")) == OK, "registra captura")


func _checar(ok: bool, mensagem: String) -> bool:
	_checks += 1
	if not ok:
		_falhas += 1
		printerr("FALHA: ", mensagem)
	return ok
