# Levantamento dos 30 campeões e plano para os 20 novos

Claude, 01/12/2026. Base: `data/campeoes/campeoes.json`, `data/campeoes/curvas_de_forca.json` (laboratório 5x5) e as regras de [GUIA_CAMPEOES.md](../GUIA_CAMPEOES.md).

Decisão do dono (01/12): criar **pelo menos mais 20 campeões**, sem repetir o que já existe e mantendo o balanceamento. Com 40 no catálogo, o fearless completo liga sozinho (GDD 8.4).

Pelo guia, a divisão continua a mesma: **o GPT escreve a proposta** (nome, tema, kit e textos) em `docs/propostas/campeoes.md`, **o dono aprova** e **o Claude converte e testa** no laboratório. Este documento é o mapa das lacunas e a encomenda de cada vaga.

---

## 1. Como o catálogo está

### Distribuição

| Corte | Hoje (30) |
|---|---|
| Posição principal | 6 em cada uma das 5 posições |
| Contando quem joga em duas posições | topo 8, selva 6, meio 9, atirador 7, suporte 6 |
| Classe | 5 de cada classe (tanque, assassino, lutador, mago, suporte, atirador) |
| Curva de força | 10 início, 10 fim, 10 constante, **nenhum com pico no nível 6** |
| Dificuldade | 1: 4 · 2: 14 · 3: 12 |
| Dependência de Macro | 1: 6 · 2: 13 · 3: 11 |
| Recurso | mana 19, energia 4, fúria 3, vida 2, sem recurso 2 |
| Alcance | 16 corpo a corpo, 14 à distância |

### Por posição

| Posição | Classes | Dano | Alcance | O que falta |
|---|---|---|---|---|
| Topo | 4 lutadores, 3 tanques, 1 assassino | 5 físico, 3 mágico | **todos corpo a corpo** | ninguém de longe; nenhum mago; nenhum que vive de empurrar rota sozinho com volta rápida |
| Selva | 2 tanques, 2 assassinos, 2 lutadores | 4 físico, 2 mágico | todos corpo a corpo | **nenhum caçador de dano mágico em área**; ninguém joga selva vindo de outra posição |
| Meio | 5 magos, 3 assassinos, 1 atirador | 5 mágico, 3 físico, 1 misto | 6 de longe, 3 de perto | nenhum lutador; nenhum mago de silêncio ou medo |
| Atirador | 5 atiradores, 2 magos | 4 físico, 2 mágico, 1 misto | todos de longe | nenhum de alcance curto e risco alto; nenhum de controle forte e fácil |
| Suporte | 5 suportes, 1 tanque | **todos de dano mágico** | 4 de longe, 2 de perto | nenhum mago de dano; ninguém puxa ou troca de lugar com aliado; ninguém tira controle dos aliados; **ninguém joga suporte vindo de outra posição** |

### Mecânicas que já existem e que nunca apareceram

**Comuns hoje:** lentidão (26 kits), escudo (15), marca, anticura, cura, atordoamento (6), visão, zona, pouco deslocamento.

**Nunca usadas:**
- enraizar e silêncio;
- medo ou encanto, e supressão (prender um alvo);
- invisibilidade ou camuflagem;
- teleporte;
- invocações (bichos, torretas, armadilhas);
- trocar de lugar e criar terreno de verdade (só 2 kits mexem no terreno);
- dar velocidade de movimento a aliados, e limpar controle ou dar tenacidade;
- transformação (dois modos de luta).

A partida simulada trata as habilidades pelas etiquetas (controle, mobilidade, escudo, cura, dano...). Por isso, mecânica nova é identidade e narração, não regra nova no simulador. Na conversão, eu traduzo cada uma para as faixas do orçamento do guia (seção 3.3), como fiz com as 30.

### Força no laboratório (taxa de vitória na luta 5x5 nos níveis 6, 10 e 16)

| Situação | Campeões | Ação proposta |
|---|---|---|
| Fortes demais no começo | Fulcrim (0,63 no nível 6), Nalcora (0,60), Sutéria (0,59) | baixar uns 3 a 5% no início |
| Forte no meio e no fim | Iscavro (0,58 / 0,56) | baixar uns 3% no meio |
| Fracos | Luminela (0,43 / 0,52 / 0,46), Téssari (0,44 / 0,46 / 0,51), Zarcavil (0,41 no nível 10), Dorsálio (≤ 0,49 sempre) | subir 3 a 5% onde afunda |
| Fora do desenho | Vardilha (curva de início, mas 0,42 no fim) | conferir se a queda está grande demais |

