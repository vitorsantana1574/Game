extends Node
## No navegador, a arte da sede vem num pacote à parte (`sede.zip`), baixado enquanto o jogador está no menu.
## No computador ela já está no jogo e isto não faz nada.

signal pronto
signal falhou

const INDICE: String = "res://assets/sprites/sede/viva/fitas.json"
const ARQUIVO: String = "sede.zip"
const DESTINO: String = "/tmp/sede.zip"   # memória do navegador; o `download_file` do HTTPRequest não grava nada na Web
const NOME: String = "PacoteSede"
const TENTATIVAS: int = 3

var _pedido: HTTPRequest
var _tentativa: int = 0


static func disponivel() -> bool:
	return FileAccess.file_exists(INDICE)


## Devolve quem está baixando (ou null se já está tudo aqui). Pode chamar quantas vezes quiser.
static func comecar(arvore: SceneTree) -> Node:
	if disponivel() or not OS.has_feature("web"):
		return null
	var existente: Node = arvore.root.get_node_or_null(NOME)
	if existente:
		return existente
	var novo: Node = load("res://ui/componentes/pacote_sede.gd").new()
	novo.name = NOME
	arvore.root.add_child.call_deferred(novo)
	return novo


func _ready() -> void:
	_pedido = HTTPRequest.new()
	_pedido.download_chunk_size = 4 * 1024 * 1024   # lê um pedaço por quadro: no tamanho padrão seriam 600 quadros
	_pedido.request_completed.connect(_chegou)
	add_child(_pedido)
	_baixar()


func _baixar() -> void:
	_tentativa += 1
	var base: String = str(JavaScriptBridge.eval("new URL('.', document.baseURI).href", true))
	if _pedido.request(base + ARQUIVO) != OK:
		_chegou(HTTPRequest.RESULT_CANT_CONNECT, 0, [], [])


func tentar_de_novo() -> void:
	_tentativa = 0
	_baixar()


## " (12 MB)" enquanto baixa. O navegador não diz o tamanho total.
func andamento() -> String:
	var feito: int = _pedido.get_downloaded_bytes()
	return " (%d MB)" % roundi(feito / 1048576.0) if feito > 524288 else ""


func _chegou(resultado: int, codigo: int, _cabecalhos: PackedStringArray, corpo: PackedByteArray) -> void:
	if resultado == HTTPRequest.RESULT_SUCCESS and codigo == 200 and _abrir(corpo):
		pronto.emit()
		queue_free()
	elif _tentativa < TENTATIVAS:
		get_tree().create_timer(2.0 * _tentativa).timeout.connect(_baixar)
	else:
		falhou.emit()


func _abrir(corpo: PackedByteArray) -> bool:
	var arquivo: FileAccess = FileAccess.open(DESTINO, FileAccess.WRITE)
	if arquivo == null or not arquivo.store_buffer(corpo):
		return false
	arquivo.close()
	return ProjectSettings.load_resource_pack(DESTINO) and disponivel()
