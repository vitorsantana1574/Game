extends VBoxContainer
## Exibe as falas da linha do tempo no ritmo da reprodução.

const Tema = preload("res://ui/temas/tema_draft.gd")
const Texturas = preload("res://ui/componentes/texturas_webp.gd")
const ARTE: Array[String] = [
	"res://assets/sprites/transmissao/rafa_valenca.webp",
	"res://assets/sprites/transmissao/lia_sato.webp",
]
const NOMES: Array[String] = ["Rafa Valença", "Lia Sato"]
const PAPEIS: Array[String] = ["Narrador", "Comentarista"]
const CORES: Array[Color] = [Color("#f3d197"), Color("#b2ddc7")]
const QUADRO: int = 192
const FUNDO: Color = Color("#122128")

var _cartoes: Array[PanelContainer] = []
var _retratos: Array[AtlasTexture] = []
var _historico: VBoxContainer
var _rolagem: ScrollContainer
var _ultima_fala: PanelContainer
var _fila: Array[Dictionary] = []
var _segundo: int = -1
var _leitura: float
var _retorno_em: float
var _animar: bool


func _ready() -> void:
	add_theme_constant_override("separation", 7)
	var dupla: HBoxContainer = HBoxContainer.new()
	dupla.add_theme_constant_override("separation", 6)
	add_child(dupla)
	for i: int in range(2):
		var cartao: PanelContainer = PanelContainer.new()
		cartao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dupla.add_child(cartao)
		_cartoes.append(cartao)
		var corpo: VBoxContainer = VBoxContainer.new()
		corpo.add_theme_constant_override("separation", 3)
		cartao.add_child(corpo)
		var imagem: TextureRect = TextureRect.new()
		imagem.custom_minimum_size.y = 86
		imagem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		imagem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		imagem.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var retrato: AtlasTexture = AtlasTexture.new()
		retrato.atlas = Texturas.carregar(ARTE[i])
		retrato.filter_clip = true
		imagem.texture = retrato
		_retratos.append(retrato)
		corpo.add_child(imagem)
		var nome: Label = Tema.texto(NOMES[i], 16)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		corpo.add_child(nome)
		var papel: Label = Tema.texto(PAPEIS[i], 13, CORES[i])
		papel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		corpo.add_child(papel)
	_rolagem = ScrollContainer.new()
	_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rolagem.custom_minimum_size.y = 150
	add_child(_rolagem)
	_historico = VBoxContainer.new()
	_historico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_historico.add_theme_constant_override("separation", 6)
	_rolagem.add_child(_historico)
	_poses(-1, 0)


func reiniciar(animar: bool) -> void:
	_animar = animar
	_fila.clear()
	_leitura = 0.0
	_retorno_em = 0.0
	_segundo = -1
	_ultima_fala = null
	for filho: Node in _historico.get_children():
		_historico.remove_child(filho)
		filho.queue_free()
	_rolagem.scroll_vertical = 0
	_poses(-1, 0)


func receber(lances: Array[Dictionary], melhores: bool) -> void:
	for lance: Dictionary in lances:
		var falas: Array = lance.get("narracao", [])
		if falas.is_empty():
			continue
		var ao_vivo: bool = not melhores or lance.get("destaque", false)
		var t: int = int(lance["t"])
		# A conclusão entra em seguida ao último lance, mesmo quando os dois têm o mesmo horário.
		if ao_vivo and (t != _segundo or lance["tipo"] == "vitoria"):
			_arquivar_fila()
			_segundo = t
		var reacao: int = _expressao(lance)
		for fala: Dictionary in falas:
			_fila.append({"fala": fala, "hora": lance.get("minuto", ""), "reacao": reacao, "ao_vivo": ao_vivo})


func restaurar(lances: Array[Dictionary]) -> void:
	var falas: Array[Dictionary] = []
	for lance: Dictionary in lances:
		for fala: Dictionary in lance.get("narracao", []):
			falas.append({"fala": fala, "hora": lance.get("minuto", ""), "reacao": _expressao(lance)})
	for i: int in range(maxi(0, falas.size() - 6), falas.size()):
		_exibir(falas[i], i == falas.size() - 1)


func atualizar(delta: float) -> void:
	_leitura = maxf(0.0, _leitura - delta)
	if _retorno_em > 0.0:
		_retorno_em = maxf(0.0, _retorno_em - delta)
	if _leitura > 0.0:
		return
	while not _fila.is_empty():
		var registro: Dictionary = _fila.pop_front()
		_exibir(registro, registro["ao_vivo"])
		if registro["ao_vivo"]:
			return
	if _retorno_em == 0.0:
		_poses(-1, 0)
		_retorno_em = -1.0


func lendo() -> bool:
	return _leitura > 0.0 or not _fila.is_empty()


func _arquivar_fila() -> void:
	for registro: Dictionary in _fila:
		_exibir(registro, false)
	_fila.clear()
	_leitura = 0.0


func _exibir(registro: Dictionary, ao_vivo: bool) -> void:
	var fala: Dictionary = registro["fala"]
	var pessoa: int = 1 if fala.get("voz") == "comentarista" else 0
	var cor: Color = CORES[pessoa]
	var linha: PanelContainer = PanelContainer.new()
	linha.add_theme_stylebox_override("panel", Tema.caixa(Color("#0f1a22"), Color("#2d424a"), 7))
	var corpo: VBoxContainer = VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 2)
	linha.add_child(corpo)
	var topo: HBoxContainer = HBoxContainer.new()
	corpo.add_child(topo)
	var autor: Label = Tema.texto(NOMES[pessoa], 14, cor)
	autor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(autor)
	topo.add_child(Tema.texto(registro["hora"], 13, Tema.SUAVE))
	var texto: Label = Tema.texto(fala.get("texto", ""), 17)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(texto)
	var barra: VScrollBar = _rolagem.get_v_scroll_bar()
	var seguir: bool = barra.value >= barra.max_value - barra.page - 8.0
	_historico.add_child(linha)
	if seguir:
		_rolar.call_deferred()
	if ao_vivo:
		if is_instance_valid(_ultima_fala):
			_ultima_fala.add_theme_stylebox_override("panel", Tema.caixa(Color("#0f1a22"), Color("#2d424a"), 7))
		_ultima_fala = linha
		linha.add_theme_stylebox_override("panel", Tema.caixa(Color("#1a2b32"), cor.darkened(0.35), 7))
		_poses(pessoa, registro["reacao"])
		_leitura = clampf(0.9 + texto.text.length() * 0.026, 1.5, 4.5)
		_retorno_em = _leitura + 1.2


func _rolar() -> void:
	var barra: VScrollBar = _rolagem.get_v_scroll_bar()
	barra.value = barra.max_value


func _poses(pessoa: int, reacao: int) -> void:
	for i: int in range(2):
		var cor: Color = CORES[i] if pessoa == i else Color("#344b51")
		_cartoes[i].add_theme_stylebox_override("panel", Tema.caixa(FUNDO, cor, 4))
		# No roubo, Lia reage quando recebe a palavra.
		var pose: int = 0 if not _animar or (i == 1 and pessoa == 0 and reacao == 2) else reacao
		_retratos[i].region = Rect2((pose % 2) * QUADRO, (pose >> 1) * QUADRO, QUADRO, QUADRO)


static func _expressao(lance: Dictionary) -> int:
	match String(lance["tipo"]):
		"hydra", "cerbero":
			return 2 if lance.get("roubado", false) else 1
		"luta", "abate", "gank_falhou", "torre", "analise", "guardiao":
			return 1
		"vitoria":
			return 3
		_:
			return 0
