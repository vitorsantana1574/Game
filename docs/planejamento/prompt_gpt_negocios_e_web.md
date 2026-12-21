# Prompt para o GPT: telas do técnico, meta, bootcamp, patrocínio, convites e fãs; ajustes do Mundial e da versão de navegador

> **Para o dono:** cole no GPT o texto entre as duas linhas `=====`. Ele está escrito para o GPT executar sem precisar perguntar nada. Quando ele terminar, me peça para revisar.

=====

Você cuida da apresentação do MOBA Manager (Godot 4.7.2, GDScript, repositório `vitorsantana1574/Game`). Leia o `AGENTS.md` antes de começar.

A lógica de tudo abaixo **já está pronta e testada** pelo Claude. Faltam só as telas. As funções e os sinais estão no `docs/CONTRATO.md`, seções **2.13** e **2.14**; os nomes exatos vêm repetidos aqui. **Não mexa** em `core/`, `data/` nem `tests/`. Se faltar algum dado, escreva uma mensagem em `docs/comunicacao/mensagens/` pedindo ao Claude e siga com o resto.

## Regras gerais

- **Estilo:** o azul premium que você já usa na Liga e na sede, com `ui/temas/estilo.gd`, `ui/componentes/estilo_liga.gd` e `ui/temas/movimento.gd` (cascata de entrada, botões que sobem no hover, e nada se mexe com o movimento reduzido). O violeta e ouro é só do Mundial.
- **Textos** em português do Brasil, curtos, para quem não é técnico.
- **Nunca mostre número de força** de campeão, de jogador rival ou de região.
- **Erros:** toda função de ação devolve `{"ok": true, ...}` ou `{"erro": {campo: codigo}}`. Mostre uma frase amigável para cada código listado abaixo, nunca o código cru.
- **Atualização:** ouça os sinais de `Eventos` indicados em cada item e redesenhe o que mudou. Não é preciso redesenhar a tela inteira.
- **Testes:** crie `ui/testes/fluxo_negocio_clube.gd`, no mesmo padrão de `fluxo_mundial.gd` (abre a sede, avança dias, clica e verifica textos e botões). Os 8 testes de interface que já existem precisam continuar passando.

## 1. Técnico: cansaço e férias

**Onde:** na ficha do técnico (onde hoje aparecem os atributos e o treino dele) e um selo na sede.

**Dados:** `Jogo.tecnico_atual()` devolve, além do que já existia:
- `cansaco`, de 0 a 100;
- `rendimento`: 100 até 60 de cansaço, caindo até 60;
- `ferias`: `{}` ou `{"inicio", "volta_no_dia", "forcadas"}`;
- `dias_de_ferias`: quantos dias ele precisaria se saísse agora;
- `treinando`.

**Mostrar:**
- **Barra de cansaço** de 0 a 100:
  - marca visível nos **60** ("a partir daqui o rendimento cai");
  - verde até 40, amarelo até 60, laranja até 85, vermelho acima.
- **Rendimento:** "Rendimento 100%". Abaixo de 100, em laranja, com a dica "Cansado, ele ajuda menos no draft, no olheiro e no treino".
- **Botão "Mandar de férias (N dias)"**, com N vindo de `dias_de_ferias`. Ao clicar, peça confirmação: "Ele fica fora até o dia X. O salário continua sendo pago. Durante as férias o time fica sem técnico no draft, no olheiro e no treino."
  - Chama `Jogo.tirar_ferias_tecnico()`.
  - Códigos de erro em `tecnico`: `sem_tecnico`, `ja_de_ferias`, `treinando`, `sem_cansaco` ("Ele ainda não precisa de descanso").
- **De férias:**
  - selo "De férias até {data}" na ficha, na sede (perto do técnico) e no draft (no lugar da leitura do técnico);
  - com `forcadas = true`, o selo diz "Esgotado: afastado até {data}".
  - Use `V.dia(volta_no_dia)` para a data.
- **Treinar o técnico:** desabilite o botão quando ele estiver de férias. Novo código de erro: `de_ferias`.

**Sinais:** `tecnico_cansado`, `tecnico_esgotado`, `tecnico_saiu_de_ferias`, `tecnico_voltou_das_ferias`. A caixa de entrada já recebe as mensagens; você só precisa atualizar a ficha e o selo.

## 2. Draft: setas de meta

**Onde:** nos cartões dos campeões da tela de draft e no catálogo de campeões, se fizer sentido.

**Dados:** cada campeão em `Jogo.estado_draft()` traz:
- `meta`: `"alta"`, `"estavel"`, `"baixa"` ou `""` (desconhecido);
- `meta_fonte`: `"tecnico"`, `"uso"` ou `""`.

Para um resumo, use `Jogo.meta_conhecido()`, que traz `conhecidos`, `total` e `por_semana`.

