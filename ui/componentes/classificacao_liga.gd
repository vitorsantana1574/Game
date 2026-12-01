extends GridContainer

const Tema = preload("res://ui/temas/tema_abertura.gd")
const DADOS: Array[String] = ["jogos", "vitorias", "derrotas", "saldo", "pontos"]
const LEGENDA: Array[String] = ["J", "V", "D", "Saldo", "Pts"]


func apresentar(liga: Dictionary) -> void:
	columns = 7
	add_theme_constant_override("h_separation", 6)
	add_theme_constant_override("v_separation", 8)
	_celula("#", 25)
	_celula("Equipe", 0, Tema.SUAVE)
	for texto: String in LEGENDA:
		_celula(texto, 41 if texto == "Saldo" else 29)
	for linha: Dictionary in liga.get("tabela", []):
		var time: Dictionary = linha["time"]
		var minha: bool = bool(time.get("eh_jogador", false))
		var cor: Color = Tema.VERDE if minha else Tema.TEXTO
		_celula(str(linha["posicao"]), 25, cor)
		var nome: Label = _celula(time["nome"], 0, cor)
		var tempo: int = int(linha.get("tempo_medio_vitorias", 0))
		var detalhe: String = "%s · %d jogos · %d vitórias · %d derrotas · %d pontos · saldo %d" % [
			time["nome"], linha["jogos"], linha["vitorias"], linha["derrotas"], linha["pontos"], linha["saldo"]]
		if int(linha["vitorias"]) > 0:
			detalhe += " · tempo médio das vitórias %02d:%02d" % [floori(tempo / 60.0), tempo % 60]
		nome.tooltip_text = detalhe
		nome.accessibility_name = detalhe
		for chave: String in DADOS:
			_celula(str(linha[chave]), 41 if chave == "saldo" else 29, cor)


func _celula(texto: String, largura: int, cor: Color = Tema.SUAVE) -> Label:
	var item: Label = Label.new()
	item.text = texto
	item.custom_minimum_size.x = largura
	item.add_theme_font_size_override("font_size", 14)
	item.add_theme_color_override("font_color", cor)
	item.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item.mouse_filter = Control.MOUSE_FILTER_PASS
	if largura == 0:
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(item)
	return item


static func ultimo_resultado(liga: Dictionary) -> Dictionary:
	var ultimo: Dictionary = {}
	for jogo: Dictionary in liga.get("jogos", []):
		if jogo["jogado"] and (jogo["a"]["eh_jogador"] or jogo["b"]["eh_jogador"]):
			ultimo = jogo
	for serie: Dictionary in liga.get("series", []):
		if not (serie["a"]["eh_jogador"] or serie["b"]["eh_jogador"]) or serie["jogos"].is_empty():
			continue
		if int(serie["dia"]) >= int(ultimo.get("dia", 0)):
			var jogo: Dictionary = serie["jogos"][-1].duplicate()
			jogo.merge({"dia": serie["dia"], "a": serie["a"], "b": serie["b"]})
			ultimo = jogo
	return ultimo


static func resumo_jogo(jogo: Dictionary) -> String:
	var mandante: Dictionary = jogo["a"]
	var visitante: Dictionary = jogo["b"]
	var meu: Dictionary = mandante if mandante["eh_jogador"] else visitante
	var rival: Dictionary = visitante if mandante["eh_jogador"] else mandante
	var desfecho: String = "Vitória" if jogo["vencedor"] == meu["id"] else "Derrota"
	if jogo.get("wo", false):
		return "%s por W.O. · %s" % [desfecho, rival["nome"]]
	var abates: Dictionary = jogo["abates"]
	var lado: String = "a" if mandante["eh_jogador"] else "b"
	var outro: String = "b" if lado == "a" else "a"
	return "%s por %d a %d · %s" % [desfecho, abates[lado], abates[outro], rival["nome"]]