Faço esses ajustes junto com a entrada dos 20 novos, porque o laboratório mede cada um contra o catálogo inteiro.

### Identidade: nomes e temas

- **Tema comum:** cada campeão é um **ofício** de um mundo portuário e industrial: comportas, mina costeira, fornalha, olaria, cartografia, faróis, salinas.
- **Ofícios já usados:** comportas, abrigo, mina, rancho, porta de vidro, topografia, afinação de cordas, relojoaria e solda, fornalha, pedágio, docas, fiação de sal, caixas de música, estacas, poda, arquivo de ventos, fundição, olaria, lentes, sinalização, curativos, carpintaria de pontes, faróis de socorro, chaves e portas, cartografia do subsolo, prospecção, cabos, pintura de mastros, salinas, gravação de selos.
- **Ofícios livres, como sugestão:**
  - **mar e porto:** mergulhador, sineiro, cordoeiro, pescador de rede, estivador de guindaste, apicultor de dique, boticário, encadernador, telegrafista;
  - **cidade e serra:** acendedor de lampiões, vidraceiro de vitrais, coveiro, vinhateiro, lenhador de serra, sapateiro de couro de foca, guarda de eclusa noturna, tecelão de velas.
- **Letras iniciais:**
  - **cheias:** T (Téssari, Trisquilo, Terralume, Treválio), V (Velúria, Vardilha, Vedrassa), C (Calzugo, Cintarro, Clavento) e F (Fulgavéu, Fulcrim, nomes que já se confundem);
  - **livres:** G, H, J, Q, U, X e Y;
  - **pouco usadas:** A, B, D, E, I, K, L, N e S.

  Para a narração e o draft ficarem claros, nomes novos não devem começar com as mesmas duas letras de um existente.

---

## 2. Meta para 50 campeões

| Corte | Meta com os 20 novos |
|---|---|
| Posição principal | 10 em cada posição (4 novos em cada) |
| Duas posições | pelo menos 2 novos que joguem **selva** e 2 que joguem **suporte** vindos de outra posição |
| Classe | tanque +3, assassino +3, lutador +4, mago +4, suporte +2, atirador +4 (de 7 a 9 de cada; ver a nota no fim da seção 3) |
| Curva | 6 início, 6 fim, 5 constante e **3 com pico no nível 6** (o guia já prevê essa curva) |
| Dificuldade | pelo menos 4 fáceis (1); hoje só há 4 no total |
| Recurso | 12 com mana, 8 sem (energia, fúria, vida ou nenhum), para ficar perto de 60% com mana |
| Dano no suporte | pelo menos 2 suportes que causem dano de verdade (um físico ou misto) |
| Mecânicas novas | cada uma das 13 da lista acima em pelo menos um kit |

## 3. As 20 vagas (encomenda para a proposta)

Cada vaga diz o papel e a lacuna que preenche. Nome, tema, visual e o desenho fino do kit ficam com o GPT e o dono. Os números seguem as faixas do guia.

### Topo

| Vaga | Classe | Curva · recurso | Ideia central (a lacuna) |
|---|---|---|---|
| T1 | mago | início · mana | **Primeiro topo de longe** (alcance ~500): desgasta e controla a rota com **armadilhas**; frágil a emboscadas. Também joga meio |
| T2 | tanque | constante · sem recurso | Empurra rota sozinho e **se teleporta** para uma torre ou estrutura aliada: Macro 3 |
| T3 | lutador | pico no nível 6 · fúria | **Dois modos de luta (transformação)**: a especial troca de modo; forte entre o nível 6 e o 11 |
| T4 | lutador | fim · energia | **Lutador de dano mágico** que drena vida; obriga o topo rival a comprar resistência mágica |

### Selva

