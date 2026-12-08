extends RefCounted
## Testes da aparência por partes (corpo, pele, cabelo, cor do cabelo, barba, óculos). 08/12.

const PASTA_TESTE: String = "user://testes_saves"

var executor: Object


func antes_de_cada() -> void:
	Jogo.saves.pasta = PASTA_TESTE
	for slot: int in range(SistemaSaves.TOTAL_SLOTS):
		Jogo.saves.excluir(slot)
	Jogo.encerrar_draft()
	Jogo.nova_carreira({"nome": "Vale Rift", "dificuldade": "normal"})


func _valida(aparencia: Dictionary) -> bool:
	if aparencia.size() != Aparencia.PARTES.size():
		return false
	for parte: String in Aparencia.PARTES:
		if not Aparencia.existe(parte, str(aparencia.get(parte, ""))):
			return false
	return true


func _todas_as_pessoas() -> Array:
	var c: Carreira = Jogo.carreira
	var pessoas: Array = []
	pessoas.append_array(c.mercado)
	pessoas.append_array(c.organizacao.elenco)
	for time: Organizacao in c.rivais.values():
		pessoas.append_array(time.elenco)
		if time.tecnico != null:
			pessoas.append(time.tecnico)
	return pessoas


func teste_gerar_e_estavel_e_completo() -> void:
	var a: Dictionary = Aparencia.gerar("j000123")
	executor.verificar(_valida(a), "todas as seis partes, com opções que existem")
	executor.igual(Aparencia.gerar("j000123"), a, "o mesmo id dá sempre a mesma pessoa")
	executor.verificar(Aparencia.gerar("j000124") != a, "outro id dá outra pessoa")
	executor.verificar(Aparencia.gerar("j000123", "jogador", 5) != a, "o número antigo muda o sorteio")


func teste_toda_pessoa_da_carreira_tem_aparencia_valida() -> void:
	var pessoas: Array = _todas_as_pessoas()
	executor.verificar(pessoas.size() > 100, "muita gente na carreira (%d)" % pessoas.size())
	var invalidas: int = 0
	var combinacoes: Dictionary = {}
	for pessoa: Variant in pessoas:
		if not _valida(pessoa.aparencia):
			invalidas += 1
		combinacoes[str(pessoa.aparencia)] = true
	executor.igual(invalidas, 0, "ninguém sem aparência válida")
	# Com quase 40 mil combinações, repetir é raro.
	executor.verificar(combinacoes.size() >= int(pessoas.size() * 0.97), "quase todos diferentes (%d de %d)" % [combinacoes.size(), pessoas.size()])


func teste_variedade_de_cada_parte() -> void:
	var contagem: Dictionary = {}
	for i: int in range(2000):
		var a: Dictionary = Aparencia.gerar("v%05d" % i)
		for parte: String in Aparencia.PARTES:
			var chave: String = "%s:%s" % [parte, a[parte]]
			contagem[chave] = int(contagem.get(chave, 0)) + 1
	for parte: String in Aparencia.PARTES:
		for opcao: Dictionary in Aparencia.regras()["partes"][parte]:
			if float(opcao.get("peso", 1)) > 0.0:
				executor.verificar(contagem.has("%s:%s" % [parte, opcao["id"]]), "a opção %s de %s aparece" % [opcao["id"], parte])
	# Frequência segue o peso: o corpo comum é o mais visto; grisalho é raro em jogador.
	executor.verificar(int(contagem.get("biotipo:medio_medio", 0)) > int(contagem.get("biotipo:baixo_forte", 0)), "corpo comum mais visto que baixo e forte")
	executor.verificar(int(contagem.get("cor_cabelo:grisalho", 0)) < 60, "grisalho raro em jogador (%d de 2000)" % int(contagem.get("cor_cabelo:grisalho", 0)))


func teste_tecnicos_tem_outro_perfil() -> void:
	var grisalhos: int = 0
	var oculos: int = 0
	var jogadores_oculos: int = 0
	for i: int in range(1000):
		var t: Dictionary = Aparencia.gerar("t%05d" % i, "tecnico")
		var j: Dictionary = Aparencia.gerar("t%05d" % i, "jogador")
		grisalhos += 1 if t["cor_cabelo"] == "grisalho" else 0
		oculos += 1 if t["oculos"] != "nenhum" else 0
		jogadores_oculos += 1 if j["oculos"] != "nenhum" else 0
	executor.verificar(grisalhos > 200, "muitos técnicos grisalhos (%d de 1000)" % grisalhos)
	executor.verificar(oculos > jogadores_oculos, "técnico usa mais óculos (%d contra %d)" % [oculos, jogadores_oculos])
	executor.verificar(_valida(Jogo.carreira.rivais.values()[0].tecnico.aparencia), "técnico rival com aparência válida")
	var tecnico: Tecnico = Jogo.carreira.rivais.values()[0].tecnico
	executor.igual(tecnico.resumo(Jogo.carreira.dia)["aparencia"], tecnico.aparencia, "a ficha do técnico traz a aparência")


