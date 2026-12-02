#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Modelo rápido da agenda semanal (proposta de 02/12): energia, carga, indisposição, satisfação, ego e custo.

Não é o jogo: é a planilha de balanceamento que dá os números da proposta (docs/propostas/agenda_treino_ego.md).
Simula uma temporada de liga (52 semanas, 1 jogo oficial por semana e 3 MD5 seguidas no fim) para jogadores de
Resistência 30, 50 e 80 e ego 30 e 80, em vários planos de semana. Mede:
  - evolução bruta por mês (soma dos ganhos, antes dos fatores de idade/potencial/técnico), comparada ao
    plano automático de hoje (1,30 por mês);
  - energia nos dias de jogo, dias perdidos por indisposição, satisfação no fim e custo mensal.

Uso: python3 tools/prototipos/simulador_agenda.py [temporadas]
"""
import random
import statistics
import sys

REFERENCIA_AUTOMATICO = 1.30  # pontos brutos por mês do plano automático de hoje (evolucao.gd)

# --- Regras propostas ------------------------------------------------------------------------------
MODALIDADES = {
    # ganhos brutos por turno, custo de energia (Resistência 50), dinheiro por turno
    "x1":       {"ganhos": {"micro": 0.024, "farm": 0.014}, "energia": -6, "custo": 0, "treino": True, "maestria": 0.7},
    "farm":     {"ganhos": {"farm": 0.032}, "energia": -4, "custo": 0, "treino": True},
    "analise":  {"ganhos": {"macro": 0.026, "mental": 0.006}, "energia": -2, "custo": 0, "treino": True},
    "interna":  {"ganhos": {"macro": 0.040, "micro": 0.010}, "energia": -5, "custo": 0, "treino": True},
    "descanso": {"ganhos": {}, "energia": 3, "custo": 0, "treino": False},
    "relaxar":  {"ganhos": {"mental": 0.004, "resistencia": 0.004}, "energia": 4.5, "custo": 60, "treino": False, "satisfacao": 0.8},
    "psicologico": {"ganhos": {"mental": 0.016, "resistencia": 0.010}, "energia": 3, "custo": 150, "treino": False, "ego": -0.3},
}
NOITE = (2.0, 3.0, 0.07)      # recuperação de toda noite: 2 + 3 × Resistência/100 + 7% do que falta para 100
                              # (cansado dorme melhor: a energia se acomoda num nível que depende do plano)
CUSTO_RESISTENCIA = (1.3, 0.6)  # custo de energia × (1,3 − 0,6 × Resistência/100)
PARTIDA_OFICIAL = 12          # por jogo (já existe); MD5 = 3 a 5 jogos no mesmo dia
MONOTONIA_LIVRE = 5           # a partir do 6º turno da mesma modalidade na semana, cada turno rende metade
ENERGIA_BAIXA = 50            # treino abaixo disso rende metade
CARGA_LIVRE = 8               # turnos de treino por semana sem irritar (o modelo Equilibrado)
# Indisposição (gripe, dor no punho, nas costas): chance por dia
INDISPOSICAO_BASE = 0.0015
INDISPOSICAO_ENERGIA = 0.012  # cresce até isso com a energia indo de 50 a 0
INDISPOSICAO_CARGA = 0.004    # por turno de treino acima de CARGA_LIVRE na semana anterior
# Satisfação
VOLTA_AO_NORMAL = 0.12        # por semana, a satisfação anda 12% do caminho até 60
CARGA_SATISFACAO = 1.0        # por turno acima de CARGA_LIVRE (ego > 60: ×1,5)
SEMANA_LEVE = 0.5             # semana com 4 ou mais turnos leves
RELAXAR_TETO_SEMANA = 3.0
EVENTO_TIME = (1500, 4.0)     # confraternização mensal: custo do time, satisfação de todos

PLANOS = {
    # 12 turnos (manhã e tarde, de segunda a sábado); domingo é o dia do jogo oficial para os relacionados
    "Equilibrado": ["x1", "analise", "farm", "descanso", "x1", "interna", "analise", "descanso",
                    "x1", "farm", "relaxar", "descanso"],
    "Leve":        ["x1", "descanso", "analise", "relaxar", "farm", "descanso", "analise", "descanso",
                    "x1", "relaxar", "descanso", "descanso"],
    "Intenso":     ["x1", "analise", "x1", "farm", "interna", "analise", "x1", "descanso",
                    "farm", "analise", "interna", "descanso"],
    "Sem descanso": ["x1", "analise", "x1", "farm", "interna", "analise", "x1", "farm",
                     "x1", "analise", "interna", "farm"],
    "Intenso compensado": ["x1", "analise", "x1", "farm", "interna", "analise", "x1", "relaxar",
                           "farm", "analise", "interna", "descanso"],
    "Só X1":       ["x1", "x1", "x1", "descanso", "x1", "x1", "x1", "descanso",
                    "x1", "x1", "x1", "descanso"],
    "Bom gestor":  ["x1", "analise", "farm", "descanso", "x1", "interna", "analise", "relaxar",
                    "x1", "farm", "descanso", "descanso"],
}


def simular(plano, resistencia, ego, rng, evento=False, semanas=52):
    r = resistencia / 100
    energia, satisfacao, ego_atual = 100.0, 60.0, float(ego)
    ganhos, maestria = 0.0, 0.0
    energia_jogos, dias_fora, custo = [], 0, 0
    carga_anterior, fora_ate = 0, -1
    for semana in range(semanas):
        contagem, carga, leves = {}, 0, 0
        satisfacao_relaxar = 0.0
        md5 = semana >= semanas - 3
        for dia in range(7):
            dia_abs = semana * 7 + dia
            doente = dia_abs <= fora_ate
            jogo = dia == 6
            if jogo and not doente:
                jogos = rng.choice([3, 4, 5]) if md5 else 1
                energia_jogos.append(energia)
                energia -= PARTIDA_OFICIAL * jogos * (CUSTO_RESISTENCIA[0] - CUSTO_RESISTENCIA[1] * r)
                ganhos += 0.5 * sum(MODALIDADES["analise"]["ganhos"].values()) * jogos
                maestria += 0.5 * jogos
            elif not jogo:
                for turno in range(2):
                    atividade = "descanso" if doente else plano[dia * 2 + turno]
                    if satisfacao < 10 and MODALIDADES[atividade]["treino"]:
                        atividade = "descanso"  # recusa treinar
                    m = MODALIDADES[atividade]
                    if m["treino"]:
                        contagem[atividade] = contagem.get(atividade, 0) + 1
                        carga += 1
                        fator = 0.5 if contagem[atividade] > MONOTONIA_LIVRE else 1.0
                        if energia < ENERGIA_BAIXA:
                            fator *= 0.5
                        if satisfacao < 25:
                            fator *= 0.7
                        ganhos += fator * sum(m["ganhos"].values())
                        maestria += fator * m.get("maestria", 0)
                        energia += m["energia"] * (CUSTO_RESISTENCIA[0] - CUSTO_RESISTENCIA[1] * r)
                    else:
                        leves += 1
                        ganhos += sum(m["ganhos"].values())
                        energia += m["energia"] * (1 + 0.6 * (r - 0.5))
                        custo += m["custo"]
                        satisfacao_relaxar += m.get("satisfacao", 0)
                        ego_atual += m.get("ego", 0)
            energia = min(100.0, energia + NOITE[0] + NOITE[1] * r + NOITE[2] * (100 - max(0.0, energia)))
            energia = max(0.0, energia)
            # indisposição
            if dia_abs > fora_ate:
                p = INDISPOSICAO_BASE + INDISPOSICAO_ENERGIA * max(0.0, (50 - energia) / 50) \
                    + INDISPOSICAO_CARGA * max(0, carga_anterior - CARGA_LIVRE)
                if rng.random() < p:
                    duracao = rng.randint(1, 3) if rng.random() < 0.8 else rng.randint(5, 10)
                    fora_ate = dia_abs + duracao
                    dias_fora += duracao
        # satisfação da semana
        satisfacao += (60 - satisfacao) * VOLTA_AO_NORMAL
        excesso = max(0, carga - CARGA_LIVRE)
        satisfacao -= excesso * CARGA_SATISFACAO * (1.5 if ego_atual > 60 else 1.0)
        if leves >= 4:
            satisfacao += SEMANA_LEVE
        satisfacao += min(RELAXAR_TETO_SEMANA, satisfacao_relaxar)
        satisfacao += 1 if rng.random() < 0.5 else -1  # vitória ou derrota
        if evento and semana % 4 == 0:
            satisfacao += EVENTO_TIME[1]
            custo += EVENTO_TIME[0] / 7
        satisfacao = max(0.0, min(100.0, satisfacao))
        carga_anterior = carga
    meses = semanas * 7 / 30
    return {"evolucao": ganhos / meses / REFERENCIA_AUTOMATICO, "maestria": maestria / meses,
            "energia_jogo": statistics.mean(energia_jogos[:-3]) if len(energia_jogos) > 3 else 0,
            "energia_md5": statistics.mean(energia_jogos[-3:]), "dias_fora": dias_fora,
            "satisfacao": satisfacao, "custo_mes": custo / meses}


def main():
    temporadas = int(sys.argv[1]) if len(sys.argv) > 1 else 300
    rng = random.Random(7)
    print("Plano              Res  Ego  evolução  maestria/mês  energia jogo  energia MD5  dias fora  satisfação  R$/mês")
    for nome, plano in PLANOS.items():
        for res in (30, 50, 80):
            for ego in (30, 80):
                rs = [simular(plano, res, ego, rng, evento=nome in ("Bom gestor", "Intenso compensado")) for _ in range(temporadas)]
                media = {k: statistics.mean(x[k] for x in rs) for k in rs[0]}
                print("%-18s %3d  %3d   %5.2f      %5.1f        %5.1f        %5.1f        %4.1f      %5.1f   %6.0f" % (
                    nome, res, ego, media["evolucao"], media["maestria"], media["energia_jogo"], media["energia_md5"],
                    media["dias_fora"], media["satisfacao"], media["custo_mes"]))


if __name__ == "__main__":
    main()
