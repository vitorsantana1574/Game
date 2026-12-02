# Proposta: agenda semanal, treino e ego

> **Situação:** proposta para aprovação do dono do projeto, escrita pelo Claude em 02/12/2026. Completa as seções 6.1, 6.5 e 6.6 do GDD com regras e números. Os números são ponto de partida: depois da aprovação, eu os ajusto no simulador de temporadas até baterem com as metas da seção 9.

## 1. O que muda para quem joga

Hoje o elenco treina sozinho, no plano automático do técnico, e todo dia é descanso. Com esta proposta, o gestor passa a decidir:

1. **o que cada jogador faz em cada dia da semana**: treinar, descansar ou relaxar;
2. **em que cada um melhora**: Micro, Farm, Macro, Mental, Resistência ou domínio de campeões;
3. **quanto cansa o elenco**: a energia gasta no treino aparece nas MD5 e no mundial;
4. **como lida com as pessoas**: conversas, promessas e capitão, porque treino pesado e banco irritam, principalmente quem tem ego alto.

A ideia central: **não existe agenda perfeita.** Treinar mais faz o time evoluir mais rápido, mas cansa e irrita. Treinar uma coisa só rende cada vez menos. E o melhor plano para um jovem de potencial é diferente do melhor plano para um veterano.

## 2. Agenda semanal

- A semana tem 7 dias, e cada jogador faz **uma atividade por dia**.
- O gestor monta um **modelo de semana** que se repete sozinho até ser trocado. Pode montar um modelo para o time inteiro e mudar dias de jogadores específicos.
- **Dia de jogo oficial** ocupa o dia de quem joga, sem treino. Os reservas que não jogam fazem a atividade marcada.
- **Modelos prontos**, para quem não quer montar tudo:

| Modelo | Semana | Para quê |
|---|---|---|
| Leve | 3 treinos, 2 relaxar, 2 descanso | Semana de playoff, elenco cansado, satisfação baixa |
| Equilibrado | 5 treinos variados, 1 relaxar, 1 descanso | Padrão. Rende o mesmo que o plano automático de hoje |
| Intenso | 6 treinos, 1 descanso | Pré-temporada e pausas. Evolui mais, cansa e irrita |
| Do técnico | O técnico decide pelo foco de cada jogador | Quem prefere delegar. Quanto melhor o técnico, melhor o plano |

- **Os rivais** continuam no plano do técnico deles. Isso mantém o equilíbrio já calibrado e a simulação rápida.

## 3. Modalidades

Os ganhos abaixo são por sessão (um dia). Eles passam pelos mesmos fatores da evolução de hoje: idade, distância até o potencial, valor atual do atributo e qualidade do técnico. Ou seja, o jovem de potencial ganha bem mais do que o veterano com a mesma sessão.

| Modalidade | Ganhos por sessão | Energia | Observações |
|---|---|---|---|
| **X1 entre jogadores** | Micro 0,045 · Farm 0,025 · domínio: campeão principal +1,2, secundário +0,6 | −8 | A única que treina campeão. O gestor escolhe até 2 campeões. |
| **Treino puro de farm** | Farm 0,06 | −5 | Não treina campeão. Para o suporte quase não rende, e a tela avisa. |
| **Análise de partidas** | Macro 0,05 · Mental 0,01 | −3 | Treino de cabeça: cansa pouco. |
| **Partida interna titulares × reservas** | Macro 0,075 · Micro 0,02 | −6 (todos os 10) | Exige 10 jogadores. É o treino de Macro mais forte. Ver 3.2. |
| **Dia de relaxar** | Mental 0,01 · Resistência 0,01 · satisfação +1,5 | recupera 130% de um descanso | De graça. |
| **Acompanhamento psicológico** | Mental 0,03 · Resistência 0,02 · ego −0,5 | recupera como descanso | R$ 250 por sessão. Na Fase 2, o psicólogo contratado deixa de cobrar por sessão. |
| **Descanso** | nada | recupera 100% | — |

### 3.1 Regras que impedem uma modalidade de dominar

- **Monotonia:** a partir da 4ª sessão da mesma modalidade na semana, cada sessão extra rende 60% da anterior. Variar compensa.
- **Energia baixa rende menos:** treino com energia abaixo de 50 rende metade e conta em dobro para a carga (ver 5.1).
- **Atributo alto sobe devagar e jovem sobe rápido:** isso já existe na evolução de hoje e continua igual.
- **Partida oficial também ensina:** cada jogo oficial vale meia sessão de análise para quem joga. O banco não ganha isso.
- **A queda com a idade continua:** a partir de 27 anos o Micro cai, depois o Farm, a Resistência, o Macro e o Mental (GDD 8.14). Treinar desacelera a queda, mas não a apaga.

