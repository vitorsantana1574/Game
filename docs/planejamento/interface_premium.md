# Plano de interface, animação e arte

**Roteiro pronto para o GPT:** [prompt_gpt_interface.md](prompt_gpt_interface.md) · **Maquetes de todas as telas:** [maquetes/](maquetes/)

**Data:** 04/12/2026 · **Autor:** Claude · **Status:** aprovado pelo dono em 04/12, com as ressalvas da seção 7

- A **seção 1** é trabalho liberado: a lógica já está pronta e só falta a tela.
- As **seções 2 a 6** foram aprovadas, com as mudanças da seção 7.
- Em 07/12 o dono recusou o 3D em tempo real (troféus giram em quadros pré-renderizados, seção 10) e aprovou o orçamento de tamanho (seção 12).

Base da análise:
- telas atuais (sede, Liga, draft, partida, resultado), capturadas em 1920×1080;
- o `CONTRATO.md` comparado com o que a interface realmente chama;
- `assets/CREDITOS.md`.

---

## 1. O que o GPT ainda precisa fazer (lógica pronta, sem tela)

Cruzei as funções e os sinais do `Jogo`/`Eventos` com o código de `ui/`. Abaixo está tudo o que existe na lógica e ainda não aparece para o jogador.

### Prioridade 1: sem isto, uma temporada não se joga direito

| # | O que falta | Contrato | O que a tela precisa |
|---|---|---|---|
| 1 | **Agenda semanal** | 2.9 | Usa `agenda`, `definir_agenda`, `copiar_agenda`, `escolher_campeoes_x1`, `previsao_semana` e `atividades_treino`. Precisa de: grade 7 dias × 2 turnos por jogador; modelos; "copiar para outro jogador"; os 2 campeões do X1. Antes de confirmar, mostrar a previsão: energia, risco de indisposição, carga e custo. E um aviso claro enquanto a agenda estiver vazia (semana vazia não treina ninguém). |
| 2 | **Convivência** | 2.9 | Usa `conversar` (elogiar, cobrar, prometer), `dar_premio`, `definir_capitao`, `confraternizar` e o bloco `convivencia` da ficha. |
| 3 | **Avisos do elenco** | 2.9 | Sinais `indisposicao`, `resumo_semana`, `pede_para_sair`, `pede_vaga`, `promessa_cumprida`, `promessa_quebrada`, `maestria_mudou_de_faixa` e `tecnico_voltou_do_treino`. Hoje nenhum aparece. |
| 4 | **Propostas por jogadores seus** | 2.8 | Usa `listar_propostas` e `responder_proposta`, mais os sinais `proposta_recebida`, `proposta_expirou` e `jogador_vendido`. Hoje um rival pode fazer proposta e o jogador nunca fica sabendo. |
| 5 | **Comprar jogador de rival** | 2.8 | Usa `listar_jogadores_de_rivais`, `consultar_compra` e `propor_compra`. |
| 6 | **Empréstimo** | 2.3 | Usa `opcoes_emprestimo`, `simular_emprestimo`, `contratar_emprestimo`, `quitar_emprestimo` e `estado_emprestimo`. Sem tela, quem fica sem dinheiro não tem como pedir crédito: os salários atrasam e o elenco perde lealdade. |
| 7 | **Técnico** | 2.2 / 2.9 | Usa `treinar_tecnico` (Macro, Conhecimento ou Olheiro, por 7 ou 14 dias) e `dispensar_tecnico`. |
| 8 | **Dia de jogo** | 2.9 | Mostrar que um titular indisposto foi trocado por um reserva. O último botão verde do quadro "Jogo de hoje" fica cortado pela rolagem. |

### Prioridade 2: completa o jogo

