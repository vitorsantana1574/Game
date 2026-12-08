extends SceneTree
## Distribuição das notas das partidas oficiais entre rivais (Estatisticas.notas), por posição.
## Uso: godot --headless --path . -s res://tools/calibracao/calibrar_notas.gd -- [partidas]

func _initialize() -> void:
	_executar.call_deferred()


func _executar() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var n: int = int(args[0]) if args.size() > 0 else 200
	var jogo: Node = root.get_node("Jogo")
	jogo.saves.pasta = "user://calibrar_notas_tmp"
	seed(7)
	jogo.nova_carreira({"nome": "Calibração", "dificuldade": "normal", "slot": 0})
	var c: Carreira = jogo.carreira
	var rivais: Array = c.rivais.values()
	var por_posicao: Dictionary = {}
	var vencedores: Array[float] = []
	var perdedores: Array[float] = []
	var destaques: Dictionary = {}
	for i: int in range(n):
		var a: Organizacao = rivais[i % rivais.size()]
		var b: Organizacao = rivais[(i * 7 + 3) % rivais.size()]
		if a == b:
			continue
		var r: Dictionary = PartidaOficial.jogar(c, a, b, a.id, {}, hash([i, "notas"]), false)
		if i % 10 == 0:
			print("partida ", i)
		for id: String in r.get("linhas", {}):
			var linha: Dictionary = r["linhas"][id]
			var lista: Array = por_posicao.get(linha["posicao"], [])
			lista.append(float(linha["nota"]))
			por_posicao[linha["posicao"]] = lista
			if linha["time"] == r["vencedor"]:
				vencedores.append(float(linha["nota"]))
			else:
				perdedores.append(float(linha["nota"]))
		var d: String = str(r.get("destaque", ""))
		if not d.is_empty():
			var pos: String = r["linhas"][d]["posicao"]
			destaques[pos] = int(destaques.get(pos, 0)) + 1
	for posicao: String in por_posicao:
		print("%-9s %s" % [posicao, _resumo(por_posicao[posicao])])
	print("vencedor  %s" % _resumo(vencedores))
	print("perdedor  %s" % _resumo(perdedores))
	print("destaque por posição: %s" % destaques)
	jogo.saves.excluir(0)
	quit()


func _resumo(lista: Array) -> String:
	lista.sort()
	var soma: float = 0.0
	for v: float in lista:
		soma += v
	var media: float = soma / maxi(1, lista.size())
	var var_: float = 0.0
	for v: float in lista:
		var_ += (v - media) * (v - media)
	return "n=%d média=%.2f dp=%.2f min=%.1f p10=%.1f p90=%.1f max=%.1f" % [lista.size(), media, sqrt(var_ / maxi(1, lista.size())),
		lista[0], lista[int(lista.size() * 0.1)], lista[int(lista.size() * 0.9)], lista[-1]]
