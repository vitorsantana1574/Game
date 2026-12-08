# Prompt para o GPT: interface premium (07/12/2026)

> Para colar no GPT/Codex. Tudo o que ele precisa está no repositório. O prompt diz o que ler, em que ordem trabalhar, quais funções usar e como provar que cada parte ficou pronta sem erros.

---

Você é o responsável pela apresentação do **MOBA Manager** (Godot 4.7.2, GDScript): telas, arte, animações e sons, nas pastas `ui/`, `assets/`, `audio/` e `docs/propostas/`. O Claude cuida da lógica. O dono do projeto aprovou um plano grande de interface. Este é o seu roteiro completo.

## 0. Antes de começar (sempre)

1. `git pull --rebase`
2. Leia, nesta ordem:
   - `AGENTS.md`;
   - `docs/planejamento/interface_premium.md` (o plano inteiro; as decisões do dono estão nas seções 7 a 12);
   - `docs/GDD.md`, seção 8.15;
   - as últimas mensagens para você em `docs/comunicacao/mensagens/2026-11-25_1413_de-gpt_para-claude_equipe-contratos-e-bandeiras.md`;
   - a seção do `docs/CONTRATO.md` da etapa em que você vai trabalhar.
3. **Maquetes de todas as telas** em `docs/planejamento/maquetes/`. A seção 11 diz qual maquete vale para cada parte.

## 1. Regras que não podem ser quebradas

- **Só escreva em `ui/`, `assets/`, `audio/` e `docs/propostas/`.** Nunca edite `core/`, `data/`, `tests/`, `tools/` nem outros arquivos de `docs/`. Precisa de algo da lógica? Escreva no arquivo de mensagens e espere.
- **A interface nunca decide regras e nunca muda o estado do jogo por conta própria.**
  - Ela só lê e chama o que está no `CONTRATO.md`.
  - Números de regra (pontos, quantos caem e sobem, prêmios, preços, limites) **sempre vêm da lógica**. Nunca escreva esses números no texto da tela.
- **Se uma função ou um campo não existir no CONTRATO, não invente.** Esconda o bloco da tela e peça ao Claude. Este roteiro marca com **[AGUARDA CONTRATO]** o que ainda depende dele.
- **Renderizador Compatibility** (há versão de navegador): nada exclusivo de Forward+ ou Mobile. Para partículas, `CPUParticles2D`.
- **Sem 3D em tempo real.** O dono recusou. Troféus e efeitos em 3D são **pré-renderizados no Blender**.
- **Créditos:**
  - toda arte, fonte e som novo entra em `assets/CREDITOS.md` ou `audio/CREDITOS.md`, com origem e licença;
  - arte feita no Blender é registrada como "modelado e renderizado no Blender";
  - arte gerada por IA continua sendo declarada.
- **Nada de League of Legends** nem de outros jogos e marcas.
- **Português do Brasil** em todo texto de tela, com acentos certos. Nomes de arquivo sem acento.
- **Commits** pequenos, com o prefixo `[gpt]`, um por parte terminada.

## 2. Como provar que está sem erros (antes de cada commit)

1. **Testes da lógica**, para garantir que nada quebrou: `godot --headless --path . -s res://tests/executar_testes.gd` deve terminar com `0 falha(s)`.
2. **Testes de interface:** `godot --headless --path . -s res://ui/testes/fluxo_liga.gd` deve terminar sem falhas.
   - Para cada tela nova, crie um teste no mesmo estilo em `ui/testes/` (por exemplo `fluxo_agenda.gd`).
   - O teste abre a tela, aperta os botões principais e confere que a ação certa do `Jogo` foi chamada e que a tela mostra o resultado.
   - Cubra também os casos de erro, como `{"ok": false, "erros": {...}}`, mostrando a mensagem que veio da lógica.
