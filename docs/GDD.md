# MOBA Manager — Documento de Design do Jogo (GDD)

> Documento vivo: registra tudo o que já foi decidido sobre o jogo e o que ainda está em aberto.
> Itens marcados com **[A DEFINIR]** ainda não foram decididos.

Última atualização: 22/11/2026

---

## 1. Visão geral

- **Gênero:** gerenciamento de equipe de e-sports (manager), com foco em administração e estratégia.
- **Referências:** CS Manager, Teamfight Manager, Football Manager (gestão de time); Big Ambitions e Supermarket Simulator (gestão de negócio, como inspiração temática — não em 3D).
- **Nome do jogo:** **MOBA Manager**.
- **Nome do MOBA fictício:** **Crystal Legends**.
- **Premissa:** o jogador é dono e gestor de uma organização de e-sports que disputa ligas de **Crystal Legends**, um MOBA fictício inspirado em League of Legends.
- **Pilar do design:** um jogo de **pura administração de pessoas e números**. Toda mecânica nova deve gerar decisões de gestão.
- **Estrutura em duas camadas:**
  1. **Núcleo (Fase 1):** gerenciar o time — elenco, treinos, draft, partidas simuladas, liga, transferências.
  2. **Negócio (Fase 2):** gerenciar a organização como empresa — gaming house, patrocinadores, loja, staff, finanças.

## 2. Plataforma e tecnologia

- **Motor:** Godot 4.7.2 (versão padrão, GDScript), 2D, renderizador **Compatibility** (necessário para a versão de navegador).
- **Divisão do trabalho:** Claude cuida da lógica; GPT cuida da interface, arte, animações e sons. Detalhes em [ARQUITETURA.md](ARQUITETURA.md).
- **Publicação:** itch.io (gratuito), com versão jogável no navegador. Game Jolt como opção secundária. Steam e Epic descartadas por enquanto (taxa de US$ 100).
- **Repositório:** `vitorsantana1574/Game`.

## 3. Restrições importantes

- **Nada de propriedade intelectual real:** não usar League of Legends, campeões, times, jogadores ou ligas reais. O jogo fictício, os campeões e os times são todos inventados.
- **IA:** código feito com IA não precisa ser declarado nas plataformas. Arte, textos, música ou vozes gerados por IA precisam ser declarados (Steam) e podem ser filtrados por quem usa o filtro "No AI" do itch.io. Preferência: arte de pacotes gratuitos/comprados ou feita à mão.

## 4. Início de jogo (configuração)

Ao começar uma carreira, o jogador escolhe, na tela **Criar Equipe**:

- **Nome da organização:** digitado pelo jogador.
- **Dinheiro inicial:** três opções de capital.
- **Dificuldade dos times rivais:** três opções (iniciantes, equilibrados, experientes).
- **Predefinições prontas:** **Fácil**, **Normal** e **Difícil**, que ajustam dinheiro e rivais de uma vez.
- **Personalizado:** o jogador escolhe o capital e os rivais separadamente.
- **Pesadelo:** predefinição extra, **bloqueada no início**. É desbloqueada quando o jogador **vence o mundial (fica em 1º lugar no mundial) jogando no Difícil**. O desbloqueio vale para todas as carreiras futuras.
- **Moeda:** real brasileiro, no formato **R$ 80.000**.
- **Saves:** 4 espaços para carreiras, com as opções Continuar (último save jogado) e Carregar.
- **Bandeira (aprovado em 25/11):** em Criar Equipe → Bandeira, o jogador monta a bandeira com 15 emblemas originais, seis paletas e três cores, ou desenha à mão livre. A bandeira aparece na parede da sede e fica **dentro do save** (PNG 240×208), podendo ser trocada depois.
- **Sede (25/11):** o painel da carreira é uma sala isométrica: estações dos 5 titulares, bandeira com o acesso à Equipe, calendário, mesa de reunião (técnico) e livro de contas (finanças). O livro de contas mostra o histórico de entradas e saídas, guardado no save.
- **Ideia em avaliação, sem aprovação:** personagens animados na sede, com pelo menos 20 aparências de jogadores e técnicos em situações como computadores, reunião e intervalo. A lógica já guarda uma aparência estável por pessoa. As atividades dependem da agenda de treino (etapa 3).

Valores de capital e força dos rivais de cada predefinição estão em `data/config/dificuldades.json`. São provisórios e serão calibrados junto com a economia: **[A DEFINIR — balanceamento]**

## 5. Elenco

- O jogador deve contratar **10 jogadores**: **5 titulares** e **5 reservas**.
- Os reservas existem para rodízio: cobrir cansaço (ver Resistência), lesões de desempenho, estratégia contra adversários específicos e flexibilidade de posição.

### 5.1 Posições

Cinco posições: **Topo, Selva, Meio, Atirador, Suporte**.

- Cada jogador tem uma **posição principal** e pode jogar em **outras posições com desempenho reduzido**.
- **Fora da posição principal (implementado):** cada jogador tem 1 ou 2 posições secundárias. Especialista rende 100% na principal, 55% nas secundárias e 40% nas outras; versátil, 92%, 85% e 40%. A maioria fica no meio-termo (`data/config/balanceamento.json`, `afinidade_posicao`).
- Cada posição dá **peso diferente aos atributos**. Exemplos:
  - Suporte quase não farma → Farm pesa pouco.
  - Selva → "farm" significa limpar os monstros da selva, não minions de rota.

## 6. Atributos dos jogadores

| Atributo | O que representa |
|---|---|
| **Resistência** | Quantas partidas o jogador aguenta antes de perder eficiência e a velocidade com que recupera energia. |
| **Mental** | Capacidade de manter o nível e seguir o plano do time quando a partida está ruim — não "tiltar", manter o jogo sob controle mesmo perdendo. |
| **Farm** | Quantos minions (ou monstros, no caso da Selva) o jogador consegue abater **sem pressão** — técnica de último golpe. |
| **Micro** | Desempenho nas **disputas diretas** na rota: trocas de dano, duelos, sobreviver, não morrer à toa, não perder farm para o oponente. |
| **Macro** | **Decisões no mapa:** hora certa de sair da rota, de ajudar o time, de abandonar um objetivo que não vale a pena. |

### 6.1 Resistência e energia

A Resistência funciona em duas partes:

- **Atributo Resistência:** capacidade máxima (quantas partidas aguenta) e velocidade de recuperação. Ex.: alguém com Resistência alta joga 10 partidas ou mais tranquilamente.
- **Barra de energia atual:** cai a cada partida jogada e sobe com descanso.
- **Energia baixa reduz a eficiência de todos os outros atributos.**
- A Resistência pode ser **treinada**; a energia é **recuperada com descanso**.

**Energia nas partidas (decidido em 25/11; números provisórios até a agenda e o treino, etapa 3):**
- **Partida oficial gasta o dobro** de uma partida interna. Partida de treino gasta o mesmo que uma interna.
- Custo para Resistência 50: **6** na interna, **12** na oficial. Resistência alta gasta menos (90: 9 na oficial) e Resistência baixa gasta mais (20: 14).
- Descanso recupera **6 + 8 × Resistência/100** por dia (Resistência 50: 10 por dia). Enquanto a agenda não existe, todo dia é descanso.
- **Energia só pesa abaixo de 70:** daí até zero, Micro e Macro caem até 15%. Um time descansado não perde nada.

Teste dos valores (calendário do GDD, 1 jogo por semana e 4 partidas internas por semana na liga):

| Situação | Resistência 20 | Resistência 50 | Resistência 90 |
|---|---|---|---|
| Liga (pior momento da etapa) | energia 86, sem perda | 88, sem perda | 91, sem perda |
| Jogo 5 de uma MD5 no mesmo dia, chegando descansado | 43 (−6%) | 52 (−4%) | 64 (−1%) |
| Mundial, pior jogo de quem joga tudo (mediana) | 0 (−15%) | 28 (−9%) | 64 (−1%) |

Conclusão: na liga o dobro não pesa (sobram 6 dias para recuperar); o custo aparece nas MD5 e, principalmente, no **mata-mata do mundial**, com só 3 dias entre séries. É lá que Resistência e rodízio de reservas decidem, como o GDD pede. Para dar a medida: o time inteiro com −15% equivale a uns 7 pontos de qualidade a menos (o time descansado venceria cerca de 6 em 10).

### 6.2 Como os atributos interagem na partida

- **Farm vs. Micro:** o farm de cada jogador na fase de rotas = seu atributo Farm, **ajustado pela diferença de Micro** contra o oponente direto. Um jogador com Farm ótimo e Micro fraco perde farm para um rival agressivo.
- **Lutas em equipe:** não há atributo próprio de Teamfight. O desempenho nas lutas é calculado a partir de **Micro + Macro** (e do nível e itens de cada personagem). Fórmula implementada: ver 7.4.
- **Mental:** quando o time está atrás no placar/ouro, o desempenho de cada jogador cai — e quanto maior o Mental, menor essa queda.

### 6.3 Domínio de campeões

Cada jogador tem um **conhecimento de 0 a 100** em cada campeão, mostrado como número e como faixa (**decidido em 25/11**, cortes inclusivos):

| Faixa | Conhecimento | Significado |
|---|---|---|
| **Mono** | 95 a 100 | O campeão da vida dele. Raro: só cerca de 1 em cada 8 jogadores tem um. |
| **Main** | 80 a 94 | Campeão principal. Todo jogador tem pelo menos um (em média 1,6). |
| **Conhecido** | 41 a 79 | Joga com segurança, mas sem brilho (em média 6 por jogador). |
| **Desconhecido** | 0 a 40 | Penalidade forte de desempenho. |

**Tamanho da lista × maestria:**

- **Lista pequena:** mais maestria nos campeões que ele mais joga. É especialista.
- **Lista vasta:** razoável com quase tudo, mas não é especialista em nenhum.
- O mesmo vale para as **posições**: um jogador especialista na posição principal rende mais nela, enquanto um jogador flexível rende de forma mais equilibrada entre a principal e as secundárias.

Isso dá peso ao **pick & ban** e ao **meta** de cada patch.

**Implementado (valores provisórios em `data/config/draft.json`):**
- Rendimento na partida, crescendo dentro da faixa e com um **salto ao subir de faixa** (assim o número importa e chegar a Main ou Mono é uma conquista):
  - **Mono:** 106% a 107%;
  - **Main:** 102% a 104%;
  - **Conhecido:** 92% a 100%;
  - **Desconhecido:** 80% a 86%.
- Especialistas conhecem cerca de 4 campeões, com o melhor perto de 95. Versáteis conhecem cerca de 11, com o melhor perto de 84. Todo campeão da lista do jogador é pelo menos Conhecido.
- Os campeões conhecidos combinam com as posições do jogador.
- Um campeão fora das posições dele rende 65%; numa posição secundária, 90%.
- **Na partida (decidido em 25/11):** o domínio pesa **forte no Micro** (os percentuais acima), **pela metade no Farm** e **nada no Macro**. Assim, alguém de habilidade alta num campeão Desconhecido ainda leva uma **leve vantagem** sobre alguém fraco no seu Mono, e o Macro do time pode engolir qualquer vantagem individual.
- Calibrado com a simulação de partidas (7.4).

### 6.4 Traços ocultos

Descobertos aos poucos pelo jogador (por exemplo, com o tempo de convivência ou com um olheiro):

- **Idade e potencial:** quanto o jogador ainda pode evoluir.
- **Ego:** o quanto o jogador aceita ficar no banco de reservas. Jogadores com ego alto ficam insatisfeitos quando vão para o banco.
  - Principal função: dar um **custo ao rodízio** de reservas (sistema de energia). Descansar o craque tem um preço.
  - Jogadores com ego alto podem exigir no contrato uma **cláusula de titular**: se forem para o banco, ficam insatisfeitos ou pedem para sair.
  - O ego **sobe e desce** ao longo da carreira (ver 6.5).
- **Salário pedido:** quanto o jogador exige para assinar ou renovar contrato.

### 6.5 Ego, satisfação e lealdade

> **Regra de design:** as ferramentas abaixo **atenuam o problema, mas nunca o eliminam**. O ego deve continuar dando trabalho. Em algum momento ele vai obrigar o jogador a escolher entre manter um craque ou gastar muito dinheiro, e uma decisão ruim pode levar a organização à falência.

**O que faz o ego subir**
- Títulos e prêmios individuais (MVP, seleção do mundial).
- Ser o destaque do time, com os melhores números do elenco.
- Receber propostas de outros times.
- Receber um salário muito acima do resto do elenco.

**O que faz o ego descer**
- Sequências de derrotas e atuações ruins.
- Ser superado por um companheiro da mesma posição (perder a titularidade "no campo").
- Idade e maturidade: jogadores mais velhos tendem a se acalmar.
- **Psicólogo** (staff da Fase 2): reduz o ego aos poucos.

**Ferramentas do gestor**
- **Conversa individual:** elogiar, cobrar ou prometer tempo de jogo.
  - Elogiar acalma, mas elogio exagerado infla o ego.
  - **Promessas precisam ser cumpridas:** promessa quebrada derruba a satisfação com muito mais força.
- **Capitão:** um jogador de ego baixo e Mental alto como capitão ajuda a segurar a satisfação do elenco.

