extends Control
## A sala da sede com as pessoas de verdade: treino nos computadores, café na copa, conversa na mesa e a volta ao posto.
## A tela dona manda quem está em cada posição, a hora e a cor; aqui só há apresentação.

signal etapa_mudou(etapa: String)
## A arte chegou depois (navegador): a tela dona precisa mandar pessoas, cor e bandeira de novo.
signal montada

const Fitas = preload("res://ui/componentes/fitas_sede.gd")
const Pacote = preload("res://ui/componentes/pacote_sede.gd")
const FUNDO = preload("res://ui/componentes/sede_fundo.gdshader")
const PANO = preload("res://ui/componentes/sede_bandeira.gdshader")
const PESSOA = preload("res://ui/componentes/sede_pessoa.gdshader")
const POSICOES: Array[String] = ["topo", "selva", "meio", "atirador", "suporte"]
const TAMANHO: Vector2 = Vector2(2560, 1440)
const CENTRO: Vector2 = Vector2(1280, 667)
const LARGURA_SALA: float = 2080.0
const VERDE: Color = Color("#38E08A")
const FPS: float = 24.0
const FUSAO: float = 0.42
const TABLADO: int = 14
# hora, sol (r, g, b), lâmpadas, LEDs, exposição
const LUZ: Array = [
	[0.0, 0.010, 0.014, 0.026, 1.05, 1.30, 1.15], [6.0, 0.14, 0.17, 0.24, 0.70, 0.85, 1.12],
	[8.0, 1.18, 1.04, 0.86, 0.40, 0.55, 1.06], [12.0, 1.50, 1.42, 1.32, 0.26, 0.42, 1.0],
	[15.5, 1.25, 1.05, 0.82, 0.42, 0.52, 1.03], [17.6, 0.86, 0.50, 0.26, 0.80, 0.80, 1.12],
	[19.0, 0.085, 0.10, 0.20, 1.12, 1.15, 1.14], [21.0, 0.014, 0.020, 0.040, 1.15, 1.35, 1.14],
	[24.0, 0.010, 0.014, 0.026, 1.05, 1.30, 1.15],
]
# Corpo mais parecido para cada cabelo do catálogo, do mais ao menos provável.
const CORPOS: Dictionary = {
	"masculino": {
		"curto": ["peds", "bento", "alpha"], "degrade": ["alpha", "davi", "peds"], "topete": ["bento", "peds", "caju"],
		"cacheado": ["caju", "kofi", "bento"], "crespo": ["alpha", "caju", "kofi"], "black": ["kofi", "caju", "alpha"],
		"longo_preso": ["bento", "caju", "peds"], "longo_solto": ["bento", "caju", "peds"],
		"raspado": ["davi", "alpha", "peds"], "careca": ["davi", "alpha", "peds"],
	},
	"feminino": {
		"curto": ["nina", "lume", "iris"], "degrade": ["nina", "lume", "zuri"], "topete": ["nina", "lume", "iris"],
		"cacheado": ["zuri", "iris", "lume"], "crespo": ["zuri", "lume", "nina"], "black": ["zuri", "lume", "iris"],
		"longo_preso": ["lume", "iris", "nina"], "longo_solto": ["iris", "lume", "nina"],
		"raspado": ["lume", "nina", "zuri"], "careca": ["lume", "nina", "zuri"],
	},
}
# Momentos da cena longa, em segundos da fita.
const SAI: float = 4.0
const CAFE: float = 10.6
const MESA: float = 18.2
const SENTA: float = 22.5
const CONVERSA: float = 24.6
const FIM: float = 32.9
const OUVE: Vector2 = Vector2(17.4, 22.6)

var hora: float = 8.0
var animar: bool = true
var destaque: String = ""
var folga: Vector2 = Vector2.ZERO   ## Espaço ocupado por painéis: x = direita, y = topo, em unidades desta tela.
var etapa: String = "trabalho"
var fitas: Fitas = Fitas.new()