**Medida de referência:** o modelo Equilibrado dá, por mês, perto do que o plano automático dá hoje (cerca de 1,3 ponto bruto somando os atributos, antes dos fatores). A meta da calibração é:
- uma agenda bem pensada para cada jogador rende até **20% a mais** que o plano automático;
- o modelo Intenso rende cerca de **15% a mais**, mas o elenco chega cansado e irritado.

### 3.2 Partida interna titulares × reservas

- É simulada de forma resumida, como as partidas entre rivais, e o resultado aparece no resumo da semana.
- O reserva que vence o duelo da posição dele ganha **satisfação +2**.
- Se um reserva vencer o titular da posição em **duas internas seguidas**, o gestor recebe um aviso: "X está pedindo vaga". Recusar a vaga a ele duas vezes conta como banco prolongado (−3 de satisfação a mais).
- Não dá experiência: experiência continua vindo só de jogo oficial (GDD 8.14).

### 3.3 Domínio de campeões

- O X1 sobe a maestria do campeão principal (+1,2 por sessão) e do secundário (+0,6). O ganho diminui perto do topo: multiplica por (100 − maestria) / 60, com no mínimo 0,2.
- **Escala:** levar um campeão de Conhecido (41) a Main (80) leva cerca de 40 sessões de X1 com ele como principal, umas 8 semanas de foco. Chegar a Mono (95) leva bem mais.
- Jogar o campeão em partida oficial dá +0,5.
- **Desgaste (opcional, ver decisões):** o Main ou Mono que fica 60 dias sem jogar nem treinar perde 1 ponto por semana até 80.
- **Patch novo** é o momento de treinar: a força escondida dos campeões muda, e quem treina o campeão certo primeiro sai na frente.

## 4. Energia

A energia já existe nas partidas (GDD 6.1). A agenda acrescenta o custo do treino e muda a recuperação:

- **A recuperação diária depende do dia:** 100% num dia de descanso, 130% num dia de relaxar, 50% num dia de treino. Hoje ela é 6 + 8 × Resistência/100 por dia, ou 10 para Resistência 50.
- **O custo do treino segue a Resistência,** como o das partidas: Resistência alta gasta menos.
- **Exemplos para Resistência 50, ao longo de uma semana de liga com o jogo oficial:**
  - Equilibrado: sobra energia (cerca de +14 por semana), então o jogador fica perto de 100 e o modelo não pesa na liga.
  - Intenso: perde de 5 a 12 por semana, conforme as modalidades. Com muito X1, em umas 3 semanas joga abaixo de 70, e o Micro e o Macro começam a cair.
  - Leve: recupera rápido (cerca de +35 por semana). Quem sai cansado de uma MD5 volta ao normal em poucos dias. É o modelo das semanas de playoff e do mundial.

## 5. Satisfação, ego e lealdade

Os três já existem como números. Hoje só a satisfação mexe, e pouco: cai com salário atrasado e bloqueia a renovação abaixo de 40. A proposta dá vida aos três seguindo a regra do GDD: **as ferramentas atenuam, nunca resolvem.**

### 5.1 Satisfação (0 a 100)

**Volta devagar para 60**, 2 pontos por semana, quando nada acontece.

| Faz subir | Faz descer |
|---|---|
| Vitória oficial +1; título +10 | Derrota oficial −1; 3 derrotas seguidas −3 a mais |
| Titular que jogou a semana +1 | Reserva sem jogo oficial no mês −4 (ego alto: dobro) |
| Semana com 2 ou mais dias leves (relaxar ou descanso) +1 | **Carga:** cada dia de treino além de 5 na semana −2 (ego alto: 1,5 vez) |
| Promessa cumprida +5 | Promessa quebrada −20 |
| Elogio +5 (ver 5.4) | Cobrança −4 (ver 5.4) |
| Salário acima de 1,3 vez a média do elenco +1 por mês | Salário atrasado −15 (já existe) |

**O que a satisfação causa:**
- **abaixo de 40:** não renova (já existe) e aceita proposta de rival com mais facilidade;
- **abaixo de 25:** pede para sair (vira aviso e notícia) e treina com 70% de rendimento;
- **abaixo de 10:** recusa treinar. Só joga, e rende 3% a menos nas partidas.

### 5.2 Ego (1 a 100, traço oculto até ser revelado)

Muda pouco e devagar. Revisto uma vez por mês.

| Sobe | Desce |
|---|---|
| Título +3 | Sequência de 3 derrotas −2 |
| Melhor nota do time no mês +2 | Perder a titularidade para um colega melhor −3 |
| Receber proposta de rival +2 | Cada ano acima de 27 −1 (fica mais calmo) |
| Ganhar muito acima do elenco (1,5 vez a média) +1 | Acompanhamento psicológico −0,5 por sessão |
| Elogio com ego já acima de 60 +2 | Cobrança −2 |

**O que o ego causa:**
- **a partir de 75:** só assina com cláusula de titular (já existe);
- **acima de 60:** sente o dobro com banco e 1,5 vez com treino pesado; pede 10% a mais na renovação;
- **ego alto com satisfação baixa** é a combinação que obriga a escolher entre manter o craque pagando caro ou vendê-lo.