**Retenção de jogadores em nível mundial**
- **Lealdade (indicador por jogador):** sobe com tempo de casa, títulos conquistados juntos, salário em dia e promessas cumpridas. Lealdade alta reduz a chance de aceitar propostas de rivais e deixa as renegociações mais moderadas. Jogadores formados desde iniciantes tendem a ser mais fiéis.
- **Reputação a favor:** quando o time está no topo, os jogadores querem ficar, e os rivais precisam oferecer muito mais.
- **Direito de preferência:** quando um rival faz proposta, você pode igualar antes de o jogador decidir.
- **Rivais com orçamento limitado:** os times do computador também têm caixa; só os ricos conseguem levar os seus astros.
- **Multa rescisória alta** e **contratos longos assinados cedo** (ver 8.11).

**Valores (decididos em 03/12):** ver `docs/propostas/agenda_treino_ego.md` (revisão 2) e `data/config/treino.json`. Resumo:
- **Satisfação** volta 12% por semana para 60. Sobe com vitória, título, titularidade, semanas leves, relaxar, prêmio, confraternização, elogio, promessa cumprida e treino do campeão favorito. Cai com derrotas, banco, carga acima de 8 turnos de treino na semana, promessa quebrada e salário atrasado. Abaixo de 40 não renova e aceita rival mais fácil; abaixo de 25 pede para sair e treina a 70%; abaixo de 10 recusa treinar e rende 3% a menos nas partidas.
- **Ego** cresce com o tamanho do palco (subidas ×0,5 na regional, ×1 na nacional, ×1,5 no mundial), para os custos do começo caberem no caixa. Sobe com título, propostas de rivais, salário muito acima do elenco e elogio a quem já tem ego alto. Cai com derrotas seguidas, perda da titularidade para um colega melhor, idade (−1 por aniversário depois dos 27), psicólogo e cobrança.
- **Lealdade** sobe com o tempo de casa (+1 por mês até 60), títulos, promessas cumpridas e prêmios. Cai com promessas quebradas, salário atrasado e pedido para sair ignorado. Lealdade 100 exige 60% de aumento para o jogador trocar de time.
- **Capitão** calmo (ego até 40, Mental 60 ou mais) reduz em 20% as quedas de satisfação do elenco; capitão de ego alto causa briga de egos.

### 6.6 Treino

O treino tem várias modalidades, cada uma voltada para atributos diferentes.

| Modalidade | Atributos treinados | Observações |
|---|---|---|
| **Acompanhamento psicológico / dia de relaxar** | **Mental** e **Resistência** | Evolução **lenta**. Não é treino de partida: é treino de mente, fora do computador. |
| **X1 entre os jogadores** | **Farm** e **Micro** + **domínio de campeão** | Escolhe até **2 campeões**: um principal e um secundário. **O principal sempre é o mais treinado.** |
| **Treino puro de farm** | **Farm** (foco principal) | Um bot fica usando habilidades no jogador sem parar; ele precisa farmar sem perder minions e sem matar o bot. |
| **Partidas internas, simulações e análise de partidas** | **Macro** | Inclui exercícios por posição, por exemplo: o caçador treina o roubo de objetivo; o jogador de rota treina a hora certa de sair sem perder muito farm. |

**Regras gerais do treino**
- **Treino gasta energia:** X1, treino de farm e partidas internas consomem energia. O gestor precisa escolher entre treinar e descansar, principalmente antes de jogos importantes.
- **Exceções:** o dia de relaxar e o acompanhamento psicológico **recuperam** energia.
- **Agenda semanal:** uma grade com os dias da semana, em que o gestor distribui treinos, descanso e partidas para cada jogador.
- **Partida interna titulares × reservas:** com 10 jogadores, o time joga um 5v5 completo entre si. É o treino de Macro mais forte, mas cansa os 10 ao mesmo tempo, e dá aos reservas experiência e chance de mostrar serviço.
- **Ganhos dependem de idade, potencial e nível atual:** jovens com potencial alto evoluem rápido; veteranos evoluem pouco; atributos já altos sobem devagar.
- **Treinar demais derruba a satisfação:** agenda pesada por muitas semanas irrita os jogadores, principalmente os de ego alto.
- O **treino puro de farm não treina domínio de campeão**, para o X1 continuar valendo a pena.
- **Treinar Farm com o suporte quase não traz benefício** (o suporte não farma; o Farm pesa só 5% no nível dele). A tela deve avisar isso. Escolher esse treino para o suporte é um erro de gestão possível.
- **Cuidado de balanceamento:** o ganho de cada modalidade em cada atributo precisa ser calibrado com atenção (no simulador de temporadas), para nenhuma modalidade ser sempre a melhor escolha.

**Treino do técnico**
- Sempre **fora das partidas**.
- Durante o período de treino, o técnico **fica indisponível**, dedicado ao atributo escolhido na aba de treino. Como nas férias, o time fica sem ele nesse período.

**Decidido em 03/12** (`docs/propostas/agenda_treino_ego.md`, revisão 2; números em `data/config/treino.json`):
- **Dois turnos por dia** (manhã e tarde). O gestor monta um modelo de semana (Leve, Equilibrado, Intenso ou "Do técnico") e muda turnos de jogadores específicos. **A agenda começa vazia** (decisão do dono, 03/12): turno vazio é folga, sem treino, e o gestor precisa preenchê-la. Só um técnico monta a semana sozinho: o modelo "Do técnico" (que não gasta dinheiro) existe só com técnico, é ativado por ele na contratação se a agenda estiver vazia e volta a ser vazio se ele sair.
- **Atividades por turno:** X1 (Micro, Farm e maestria dos campeões escolhidos), farm puro, análise (Macro e Mental), partida interna titulares × reservas (Macro; exige 10 jogadores), descanso (grátis), relaxar (R$ 60; recupera mais e dá satisfação) e psicólogo (R$ 150; Mental, Resistência e ego −0,3).
- **Contra a escolha única:** a partir do 6º turno da mesma atividade na semana, rende metade; com energia abaixo de 50, o treino rende metade.
- **Indisposições** (gripe, dor no punho...): chance diária que sobe com cansaço e com carga acima de 8 turnos na semana anterior; 1 a 10 dias fora. No dia de jogo, os reservas ficam concentrados e entram no lugar de quem passar mal.
- **Maestria** sobe com X1 e jogo oficial (rápido no começo, devagar perto do topo) e se desgasta sem uso: Main ou Mono parado há 45 dias perde 1 ponto por semana até 60, e o título muda junto.
- **Calibração (03/12, `tools/calibracao/calibrar_treino.gd`):** o "Do técnico" e o Equilibrado rendem o mesmo que o plano automático dos rivais (1,00 e 1,02). O Intenso rende 1,18 a 1,21 com Resistência 55 a 75, e só 0,80 com Resistência 35. O Leve rende 0,67.
- **Treino do técnico:** 7 dias (+1, R$ 3.000) ou 14 dias (+2, R$ 7.000; +1 acima de 45 anos ou com atributo a partir de 85), fora dos dias de jogo.

**Futuro:** contratar um **treinador auxiliar** que aumenta a eficiência dos treinos.

## 7. O MOBA fictício: Crystal Legends

Baseado em League of Legends, mas não idêntico:

- Duas equipes de 5, cada uma com uma posição por jogador.
- **Minions** nas rotas: abatê-los dá **experiência** (nível do personagem) e **ouro** (para comprar **itens**).
- Quem farma pouco chega às lutas e aos duelos de rota com **nível mais baixo e menos itens**.
- **Objetivos de mapa** que podem ser disputados ou abandonados (decisão de Macro) — ver 7.1.
- **Campeões** fictícios, com características próprias, divididos em **6 classes**: **tanques, assassinos, lutadores, magos, suportes e atiradores**.
- **Itens:** criados como os campeões, com identidade própria. **Cada campeão carrega no máximo 5 itens por partida, sendo um deles uma bota** (movimentação).
- **Renascimento:** o tempo para renascer depois de morrer **aumenta com o nível** do campeão (como no LoL).
- **Patches:** mudam a força dos campeões e o meta **a cada 6 meses**.

**Exibição da partida:** visão **2D de cima**, com os campeões se movendo e lutando sozinhos pelo mapa, e um **painel de narração ao lado** descrevendo o que está acontecendo (abates, ganks, objetivos, torres, roubos etc.).

**O jogador não é obrigado a assistir tudo.** Opções:
- **"Melhores momentos"** (padrão): acelera e para nas lutas, objetivos e torres;
- **partida inteira** em **1x, 2x ou 4x**;
- **"Ver resultado"**: pula direto para o fim, com as estatísticas.

Detalhes da simulação, do mapa e da narração: 7.4.

## 7.0 Ritmo da partida (proposto e testado)

Valores calibrados com 2.000 partidas simuladas no protótipo de ritmo. Relatório: `tools/relatorios/ritmo_partida.md`. Números em `data/config/partida.json`.

**Metas atingidas:** duração mediana de **32 min** (80% entre 25 e 39 min), cerca de **33 abates** por partida, **1 em cada 3 partidas** com virada de um time que estava bem atrás aos 15 min, e o time mais forte vencendo na medida certa (5 pontos melhor: 62%; 20 pontos: 92%).

| Item | Valor proposto |
|---|---|
| **Duração** | Sem limite rígido. A partir dos **35 min** entra a **tensão final**: torres, Guardião e Cristal ficam 8% mais frágeis a cada minuto. Na prática, nenhuma partida passa de ~50 min |
| **Nível máximo** | **16** |
| **XP por nível** | 280 para o nível 2, e +100 a cada nível seguinte |
| **Ondas de minions** | Primeira chega a **1:30**, depois a cada **30 s**: 3 corpo a corpo + 3 à distância, e 1 de cerco a cada 3 ondas |
| **XP dos minions** | Corpo a corpo **60**, à distância **30**, cerco **90**, fortalecido **100**. A XP é dividida entre os aliados próximos; a rota dupla recebe 50% a mais no total, para não ficar muito atrás |
| **Ouro dos minions** | Corpo a corpo 21, à distância 14, cerco 60, fortalecido 45. Ouro só para quem dá o último golpe (Farm) |
| **Ouro passivo** | 2,4 por segundo a partir de 1:30 |
| **Renascimento** | 6 s + 2,6 s por nível (nível 1: 9 s; nível 16: 48 s). Depois dos 25 min, +2% por minuto, até +50% |
| **Itens (atirador típico)** | Bota aos ~5 min, 2º item aos ~13, 3º aos ~21, 4º aos ~29, 5º aos ~37 (partidas longas). Bota custa 1.000 de ouro; itens, ~2.700 |
| **Item de suporte** | O suporte começa com um item que gera ouro: 25% do ouro dos minions que o atirador abate por perto + 35 por participação em abate (era 35% + 60 no protótipo; baixado quando a simulação passou a distribuir assistências de verdade). **Não depende do Farm do suporte** — o suporte ajuda o atirador a farmar, não farma. Resultado: suporte com ~73% do ouro do atirador |
| **Ordem dos itens** | Segue a recomendação de cada campeão. **Macro alto adapta a ordem à partida** (ex.: atrasar a bota para fechar antes um item decisivo, item contra cura). **Micro alto faz compras arriscadas renderem mais** (itens só de dano) |
| **Reaparecimento dos monstros épicos** | **6 minutos** (Cérbero e Hydra). Bônus continua durando 2 minutos. Resultado: ~3,5 de cada por partida |
| **Cérbero** | Aparece aos **4:22** (nível 5 teórico); na prática o 1º é abatido por volta dos 6 min |
| **Hydra** | Aparece aos **9:54** (nível 9 teórico); na prática a 1ª é abatida por volta dos 11 min |

**Progressão com farm perfeito** (rota solo / rota dupla / selva): nível 5 em 4:22 / 5:19 / 5:41; nível 9 em 9:54 / 12:42 / 13:48; nível 16 em 26:00 / 34:10 / 37:23.

**Acampamentos da selva** (por time; XP +10% após o primeiro teste, para o caçador não ficar atrás demais):

| Acampamento | XP | Ouro | Reaparece |
|---|---|---|---|
| Pássaro grande + 4 pássaros pequenos | 230 | 110 | 2 min |
| Sapo vermelho enorme (bônus) | 330 | 100 | 5 min |
| Rato médio | 165 | 70 | 2 min |
| 3 aranhas | 210 | 90 | 2 min |
| Polvo enorme (bônus) | 330 | 100 | 5 min |
| Pequeno Golem de pedra | 265 | 100 | 2 min |

## 7.1 Mapa

### Rotas e torres

- **3 rotas, com 3 torres cada: 9 torres por time.**
- As torres atacam tudo o que entra no seu alcance, com esta prioridade (como no LoL):
  1. Se um campeão inimigo atacar um campeão aliado dentro do alcance da torre, ela foca nesse inimigo.
  2. Caso contrário, se minions entraram primeiro no alcance, ela foca neles e depois nos campeões.
- **Cada torre destruída dá uma quantidade considerável de ouro** ao time que a destruiu.
- **Minions fortalecidos:** quando a terceira torre de uma rota cai, os minions do time atacante naquela rota ficam mais fortes. Esses minions **dão mais ouro ao serem abatidos**, o que dá ao time que perdeu mais torres uma chance de se recuperar.
- Vida, dano e alcance das torres: **[A DEFINIR — balanceamento]**

### Cristal e Guardião

