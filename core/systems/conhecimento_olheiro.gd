class_name ConhecimentoOlheiro
extends RefCounted
## O que um time sabe dos jogadores de outro time (GDD 8.7 e 8.8).
##
## - Todo mundo vê as partidas oficiais: um campeão que o jogador já usou em jogo oficial passa a ser
##   tratado como "deve jogar bem", e quanto mais partidas, mais certeza.
## - Os campeões principais (Main e Mono) só ficam conhecidos com um técnico de olheiro a partir do
##   corte de data/config/draft.json ("olheiro" → "revela_favoritos", 60, a mesma regra do jogador).
## - O resto é suposição neutra: sem informação, o time não sabe em quem focar os banimentos.
## Vale igual para o jogador e para os rivais.


static func regras() -> Dictionary:
	return Dados.draft()["olheiro"]


## O técnico revela os campeões principais dos adversários?
static func revela_favoritos(olheiro: int) -> bool:
	return olheiro >= int(regras()["revela_favoritos"])


## Maestria (0 a 100) que um time de olheiro `olheiro` supõe que o jogador tem no campeão.
## dia: hoje (os jogos dos últimos 90 dias pesam inteiros, os antigos pela metade; -1 conta todos iguais).
## semente: sorteio estável da descoberta parcial (olheiro de 40 a 59), por observador e semana.
static func maestria_estimada(olheiro: int, jogador: Jogador, campeao_id: String, dia: int = -1, semente: int = 0) -> int:
	var r: Dictionary = regras()
	var real: int = int(jogador.dominio_campeoes.get(campeao_id, 0))
	if DominioCampeoes.e_principal(real):
		if revela_favoritos(olheiro) or descobre_por_acaso(olheiro, jogador, campeao_id, semente):
			return real
	var estimativa: int = int(r["maestria_suposta"])
	var partidas: float = partidas_efetivas(jogador, campeao_id, dia)
	if partidas > 0.0:
		estimativa = maxi(estimativa, mini(int(r["historico_maximo"]),
			roundi(float(r["historico_base"]) + float(r["historico_por_partida"]) * partidas)))
	return estimativa


## Olheiro entre 40 e 59: cada Main ou Mono tem chance de ser descoberto (0% com 40, 50% com 59).
static func descobre_por_acaso(olheiro: int, jogador: Jogador, campeao_id: String, semente: int) -> bool:
	var r: Dictionary = regras()
	var minimo: int = int(r["revela_parcial"])
	if olheiro < minimo or revela_favoritos(olheiro):
		return false
	var chance: float = float(r["chance_parcial_maxima"]) * float(olheiro - minimo) / float(int(r["revela_favoritos"]) - 1 - minimo)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([semente, jogador.id, campeao_id, "olheiro"])
	return rng.randf() < chance


## Partidas oficiais com o campeão, com as antigas valendo menos (peso_antigos).
static func partidas_efetivas(jogador: Jogador, campeao_id: String, dia: int) -> float:
	var total: int = int(jogador.partidas_por_campeao.get(campeao_id, 0))
	if total == 0 or dia < 0:
		return float(total)
	var r: Dictionary = regras()
	var recentes: int = 0
	for jogo: Variant in (jogador.treino.get("jogos_campeao", {}) as Dictionary).get(campeao_id, []):
		if dia - int(jogo) <= int(r["recencia_dias"]):
			recentes += 1
	recentes = mini(recentes, total)
	return float(recentes) + float(total - recentes) * float(r["peso_antigos"])


static func rendimento_estimado(olheiro: int, jogador: Jogador, campeao_id: String, dia: int = -1, semente: int = 0) -> float:
	return DominioCampeoes.rendimento_da_maestria(maestria_estimada(olheiro, jogador, campeao_id, dia, semente))


## Potencial que o time enxerga num jogador que quer contratar: olheiro bom erra pouco; ruim, muito.
## A semente fixa (observador + jogador) faz o mesmo time ter sempre a mesma opinião sobre o mesmo jogador.
static func potencial_estimado(olheiro: int, observador_id: String, jogador: Jogador) -> int:
	var r: Dictionary = regras()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([observador_id, jogador.id, "potencial"])
	var erro: float = lerpf(float(r["erro_potencial_maximo"]), float(r["erro_potencial_minimo"]), clampf(olheiro / 100.0, 0.0, 1.0))
	var visto: float = float(jogador.potencial) + rng.randfn(0.0, erro)
	return clampi(roundi(maxf(visto, jogador.nivel_geral())), 1, 100)
