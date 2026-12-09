extends SceneTree
## Verifica o encaixe por sexo e biótipo e os retratos nas fichas da sede.

const TEMA = preload("res://ui/temas/estilo.gd")
const VISUAL = preload("res://ui/componentes/estilo_liga.gd")
const BANDEIRA = preload("res://ui/componentes/bandeira_da_carreira.gd")
const DEMONSTRACOES: Dictionary = {
	"feminino": [
		["tom_2", "longo_solto", "castanho_escuro", "nenhuma", "nenhum"],
		["tom_2", "longo_preso", "preto", "nenhuma", "redondo"],
		["tom_3", "curto", "castanho_escuro", "nenhuma", "nenhum"],
		["tom_4", "cacheado", "preto", "nenhuma", "nenhum"],
		["tom_2", "longo_solto", "ruivo", "nenhuma", "redondo"],
		["tom_5", "black", "preto", "nenhuma", "nenhum"],
		["tom_6", "raspado", "preto", "nenhuma", "redondo"],
		["tom_4", "longo_preso", "preto", "nenhuma", "nenhum"],
		["tom_5", "crespo", "castanho_escuro", "nenhuma", "retangular"],
	],
	"masculino": [
		["tom_2", "curto", "castanho", "nenhuma", "nenhum"],
		["tom_3", "degrade", "preto", "nenhuma", "nenhum"],
		["tom_3", "topete", "castanho_escuro", "rala", "nenhum"],
		["tom_3", "curto", "castanho_escuro", "cavanhaque", "retangular"],
		["tom_2", "longo_preso", "castanho_escuro", "nenhuma", "nenhum"],
		["tom_5", "crespo", "preto", "cheia", "nenhum"],
		["tom_6", "black", "preto", "nenhuma", "nenhum"],
		["tom_3", "cacheado", "ruivo", "rala", "nenhum"],
		["tom_3", "raspado", "grisalho", "cheia", "retangular"],
	],
}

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
	_testar_composicao(catalogo)
	_checar(_jogo.nova_carreira({"nome": "Aurora", "dificuldade": "normal", "slot": 0})["ok"], "cria carreira")
	var bandeira: Image = Image.create(240, 208, false, Image.FORMAT_RGBA8)
	bandeira.fill(Color("#71384c"))
	_checar(_jogo.definir_bandeira(BANDEIRA.codificar(bandeira))["ok"], "define a cor do clube pela bandeira")
	var gerador: GeradorJogadores = GeradorJogadores.new(323)
	var titular: Jogador = _admitir(gerador, "Laura", "selva")
	titular.nome_real = "Laura Santos"
	var reserva: Jogador = _admitir(gerador, "Nino", "selva")
	var escala: Dictionary = {"selva": titular.id}
	for posicao: String in ["topo", "meio", "atirador", "suporte"]:
		escala[posicao] = _admitir(gerador, posicao.capitalize(), posicao).id
	_jogo.definir_titulares(escala)
	var visual_jogador: Dictionary = {
		"sexo": "feminino", "biotipo": "medio_medio", "pele": "tom_2", "cabelo": "longo_solto", "cor_cabelo": "ruivo",
		"barba": "nenhuma", "oculos": "redondo",
	}
	titular.aparencia = visual_jogador
	var tecnico: Tecnico = Tecnico.new()
	tecnico.id = "tecnico-teste"
	tecnico.nome = "Augusto Alves"
	tecnico.atributos = {"macro": 63, "conhecimento": 58, "olheiro": 76}
	tecnico.contrato = Contrato.new()
	tecnico.aparencia = {"sexo": "masculino", "biotipo": "medio_forte", "pele": "tom_2", "cabelo": "curto",
		"cor_cabelo": "grisalho", "barba": "cheia", "oculos": "retangular"}
	_jogo.carreira.organizacao.tecnico = tecnico
	change_scene_to_file("res://ui/telas/sede_carreira.tscn")
	await process_frame
	await process_frame
	var sede: Control = current_scene
	sede._botoes["selva"].pressed.emit()
	var jogador_ficha: PanelContainer = sede._ficha.find_child("RetratoPessoa", true, false) as PanelContainer
	_checar(jogador_ficha != null and _texto(sede._ficha, "Caçadora"), "estação abre a ficha da caçadora")
	if jogador_ficha:
		var corpo: TextureRect = jogador_ficha.find_child("corpo", true, false) as TextureRect
		var uniforme: ShaderMaterial = corpo.material as ShaderMaterial
		_checar(uniforme.get_shader_parameter("tingir_uniforme") and
			uniforme.get_shader_parameter("cor").x > uniforme.get_shader_parameter("cor").y,
			"retrato do clube usa a paleta da bandeira")
		_checar((corpo.texture as AtlasTexture).atlas.resource_path.ends_with("corpos_femininos.webp"),
			"ficha usa o atlas feminino para o biótipo comum")
	await _capturar("ficha-jogador")
	sede._botoes["tecnico"].pressed.emit()
	var retrato: PanelContainer = sede._ficha.find_child("RetratoPessoa", true, false) as PanelContainer
	_checar(retrato != null, "mesa mostra o retrato do técnico")
	if retrato:
		_checar(retrato.find_child("barba", true, false) != null and retrato.find_child("oculos", true, false) != null, "técnico compõe barba e armação")
		var corpo: TextureRect = retrato.find_child("corpo", true, false) as TextureRect
		_checar((corpo.texture as AtlasTexture).atlas.resource_path.ends_with("corpos_masculinos.webp"),
			"ficha do técnico usa o atlas masculino")
	await _capturar("ficha-tecnico")
	var dia_do_jogo: int = _jogo.proximo_compromisso()["dia"]
	var saude: Dictionary = SistemaTreino.estado(titular)
	saude["indisposto_ate"] = dia_do_jogo + 2
	saude["motivo"] = "Dor no punho"
	sede._proximo_jogo.pressed.emit()
	_checar(_texto(sede._ficha, "Escalação prevista"), "mostra previsão para jogo futuro")
	_checar(_texto(sede._ficha, "Nino entra no lugar de Laura"), "usa os dois nomes do contrato")
	_checar(_jogo.titulares()["selva"] == titular.id, "ler a previsão preserva os titulares")
	_jogo.carreira.dia = dia_do_jogo
	sede._atualizar_sede()
	sede._proximo_jogo.pressed.emit()
	_checar(_texto(sede._ficha, "Escalação de hoje") and _texto(sede._ficha, "Dor no punho"), "no dia do jogo mostra troca e indisposição")
	await _capturar("escalacao-prevista")
	SistemaTreino.estado(reserva)["indisposto_ate"] = dia_do_jogo
	sede._proximo_jogo.pressed.emit()
	_checar(_texto(sede._ficha, "W.O."), "mostra W.O. previsto pela lógica")
	_checar(_jogo.salvar()["ok"] and _jogo.carregar(0)["ok"], "salva e reabre carreira")
	_checar(_jogo.detalhe_jogador(titular.id)["aparencia"] == visual_jogador, "mantém o rosto da caçadora ao recarregar")
	_checar(_jogo.tecnico_atual()["aparencia"] == tecnico.aparencia, "mantém o rosto do técnico ao recarregar")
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
	grade.columns = 6
	grade.add_theme_constant_override("h_separation", 12)
	grade.add_theme_constant_override("v_separation", 10)
	quadro.add_child(grade)
	var regioes: Array[String] = []
	var partes: Array[String] = ["pele", "cabelo", "cor_cabelo", "barba", "oculos"]
	for i: int in range(catalogo["biotipo"].size()):
		for sexo: String in DEMONSTRACOES:
			var aparencia: Dictionary = {"biotipo": catalogo["biotipo"][i]["id"], "sexo": sexo}
			for indice: int in range(partes.size()):
				aparencia[partes[indice]] = DEMONSTRACOES[sexo][i][indice]
			var dados: BoxContainer = VISUAL.linha(VISUAL.painel(grade, TEMA.SUPERFICIE, TEMA.BORDA, 8), 4, true)
			var retrato: PanelContainer = _retrato.new()
			dados.add_child(retrato)
			retrato.configurar(aparencia, 124)
			var legenda: Label = VISUAL.rotulo(dados, "%s\n%s" % [catalogo["biotipo"][i]["nome"], sexo.capitalize()], TEMA.LEGENDA)
			legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var corpo: TextureRect = retrato.find_child("corpo", true, false) as TextureRect
			var base: AtlasTexture = corpo.texture
			var mascara: Texture2D = corpo.material.get_shader_parameter("mascara")
			regioes.append("%s:%s" % [base.atlas.resource_path, base.region])
			_checar(base.region.size == Vector2(414, 414) and base.atlas.resource_path.ends_with("corpos_%ss.webp" % sexo)
				and mascara.resource_path.ends_with("mascaras_%ss.webp" % sexo), "biótipo usa o busto e a máscara de " + sexo)
	_checar(regioes.size() == 18 and regioes.all(func(regiao: String) -> bool: return regioes.count(regiao) == 1),
		"dezoito retratos usam regiões distintas")
	await _capturar("galeria-pessoas")
	for i: int in range(18):
		var atual: PanelContainer = grade.get_child(i).get_child(0).get_child(0) as PanelContainer
		var aparencia: Dictionary = {"biotipo": catalogo["biotipo"][floori(float(i) / 2.0)]["id"], "cabelo": "curto",
			"sexo": "feminino" if i % 2 == 0 else "masculino", "pele": "tom_6" if i % 2 == 0 else "tom_1"}
		atual.configurar(aparencia, 124)
	await _capturar("tons-extremos")
	tela.queue_free()
	await process_frame