var _mundo: Control
var _fundo: ColorRect
var _recortes: Array[ColorRect] = []
var _usados: int = 0
var _pessoas: Dictionary = {}      # posição -> {corpo, cadeira, pele, cabelo, fase, cabeca}
var _tecnico: Dictionary = {}
var _tempo: float = 0.0
var _cor: Color = VERDE
var _luz: Dictionary = {}
var _camera: Array[float] = [1280.0, 667.0, 1.0, 0.0]
var _alvo: Array[float] = [1280.0, 667.0, 1.0, 0.0]
var _impulso: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _mouse: Vector2 = Vector2.ZERO
var _desvio: Vector2 = Vector2.ZERO
var _foco: String = ""
var _caneca_na_mesa: bool = false
var _ator: Dictionary = {}          # quem sai da cadeira: {posicao, fita, t, antes, t_antes, fusao}
var _mestre: Dictionary = {}        # o técnico, mesmo formato
var _voltas_da_conversa: int = 0
var _panos: Array[Polygon2D] = []
var _pronta: bool = false
var _abrindo: bool = false
var _espera: Button
## Lê a arte uma imagem por quadro em vez de tudo na abertura (padrão do navegador).
var aos_poucos: bool = OS.has_feature("web")
var _previa: TextureRect
var _pacote: Node
var _realce: Dictionary = {}


func _ready() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_IGNORE
	if Pacote.disponivel() and not aos_poucos:
		_montar()
		return
	_mostrar_previa()
	if Pacote.disponivel():
		_montar_aos_poucos.call_deferred()
	else:
		_esperar_pacote()


func _mostrar_previa() -> void:
	_previa = TextureRect.new()   # a sala desfocada, que já vem no jogo
	_previa.texture = load("res://assets/sprites/sede/previa.webp")
	_previa.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_previa.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_previa)
	_previa.position = ponto_na_tela(Vector2.ZERO)
	_previa.size = TAMANHO * _escala()


func _esperar_pacote() -> void:
	var pacote: Node = Pacote.comecar(get_tree())
	if pacote == null:
		push_error("A arte da sede não está no jogo.")
		return
	_espera = Button.new()
	_espera.flat = true
	_espera.disabled = true
	_espera.text = "Abrindo a sede"
	_espera.add_theme_color_override("font_disabled_color", Color("#C5D6CE"))
	add_child(_espera)
	_espera.set_anchors_and_offsets_preset(PRESET_CENTER)
	_espera.grow_horizontal = GROW_DIRECTION_BOTH
	_espera.pressed.connect(func() -> void:
		_espera.disabled = true
		pacote.tentar_de_novo())
	pacote.falhou.connect(func() -> void:
		_espera.text = "A sede não carregou. Tocar para tentar de novo"
		_espera.disabled = false)
	pacote.pronto.connect(func() -> void:
		_espera.queue_free()
		_montar_aos_poucos())
	_pacote = pacote


## No navegador não há segundo plano: lê uma imagem por quadro, atrás da sala desfocada.
func _montar_aos_poucos() -> void:
	for nome: String in Fitas.FUNDOS:
		await get_tree().process_frame
		Fitas.fundo(nome)
	await get_tree().process_frame
	_abrindo = true   # ninguém se mexe até a primeira imagem de cada pessoa chegar
	_montar()
	move_child(_previa, -1)
	montada.emit()
	while fitas.carregando():
		await get_tree().process_frame
	_abrindo = false
	var some: Tween = create_tween()
	some.tween_property(_previa, "modulate:a", 0.0, 0.5)
	some.tween_callback(_previa.queue_free)


func _montar() -> void:
	if not fitas.abrir():
		return
	_mundo = Control.new()
	_mundo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_mundo)
	_fundo = _retangulo(FUNDO)
	_fundo.position = -TAMANHO * 0.5
	_fundo.size = TAMANHO * 2.0
	var brilho: ImageTexture = Fitas.fundo("brilho")
	var pano: ShaderMaterial = ShaderMaterial.new()
	pano.shader = PANO
	for nome: String in ["fundo_dia", "fundo_quente", "fundo_led"]:
		var parte: ImageTexture = Fitas.fundo(nome)
		_fundo.material.set_shader_parameter(nome, parte)
		pano.set_shader_parameter(nome, parte)
	for material_da_sala: ShaderMaterial in [_fundo.material, pano]:
		material_da_sala.set_shader_parameter("brilho", brilho)
	for cantos: Array in fitas.dados["bandeiras"]:
		var estandarte: Polygon2D = Polygon2D.new()
		var forma: PackedVector2Array = []
		for canto: Array in cantos:
			forma.append(_ponto(canto))
		estandarte.polygon = forma
		estandarte.material = pano
		estandarte.hide()
		_mundo.add_child(estandarte)
		_panos.append(estandarte)
	for i: int in range(TABLADO):
		var recorte: ColorRect = _retangulo(PESSOA)
		recorte.material.set_shader_parameter("brilho", brilho)
		recorte.hide()
		_recortes.append(recorte)
	_pronta = true
	_aplicar_cor()
	resized.connect(_enquadrar)
	_enquadrar()