- Depois das 9 torres, cada time tem um **Cristal** para proteger. **Destruir o Cristal inimigo vence a partida.**
- Na frente de cada Cristal fica o **Guardião** do time: uma estátua enorme com uma lança numa mão e um escudo na outra.
  - Ataca os inimigos e aguenta muito dano. **É o ser com mais vida no jogo.**
  - **A cada 5 ataques, bate o escudo no chão**, causando dano em área nos inimigos próximos. Quem se posiciona bem (Macro) recua a tempo.
  - **Renasce 5 minutos depois de ser derrotado**, se o Cristal ainda não tiver sido destruído. Isso cria chances de virada no fim de jogo.
- O time atacante precisa derrotar o Guardião e destruir o Cristal; o defensor precisa impedir.

### Monstros épicos

Ficam na selva: a **Hydra** na metade de cima do mapa e o **Cérbero** na metade de baixo. Um tem foco em lutar, o outro em destruir torres.

| | Hydra (cima) | Cérbero (baixo) |
|---|---|---|
| **Foco** | Lutas | Torres |
| **Bônus** | Ouro + 10% de dano, vida máxima e mana máxima | Ouro + dobro de dano em torres |
| **Primeira aparição** | Quando todos chegariam ao **nível 9** pegando todos os minions de cada onda | Quando todos chegariam ao **nível 5** pegando todos os minions de cada onda |

Os tempos exatos de primeira aparição serão calculados quando a curva de experiência estiver definida.

Regras comuns aos dois:

- O bônus é **temporário: dura 2 minutos**.
- O monstro **reaparece 4 minutos** depois de ser derrotado.
- **Se um campeão com o bônus morrer, ele perde o bônus**; o resto do time continua com ele.

**Fases da Hydra** (fica mais perigosa conforme apanha):

1. **1 cabeça:** morde os inimigos.
2. **2 cabeças:** surge a segunda cabeça; elas cospem bolas de água nos inimigos.
3. **3 cabeças:** começa a invocar redemoinhos com dano em área.

**Fases do Cérbero** (cada terço da vida é uma fase):

1. **Garras:** ataca com as garras.
2. **Ao perder um terço da vida, uma das cabeças cai.** As duas restantes mordem até 2 campeões diferentes, ou mordem 2 vezes o mesmo campeão (dobro de dano).
3. **Resta uma cabeça,** que ataca com fogo em área de cone.

**Roubo de objetivo:** quando os dois times disputam um monstro épico, o caçador adversário pode "roubar" o último golpe.

- **Estar lá na hora certa é Macro:** decidir disputar o objetivo e chegar a tempo.
- **Acertar o último golpe é Micro:** a execução mecânica.
- Na simulação, o Macro do time define se existe chance de roubo (se o caçador chegou a tempo), e a diferença de Micro entre os dois caçadores define a chance de sucesso.

### Acampamentos da selva

**Cada time tem sua própria selva com o mesmo conjunto de acampamentos** (espelhada), dividida em duas metades:

| Metade | Acampamento | Tipo | Recompensa |
|---|---|---|---|
| 1 | **Pássaro grande + 4 pássaros pequenos** | Pequeno | Ouro e experiência; dá **mais ouro** que os outros pequenos |
| 1 | **Sapo vermelho enorme** | Médio (bônus) | Ouro, experiência + **regeneração de vida e dano físico extra** |
| 1 | **Rato médio** | Pequeno | Ouro e experiência |
| 2 | **3 aranhas** | Pequeno | Ouro e experiência |
| 2 | **Polvo enorme** | Médio (bônus) | Ouro, experiência + **regeneração de mana e poder mágico extra** |
| 2 | **Pequeno Golem de pedra** | Pequeno | Ouro e experiência |

- Todos reaparecem depois de um tempo.
- **Os acampamentos são o farm do caçador**, já que minions não chegam à selva (como no LoL). Por isso **todos são obrigatórios na rotina normal da selva**.
- **Pular um acampamento é decisão de Macro:** um caçador com Macro alto pode deixar um acampamento para trás quando enxerga uma oportunidade melhor (um gank, um objetivo, uma invasão).
- **Bônus herdado:** se o portador do bônus do Sapo ou do Polvo morrer, **quem deu o abate herda o bônus** pelo tempo que restava.
- **Implementado com valores provisórios:** posições em `data/config/mapa.json`; reaparição, duração (2 minutos) e bônus em `data/config/partida.json`. Ajustes ficam para o balanceamento.

### Gank

Gank é quando o caçador sai da selva para ajudar uma rota a abater o inimigo.

- **Perceber a oportunidade e ir é Macro:** por exemplo, notar que o inimigo de uma rota está com pouca vida.
- **O sucesso do gank depende de Micro:** comparação de Micro entre os envolvidos. O gank pode dar errado: o inimigo pode jogar tão bem que escapa ou até abate o jogador da rota e o caçador.

### Invasão de selva

- O caçador (ou o time) pode **entrar na selva inimiga e roubar acampamentos**, inclusive o Sapo e o Polvo.
- Invadir ou proteger a própria selva é decisão de **Macro**.

### Encontros entre caçadores

- Os caçadores podem se encontrar na selva e **lutar, disputar objetivos ou disputar farm**.
- O resultado depende de **Micro**.

### Visão (névoa de guerra)

- **Os times não sabem onde estão os jogadores inimigos**, a não ser que tenham visão deles.
- Formas de ter visão:
  - **Proximidade:** campeões, minions e torres aliados revelam os inimigos que estão por perto.
  - **Torres de visão:** pequenas torres que revelam uma área por **1 minuto** e levam **1min30 para recarregar**.
- **Limite de torres de visão carregadas:**
  - **Cada jogador carrega no máximo 2** ao mesmo tempo.
  - **O Suporte carrega até 3** e pode **comprar mais na base por um preço barato** (só na base).
- **Destruir uma torre de visão inimiga** dá um pouco de ouro e uma quantidade quase nula de experiência.
- Gank, invasão e roubo de objetivos dependem de visão: sem visão, o time pode ser pego de surpresa.

### Recompensa por jogador em destaque

- Um jogador com vários abates seguidos sem morrer passa a valer mais ouro para quem derrotá-lo.
- Ajuda o time que está atrás e conversa com o atributo Mental.
- **Implementado:** +100 de ouro na recompensa por abate seguido, até 500 (`data/config/partida.json`, `abates`).

## 7.2 Itens

Catálogo completo em `data/itens/itens.json`; modelo de combate em `data/config/combate.json`. Testado no laboratório de itens (`tools/prototipos/laboratorio_itens.py`); relatório em `tools/relatorios/laboratorio_itens.md`. Esta seção é gerada por `tools/documentacao/gerar_itens_gdd.py`.

### Regras

- **Até 5 itens por campeão: 1 bota + 4 itens.** A compra segue a ordem recomendada do campeão; o Macro adapta a ordem e o Micro faz compras arriscadas renderem mais (seção 7.0).
- **Dano recebido** = dano × 100 / (100 + resistência efetiva). A resistência efetiva nunca fica abaixo de 0.
- **Letalidade e penetração mágica:**
  - **Valor fixo** tira um número da armadura/resistência: 30 de letalidade contra 300 de armadura = o alvo fica com 270.
  - **Porcentagem** tira uma parte: 30% contra 300 = 90 a menos, o alvo fica com 210.
  - **Com os dois, primeiro a porcentagem e depois o fixo:** 300 × 0,7 = 210; 210 − 30 = 180.
  - **Ponto de virada** = valor fixo ÷ porcentagem. Abaixo dele, o fixo rende mais (alvos frágeis); acima, a porcentagem (lutadores e tanques). Calibrado para: 20 de letalidade × 20% (Lança) = **100 de armadura**; 15 de penetração mágica × 25% (Cajado) = **60 de resistência mágica**. No fim de jogo, frágeis têm ~85 de armadura e ~48 de RM; lutadores ~170 de armadura; tanques ~220 de armadura e ~140 de RM.
  - **Só 2 itens têm letalidade %** (Lança Quebra-Escudos 20%, Arco do Juízo Final 30%) e **só 2 têm penetração mágica %** (Cajado do Abismo 25%, Foice da Lua Negra 20%).
  - **Porcentagens não se somam:** com dois itens de %, vale a maior. Valores fixos se somam.
- **Passivas do mesmo grupo não se acumulam** (ex.: dois escudos de vida baixa): vale a primeira.
- **Anticura:** reduz as curas do alvo em 40% (Égide de Aço contra quem bate; Tocha do Tormento contra quem é queimado).
- **Crítico** causa 175% de dano (195% com a Lâmina Cristalina).

### Item inicial do suporte

| Item | Preço | Atributos | Passiva |
|---|---|---|---|
| **Medalhão do Tributo** — Moeda antiga que os guardiões davam aos escudeiros. O suporte ganha ouro ajudando o atirador a farmar. | 400 | 50 Vida | **Tributo:** Recebe 35% do ouro dos minions abatidos pelo atirador por perto e 60 de ouro por participação em abate. |

### Botas (escolha 1)

| Bota | Preço | Atributos | Passiva | Classes |
|---|---|---|---|---|
| **Botas do Andarilho** — Botas leves de mensageiro. Para quem precisa chegar primeiro. | 725 | 60 Vel. movimento | — | Todas |
| **Grevas de Ferro** — Placas de ferro forjadas nas minas do Golem. Contra times de ataque físico. | 1050 | 45 Vel. movimento, 20 Armadura | **Aparar:** Reduz em 10% o dano de ataques básicos recebidos. | Tanque, Lutador, Suporte, Assassino |
| **Sandálias da Sabedoria** — Tecidas por monges do vale das névoas. Contra magia e controle. | 1300 | 45 Vel. movimento, 25 RM, 25% Tenacidade | — | Todas |
| **Botas do Caçador** — Couro silencioso para emboscadas. | 900 | 45 Vel. movimento, 12 Letalidade | — | Assassino, Lutador |
| **Botas Arcanas** — Runas costuradas na sola que abrem brechas na defesa mágica. | 1025 | 45 Vel. movimento, 12 Pen. mágica | — | Mago, Suporte |
| **Botas da Fúria** — Para quem não para de atacar. | 1425 | 45 Vel. movimento, 35% Vel. ataque | — | Atirador, Lutador |

### Dano físico

| Item | Preço | Atributos | Passiva | Classes |
|---|---|---|---|---|
| **Presa da Serpente** — Adaga com veneno de serpente das dunas. Para terminar o serviço. | 3050 | 50 DF, 20 Letalidade, 15 Aceleração | **Emboscada:** +8% de dano contra alvos com menos de 40% de vida. | Assassino, Lutador |
| **Lâmina do Eclipse** — Forjada durante um eclipse. O primeiro golpe vem da escuridão. | 2975 | 50 DF, 20 Letalidade, 10 Aceleração | **Golpe Sombrio:** O primeiro ataque após usar uma habilidade causa 90 (+30% do dano físico bônus) de dano físico extra. Uma vez por combate. | Assassino |
| **Manto da Noite Eterna** — Capa de sombra viva. Dá ao assassino fôlego para sair vivo. | 2925 | 40 DF, 16 Letalidade, 300 Vida | **Véu:** Ao ficar com menos de 30% de vida, ganha um escudo de 180 (+10% da vida bônus). Uma vez por combate. | Assassino, Lutador |
| **Lança Quebra-Escudos** — Ponta de cristal capaz de rachar armaduras de titã. | 2675 | 40 DF, 20% Letalidade, 200 Vida | — | Lutador, Assassino, Atirador |
| **Arco do Juízo Final** — Dizem que cada flecha carrega a sentença de um gigante. | 3550 | 35 DF, 25% Crítico, 30% Letalidade | — | Atirador |
| **Lâmina Cristalina** — Lapidada de um fragmento do Cristal. O fio mais perfeito já visto. | 3450 | 60 DF, 25% Crítico | **Fio Perfeito:** Acertos críticos causam 195% de dano em vez de 175%. | Atirador |
| **Asas do Vento Veloz** — Penas de um pássaro gigante da selva. Leveza e cadência. | 2425 | 40% Vel. ataque, 25% Crítico, 20 Vel. movimento | **Rajada:** A cada 3 ataques, o próximo causa 60 (+25% do dano físico bônus) de dano mágico extra. | Atirador |
| **Sanguessuga Rubra** — Espada que bebe o sangue de quem fere. | 3000 | 60 DF, 15% Roubo de vida | **Escudo de Sangue:** A cura acima da vida máxima vira escudo, até 250. | Atirador, Lutador, Assassino |
| **Machado do Gigante** — Machado de um gigante das montanhas. Quanto mais ferido, mais perigoso. | 3300 | 45 DF, 350 Vida, 15 Aceleração | **Fúria:** +2% de dano para cada 10% de vida perdida (máximo +12%). | Lutador, Assassino |
| **Lâmina Sanguinária do Guerreiro** — Arma de quem luta na linha de frente e não cai fácil. | 2800 | 40 DF, 300 Vida, 8% Roubo de vida | **Fôlego:** Ao ficar com menos de 30% de vida, ganha um escudo de 200 (+15% da vida bônus). Uma vez por combate. | Lutador |
| **Martelo das Montanhas** — Cada golpe é um tremor de terra. Feito para derrubar tanques. | 2900 | 30 DF, 400 Vida, 25 Armadura | **Tremor:** Habilidades causam dano físico extra igual a 4% da vida máxima do alvo. | Lutador, Tanque |