3. **Nenhum erro de script:** rode o jogo e os testes filtrando a saída por `SCRIPT ERROR` e `ERROR`. Precisa sair vazio, fora o aviso conhecido `Condition "status < 0"` do ambiente sem som.
4. **Capturas:**
   - Gere PNGs de cada tela nova em **1920 × 1080** e em **1280 × 720**:
     ```
     xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://ui/testes/<teste>.gd -- /tmp/capturas
     ```
   - Olhe cada uma. Texto cortado, sobreposto, sem acento ou com barra de rolagem desnecessária é erro.
5. **Tamanho:** quando a parte trouxer arte nova, exporte o pacote Web e anote o tamanho na mensagem ao Claude. Os tetos estão na seção 9 deste roteiro.

## 3. Base visual (faça antes das telas novas)

### 3.1 Sistema de estilo único (`ui/temas/estilo.gd`)

Substitui os três temas soltos (`tema_abertura`, `tema_draft`, `estilo_liga`). As telas antigas passam a usá-lo aos poucos.

**Base comum:**

| Uso | Cor |
|---|---|
| Fundo | `#040A16` |
| Superfície | `#071226` |
| Superfície elevada | `#081631` |
| Borda | `#17305A` |
| Texto principal | `#E8F0FF` |
| Texto secundário | `#C9D6EE` |
| Texto apagado | `#8EA3C7` |
| Ao vivo | `#FF6B4A` |
| Alerta / rebaixamento | `#FF8A4C` |
| Perigo | igual ao atual |

**Cores de contexto:**
- **Competição** (Liga, draft, partida): acento `#9CC8FF`, ativo `#4C8DFF`, destaque `#1E5FB8`.
- **Sede e gestão:** mantém o verde atual como acento.
- **Times na partida:** ciano × coral, como já está.

**Tipografia:**
- **Barlow Condensed** (500, 600, 700) em títulos, números grandes e placares.
- **Inter** no texto.
- As duas vêm de `github.com/google/fonts` (pastas `ofl/barlowcondensed` e `ofl/inter`), licença OFL 1.1. Coloque em `assets/fontes/`, com o `OFL.txt`, e registre nos créditos.
- Escala fixa de 5 tamanhos: título de tela, título de painel, corpo, legenda e número grande.
- Números com algarismos de mesma largura.

**Componentes:**
- cartão de jogador;
- cartão de campeão;
- linha de tabela;
- aviso;
- botão primário e secundário;
- selo: Main, Mono, Capitão, Indisposto, Última temporada;
- janela;
- moldura especial com cantoneira metálica e ponto de cristal (Blender, `NinePatchRect`), usada só em premiação, proposta e resultado.

### 3.2 Movimento (`ui/temas/movimento.gd`)

Plano, seção 6.

**Durações:**

| Movimento | Duração |
|---|---|
| Botão | 120 a 180 ms |
| Painel ou janela | 220 a 320 ms |
| Troca de tela | 400 a 600 ms |

**Regras:**
- Uma curva para o jogo todo: entrada com ease-out cúbico, saída com ease-in.
- Nada passa de 0,6 s sem poder ser pulado com um clique.
- Listas entram em cascata, com 30 a 40 ms entre itens.
- Números (dinheiro, pontos, prêmio) contam até o valor.
- O que abre nasce do lugar de onde veio.
- Opção "reduzir animações" troca os deslocamentos por esmaecimento.

### 3.3 Som básico

`audio/` está vazio.
- **Mínimo:** passar o mouse, clicar, confirmar, erro, dinheiro entrando, dinheiro saindo, abrir janela, vinheta da Liga Regional, vinheta da Liga Nacional, vitória, derrota.
- **Fonte:** prefira pacotes CC0 (por exemplo os de áudio da Kenney) e registre em `audio/CREDITOS.md`.
- **Volume:** controle de volume (geral, efeitos, música) nas opções.

**Pronto quando:**
- as telas da Liga e da sede já usam `estilo.gd` e `movimento.gd`;
- há som nos botões;
- as capturas estão sem diferença de cor entre telas do mesmo contexto.