| # | O que falta | Contrato | Detalhe |
|---|---|---|---|
| 9 | **Arte dos 20 campeões do lote 2** | 2.4 | Retrato, recorte do draft (`icones/`) e arte grande (`sumario/`) de: quibria, ulbarro, haldora, alamberio, sirigal, yesmara, molherio, grumio, dobrio, ilvara, estroncio, gaveola, jovelia, xelmo, yaveli, rendal, hevila, brevina, nodaria, zarpo. Hoje aparecem só as iniciais. |
| 10 | **Efeitos das mecânicas novas na partida** | 2.7 | Covos, trilhos, troca de modo, siris, camuflagem, paredes, supressão, silêncio e medo, intocável, correnteza, ricochete, corda bamba, enraizar, troca de lugar, breu e limpeza (a lista completa está na mensagem de 02/12). |
| 11 | **Catálogo de campeões** | 2.4 | Usa `detalhe_campeao` e `atributos_campeao`: ficha com passiva, 3 habilidades, curva de força, posições, forte e fraco contra, build. **Ainda não existe ícone de habilidade de nenhum campeão:** são 200 no total (50 × 3 habilidades + passiva). |
| 12 | **Catálogo de itens** | 2.4 | Usa `listar_itens`. |
| 13 | **Patch** | 2.6 | Usa `patch_atual` (número e dias até o próximo) e o sinal `patch_novo`. A força escondida do patch **não** aparece, por regra do jogo. |
| 14 | **Notícias** | 2.8 | Usa `listar_noticias`. |
| 15 | **Idade e nomes** | 2.8 | Usa `renomear_jogador` e o sinal `jogador_renomeado`. Selo "última temporada" para quem anunciou aposentadoria. Avisos `aposentadoria_anunciada` (dia 1 do ano) e `aposentadorias` (dia 331). |
| 16 | **Menu de saves** | 2.1 | Usa `excluir_save`. O Pesadelo aparece bloqueado no seletor, mas a tela não consulta `pesadelo_desbloqueado()`. |
| 17 | **Som** | — | `audio/efeitos` e `audio/musica` estão vazios. O jogo inteiro está sem som hoje. |
| 18 | **Textos fixos da Liga** | 2.8 | "Os dois últimos caem" e "Campeão e vice sobem" estão escritos à mão em `tela_liga.gd`. Devem vir de `estado_liga()["caem"]` e de `sobem`. |

Sinais emitidos pela lógica que nenhuma tela escuta: `agenda_mudou`, `jogador_contratado`, `jogador_saiu`, `mercado_atualizado`, `tecnico_contratado`, `tecnico_saiu`, `emprestimo_contratado`, `patch_novo`, `draft_concluido`, `partida_simulada`, `dia_de_jogo`, `rodada_jogada`, `playoffs_definidos`, `serie_encerrada`, `etapa_encerrada`, `liga_mudou`, `premio_recebido`, `carreira_salva`, além dos já citados. Nem todos precisam de aviso, mas vários alimentam a caixa de entrada sugerida em 4.4.

---

## 2. Linguagem visual: de "telas bonitas" para "um jogo só"

Hoje cada área tem seu próprio tema (`tema_abertura.gd`, `tema_draft.gd`, `estilo_liga.gd`):
- a sede e a Liga são verde-escuro com acentos menta;
- o draft é azul-marinho;
- a vitória e a derrota são azul-gelo.

Cada uma funciona sozinha, mas a passagem entre elas parece troca de programa.

**Sugestão: um sistema de estilo único** (`ui/temas/estilo.gd`), com:
- **Base comum:** fundo, superfícies, bordas, texto principal e secundário, sucesso, alerta, perigo.
- **Cor de contexto:** cada área muda só o acento, não a base.
  - Sede e gestão: verde da organização. Já existe a bandeira do clube; o acento pode vir da cor dela.
  - Competição (Liga, draft, partida): azul-gelo do Crystal Legends.
  - Times na partida: ciano × coral, como já está.
- **Escala tipográfica fixa:** 5 tamanhos (título de tela, título de painel, corpo, legenda, número grande). Números com algarismos de largura fixa, para placares e dinheiro não "dançarem".
- **Componentes reaproveitados:** cartão de jogador, cartão de campeão, linha de tabela, aviso, botão primário e secundário, selo (Main, Mono, Capitão, Indisposto, Última temporada) e janela.
- **Moldura premium:** cantoneiras metálicas com um ponto de cristal, renderizadas no Blender e usadas como `NinePatchRect`. Aparecem só em janelas importantes (premiação, proposta, resultado). Se aparecerem em tudo, deixam de ser especiais.

---

## 3. Melhorias no que já existe

### 3.1 Sede: de imagem com botões para escritório vivo

**Hoje:**
- A sede é uma ilustração isométrica única com pontos clicáveis.
- O painel abre **por cima** da arte e cobre o cômodo que o jogador clicou.