### Híbrido (físico + mágico)

| Item | Preço | Atributos | Passiva | Classes |
|---|---|---|---|---|
| **Cetro-Lâmina do Crepúsculo** — Metade espada, metade cajado. Para quem ataca com aço e magia. | 3075 | 30 DF, 50 PM, 25% Vel. ataque | **Duplo Golpe:** Ataques causam 15 (+15% do poder mágico) de dano mágico extra. | Atirador, Lutador |

### Dano mágico

| Item | Preço | Atributos | Passiva | Classes |
|---|---|---|---|---|
| **Grimório Cristalino** — Livro escrito com tinta de cristal. Amplifica todo o poder de quem lê. | 2525 | 90 PM, 10 Aceleração | **Sabedoria:** Aumenta o poder mágico total em 12%. | Mago |
| **Cajado do Abismo** — Cajado que suga a magia ao redor. Nenhuma barreira resiste. | 2325 | 60 PM, 25% Pen. mágica | — | Mago |
| **Foice da Lua Negra** — Colhe a vida e a resistência dos inimigos sob a lua. | 2775 | 55 PM, 20% Pen. mágica, 250 Vida | — | Mago |
| **Orbe da Tempestade** — Um raio preso numa esfera. A primeira magia vem como um trovão. | 2600 | 65 PM, 15 Pen. mágica, 10 Aceleração | **Raio:** O primeiro dano de habilidade em um combate causa 70 (+10% do poder mágico) de dano mágico extra. | Mago |
| **Coroa da Hydra** — Coroa feita de escamas da Hydra. Quem a usa demora a cair. | 2350 | 60 PM, 300 Vida | **Proteção da Hydra:** Ao ficar com menos de 35% de vida, ganha um escudo de 120 (+15% da vida bônus). Uma vez por combate. | Mago, Suporte |
| **Véu Celestial** — Tecido das estrelas. Bloqueia a primeira magia que vier. | 2175 | 55 PM, 45 RM | **Barreira:** Começa cada combate com um escudo de 300 que só absorve dano mágico. | Mago, Suporte |
| **Tocha do Tormento** — Chama que não se apaga. Queima tanques e corta a cura dos inimigos. | 2575 | 70 PM, 250 Vida | **Queimadura:** Habilidades queimam o alvo por 3 s, causando 0,6% da vida máxima dele por segundo como dano mágico, e reduzem as curas dele em 40%. | Mago, Suporte |

### Defesa

| Item | Preço | Atributos | Passiva | Classes |
|---|---|---|---|---|
| **Égide de Aço** — Escudo coberto de espinhos. Quem bate, se machuca. | 2225 | 60 Armadura, 300 Vida | **Espinhos:** Devolve 12% do dano de ataques recebidos como dano mágico e reduz as curas do atacante em 40%. | Tanque, Lutador, Suporte |
| **Couraça do Gigante de Pedra** — Placas de rocha viva. Críticos simplesmente escorregam. | 2450 | 400 Vida, 50 Armadura | **Pele de Pedra:** Recebe 20% menos dano de acertos críticos. | Tanque, Lutador |
| **Manto dos Ventos Gélidos** — O frio do norte envolve quem o veste e entorpece os atacantes. | 1775 | 40 Armadura, 40 RM | **Frio:** Inimigos que atacam o portador têm a velocidade de ataque reduzida em 8%. | Tanque, Lutador, Suporte |
| **Escudo do Guardião** — Réplica do escudo da estátua que guarda o Cristal. | 2175 | 400 Vida, 50 RM | **Bastião:** Começa cada combate com um escudo de 220 que só absorve dano mágico. | Tanque, Lutador, Suporte, Mago, Assassino, Atirador |
| **Coração do Titã** — O coração de pedra de um titã ainda bate. Quanto maior o portador, mais forte o golpe. | 2425 | 700 Vida, 10 Aceleração | **Colosso:** Aumenta a vida máxima em 2,5%. Ataques causam dano físico extra igual a 0,6% da vida máxima do portador. | Tanque, Lutador |
| **Armadura Viva de Cristal** — Cristal que cresce sobre a pele e se regenera em combate. | 2300 | 350 Vida, 30 Armadura, 30 RM | **Regeneração Cristalina:** Em combate, recupera 2,5% da vida máxima a cada 5 segundos. | Tanque, Lutador |

### Suporte

| Item | Preço | Atributos | Passiva | Classes |
|---|---|---|---|---|
| **Lanterna do Vigia** — Luz que guia e fortalece os aliados. | 2400 | 45 PM, 250 Vida, 15 Aceleração | **Bênção:** Curas e escudos do portador em aliados também dão 10% de velocidade de ataque ao aliado por 4 s. | Suporte |
| **Medalhão dos Eternos** — Relíquia dos primeiros defensores do Cristal. Protege todo o time de uma vez. | 1800 | 30 Armadura, 30 RM, 15 Aceleração | **Égide Coletiva:** No início de cada luta, dá um escudo de 140 (+8% da vida bônus do portador) a todo o time. | Suporte, Tanque |

### Resultados dos testes de equilíbrio

- **Assassino com bota + 3 itens de dano + 1 item de vida** (Botas do Caçador, Presa da Serpente, Lâmina do Eclipse, Lança Quebra-Escudos, Escudo do Guardião): em 3 s tira ~**79%** da vida de um atirador, ~**68%** de um mago com item defensivo e só ~**18%** de um tanque.
- **Atirador completo** derruba um mago em ~**3,3 s** e um tanque completo em ~**12 s**.
- **Tanque** aguenta ~**3,2×** mais que um frágil contra o mesmo time.
- **Lutador × atirador** no duelo corpo a corpo: equilibrado.
- **Interações:** anticura corta ~30% da cura do roubo de vida; a Couraça segura atiradores de crítico; Escudo do Guardião + Sandálias reduzem a explosão do mago de ~56% para ~33% da vida; a letalidade % não rende contra frágeis e dá +12% de dano contra tanques.
- **Nenhuma passiva carrega o item sozinha** (peso máximo ~44% do valor).
- **Eficiência em ouro** de todos os itens entre 84% e 101% (o resto do valor está na passiva).

**Pontos revistos com os campeões reais (25/11, `tools/relatorios/laboratorio_campeoes.md`):**
- **Orbe da Tempestade:** colocar ou tirar a Orbe da build dos 5 magos muda a vitória em ±2 a 4 pontos (ruído). Deixou de ser item obrigatório.
- **Itens de poder mágico do suporte:** com escudos e curas que crescem com o PM, eles passaram a render o mesmo que os de defesa (diferença média perto de zero, variando por campeão).

## 7.3 Campeões

O dono do projeto aprovou os **30 campeões** propostos pelo GPT (`docs/propostas/campeoes.md`, revisão de 24/11). Eles são 5 por classe e 6 por posição principal, com 10 fortes no início, 10 constantes e 10 fortes no fim. Há 19 campeões de mana, 4 de energia, 3 de fúria, 2 de vida e 2 sem recurso.

**Lote 2 (aprovado em 02/12): 50 campeões.** Mais 20, propostos pelo Claude a pedido do dono (`docs/propostas/campeoes_lote2.md`), seguindo as vagas do levantamento (`docs/balanceamento/levantamento_campeoes.md`): 10 por posição principal, 7 a 9 por classe, curvas 16 início · 15 constante · 16 fim · 3 pico no nível 6, 8 campeões fáceis e 29 de mana. Trazem as 13 mecânicas que faltavam (armadilha, teleporte, transformação, invocação, camuflagem, terreno, supressão, silêncio, medo, velocidade a aliados, enraizar, troca de lugar, limpeza de controle e tenacidade), o primeiro topo de longe, o primeiro caçador mágico, o primeiro lutador de meio e dois suportes de dano.
- **Conversão:** o conversor lê os dois arquivos. Lutador, assassino e atirador de build mágica (Alambério, Estrôncio, Xelmo) contam o poder mágico na correção de orçamento (90 de PM = 60 de DF).
- **Laboratório:** simula as mecânicas novas (silêncio impede habilidades; medo vale como atordoamento; supressão ignora tenacidade e prende quem lança; enraizar trava os pés; intocável não recebe dano nem é mirado; ricochete, invocações, dreno, acúmulo de velocidade de ataque, alcance extra, limpeza de controle e tenacidade). Não simula velocidade a aliados, teleporte e paredes, que valem na decisão de mapa.
- **Calibração (02/12):** depois de baixar de propósito Sirigal (siris), Jovélia (dano ao acertar), Dóbrio (silêncio e medo), Estrôncio, Zarpo e Xelmo, e de reforçar Nodária, os 50 ficaram entre 45% e 55% de vitória geral. As médias por classe ficam entre 47% e 52% em todos os momentos. **Dorsálio** (lote 1) estava fraco (43%), porque o dano dele vinha da vida do alvo e os botões do laboratório não alcançavam essa parcela. O dono autorizou mudar o kit (02/12): agora cada habilidade abre uma rachadura (−6% de armadura e resistência mágica para a equipe toda, até 3; na terceira, atordoa 0,5 s), a Trava de pedreira dá escudo de 7% e a especial derruba uma galeria que atordoa 0,9 s em área. Depois de recalibrado, ficou em 51%.

- **Dados:** `data/campeoes/campeoes.json`, gerado por `tools/conversao/converter_campeoes.py`. Os textos (nome, título, tema, habilidades, passiva, narração) são os do GPT. A lógica acrescenta a mecânica estruturada que a simulação usa e os ajustes de equilíbrio. Cada campeão tem um **ID estável** (ex.: `veluria`).
- **A interface vê:** nome, classe, posições, curva, dificuldade (peso do Micro), dependência de Macro, recurso, atributos, textos e builds. **Não vê** a força no patch (meta) nem a mecânica interna.
- **Recursos:**
  - **Mana:** a regeneração a cada 5 s é cerca de 6% da mana máxima.
  - **Energia:** 200, volta 10 por segundo.
  - **Fúria:** as habilidades **não exigem** fúria. Lançar com a barra cheia fortalece a habilidade e gasta o custo dela. *(Confirmado pelo dono do projeto em 25/11.)*
  - **Vida:** a habilidade custa % da vida máxima.
  - **Sem recurso:** recargas 15% maiores.
- **Itens alternativos:** cada ficha traz trocas situacionais ("contra muita magia", "contra crítico", "contra cura"…). A lógica marcou cada troca com uma condição. Na partida, quem decide a troca é o **Macro** do jogador; no laboratório, um Macro médio troca sempre que a condição vale.
- **Equilíbrio (laboratório de campeões, 25/11):** as lutas 5x5 foram simuladas com os kits e os itens reais. A conversão aplicou três correções:
  1. dano contínuo das habilidades básicas (o guia comparava a rotação com a especial a um combo de 7 s);
  2. diferenças entre classes;
  3. dois botões por campeão (sem itens / com itens).

  Resultado: médias por classe entre 47% e 54% em todos os momentos, e curvas na direção certa (fortes no início 56% → 49%; fortes no fim 45% → 53%).
- **Proposta de kits nº 1 (aprovada em 25/11):** Clavento (exposto após o avanço; atordoamento maior no combo; Égide de Aço vira alternativa), Prismora (tripé armado, dano por distância, +12% por item), Vedrassa (divide 20% do dano do aliado; escudo cresce com a vida bônus) e Nalcora (dano vai para a resistência mais baixa, atravessa escudos mágicos, +30% em alvo lento, abate reabre a passiva). Depois de recalibrados, os quatro ficam entre 50% e 53% de vitória. Os textos são provisórios até o GPT reescrever as fichas.
- **Valor de nível:** com os atributos dos campeões, 1 nível a mais vale cerca de +6 a 8% de força, como no protótipo de ritmo (7,5% por nível). **O nível não é contado duas vezes:** a simulação da partida usa os 7,5% por nível e, dos campeões, só a **curva relativa** do laboratório (quanto cada um é mais forte ou mais fraco que a média em cada momento), em `data/campeoes/curvas_de_forca.json`.

## 7.4 Simulação e exibição da partida (decidido em 25/11)

**Decisões do dono:**
- A partida é simulada por **regras + semente**: mesma semente, mesma partida. **Sem IA de linguagem** (nem para simular, nem para narrar). Os números são calibrados em laboratório.
- **Sem intervenção do técnico durante a partida.** Ajustes só entre os jogos de uma série.
- Formas de assistir: **melhores momentos** (padrão), partida inteira em 1x/2x/4x, ou pular para o resultado.
- **Mapa 2D visto de cima**, com os campeões como **fichas redondas** (retrato do campeão). O estilo é detalhado pelo GPT com o dono.
- **Narração em dupla:** um **narrador** (conta o lance, com energia) e um **comentarista** (explica o porquê). **Frases pré-escritas pelo Claude**, naturais, no jeito de transmissão de LoL (first blood, gank, dive, teamfight, ace, shutdown, farm/CS, wave, peel, engage…), sem cara de texto gerado.

