extends RefCounted
## Quadros das pessoas da sede em páginas: carrega pouco antes de usar e solta as antigas.
## Cada página é um par: `_cor` (cor + recorte) e `_luz` (sol, lâmpadas, LEDs + máscara de pele e cabelo).

const PASTA: String = "res://assets/sprites/sede/viva/"
const LIMITE: int = 5
const FUNDOS: Array[String] = ["fundo_dia", "fundo_quente", "fundo_led", "brilho"]

static var _fundos: Dictionary = {}   # ficam na memória: são grandes e a sede abre muitas vezes

var dados: Dictionary = {}
var _paginas: Dictionary = {}
var _fila: Array[Array] = []
var _uso: int = 0
var _paralelo: bool = OS.has_feature("threads")
var _prontas: Array[Array] = []
var _trava: Mutex = Mutex.new()
var _tarefas: Array[int] = []


func abrir() -> bool:
	var lido: Variant = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "fitas.json"))
	if lido is Dictionary:
		dados = lido
	return not dados.is_empty()


func quadros(fita: String) -> Array:
	return dados["fitas"][fita]["q"]


## Devolve {"cor", "luz"} quando a página está na memória; senão pede e devolve {}.
func pagina(fita: String, numero: int) -> Dictionary:
	var chave: String = "%s_%d" % [fita, numero]
	_uso += 1
	if _paginas.has(chave):
		var guardada: Dictionary = _paginas[chave]
		guardada["uso"] = _uso
		return guardada if guardada.has("luz") and guardada.has("cor") else {}
	if numero < 0 or numero >= dados["fitas"][fita]["t"].size():
		return {}
	_paginas[chave] = {"uso": _uso, "fita": fita}
	for parte: String in ["cor", "luz"]:
		if _paralelo:
			_tarefas.append(WorkerThreadPool.add_task(_ler.bind(chave, parte)))
		else:
			_fila.append([chave, parte])
	return {}


## Chame uma vez por quadro: cria as texturas que ficaram prontas.
func processar(delta: float = 0.0) -> void:
	if not _paralelo:
		_ler_da_fila(maxf(6.0, delta * 500.0))
	_trava.lock()
	var chegaram: Array[Array] = _prontas
	_prontas = []
	_trava.unlock()
	for item: Array in chegaram:
		if _paginas.has(item[0]) and item[2] != null:
			_paginas[item[0]][item[1]] = ImageTexture.create_from_image(item[2])
	for i: int in range(_tarefas.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_tarefas[i]):
			WorkerThreadPool.wait_for_task_completion(_tarefas[i])
			_tarefas.remove_at(i)
	if not chegaram.is_empty():
		_soltar_antigas()


## Ao sair da tela: espera as leituras em andamento, senão o jogo pode travar no fechamento.
func fechar() -> void:
	for tarefa: int in _tarefas:
		WorkerThreadPool.wait_for_task_completion(tarefa)
	_tarefas.clear()
	_fila.clear()
	_paginas.clear()
	_prontas.clear()


## Lê agora, sem esperar (abertura da tela, testes e "reduzir animações").
func garantir(fita: String, numero: int) -> void:
	var chave: String = "%s_%d" % [fita, numero]
	var guardada: Dictionary = _paginas.get(chave, {"uso": 0, "fita": fita})
	_paginas[chave] = guardada
	for parte: String in ["cor", "luz"]:
		if not guardada.has(parte):
			guardada[parte] = ImageTexture.create_from_image(imagem(chave + "_" + parte))


## Sem threads: num passo lê, no outro prepara as versões menores, e para quando o tempo do quadro acaba.
## Em computador lento o quadro já é longo, então cabe mais de um passo e ninguém fica sem imagem.
func _ler_da_fila(limite_ms: float) -> void:
	var inicio: int = Time.get_ticks_usec()
	while not _fila.is_empty():
		var item: Array = _fila[0]
		if item.size() == 2:
			item.append(_abrir_imagem(item[0] + "_" + item[1]))
		else:
			if item[2] != null:
				item[2].generate_mipmaps()
			_prontas.append(_fila.pop_front())
		if Time.get_ticks_usec() - inicio > limite_ms * 1000.0:
			return


## Ainda há imagem na fila (só acontece sem threads).
func carregando() -> bool:
	return not _fila.is_empty()


static func fundo(nome: String) -> ImageTexture:
	if not _fundos.has(nome):
		_fundos[nome] = ImageTexture.create_from_image(imagem(nome))
	return _fundos[nome]


static func imagem(nome: String) -> Image:
	var nova: Image = _abrir_imagem(nome)
	if nova:
		nova.generate_mipmaps()   # sem isto o cabelo cintila com a câmera afastada
	return nova


static func _abrir_imagem(nome: String) -> Image:
	var nova: Image = Image.new()
	if nova.load_webp_from_buffer(FileAccess.get_file_as_bytes(PASTA + nome + ".webp")) != OK:
		push_error("Não foi possível ler %s." % nome)
		return null
	return nova


func _ler(chave: String, parte: String) -> void:
	var lida: Image = imagem(chave + "_" + parte)
	_trava.lock()
	_prontas.append([chave, parte, lida])
	_trava.unlock()


func _soltar_antigas() -> void:
	var por_fita: Dictionary = {}
	for chave: String in _paginas:
		if _paginas[chave].has("cor") and _paginas[chave].has("luz"):
			por_fita.get_or_add(_paginas[chave]["fita"], []).append(chave)
	for fita: String in por_fita:
		var lista: Array = por_fita[fita]
		if lista.size() <= LIMITE:
			continue
		lista.sort_custom(func(a: String, b: String) -> bool: return _paginas[a]["uso"] < _paginas[b]["uso"])
		for i: int in range(lista.size() - LIMITE):
			_paginas.erase(lista[i])
