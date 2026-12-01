extends PanelContainer

const Tema = preload("res://ui/temas/tema_draft.gd")
const Mapa = preload("res://ui/partida/mapa_caldeira.gd")
const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const ARTE: String = "res://assets/sprites/transmissao/objetivos/"
const OBJETIVOS: Array[String] = ["torres", "hydra", "cerbero"]
const DESENHOS: Array[String] = ["torre", "hydra", "cerbero"]
const NOMES: Array = [["torre caída", "torres caídas"], ["Hydra", "Hydras"], ["Cérbero", "Cérberos"]]
const FUNDOS: Array[Color] = [Color("#26343f"), Color("#193a4d"), Color("#412e26")]
const BORDAS: Array[Color] = [Color("#697b89"), Color("#4e7b8e"), Color("#8d6551")]

var _relogio: Label
var _fila: HBoxContainer
var _nomes_times: Array[String] = []
var _abates: Array[Label] = []
var _ouros: Array[Label] = []
var _objetivos: Array[Dictionary] = []
var _equipes: Array[BoxContainer] = []
var _artes: Array[TextureRect] = []
var _titulos: Array[Label] = []
var _identidade_coral: VBoxContainer


func montar(times: Array) -> void:
	add_theme_stylebox_override("panel", Tema.caixa(Color("#14252f"), Color("#53616a"), 10))
	_fila = HBoxContainer.new()
	_fila.add_theme_constant_override("separation", 12)
	add_child(_fila)
	_fila.add_child(_montar_time(str(times[0]["nome"]), 0))
	var centro: PanelContainer = PanelContainer.new()
	centro.add_theme_stylebox_override("panel", Tema.caixa(Color("#0b1721"), Color("#657579"), 7))
	centro.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fila.add_child(centro)
	var placar: HBoxContainer = HBoxContainer.new()
	placar.add_theme_constant_override("separation", 8)
	centro.add_child(placar)
	placar.add_child(_montar_abates(0))
	placar.add_child(VSeparator.new())
	var tempo: VBoxContainer = VBoxContainer.new()
	tempo.add_theme_constant_override("separation", 0)
	placar.add_child(tempo)
	tempo.add_child(_centralizar(Tema.texto("TEMPO DE JOGO", 11, Tema.SUAVE)))
	_relogio = _centralizar(Tema.texto("00:00", 31, Tema.DOURADO))
	tempo.add_child(_relogio)
	placar.add_child(VSeparator.new())
	placar.add_child(_montar_abates(1))
	_fila.add_child(_montar_time(str(times[1]["nome"]), 1))


func marcar_tempo(texto: String) -> void:
	_relogio.text = texto


func atualizar(quadro: Dictionary) -> void:
	var ouro: Array = quadro.get("ouro", [0, 0])
	var abates: Array = quadro.get("abates", [0, 0])
	for time: int in range(2):
		_abates[time].text = str(abates[time])
		_ouros[time].text = "%s ouro" % formatar_ouro(ouro[time])
	for registro: Dictionary in _objetivos:
		var i: int = registro["metrica"]
		var time: int = registro["time"]
		var valores: Array = quadro.get(OBJETIVOS[i], [0, 0])
		var quantidade: int = valores[time]
		var titulo: String = NOMES[i][0 if quantidade == 1 else 1]
		registro["valor"].text = str(quantidade)
		registro["titulo"].text = titulo
		var dica: String = "%d %s" % [quantidade, titulo]
		if i == 0:
			dica = "%d %s por %s" % [quantidade,
				"torre inimiga derrubada" if quantidade == 1 else "torres inimigas derrubadas", _nomes_times[time]]
		registro["cartao"].tooltip_text = dica
		registro["cartao"].accessibility_name = dica