**Como a simulação funciona** (`core/systems/partida/simulador_partida.gd`, constantes em `data/config/partida.json` → `simulacao`):
- Passos de **5 segundos**. Waves dão XP e ouro conforme o **Farm**, ajustado pela diferença de **Micro** contra o rival direto; o caçador limpa a selva.
- **Força de cada campeão** = habilidade do jogador (50% Micro, 30% Macro, 20% Farm) × nível (+7,5% por nível) × itens × **curva do campeão** × **força escondida do patch** × **adequação à posição**.
  - Curva do campeão: o laboratório mede a taxa de vitória de cada campeão no início (nível 6), meio (10) e fim (16); 1 ponto percentual acima de 50% vale +0,9% de força. Assim, um campeão forte no fim cresce de verdade ao longo da partida.
  - **Forma do dia:** cada jogador tem uma pequena variação por partida; **Mental alto** deixa o jogador mais constante.
  - **Energia** baixa reduz Micro e Macro (até −15%).
- **Fase de rotas** (até 14 min): trocas na rota (Micro e força), **ganks** (o caçador com Macro alto acha mais oportunidades; a visão do suporte rival atrapalha), **dive** quando um lado está bem à frente.
- **Lutas em equipe** depois disso e nos objetivos: chance de vencer pela razão de força dos dois times, com bônus do **Macro do time** (média dos jogadores, com 20% do Macro do técnico), queda de quem está atrás compensada pelo **Mental**, e bônus de defesa perto da base.
- Quem vence a luta converte a vantagem: objetivo disponível (Hydra/Cérbero), depois torres, Guardião e Cristal, enquanto o outro time renasce.
- **Roubo de objetivo:** o caçador de quem perdeu a luta pode roubar. Chegar a tempo é Macro do time; acertar é a diferença de Micro entre os caçadores.

**Duas pessoas experientes na mesma rota, uma com campeão forte no início e outra com campeão forte no fim:** a primeira tende a ganhar as trocas e o farm nos primeiros 10 a 14 minutos; a segunda segura (Mental, Macro) e passa a vencer as lutas do meio para o fim, quando a curva do campeão vira. Quem decide é o resto do mapa: se a vantagem do começo virou torre e objetivo, o campeão de fim pode nem chegar a crescer.

**Resultado da calibração** (`tools/calibracao/calibrar_partida.gd`, 600 partidas entre times iguais + 900 com diferença de qualidade, jogadores reais gerados e domínio de campeões):

| Meta | Simulação |
|---|---|
| Duração mediana ≈ 32 min | **32 min** (80% entre 25 e 39 min) |
| ≈ 33 abates | **32,6** |
| Time 2.500+ atrás aos 15 min vence ≈ 33% | **28 a 32%** (varia com a amostra) |
| Suporte com ≈ 73% do ouro do atirador | **74%** |
| Hydra e Cérbero ≈ 3,5 a 3,9 de cada | **3,5 e 3,9** |
| Lado azul ≈ 50% | **50 a 52%** |
| Time mais forte vence (5 / 10 / 20 pontos) ≈ 63 / 73 / 90% | **≈ 64 / 74 / 91%** (média de três amostras) |

Cada partida leva menos de 0,1 s para simular.

**Narração** (`data/narracao/narracao.json`, `core/systems/narracao.gd`):
- Mais de 230 frases, divididas por tipo de lance. O narrador sempre fala; o comentarista entra numa parte dos lances (sempre no início, no fim e em roubos).
- O comentarista **só afirma o que a partida sustenta**: frases como "atropelo, esteve na frente do começo ao fim" ou "que virada" só aparecem quando aconteceu; comentários de conforto/desconforto só aparecem quando o domínio do jogador naquele campeão é mesmo Main ou Mono / Desconhecido.
- A mesma frase não se repete enquanto houver outra opção para aquele tipo de lance.

**Surgimento de Hydra e Cérbero (decidido em 26/11):** a animação de surgimento começa alguns segundos antes do horário oficial, para o monstro terminar de surgir exatamente no segundo em que pode ser atacado e atacar. A partida publica esse segundo (`cerbero_surge` / `hydra_surge`); o Cérbero sai da fenda mais devagar (cerca de 6,5 s de animação).

**Exibição da partida (decidido em 30/11):**
- **As fichas andam pelos caminhos da arte.** Uma malha de navegação feita do desenho do mapa (`assets/sprites/mapa/caldeira_caminhos.png`, gerada por `tools/arte/gerar_malha_caldeira.py`) guia cada ficha de um quadro ao seguinte pelas trilhas de pedra, acessos e covis, sem cortar paredes nem atravessar o rio por cima.
- **Abate do Cérbero:** leva o golpe, desaba, carboniza de dentro para fora (faixa incandescente, rachaduras em brasa, fumaça, cinza e brasas finas, sem chamas soltas), vira uma estátua de cinza que esfarela de cima para baixo e some (≈ 4 s).
- **Abate da Hydra:** o gelo sobe da água e a congela, racha com luz fria e ela estilhaça em placas que caem e afundam na poça, com respingos, anéis e lascas boiando (≈ 4 s).
- Nos dois abates, o relógio de volta só aparece quando a animação termina.
- **Guardião:** a armadura racha na cor do time e estoura em placas que quicam ao pé do cristal; na volta, as placas sobem e se encaixam de novo, com as emendas acesas e um lampejo.
- **Painel de transmissão** (a cargo do GPT): barra superior de transmissão (times, abates, torres, Hydras, Cérberos e relógio), gráfico da diferença de ouro, placar por jogador (campeão, K/D/A e itens) e saída dos botões "Alcance das torres" e "Acessos". Os dados por quadro estão no contrato (2.7).

**Mapa** (`data/config/mapa.json`): coordenadas de 0 a 1, azul embaixo à esquerda, vermelho em cima à direita, rota do meio numa diagonal e rio na outra (Hydra do lado azul do rio, Cérbero do lado vermelho). A arte segue essa geometria ou pede ajuste.

**Decidido em 25/11:** partida oficial gasta o **dobro de energia** de uma partida interna (ver 6.1) e **conta no histórico de campeões**; partida de treino gasta como uma interna e não conta.

## 8. Draft (pick & ban)

Fase de banimentos e escolhas antes de cada partida.

### 8.1 Ordem (padrão do LoL profissional)

1. **1ª rodada de bans:** 3 por time, alternando.
2. **1ª rodada de picks:** 3 por time, na ordem A, B, B, A, A, B.
3. **2ª rodada de bans:** 2 por time, alternando (já sabendo o que o rival escolheu).
4. **2ª rodada de picks:** os 2 últimos de cada time, na ordem B, A, A, B.

### 8.2 Quem escolhe primeiro

- **Liga:** o time melhor colocado na tabela decide.
- **Séries:** alterna a cada jogo.

### 8.3 Formato das séries

- **MD1** na fase de pontos corridos.
- **MD5** nas semifinais e na final das ligas (confirmado em 30/11). Séries longas cansam mais (sistema de energia).

### 8.4 Draft "fearless" nos playoffs

- Numa série de playoff, o campeão que um time já usou não pode ser usado de novo **por esse time** nos jogos seguintes.
- Valoriza jogadores com lista de campeões grande.
- **Decidido em 01/12:** com 30 campeões, o fearless completo não fecha numa MD5 (no jogo 5, cada time teria só 10 campeões livres antes dos 10 banimentos). Por isso:
  - **Até lá:** o bloqueio vale para os campeões usados **nos 2 jogos anteriores** da série.
  - **O dono decidiu criar pelo menos mais 20 campeões**, planejados para não repetir o que já existe e mantendo o balanceamento.
  - 02/12: o dono pediu ao Claude a proposta dos 20 (fichas completas: habilidades, posições, atributos e foco de cada um). Está em `docs/propostas/campeoes_lote2.md`, aguardando aprovação antes da conversão e do laboratório.
  - **Quando o catálogo chegar a 40**, o fearless completo liga sozinho (`fearless_completo_a_partir_de` em `data/config/draft.json`).

### 8.5 Campeões no jogo

- Começar com **cerca de 30 campeões** (uns 6 por posição) e ampliar com o tempo.

### 8.6 Quem faz o draft

- **Fase 1:** o jogador faz o draft manualmente.
- **Depois:** opção de **delegar ao técnico**, e a qualidade dele define as escolhas.

### 8.7 Informações na tela durante o draft

- O domínio de campeões dos seus jogadores (ver 6.3).
- Campeões favoritos do adversário, revelados por olheiro ou analista.
- **A força de cada campeão no patch NÃO é mostrada.** O meta precisa ser descoberto e aprendido:
  - com **treinos**, numa fase de treinamento; e/ou
  - pelo **técnico, que precisa estudar e treinar o meta**. Um técnico atualizado com o meta orienta melhor o draft.
- **Decidido em 18/12 (implementado): setas do técnico.** No draft, cada campeão já estudado mostra **em alta**, **estável** ou **em baixa**, nunca um número.
  - O técnico estuda o meta todo dia: com Conhecimento 100, cerca de 1,2 campeão por dia (o elenco inteiro do patch em umas 6 semanas). Com Conhecimento 50, a metade. De férias ele não estuda.
  - A leitura do técnico **pode errar**: acerta cerca de 95% com Conhecimento 100 e 75% com 50.
  - **Jogar o campeão revela ele, sempre certo:** em 3 dias diferentes do patch, em treino (X1, farm, partida interna) ou em jogo oficial. Calibrado: com um técnico mediano, o time conhece o patch inteiro em uns 3 meses (o patch dura 6).
  - **A cada patch novo tudo volta a ser desconhecido** (é o "Conhecimento cai a cada patch" da seção 8.8). A leitura antiga fica visível como "patch anterior".

### 8.7.1 Implementação do draft (25/11)

- **Patch:** a cada 180 dias, cada campeão recebe uma força escondida entre 0,9 e 1,1. A interface só fica sabendo que saiu um patch novo.
- **Decisões automáticas** (rival, ou técnico quando o jogador delega a vez):
  - consideram o domínio dos jogadores, a adequação do campeão às posições ainda abertas e o meta percebido;
  - escolher também conta negar um campeão bom para o rival;
  - a qualidade vem de (Macro + Conhecimento) do técnico: técnico fraco erra mais e enxerga menos o meta.
- **Olheiro do técnico a partir de 60:** o draft mostra os campeões favoritos dos jogadores rivais.
- **Distribuição final:** a lógica distribui os 5 campeões pelas posições da melhor forma; o jogador pode trocar.
- **Adversário provisório:** enquanto a liga não existe, o draft é contra um time de treino. As partidas oficiais vão usar o mesmo sistema.

## 8.8 Técnico

- Ele estuda o meta, orienta o draft e pode receber o draft delegado.
- Como o conhecimento do meta depende dele, o técnico entra já na **Fase 1**, e não só com o restante do staff na Fase 2.

### Contratação

- O jogador publica um **anúncio**, em três tamanhos:

| Anúncio | Candidatos |
|---|---|
| Pequeno | 1 técnico |
| Médio | até 3 técnicos |
| Grande | até 5 técnicos |

- **Os candidatos não aparecem na hora:** chegam depois de um tempo.
- O anúncio pode ter uma **oferta mínima**: oferecer mais garante que os candidatos apareçam mais rápido.
- **Implementado:** pequeno R$ 1.000 (1 candidato, 5 dias), médio R$ 3.000 (3, 7 dias), grande R$ 6.000 (5, 10 dias). Oferecer mais encurta a espera (`data/config/tecnicos.json`).
- **Formas extras de conseguir técnicos melhores:**
  - **Reputação da organização:** títulos e bons resultados atraem candidatos melhores nos anúncios.
  - **Tirar técnico de outro time:** pagar uma multa para levar o técnico de um rival. É caro, mas você escolhe exatamente quem quer.

### Salário

- **Salário mensal.** O jogador precisa planejar as finanças para sempre conseguir pagar.
- **Salário atrasado:**
  - o técnico fica insatisfeito e rende menos;
  - se o atraso continuar, ele pede demissão;
  - **a reputação da organização cai**;
  - as mesmas regras valem para os jogadores.

### Atributos

| Atributo | O que faz |
|---|---|
| **Macro** | O Macro do técnico dá um **pequeno bônus de Macro** aos jogadores do time. |
| **Conhecimento** | O quanto ele sabe do **patch atual** e dos **confrontos campeão contra campeão** (matchups). |
| **Olheiro** | Habilidade de avaliar jogadores: encontrar **novos jogadores** para contratar e revelar os **campeões principais dos jogadores do time inimigo**. |

- Os atributos podem ser **treinados**.
- **Conhecimento cai a cada patch novo:** parte dele fica desatualizada e o técnico precisa estudar de novo. Quanto maior o Conhecimento, mais rápido ele se atualiza.
- Na Fase 2, o **Analista** é o especialista em estudar os rivais: revela mais e mais rápido do que o Olheiro do técnico, sem substituí-lo.

### Cansaço

- O técnico tem **cansaço**, que **não pode ser treinado**.
- O cansaço **só se recupera com férias**.
- **Durante as férias o time fica sem o técnico:** sem o bônus de Macro e sem o Conhecimento dele. Tirar férias entre temporadas é seguro; no meio dos playoffs, é um risco.
- **Decidido em 18/12 (implementado):**
  - O cansaço (0 a 100) **sobe a cada treino**, na proporção dos turnos que o elenco treinou no dia, e **a cada jogo oficial**, mais nos playoffs e ainda mais no Mundial. Na agenda equilibrada, chega a 100 em **cerca de 10 meses**.
  - **Férias de até 1 mês**, proporcionais ao cansaço: quanto menos cansado, menos dias (50% de cansaço = 15 dias; mínimo de 3). Na volta, o cansaço zera.
  - **Se chegar a 100, ele se esgota:** sai sozinho por **2 meses**.
  - O **salário é pago normalmente** nas férias, como o dos jogadores.
  - **Efeito do cansaço (escolha do Claude, ajustável):** até 60, nada muda; de 60 a 100, o rendimento dele (bônus de Macro, Conhecimento no draft, Olheiro e efeito no treino) cai em linha reta até 60%. O jogo avisa quando ele passa de 60.
  - Valores em `data/config/tecnicos.json` (`cansaco`).