**Sugestão** (a mais importante deste plano):

1. **O painel desliza da lateral direita** e a arte se desloca e aproxima suavemente do cômodo escolhido. O jogador continua vendo onde está.
2. **O elenco aparece na sede fazendo o que a agenda manda.** A lógica já tem as duas peças: `aparencia` (0 a 19, estável por pessoa, CONTRATO 2.5) e a atividade de cada jogador em cada turno.
   - X1, farm ou interna: nos computadores.
   - Análise: na mesa de reunião.
   - Relaxar: na hidromassagem ou no sofá.
   - Psicólogo: numa sala lateral.
   - Descanso: ausente.
   - Indisposto: cadeira vazia com um bilhete.

   Clicar num jogador abre a ficha dele. É a forma mais natural de mostrar que a agenda funciona, sem precisar de tabela.
3. **A luz muda com o turno** (manhã, tarde, noite): o sol pela janela, as luminárias acendem e as telas dos computadores brilham à noite.
4. **A vitrine de troféus fica de verdade.** A estante da arte já existe: as taças conquistadas aparecem nela, vazia no começo da carreira. O troféu da Regional e o da Nacional já foram modelados no Blender.
5. **O quadro do calendário na parede** mostra o próximo jogo e o dia de pagamento sem precisar abrir nada.
6. **Rodapé fixo com "Avançar dia" e "Avançar até o próximo evento"** (sugestão que já está no CONTRATO 2.5). Durante o avanço, os dias passam no quadro e os personagens trocam de atividade, como um time-lapse curto que o jogador pode pular.

### 3.2 Draft: de grade de cartões para transmissão

**Hoje:**
- A grade de campeões ocupa a tela.
- Os lados mostram "Escolha 1…5" em texto.
- O nome do campeão fica escrito sobre o rosto do retrato.

**Sugestão:**
- **Os lados viram as fileiras dos atletas:** 5 faixas verticais por time, com o apelido do jogador e a rota. Quando o campeão é escolhido, o retrato entra na faixa com um encaixe de cristal na cor do time.
- **Os banimentos ficam numa faixa no alto**, com os retratos dessaturados e um corte.
- **Faixa de fase no centro:** "Banimentos 1", "Escolhas 1"… e de quem é a vez, com a cor do time.
- **Uma grade menor**, com o nome **abaixo** do retrato, filtro por rota e busca.
  - Os selos Main e Mono do seu jogador substituem a estrela, que hoje não diz o que significa.
  - Passar o mouse mostra uma mini-ficha: curva, forte e fraco contra.
- **Escolha confirmada:** o retrato sobe da grade até a faixa do atleta. O elemento é o mesmo, então o olho acompanha o movimento.
- **Cor:** ver decisão 7.1.

### 3.3 Partida e resultado

Já é a parte mais rica do jogo. Sugestões pontuais:
- **Abertura da transmissão** de 2 a 3 s antes da partida oficial: as duas bandeiras se encontram no centro, o nome da etapa aparece e a câmera desce sobre a Caldeira.
- **Câmera nos melhores momentos:** aproximação e deslocamento suaves até onde acontece o lance, em vez do mapa sempre inteiro.
- **Pós-jogo em 3 cartões** depois da vitória ou derrota, que já ficou muito boa:
  1. placar e objetivos (já existe);
  2. destaque da partida e notas dos 5 (precisa de lógica, ver 4.3);
  3. o que mudou no elenco: dinheiro, pontos, satisfação, ego e maestria. A lógica já calcula tudo isso; falta mostrar.
- **Contadores animados:** o prêmio e os pontos sobem até o valor final.

### 3.4 Liga

- Setas de subida e descida na classificação depois de cada rodada, com a linha deslizando para a nova posição.
- **Cerimônia de premiação:** o troféu gira com mais quadros (hoje são 16; 48 a 64 deixam o giro liso) e se acende, com o confete na cor do clube.
- O cartão do placar recente abre à esquerda da marca, para não cobrir o rótulo "Abates/mortes".

---

## 4. Funcionalidades novas (precisam de lógica minha e de tela do GPT)

Todas seguem o pilar do GDD: cada mecânica nova precisa gerar uma decisão de gestão.

### 4.1 Coletiva depois do jogo

