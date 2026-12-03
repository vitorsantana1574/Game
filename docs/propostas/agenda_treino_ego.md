# Proposta: agenda semanal, treino e ego (revisão 2)

> **Situação:** **aprovada pelo dono em 03/12/2026 e implementada** (`core/systems/treino.gd`, `data/config/treino.json`; contrato na seção 2.9 do CONTRATO). Diferenças da implementação: a agenda começa vazia e só o técnico a preenche sozinho (decisão do dono, 03/12); o modelo "Do técnico" não gasta dinheiro (o relaxar vira descanso), e o Intenso rende cerca de 20% a mais só para quem tem Resistência de 55 para cima. Segunda versão, escrita pelo Claude em 02/12/2026 com as respostas do dono do projeto à primeira. Completa as seções 6.1, 6.5 e 6.6 do GDD. Os números foram testados num modelo de balanceamento (`tools/prototipos/simulador_agenda.py`): uma temporada de liga com um jogo por semana e três MD5 no fim, simulada 300 vezes para cada plano. Depois da aprovação, a calibração final é feita no simulador de temporadas do jogo.

**O que mudou desde a primeira versão, a pedido do dono:**
- **Dois turnos por dia** (manhã e tarde).
- **Relaxar é pago:** hidromassagem, passeio, spa. O descanso continua de graça e passa a ser necessário (seção 4).
- **Indisposições e lesões leves:** dão motivo para descansar e para ter reservas (seção 4.3).
- **Reservas vão aos dias de jogo oficial**, para entrar se alguém passar mal (seção 2.2).
- **Maestria:** sobe com treino e jogo, se desgasta até 60 sem uso, e o título muda (seção 3.3).
- **Ego cresce com o tamanho do palco:** devagar na regional e rápido no mundial, para os custos iniciais caberem no caixa (seção 5.2).
- **Mais formas de subir a satisfação** (seção 5.4), e quem está muito insatisfeito se recusa a treinar.

## 1. A ideia

Não existe agenda perfeita:
- treinar mais faz evoluir mais rápido, mas cansa, irrita e aumenta a chance de alguém ficar de fora;
- descansar não custa nada, mas não ensina nada;
- relaxar recupera mais e deixa o elenco feliz, mas custa dinheiro;
- repetir um treino rende cada vez menos;
- o plano bom para um jovem de Resistência alta é ruim para um veterano de Resistência baixa.

## 2. Agenda

### 2.1 A semana

- Cada jogador tem **dois turnos por dia** (manhã e tarde), sete dias por semana. Cada turno recebe uma atividade.
- O gestor monta um **modelo de semana** que se repete sozinho. Pode montar um modelo para o time e mudar turnos de jogadores específicos.
- Toda noite há recuperação de energia, qualquer que tenha sido o dia.
- **Modelos prontos:**

| Modelo | Turnos de segunda a sábado (12) | Para quê |
|---|---|---|
| Leve | 5 treinos, 5 descansos, 2 relaxar | Semana de playoff, elenco cansado ou irritado |
| Equilibrado | 8 treinos, 3 descansos, 1 relaxar | O padrão: rende o mesmo que o treino automático de hoje |
| Intenso | 10 treinos, 2 descansos | Pré-temporada e pausas: rende uns 25% a mais, cansa e irrita |
| Do técnico | O técnico decide por jogador | Para delegar. Quanto melhor o técnico, melhor o plano |

- **Os rivais** continuam no plano automático do técnico deles, que equivale ao Equilibrado. Assim, o equilíbrio da liga calibrado até aqui continua valendo.
- **Dois turnos não quebram o jogo:** o dia continua sendo processado uma vez, só que com duas atividades. O custo fica na tela, que mostra uma grade de 7 dias por 2 turnos para cada jogador. Por isso os modelos prontos e a cópia de um jogador para outro são importantes.

### 2.2 Dia de jogo oficial: os reservas vão junto

