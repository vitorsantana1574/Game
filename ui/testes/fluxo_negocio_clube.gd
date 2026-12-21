extends SceneTree
## Exercita os atalhos da sede, as decisões e os dados públicos das telas de gestão.

const CAMINHO_SEDE: String = "res://ui/telas/sede_carreira.tscn"
const ATLAS: String = "res://assets/sprites/mundial/trofeu_mundial_giro_0.webp"
const HOLOGRAMA: String = "res://assets/sprites/mundial/arena_mundial_holograma.webp"

var _jogo: Node
var _sede: Control
var _total: int
var _falhas: int


func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	_jogo = root.get_node("Jogo")
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	var preparar_mundial: bool = argumentos.has("preparar-web-mundial")
	var preparar_web: bool = argumentos.has("preparar-web") or preparar_mundial
	if not preparar_web:
		_jogo.saves.pasta = "user://teste_negocios_%d" % OS.get_process_id()
	_checagem(_jogo.nova_carreira({"nome": "Aurora", "slot": 0, "dificuldade": "normal"})["ok"], "cria carreira")
	_preparar_carreira()
	if preparar_web:
		if preparar_mundial:
			var carreira: Carreira = _jogo.carreira
			carreira.dia = 295
			SistemaMundial.montar(carreira, Organizacao.ID_JOGADOR, 1)
		_checagem(_jogo.salvar()["ok"], "grava a carreira de validação Web")
		quit(0 if _falhas == 0 else 1)
		return
	change_scene_to_file(CAMINHO_SEDE)
	await process_frame
	await process_frame
	_sede = current_scene
	_checagem(not ResourceLoader.has_cached(ATLAS) and not ResourceLoader.has_cached(HOLOGRAMA),
		"a sede ainda não carregou os atlas do Mundial")
	_checagem(_sede._comunidade.text.contains("12,4 mil fãs"), "comunidade na sede")
	_checagem(_sede._propostas_patrocinio.visible, "alerta de propostas no topo")
	_sede._abrir("tecnico")
	_checagem(_texto(_sede._ficha, "Acima de 60"), "limiar do cansaço")
	_checagem(_texto(_sede._ficha, "Rendimento %d%%" % int(_jogo.tecnico_atual()["rendimento"])), "rendimento público")
	await _capturar("tecnico")
	_clicar(_botao(_sede._ficha, "Mandar de férias"), "abre confirmação de férias")
	if is_instance_valid(_sede._confirmacao):
		_checagem(_sede._confirmacao.dialog_text.contains("salário"), "confirma impacto sobre salário")
		_sede._confirmacao.confirmed.emit()
	await process_frame
	_checagem(not _jogo.tecnico_atual()["ferias"].is_empty(), "registra férias via botão")
	var treino: Button = _botao(_sede._ficha, "Treinar técnico")
	_checagem(treino != null and treino.disabled, "curso fica desativado de férias")
	_checagem(_sede._legendas["tecnico"].text.contains("De férias"), "selo na sede")
	_checagem(_jogo.iniciar_draft({"primeira_escolha": true})["ok"], "abre dados do draft")
	var draft: Control = (load("res://ui/telas/tela_draft.tscn") as PackedScene).instantiate()
	root.add_child(draft)
	await process_frame
	_checagem(draft._meta_leitura.text.contains("De férias"), "selo no draft")
	var cartoes: Dictionary = draft._cartoes
	_checagem(not cartoes.is_empty(), "o draft desenha os campeões")
	if not cartoes.is_empty():
		var fichas: Array = _jogo.listar_campeoes()
		_checagem(str(cartoes[fichas[0]["id"]].tooltip_text).contains("Palpite")
			and str(cartoes[fichas[1]["id"]].tooltip_text).contains("Confirmado")
			and str(cartoes[fichas[2]["id"]].tooltip_text).contains("Estável")
			and str(cartoes[fichas[3]["id"]].tooltip_text).contains("Sem leitura do meta"),
			"os cartões distinguem palpite, uso, estabilidade e campeão sem leitura")
	await _capturar("draft")
	draft.queue_free()
	_jogo.encerrar_draft()
	await process_frame
	_sede._abrir("calendario")
	_checagem(_sede._ficha.find_child("CartaoBootcamp", true, false) != null, "bootcamp na sede durante a janela")
	_sede._abrir_agenda()
	var agenda: Control = _sede._agenda_visual
	_checagem(_texto(agenda, "Energia cheia"), "agenda mostra benefícios")
	await _capturar("bootcamp")
	var saldo: int = int(_jogo.resumo_carreira()["dinheiro"])
	var custo: int = int(_jogo.bootcamp()["custo"])
	_clicar(_botao(agenda, "Começar bootcamp"), "inicia bootcamp pela agenda")
	await process_frame
	_checagem(int(_jogo.resumo_carreira()["dinheiro"]) == saldo - custo, "cobra o custo real")
	_checagem(_texto(agenda, "Dia 1 de 7"), "agenda mostra andamento")
	_checagem(_texto(agenda, "· Bootcamp"), "marca o período na semana")
	_sede._fechar_agenda()
	_sede._abrir_caixa(_id_aviso("patrocinio_propostas"))
	_clicar(_botao(_sede._caixa_visual, "Ver propostas de patrocínio"), "aviso abre o painel financeiro")
	await process_frame
	var patrocinio: Control = _sede._vida_visual
	if patrocinio:
		_checagem(_texto(patrocinio, "Melhor mensal") and _texto(patrocinio, "Melhor bônus"), "compara as propostas")
		await _capturar("patrocinio")
		_clicar(_botao(patrocinio, "Assinar"), "abre confirmação de patrocínio")
		var dialogo: ConfirmationDialog = _dialogo(patrocinio)
		if dialogo:
			dialogo.confirmed.emit()
		await process_frame
		_checagem(not _jogo.patrocinio()["atual"].is_empty(), "assina o contrato")
		_checagem(_texto(patrocinio, "Romper contrato") or _botao(patrocinio, "Romper contrato") != null, "painel atualiza contrato ativo")
		_sede._fechar_vida()
	_sede._abrir_caixa(_id_aviso("evento"))
	var caixa: Control = _sede._caixa_visual
	await process_frame
	_checagem(_texto(caixa, "Responda até"), "convite exibe prazo")
	await _capturar("convite")
	var fas: int = int(_jogo.resumo_carreira()["fas"])
	_clicar(caixa.find_child("OpcaoConvite_aceitar", true, false) as Button, "aceita convite pela caixa")
	_checagem(_texto(caixa, "Convite respondido"), "exibe recibo")
	_checagem(int(_jogo.resumo_carreira()["fas"]) > fas, "efeito sobre fãs aplicado")
	_sede._fechar_caixa()
	_sede._abrir_vida("memoria")
	_checagem(_texto(_sede._vida_visual, "este mês") and _texto(_sede._vida_visual, "mil fãs"), "memória exibe total e variação")
	await _capturar("fas")
	_sede._fechar_vida()
	await _checar_mundial()
	_jogo.saves.excluir(0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_jogo.saves.pasta))
	await process_frame
	print("Negócios do clube: %d verificações, %d falhas." % [_total, _falhas])
	quit(1 if _falhas > 0 else 0)


