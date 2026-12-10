extends SceneTree
## Calibração do Mundial: simula N anos seguidos (só o torneio, sem as ligas) e mostra quem ganha por região,
## até onde o campeão brasileiro chega, a força das regiões ao longo dos anos e o tempo por torneio.
## Uso: godot --headless --path . -s res://tools/calibracao/calibrar_mundial.gd -- 10 normal


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var anos: int = int(args[0]) if args.size() > 0 else 10
	var dificuldade: String = args[1] if args.size() > 1 else "normal"
	var jogo: Node = root.get_node("Jogo")
	jogo.saves.pasta = "user://calibracao"
	jogo.nova_carreira({"nome": "Calibração", "dificuldade": dificuldade})
	var c: Carreira = jogo.carreira
	var campeoes: Dictionary = {}
	var brasil: Dictionary = {}
	var forcas: Array[String] = []
	var tempo_total: int = 0
	for ano: int in range(1, anos + 1):
		c.dia = SistemaLiga.dia_absoluto(ano, 295)
		# O brasileiro mais forte da Nacional faz o papel de campeão.
		var melhor: String = ""
		var melhor_forca: float = -1.0
		for id: String in c.ligas["nacional"].times:
			var f: float = SistemaMundial.forca_do_time(c.organizacao_por_id(id))
			if f > melhor_forca:
				melhor_forca = f
				melhor = id
		var inicio: int = Time.get_ticks_msec()
		for jogador: Jogador in c.organizacao_por_id(melhor).elenco:
			jogador.energia = float(Dados.balanceamento()["geracao"]["energia_inicial"])
		SistemaMundial.montar(c, melhor, ano)
		var avisos: Array[Dictionary] = []
		for dia_do_ano: int in range(296, 331):
			c.dia = SistemaLiga.dia_absoluto(ano, dia_do_ano)
			SistemaMundial.descansar(c)
			for jogador: Jogador in c.organizacao_por_id(melhor).elenco:
				SistemaEnergia.descansar_dia(jogador)   # no jogo, quem é da liga descansa pelo dia normal
			for _v: int in range(8):
				var antes: int = c.mundial.series.size()
				GestaoLiga._jogar_series_pendentes(c, c.mundial, avisos)
				SistemaMundial.atualizar(c, avisos)
				if c.mundial.series.size() == antes:
					break
		tempo_total += Time.get_ticks_msec() - inicio
		var item: Dictionary = c.mundiais[-1]
		var reg: String = str(item["regiao"][item["campeao"]])
		campeoes[reg] = int(campeoes.get(reg, 0)) + 1
		var fase: String = str(item["colocacao"].get(melhor, "?"))
		brasil[fase] = int(brasil.get(fase, 0)) + 1
		var linha: Array[String] = []
		for r: Dictionary in jogo.regioes_mundiais():
			if r["times"].is_empty():
				linha.append("%s %d" % [r["nome"].substr(0, 4), roundi(melhor_forca)])
				continue
			var media: float = 0.0
			for t: Dictionary in r["times"]:
				media += float(t["forca"])
			linha.append("%s %d" % [r["nome"].substr(0, 4), roundi(media / r["times"].size())])
		forcas.append("  ano %2d: %s · campeão %s (%s) · Brasil: %s" % [ano, ", ".join(linha),
			GestaoLiga.nome_do_time(c, item["campeao"])["nome"], reg, fase])
	print("\n== Mundial: %d anos (%s)" % [anos, dificuldade])
	for l: String in forcas:
		print(l)
	print("  títulos por região: %s" % str(campeoes))
	print("  campeão brasileiro parou em: %s" % str(brasil))
	print("  tempo médio por torneio: %d ms" % (tempo_total / anos))
	var jogos: int = 0
	var md: Dictionary = {}
	for s: Dictionary in c.mundial.series:
		jogos += (s["jogos"] as Array).size()
		var chave: String = "%s MD%d" % [s["fase"], int(s["vitorias_necessarias"]) * 2 - 1]
		md[chave] = int(md.get(chave, 0)) + 1
	print("  último ano: %d séries, %d jogos; formatos %s" % [c.mundial.series.size(), jogos, str(md)])
	quit()
