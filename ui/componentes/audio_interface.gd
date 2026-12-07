extends Node
## Centraliza áudio de apresentação entre cenas, sem depender do estado do jogo.

const Movimento = preload("res://ui/temas/movimento.gd")

const CONFIG: String = "user://preferencias_apresentacao.cfg"
const NO: String = "AudioInterface"
const CANAIS: Dictionary = {"geral": "Master", "efeitos": "Efeitos", "musica": "Música"}
const SONS: Dictionary = {
	"passar": preload("res://audio/efeitos/passar.wav"),
	"clicar": preload("res://audio/efeitos/clicar.wav"),
	"confirmar": preload("res://audio/efeitos/confirmar.wav"),
	"erro": preload("res://audio/efeitos/erro.wav"),
	"entrada": preload("res://audio/efeitos/entrada.wav"),
	"saida": preload("res://audio/efeitos/saida.wav"),
	"janela": preload("res://audio/efeitos/janela.wav"),
	"regional": preload("res://audio/efeitos/regional.wav"),
	"nacional": preload("res://audio/efeitos/nacional.wav"),
	"vitoria": preload("res://audio/efeitos/vitoria.wav"),
	"derrota": preload("res://audio/efeitos/derrota.wav"),
}
const VOLUME_PADRAO: Dictionary = {"geral": 0.8, "efeitos": 0.65, "musica": 0.65}
const VINHETAS: Array[String] = ["regional", "nacional", "vitoria", "derrota"]

var _reprodutores: Array[AudioStreamPlayer] = []
var _fila: int
var _ultimo_hover: int = -200
var _volume: Dictionary
var _gesto: bool


static func instalar(arvore: SceneTree) -> Node:
	var raiz: Window = arvore.root
	var existente: Node = raiz.get_meta(NO, null) as Node if raiz.has_meta(NO) else null
	if is_instance_valid(existente):
		return existente
	var novo: Node = load("res://ui/componentes/audio_interface.gd").new()
	novo.name = NO
	raiz.set_meta(NO, novo)
	raiz.add_child.call_deferred(novo)
	return novo


static func tocar(arvore: SceneTree, id: String) -> void:
	instalar(arvore).call("reproduzir", id)


func _ready() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.load(CONFIG)
	for id: String in CANAIS:
		var nome_canal: String = CANAIS[id]
		if AudioServer.get_bus_index(nome_canal) < 0:
			var indice: int = AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(indice, nome_canal)
			AudioServer.set_bus_send(indice, "Master")
		_aplicar(id, float(config.get_value("audio", id, VOLUME_PADRAO[id])))
	for i: int in range(4):
		var reprodutor: AudioStreamPlayer = AudioStreamPlayer.new()
		reprodutor.bus = CANAIS["efeitos"]
		add_child(reprodutor)
		_reprodutores.append(reprodutor)
	get_tree().node_added.connect(_ligar_botao)
	_ligar_existentes(get_tree().root)


func _ligar_existentes(no: Node) -> void:
	_ligar_botao(no)
	for filho: Node in no.get_children():
		_ligar_existentes(filho)


func _ligar_botao(no: Node) -> void:
	if not no is BaseButton:
		return
	var botao: BaseButton = no as BaseButton
	botao.pressed.connect(func() -> void:
		_gesto = true
		reproduzir("clicar"))
	botao.button_down.connect(func() -> void:
		botao.self_modulate = Color("#c4d9ef")
		Movimento.criar(botao).tween_property(botao, "self_modulate", Color.WHITE, Movimento.BOTAO / Movimento.velocidade()))
	botao.mouse_entered.connect(func() -> void:
		if not botao.disabled and Time.get_ticks_msec() - _ultimo_hover >= 65:
			_ultimo_hover = Time.get_ticks_msec()
			reproduzir("passar"))


func reproduzir(id: String) -> void:
	if _reprodutores.is_empty() or not SONS.has(id) or DisplayServer.get_name() == "headless" or (OS.has_feature("web") and not _gesto):
		return
	var som: AudioStreamPlayer = _reprodutores[_fila]
	som.bus = CANAIS["musica"] if id in VINHETAS else CANAIS["efeitos"]
	som.stream = SONS[id]
	som.play()
	_fila = (_fila + 1) % _reprodutores.size()


func _exit_tree() -> void:
	for som: AudioStreamPlayer in _reprodutores:
		som.stop()
		som.stream = null


func volume(id: String) -> float:
	return float(_volume.get(id, VOLUME_PADRAO[id]))


func definir_volume(id: String, novo: float) -> void:
	_aplicar(id, novo)
	var config: ConfigFile = ConfigFile.new()
	config.load(CONFIG)
	config.set_value("audio", id, volume(id))
	config.save(CONFIG)


func _aplicar(id: String, novo: float) -> void:
	var nivel: float = clampf(novo, 0.0, 1.0)
	var indice: int = AudioServer.get_bus_index(CANAIS[id])
	AudioServer.set_bus_mute(indice, is_zero_approx(nivel))
	AudioServer.set_bus_volume_linear(indice, nivel)
	_volume[id] = nivel