- No dia de um jogo oficial, **titulares e reservas ficam concentrados** e ninguém treina.
- Os reservas assistem ao jogo, o que vale meio turno de análise, e não gastam energia.
- **Se um titular ficar indisposto** no dia (seção 4.3), o reserva da posição entra.
- **Sem reserva da posição**, entra o melhor reserva disponível, com a penalidade de jogar fora da posição.
- **Sem cinco jogadores disponíveis**, o time perde por W.O.
- **Entre os jogos de uma MD3 ou MD5**, o gestor pode trocar titulares por reservas. Isso dá o rodízio que a seção 6.1 do GDD pede para o mundial.

## 3. Modalidades

Ganhos brutos por turno. Eles passam pelos fatores que já existem: idade, distância até o potencial, valor atual do atributo e qualidade do técnico. O jovem de potencial ganha muito mais do que o veterano com o mesmo turno.

| Atividade | Ganhos por turno | Energia por turno (Resistência 50) | Dinheiro |
|---|---|---|---|
| **X1 entre jogadores** | Micro 0,024 · Farm 0,014 · maestria: principal +0,7, secundário +0,35 | −6 | — |
| **Treino puro de farm** | Farm 0,032 | −4 | — |
| **Análise de partidas** | Macro 0,026 · Mental 0,006 | −2 | — |
| **Partida interna titulares × reservas** | Macro 0,040 · Micro 0,010 | −5 (todos os 10) | — |
| **Descanso** | nada | +3 | grátis |
| **Relaxar** (hidromassagem, passeio, spa) | Mental 0,004 · Resistência 0,004 · satisfação +0,8 (até +3 por semana) | +4,5 | R$ 60 por jogador |
| **Acompanhamento psicológico** | Mental 0,016 · Resistência 0,010 · ego −0,3 | +3 | R$ 150 por jogador |

**Observações:**
- O farm puro para o suporte quase não rende, e a tela avisa.
- A partida interna exige 10 jogadores. Um reserva que vence o titular da posição em duas internas seguidas gera o aviso "está pedindo vaga". Recusar a vaga a ele duas vezes conta como banco prolongado (−3 de satisfação).
- O custo de energia do treino segue a Resistência, como o das partidas: Resistência alta gasta menos.

### 3.1 O que impede uma modalidade de dominar

- **Monotonia:** a partir do 6º turno da mesma modalidade na semana, cada turno rende metade.
- **Energia baixa:** treino com energia abaixo de 50 rende metade.
- **Insatisfação:** abaixo de 25, o jogador treina com 70% de rendimento; abaixo de 10, se recusa a treinar (os turnos de treino viram descanso).
- **Jogo oficial ensina:** cada jogo vale meio turno de análise para quem está concentrado.

### 3.2 Resultado no modelo (Resistência 50, uma temporada)

| Plano | Evolução (automático de hoje = 1,00) | Energia nos jogos da liga | Energia nas MD5 | Dias fora por indisposição | Satisfação no fim (ego baixo / alto) | Custo por jogador |
|---|---|---|---|---|---|---|
| Equilibrado | 1,04 | 95 | 76 | 2 | 71 / 71 | R$ 256/mês |
| Leve | 0,68 | 100 | 95 | 2 | 77 / 77 | R$ 512/mês |
| Intenso | 1,24 | 69 | 50 | 10 | 45 / **37** | — |
| Intenso compensado (relaxar 1×/semana + confraternização mensal) | 1,26 | 72 | 53 | 9 | 58 / 50 | R$ 480/mês |
| Sem descanso nenhum | 0,86 | 41 | 26 | 20 | 31 / **17** | — |
| Só X1 | 0,56 | 50 | 34 | 8 | 53 / 49 | — |