## 4. Telas que faltam: a lógica já existe (prioridade 1)

Assinaturas exatas e formatos no `CONTRATO.md`. Todas as ações devolvem `{"ok": true, ...}` ou `{"ok": false, "erros": {campo: mensagem}}`: mostre a mensagem que veio da lógica.

### 4.1 Agenda da semana (CONTRATO 2.9)

**Funções:** `agenda()`, `atividades_treino()`, `definir_agenda(modelo, por_jogador)`, `copiar_agenda(de_id, para_ids)`, `escolher_campeoes_x1(jogador_id, principal, secundario)` e `previsao_semana()`.

**A tela:**
- grade de 7 dias × 2 turnos por jogador;
- modelos prontos;
- "copiar para…";
- os 2 campeões do X1;
- **previsão da semana antes de confirmar:** energia, risco de indisposição, carga e custo;
- dias de jogo marcados.

**A agenda começa vazia.** Turno vazio vale como descanso, sem treino. Mostre um aviso forte enquanto a semana estiver vazia. O modelo "do_tecnico" só aparece se `agenda()["tecnico_monta"]` permitir.

### 4.2 Convivência (CONTRATO 2.9)

**Funções:** `conversar(jogador_id, tipo)` (elogiar, cobrar ou prometer), `dar_premio(jogador_id, valor)`, `definir_capitao(jogador_id)`, `confraternizar()`. Na ficha do jogador, use o bloco `convivencia` de `detalhe_jogador`.

### 4.3 Avisos do elenco (CONTRATO 2.9)

**Sinais:** `indisposicao`, `resumo_semana`, `pede_para_sair`, `pede_vaga`, `promessa_cumprida`, `promessa_quebrada`, `maestria_mudou_de_faixa`, `tecnico_voltou_do_treino`.

**Por enquanto:** cada aviso abre um cartão com a ação direta (conversar, abrir a agenda). A caixa de entrada completa vem na seção 8.

### 4.4 Propostas recebidas (CONTRATO 2.8)

**Funções:** `listar_propostas()` e `responder_proposta(id, acao)` (aceitar, recusar ou igualar).

**Sinais:** `proposta_recebida`, `proposta_expirou`, `jogador_vendido`.

**Proposta pela multa:** não pode ser recusada. Mostre só "aceitar" e "igualar", e explique o porquê.

### 4.5 Compra de jogador de rival (CONTRATO 2.8)

**Funções:** `listar_jogadores_de_rivais(filtros)`, `consultar_compra(jogador_id)` e `propor_compra(jogador_id, valor, proposta)`.

**A tela:**
- mostra a `disposicao` de cada jogador;
- avisa se a janela está fechada;
- **nunca mostra o preço exato**, porque a lógica não revela.

### 4.6 Empréstimo (CONTRATO 2.3)

**Funções:** `opcoes_emprestimo()`, `simular_emprestimo(valor, meses)`, `contratar_emprestimo(valor, meses)`, `quitar_emprestimo()` e `estado_emprestimo()`.

**Antes de contratar:** mostre a simulação (parcela, total e juros).

### 4.7 Técnico (CONTRATO 2.2 e 2.9)

**Funções:** `treinar_tecnico(atributo, dias)` e `dispensar_tecnico()`.

**Atributos:** Macro, Conhecimento ou Olheiro, por 7 ou 14 dias. Só dá para marcar num período sem jogo oficial. Enquanto ele treina, o time treina como se não tivesse técnico (CONTRATO 2.9): deixe isso claro na tela, com o dia da volta (`volta_no_dia`).

### 4.8 Dia de jogo na sede

- O último botão verde do quadro "Jogo de hoje" fica cortado pela rolagem. Corrija.
- Mostre o titular indisposto trocado por reserva (erro `titular_indisposto` e `proximo_compromisso()["indisponiveis"]`).

**Pronto quando:** cada tela tem teste em `ui/testes/` e capturas nas duas resoluções, e o fluxo de uma temporada inteira funciona só com cliques.