func _exit_tree() -> void:
	fitas.fechar()


func _retangulo(sombreador: Shader) -> ColorRect:
	var novo: ColorRect = ColorRect.new()
	novo.mouse_filter = MOUSE_FILTER_IGNORE
	novo.material = ShaderMaterial.new()
	novo.material.shader = sombreador
	_mundo.add_child(novo)
	return novo


# ---------------------------------------------------------------- quem está na sala

## `lista`: {posição: ficha do jogador ou {}}. `tecnico`: ficha ou {} (de férias ou sem contrato).
func definir_pessoas(lista: Dictionary, tecnico: Dictionary) -> void:
	if not _pronta:
		return
	var antes: String = _assinatura(_pessoas, _tecnico)
	var andarilho: String = _escolher_andarilho(lista)
	var usados: Array[String] = []
	var novas: Dictionary = {}
	if not andarilho.is_empty():
		var corpo: String = _corpo_que_anda(str(_aparencia(lista[andarilho]).get("sexo", "masculino")))
		novas[andarilho] = _pessoa(lista[andarilho], corpo, 4)
		usados.append(corpo)
	var livres: Array[int] = [0, 1, 2, 3]
	if andarilho.is_empty():
		livres.append(4)
	for posicao: String in POSICOES:
		if posicao == andarilho:
			continue
		var cadeira: int = livres.pop_front()
		var ficha: Dictionary = lista.get(posicao, {})
		if ficha.is_empty():
			continue
		var corpo: String = _corpo_para(_aparencia(ficha), usados)
		usados.append(corpo)
		novas[posicao] = _pessoa(ficha, corpo, cadeira)
	var novo_tecnico: Dictionary = {}
	if not tecnico.is_empty():
		var sexo: String = str(_aparencia(tecnico).get("sexo", "masculino"))
		for id: String in fitas.dados["pessoas"]:
			var corpo: Dictionary = fitas.dados["pessoas"][id]
			if corpo["tecnico"] and corpo["sexo"] == sexo and corpo.has("cena"):
				novo_tecnico = _pessoa(tecnico, id, -1)
	if _assinatura(novas, novo_tecnico) == antes:
		return
	_pessoas = novas
	_tecnico = novo_tecnico
	recomecar()
	_aquecer()


static func _aparencia(ficha: Dictionary) -> Dictionary:
	return ficha.get("aparencia", {})


static func _assinatura(pessoas: Dictionary, tecnico: Dictionary) -> String:
	var texto: String = str(tecnico.get("id", ""))
	for posicao: String in POSICOES:
		texto += "|%s:%s" % [posicao, pessoas.get(posicao, {}).get("id", "")]
	return texto


func _pessoa(ficha: Dictionary, corpo: String, cadeira: int) -> Dictionary:
	var molde: Dictionary = fitas.dados["pessoas"][corpo]
	var tons: Dictionary = {}
	for parte: String in ["pele", "cor_cabelo"]:
		for item: Dictionary in Jogo.catalogo_aparencia().get(parte, []):
			if item["id"] == _aparencia(ficha).get(parte, ""):
				tons[parte] = Color.from_string(item["cor"], Color.GRAY).srgb_to_linear()
	var pele: Vector3 = Vector3.ONE
	var cabelo: Vector3 = Vector3.ONE
	if tons.has("pele"):
		pele = _razao(tons["pele"], molde["tom"], 0.01)
		pele = Vector3(_conter(pele.x), _conter(pele.y), _conter(pele.z))
	if tons.has("cor_cabelo"):
		# Fio tingido nunca chega à cor pura: perde um pouco de saturação e de brilho.
		var fio: Color = tons["cor_cabelo"]
		var cinza: float = fio.get_luminance()
		cabelo = _razao(fio.lerp(Color(cinza, cinza, cinza), 0.36), molde["cabelo"], 0.045)
		cabelo = Vector3(pow(cabelo.x, 0.78), pow(cabelo.y, 0.78), pow(cabelo.z, 0.78))
	return {"id": str(ficha.get("id", "")), "corpo": corpo, "cadeira": cadeira, "pele": pele, "cabelo": cabelo,
		"fase": 7.3 * maxi(cadeira, 0), "cabeca": _ponto(fitas.dados["cabecas"][maxi(cadeira, 0)])}