Uma pergunta do repórter com 3 respostas. Cada resposta mexe em ego, satisfação, lealdade ou reputação.
- **Exemplo:** "Perderam por causa do suporte?"
  - **defender** acalma o suporte, mas o capitão se irrita se ele mesmo tiver cobrado;
  - **culpar** baixa a satisfação de quem levou a culpa e sobe o ego do resto;
  - **desviar** é neutro, mas não ajuda ninguém.

Usa o modelo de convivência que já existe.

### 4.2 Relatório do olheiro sobre o rival (antes do jogo)

O que **você** sabe deles: campeões que mais jogam, tendências de banimento, jogador em boa fase. A precisão depende do olheiro, como no draft. É o outro lado do que o dono já decidiu: não existe tela do que **eles** sabem de você.

### 4.3 Notas, destaque e estatísticas da temporada

- **Por partida:** nota de 0 a 10 por jogador e o destaque.
- **Por temporada:** abates, mortes, assistências, farm e campeões por jogador.
- **No fim do ano:** seleção da liga, revelação e melhor por rota.

Isso alimenta o pós-jogo, a ficha e o mercado ("artilheiro da Regional" pede salário maior).

### 4.4 Caixa de entrada

Avisos, notícias, propostas, pedidos do elenco e resumo da semana num lugar só. Cada item tem ação direta: responder proposta, conversar, abrir a agenda. Os sinais já existem. A lógica só precisa guardar no save o que foi lido e o que foi respondido.

### 4.5 Memória do clube

Uma galeria com:
- temporadas, títulos e recordes;
- ex-jogadores, inclusive os aposentados.

A lógica já guarda parte desse histórico.

### 4.6 Torcida

A reputação (GDD 8.9, ainda em aberto) vira um termômetro de fãs que sobe com vitórias, títulos e coletivas boas. Depois, na Fase 2, ela alimenta patrocínio e loja.

---

## 5. Blender: onde ele rende mais

O GPT já usa o Blender: cadeados da abertura, estilhaços da derrota, troféus e cristal das rodadas. O jogo é 2D (GDD 1 e 2) e o renderizador é o Compatibility, por causa da versão de navegador. Por isso a sugestão é **Blender como estúdio de arte pré-renderizada**, não 3D dentro do jogo.

| Uso | Como | Por que vale |
|---|---|---|
| **Sede em camadas** | A sede é modelada uma vez, com câmera isométrica ortográfica fixa. Cada parte é renderizada separada: piso e paredes, móveis, primeiro plano. Saem também os passes de normal e de emissão. | Os personagens passam **entre** os móveis, com a oclusão certa. A luz do turno e o brilho das telas ficam dinâmicos no Godot, com luz 2D. Um móvel novo (Fase 2: gaming house) não obriga a refazer a imagem inteira. |
| **Personagens da sede** | Um boneco base estilizado com 20 aparências (rosto, cabelo, pele, roupa com a cor do clube). Uma animação curta por atividade, de 12 a 24 quadros: digitar, discutir na mesa, relaxar, andar. Renderizadas em 2 direções. | Liga a agenda à tela (3.1). As 20 aparências já existem na lógica. |
| **Troféus, cristal e prêmios** | Giro pré-renderizado de 48 quadros (decidido em 07/12, seção 10). | Cerimônia lisa e brilho que acompanha o giro. |
| **Ícones de habilidades e de itens** | Os 200 ícones de habilidade e os de itens renderizados com a mesma luz, a mesma lente e a mesma moldura. | Coerência que a geração de imagem não garante em 200 peças. |
| **Molduras e ornamentos** | Cantoneiras e filetes metálicos com cristal, usados como `NinePatchRect`. | Dá o acabamento "premium" sem pesar. |
| **Transições** | Sequências curtas de 1 a 1,5 s: porta da sala de jogos abrindo antes do draft, câmera descendo na arena antes da partida oficial. | A troca de tela vira passagem de lugar. |

**Regras sugeridas para o processo:**
- Arquivos `.blend` versionados em `assets/fontes/blender/`. Câmera, luz e escala padrão ficam num arquivo-base, para que tudo combine.
- Um script de render por peça, como os `animar_*.py` que o GPT já usa. Assim, refazer uma peça é rodar de novo, não refazer à mão.
- Renderizar em 2× e reduzir. Saída em WebP, juntando os quadros em atlas.
- **Orçamento de tamanho** para a versão de navegador, definido antes de começar (hoje `assets/` tem 13 MB). Sequências longas pesam rápido. Cada peça nova entra com o tamanho anotado.
- Arte modelada no Blender é registrada nos créditos como tal. Ela também **diminui a arte de IA a declarar** no itch.io, que o GDD (seção 3) prefere evitar.