## 8.9 Reputação da organização

- A organização tem uma **reputação**.
- **Sobe** com títulos e bons resultados; **cai** com salários atrasados.
- Reputação alta atrai **técnicos melhores** nos anúncios.
- **Decidido em 18/12:** a reputação também muda **patrocinadores**, **facilita contratos**, traz **convites para eventos** e outras **aleatoriedades**, e mexe no **número de fãs**.
  - **Contratos (já implementado):** o jogador cobra mais para vir a um clube com reputação abaixo da fama dele.
  - **Fãs (implementado em 18/12):** começam em 1.500. Todo mês andam 15% do caminho até um alvo que cresce com o quadrado da reputação, com a torcida e com a liga (a Nacional dobra). Título (+10%), acesso (+5%), classificação para o Mundial (+8%) e título mundial (+30%) dão um salto na hora. Simulação: de 1.500 para cerca de 12 mil em dois anos de Regional com reputação 15 a 20. Uma reputação 40 na Nacional mira mais de 60 mil.
  - **Patrocinador principal (decidido e implementado em 18/12):** um por vez. Propostas chegam no começo da carreira e de cada pausa (junho e dezembro), se o clube não tem patrocinador ou o contrato está acabando: 2 propostas, ou 3 com reputação 30+. O valor mensal cresce com o quadrado da reputação (cerca de R$ 2 mil com 10, R$ 8,5 mil com 40 e R$ 30 mil com 80), em contratos de 6 ou 12 meses, com bônus por título. Romper custa 2 mensalidades, exceto nos últimos 60 dias do contrato.
  - **Convites e acontecimentos (decidido e implementado em 18/12):** em média 2 por mês na caixa de entrada, mais com reputação alta. Cada um tem escolhas com custo claro e expira em 5 dias. Exemplos: exibição em outra cidade (dinheiro e fãs, gasta energia), podcast ou live com um jogador (fãs, ego, cansaço), encontro com a torcida, torneio beneficente (doação, reputação) e polêmica nas redes (defender ou cobrar o jogador). Os de prestígio exigem reputação mínima.

## 8.10 Competições

Três níveis: **regional**, **nacional** e **mundial**.

### Calendário do ano

O ano tem 12 meses de 30 dias. Uma rodada da liga por semana.

| Período | Dias | O que acontece |
|---|---|---|
| Janeiro | 1–34 | **Pré-temporada**: janela de transferências aberta, **patch novo** |
| Fevereiro a maio | 35–150 | **Etapa 1**: 14 rodadas (1 por semana) + semifinal e final |
| Junho | 151–184 | **Pausa do meio do ano**: janela de transferências aberta, bootcamp. **Patch novo** no dia 181 |
| Julho a outubro | 185–300 | **Etapa 2**: 14 rodadas + semifinal e final |
| Novembro | 301–330 | **Mundial** (para quem se classificou) |
| Dezembro | 331–360 | **Fim de temporada**: janela de transferências aberta |

- **Até três competições por ano:** etapa 1, etapa 2 e mundial. Os dois patches anuais caem no início de cada etapa.
- **Acesso e rebaixamento ao fim de cada etapa** (2 sobem, 2 caem). Assim dá para subir para a nacional já no meio do ano. Sobem o campeão e o vice da regional; caem os dois últimos da fase de pontos da nacional.

**Tempo mínimo para respirar e treinar** (verificado por testes automáticos):
- **Liga:** 6 dias livres entre um jogo e outro (rodadas semanais); 9 dias entre a última rodada e a semifinal.
- **Preparação:** 34 dias antes do 1º jogo do ano; 41 dias entre a final da etapa 1 e a etapa 2; mais de 2 meses entre o mundial e a temporada seguinte.
- **Mundial:** mais apertado de propósito, com pelo menos 1 dia livre entre jogos na fase suíça e 3 dias no mata-mata. É onde a Resistência e o rodízio de reservas mais pesam. Há 9 dias entre a final da etapa 2 e o mundial.

### Ligas regional e nacional (mesmo formato)

**Fase de pontos**
- **8 equipes.**
- **Vitória: 5 pontos. Derrota: 0 pontos.**
- Partidas em **MD1** (ver 8.3).
- **Turno e returno: 14 jogos por equipe** (cada time enfrenta os outros 7 duas vezes).
- **Critérios de desempate**, nesta ordem:
  1. confronto direto;
  2. saldo de abates;
  3. tempo médio das vitórias (quem vence mais rápido fica na frente).

**Playoffs**
- As **4 primeiras colocadas** avançam.
- Os confrontos são **sorteados de forma totalmente aleatória**: quem se classificou em 4º pode enfrentar logo o 1º colocado.
- **Semifinais (MD5) → final (MD5)**, com draft fearless (ver 8.4).
- **Vantagem pela colocação:** o time melhor colocado na fase de pontos escolhe quem faz o primeiro pick no **jogo 1** da série. Nos jogos seguintes, alterna (ver 8.2).
- **Prêmio em dinheiro (decidido em 30/11, valores aprovados em 01/12):** campeão e vice de cada etapa ganham um prêmio pequeno, além do efeito da colocação na verba. **Regional: R$ 15.000 e R$ 6.000. Nacional: R$ 40.000 e R$ 15.000.**
- **Quem escolhe o lado:** na fase de pontos, o mais bem colocado na tabela; nas séries, o mais bem colocado escolhe no jogo 1 e depois alterna. A IA rival sempre fica com o lado azul (primeira escolha).
- **Entre os jogos de uma série MD5 (aprovado em 01/12):** dá para trocar titulares e ver o resumo do jogo anterior.
- **Jogo pulado:** se o gestor avançar o dia sem jogar, o técnico joga no automático. Sem 5 jogadores, derrota por W.O.
- **Contrato que vence no meio de uma etapa** vai até o fim dela; a saída acontece na pausa seguinte (vale para todos).

**Conexão entre regional e nacional: acesso e rebaixamento**
- O time começa na **regional**. Os melhores sobem para a **nacional** na temporada seguinte, e os piores da nacional caem para a regional.
- **2 sobem e 2 caem** ao fim de cada etapa (ver o calendário acima).

### Mundial (implementado em 10/12)

**1. Classificação (decidido em 10/12)**
- **Da sua região vai só o campeão da Nacional na etapa 2**, direto à fase suíça. O título da etapa 2 vale a vaga.
- **6 regiões e 20 times:** a sua (Brasil, 1 vaga) e cinco fictícias, cada uma com estilo e campeões favoritos:
  - **Kaigen** (forte, 3 vagas diretas e 1 no play-in): macro paciente, campeões de fim de jogo e que dependem de macro.
  - **Nordhal** (forte, 3 + 1): lutas em grupo, com tanques e lutadores.
  - **Valtória** (média, 2 + 2): caçadas, com assassinos e campeões de começo de jogo.
  - **Solmira** (média, 2 + 2): desgaste de longe, com magos e atiradores.
  - **Ilhas Corais** (fraca, 1 + 2): imprevisível, com campeões difíceis.
- Os times estrangeiros são **permanentes**: você reencontra os mesmos a cada ano, com o elenco envelhecendo e jovens chegando. Não negociam jogadores com a sua região. Em cada região, os mais fortes do ano ficam com as vagas.
- **Força (calibrada em 10/12):** forte ~64, média ~59, fraca ~53 no Normal (a Nacional fica perto de 56). O campeão da Nacional costuma estar no nível das regiões médias: em 20 Mundiais simulados, um campeão de força 59 chegou às quartas ou mais longe 7 vezes, e as regiões fortes levaram 17 títulos.

**2. Play-in (8 times, 4 vagas)**
- Dois grupos de 4 em **dupla eliminação, MD3**: quem vence duas séries se classifica; quem perde duas cai.

**3. Fase suíça (16 times)**
- A cada rodada, cada time enfrenta alguém com a mesma campanha, sem repetir confronto.
- **3 vitórias: avança. 3 derrotas: eliminado.**
- **MD1, mas MD3 quando a série classifica ou elimina alguém** (decidido em 10/12).

**4. Mata-mata (8 times)**
- Chave fixa pela campanha na suíça (3-0 primeiro). Todas as séries em **MD5** com fearless, até a grande final.

**Calendário:** play-in nos dias 302, 304 e 306; suíça de 308 a 316, em dias alternados; quartas em 320, semifinal em 324 e final em 328.

**5. Extras**
- **Bootcamp antes do torneio:** gastar dinheiro para treinar fora antes do Mundial (ver abaixo).
- ~~**Viagem e fuso horário:** cansam os jogadores e afetam a energia nos primeiros dias.~~ Descartado em 18/12.
- **Meta do mundial:** o mesmo patch do segundo semestre (sem patch especial, decisão de 18/12); o Conhecimento do técnico conta muito.
- **Prêmios individuais (implementado):** MVP do torneio (melhor nota média com pelo menos 3 jogos) e seleção do Mundial (o melhor de cada posição).
- **Premiação (decidida em 10/12, escala grande), pela fase em que o time parou:** play-in R$ 15.000 · suíça R$ 30.000 · quartas R$ 60.000 · semifinal R$ 100.000 · vice R$ 180.000 · campeão R$ 350.000 (cerca de um ano de verba da Nacional). Reputação: +3 na suíça, +5 nas quartas, +7 na semifinal, +10 para o vice e +15 para o campeão. A torcida sobe na mesma medida.
- **Bônus de classificação** previsto nos contratos é pago quando o time se classifica.
- **Viagem e fuso: não entram** (decisão do dono, 18/12: muitos detalhes para o jogador lembrar).
- **Patch especial do Mundial: não entra** (decisão do dono, 18/12: inutilizaria o patch que o time está treinando).
- **Bootcamp (decidido e implementado em 18/12):** 7 dias de treino concentrado, R$ 3.000 por pessoa (elenco + técnico). Treinos +50% na semana, e o elenco termina com energia cheia. Um na pausa de junho e outro antes do Mundial (só para quem se classificou).

## 8.11 Contratos e transferências

### Duração

- Contratos firmados por período: **6 meses, 1 ano, 2 anos** e assim por diante.

### Modelos de contrato

**1. Clássico (salário)**
- Salário **negociável, mas sem fugir muito** do valor pedido pelo jogador.
- **Quanto melhor e mais conhecido o jogador, mais difícil a negociação.** Iniciantes são mais simples de negociar.
- O salário pedido é **fortemente ligado aos atributos** do jogador.

**2. Com pagamento na assinatura (luvas)**
- Uma **quantia alta paga só na hora da assinatura**, e depois segue o salário normal.
- Aumenta a chance de o jogador aceitar, mas **ele ainda pode recusar**, dependendo de quão bom e conhecido ele é.

### Experiência

- Cada jogador tem uma **barra de experiência**.
- Quem **já disputou a regional** antes começa com alguma experiência.
- Experiência e atributos definem o quanto o jogador é "conhecido" e quanto ele pede de salário.
- **Implementado:** +1 por partida oficial da liga e +2 nos playoffs. Quem chega ao mercado já tem experiência proporcional aos anos de carreira. Ela deixa o jogador mais estável (ver 8.14) e encarece o salário pedido (+0,4% por ponto).

### Durante o contrato

- **Renegociação:** se um jogador evolui muito (por exemplo, um iniciante que ganhou muita experiência, mas assinou 2 anos com salário de iniciante), ele pode **pedir revisão do contrato com aumento de salário**.
- Se o pedido não for atendido, ele pode **quebrar o contrato, pagando uma multa, e sair**.
- **Demissão não é livre:** dependendo do contrato, o time não pode simplesmente demitir o jogador. Custo de rescisão: **50% do salário que ainda seria pago** até o fim do contrato (`data/config/contratos.json`).
- **Multa rescisória definida no contrato:** negociada na assinatura. Uma multa alta protege o jogador contra outros times, que podem levá-lo pagando esse valor; em troca, o jogador pede mais salário para aceitar uma multa alta.
- **Bônus por desempenho:** em vez de um salário alto, oferecer prêmios por título ou por classificação para o mundial. É mais barato se o time não vencer, mas mais arriscado para o jogador, então nem todos aceitam.

### Fim do contrato e renovação

- Quando o contrato acaba, é possível **renovar, se o jogador quiser**.
- O time pode fazer **ofertas enormes para segurar um jogador importante**, mesmo que nem compensem financeiramente (por exemplo, o melhor jogador da regional, às vésperas do mundial).

**Contrato que vence durante a temporada ou um evento** (responsabilidade do jogador, com redes de segurança):
1. **Dois avisos:** quando faltam **3 meses** e quando falta **1 semana** para o contrato vencer.
2. **O contrato vai até o fim do evento em andamento:** se vence no meio dos playoffs ou do mundial, o jogador fica até o fim da competição e só depois sai.
3. **Contratação emergencial:** se faltar gente, dá para contratar jogadores sem time a qualquer momento. Os disponíveis costumam ser mais fracos ou mais caros.
4. **Derrota por W.O.:** sem 5 jogadores para entrar em campo, o time perde a partida.