## Clarear demais estoura no sol da janela; escurecer pode ir até o fim.
static func _conter(valor: float) -> float:
	return pow(valor, 0.62) if valor > 1.0 else valor


static func _razao(alvo: Color, base: Array, piso: float) -> Vector3:
	return Vector3((alvo.r + piso) / (float(base[0]) + piso), (alvo.g + piso) / (float(base[1]) + piso), (alvo.b + piso) / (float(base[2]) + piso))


func _corpo_que_anda(sexo: String) -> String:
	for id: String in fitas.dados["pessoas"]:
		var corpo: Dictionary = fitas.dados["pessoas"][id]
		if not corpo["tecnico"] and corpo["sexo"] == sexo and corpo.has("cena"):
			return id
	return ""


## Só alguns corpos têm a cena completa. Fica com ela quem mais se parece com um deles.
func _escolher_andarilho(lista: Dictionary) -> String:
	var melhor: String = ""
	var nota: int = 99
	for posicao: String in POSICOES:
		var ficha: Dictionary = lista.get(posicao, {})
		if ficha.is_empty():
			continue
		var aparencia: Dictionary = _aparencia(ficha)
		var sexo: String = str(aparencia.get("sexo", "masculino"))
		var corpo: String = _corpo_que_anda(sexo)
		if corpo.is_empty():
			continue
		var ordem: int = CORPOS[sexo].get(aparencia.get("cabelo", ""), []).find(corpo)
		var valor: int = 5 if ordem < 0 else ordem
		if valor < nota:
			nota = valor
			melhor = posicao
	return melhor


func _corpo_para(aparencia: Dictionary, usados: Array[String]) -> String:
	var sexo: String = "feminino" if aparencia.get("sexo") == "feminino" else "masculino"
	var opcoes: Array = CORPOS[sexo].get(aparencia.get("cabelo", ""), CORPOS[sexo]["curto"]).duplicate()
	for id: String in fitas.dados["pessoas"]:
		var corpo: Dictionary = fitas.dados["pessoas"][id]
		if corpo["sexo"] == sexo and not corpo["tecnico"] and corpo.has("senta") and not opcoes.has(id):
			opcoes.append(id)
	var existentes: Array = opcoes.filter(func(id: String) -> bool: return fitas.dados["pessoas"].has(id))
	for id: String in existentes:
		if not usados.has(id):
			return id
	return existentes[0]


# ---------------------------------------------------------------- roteiro

## Todos nos lugares: usado ao abrir a tela e ao amanhecer.
func recomecar() -> void:
	if not _pronta:
		return
	_ator = {}
	for posicao: String in _pessoas:
		var corpo: Dictionary = fitas.dados["pessoas"][_pessoas[posicao]["corpo"]]
		if _pessoas[posicao]["cadeira"] == 4 and corpo.has("cena"):
			_ator = {"posicao": posicao, "fita": corpo["cena"], "t": 0.0, "volta": corpo.get("volta", "")}
	_mestre = {} if _tecnico.is_empty() else {"fita": fitas.dados["pessoas"][_tecnico["corpo"]]["cena"], "t": 0.0}
	_caneca_na_mesa = false
	_mudar_etapa("trabalho")


## Posição de quem pode sair para o café e a conversa ("" quando ninguém pode agora).
func quem_sai() -> String:
	return "" if _ator.is_empty() or _mestre.is_empty() or etapa != "trabalho" else str(_ator["posicao"])


## Quem está longe do computador agora ("" se todos treinam).
func quem_esta_fora() -> String:
	return "" if _ator.is_empty() or etapa == "trabalho" else str(_ator["posicao"])


## Começa o intervalo: levanta, toma café e vai conversar com o técnico.
func comecar_intervalo(voltas: int = 2) -> bool:
	if not _pronta:
		return false
	if quem_sai().is_empty() or not animar:
		return false
	_voltas_da_conversa = maxi(1, voltas)
	_ir(_ator, _ator["fita"], SAI)
	if not _tecnico_sentado():
		_ir(_mestre, _mestre["fita"], SAI)
	_caneca_na_mesa = false
	_mudar_etapa("saindo")
	return true


func _tecnico_sentado() -> bool:
	return not _mestre.is_empty() and float(_mestre["t"]) > 14.0


func _mudar_etapa(nova: String) -> void:
	if etapa != nova:
		etapa = nova
		etapa_mudou.emit(nova)