func _preparar_carreira() -> void:
	var carreira: Carreira = _jogo.carreira
	carreira.dia = 160
	carreira.organizacao.dinheiro = 140000
	carreira.organizacao.reputacao = 40
	var gerador: GeradorJogadores = GeradorJogadores.new(24, carreira.contador_jogadores)
	for posicao: String in Jogador.POSICOES:
		var jogador: Jogador = gerador.gerar({"qualidade": 63, "posicao": posicao})
		jogador.contrato = Contrato.new()
		jogador.contrato.dia_fim = 360
		carreira.organizacao.elenco.append(jogador)
		carreira.organizacao.titulares[posicao] = jogador.id
	carreira.contador_jogadores = gerador.contador()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var perfil: Organizacao = Organizacao.new()
	perfil.perfil = "estavel"
	var tecnico: Tecnico = GeradorRivais.criar_tecnico(carreira, perfil, rng)
	tecnico.cansaco = 76
	tecnico.contrato.dia_fim = 360
	carreira.organizacao.tecnico = tecnico
	var clube: Dictionary = SistemaClube.estado(carreira)
	clube["fas"] = 12400.0
	clube["fas_mes"] = 12060.0
	var fichas: Array = _jogo.listar_campeoes()
	var leituras: Dictionary = SistemaMeta.estado(carreira)["leituras"]
	leituras[fichas[0]["id"]] = {"leitura": "alta", "fonte": "tecnico"}
	leituras[fichas[1]["id"]] = {"leitura": "baixa", "fonte": "uso"}
	leituras[fichas[2]["id"]] = {"leitura": "estavel", "fonte": "tecnico"}
	var avisos: Array[Dictionary] = []
	SistemaPatrocinio.gerar_propostas(carreira, avisos)
	_jogo._emitir_avisos(avisos)
	SistemaEventosClube.criar(carreira, rng, "exibicao")