func _montar_time(nome: String, time: int) -> BoxContainer:
	_nomes_times.append(nome)
	var equipe: BoxContainer = BoxContainer.new()
	equipe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	equipe.alignment = BoxContainer.ALIGNMENT_CENTER
	equipe.add_theme_constant_override("separation", 9)
	_equipes.append(equipe)
	var identidade: VBoxContainer = VBoxContainer.new()
	identidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identidade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	identidade.add_theme_constant_override("separation", 1)
	var titulo: Label = Tema.texto(nome, 23, Mapa.CORES[time])
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if time == 0 else HORIZONTAL_ALIGNMENT_RIGHT
	titulo.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titulo.mouse_filter = Control.MOUSE_FILTER_PASS
	titulo.tooltip_text = nome
	identidade.add_child(titulo)
	var saldo: HBoxContainer = HBoxContainer.new()
	saldo.alignment = BoxContainer.ALIGNMENT_BEGIN if time == 0 else BoxContainer.ALIGNMENT_END
	identidade.add_child(saldo)
	saldo.add_child(icone("ouro", 20))
	var valor: Label = Tema.texto("0 ouro", 17, Tema.DOURADO)
	saldo.add_child(valor)
	_ouros.append(valor)
	var conquistas: HBoxContainer = HBoxContainer.new()
	conquistas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	conquistas.alignment = BoxContainer.ALIGNMENT_BEGIN if time == 0 else BoxContainer.ALIGNMENT_END
	conquistas.add_theme_constant_override("separation", 4)
	for i: int in range(3):
		conquistas.add_child(_montar_objetivo(time, i if time == 0 else 2 - i))
	if time == 0:
		equipe.add_child(identidade)
		equipe.add_child(conquistas)
	else:
		_identidade_coral = identidade
		equipe.add_child(conquistas)
		equipe.add_child(identidade)
	return equipe


func _montar_objetivo(time: int, i: int) -> PanelContainer:
	var cartao: PanelContainer = PanelContainer.new()
	cartao.add_theme_stylebox_override("panel", Tema.caixa(FUNDOS[i], BORDAS[i], 4))
	var linha: HBoxContainer = HBoxContainer.new()
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_theme_constant_override("separation", 4)
	cartao.add_child(linha)
	var imagem: TextureRect = icone(DESENHOS[i], 36)
	_artes.append(imagem)
	linha.add_child(imagem)
	var textos: VBoxContainer = VBoxContainer.new()
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	textos.add_theme_constant_override("separation", 1)
	linha.add_child(textos)
	var valor: Label = Tema.texto("0", 20)
	var titulo: Label = Tema.texto(NOMES[i][1], 11, Tema.SUAVE)
	_titulos.append(titulo)
	textos.add_child(valor)
	textos.add_child(titulo)
	_objetivos.append({"time": time, "metrica": i, "cartao": cartao, "valor": valor, "titulo": titulo})
	return cartao


func _montar_abates(time: int) -> VBoxContainer:
	var bloco: VBoxContainer = VBoxContainer.new()
	bloco.custom_minimum_size.x = 44
	bloco.add_theme_constant_override("separation", 0)
	var valor: Label = _centralizar(Tema.texto("0", 29, Mapa.CORES[time]))
	_abates.append(valor)
	bloco.add_child(valor)
	bloco.add_child(_centralizar(Tema.texto("Abates", 11, Tema.SUAVE)))
	return bloco


func dimensionar(largura: float) -> void:
	var reduzido: bool = largura < 1140.0
	var compacto: bool = largura < 830.0
	for equipe: BoxContainer in _equipes:
		equipe.vertical = reduzido
	_equipes[1].move_child(_identidade_coral, 0 if reduzido else 1)
	for i: int in range(_titulos.size()):
		_titulos[i].visible = not compacto
		_artes[i].custom_minimum_size = Vector2.ONE * (23 if compacto else 36)


static func icone(nome: String, lado: int) -> TextureRect:
	var imagem: TextureRect = TextureRect.new()
	imagem.texture = Texturas.carregar(ARTE + nome + ".webp")
	imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	imagem.custom_minimum_size = Vector2.ONE * lado
	imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return imagem


static func _centralizar(rotulo: Label) -> Label:
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return rotulo


static func formatar_ouro(valor: int) -> String:
	if valor < 1000:
		return str(valor)
	return "%s.%03d" % [formatar_ouro(floori(valor / 1000.0)), valor % 1000]
