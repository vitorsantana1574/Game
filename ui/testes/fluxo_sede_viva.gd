extends SceneTree
## Sede viva: pessoas certas nos corpos certos, relógio do dia, cena do café e da conversa, foco, folga e cor do clube.

const SEXOS: Array[String] = ["masculino", "feminino", "feminino", "masculino", "masculino"]
const CABELOS: Array[String] = ["cacheado", "longo_preso", "longo_solto", "curto", "raspado"]
const POSICOES: Array[String] = ["topo", "selva", "meio", "atirador", "suporte"]

var _jogo: Node
var _sede: Control
var _checks: int
var _falhas: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_jogo.saves.pasta = "user://teste_sede_viva_%d" % OS.get_process_id()
	_checar(_jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal", "slot": 0})["ok"], "cria carreira")
	await _abrir()
	_checar(_sede._cena._pronta, "arte da sala carregada")
	_checar(_sede._cena._pessoas.is_empty() and not _sede._cena.tem("tecnico"), "clube novo: sala sem ninguém")
	_checar(_sede._cena.quem_sai().is_empty() and not _sede._cena.comecar_intervalo(), "sem elenco ninguém levanta")
	_passar(1.0)
	_montar_elenco()
	await _abrir()
	_pessoas()
	_relogio()
	_intervalo()
	await _foco()
	_cores()
	await _dia_de_jogo()
	await _aos_poucos()
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	print("Sede viva: %d verificações, %d falhas." % [_checks, _falhas])
	quit(1 if _falhas else 0)


func _abrir() -> void:
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	for i: int in range(4):
		await process_frame
	_sede = current_scene


func _montar_elenco() -> void:
	var gerador: GeradorJogadores = GeradorJogadores.new(921)
	var titulares: Dictionary = {}
	for i: int in range(5):
		var jogador: Jogador = gerador.gerar({"qualidade": 56, "posicao": POSICOES[i]})
		jogador.contrato = Contrato.new()
		jogador.contrato.salario = 1500
		jogador.aparencia["sexo"] = SEXOS[i]
		jogador.aparencia["cabelo"] = CABELOS[i]
		jogador.energia = 80.0
		_jogo.carreira.organizacao.elenco.append(jogador)
		titulares[POSICOES[i]] = jogador.id
	_checar(_jogo.definir_titulares(titulares)["ok"], "escala os cinco")
	var tecnico: Tecnico = Tecnico.new()
	tecnico.id = "tecnico_teste"
	tecnico.nome = "Renato Dias"
	tecnico.aparencia = {"sexo": "masculino", "pele": "tom_3", "cabelo": "curto", "cor_cabelo": "grisalho", "biotipo": "medio_medio"}
	tecnico.contrato = Contrato.new()
	_jogo.carreira.organizacao.tecnico = tecnico
	_checar(_jogo.definir_agenda("intenso")["ok"], "agenda de treino")


func _pessoas() -> void:
	var cena: Control = _sede._cena
	var cadeiras: Array = []
	for i: int in range(5):
		var pessoa: Dictionary = cena._pessoas[POSICOES[i]]
		_checar(cena.fitas.dados["pessoas"][pessoa["corpo"]]["sexo"] == SEXOS[i], "corpo de %s em %s" % [SEXOS[i], POSICOES[i]])
		cadeiras.append(pessoa["cadeira"])
	cadeiras.sort()
	_checar(cadeiras == [0, 1, 2, 3, 4], "uma cadeira para cada um")
	_checar(cena.tem("tecnico") and cena.fitas.dados["pessoas"][cena._tecnico["corpo"]]["tecnico"], "técnico na sala")
	_checar(not cena.quem_sai().is_empty(), "alguém pode levantar")
	for fita: String in cena.fitas.dados["fitas"]:
		var dados: Dictionary = cena.fitas.dados["fitas"][fita]
		for pagina: int in range(dados["t"].size()):
			if not FileAccess.file_exists("res://assets/sprites/sede/viva/%s_%d_cor.webp" % [fita, pagina]) or not FileAccess.file_exists("res://assets/sprites/sede/viva/%s_%d_luz.webp" % [fita, pagina]):
				_checar(false, "página %d de %s existe" % [pagina, fita])
	_checar(_sede._rotulos_estacoes["topo"].text.contains(" · "), "nome e atividade de quem está no posto")


func _relogio() -> void:
	var dia: int = _jogo.resumo_carreira()["dia"]
	_passar(3.0)
	_checar(is_equal_approx(_sede._hora, 8.0) and _jogo.resumo_carreira()["dia"] == dia, "pausado, o dia não anda")
	_sede._definir_velocidade(3)
	_passar(2.0)
	_checar(_sede._hora > 12.0 and _jogo.resumo_carreira()["dia"] == dia, "o relógio anda sem mexer na lógica")
	_sede._abrir("financas")
	var hora: float = _sede._hora
	_passar(1.0)
	_checar(is_equal_approx(_sede._hora, hora), "ficha aberta segura o tempo")
	_sede._ficha.esconder()
	_sede._cena.animar = false   # sem a transição da noite
	for i: int in range(80):
		_passar(0.1)
		if _jogo.resumo_carreira()["dia"] != dia:
			break
	_checar(_jogo.resumo_carreira()["dia"] == dia + 1, "às 22h passa um dia, e só um")
	_checar(_sede._hora < 9.0, "o dia novo começa de manhã")
	var ganhou: bool = false
	for pessoa: Dictionary in _jogo.treino_do_dia():
		for turno: Dictionary in pessoa["turnos"]:
			ganhou = ganhou or not turno["ganhos"].is_empty()
	_checar(_sede._esferas.is_empty() != ganhou, "esferas só quando houve ganho de verdade")
	_sede._definir_velocidade(0)
	_sede._cena.animar = true


func _intervalo() -> void:
	var cena: Control = _sede._cena
	var etapas: PackedStringArray = []
	var anota: Callable = func(etapa: String) -> void: etapas.append(etapa)
	cena.etapa_mudou.connect(anota)
	_checar(cena.comecar_intervalo(1), "intervalo começa")
	_checar(not cena.comecar_intervalo(1), "não começa outro por cima")
	for i: int in range(700):
		cena._process(0.1)
		if cena.etapa == "trabalho":
			break
	cena.etapa_mudou.disconnect(anota)
	_checar("|".join(etapas) == "saindo|cafe|indo_a_mesa|conversa|voltando|trabalho", "levanta, toma café, conversa e volta: " + "|".join(etapas))
	_checar(cena._tecnico_sentado(), "o técnico continua na mesa depois da conversa")
	_checar(cena.comecar_intervalo(1), "pode repetir com o técnico já sentado")
	for i: int in range(220):
		cena._process(0.1)
	_checar(absf(float(cena._ator["t"]) - float(cena._mestre["t"])) < 0.3, "os dois conversam no mesmo tempo")
	cena.recomecar()
	_checar(cena.etapa == "trabalho" and not cena._tecnico_sentado(), "de manhã todos recomeçam nos lugares")


func _foco() -> void:
	_sede._botoes["selva"].pressed.emit()
	await process_frame
	_passar(2.0)
	for i: int in range(20):
		_sede._cena._process(0.1)
	_checar(_sede._foco_pessoa == "selva" and _sede._cena.aproximada() > 0.9, "tocar na pessoa aproxima a câmera")
	_checar(_sede._cena.area_livre().has_point(_sede._cena.global_position + _sede._cena.cabeca("selva") * _sede._espaco.scale), "a pessoa fica fora do painel")
	var id: String = _jogo.titulares()["selva"]
	_sede._usar_roda("folga")
	var agenda: Dictionary = _jogo.agenda()
	var amanha: int = (int(agenda["dia_da_semana"]) + 1) % 7
	for jogador: Dictionary in agenda["jogadores"]:
		if jogador["id"] == id:
			_checar(jogador["turnos"][amanha * 2] == "" and jogador["turnos"][amanha * 2 + 1] == "", "folga marcada para amanhã")
	_sede._usar_roda("conversar")
	_checar(_sede._detalhe == "convivencia_jogador", "conversar abre as opções de conversa")
	_sede._ficha.esconder()
	_passar(0.1)
	_checar(_sede._foco_pessoa.is_empty(), "fechar devolve a sala inteira")
	_sede._abrir_medidor("energia")
	_checar(_sede._detalhe_medidor.visible, "medidor abre o valor de cada um")
	_sede._abrir_medidor("energia")
	_checar(not _sede._detalhe_medidor.visible, "tocar de novo fecha")


func _cores() -> void:
	var cena: Control = _sede._cena
	cena.definir_cor(Color("#4C9DFF"))
	_checar(is_equal_approx(cena._fundo.material.get_shader_parameter("troca_uniforme"), 1.0), "outra cor repinta a sala")
	cena.definir_cor(Color.TRANSPARENT)
	_checar(is_equal_approx(cena._fundo.material.get_shader_parameter("troca_uniforme"), 0.0), "sem cor volta ao verde original")


func _dia_de_jogo() -> void:
	_jogo.carreira.dia = int(_jogo.proximo_compromisso()["dia"])
	_sede._atualizar_sede()
	var dia: int = _jogo.resumo_carreira()["dia"]
	_sede._definir_velocidade(1)
	await process_frame
	_checar(_sede._velocidade == 0 and _sede._ficha.visible, "em dia de jogo o relógio espera você decidir")
	_passar(2.0)
	_checar(_jogo.resumo_carreira()["dia"] == dia, "o dia de jogo não passa sozinho")


## Navegador: a arte entra uma imagem por quadro, atrás da sala desfocada.
func _aos_poucos() -> void:
	var cena: Control = load("res://ui/componentes/cena_sede.gd").new()
	cena.aos_poucos = true
	cena.size = Vector2(1280, 720)
	var avisos: Array[int] = [0]
	cena.montada.connect(func() -> void: avisos[0] += 1)
	root.add_child(cena)
	_checar(not cena.esta_pronta() and is_instance_valid(cena._previa), "aos poucos: começa pela sala desfocada")
	_checar(cena.cabeca("topo").is_finite() and not cena.comecar_intervalo(), "aos poucos: a tela pode perguntar antes de a arte chegar")
	for i: int in range(200):
		await process_frame
		if not is_instance_valid(cena._previa):
			break
	_checar(cena.esta_pronta() and avisos[0] == 1, "aos poucos: monta e avisa uma vez")
	_checar(not is_instance_valid(cena._previa), "aos poucos: a sala desfocada some")
	cena.queue_free()
	await process_frame


func _passar(segundos: float) -> void:
	for i: int in range(roundi(segundos / 0.1)):
		_sede._process(0.1)


func _checar(ok: bool, mensagem: String) -> bool:
	_checks += 1
	if not ok:
		_falhas += 1
		printerr("FALHA: ", mensagem)
	return ok