func _checar_mundial() -> void:
	var carreira: Carreira = _jogo.carreira
	carreira.dia = 295
	SistemaMundial.montar(carreira, Organizacao.ID_JOGADOR, 1)
	_sede._abrir_mundial()
	_checagem(ResourceLoader.has_cached(ATLAS) and ResourceLoader.has_cached(HOLOGRAMA),
		"atlas só passam a existir após abrir o Mundial")
	_sede._fechar_mundial()
	await process_frame
	await process_frame
	_checagem(not ResourceLoader.has_cached(ATLAS) and not ResourceLoader.has_cached(HOLOGRAMA), "fechar o Mundial libera seus atlas")
	_sede._abrir_cerimonia({"ano": 1, "campeao": {"id": "estrangeiro_teste", "sigla": "ALB",
		"nome": "Albatrozes", "cor": "#fc8a61"}, "campeao_regiao": "Nordhal"})
	var cerimonia: Control = _sede._cerimonia
	var escudo: Control = cerimonia.find_child("EscudoCampeao", true, false) as Control
	_checagem(escudo != null and escudo.sigla == "ALB", "cerimônia usa escudo curvo com a sigla do campeão")
	var trofeu: TextureRect = cerimonia.find_child("TrofeuEmAltaResolucao", true, false) as TextureRect
	_checagem(trofeu != null and trofeu.texture.get_width() >= 864, "cerimônia usa o render de alta resolução")
	_checagem(not ResourceLoader.has_cached(ATLAS), "a cerimônia não carrega o giro")
	await _capturar("cerimonia")
	_sede._fechar_cerimonia()


func _id_aviso(tipo: String) -> String:
	for aviso: Dictionary in _jogo.caixa_de_entrada()["mensagens"]:
		if aviso["tipo"] == tipo:
			return str(aviso["id"])
	return ""


func _texto(pai: Node, trecho: String) -> bool:
	if pai == null:
		return false
	return pai.find_children("*", "Label", true, false).any(func(no: Label) -> bool: return no.text.contains(trecho))


func _botao(pai: Node, inicio: String) -> Button:
	for no: Node in pai.find_children("*", "Button", true, false):
		if no.text.begins_with(inicio) and no.is_visible_in_tree():
			return no as Button
	return null


func _clicar(botao: Button, descricao: String) -> void:
	if _checagem(botao != null and not botao.disabled, descricao):
		botao.pressed.emit()


func _dialogo(pai: Node) -> ConfirmationDialog:
	var dialogos: Array[Node] = pai.find_children("*", "ConfirmationDialog", true, false)
	return dialogos.front() as ConfirmationDialog if not dialogos.is_empty() else null


func _checagem(ok: bool, descricao: String) -> bool:
	_total += 1
	if not ok:
		_falhas += 1
		printerr("FALHA: ", descricao)
	return ok


func _capturar(nome: String) -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	if DisplayServer.get_name() == "headless" or argumentos.is_empty():
		return
	await create_timer(0.65).timeout
	await RenderingServer.frame_post_draw
	var imagem: Image = root.get_texture().get_image()
	_checagem(imagem.save_png(argumentos[0].path_join(nome + ".png")) == OK, "captura " + nome)