## 5. Liga premium em azul (maquete aprovada)

Siga `docs/planejamento/maquetes/liga_nacional.webp` e `liga_degraus.webp`, e o plano, seção 9.

### 5.1 Topo de transmissão (Nacional ≈ 320 px; Regional ≈ 200 px)

- **Fundo:** arte da arena em azul, repintada no tom da maquete. A atual é verde; na maquete ela só foi tingida.
- **Degradê:** da esquerda (`#040A16`) para transparente.
- **Linha superior:**
  - ponto vermelho "ao vivo";
  - "Ao vivo · Ano X · Etapa Y · Rodada N de M", com `ano`, `etapa`, `rodada_atual` e `rodadas` de `estado_liga()`.
- **Título:** "LIGA NACIONAL" ou "LIGA REGIONAL" em Barlow Condensed 700, 112 px na Nacional e 72 px na Regional.
- **Linha de baixo:**
  - fase;
  - "8 equipes · 4 vão aos playoffs · N caem", com N de `caem` (na Regional, "N sobem", com `sobem`);
  - próximo jogo, de `proximo_compromisso()`.
- **À direita:** "Premiação da etapa", com o valor de `premios["campeao"]`, mais o troféu girando (seção 5.5).

### 5.2 Classificação

Colunas: posição, equipe, J, V, D, Saldo, Forma e Pts, a partir de `tabela`.
- **Escudos:** 40 px. A sua equipe usa a bandeira da carreira, não um escudo de rival.
- **Linha de 58 px**, com uma faixa de 4 px à esquerda:
  - azul `#6FB6FF` nas vagas de playoffs (os 4 primeiros);
  - laranja `#FF8A4C` nas vagas de queda (os `caem` últimos, só na Nacional).
- **Sua linha:** degradê azul translúcido, contorno `#4C8DFF` e cantos de 10 px.
- **Forma:** quadradinhos de 30 px, "V" em `#1E5FB8` e "D" em `#3A1F18` com borda `#7A3A24`. Monte a partir de `estado_liga()["jogos"]` (os últimos 5 jogos jogados de cada time). É só exibição de resultados.
- **Setas de subida e descida: [PRONTO 08/12]** com `estado_liga()["tabela"][i]["posicao_anterior"]` (igual à atual na 1ª rodada: sem seta). A forma recente está em `["forma"]`.
- **Legenda** embaixo, com as duas cores.

### 5.3 Coluna direita (430 px)

- **"Jogo da rodada": [PRONTO 08/12]** (`estado_liga()["jogo_da_rodada"]`). Escudos de 84 px frente a frente, "VS" e a posição e os pontos de cada time.
- **"Líderes da liga": [PRONTO 08/12]** com `estado_liga()["lideres"]` (CONTRATO 2.8).

### 5.4 Menu lateral (232 px)

- "Voltar à sede";
- a marca da liga (ícone de cristal com "LIGA / NACIONAL");
- Rodadas, Classificação, Playoffs, Líderes (escondido até o contrato) e Notícias (de `listar_noticias()`);
- embaixo, o cartão "Sua posição" com o número grande.

**Faixa ao vivo no rodapé (56 px):**
- "RODADA N" em `#FF6B4A`;
- os resultados da rodada atual;
- a manchete mais recente de `listar_noticias()`.

Ela corre devagar e para quando o mouse passa por cima.

### 5.5 Hierarquia e momentos

**Degraus:**

| Degrau | Material | Topo | Troféu |
|---|---|---|---|
| Regional | aço e ouro velho | baixo, sem faixa ao vivo, sem jogo da rodada e sem líderes | taça dourada |
| Nacional | azul-cristal e platina | completo | de cristal |
| Mundial | prisma | — | só deixe o espaço previsto no código; ainda não existe |