**Como ler:**
- **Equilibrado** é a referência: não cansa, quase ninguém fica de fora e rende o mesmo que o treino de hoje.
- **Intenso** rende bem mais, mas o time chega às MD5 com metade da energia, perde jogadores para indisposições e o ego alto fica insatisfeito (abaixo de 40 em uns 3 meses). Compensado com relaxar e confraternização, continua rendendo e a satisfação se segura, mas passa a custar dinheiro. **Essa é a escolha de gestão que o jogo pede.**
- **Sem descanso** rende menos que o Equilibrado: o jogador cansado treina pela metade e fica muito de fora. **Por isso o descanso é necessário, e não um desperdício.**
- **Só X1** é a pior escolha, por causa da monotonia e da energia.
- Com **Resistência 30**, o Intenso rende só 0,74 (o jogador vive cansado). Com **Resistência 80**, rende 1,25 e cansa pouco. Conhecer o elenco faz diferença.
- O resto do ganho de um bom gestor vem de **direcionar** o treino: Micro para quem precisa de Micro, Macro para quem precisa de Macro. Isso o modelo não mostra, porque ele soma os atributos. No jogo, o peso de cada atributo por posição já faz esse direcionamento valer mais, e a meta continua sendo até 20% acima do automático com uma agenda boa e equilibrada.

### 3.3 Maestria com campeões

**Faixas (já existem):** desconhecido até 40 · Conhecido 41 a 79 · Main 80 a 94 · Mono 95 a 100.

**Hoje a maestria não muda nunca:** não sobe nem cai. A proposta:

- **Sobe com X1:** +0,7 por turno no campeão principal e +0,35 no secundário, multiplicado por (100 − maestria) / 60, entre 0,2 e 1,2. Sobe rápido no começo e devagar perto do topo.
- **Sobe jogando:** +0,5 por jogo oficial com o campeão.
- **Meio caminho andado: sim.** Começar de um campeão que o jogador já conhece encurta muito o caminho. Por exemplo, com o campeão como principal em 3 turnos de X1 por semana:
  - de 60 (Conhecido) até Main (80): cerca de 4 meses; com 6 turnos de X1 por semana, uns 2 meses;
  - de 15 (desconhecido) até Main: mais que o dobro do tempo;
  - de Main até Mono (95): muito lento, de propósito. Mono continua raro.
- **Segundo favorito: sim.** É exatamente o uso pensado: manter o favorito com um turno de X1 de vez em quando e treinar outro como principal até virar Main.
- **Desgaste:** campeão Main ou Mono que fica 45 dias sem jogo oficial e sem X1 (como principal ou secundário) perde 1 ponto por semana até chegar a 60. **O título muda junto:** Mono vira Main, Main vira Conhecido. Manter vários Mains exige reservar turnos de X1 para eles, e esse é o custo de ter um leque grande.
- **O jogador gosta de treinar o próprio favorito:** X1 com o favorito como principal dá satisfação +0,3 por turno, até +1 por semana.

## 4. Energia

### 4.1 Recuperação

- **Toda noite:** 2 + 3 × Resistência/100, mais 7% do que falta para chegar a 100. Quem está cansado dorme melhor. Assim, a energia não despenca até zero: ela se acomoda num nível que depende do plano e da Resistência.
- **Turno de descanso:** +3. **Turno de relaxar:** +4,5. Os dois um pouco mais para Resistência alta.
- **Partida oficial:** 12 por jogo (já existe). Uma MD5 tem de 3 a 5 jogos no mesmo dia.

### 4.2 O que a energia faz

- **Abaixo de 70**, Micro e Macro caem na partida, até −15% com energia zero (já existe).
- **Abaixo de 50**, o treino rende metade.
- **Energia baixa aumenta a chance de indisposição** (4.3).

### 4.3 Indisposição e lesões leves

Gripe, dor no punho, dor nas costas: o jogador fica de fora e só descansa.

- **Chance por dia:**
  - 0,15% de base;
  - mais até 1,2%, à medida que a energia cai de 50 a zero;
  - mais 0,4% por turno de treino acima de 8 na semana anterior.
