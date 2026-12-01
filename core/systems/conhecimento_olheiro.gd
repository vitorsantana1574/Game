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
static func maestria_estimada(olheiro: int, jogador: Jogador, campeao_id: String) -> int:
	var r: Dictionary = regras()
	var real: int = int(jogador.dominio_campeoes.get(campeao_id, 0))
	if revela_favoritos(olheiro) and DominioCampeoes.e_principal(real):
		return real
	var estimativa: int = int(r["maestria_suposta"])
	var partidas: int = int(jogador.partidas_por_campeao.get(campeao_id, 0))
	if partidas > 0:
		estimativa = maxi(estimativa, mini(int(r["historico_maximo"]),
			int(r["historico_base"]) + int(r["historico_por_partida"]) * partidas))
	return estimativa


static func rendimento_estimado(olheiro: int, jogador: Jogador, campeao_id: String) -> float:
	return DominioCampeoes.rendimento_da_maestria(maestria_estimada(olheiro, jogador, campeao_id))


## Potencial que o time enxerga num jogador que quer contratar: olheiro bom erra pouco; ruim, muito.
## A semente fixa (observador + jogador) faz o mesmo time ter sempre a mesma opinião sobre o mesmo jogador.
static func potencial_estimado(olheiro: int, observador_id: String, jogador: Jogador) -> int:
	var r: Dictionary = regras()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([observador_id, jogador.id, "potencial"])
	var erro: float = lerpf(float(r["erro_potencial_maximo"]), float(r["erro_potencial_minimo"]), clampf(olheiro / 100.0, 0.0, 1.0))
	var visto: float = float(jogador.potencial) + rng.randfn(0.0, erro)
	return clampi(roundi(maxf(visto, jogador.nivel_geral())), 1, 100)