## Troca de trecho sem salto: o quadro antigo some por baixo do novo.
func _ir(quem: Dictionary, fita: String, t: float) -> void:
	quem["antes"] = quem["fita"]
	quem["t_antes"] = quem["t"]
	quem["fusao"] = 0.0
	quem["fita"] = fita
	quem["t"] = t


func _andar_roteiro(delta: float) -> void:
	for quem: Dictionary in [_ator, _mestre]:
		if quem.is_empty():
			continue
		quem["t"] += delta
		if quem.has("antes"):
			quem["t_antes"] += delta
			quem["fusao"] += delta / FUSAO
			if quem["fusao"] >= 1.0:
				quem.erase("antes")
	if not _ator.is_empty():
		var t: float = _ator["t"]
		match etapa:
			"trabalho":
				if t >= 4.0:
					_ator["t"] = fmod(t, 4.0)
			"voltando":
				if t >= 10.6:
					_ir(_ator, fitas.dados["pessoas"][_pessoas[_ator["posicao"]]["corpo"]]["cena"], 0.0)
					_mudar_etapa("trabalho")
			_:
				if t >= FIM:
					_voltas_da_conversa -= 1
					if _voltas_da_conversa <= 0 and not str(_ator["volta"]).is_empty():
						_ir(_ator, _ator["volta"], 0.0)
						_caneca_na_mesa = true
						_ir(_mestre, _mestre["fita"], OUVE.x)
						_mudar_etapa("voltando")
					else:
						_ir(_ator, _ator["fita"], CONVERSA)
						_ir(_mestre, _mestre["fita"], CONVERSA)
				elif t >= CONVERSA:
					_mudar_etapa("conversa")
				elif t >= MESA:
					_mudar_etapa("indo_a_mesa")
				elif t >= CAFE:
					_mudar_etapa("cafe")
	if not _mestre.is_empty():
		var tm: float = _mestre["t"]
		if etapa in ["trabalho", "voltando"]:
			if _tecnico_sentado():
				if tm >= OUVE.y:
					_ir(_mestre, _mestre["fita"], OUVE.x)
			elif tm >= 8.0:
				_ir(_mestre, _mestre["fita"], 0.0)
		elif tm >= OUVE.y and float(_ator["t"]) < OUVE.y - 0.5:
			_ir(_mestre, _mestre["fita"], OUVE.x)     # já estava sentado: espera o jogador chegar
		elif float(_ator["t"]) >= SENTA and absf(tm - float(_ator["t"])) > 0.05:
			_ir(_mestre, _mestre["fita"], _ator["t"])


# ---------------------------------------------------------------- câmera

func focar(posicao: String) -> void:
	_foco = posicao
	if posicao.is_empty():
		_alvo = [CENTRO.x, CENTRO.y, 1.0, 0.0]


func ponto_na_tela(cena: Vector2) -> Vector2:
	return (cena - Vector2(_camera[0], _camera[1]) + _desvio) * _escala() + _meio()


func cabeca(posicao: String) -> Vector2:
	if not _pronta:
		return size * 0.5
	return ponto_na_tela(_cabeca_na_cena(posicao))


func ponto(nome: String) -> Vector2:
	return ponto_na_tela(_ponto(fitas.dados["pontos"][nome])) if _pronta else size * 0.5


func pontos(nome: String) -> PackedVector2Array:
	var lista: PackedVector2Array = []
	if not _pronta:
		return lista
	for item: Array in fitas.dados["pontos"][nome]:
		lista.append(ponto_na_tela(_ponto(item)))
	return lista


func escala_da_cena() -> float:
	return _escala()


func aproximada() -> float:
	return clampf((_camera[2] - 1.0) / 0.5, 0.0, 1.0)


func esta_pronta() -> bool:
	return _pronta and not _abrindo


func luz_atual() -> Dictionary:
	return _luz


## Parte da tela em que a sala aparece quando há um painel lateral aberto.
func area_livre() -> Rect2:
	return Rect2(global_position, (size - Vector2(folga.x, 0.0)) * get_global_transform().get_scale())


func tem(posicao: String) -> bool:
	return not _tecnico.is_empty() if posicao == "tecnico" else _pessoas.has(posicao)


func _cabeca_na_cena(posicao: String) -> Vector2:
	if not _pronta:
		return CENTRO
	if posicao == "tecnico":
		return _tecnico.get("cabeca", Vector2(1417, 292))
	if _pessoas.has(posicao):
		return _pessoas[posicao]["cabeca"]
	var livres: Array = range(5)
	for outra: String in _pessoas:
		livres.erase(_pessoas[outra]["cadeira"])
	var vazias: Array = POSICOES.filter(func(p: String) -> bool: return not _pessoas.has(p))
	var indice: int = vazias.find(posicao)
	return _ponto(fitas.dados["cabecas"][livres[clampi(indice, 0, livres.size() - 1)]]) if not livres.is_empty() else CENTRO