---

## 6. Movimento: regras para ficar fluido

1. **Durações fixas:**
   - resposta de botão: 120 a 180 ms;
   - painel e janela: 220 a 320 ms;
   - troca de tela: 400 a 600 ms.

   Nada passa de 0,6 s sem poder ser pulado com um clique.
2. **Curvas:** quem entra desacelera (ease-out); quem sai acelera (ease-in). Uma só curva para o jogo todo, definida no sistema de estilo.
3. **Continuidade:** quando um elemento abre outro, o novo **nasce do lugar** do antigo. Exemplos: o cartão do jogador cresce até virar a ficha; o retrato sobe da grade do draft para a faixa do atleta.
4. **Listas em cascata:** os itens entram com 30 a 40 ms de diferença. É suficiente para dar vida sem atrasar a leitura.
5. **Números contam:** dinheiro, pontos e prêmios sobem até o valor. O gasto desce em vermelho.
6. **Som acompanha movimento:** passar o mouse, clicar, confirmar, erro, dinheiro entrando, troféu. Cada um com um som curto e discreto. Hoje não há nenhum.
7. **Opções do jogador:** "reduzir animações" (troca movimentos por esmaecimentos) e velocidade das transições.
8. **Navegador:**
   - animação de interface com `Tween` e `AnimationPlayer`;
   - shaders simples de `CanvasItem`;
   - partículas com `CPUParticles2D`, que é o caminho mais seguro na web.

   Cada efeito novo é testado no navegador antes de ser aprovado.

---

## 7. Decisões do dono (04/12)

1. **Liga:** o azul fica, mas a mudança não é só de cor. A Liga precisa ter peso de competição de verdade, e a Nacional precisa parecer claramente maior que a Regional. Proposta na seção 9.
2. **Troféus:** a prévia em 3D em tempo real foi recusada em 07/12. O giro é pré-renderizado (seção 10).
3. **Personagens na sede: aprovados.** Estilo realista isométrico, combinando com a arte atual, renderizados no Blender. Precisam ter proporções diferentes, para cada pessoa parecer outra, e precisam ser muitos, para o jogador sentir o peso do elenco. Detalhes na seção 11.
4. **Seção 4 inteira aprovada:** coletiva, relatório do olheiro, notas e estatísticas, caixa de entrada, memória do clube e torcida.
5. **Campeões:** o lote 2 segue o processo de antes, para combinar com os 30 que existem. O ideal, para o dono, seria fazer os campeões no Blender e declarar menos arte de IA. Análise na seção 11.3.
6. **Tamanho no navegador:** orçamento da seção 12 aprovado em 07/12.
7. **Todo o resto do plano está aprovado.**

## 8. Ordem sugerida

| Fase | Conteúdo | Quem |
|---|---|---|
| 1 | Prioridade 1 da seção 1: agenda, convivência, propostas, empréstimo, técnico, dia de jogo | GPT (a lógica está pronta) |
| 2 | Sistema de estilo único, regras de movimento e som básico de interface | GPT |
| 3 | Arte do lote 2, catálogo de campeões e itens, patch, notícias | GPT |
| 4 | Sede viva: sede em camadas, personagens, luz por turno, vitrine e rodapé de avanço | GPT, com o Blender |
| 5 | Draft de transmissão; pós-jogo; cerimônias | GPT |
| 6 | Funcionalidades novas aprovadas (seção 4) | Claude (lógica e contrato), depois o GPT |
| 7 | Versão de navegador: medir tamanho e desempenho e ajustar | Os dois |

---

## 9. Liga premium em azul

