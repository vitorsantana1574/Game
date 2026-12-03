class_name Organizacao
extends RefCounted
## A organização de e-sports do jogador (ou de um rival).

const MAXIMO_ELENCO: int = 10
## Id da organização do jogador (os rivais usam o id de data/config/liga.json).
const ID_JOGADOR: String = "jogador"

var id: String = ID_JOGADOR
var nome: String = ""
var sigla: String = ""
## Cor do time (#RRGGBB), para tabelas e placares. Vazia na organização do jogador (usa a bandeira).
var cor: String = ""
## Perfil financeiro dos rivais: "rico" | "estavel" | "modesto" (data/config/liga.json). Vazio no jogador.
var perfil: String = ""
## Etapas seguidas abaixo do que a diretoria espera (rivais: muitas seguidas derrubam o técnico).
var etapas_ruins: int = 0
## Colocações finais das etapas disputadas: [{"ano", "etapa", "liga", "posicao"}], da mais antiga para a mais nova.
var historico: Array[Dictionary] = []
## Janela de transferências em que o rival está agindo ("ano:fase") e quantas contratações já fez nela.
var janela_atual: String = ""
## Rivais: multiplicador da receita pela dificuldade (rivais mais fortes precisam de mais dinheiro para pagar
## os salários e continuar fortes). 1 no Normal.
var fator_receita: float = 1.0
var contratacoes_janela: int = 0
var dinheiro: int = 0
## Reputação de 0 a 100. Ver docs/GDD.md, seção 8.9.
var reputacao: float = 10.0
var elenco: Array[Jogador] = []
var tecnico: Tecnico = null
## Titulares: posição -> id do jogador. Posições sem titular ficam de fora.
var titulares: Dictionary = {}
## Salários que deveriam ter sido pagos e não foram (reais) e há quantos meses.
var salarios_atrasados: int = 0
var meses_em_atraso: int = 0
## Posição na última etapa disputada (1 a 8), ou 0 sem histórico. Define a verba da liga.
var ultima_posicao: int = 0
## Empréstimo ativo: {} ou {"valor", "meses", "parcela", "parcelas_restantes", "parcelas_atrasadas", "divida_atrasada"}
var emprestimo: Dictionary = {}
## Bandeira desenhada na criação: PNG em base64 (ver Bandeira.validar). "" = arte padrão.
var bandeira_png: String = ""
## Agenda semanal (SistemaTreino, 03/12). Só o time do jogador usa:
## {"modelo": id do modelo ou lista de 14 atividades, "por_jogador": {id: lista de 14}}.
var agenda: Dictionary = {}
## Capitão do elenco ("" = nenhum).
var capitao_id: String = ""
## Convivência do time: {"confraternizacao_mes", "derrotas_seguidas", "tecnico_treino": {"atributo", "ate", "ganho"}}.
var convivencia: Dictionary = {}


func eh_jogador() -> bool:
	return id == ID_JOGADOR


func jogador_por_id(id_jogador: String) -> Jogador:
	for jogador: Jogador in elenco:
		if jogador.id == id_jogador:
			return jogador
	return null


func eh_titular(id_jogador: String) -> bool:
	return titulares.values().has(id_jogador)


## Sigla curta: a configurada ou as iniciais do nome (até 3 letras).
func sigla_ou_iniciais() -> String:
	if not sigla.is_empty():
		return sigla
	var letras: String = ""
	for palavra: String in nome.split(" ", false):
		letras += palavra.substr(0, 1).to_upper()
	if letras.length() < 2:
		letras = nome.substr(0, 3).to_upper()
	return letras.substr(0, 3)


## Nível médio dos titulares (0 se faltar titular).
func forca_titulares() -> float:
	var soma: float = 0.0
	var n: int = 0
	for posicao: String in titulares:
		var jogador: Jogador = jogador_por_id(str(titulares[posicao]))
		if jogador:
			soma += jogador.nivel_geral(posicao)
			n += 1
	return soma / 5.0 if n > 0 else 0.0


## Soma dos salários mensais de jogadores e técnico.
func folha_mensal() -> int:
	var total: int = 0
	for jogador: Jogador in elenco:
		if jogador.contrato:
			total += jogador.contrato.salario
	if tecnico and tecnico.contrato:
		total += tecnico.contrato.salario
	return total


func para_dicionario() -> Dictionary:
	var jogadores: Array[Dictionary] = []
	for jogador: Jogador in elenco:
		jogadores.append(jogador.para_dicionario())
	return {
		"id": id,
		"nome": nome,
		"sigla": sigla,
		"cor": cor,
		"perfil": perfil,
		"etapas_ruins": etapas_ruins,
		"historico": historico,
		"janela_atual": janela_atual,
		"fator_receita": fator_receita,
		"contratacoes_janela": contratacoes_janela,
		"dinheiro": dinheiro,
		"reputacao": reputacao,
		"elenco": jogadores,
		"tecnico": tecnico.para_dicionario() if tecnico else {},
		"titulares": titulares,
		"salarios_atrasados": salarios_atrasados,
		"meses_em_atraso": meses_em_atraso,
		"ultima_posicao": ultima_posicao,
		"emprestimo": emprestimo,
		"bandeira_png": bandeira_png,
		"agenda": agenda,
		"capitao_id": capitao_id,
		"convivencia": convivencia,
	}


static func de_dicionario(dados: Dictionary) -> Organizacao:
	var organizacao: Organizacao = Organizacao.new()
	organizacao.id = str(dados.get("id", ID_JOGADOR))
	organizacao.nome = str(dados["nome"])
	organizacao.sigla = str(dados.get("sigla", ""))
	organizacao.cor = str(dados.get("cor", ""))
	organizacao.perfil = str(dados.get("perfil", ""))
	organizacao.etapas_ruins = int(dados.get("etapas_ruins", 0))
	organizacao.janela_atual = str(dados.get("janela_atual", ""))
	organizacao.fator_receita = float(dados.get("fator_receita", 1.0))
	organizacao.contratacoes_janela = int(dados.get("contratacoes_janela", 0))
	for item: Dictionary in dados.get("historico", []):
		organizacao.historico.append({"ano": int(item["ano"]), "etapa": int(item["etapa"]),
			"liga": str(item["liga"]), "posicao": int(item["posicao"])})
	organizacao.dinheiro = int(dados["dinheiro"])
	organizacao.reputacao = float(dados["reputacao"])
	for jogador: Dictionary in dados["elenco"]:
		organizacao.elenco.append(Jogador.de_dicionario(jogador))
	var tecnico_dados: Dictionary = dados.get("tecnico", {})
	if not tecnico_dados.is_empty():
		organizacao.tecnico = Tecnico.de_dicionario(tecnico_dados)
	for posicao: String in dados.get("titulares", {}):
		organizacao.titulares[posicao] = str(dados["titulares"][posicao])
	organizacao.salarios_atrasados = int(dados.get("salarios_atrasados", 0))
	organizacao.meses_em_atraso = int(dados.get("meses_em_atraso", 0))
	organizacao.ultima_posicao = int(dados.get("ultima_posicao", 0))
	organizacao.bandeira_png = str(dados.get("bandeira_png", ""))
	organizacao.agenda = (dados.get("agenda", {}) as Dictionary).duplicate(true)
	organizacao.capitao_id = str(dados.get("capitao_id", ""))
	organizacao.convivencia = (dados.get("convivencia", {}) as Dictionary).duplicate(true)
	var emprestimo_dados: Dictionary = dados.get("emprestimo", {})
	for chave: String in emprestimo_dados:
		organizacao.emprestimo[chave] = int(emprestimo_dados[chave])
	return organizacao