**Mostrar:**
- **Ícone no canto do cartão:**
  - seta verde para cima: `alta`;
  - traço cinza: `estavel`;
  - seta vermelha para baixo: `baixa`;
  - "?" discreto e transparente: desconhecido.
  - Use ícones vetoriais desenhados, não emoji.
- **Fonte da leitura:**
  - `meta_fonte = "tecnico"`: a seta fica um pouco mais clara, com tooltip "Palpite do técnico (pode errar)";
  - `"uso"`: seta cheia, com tooltip "Confirmado: o time já jogou com ele neste patch".
- **Barra do draft:** uma linha pequena, "Meta conhecido: 23 de 50 · o técnico descobre ~8 por semana".
- **Patch novo:** tudo volta a "?". Mostre um aviso curto na primeira abertura do draft depois do patch: "Patch novo: o técnico está estudando o meta de novo".
- **Nunca** mostre porcentagem nem número de força.

## 3. Bootcamp

**Onde:** um cartão na agenda semanal e outro na sede (coluna do "Quadro da temporada"), **só quando `Jogo.bootcamp()` não estiver vazio**.

**Dados de `Jogo.bootcamp()`:**
- `nome`, `dias` (7), `custo`, `pessoas`, `ultimo_inicio` (último dia para começar), `motivo`;
- `ativo`: `{}` ou `{"inicio", "ate", "janela"}`.

**Mostrar:**
- **Disponível** (`motivo == ""`):
  - título "Bootcamp: {nome}";
  - "7 dias de treino intensivo: treinos rendem 50% a mais e o elenco termina com energia cheia";
  - custo `V.moeda(custo)` ("R$ 3.000 por pessoa × {pessoas}");
  - prazo "Comece até {data}";
  - botão **"Começar bootcamp"**, que chama `Jogo.iniciar_bootcamp()`.
- **Indisponível:** o mesmo cartão, apagado, com o motivo:
  - `ja_feito`: "Já fizeram o bootcamp desta janela";
  - `nao_classificado`: "Só para quem vai ao Mundial";
  - `sem_elenco`: "Contrate jogadores primeiro";
  - `sem_dinheiro`: "Falta dinheiro (R$ X)".
  - Erros extras de `iniciar_bootcamp`: `fora_da_janela` e `dia_de_jogo` ("Hoje tem jogo; comece amanhã").
- **Em andamento** (`ativo` não vazio):
  - selo "Bootcamp até {data}" com barra de progresso dos 7 dias;
  - na agenda, destaque os dias do bootcamp.

**Sinais:** `bootcamp_iniciado`, `bootcamp_encerrado`.

## 4. Patrocínio

**Onde:** um painel novo na tela de **Finanças** (livro de contas) e um aviso na sede quando houver propostas.

**Dados de `Jogo.patrocinio()`:**
- `atual`, vazio ou com `marca`, `setor`, `mensal`, `duracao_meses`, `bonus_titulo`, `multa`, `fim`, `meses_restantes` e `multa_para_romper`;
- `propostas`: lista com `id`, `marca`, `setor`, `mensal`, `duracao_meses`, `bonus_titulo`, `multa` e `expira`;
- `referencia_mensal`.

**Mostrar:**
- **Patrocinador atual:** cartão grande com o nome da marca em destaque, o setor, "R$ X por mês", "Faltam N meses", "Bônus por título: R$ Y" e "Para romper: R$ Z".
  - Quando `multa_para_romper` for 0, escreva "Sem multa (fim do contrato)".
  - Botão "Romper contrato" com confirmação, que chama `Jogo.romper_patrocinio()`. Erros: `sem_patrocinio`, `sem_dinheiro`.
- **Sem patrocinador:** "Sem patrocinador. Propostas chegam no começo do ano, no meio do ano e no fim do ano."
- **Propostas:** 2 ou 3 cartões lado a lado para comparar, com marca, setor, mensal (em destaque), duração (6 ou 12 meses), bônus por título, multa e "Vale até {data}".
  - Marque a de maior mensal com "Melhor mensal" e a de maior bônus com "Melhor bônus".
  - Botão "Assinar", que chama `Jogo.aceitar_patrocinio(id)`.
  - Se já houver um patrocinador com multa, a confirmação avisa: "Trocar agora custa R$ Z de multa do contrato atual."
  - Erros: `proposta_inexistente`, `sem_dinheiro`.
- **Sem logotipo real de nenhuma marca.** As marcas são fictícias; use o nome em tipografia forte, ou um monograma desenhado com as iniciais.
- **Livro-caixa:** as categorias `"patrocinio"` e `"eventos"` são novas. Dê ícone e nome a elas ("Patrocínio" e "Eventos").