- **Duração:** 8 em cada 10 casos duram de 1 a 3 dias; o resto (lesão por esforço), de 5 a 10 dias.
- **No modelo:** o Equilibrado deixa cada jogador uns 2 dias fora por temporada; o Intenso, uns 10; sem descanso, uns 20.
- **É aqui que os reservas valem:** quem treina pesado precisa de banco.

## 5. Satisfação, ego e lealdade

### 5.1 Satisfação (0 a 100)

Toda semana, anda 12% do caminho de volta para 60.

| Faz subir | Faz descer |
|---|---|
| Vitória +1; título +10 | Derrota −1; 3 derrotas seguidas −3 a mais |
| Titular que jogou a semana +1 | Reserva sem jogo oficial no mês −4 (ego acima de 60: dobro) |
| Semana com 4 ou mais turnos leves (descanso, relaxar ou psicólogo) +0,5 | **Carga:** cada turno de treino acima de 8 na semana −1 (ego acima de 60: −1,5) |
| Relaxar +0,8 por turno (até +3 por semana) | Promessa quebrada −20 |
| As ferramentas da seção 5.4 | Salário atrasado −15 (já existe) |

**O que a satisfação causa:**
- **abaixo de 40:** não renova (já existe) e aceita proposta de rival com mais facilidade;
- **abaixo de 25:** pede para sair (aviso e notícia) e treina com 70% de rendimento;
- **abaixo de 10:** recusa treinar. Só joga, e rende 3% a menos nas partidas.

### 5.2 Ego (1 a 100, traço oculto até ser revelado): cresce com o palco

Para os custos do começo caberem no caixa, o ego cresce devagar enquanto o time é pequeno. **Toda subida de ego é multiplicada pelo tamanho do palco:** ×0,5 na liga regional, ×1 na nacional e ×1,5 no mundial. As descidas não mudam. Um jogador de ego alto contratado na regional dá pouco trabalho no primeiro ano; quando o time sobe e começa a ganhar, o ego aparece justamente quando o caixa já é maior.

| Sobe (antes do multiplicador do palco) | Desce |
|---|---|
| Título +3 | 3 derrotas seguidas −2 |
| Melhor nota do time no mês +2 | Perder a titularidade para um colega melhor −3 |
| Receber proposta de rival +2 | Cada aniversário acima de 27 −1 |
| Ganhar 1,5 vez a média do elenco +1 por mês | Acompanhamento psicológico −0,3 por turno |
| Elogio com ego já acima de 60 +2 | Cobrança −2 |

**O que o ego causa:**
- **a partir de 75:** só assina com cláusula de titular (já existe);
- **acima de 60:** sente o dobro com banco e 1,5 vez com carga; pede 10% a mais na renovação.

### 5.3 Lealdade (0 a 100)

| Sobe | Desce |
|---|---|
| Cada mês no time +1, até 60 só pelo tempo | Promessa quebrada −10 |
| Título junto +5 | Salário atrasado −5 |
| Promessa cumprida +3 | Pedido para sair ignorado por 2 meses −5 |
| Prêmio por desempenho +1 | — |
| Veio da base: começa em 40 | — |

**O que a lealdade causa:** desconto na renovação (já existe) e menos chance de aceitar proposta de rival, até −50% de chance com lealdade 100.

### 5.4 Ferramentas para a satisfação