### Trocas e propostas

- **Trocas, compras e propostas só podem ser feitas fora de competições em andamento.**
- Quem propõe a troca pode **oferecer dinheiro junto**.
- O resultado depende do **nível do seu jogador, do nível do jogador rival e do dinheiro oferecido**. Com uma quantia absurdamente grande, é possível trocar um jogador mediano por um ótimo.
- **Os outros times também fazem propostas** pelos seus jogadores, principalmente os que se destacaram. Você pode aceitar, recusar ou fazer uma contraproposta.
- **O jogador precisa aceitar a troca:** ele pode recusar ir para um time com reputação muito menor que a do atual.

### Regras provisórias da implementação (etapa 2)

Definidas pelo Claude para a lógica funcionar; podem ser mudadas pelo dono do projeto. Números em `data/config/contratos.json`, `mercado.json` e `tecnicos.json`.

- **Calendário:** 1 mês = 30 dias. Salários cobrados no primeiro dia de cada mês.
- **Negociação:** cada jogador tem uma **paciência** (iniciantes 4, estrelas 2). Proposta recusada tira 1; proposta muito baixa (abaixo de 60% do esperado) tira 2. Sem paciência, ele encerra a negociação por **15 dias**. Cada recusa vem com uma dica do salário esperado.
- **Tolerância:** iniciantes aceitam até ~15% abaixo do pedido; estrelas, só ~2%.
- **Valor da proposta:** luvas valem um pouco mais que salário (dinheiro na mão) e bônus valem só uma parte do valor (são incertos).
- **Reputação:** jogadores mais famosos que a organização cobram mais.
- **Ego:** a partir de ego 75, o jogador só assina com cláusula de titular.
- **Rescisão:** dispensar custa **metade do salário que ainda seria pago**.
- **Salário atrasado:** se não há dinheiro, nada é pago, o valor acumula, a satisfação de cada jogador cai 15 e a reputação cai 5 por mês.
- **Mercado:** 40 agentes livres (8 por posição); 25% são trocados todo mês.
- **Técnico:** um anúncio por vez; candidatos desistem 14 dias depois de chegar; contratado pelo salário que pede (sem negociação nesta versão).

## 8.12 Economia da organização

- **Verba mensal da liga:** recebida no primeiro dia de cada mês, antes dos salários. **Regional: R$ 12.000; nacional: R$ 30.000** (provisório), multiplicada pela posição na última etapa: **1º lugar recebe 1,5x, último 0,75x** (sem histórico: 1x).
- **Investimento inicial suficiente:** o capital inicial de cada dificuldade precisa permitir montar um time para começar (pelo menos os 5 titulares, mesmo sem reservas no início) e mantê-lo pelos primeiros meses.
  - Custo medido no mercado: 5 titulares medianos da regional ~R$ 12.800/mês; com técnico ~R$ 16.800; elenco completo ~R$ 24.000.
  - **Normal (R$ 80.000):** sustenta 5 titulares + técnico por mais de 1 ano. **Difícil (R$ 40.000):** por uns 8 meses. Com elenco completo, o time precisa vencer ou subir de liga.
- **Empréstimo bancário:** **juros de 5% ao mês**, parcelas fixas.
  - **Prazos:** 3, 6 ou 12 meses. Exemplo: R$ 50.000 em 12x = 12 parcelas de ~R$ 5.641 (~R$ 17.700 de juros). Caro de propósito: é um recurso de emergência.
  - **Limite:** 6 verbas mensais da liga atual (regional: R$ 72.000). Mínimo R$ 5.000. **Um empréstimo por vez.**
  - **Quitar antes:** possível a qualquer momento, pagando o saldo devedor (sem os juros futuros).
  - **Parcela atrasada:** multa de 10% da parcela, a dívida acumula e a reputação cai 3.
  - **Falência:** com **3 parcelas atrasadas** e sem dinheiro para pagar a dívida atrasada, a organização **vai à falência e a carreira termina**.

## 8.13 Times rivais

- **Cada rival tem sua própria gestão:** contrata, renova, dispensa e administra o dinheiro, como o jogador.
- **Quanto maior a dificuldade, melhor a administração dos rivais.**
- **Jogos entre rivais** aparecem só como **resultado e tabela** (sem assistir), decidido em 30/11.

**Implementado em 01/12, com o pedido do dono:** a troca de jogadores não é obrigatória. Ela acontece às vezes, conforme o desempenho; os times ricos compram e pagam melhor; é mais difícil tirar jogador de time rico; e ninguém sabe os campeões favoritos dos seus jogadores sem bons olheiros.

- **Os 15 rivais** (`data/config/liga.json`) têm nome, sigla, cor e **perfil de investimento**: rico, estável ou modesto. A regional começa com 1 rico, 3 estáveis e 3 modestos; a nacional, com 2, 4 e 2.
  - A força inicial depende da dificuldade. No Normal, a média dos titulares é 44 na regional e 56 na nacional, perto do mercado de cada liga.
  - O perfil soma +5 (rico) ou −5 (modesto).
- **Dinheiro dos rivais:** recebem a mesma verba da liga que o jogador, mais um patrocínio do perfil, e pagam salários todo mês.
  - A folha tem um teto: uma parte da receita, mais o caixa guardado diluído em 36 meses.
  - Só o dono dos times ricos cobre o caixa quando falta.
  - Time com folha muito acima do teto (por exemplo, depois de cair) dispensa reservas, vende titulares mais barato e, no fim da janela, rescinde com o mais caro.
- **Treino e evolução:** todos os jogadores (os seus, os dos rivais e os agentes livres) evoluem todo mês com a mesma regra:
  - jovens com margem até o potencial sobem mais;
  - atributos altos sobem devagar;
  - o técnico (Macro + Conhecimento) acelera;
  - a queda pela idade começa no Micro aos 27; Farm aos 29, Resistência aos 28, Macro aos 31, Mental aos 32;
  - enquanto a agenda não existe, cada time treina no **plano padrão do técnico**, que foca o atributo que mais pesa e mais falta na posição.
- **Escalação:** antes de cada jogo, o técnico rival escolhe o melhor de cada posição pesando a energia (titular esgotado dá lugar ao reserva).
- **Renovação:** a 90 dias do fim, o rival oferece o salário pedido (os ricos, um pouco mais) a quem quer manter. Quem não renova vai para o mercado de agentes livres.
- **Mercado entre temporadas:**
  - Os rivais se reforçam por vontade própria nas janelas de fim de temporada e de pré-temporada. Na pausa do meio do ano, só quem ficou sem jogador numa posição vai ao mercado.
  - **Busca mensal (aprovada em 01/12):** fora das janelas, todo dia 1, o rival com dinheiro e espaço na folha olha só os agentes livres. Assim ele não deixa para o gestor, sozinho, os bons que aparecem no meio da etapa.
    - Ele só contrata quem melhora o titular em pelo menos 6 pontos, no máximo um por fase do calendário.
    - Comprar jogador de outro time continua só nas janelas, para todos.
  - Em cada dia de ação da janela, o time só tenta com uma chance que cresce com a cobrança da diretoria, a posição vazia e o perfil rico.
  - O alvo é a posição mais fraca, e só vale contratar quem melhora o titular em pelo menos 4 pontos (sem compras sem sentido).
  - Procuram em agentes livres e nos outros times, inclusive o seu, pesando melhora, taxa e salário.
  - Um agente livre que você estava olhando pode assinar com um rival. Depois disso, tirá-lo de lá custa uma taxa e um salário maior.
- **Preço e disposição para vender:**
  - Valor de mercado = um ano do salário pedido, ajustado por idade, potencial e tempo de contrato.
  - O time pede mais conforme o perfil (rico +80%, estável +35%, modesto +10%), mais se for titular ou o melhor do elenco, e menos com caixa no vermelho, folha acima do teto ou contrato acabando.
  - **Time rico não vende titular: só pela multa rescisória.** Nunca pedem mais que a multa.
  - Para mudar de time, o jogador quer pelo menos 10% a mais do que já ganha; a reputação do comprador também pesa.
  - As multas dos rivais são de 24 salários (ricos), 15 (estáveis) e 12 (modestos).
- **Propostas pelos seus jogadores:** você pode aceitar, recusar ou igualar o salário oferecido (direito de preferência).
  - Time rico com caixa paga a multa, e aí não dá para recusar.
  - Sem resposta em 5 dias, a normal cai; a pela multa fica com a decisão do jogador (lealdade e salário).
  - Depois de uma proposta, o jogador fica 180 dias sem ser procurado, e o ego dele sobe um pouco.
  - Quem acabou de chegar a um time rival não é revendido nos primeiros 180 dias do contrato. Isso evita o vaivém do mesmo jogador entre os ricos.
  - Um time sem nenhum jogador de uma posição vai ao mercado por ela antes de qualquer outra carência, mesmo que alguém improvise ali.
- **Olheiros (vale para todos):** os campeões Main e Mono de um jogador só são conhecidos por quem tem técnico com olheiro a partir de 60 (a mesma regra do jogador).
  - Sem isso, o time só sabe o que viu em partidas oficiais. Cada partida com um campeão aumenta o respeito por ele.
  - A IA bane e escolhe com essa informação. Ao avaliar jovens para contratar, o olheiro também erra mais ou menos o potencial.
  - **Revisto em 03/12:** os jogos dos últimos 90 dias pesam inteiros e os antigos, metade; com olheiro de 40 a 59, cada Main ou Mono tem chance de ser descoberto (0% a 50%); e a IA, ao banir, desconta o valor que o campeão tem para o próprio time (campeão forte para os dois lados fica aberto para ela tentar escolher primeiro).
  - **Sem vazamento de treino (03/12):** o dono pediu cuidado para não haver descoberta sem explicação; o que é treinado na sala fechada não vaza. Uma mecânica futura de espionagem (por exemplo, invasão dos computadores da sede) fica para planejar depois.
  - **Sem tela de "o que eles sabem de você" (decidido em 03/12).** O jogador não vê o que os rivais sabem do time dele. O tutorial do começo do jogo explica que os rivais observam com o que cada jogador joga nas partidas oficiais, e um tutorial curto explica o olheiro. Blefar (jogar outro campeão para desviar os banimentos) fica por conta da leitura do próprio jogador.
- **Diretoria e técnico:** colocação pior que a esperada pelo perfil (rico: 2º, estável: 4º, modesto: 6º), por mais de uma posição, em 2 etapas seguidas, derruba o técnico.
- **Reputação de todos os times:** sobe com boas colocações (+6 o campeão) e cai com as ruins; subir de liga dá +4 e cair, −4. A cada etapa ela volta 8% para a base do time, para nenhum time virar ímã eterno só pelo passado.
- **Base:** time com menos de 5 jogadores contrata na hora o agente livre mais em conta que aceitar ou sobe um jovem de 17 anos da base.
- **Aposentadoria:** agentes livres a partir dos 30 anos (ou fracos demais) podem parar no fim da temporada.

- **Dificuldade:** além da força inicial, a receita dos rivais é multiplicada por (qualidade média ÷ 50) elevado ao expoente do salário. Assim, rivais fortes conseguem pagar os elencos fortes e a dificuldade não some com o tempo.

**Laboratório de temporadas (01/12, `tools/calibracao/calibrar_temporadas.gd`, com o seu time no automático):**

| Medida | Normal, 6 anos | Difícil, 4 anos |
|---|---|---|
| Força média dos titulares, regional | 42 no início, depois entre 44 e 48 | 52, depois entre 51 e 55 |
| Força média dos titulares, nacional | 56 no início, depois entre 56 e 60 | 66, depois entre 63 e 65 |
| Títulos da nacional | ricos 7 de 12, estáveis 5 (com a busca mensal: ricos e estáveis empatados nas duas ligas somadas, 11 a 11) | ricos 5, estáveis 3 (de 8) |
| Títulos da regional | estáveis 7, modestos 4, ricos 1 | estáveis 4, modestos 4 |
| Transferências entre times | cerca de 6 por ano, mais cerca de 20 contratações de agentes livres | parecido |
| Times que ficaram com caixa negativo | nenhum | nenhum |
| Trocas de técnico | cerca de 2 por ano | parecido |

- Os times ricos ganham mais, mas não sempre: estáveis e modestos também levam títulos, e todo ano sobem e caem times diferentes.
- O ponto a vigiar é a nacional, que fica 2 a 4 pontos mais forte com o tempo, porque os jovens dos times ricos evoluem com técnicos bons.

## 8.14 Experiência e idade

- **Veteranos rendem mais**, principalmente em jogos decisivos, **mas sem tornar os jovens inúteis**:
  - A experiência dá um **bônus pequeno, de no máximo ~4%**, que aparece principalmente em **playoffs e no mundial**.
  - **A idade cobra seu preço:** a partir de ~27 anos, os atributos começam a cair devagar, com o **Micro (reflexo) caindo primeiro** e o **Macro durando mais**.
  - **Jovens** têm potencial, **evoluem mais rápido nos treinos** e pedem salários menores.
  - Resultado: o veterano é a peça segura para o jogo decisivo; o jovem é o investimento que pode virar craque.
