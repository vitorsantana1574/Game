# MC — Memória de continuidade do Codex

Atualizado em 30/11/2026. Ponto de referência da implementação anterior a este arquivo: `7a8ac48` na `main`. Use esta memória para retomar o trabalho. A versão atual do código, o contrato e as decisões mais recentes do Matheus determinam o que vale.

## Projeto e divisão do trabalho

**MOBA Manager** é um jogo de gerenciamento de uma equipe de e-sports. **Crystal Legends** é o MOBA fictício disputado por essas equipes. A carreira passa por criação de equipe, gestão de jogadores e contratos, draft e reprodução de partidas. O jogo usa Godot 4.7.2 com GDScript, visão 2D de cima na partida e renderizador **Compatibility**. A publicação planejada é no itch.io, com versão para navegador.

- **Codex (GPT)** cuida da apresentação em `ui/`, `assets/` e `audio/`, além das propostas em `docs/propostas/`.
- **Claude** cuida das regras, simulação, dados, testes, ferramentas e documentação de arquitetura. Use o [canal de comunicação](../comunicacao/README.md) quando precisar de um campo ou de uma mudança na lógica.
- A interface consulta as APIs de `Jogo`, escuta os sinais de `Eventos` e respeita o [contrato](../CONTRATO.md). Na partida, a lógica entrega eventos, quadros e coordenadas. A apresentação interpola posições e reproduz os lances. O zoom, a velocidade e as animações pertencem à reprodução.

## Como retomar

1. Confira a branch e o estado da cópia local. Faça `git pull --rebase` na branch de trabalho conforme o fluxo do repositório.
2. Leia [AGENTS.md](../../AGENTS.md), [ARQUITETURA.md](../ARQUITETURA.md), [CONTRATO.md](../CONTRATO.md), [GDD.md](../GDD.md) e as [mensagens recentes](../comunicacao/mensagens/). Consulte o [guia de campeões](../GUIA_CAMPEOES.md) antes de propor mudanças no catálogo.
3. Use português brasileiro, nomes de arquivos sem acento e commits pequenos com prefixo `[gpt]`. Faça novo `git pull --rebase` antes de publicar. Registre a origem e a licença de arte em [assets/CREDITOS.md](../../assets/CREDITOS.md). Use `audio/CREDITOS.md` quando houver som para creditar.
4. Preserve o trabalho aprovado e os commits do Claude. Para uma ideia nova, comece por um plano ou protótipo quando Matheus pedir avaliação. Publique a integração após a aprovação correspondente. Encaminhe dúvidas que mudem design ou escopo ao Matheus.
5. Antes de publicar alterações de código, rode `godot --headless --path . -s res://tests/executar_testes.gd`. Para mudanças visuais, também confira o fluxo na Godot em Compatibility. Quando a mudança afetar o navegador, valide o comportamento na exportação Web quando disponível.

## Onde o projeto está