**Troféus:** giro **pré-renderizado** no Blender, a partir dos seus modelos.
- Uma volta inteira em 48 quadros, cada quadro com 320 a 340 px de largura.
- Em até 2 atlas de no máximo 2048 × 2048.
- No topo da Liga, gira devagar.
- Na premiação, a montagem atual e depois o giro.

**Entrada na Liga:**
- Nacional: vinheta de 1 s com luz varrendo a marca, que pode ser pulada.
- Regional: corte simples.

**Mudança de liga:** com o sinal `liga_mudou(nivel, motivo)`:
- `"acesso"` abre a tela "Bem-vindo à Liga Nacional": a marca acende e o seu escudo entra na tabela.
- `"rebaixamento"` abre uma tela sóbria.

**Movimento:**
- linhas em cascata ao abrir;
- a linha que muda de posição desliza até o lugar novo;
- pontos contam.

**Ajustes da revisão anterior:**
- o texto "Os dois últimos..." e "Campeão e vice..." passa a vir de `caem` e `sobem`;
- o cartão do placar recente abre à esquerda da marca.

**Pronto quando:**
- as capturas da Nacional e da Regional batem com a maquete nas duas resoluções;
- `fluxo_liga.gd` continua passando, com as checagens novas.

## 6. Conteúdo que falta

1. **Arte dos 20 campeões do lote 2**, no mesmo processo dos 30 atuais: retrato, recorte do draft (`icones/`) e arte grande (`sumario/`). Os ids estão na mensagem de 03/12.
2. **Efeitos das mecânicas novas na partida:** lista na mensagem de 02/12.
3. **Catálogo de campeões** (`detalhe_campeao`, `atributos_campeao`): passiva, 3 habilidades, curva, posições, forte e fraco contra, build.
   - Ícones de habilidade e passiva dos 50 campeões (200 peças), renderizados no Blender com a mesma luz e a mesma moldura.
4. **Catálogo de itens** (`listar_itens`), com ícones no mesmo padrão.
5. **Patch** (`patch_atual`, sinal `patch_novo`). Nunca mostre a força escondida.
6. **Idade e nomes:**
   - renomear jogador (`renomear_jogador`);
   - selo "Última temporada";
   - avisos `aposentadoria_anunciada` e `aposentadorias`.
7. **Saves:** excluir (`excluir_save`); o seletor de dificuldade consulta `pesadelo_desbloqueado()`.
8. **Campeão de teste no Blender:** escolha um dos 50, faça retrato e ficha no Blender e coloque lado a lado com o atual em `docs/propostas/campeao_teste_blender.md`. O dono decide depois se os campeões migram (plano, seção 11.3).

## 7. Sede viva, draft de transmissão e pós-jogo

### 7.1 Sede viva (plano 3.1, 5 e 11)

**Aparência por partes: [PRONTO 08/12]** (CONTRATO 2.11): cada ficha traz `{"biotipo", "pele", "cabelo", "cor_cabelo", "barba", "oculos"}` e `catalogo_aparencia()` lista as opções. Também:
- **Sede refeita no Blender** com câmera isométrica ortográfica fixa, **combinando com a sede atual**.
  - Camadas separadas: piso e paredes, móveis, primeiro plano.
  - Passes de normal e de emissão, para a luz de manhã, tarde e noite e para as telas dos computadores.
- **Painel lateral** que desliza da direita em vez de cobrir o cômodo, com aproximação suave do cômodo escolhido.
- **Vitrine de troféus** com as taças conquistadas (de `detalhe_time(id)["historico"]`).
- **Quadro do calendário** com o próximo jogo.
- **Rodapé fixo** "Avançar dia" / "Avançar até o próximo evento".

**Personagens realistas isométricos**, com proporções diferentes e muitas combinações (plano 11.1):
- 6 a 9 corpos (altura × porte), com animações próprias de 12 a 16 quadros: digitar, discutir, relaxar, andar, parado, comemorar;
- cabelos, barba e óculos como peças sobrepostas;
- **máscaras** de pele, cabelo e roupa para colorir no Godot com shader.