func _meio() -> Vector2:
	return Vector2((size.x - folga.x) * 0.5, size.y * 0.5) + Vector2(_camera[3] * size.x * 0.5, 0.0)


func _escala() -> float:
	var livre: Vector2 = Vector2(size.x - folga.x, size.y)
	return minf(livre.x / LARGURA_SALA, livre.y / TAMANHO.y) * _camera[2]


func _enquadrar() -> void:
	if _pronta:
		_mover_camera(0.0)


func _mover_camera(delta: float) -> void:
	if not _foco.is_empty():
		var c: Vector2 = _cabeca_na_cena(_foco)
		_alvo = [c.x, c.y + 70.0, 1.95, 0.0]
	for i: int in range(4):
		if not animar:
			_camera[i] = _alvo[i]
			_impulso[i] = 0.0
			continue
		# Mola com amortecimento crítico: arranca e para sem tranco.
		var w: float = 5.2
		var e: float = w * delta
		var q: float = 1.0 / (1.0 + e + 0.48 * e * e + 0.235 * e * e * e)
		var d: float = _camera[i] - _alvo[i]
		var m: float = (_impulso[i] + w * d) * delta
		_impulso[i] = (_impulso[i] - w * m) * q
		_camera[i] = _alvo[i] + (d + m) * q
	var peso: float = 1.0 - exp(-delta * 3.0)
	_desvio = _desvio.lerp(_mouse * Vector2(-16.0, -9.0) if animar else Vector2.ZERO, peso)
	_mundo.scale = Vector2.ONE * _escala()
	_mundo.position = _meio() - (Vector2(_camera[0], _camera[1]) - _desvio) * _escala()


# ---------------------------------------------------------------- cor, bandeira e luz

func definir_cor(cor: Color) -> void:
	_cor = cor if cor.a > 0.0 else VERDE
	if _pronta:
		_aplicar_cor()


func definir_bandeira(textura: Texture2D) -> void:
	for pano: Polygon2D in _panos:
		pano.visible = textura != null
		if textura != null:
			var lado: Vector2 = textura.get_size()
			var corte: float = (lado.x - lado.y * 0.92) * 0.5   # o pano é um pouco mais estreito que a bandeira
			pano.texture = textura
			# O desenho ocupa a parte de cima; dali até a ponta segue a cor de fundo da bandeira.
			pano.uv = PackedVector2Array([Vector2(corte, 0), Vector2(lado.x - corte, 0), Vector2(lado.x - corte, lado.y * 1.4), Vector2(lado.x * 0.5, lado.y * 1.56), Vector2(corte, lado.y * 1.4)])


func _aplicar_cor() -> void:
	var linear: Color = _cor.srgb_to_linear()
	var maior: float = maxf(maxf(linear.r, linear.g), maxf(linear.b, 0.001))
	var pura: Vector3 = Vector3(linear.r, linear.g, linear.b) / maior
	_luz["cor"] = pura
	for item: CanvasItem in _recortes + [_fundo]:
		item.material.set_shader_parameter("clube", pura.lerp(Vector3.ONE, 0.10))
		item.material.set_shader_parameter("troca_uniforme", 0.0 if _cor.is_equal_approx(VERDE) else 1.0)


func _atualizar_luz() -> void:
	var h: float = fposmod(hora, 24.0)
	var i: int = 0
	while LUZ[i + 1][0] < h:
		i += 1
	var a: Array = LUZ[i]
	var b: Array = LUZ[i + 1]
	var t: float = smoothstep(0.0, 1.0, (h - a[0]) / (b[0] - a[0]))
	var v: Array[float] = []
	for k: int in range(7):
		v.append(lerpf(a[k], b[k], t))
	_luz["sol"] = Vector3(v[1], v[2], v[3])
	_luz["lampadas"] = v[4]
	_luz["leds"] = (_luz["cor"] as Vector3).lerp(Vector3.ONE, 0.03) * v[5]
	_luz["exposicao"] = v[6]
	for item: CanvasItem in _recortes + [_fundo, _panos[0]]:
		if item.visible:
			for nome: String in ["sol", "lampadas", "leds", "exposicao"]:
				item.material.set_shader_parameter(nome, _luz[nome])
			item.material.set_shader_parameter("tempo", _tempo)