| Ferramenta | Efeito | Custo ou limite |
|---|---|---|
| **Relaxar** | +0,8 por turno, até +3 por semana; recupera mais energia que o descanso | R$ 60 por turno por jogador |
| **Confraternização do time** | +4 para todo o elenco | R$ 1.500, uma vez por mês |
| **Prêmio por desempenho** (o "bicho") | Satisfação + (valor ÷ salário mensal) × 20, até +6; lealdade +1 | O valor que o gestor quiser; um por jogador por mês |
| **Elogiar** | +5 | Com ego acima de 60, o ego sobe +2. Repetir em menos de 30 dias rende metade. |
| **Cobrar** | −4 e ego −2. Com Mental 60 ou mais, treina com 110% no mês seguinte | Com ego alto, a satisfação cai o dobro |
| **Prometer tempo de jogo** | +8 agora. Cumprida: +5 e lealdade +3 | Ser titular em pelo menos metade dos jogos oficiais dos próximos 60 dias. Quebrada: −20 e lealdade −10. Não vale para quem já é titular. |
| **Aumento antes do fim do contrato** | +10 e lealdade +5 | É uma renovação antecipada, que já existe na negociação |
| **Treinar o campeão favorito** | +0,3 por turno de X1, até +1 por semana | Ocupa turnos que poderiam ir para outro campeão |
| **Capitão bom** (ego até 40, Mental 60 ou mais) | Quedas de satisfação do resto do elenco 20% menores; a queda de Mental do time quando está atrás no placar fica 10% menor | Capitão de ego acima de 60 faz o contrário ("briga de egos": −1 por mês para quem tem ego alto); destituir custa −5 ao capitão |

Conversas: uma por jogador a cada 14 dias. Na Fase 2, a estrutura da gaming house e o staff (psicólogo e outros) entram como mais ferramentas.

## 6. Treino do técnico

O técnico treina um dos três atributos dele (Macro, Conhecimento ou Olheiro), só fora dos dias de jogo.

| Duração | Ganho | Custo | Durante o treino |
|---|---|---|---|
| 7 dias | +1 | R$ 3.000 | O time treina como se estivesse sem técnico (rendimento 70%) e o modelo "Do técnico" vira Equilibrado |
| 14 dias | +2 (+1 acima de 45 anos) | R$ 7.000 | Igual |

Com atributo a partir de 85, o ganho é sempre +1.

## 7. Custos e economia

O custo cabe no caixa de um time da regional se o gestor escolher bem. Referência: a regional recebe R$ 12.000 de verba por mês, e o elenco completo custa cerca de R$ 24.000 em salários.

| Escolha | Custo do time por mês (7 jogadores) |
|---|---|
| Equilibrado (1 relaxar por semana) | cerca de R$ 1.800 |
| Leve (2 relaxar por semana) | cerca de R$ 3.600 |
| Intenso sem compensar | R$ 0, pago em cansaço e insatisfação |
| Intenso compensado (relaxar + confraternização) | cerca de R$ 3.300 |
| Psicólogo para um jogador, 4 turnos por mês | R$ 600 |

## 8. Como a interface vai conversar com a lógica (resumo)

Detalho no CONTRATO depois da aprovação, antes de o GPT precisar.

- **Leitura:** `agenda()`, `modalidades()` e `previsao_semana()` (energia, satisfação, risco de indisposição e custo de cada jogador no fim da semana, para o gestor ver o efeito antes de confirmar).
- **Ações:** `definir_agenda(modelo, desvios)`, `copiar_agenda(de, para)`, `escolher_campeoes_x1(jogador, principal, secundario)`, `conversar(jogador, tipo)`, `dar_premio(jogador, valor)`, `confraternizar()`, `definir_capitao(jogador)`, `treinar_tecnico(atributo, dias)` e `trocar_entre_jogos(saindo, entrando)`.
- **Sinais:** `resumo_semana`, `indisposicao`, `satisfacao_baixa`, `pede_para_sair`, `pede_vaga`, `promessa_cumprida`, `promessa_quebrada` e `maestria_mudou_de_faixa`.

## 9. Validação depois de implementar

No simulador de temporadas do jogo, 3 anos com cada plano:

- o Equilibrado fica a até 5% do treino automático de hoje;
- uma agenda direcionada e equilibrada rende até 20% a mais;
- o Intenso sem compensação deixa o ego alto abaixo de 40 em cerca de 3 meses;
- sem descanso nenhum rende menos que o Equilibrado;
- a energia do Intenso aparece nas MD5 e no mundial, não na liga semanal;
- a economia continua sem time no vermelho;
- os rivais continuam equilibrados.