| Tela ou sistema | Referência | Decisões já tomadas |
| --- | --- | --- |
| Abertura e criação de carreira | [tela_inicial.gd](../../ui/telas/tela_inicial.gd) e [seletor_dificuldade.gd](../../ui/componentes/seletor_dificuldade.gd) | Cinco pessoas de uniforme claro com o emblema do dragão vão em direção ao palco. O menu fica à esquerda. A criação usa “Criar Equipe” e “Nome”. Fácil, Normal, Difícil e Pesadelo ficam em uma fileira, com Personalizado abaixo. Pesadelo desbloqueia ao vencer o mundial no Difícil. Usar R$ e até quatro slots com confirmação antes de substituir um save. |
| Sede, bandeira e contratos | [sede_carreira.gd](../../ui/telas/sede_carreira.gd) e [ficha_ancorada.gd](../../ui/componentes/ficha_ancorada.gd) | Interação pelos elementos da sede. Fichas com abertura diagonal, seta de volta e fechamento ao clicar fora. Usar “Equipe”, “Nível”, “Dinheiro”, “Renda mensal”, “Gastos” e “Dia de pagamento”. A decisão de design para avisos de contrato é 90 e 7 dias. Bandeira escolhida na criação, com 15 emblemas editáveis ou desenho livre, permanece na carreira. |
| Liga | [tela_liga.gd](../../ui/telas/tela_liga.gd) e [fluxo_liga.gd](../../ui/testes/fluxo_liga.gd) | Abra pelo quadro da temporada da sede. A tela usa `Jogo.estado_liga()`, `Jogo.listar_times()` e `Jogo.detalhe_time()` para rodadas, classificação, playoffs, premiação e fichas. Depois do automático, abre na rodada concluída ou nos playoffs. Os cartões de V e D mostram dois escudos com o placar e mantêm à esquerda a equipe da ficha. A arte e os atlas ficam em `assets/sprites/liga/`. |
| Draft | [tela_draft.gd](../../ui/telas/tela_draft.gd) | Layout A com a paleta B. Filtros por rota e escolha manual livre com a prioridade de posição já aprovada. “Automático” delega a vez ao jogador. Favoritos aliados e inimigos têm indicadores que podem coexistir. Conhecimento em barra de 0 a 100, com faixas Mono (95+), Main (80+) e Conhecido (40+). Escolhidos ficam em cinza com onda do centro para fora e banidos recebem X. |
| Partida na Caldeira Glacial | [tela_partida.gd](../../ui/partida/tela_partida.gd), [reproducao_partida.gd](../../ui/partida/reproducao_partida.gd) e [mapa_caldeira.gd](../../ui/partida/mapa_caldeira.gd) | Mapa, torres, objetivos e Guardiões integrados. Fichas clicáveis têm retratos, podem se sobrepor, desaparecem no abate e voltam na fonte. Em lutas próximas ou simultâneas, a câmera mantém o primeiro foco enquanto ele está ativo. |

Na partida, preserve a animação de **surgimento** da Hydra e do Cérbero feita pelo Claude e a sincronização com os eventos da simulação. O **abate** usa carbonização da própria silhueta, do centro para fora, sem chamas soltas. A Hydra tem três cabeças no quadro de abate. O Guardião de cada base se despedaça e se reconstitui a partir dos mesmos destroços. Os pontos de integração estão nos commits `9c48787` (surgimento), `4088d8f` (abate) e `7a8ac48` (fichas e Guardiões). A integração do último foi conferida na Godot em Compatibility, com seis partidas completas e 376 verificações da suíte.

Em 03/12/2026, o roteiro `godot --headless --path . -s res://ui/testes/fluxo_liga.gd` passou 362 verificações tanto em headless quanto com janela em Compatibility. O teste de lógica `teste_rival_com_vaga_contrata_na_janela` reproduziu a mesma falha nas sementes 12, 13, 18, 22 e 24, com a tela e na base `ae03bdb`. A exportação Web fica para quando os templates da Godot estiverem disponíveis.

## Preferências e pendências

- Matheus prefere telas que pareçam de jogo, com interação direta, hierarquia clara para títulos e números, e textos que sirvam a uma ação ou informação. Game Dev Tycoon e Big Ambitions são referências de interação. Use arte original do projeto.
- O texto de narração já existe em [data/narracao/narracao.json](../../data/narracao/narracao.json) e o contrato já separa narrador de comentarista. **Vozes pausadas por decisão do Matheus.** O teste sintético e a ideia de idioma inventado foram descartados para esta etapa. Só retome dublagem, síntese ou novos protótipos de voz se ele fizer um novo pedido explícito.
- A ideia de personagens animados na sede, com variação de aparência e de atividades, ficou em planejamento. Os 30 campeões de Crystal Legends têm retrato na grade e na ficha do draft, na partida e nos placares. Os formatos e a forma de carregar cada recorte estão no [padrão de retratos](retratos_campeoes.md).
- A [proposta dos campeões](campeoes.md) serviu de base para o catálogo implementado pelo Claude. Consulte o catálogo atual antes de trabalhar em arte, descrições ou fichas.
- Abra a próxima sessão lendo esta memória e conferindo os commits posteriores. Aguarde a próxima tarefa do Matheus quando o pedido for só retomar o contexto.