# ---------------------------------------------------------------- desenho

func _process(delta: float) -> void:
	if not _pronta and is_instance_valid(_pacote) and is_instance_valid(_espera) and _espera.disabled:
		_espera.text = "Abrindo a sede" + _pacote.andamento()
	if not _pronta and is_instance_valid(_previa):
		_previa.position = ponto_na_tela(Vector2.ZERO)
		_previa.size = TAMANHO * _escala()
	if not _pronta or not is_visible_in_tree():
		return
	delta = minf(delta, 0.1)
	fitas.processar(delta)
	if _abrindo:
		return
	if animar:
		_tempo += delta
		_andar_roteiro(delta)
		for posicao: String in _pessoas:
			_pessoas[posicao]["fase"] += delta * 12.0
	for posicao: String in POSICOES + ["tecnico"]:
		_realce[posicao] = lerpf(_realce.get(posicao, 0.0), 1.0 if posicao == destaque else 0.0, 1.0 - exp(-delta * 10.0))
	_mover_camera(delta)
	_compor()
	_atualizar_luz()


func _input(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion and size.x > 0.0:
		_mouse = ((get_global_transform().affine_inverse() * evento.global_position) / size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)


func _compor() -> void:
	_usados = 0
	var ocupada: bool = false
	for posicao: String in _pessoas:
		ocupada = ocupada or _pessoas[posicao]["cadeira"] == 4
	# Objetos soltos: cadeira do último posto e canecas.
	if _ator.is_empty():
		_objeto(2)
	elif _fora_da_cadeira():
		_objeto(0)
	if _caneca_na_mesa:
		_objeto(3)
	elif etapa in ["trabalho", "saindo"] or (etapa == "cafe" and float(_ator["t"]) < 11.1):
		_objeto(1)
	var sentados: Array = _pessoas.keys().filter(func(p: String) -> bool: return _ator.get("posicao", "") != p)
	sentados.sort_custom(func(a: String, b: String) -> bool: return _pessoas[a]["cadeira"] > _pessoas[b]["cadeira"])
	var a_mesa: bool = etapa in ["indo_a_mesa", "conversa"] or (etapa == "voltando" and float(_ator["t"]) < 2.4)
	if a_mesa:
		for posicao: String in sentados:
			_sentado(posicao)
		_em_cena(_mestre, _tecnico, "tecnico")
		_em_cena(_ator, _pessoas.get(_ator.get("posicao", ""), {}), _ator.get("posicao", ""))
	else:
		_em_cena(_ator, _pessoas.get(_ator.get("posicao", ""), {}), _ator.get("posicao", ""))
		_em_cena(_mestre, _tecnico, "tecnico")
		for posicao: String in sentados:
			_sentado(posicao)
	for i: int in range(_usados, _recortes.size()):
		_recortes[i].hide()


func _fora_da_cadeira() -> bool:
	if etapa == "trabalho":
		return false
	return float(_ator["t"]) < 8.0 if etapa == "voltando" else float(_ator["t"]) > 5.3


func _objeto(indice: int) -> void:
	_recortar("objetos", indice, Vector2.ZERO, 1.0, {}, 0.0)


func _sentado(posicao: String) -> void:
	var pessoa: Dictionary = _pessoas[posicao]
	var corpo: Dictionary = fitas.dados["pessoas"][pessoa["corpo"]]
	var fita: String = corpo["senta"] if corpo.has("senta") else corpo["cena"]
	var origem: int = int(corpo["cadeira"]) if corpo.has("senta") else 4
	var total: int = 48
	var quadro: float = fposmod(pessoa["fase"], total)
	var desloca: Vector2 = _ponto(fitas.dados["cadeiras"][pessoa["cadeira"]]) - _ponto(fitas.dados["cadeiras"][origem])
	if pessoa["cadeira"] == 4 and corpo.has("senta"):
		_objeto(2)
	var a: int = floori(quadro)
	_par(fita, a, (a + 1) % total, fmod(quadro, 1.0), desloca, 1.0, pessoa, posicao)


func _em_cena(quem: Dictionary, pessoa: Dictionary, posicao: String) -> void:
	if quem.is_empty() or pessoa.is_empty():
		return
	if quem.has("antes"):
		_instante(quem["antes"], quem["t_antes"], 1.0, pessoa, posicao)
	_instante(quem["fita"], quem["t"], smoothstep(0.0, 1.0, quem.get("fusao", 1.0)) if quem.has("antes") else 1.0, pessoa, posicao)


func _instante(fita: String, t: float, opacidade: float, pessoa: Dictionary, posicao: String) -> void:
	var trechos: Array = fitas.dados["fitas"][fita]["s"]
	var s: Array = trechos[trechos.size() - 1]
	for trecho: Array in trechos:
		if t < trecho[1]:
			s = trecho
			break
	var x: float = clampf((t - s[0]) * FPS / s[2], 0.0, s[4] - 1.0)
	var a: int = floori(x)
	var b: int = mini(a + 1, int(s[4]) - 1)
	if s[0] == 0 and etapa == "trabalho" and posicao != "tecnico" and s[1] == 4:
		b = (a + 1) % int(s[4])
	_par(fita, int(s[3]) + a, int(s[3]) + b, x - a if s[2] > 1 else 0.0, Vector2.ZERO, opacidade, pessoa, posicao)


func _par(fita: String, a: int, b: int, mistura: float, desloca: Vector2, opacidade: float, pessoa: Dictionary, posicao: String) -> void:
	var realce: float = _realce.get(posicao, 0.0)
	var quadro: Array = _recortar(fita, a, desloca, opacidade, pessoa, realce)
	if mistura > 0.02 and a != b and not quadro.is_empty():
		_recortar(fita, b, desloca, opacidade * mistura, pessoa, realce)
	if quadro.size() > 7:
		var cabeca_nova: Vector2 = Vector2(quadro[7], quadro[8]) + desloca
		pessoa["cabeca"] = cabeca_nova


## Mostra um quadro. Enquanto a página não chega, repete o último que apareceu.
func _recortar(fita: String, numero: int, desloca: Vector2, opacidade: float, pessoa: Dictionary, realce: float) -> Array:
	if _usados >= _recortes.size() or opacidade <= 0.0:
		return []
	var q: Array = fitas.quadros(fita)[numero]
	var pagina: Dictionary = fitas.pagina(fita, int(q[0]))
	var total: int = fitas.dados["fitas"][fita]["t"].size()
	if total > 1:
		fitas.pagina(fita, (int(q[0]) + 1) % total)
	if pagina.is_empty():
		if not pessoa.has("ultimo"):
			return []
		q = pessoa["ultimo"][0]
		pagina = pessoa["ultimo"][1]
	elif not pessoa.is_empty():
		pessoa["ultimo"] = [q, pagina]
	var recorte: ColorRect = _recortes[_usados]
	_usados += 1
	var e: float = fitas.dados["escala"]
	recorte.position = Vector2(q[5], q[6]) / e + desloca
	recorte.size = Vector2(q[3], q[4]) / e
	recorte.show()
	var folha: Vector2 = pagina["cor"].get_size()
	var m: ShaderMaterial = recorte.material
	m.set_shader_parameter("cor", pagina["cor"])
	m.set_shader_parameter("luz", pagina["luz"])
	m.set_shader_parameter("regiao", Vector4(q[1] / folha.x, q[2] / folha.y, q[3] / folha.x, q[4] / folha.y))
	m.set_shader_parameter("lugar", Vector4(recorte.position.x / TAMANHO.x, recorte.position.y / TAMANHO.y, recorte.size.x / TAMANHO.x, recorte.size.y / TAMANHO.y))
	m.set_shader_parameter("opacidade", opacidade)
	m.set_shader_parameter("realce", realce)
	m.set_shader_parameter("pele", pessoa.get("pele", Vector3.ONE))
	m.set_shader_parameter("cabelo", pessoa.get("cabelo", Vector3.ONE))
	return q


## Primeiras páginas na memória antes de mostrar: ninguém surge aos poucos.
func _aquecer() -> void:
	var garantir: Callable = fitas.pagina if aos_poucos else fitas.garantir
	garantir.call("objetos", 0)
	for posicao: String in _pessoas:
		var corpo: Dictionary = fitas.dados["pessoas"][_pessoas[posicao]["corpo"]]
		garantir.call(corpo["cena"] if _ator.get("posicao", "") == posicao or not corpo.has("senta") else corpo["senta"], 0)
	if not _tecnico.is_empty():
		garantir.call(fitas.dados["pessoas"][_tecnico["corpo"]]["cena"], 0)


static func _ponto(par: Array) -> Vector2:
	return Vector2(par[0], par[1])