func teste_ficha_traz_as_partes() -> void:
	var alvo: Jogador = Jogo.carreira.mercado[0]
	var ficha: Dictionary = Jogo.detalhe_jogador(alvo.id)
	executor.igual(ficha["aparencia"], alvo.aparencia, "detalhe_jogador traz a aparência")
	ficha["aparencia"]["pele"] = "mudado"
	executor.verificar(alvo.aparencia["pele"] != "mudado", "a ficha é uma cópia")


func teste_catalogo_para_a_arte() -> void:
	var catalogo: Dictionary = Jogo.catalogo_aparencia()
	executor.igual(catalogo.keys().size(), 6, "seis partes")
	executor.igual(catalogo["biotipo"].size(), 9, "nove corpos")
	executor.verificar(catalogo["pele"][0].has("cor") and catalogo["pele"][0].has("nome"), "pele com cor e nome")
	executor.verificar(not catalogo["cabelo"][0].has("peso") and not catalogo["cabelo"][0].has("peso_tecnico"), "sem os pesos")
	executor.verificar(catalogo["biotipo"][0].has("altura") and catalogo["biotipo"][0].has("porte"), "corpo com altura e porte")


func teste_save_novo_guarda_as_partes() -> void:
	var c: Carreira = Jogo.carreira
	var alvo: Jogador = c.mercado[3]
	var antes: Dictionary = alvo.aparencia.duplicate()
	var tecnico_rival: Tecnico = c.rivais.values()[1].tecnico
	var tecnico_antes: Dictionary = tecnico_rival.aparencia.duplicate()
	executor.verificar(Jogo.salvar().get("ok", false), "salvou")
	executor.verificar(Jogo.carregar(Jogo.slot_atual).get("ok", false), "carregou")
	executor.igual(Jogo.carreira.jogador_do_mercado(alvo.id).aparencia, antes, "jogador volta igual")
	executor.igual(Jogo.carreira.rivais.values()[1].tecnico.aparencia, tecnico_antes, "técnico volta igual")


func teste_save_antigo_com_numero_vira_partes() -> void:
	var dados: Dictionary = Jogo.carreira.para_dicionario()
	for j: Dictionary in dados["mercado"]:
		j["aparencia"] = 7.0   # JSON devolve número como float
	dados["mercado"][1]["aparencia"] = 12.0
	dados["mercado"][2].erase("aparencia")
	for time: Dictionary in dados["rivais"]:
		if time.get("tecnico", {}) is Dictionary and not (time.get("tecnico", {}) as Dictionary).is_empty():
			time["tecnico"]["aparencia"] = 3.0
	var antiga: Carreira = Carreira.de_dicionario(dados)
	var a: Jogador = antiga.mercado[0]
	executor.verificar(_valida(a.aparencia), "número antigo virou partes válidas")
	executor.igual(a.aparencia, Aparencia.gerar(a.id, "jogador", 8), "conversão estável (número + id)")
	executor.verificar(antiga.mercado[0].aparencia != antiga.mercado[3].aparencia, "o mesmo número antigo não deixa duas pessoas iguais")
	executor.igual(antiga.mercado[2].aparencia, Aparencia.gerar(antiga.mercado[2].id), "sem o campo, sai do id")
	var tecnico: Tecnico = antiga.rivais.values()[0].tecnico
	executor.verificar(tecnico == null or _valida(tecnico.aparencia), "técnico antigo convertido")
	# Duas conversões dão o mesmo resultado.
	executor.igual(Carreira.de_dicionario(dados).mercado[0].aparencia, a.aparencia, "converter de novo dá o mesmo")


func teste_opcao_removida_da_configuracao_e_trocada() -> void:
	var a: Dictionary = Aparencia.gerar("j000555")
	var quebrada: Dictionary = a.duplicate()
	quebrada["cabelo"] = "moicano_que_nao_existe"
	quebrada.erase("oculos")
	var corrigida: Dictionary = Aparencia.normalizar(quebrada, "j000555")
	executor.verificar(_valida(corrigida), "volta válida")
	executor.igual(corrigida["pele"], a["pele"], "o que existe fica")
	executor.igual(corrigida["cabelo"], Aparencia.normalizar(quebrada, "j000555")["cabelo"], "a troca é sempre a mesma")
	executor.igual(Aparencia.normalizar(a, "j000555"), a, "aparência válida não muda")