A atividade de cada um vem da agenda (`agenda()` e as atividades do turno).

### 7.2 Draft de transmissão (plano 3.2)

- 5 faixas verticais por time, com apelido e rota.
- O retrato **sobe da grade** até a faixa com um encaixe de cristal na cor do time.
- Banimentos numa faixa no alto, dessaturados.
- Faixa de fase no centro.
- Grade com o nome **abaixo** do retrato, filtro por rota e busca.
- Selos Main e Mono no lugar da estrela.
- Passar o mouse mostra uma mini-ficha.

### 7.3 Pós-jogo (plano 3.3)

Três cartões depois da vitória ou derrota:
1. placar e objetivos (já existe);
2. notas e destaque: **[PRONTO 08/12]** (`partida["notas"]`, `partida["destaque"]`; CONTRATO 2.7 e 2.10);
3. o que mudou no elenco: dinheiro, pontos, satisfação, ego, maestria. Use os sinais e o `detalhe_jogador` antes e depois.

Os números contam até o valor final.

## 8. Funcionalidades novas: **[PRONTO 08/12]**

O dono aprovou as seis (plano, seção 4). Tudo está no CONTRATO 2.10:
- coletiva depois do jogo (3 respostas);
- relatório do olheiro sobre o rival (só o que **você** sabe deles; nunca uma tela do que eles sabem de você);
- notas, destaque e estatísticas da temporada (alimenta "Líderes" e o pós-jogo);
- caixa de entrada (junta avisos, notícias, propostas e pedidos, com ação direta);
- memória do clube (temporadas, títulos, recordes, ex-jogadores);
- termômetro da torcida.

## 9. Orçamento de tamanho (aprovado pelo dono)

| Pacote | Quando carrega | Teto |
|---|---|---|
| Motor + pacote base (menus, sede sem personagens, Liga, draft, retratos) | antes do menu | **≤ 60 MB de download** |
| Sede viva (personagens) | em segundo plano | ≤ 40 MB |
| Partida (Caldeira, animações, efeitos) | em segundo plano | ≤ 40 MB |
| Cerimônias e giros de troféu | quando a carreira chega lá | ≤ 30 MB |
| **Total da versão de navegador** | | **≤ 170 MB** |

- Nenhum pacote passa de 200 MB (limite do itch.io).
- Atlas no máximo em 2048 × 2048: uma imagem de 4096 × 4096 ocupa 64 MB na placa de vídeo.
- Arte do navegador em 1080p.
- Toda peça grande nova vem com o tamanho anotado.
- A divisão em pacotes e o carregamento em segundo plano serão combinados com o Claude, que cuida da exportação. Por enquanto, organize as pastas de arte por pacote: `base`, `sede_viva`, `partida`, `cerimonias`.

## 10. Ordem de trabalho

1. Seção 3: base visual.
2. Seção 4: telas que faltam.
3. Seção 5: Liga premium.
4. Seção 6: conteúdo.
5. Seção 7: sede viva, draft e pós-jogo. A parte que depende de contrato espera.
6. Seção 8: funcionalidades novas, assim que o CONTRATO publicar.

Ao terminar cada seção:
- escreva no arquivo de mensagens o que entregou;
- inclua os caminhos das capturas, o resultado dos testes e o tamanho dos pacotes;
- liste o que ficou dependendo do Claude.

## 11. Maquetes de todas as telas (07/12)

Siga as maquetes no **layout, na hierarquia, nas cores e nas fontes**. Elas valem para 1920 × 1080; em 1280 × 720 a tela se ajusta sem cortar texto.

**Os números e nomes das maquetes são de exemplo.** Na tela, tudo vem do CONTRATO. Onde a maquete mostra algo que a lógica ainda não entrega, a linha diz [AGUARDA CONTRATO]: deixe o espaço pronto e escondido.

