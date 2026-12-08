extends SceneTree
## Verifica os retratos reais do jogador e do técnico e registra a galeria dos nove biótipos.

const TEMA = preload("res://ui/temas/estilo.gd")
const VISUAL = preload("res://ui/componentes/estilo_liga.gd")

var _jogo: Node
var _retrato: Script
var _checagens: int
var _falhas: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	_retrato = load("res://ui/componentes/retrato_pessoa.gd")
	_jogo.saves.pasta = "user://teste_retratos_%d" % OS.get_process_id()
	var catalogo: Dictionary = _jogo.catalogo_aparencia()
	await _galeria(catalogo)
	_checar(_jogo.nova_carreira({"nome": "Aurora", "dificuldade": "normal", "slot": 0})["ok"], "cria carreira")
	var gerador: GeradorJogadores = GeradorJogadores.new(323)
	var titular: Jogador = _admitir(gerador, "Ícaro", "topo")
	var reserva: Jogador = _admitir(gerador, "Nino", "topo")
	var escala: Dictionary = {"topo": titular.id}
	for posicao: String in ["selva", "meio", "atirador", "suporte"]:
		escala[posicao] = _admitir(gerador, posicao.capitalize(), posicao).id
	_jogo.definir_titulares(escala)
	var visual_jogador: Dictionary = {
		"biotipo": "alto_magro", "pele": "tom_4", "cabelo": "topete", "cor_cabelo": "preto",
		"barba": "nenhuma", "oculos": "nenhum",
	}
	titular.aparencia = visual_jogador
	var tecnico: Tecnico = Tecnico.new()
	tecnico.id = "tecnico-teste"
	tecnico.nome = "Augusto Alves"
	tecnico.atributos = {"macro": 63, "conhecimento": 58, "olheiro": 76}
	tecnico.contrato = Contrato.new()
	tecnico.aparencia = {"biotipo": "medio_forte", "pele": "tom_2", "cabelo": "curto",
		"cor_cabelo": "grisalho", "barba": "cheia", "oculos": "retangular"}
	_jogo.carreira.organizacao.tecnico = tecnico
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await process_frame
	await process_frame
	var sede: Control = current_scene
	sede._botoes["topo"].pressed.emit()
	_checar(sede._ficha.find_child("RetratoPessoa", true, false) != null, "estação abre a ficha com o retrato do titular")
	await _capturar("ficha-jogador")
	sede._botoes["tecnico"].pressed.emit()
	var retrato: PanelContainer = sede._ficha.find_child("RetratoPessoa", true, false) as PanelContainer
	_checar(retrato != null, "mesa mostra o retrato do técnico")
	if retrato:
		_checar(retrato.find_child("barba", true, false) != null and retrato.find_child("oculos", true, false) != null, "técnico compõe barba e armação")
	await _capturar("ficha-tecnico")
	var dia_do_jogo: int = _jogo.proximo_compromisso()["dia"]
	var saude: Dictionary = SistemaTreino.estado(titular)
	saude["indisposto_ate"] = dia_do_jogo + 2
	saude["motivo"] = "Dor no punho"
	sede._proximo_jogo.pressed.emit()
	_checar(_texto(sede._ficha, "Escalação prevista"), "mostra previsão para jogo futuro")
	_checar(_texto(sede._ficha, "Nino entra no lugar de Ícaro"), "usa os dois nomes do contrato")
	_checar(_jogo.titulares()["topo"] == titular.id, "ler a previsão preserva os titulares")
	_jogo.carreira.dia = dia_do_jogo
	sede._atualizar_sede()
	sede._proximo_jogo.pressed.emit()
	_checar(_texto(sede._ficha, "Escalação de hoje") and _texto(sede._ficha, "Dor no punho"), "no dia do jogo mostra troca e indisposição")
	await _capturar("escalacao-prevista")
	SistemaTreino.estado(reserva)["indisposto_ate"] = dia_do_jogo
	sede._proximo_jogo.pressed.emit()
	_checar(_texto(sede._ficha, "W.O."), "mostra W.O. previsto pela lógica")
	_checar(_jogo.salvar()["ok"] and _jogo.carregar(0)["ok"], "salva e reabre carreira")
	_checar(_jogo.detalhe_jogador(titular.id)["aparencia"] == visual_jogador, "mantém o rosto ao recarregar")
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	if DisplayServer.get_name() != "headless":
		await create_timer(1.0).timeout
	print("Retratos e escalação: %d verificações, %d falhas." % [_checagens, _falhas])
	quit(1 if _falhas else 0)


func _galeria(catalogo: Dictionary) -> void:
	var tela: ColorRect = ColorRect.new()
	tela.theme = TEMA.criar()
	tela.color = TEMA.FUNDO
	root.add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro: CenterContainer = CenterContainer.new()
	tela.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var quadro: BoxContainer = VISUAL.linha(centro, 16, true)
	VISUAL.rotulo(quadro, "Retratos da sede", TEMA.TITULO)
	var grade: GridContainer = GridContainer.new()
	grade.columns = 3
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 10)
	quadro.add_child(grade)
	var regioes: Array[Rect2] = []
	for i: int in range(catalogo["biotipo"].size()):
		var aparencia: Dictionary = {}
		for parte: String in catalogo:
			var opcoes: Array = catalogo[parte]
			aparencia[parte] = opcoes[i % opcoes.size()]["id"]
		var dados: BoxContainer = VISUAL.linha(VISUAL.painel(grade, TEMA.SUPERFICIE, TEMA.BORDA, 8), 4, true)
		var retrato: PanelContainer = _retrato.new()
		dados.add_child(retrato)
		retrato.configurar(aparencia, 124)
		var legenda: Label = VISUAL.rotulo(dados, catalogo["biotipo"][i]["nome"], TEMA.LEGENDA)
		legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var base: AtlasTexture = retrato.get_child(0).get_child(0).texture
		regioes.append(base.region)
		_checar(retrato.get_child(0).get_child_count() >= 1, "biótipo tem render: " + aparencia["biotipo"])
	_checar(regioes.size() == 9 and regioes.all(func(regiao: Rect2) -> bool: return regioes.count(regiao) == 1),
		"nove biótipos usam nove regiões distintas")
	await _capturar("galeria-pessoas")
	tela.queue_free()
	await process_frame


func _admitir(gerador: GeradorJogadores, apelido: String, posicao: String) -> Jogador:
	var jogador: Jogador = gerador.gerar({"qualidade": 57, "posicao": posicao})
	jogador.apelido = apelido
	jogador.contrato = Contrato.new()
	_jogo.carreira.organizacao.elenco.append(jogador)
	return jogador


func _capturar(nome: String) -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or args.is_empty():
		return
	await create_timer(0.72).timeout
	await RenderingServer.frame_post_draw
	var destino: String = args[0].path_join(nome + ".png")
	_checar(root.get_texture().get_image().save_png(destino) == OK, "grava " + nome)


func _texto(no: Node, trecho: String) -> bool:
	for filho: Node in no.find_children("*", "Label", true, false):
		if filho.text.contains(trecho) and filho.is_visible_in_tree():
			return true
	return false


func _checar(condicao: bool, mensagem: String) -> void:
	_checagens += 1
	if not condicao:
		_falhas += 1
		printerr("FALHA: ", mensagem)