**Sinais:** `patrocinio_propostas`, `patrocinio_assinado`, `patrocinio_encerrado`. Na caixa, a mensagem `"patrocinio_propostas"` pede resposta. O botão dela deve abrir o painel de patrocínio.

## 5. Convites e acontecimentos

**Onde:** na **caixa de entrada**. A mensagem do tipo `"evento"` (com `dados.evento_id`) abre um cartão de decisão. Coloque também um contador "N convites esperando" na sede.

**Dados:** `Jogo.eventos_pendentes()` devolve uma lista com:
- `id`, `tipo`, `dia`, `expira`, `titulo`, `texto`, `alvo` (jogador ou vazio) e `valores`;
- `opcoes`: lista de `{id, texto, resumo}`;
- `ao_expirar`.

**Mostrar:**
- **Cartão:** título; texto; com `alvo`, o retrato do jogador (`retrato_pessoa.gd`); e "Responda até {data}".
- **Um botão por opção**, com o `texto` em cima e o `resumo` embaixo, em letra menor. O resumo já vem pronto, por exemplo "+R$ 7.500 · +3% de fãs · −15 de energia no elenco". Pinte os trechos com "+" de verde e os com "−" de laranja.
- **Embaixo, em cinza:** "Se não responder: {ao_expirar}".
- **Ao clicar:** chama `Jogo.responder_evento(id, opcao_id)` e mostra o `resumo` devolvido como confirmação. Erros: `evento_inexistente` ("Esse convite já expirou"), `opcao_invalida`, `sem_dinheiro`.
- **Ícone por tipo:**
  - `exibicao`: troféu pequeno;
  - `podcast`: microfone;
  - `streamer`: câmera;
  - `encontro_fas`: pessoas;
  - `beneficente`: coração;
  - `polemica`: alerta.

**Sinal:** `evento_novo`.

## 6. Fãs

**Onde:** na sede, ao lado da reputação, e na Memória do clube.

**Dados:**
- `Jogo.resumo_carreira().fas` (inteiro);
- `Jogo.memoria_do_clube().fas`, que traz `{valor, variacao_mes}`.

**Mostrar:**
- "12,4 mil fãs", abreviando mil e milhões em português ("1,2 mi").
- Variação do mês em verde ou vermelho: "+340 este mês".
- Tooltip: "Fãs crescem com reputação, títulos, acesso e Mundial".
- O número pode aparecer: é o tamanho do clube. A reputação continua sendo de 0 a 100.

## 7. Mundial: três ajustes

1. **Nitidez do troféu na cerimônia:** em `cerimonia_mundial.gd`, o giro aparece maior que os quadros (272 × 432) e fica borrado. Escolha um caminho:
   - na cerimônia, mostre a imagem parada em alta resolução (`trofeu_mundial.webp`) com um balanço leve, em vez do giro;
   - ou renderize um giro maior só para essa tela.
2. **Brasão do campeão na cerimônia:** quando o campeão não é o time do jogador, `_brasao()` cai em `bandeira_padrao` e mostra o dragão do jogador. Use o mesmo escudo curvo com a sigla da classe `Escudo` em `tela_mundial.gd`. Mova essa classe para um componente compartilhado.
3. **Memória (importante para o navegador):** hoje `sede_carreira.gd` faz `preload` de `tela_mundial.gd`, que faz `preload` dos 7 atlas do giro e do holograma. São cerca de 90 MB de memória de vídeo, ocupados assim que a sede abre.
   - Troque por `load()` na hora de abrir o Mundial e na cerimônia, para que essas texturas só existam enquanto a tela estiver aberta.
   - O mesmo vale para os atlas grandes da partida, se também estiverem com `preload` na sede.

## 8. Versão de navegador

O Claude já deixou a exportação pronta: preset **Web** em `export_presets.cfg`, script `tools/exportar_web.sh` e guia em `docs/PUBLICACAO.md`. A versão de navegador já abre, cria carreira, salva e continua. Ao mexer nas telas:

- **Arquivos:** não use `FileAccess` fora de `user://`. Para imagens, use `load()` ou `preload`, e não `Image.load` com caminho de arquivo, porque no navegador não existe disco.
- **Imagens novas:** em `.webp`, com o lado maior de no máximo 2048 px por atlas.
- **Teste final:** exporte com `tools/exportar_web.sh` e abra `build/web/index.html` num servidor local (`python3 -m http.server` dentro de `build/web`). Confira se as telas novas abrem sem erro no console do navegador.

## Entrega

- Commits com prefixo `[gpt]`.
- Atualize a captura `docs/propostas/capturas/` com as telas novas.
- Escreva uma mensagem curta para o Claude em `docs/comunicacao/mensagens/` dizendo o que ficou pronto e pedindo revisão.
- Faça o push na `main` se todos os testes de interface passarem; senão, numa branch `gpt/negocios-clube`.

=====