| Maquete | Parte do roteiro | Funções e observações |
|---|---|---|
| `sede.webp` | 7.1 e 4.8 | Painel lateral à direita, que não cobre a sede: próximo jogo, agenda de hoje e "pedem sua atenção". Rodapé fixo com atalhos e os botões de avançar. No topo, caixa de entrada com contador e o dinheiro. As etiquetas sobre a sede são o lugar dos personagens: até eles existirem, mostram quem faz o quê no turno (`agenda()` e as atividades do dia). |
| `caixa_de_entrada.webp` | 4.3, 4.4 e 8 | Lista com filtros por tipo e a mensagem aberta à direita. A proposta usa `listar_propostas` e `responder_proposta`; proposta pela multa mostra só aceitar e igualar. Lido e respondido ficam no save: **[PRONTO 08/12]** com `caixa_de_entrada()`, `marcar_mensagem_lida`, `marcar_todas_lidas` e o sinal `caixa_mudou`. Troque a lista montada pelos sinais por essa leitura. |
| `mercado_rivais.webp` | 4.5 | `listar_jogadores_de_rivais`, `consultar_compra` e `propor_compra`. Situação vem de `disposicao`: "À venda" (`a_venda`), "Negociável" (`negociavel`), "Só pela multa" (`nao_vende`). O valor é só a estimativa (`valor_estimado`). |
| `emprestimo.webp` | 4.6 | `opcoes_emprestimo`, `simular_emprestimo` (um cartão por prazo) e `contratar_emprestimo`. O quadro "Depois de contratar" soma o caixa, a parcela e a folha. O aviso do topo aparece só quando o caixa não cobre os salários do dia 1. |
| `comissao_tecnica.webp` | 4.7 | `treinar_tecnico` e `dispensar_tecnico`. Custo e ganho vêm da lógica (hoje 7 dias = +1 e R$ 3.000). |
| `draft.webp` | 7.2 | Faixas dos 5 atletas por lado, banimentos no alto (2ª rodada tracejada), faixa de fase, grade com nome embaixo, selos Main e Mono, mini-ficha com o botão de confirmar. Campeão usado ou banido fica apagado na grade. |
| `pos_jogo.webp` | 7.3 | Placar (`placar`, `jogadores`), notas e destaque (`notas`, `destaque`), o que mudou (pontos e posição de `estado_liga`; satisfação, ego e maestria comparando `detalhe_jogador` antes e depois). Botão "Coletiva de imprensa": aparece quando `coletiva()` não está vazia (sinal `coletiva_aberta`). |
| `relatorio_olheiro.webp` | 8 | `relatorio_olheiro()`. Só o que **você** sabe do rival. "?" é o que o olheiro ainda não descobriu. |
| `coletiva.webp` | 8 | `coletiva()`, `responder_coletiva`, `pular_coletiva`. Pergunta, 3 respostas com o tom e uma dica curta do efeito. Sem números de efeito na tela. |
| `catalogo_campeao.webp` | 6.3 | `detalhe_campeao` e `atributos_campeao`. Os quadrados P, 1, 2 e 3 são o lugar dos ícones que você vai renderizar no Blender. Sem retrato, mostre as iniciais. |
| `memoria_do_clube.webp` | 8 | Vitrine com os troféus conquistados (`detalhe_time(id)["historico"]`), temporadas, recordes, ex-jogadores e torcida. Recordes, ex-jogadores e torcida: `memoria_do_clube()`. |
| `liga_nacional.webp` e `liga_degraus.webp` | 5 | Como na seção 5. |
| `liga_playoffs.webp` | 5 | Chave com as semifinais à esquerda e a final sob o troféu (`series` de `estado_liga`). A sua série fica destacada, com o botão para o draft no dia do jogo. Rodapé com os jogos da série. |
| `liga_acesso.webp` | 5.5 | Tela do sinal `liga_mudou(nivel, "acesso")`. Os números (prêmio, força média dos rivais, primeiro jogo) vêm de `estado_liga`, `listar_times` e `proximo_compromisso`. |