func _testar_composicao(catalogo: Dictionary) -> void:
	var retrato: PanelContainer = _retrato.new()
	var aparencia: Dictionary = {"sexo": "masculino", "biotipo": "medio_medio", "pele": "tom_2", "cor_cabelo": "castanho"}
	var vazios: Dictionary = {"cabelo": "careca", "barba": "nenhuma", "oculos": "nenhum"}
	for parte: String in vazios:
		var regioes: Array[Rect2] = []
		for opcao: Dictionary in catalogo[parte]:
			aparencia[parte] = opcao["id"]
			retrato.configurar(aparencia, 90)
			var camada: TextureRect = retrato.find_child(parte, true, false) as TextureRect
			if opcao["id"] == vazios[parte]:
				_checar(camada == null, parte + " respeita opção sem peça")
				continue
			_checar(camada != null, "exibe " + opcao["id"])
			if camada:
				regioes.append((camada.texture as AtlasTexture).region)
		_checar(regioes.size() == catalogo[parte].size() - 1 and
			regioes.all(func(regiao: Rect2) -> bool: return regioes.count(regiao) == 1),
			parte + " usa uma região distinta por peça")
		aparencia[parte] = vazios[parte]
	aparencia.merge({"sexo": "feminino", "barba": "cheia", "cabelo": "cacheado", "oculos": "redondo"}, true)
	retrato.configurar(aparencia, 90)
	_checar(retrato.find_child("barba", true, false) == null and retrato.find_child("cabelo", true, false) != null
		and retrato.find_child("oculos", true, false) != null, "ficha feminina conserva acessórios, mesmo se receber barba de dados antigos")
	retrato.configurar({}, 90)
	_checar(retrato.get_child_count() == 1 and retrato.find_child("corpo", true, false) != null,
		"reconfiguração limpa as camadas e mantém um retrato de reserva")
	retrato.free()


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