| Vaga | Classe | Curva · recurso | Ideia central |
|---|---|---|---|
| S1 | mago | fim · mana | **Primeiro caçador de dano mágico em área**, com **invocações** (bichos que lutam junto) |
| S2 | assassino | início · energia | **Camuflagem**: some fora da visão e reaparece numa emboscada; Macro 3; fraco contra sentinelas |
| S3 | tanque | constante · sem recurso | **Cria terreno** (paredes que cortam a fuga) e disputa objetivo; também joga **suporte** |
| S4 | lutador | constante · fúria | **Supressão**: prende um alvo por um instante e os dois ficam parados; forte para iniciar, péssimo se o rival tem time ao lado |

### Meio

| Vaga | Classe | Curva · recurso | Ideia central |
|---|---|---|---|
| M1 | mago | fim · mana | **Silêncio e medo** em área: controle que tira habilidades em vez de travar os pés |
| M2 | lutador | constante · energia | **Primeiro lutador de meio**: duelista corpo a corpo com avanços; dificuldade 3; também joga topo |
| M3 | assassino | pico no nível 6 · mana | **Assassino de dano mágico** com um instante **intocável** na especial |
| M4 | mago | início · mana | Mago utilitário que dá **velocidade de movimento aos aliados** para chegar antes ao objetivo; Macro 3; também joga **suporte** |

### Atirador

| Vaga | Classe | Curva · recurso | Ideia central |
|---|---|---|---|
| A1 | atirador | fim · mana | Carregador de **ataques rápidos e efeitos ao acertar**, com acúmulo de velocidade de ataque com teto |
| A2 | atirador | constante · mana | **Atirador de dano mágico** com tiros que **ricocheteiam** entre alvos próximos |
| A3 | atirador | fim · energia | **Alcance curto (~450)** e risco alto: rolagem com invulnerabilidade curta; carrega o time no fim se sobreviver; dificuldade 3 |
| A4 | atirador | início · sem recurso | **Fácil** (dificuldade 1, Macro 1): **enraíza** quem chega perto; bom para jogador de Micro baixo |

### Suporte

| Vaga | Classe | Curva · recurso | Ideia central |
|---|---|---|---|
| U1 | tanque | início · mana | **Puxa um inimigo e troca de lugar** com um aliado em perigo; Macro 3 |
| U2 | suporte | início · mana | **Suporte de dano**: desgasta de longe, com dano mágico alto e pouca proteção; também joga meio |
| U3 | suporte | fim · mana | **Limpa o controle dos aliados** e dá tenacidade: o anti-controle do jogo |
| U4 | assassino | pico no nível 6 · energia | **Suporte agressivo de dano físico**: caça o suporte rival e pune quem anda sozinho; também joga selva |

Com essa divisão:
- **Curvas:** início T1, S2, M4, A4, U1 e U2 (6); fim T4, S1, M1, A1, A3 e U3 (6); constante T2, S3, S4, M2 e A2 (5); pico no nível 6 T3, M3 e U4 (3).
- **Recursos:** 10 com mana e 10 sem. O catálogo fica com 29 de 50 com mana (58%). Para chegar a 60%, T2 e S3 podem usar mana, se o GPT preferir.
- **Classes:** tanque 3 (T2, S3, U1), assassino 3 (S2, M3, U4), lutador 4 (T3, T4, S4, M2), mago 4 (T1, S1, M1, M4), suporte 2 (U2, U3) e atirador 4 (A1 a A4).
  - Assim ficam 7 suportes e 9 atiradores. Se o dono preferir 8 de cada, A2 vira suporte-atirador (dano mágico com ricochete) ou U4 vira suporte.

## 4. Próximos passos

1. **Dono:** aprova ou muda as vagas acima.
2. ~~GPT: escreve as 20 propostas~~ — **feito pelo Claude a pedido do dono (02/12)**: [proposta do lote 2](../propostas/campeoes_lote2.md), **aprovada em 02/12** e convertida (50 campeões no jogo; resultado no GDD 7.3).
3. **Claude:**
   - converte para `data/campeoes/` e roda o laboratório 5x5 com os 50;
   - ajusta os campeões da tabela de força acima e propõe 2 ou 3 itens novos se o catálogo pedir;
   - gera os domínios de campeão dos jogadores já criados e confere o draft e a adequação por posição;
   - roda as temporadas de novo.
4. **GPT:** retratos e arte dos novos (padrão de nitidez dos retratos já registrado).
