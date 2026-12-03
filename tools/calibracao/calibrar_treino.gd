extends SceneTree
## Compara a evolução de um ano pela agenda (SistemaTreino) com o plano automático de hoje (SistemaEvolucao).
## Uso: godot --headless --path . -s res://tools/calibracao/calibrar_treino.gd -- [jogadores] [idade mínima] [idade máxima] [Resistência fixa]
## Mostra, por modelo, o ganho médio de cada atributo em um ano e a razão contra o automático.
## Meta (proposta de 03/12): Equilibrado e "do técnico" perto de 1,0; Intenso perto de 1,25.


func _initialize() -> void:
	var argumentos: PackedStringArray = OS.get_cmdline_user_args()
	var quantidade: int = int(argumentos[0]) if argumentos.size() > 0 else 300
	var idade_min: int = int(argumentos[1]) if argumentos.size() > 1 else 17
	var idade_max: int = int(argumentos[2]) if argumentos.size() > 2 else 28
	var resistencia: int = int(argumentos[3]) if argumentos.size() > 3 else -1
	var gerador: GeradorJogadores = GeradorJogadores.new(12345, 0, {})
	var base: Array[Jogador] = []
	for i: int in range(quantidade):
		base.append(gerador.gerar({"idade": idade_min + i % (idade_max - idade_min + 1)}))
		if resistencia >= 0:
			base[-1].atributos["resistencia"] = resistencia
	var tecnico: Tecnico = Tecnico.new()
	tecnico.atributos = {"macro": 60, "conhecimento": 60, "olheiro": 50}
	var automatico: Dictionary = _ano_automatico(base, tecnico)
	print("Automático: ", _formatar(automatico))
	for modelo: String in ["do_tecnico", "equilibrado", "intenso", "leve"]:
		var ganhos: Dictionary = _ano_agenda(base, tecnico, modelo)
		print("%-12s %s | razão %.2f" % [modelo, _formatar(ganhos), _total(ganhos) / _total(automatico)])
	quit()


func _copias(base: Array[Jogador]) -> Array[Jogador]:
	var lista: Array[Jogador] = []
	for jogador: Jogador in base:
		lista.append(Jogador.de_dicionario(jogador.para_dicionario()))
	return lista


func _ano_automatico(base: Array[Jogador], tecnico: Tecnico) -> Dictionary:
	var jogadores: Array[Jogador] = _copias(base)
	for mes: int in range(12):
		for jogador: Jogador in jogadores:
			SistemaEvolucao.evoluir_mes(jogador, tecnico)
	return _ganhos(base, jogadores)


func _ano_agenda(base: Array[Jogador], tecnico: Tecnico, modelo: String) -> Dictionary:
	var jogadores: Array[Jogador] = _copias(base)
	var time: Organizacao = Organizacao.new()
	time.tecnico = tecnico
	time.agenda = {"modelo": modelo}
	var f_tecnico: float = SistemaEvolucao.fator_tecnico(tecnico)
	for dia: int in range(1, 361):
		for jogador: Jogador in jogadores:
			if SistemaTreino.dia_da_semana(dia) == 6 and dia >= 35 and dia <= 300:
				SistemaEnergia.gastar_partida(jogador, true)  # um jogo oficial por semana na temporada
				SistemaTreino._concentracao(jogador, f_tecnico)
			else:
				for atividade: String in SistemaTreino.atividades_do_dia(time, jogador, dia):
					SistemaTreino.aplicar_atividade(time, jogador, atividade, dia, f_tecnico)
			SistemaTreino._noite(jogador)
			if SistemaTreino.dia_da_semana(dia) == 6:
				var st: Dictionary = SistemaTreino.estado(jogador)
				st["carga"] = 0
				st["contagem"] = {}
			if (dia - 1) % 30 == 0 and dia > 1:
				SistemaEvolucao.queda_mes(jogador)
		if SistemaTreino.dia_da_semana(dia) == 5:
			_energia_media += jogadores.reduce(func(a: float, j: Jogador) -> float: return a + j.energia, 0.0) / jogadores.size()
			_semanas += 1
	print("  energia média na véspera do jogo: %.1f" % (_energia_media / maxi(1, _semanas)))
	_energia_media = 0.0
	_semanas = 0
	return _ganhos(base, jogadores)


var _energia_media: float = 0.0
var _semanas: int = 0


func _ganhos(antes: Array[Jogador], depois: Array[Jogador]) -> Dictionary:
	var soma: Dictionary = {}
	for i: int in range(antes.size()):
		for atributo: String in Jogador.ATRIBUTOS:
			var a: float = float(antes[i].atributos[atributo]) + float(antes[i].progresso.get(atributo, 0.0))
			var b: float = float(depois[i].atributos[atributo]) + float(depois[i].progresso.get(atributo, 0.0))
			soma[atributo] = float(soma.get(atributo, 0.0)) + (b - a) / antes.size()
	return soma


func _total(ganhos: Dictionary) -> float:
	var total: float = 0.0
	for atributo: String in ganhos:
		total += ganhos[atributo]
	return total


func _formatar(ganhos: Dictionary) -> String:
	var partes: PackedStringArray = []
	for atributo: String in Jogador.ATRIBUTOS:
		partes.append("%s %+.2f" % [atributo, ganhos[atributo]])
	return " · ".join(partes) + " (total %+.2f)" % _total(ganhos)
