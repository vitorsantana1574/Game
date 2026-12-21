extends RefCounted
## Elementos de apresentação usados em mais de uma tela de gestão.

const V = preload("res://ui/componentes/estilo_liga.gd")
const Tema = preload("res://ui/temas/estilo.gd")
const DICA_FAS: String = "Os fãs crescem com reputação, títulos, acesso e Mundial."
const AMBAR: Color = Color("#f1b66b")
const ERROS: Dictionary = {
	"sem_tecnico": "O clube está sem técnico.",
	"ja_de_ferias": "As férias já começaram.",
	"treinando": "Espere o fim do curso para marcar as férias.",
	"sem_cansaco": "Ainda não precisa de descanso.",
	"de_ferias": "O treino fica disponível após as férias.",
	"ja_feito": "O clube já fez o bootcamp desta janela.",
	"em_andamento": "O elenco já está no bootcamp.",
	"nao_classificado": "Só para quem vai ao Mundial.",
	"sem_elenco": "São necessários pelo menos cinco jogadores.",
	"sem_dinheiro": "O caixa não cobre esse valor.",
	"fora_da_janela": "O bootcamp acontece na pausa de junho ou antes do Mundial.",
	"dia_de_jogo": "Há jogo oficial no período escolhido.",
	"sem_patrocinio": "O clube está sem patrocinador.",
	"proposta_inexistente": "A proposta saiu da lista.",
	"evento_inexistente": "Esse convite já expirou.",
	"opcao_invalida": "Essa opção saiu da lista.",
}


static func erro(resultado: Dictionary) -> String:
	var mensagens: Dictionary = resultado.get("erros", resultado.get("erro", {}))
	var textos: PackedStringArray
	for valor: Variant in mensagens.values():
		textos.append(str(ERROS.get(str(valor), str(valor))))
	return "Tente novamente." if textos.is_empty() else "\n".join(textos)


static func ferias(tecnico: Dictionary) -> String:
	var dados: Dictionary = tecnico.get("ferias", {})
	if dados.is_empty():
		return ""
	var prefixo: String = "Afastamento por esgotamento até " if dados.get("forcadas", false) else "De férias até "
	return prefixo + V.dia(int(dados["volta_no_dia"]))


static func fans(valor: int) -> String:
	if valor < 1000:
		return V.inteiro(valor) + " fãs"
	var unidade: float = 1000000.0 if valor >= 1000000 else 1000.0
	var numero: String = ("%.1f" % (valor / unidade)).trim_suffix(".0").replace(".", ",")
	return numero + (" mi fãs" if unidade == 1000000.0 else " mil fãs")


static func variacao_fas(valor: int) -> String:
	return ("+" if valor > 0 else "−" if valor < 0 else "") + V.inteiro(absi(valor)) + " este mês"


static func cartao(pai: Node, titulo: String, borda: Color = Tema.BORDA) -> BoxContainer:
	var fundo: PanelContainer = V.painel(pai, Tema.ELEVADA, borda, 12)
	var corpo: BoxContainer = V.linha(fundo, 7, true)
	if not titulo.is_empty():
		V.rotulo(corpo, titulo, 22, Tema.TEXTO)
	return corpo


static func bootcamp(pai: Node, janela: Dictionary, hoje: int, dinheiro: int, iniciar: Callable, com_arte: bool = false) -> void:
	if janela.is_empty():
		return
	var ativo: Dictionary = janela.get("ativo", {})
	var motivo: String = str(janela.get("motivo", ""))
	var painel: BoxContainer = cartao(pai, "Bootcamp" if not ativo.is_empty() else "Bootcamp · " + str(janela["nome"]),
		Tema.AZUL_FORTE if not ativo.is_empty() or motivo.is_empty() else Tema.BORDA)
	painel.name = "CartaoBootcamp"
	if not ativo.is_empty():
		var dias: int = int(ativo["ate"]) - int(ativo["inicio"]) + 1
		var atual: int = clampi(hoje - int(ativo["inicio"]) + 1, 1, dias)
		V.texto_longo(painel, "Bootcamp até " + V.dia(int(ativo["ate"])), 18, Tema.VERDE)
		var barra: ProgressBar = ProgressBar.new()
		barra.max_value = dias
		barra.value = atual
		barra.show_percentage = false
		barra.custom_minimum_size.y = 9
		painel.add_child(barra)
		V.rotulo(painel, "Dia %d de %d · Treinos +50%%" % [atual, dias], Tema.LEGENDA, Tema.SUAVE)
		return
	var corpo: BoxContainer = painel
	if com_arte:
		var linha: BoxContainer = V.linha(painel, 18)
		var arte: Texture2D = load("res://assets/sprites/sede/bootcamp_aurora.webp")
		V.imagem(linha, arte, Vector2(224, 120))
		corpo = V.linha(linha, 5, true)
		corpo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	V.texto_longo(corpo, "%d dias · Treinos +50%% · Energia cheia ao final" % int(janela["dias"]), Tema.CORPO)
	V.texto_longo(corpo, "%s  ·  %d pessoas × %s" % [V.moeda(int(janela["custo"])), int(janela["pessoas"]),
		V.moeda(roundi(float(janela["custo"]) / maxi(1, int(janela["pessoas"]))))], 19)
	V.texto_longo(corpo, "Comece até " + V.dia(int(janela["ultimo_inicio"])), Tema.LEGENDA)
	if not motivo.is_empty():
		var aviso: String = "Falta %s no caixa." % V.moeda(maxi(0, int(janela["custo"]) - dinheiro)) if motivo == "sem_dinheiro" else str(ERROS.get(motivo, "Indisponível nesta data."))
		V.texto_longo(corpo, aviso, Tema.LEGENDA, AMBAR)
	var botao: Button = V.botao(corpo, "Começar bootcamp", iniciar, true)
	botao.disabled = not motivo.is_empty()
	botao.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


class BarraCansaco:
	extends Control

	var cansaco: float

	func _ready() -> void:
		custom_minimum_size.y = 37

	func _draw() -> void:
		var largura: float = size.x - 2
		var anterior: float = 0.0
		var faixas: Array[float] = [40.0, 60.0, 85.0, 100.0]
		var cores: Array[Color] = [Color("#73d6b6"), Color("#ecd37c"), Color("#eead69"), Color("#f08081")]
		for i: int in faixas.size():
			var cor: Color = cores[i]
			draw_rect(Rect2(1 + largura * anterior / 100.0, 8, largura * (faixas[i] - anterior) / 100.0 - 1, 8), cor.darkened(0.64))
			var cheio: float = clampf(cansaco, anterior, faixas[i]) - anterior
			if cheio > 0:
				draw_rect(Rect2(1 + largura * anterior / 100.0, 8, largura * cheio / 100.0, 8), cor)
			anterior = faixas[i]
		var limite: float = 1 + largura * 0.6
		draw_line(Vector2(limite, 4), Vector2(limite, 20), Color.WHITE, 2)
		draw_string(ThemeDB.fallback_font, Vector2(limite - 7, 34), "60", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