- **Como a experiência pesa (decidido em 01/12): estabilidade, não bônus.** O veterano não fica mais forte; ele oscila menos.
  - A "forma do dia" de cada jogador varia menos quanto mais experiência ele tem (até 40% menos com experiência cheia, 120 pontos). O Mental também estabiliza, como antes.
  - Em partida decisiva (playoffs; mundial depois), o dia ruim de quem tem pouca experiência pesa mais. Só o lado negativo cresce: o veterano não ganha nada a mais, o novato perde no nervo.
  - Na prática, numa final, um jogador sem experiência rende cerca de 1% a menos em média e oscila bem mais. Com experiência cheia, rende o que vale e quase nunca tem um dia muito ruim.
  - O jovem continua com o reflexo no auge e o teto mais alto: ganha no duelo direto, o veterano é a aposta segura. A queda do reflexo com a idade fica na evolução (ver 8.13).
  - Ficou de fora, por ora: a pressão de estar perdendo durante a partida (a forma é sorteada no começo).
- **Ganho de experiência:** +1 por partida oficial da liga, +2 nos playoffs e **+2 no Mundial** (decidido em 21/12: igual aos playoffs, para não quebrar a progressão).

### 8.14.1 Aniversário, aposentadoria e contrato por idade (decidido em 02/12)

- **Aniversário aleatório.** Cada jogador faz aniversário num dia do ano, sorteado quando ele é criado (saves antigos ganham um dia fixo derivado do id). A idade sobe nesse dia.
- **Ninguém sai no meio de um campeonato.** Todas as decisões de idade usam a **idade no fim da temporada**: quem completa 40 em junho é tratado como quem completa 40 em janeiro.
  - No **dia 1 do ano**, quem termina a temporada com **32 ou mais** pode **anunciar** que se aposenta no fim dela. Chance: 5% aos 32, 8% aos 33, 12% aos 34, 17% aos 35, 24% aos 36, 33% aos 37, 45% aos 38, 62% aos 39 e **100% aos 40** (teto). Agente livre desiste 1,5 vez mais.
  - Quem anunciou **joga a temporada inteira** e sai no **dia 331** (fim de temporada), com a janela aberta para repor. O contrato termina **sem multa**. Ele não renova nem assina contrato novo.
  - Agentes livres fracos demais (nível abaixo de 28, com 24 anos ou mais) também param no fim da temporada.
- **Contrato encurta com a idade** (pela idade no fim da temporada em que é assinado): até 31 anos, qualquer duração; de 32 a 35, até 2 anos; 36 ou mais, só 1 ano. Nenhum contrato passa do fim da temporada dos 40.
- Os rivais seguem as mesmas regras e só renovam veteranos de 34 anos ou mais que sejam titulares.

### 8.14.2 Nomes dos jogadores (decidido em 02/12)

- Nome real: primeiro nome + sobrenome, de listas brasileiras (142 nomes e 100 sobrenomes).
- Apelido: uma de quatro estratégias, por peso: sílabas combinadas (Kazen, Vynar), palavra (Corvo, Faísca, Nexus), derivado do primeiro nome real (Gabzin, Clazin, Danito) e palavra com número (Drift51). **Nunca se repete** no mesmo mundo.
- **O usuário pode renomear qualquer jogador** (do elenco dele, dos rivais ou do mercado). O nome fica no jogador: vai junto quando ele troca de time, fica salvo e aparece nas notícias antigas.

## 8.15 Interface e apresentação (decidido em 04/12)

Plano completo: [planejamento/interface_premium.md](planejamento/interface_premium.md).

- **Liga em azul, com peso de competição.** A Nacional precisa parecer claramente maior que a Regional: aço e ouro velho na Regional, azul-cristal e platina na Nacional, prisma no Mundial. Topo de transmissão, faixa ao vivo, jogo da rodada e líderes na Nacional.
- **Personagens na sede: aprovados.** Realistas isométricos, combinando com a arte atual, renderizados no Blender, com proporções diferentes e muitas combinações (corpo, pele, cabelo, barba, óculos, roupa do clube). Cada um aparece fazendo a atividade da agenda.
- **Aprovados também:**
  - coletiva depois do jogo;
  - relatório do olheiro sobre o rival;
  - notas, destaque e estatísticas da temporada;
  - caixa de entrada;
  - memória do clube;
  - termômetro da torcida.
- **Aprovados do plano:**
  - estilo único;
  - regras de movimento;
  - draft com cara de transmissão;
  - pós-jogo;
  - Blender como estúdio de arte pré-renderizada.
- **Troféus (07/12):** sem 3D em tempo real; o giro é pré-renderizado no Blender.
- **Mundial com cara de AAA (18/12):** identidade própria em violeta e ouro sobre preto-violeta. A arena tem um globo holográfico (continentes em pontos de luz, anéis orbitais com as gemas das regiões) e cada região tem cor e emblema. O troféu é de cristal com seis gemas (uma por região) e gira em 72 quadros a 18 fps. Há uma cerimônia de campeão. **Movimento fluido em tudo:** entradas em cascata, halo que respira, brilho no ouro, linhas que se desenham, confete. **Nada quadrado:** modelos com muitos polígonos e interface com cantos e curvas. Maquetes na página Mundial do canvas; arte e scripts do Blender em `docs/planejamento/maquetes/mundial/` e `tools/arte/blender/`.
- **Sede viva (22/12):** a tela principal da carreira vira uma cena animada, no espírito de Game Dev Tycoon e Punch Club.
  - A sala é pré-renderizada no Blender e a luz muda com a hora; LEDs, uniforme, bandeiras e paredes seguem a cor do clube.
  - Cada jogador joga, cansa e comemora. Do treino saem esferas com o ganho real do dia.
  - Barra do topo com dinheiro, fãs, reputação, energia, satisfação, cansaço do técnico e **velocidade do tempo** (pausar, 1×, 2×, 3×). O jogo pausa sozinho quando acontece algo.
  - Clicar em um jogador aproxima a câmera e abre a ficha e as ações: conversar, dar folga, premiar.
  - **Personagens realistas (aprovado e implementado em 23/12):** mesmo nível da tela de abertura. São 10 corpos de jogador (6 homens, 4 mulheres) e 2 de técnico, com rosto tirado dos retratos da carreira. O jogo escolhe o corpo pelo sexo e pelo cabelo e acerta o **tom de pele e a cor do cabelo** de cada pessoa. **Mulher nunca recebe corpo masculino, nem o contrário.** Uniforme, paredes, LEDs e estandartes seguem a cor e a bandeira do clube.
  - **Movimento (23/12):** capturas reais, pés que não deslizam, passagem entre movimentos com inércia, tecido simulado e cabelo com mola (balança com a cabeça).
  - **Vida na sede (23/12):** quem se parece com um dos corpos completos levanta, toma café na copa, conversa com o técnico na mesa e volta ao computador. Há um corpo completo masculino e um feminino, e técnico ou técnica. Acontece uma vez por dia em 1×, de tempos em tempos com o jogo pausado e quando você conversa com essa pessoa. Só com técnico contratado e presente. **Próximas cenas:** folga no pufe, dois jogadores conversando (time satisfeito), jogador isolado (satisfação baixa) e o time inteiro na mesa (véspera de partida).
  - **O dia na tela (23/12):** começa pausado às 8h. Um dia dura 28 s em 1×, 12 s em 2× e 5 s em 3×; às 22h a lógica passa **um** dia. O tempo segura com ficha ou outra tela aberta, para quando algo acontece e não anda em dia de jogo. As esferas da manhã e da tarde são os ganhos reais do último dia processado.
  - **Nomes na barra do topo (22/12):** Reputação do clube, Energia do time, Satisfação do time (médias dos titulares) e Cansaço do técnico. Tocar abre o valor de cada jogador.
  - **Agenda de arrastar:** peças de atividade soltas na semana, com a curva de energia e os ganhos previstos na hora.
  - Roteiro em `docs/planejamento/prompt_gpt_sede_viva.md`; maquetes na página Sede viva do canvas.
- **Tamanho no navegador (07/12):** até 60 MB para chegar ao menu e até 170 MB no total. O resto vem em pacotes que carregam durante o jogo (desde 23/12, a arte da sede é o primeiro: `sede.zip`, baixado enquanto o jogador está no menu); nenhum pacote passa de 200 MB; atlas de no máximo 2048 × 2048.
- **Campeões:** o lote 2 segue o processo de antes. O ideal é o Blender, para declarar menos arte de IA. Primeiro, um campeão de teste no Blender para comparar.

### 8.15.0 Aparência das pessoas (implementado em 08/12)

Cada jogador e técnico tem sexo, corpo (altura × porte), tom de pele, cabelo, cor do cabelo, barba e óculos, sorteados uma vez e guardados no save. **O sexo vem primeiro e decide o nome e o resto; mulher nunca tem barba (decisão do dono, 09/12).** Cerca de 35% das pessoas do elenco e 25% dos técnicos são mulheres. Os textos do jogo concordam com o sexo. As opções e frequências ficam em `data/config/aparencia.json`, para a arte acrescentar peças sem mexer em código. Técnicos são, em média, mais velhos na aparência: mais grisalhos, carecas, barbas e óculos.

### 8.15.1 Vida do clube: como funciona (implementado em 08/12)

Valores em `data/config/clube.json`; interface no CONTRATO 2.10.

- **Notas (2 a 10):** cada jogador recebe uma nota por partida oficial. Pesa o que ele fez para a posição (abates, assistências e mortes contra o esperado de um topo, caçador, meio, atirador ou suporte), o resultado e o ouro contra o rival da mesma rota. Calibrado para os vencedores terem média perto de 7 e os perdedores perto de 5. O **destaque** é a melhor nota do time vencedor.
- **Estatísticas da etapa e líderes:** abates, KDA, destaques, nota média e campeões mais usados. KDA e nota só entram nos líderes com metade das rodadas jogadas.
- **Coletiva:** depois de cada jogo oficial seu (menos W.O.), duas perguntas com três respostas cada. A primeira fala do resultado; a segunda cita o destaque, se for seu, ou o seu jogador de pior nota. As respostas mexem na torcida e na satisfação, ego ou lealdade de quem foi citado, dos reservas dele ou do elenco. Pular não tem efeito. Vale só no dia.
- **Torcida (0 a 100, começa em 30):** sobe e desce com vitórias, derrotas, sequência ruim, título, vice, acesso, rebaixamento e coletivas. No fim do mês, torcida alta (70+) sobe a reputação um pouco; baixa (20 ou menos) desce.
- **Relatório do olheiro:** só o que você sabe do rival. Campeões vistos em jogos oficiais, Main e Mono que o seu olheiro descobriu, confiança da informação, quem está em boa fase, o que eles mais banem e a forma recente.
- **Memória do clube:** temporadas com o destaque de cada etapa, títulos, acessos, recordes (maior vitória, maior sequência, mais abates numa partida, maior venda), ex-jogadores e torcida.
- **Caixa de entrada:** guardada no save (as 150 últimas). As mensagens nascem dos avisos do jogo; propostas, pedidos dos jogadores, contratos vencendo e coletivas pedem resposta e ficam marcadas quando você responde.

## 9. Camada de negócio (Fase 2)

Entra depois que o núcleo estiver divertido. Feita em menus e painéis, não em 3D.

- Gaming house
- Patrocinadores
- Loja de produtos
- Criadores de conteúdo
- Staff (técnico, analista, psicólogo etc.)
- Finanças da empresa

Detalhes: **[A DEFINIR]**

## 10. Roteiro

### Fase 1 — Núcleo
- [x] Tela inicial com configuração de dinheiro e dificuldade (predefinições + personalizado)
- [x] Geração de jogadores com posição, atributos, domínio de campeões e traços ocultos
- [x] Contratação do elenco, técnico, contratos e economia (salários, verba, empréstimo)
- [x] Calendário do ano (dias de jogo das etapas e do mundial)
- [x] Agenda semanal, treino e ego (lógica; telas com o GPT)
- [x] Campeões fictícios (50, catálogo e laboratório de equilíbrio)
- [x] Draft (sistema, IA e patch escondido; tela com o GPT)
- [x] Simulação de partida (lógica e narração; tela com o GPT)
- [x] Liga: times rivais, rodadas, tabela, playoffs, acesso e rebaixamento (lógica; telas com o GPT)
- [x] Gestão dos rivais, evolução dos jogadores e mercado entre times (lógica; telas com o GPT)
- [x] Mundial (lógica, telas, troféu girando e cerimônia de campeão)
- [x] Salvar e carregar (lógica; menus com o GPT)
- [ ] Versão de navegador publicada no itch.io (exportação pronta e testada em 21/12; falta o dono subir: `docs/PUBLICACAO.md`)

### Fase 2 — Negócio
- [ ] Itens da seção 9

## 11. Decisões em aberto

- Tutorial do começo do jogo: o que ensina e em que ordem (inclui "os rivais observam com o que você joga" e o olheiro)
- Valores de dinheiro inicial e de cada nível de dificuldade (provisórios em `data/config/dificuldades.json`, calibrar com a economia)
- Fase 2: gaming house, loja de produtos, criadores de conteúdo e o resto da comissão (analista, psicólogo)

Já decididas e tiradas desta lista: penalidade fora da posição, acampamentos da selva, técnico (cansaço e férias), reputação, meta e Mundial.