**Maquete:** `maquetes/liga_nacional.webp` e `maquetes/liga_degraus.webp` (cópia do canvas "Liga premium em azul: proposta", https://claude.ai/artifact/FQWg3tvmXHdzRJWFoyytou), com dois quadros:
- a Liga Nacional na tela de classificação;
- os três degraus lado a lado.

A arte da arena na maquete é a atual, só tingida de azul. A final seria repintada.

### 9.1 O que dá peso

- **Topo de transmissão:**
  - arena ao fundo e nome da liga em letra condensada grande;
  - linha "Ao vivo · Ano · Etapa · Rodada X de 14";
  - próximo jogo;
  - prêmio da etapa;
  - troféu girando à direita, em quadros pré-renderizados.
- **Classificação com leitura de tabela de campeonato:**
  - faixa lateral azul na zona de playoffs e laranja na zona de rebaixamento;
  - seta de quem subiu ou desceu na rodada;
  - forma recente em quadradinhos V/D;
  - escudos grandes;
  - sua linha acesa.
- **Jogo da rodada:** o confronto mais importante da rodada em destaque, com os dois escudos frente a frente.
- **Líderes da liga:** mais abates, melhor KDA, mais vezes destaque, campeão mais escolhido. Precisa das estatísticas da seção 4.3, que já estão aprovadas.
- **Faixa ao vivo no rodapé:** os resultados da rodada entram enquanto os dias avançam, com manchetes de `listar_noticias`.
- **Menu lateral com a marca da liga:**
  - "Sua posição" sempre visível;
  - abas novas "Líderes" e "Notícias".

### 9.2 Hierarquia entre os degraus

A estrutura da tela é a mesma nos três degraus. O que muda é o palco.

| | Regional | Nacional | Mundial (futuro) |
|---|---|---|---|
| Material | aço e ouro velho | azul-cristal e platina | prisma (azul, lilás e branco) |
| Topo | baixo (≈ 200 px) | grande (≈ 320 px) | arena própria |
| Faixa ao vivo, jogo da rodada, líderes | não | sim | sim, com as regiões |
| Troféu | taça dourada | troféu de cristal girando (pré-renderizado) | a definir |
| Entrada na tela | corte simples | vinheta de 1 s com luz varrendo a marca | abertura de transmissão |
| Som | vinheta curta | vinheta própria | tema próprio |

**Momentos de passagem:**
- Subir para a Nacional abre uma tela única de "Bem-vindo à Liga Nacional": a marca acende e o escudo do clube entra na tabela nova.
- Cair para a Regional também tem uma tela própria, sóbria.

### 9.3 Movimento da Liga

Segue as regras da seção 6:
- linhas da tabela em cascata ao abrir;
- linha que muda de posição desliza até o lugar novo;
- números de pontos contam;
- a faixa ao vivo corre devagar e para quando o mouse passa por cima.

## 10. Troféus: giro pré-renderizado (decidido em 07/12)

- **A prévia em 3D em tempo real foi recusada** pelo dono ("não ficou bom"). O protótipo foi apagado.
- **Os troféus giram em quadros pré-renderizados no Blender**, a partir dos modelos que o GPT já tem.
  - Hoje o atlas de 16 quadros (`trofeu_*.webp`) mostra o troféu **se montando**, não girando. O giro completo é peça nova.
  - Sugestão: 48 quadros numa volta inteira, cada quadro com 320 a 340 px de largura, divididos em até 2 atlas de no máximo 2048 × 2048 (seção 12.4).
- **Onde aparece:** no topo da Liga, girando devagar; na premiação, a montagem atual seguida do giro.

## 11. Personagens

### 11.1 Muitas pessoas diferentes sem explodir o tamanho

A forma barata de ter centenas de pessoas é **montar cada personagem por partes** renderizadas no Blender, com a mesma câmera isométrica da sede:

- **Biótipo:** altura (baixa, média, alta) × porte (magro, médio, forte).
  - São 6 a 9 corpos.
  - Cada um tem as próprias animações, porque proporção diferente muda o movimento.
- **Cabeça e cabelo:** cerca de 10 cortes de cabelo, de 3 a 4 tipos de barba e óculos opcionais. São peças sobrepostas ao corpo, encaixadas num ponto de referência do pescoço em cada quadro.
- **Pele, cor do cabelo e roupa:** sem arte nova. O Blender renderiza uma **máscara** de cada região e o Godot pinta na hora, com um shader simples:
  - de 6 a 8 tons de pele;
  - de 6 a 8 cores de cabelo;
  - roupa com as cores do clube.

**Conta:** 6 corpos × 6 tons × 10 cabelos × 6 cores × 4 barbas × 3 óculos dão cerca de **26 mil combinações**, com a arte de só 6 corpos e uns 15 acessórios.

**Animações por corpo** (de 12 a 16 quadros cada, numa direção, espelhada para a outra):
- sentado digitando;
- discutindo na mesa;
- relaxando;
- andando;
- parado;
- comemorando.

### 11.2 O que muda na lógica (Claude)

Hoje `aparencia` é um número de 0 a 19. Passa a ser um conjunto estável por pessoa, guardado no save:

```
{"biotipo", "pele", "cabelo", "cor_cabelo", "barba", "oculos"}
```

- As quantidades ficam num arquivo de configuração. Assim, o GPT pode aumentar as opções sem mexer em código.
- Saves antigos ganham uma aparência derivada do número atual.
- O contrato será atualizado antes de o GPT precisar.

### 11.3 Campeões, Blender e a marcação de IA no itch.io

**Fato:** no itch.io, a marcação é por categoria. Basta **uma** arte gerada por IA para a página receber a marca de gráficos gerados por IA. Diminuir a quantidade não tira a marca. Só a troca de toda a arte gerada tira:
- abertura;
- sede;
- emblemas;
- Caldeira;
- retratos;
- transmissão;
- vitória e derrota;
- Liga.

**Proposta:**
1. O lote 2 segue como antes, como o dono decidiu.
2. Tudo que é **novo** passa a ser feito no Blender: personagens, sede em camadas, ícones, molduras e troféus.
3. Antes de decidir sobre os 50 campeões, o GPT faz **um campeão de teste no Blender** (retrato e ficha) para comparar com os atuais.
   - **Se ficar à altura:** migração gradual, começando pelo que aparece mais (fichas da partida e draft).
   - **Se não ficar:** os campeões continuam como estão e a página do jogo declara gráficos de IA, que hoje já é obrigatório.

## 12. Tamanho no navegador: números e proposta

### 12.1 Onde estamos hoje

| Parte | Tamanho |
|---|---|
| Pacote do jogo (`.pck`), exportado hoje com o preset Web | **14 MB** (gzip quase não reduz: as imagens WebP já são comprimidas) |
| Motor (WebAssembly) | cerca de 35 MB sem compressão (relato do Godot 4.3); o itch.io compacta o `.wasm` sozinho, o que reduz bastante |
| **Primeiro acesso hoje** | **≈ 25 MB de download**, estimado |

### 12.2 Limites do itch.io para jogos no navegador

Depois de descompactado o zip:
- até 1.000 arquivos;
- até 500 MB no total;
- até 200 MB por arquivo.

O `.pck` é um arquivo só. A contagem de arquivos não preocupa, mas **um pacote não pode passar de 200 MB**.

### 12.3 Proposta de orçamento

| Pacote | Quando carrega | Limite proposto |
|---|---|---|
| Motor + pacote base (menus, sede sem personagens, Liga, draft, retratos) | antes do menu | **≤ 60 MB** de download |
| Sede viva (personagens) | em segundo plano, depois do menu | ≤ 40 MB |
| Partida (Caldeira, animações, efeitos) | em segundo plano | ≤ 40 MB |
| Cerimônias, giros dos troféus, sequências curtas | quando a carreira chega lá | ≤ 30 MB |
| **Total da versão de navegador** | | **≤ 170 MB** |

**Como:** o Godot carrega pacotes extras durante o jogo (`ProjectSettings.load_resource_pack`). O jogador entra no menu com cerca de 60 MB, e o resto chega enquanto ele monta o time.

### 12.4 Cuidados que pesam mais que o download

- **Memória de vídeo:** uma imagem de 4096 × 4096 ocupa 64 MB na placa de vídeo depois de aberta, mesmo que o arquivo tenha 3 MB.
  - Atlas de animação no máximo em 2048 × 2048.
  - Só ficam abertos os da tela atual.
- **Resolução:** a arte do navegador sai em 1080p. Uma versão para baixar (Windows e Linux), que no itch.io não tem esses limites, pode levar arte em resolução maior.
- **Medição contínua:** a cada etapa, exportar e anotar o tamanho de cada pacote. Uma peça nova entra no plano já com o tamanho.

**Aprovado pelo dono em 07/12:** até 60 MB para entrar no menu e até 170 MB no total da versão de navegador.