### 5.3 Lealdade (0 a 100)

| Sobe | Desce |
|---|---|
| Cada mês no time +1, até 60 só pelo tempo | Promessa quebrada −10 |
| Título junto +5 | Salário atrasado −5 |
| Promessa cumprida +3 | Pedir para sair não atendido por 2 meses −5 |
| Veio da base: começa em 40 | — |

**O que a lealdade causa:** desconto na renovação (já existe) e menos chance de aceitar proposta de rival, até −50% de chance com lealdade 100.

### 5.4 Ferramentas do gestor

**Conversa individual.** Uma por jogador a cada 14 dias.

| Conversa | Efeito | Armadilha |
|---|---|---|
| Elogiar | satisfação +5 | Com ego acima de 60, o ego sobe +2. Repetir em menos de 30 dias rende metade. |
| Cobrar | satisfação −4 e ego −2. Com Mental 60 ou mais, treina com 110% de rendimento no mês seguinte | Com ego alto, a satisfação cai o dobro |
| Prometer tempo de jogo | satisfação +8 agora | Compromisso de ser titular em pelo menos metade dos jogos oficiais dos próximos 60 dias. Cumprida: +5 e lealdade +3. Quebrada: −20 e lealdade −10. Não vale para quem já é titular. |

**Capitão.** O gestor escolhe um jogador.
- Com ego até 40 e Mental 60 ou mais, ele segura o elenco: quedas de satisfação do resto do time ficam 20% menores, e a queda de Mental do time quando está atrás no placar fica 10% menor.
- Com ego acima de 60, o efeito se inverte ("briga de egos"): quem tem ego alto perde 1 de satisfação por mês.
- O capitão destituído perde 5 de satisfação.

## 6. Treino do técnico

O técnico treina um dos três atributos dele (Macro, Conhecimento ou Olheiro), só fora dos dias de jogo.

| Duração | Ganho | Custo | Durante o treino |
|---|---|---|---|
| 7 dias | +1 (técnicos até 45 anos) | R$ 3.000 | O time treina como se estivesse sem técnico (rendimento 70%) e o modelo "Do técnico" vira Equilibrado |
| 14 dias | +2 (+1 acima de 45 anos) | R$ 7.000 | Igual |

O técnico com atributo alto sobe mais devagar: +1 só a partir de 85.

## 7. Como a interface vai conversar com a lógica (resumo)

Detalho no CONTRATO depois da aprovação, antes de o GPT precisar.

- **Leitura:** `agenda()` com o modelo da semana e os desvios por jogador; `modalidades()` com custos e ganhos para mostrar na tela; `previsao_semana()` com a energia e a satisfação esperadas de cada jogador no fim da semana, para o gestor ver o efeito antes de confirmar.
- **Ações:** `definir_agenda(modelo, desvios)`, `escolher_campeoes_x1(jogador, principal, secundario)`, `conversar(jogador, tipo)`, `definir_capitao(jogador)`, `treinar_tecnico(atributo, dias)`.
- **Sinais:** `resumo_semana` (ganhos, energia, resultado das internas), `satisfacao_baixa`, `pede_para_sair`, `pede_vaga`, `promessa_cumprida` e `promessa_quebrada`.

## 8. Decisões para você

1. **Uma atividade por dia ou duas (manhã e tarde)?** Recomendo uma: a tela fica simples e já dá escolhas suficientes. Duas dobram as escolhas e o trabalho de calibrar.
2. **Acompanhamento psicológico agora (pago por sessão) ou só na Fase 2, com o psicólogo contratado?** Recomendo agora, por sessão. Ele é a única ferramenta contra o ego antes da Fase 2.
3. **Domínio de campeão se desgasta sem uso?** Recomendo que sim, devagar (só Main e Mono, até 80). Sem desgaste, depois de alguns anos todo mundo é Mono em tudo.
4. **Satisfação abaixo de 10 recusa treinar?** Recomendo que sim: é o tipo de crise que o GDD pede. Recusar treinar é visível e tem solução (conversar, vender ou dispensar).

## 9. Como vou validar antes de entregar

No simulador de temporadas, 3 anos com cada plano (automático, Equilibrado, Intenso e uma agenda montada à mão por jogador):

- o Equilibrado fica a até 5% do plano automático, para os rivais continuarem equilibrados;
- a melhor agenda à mão rende até 20% a mais, e nenhuma modalidade vence sempre (comparo o ganho por ponto de energia de cada uma);
- o Intenso leva jogadores de ego alto para baixo de 40 de satisfação em cerca de 2 meses, se o gestor não compensar com relaxar e conversas;
- a energia do Intenso aparece nas MD5 e no mundial, mas não na liga semanal com o modelo Equilibrado;
- a economia continua sem time no vermelho.
