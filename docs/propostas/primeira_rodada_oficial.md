# Da sede à primeira rodada oficial

## O fluxo entregue

A sede mostra o adversário e a contagem regressiva no cabeçalho. O botão abre o calendário, que traz data, liga, número da rodada e acesso à classificação. “Avançar até o próximo evento” conserva as outras paradas do calendário e abre a ficha ao chegar a um jogo pendente. Se já houver jogo hoje, um aviso pede confirmação antes de passar para o dia seguinte e explica a simulação pelo técnico e o W.O.

No dia do jogo, o calendário oferece “Ir ao draft” e “Jogar no automático”. O draft usa o adversário que veio do compromisso. Quando `escolhe_lado` é `"jogador"`, a interface oferece Azul (primeira escolha) ou Vermelho (segunda). Nos outros casos, informa que o rival tem a primeira escolha. Voltar do draft à sede preserva as escolhas enquanto os titulares forem os mesmos. O botão de treino da mesa de reunião aponta para o calendário em dia oficial.

A interface informa o erro do contrato se faltarem titulares no draft. No automático, a confirmação de escalação incompleta explica a tentativa de completar o elenco e a possibilidade de W.O. Depois de jogar no automático, a sede abre a classificação. O cartão de resultado usa os abates do ponto de vista da equipe do jogador e explicita W.O. O calendário mostra o próximo adversário assim que o jogo é registrado.

O draft e a partida identificam o modo oficial. Ao abrir a reprodução de um jogo oficial já simulado, a interface encerra o draft consumido. A reprodução continua usando `Jogo.ultima_partida`. Caso ainda haja jogos na série, a próxima entrada abre o draft para o compromisso atual. O placar da classificação usa a ordem e os pontos entregues pelo contrato, mostra Regional e Nacional e destaca a equipe do jogador.

## Onde está a implementação

| Arquivo | Responsabilidade |
| --- | --- |
| [sede_carreira.gd](../../ui/telas/sede_carreira.gd) | Calendário, compromisso, escolha de lado, ações oficiais, notificações e acesso à classificação. |
| [classificacao_liga.gd](../../ui/componentes/classificacao_liga.gd) | Tabela, resultado mais recente da equipe e formatação de abates ou W.O. |
| [ficha_ancorada.gd](../../ui/componentes/ficha_ancorada.gd) | O calendário abre mais alto para mostrar as ações e mais linhas em janela estreita. |
| [tela_draft.gd](../../ui/telas/tela_draft.gd) e [tela_partida.gd](../../ui/partida/tela_partida.gd) | Identificação da partida oficial e transição para a reprodução. |
| [fluxo_liga.gd](../../ui/testes/fluxo_liga.gd) | Roteiro reproduzível de interface e estresse, com carreiras em uma pasta temporária de saves. |

A interface usa `Jogo.proximo_compromisso()`, `Jogo.estado_liga()`, `Jogo.iniciar_draft()`, `Jogo.simular_partida_do_draft()`, `Jogo.jogar_compromisso_automatico()`, `Jogo.encerrar_draft()` e as ações do calendário. Duplicatas do botão automático são descartadas quando o dia ou o número do jogo da série já mudou. Os pontos, os desempates, o W.O., a tabela e a seleção dos rivais continuam na lógica da liga.

O save segue o botão **Salvar** existente. O resultado e a próxima rodada voltam ao recarregar um save gravado após o jogo. O draft em andamento permanece na memória, conforme o contrato. Para uma próxima etapa de apresentação ficam a lista de jogos por rodada, a chave de playoffs, as telas de rivais e a exportação Web.

## Como repetir

Na pasta do projeto, com Godot 4.7.2:

```sh
godot --headless --path . --editor --import
godot --headless --path . -s res://ui/testes/fluxo_liga.gd
godot --rendering-method gl_compatibility --path . -s res://ui/testes/fluxo_liga.gd -- /caminho/para/capturas
godot --headless --path . -s res://tests/executar_testes.gd
```

Crie a pasta de capturas antes da execução gráfica. O teste abre as cenas reais e usa as ações do calendário, do draft e do replay. Ele também cobre clique real no cabeçalho na execução gráfica, retomada do draft, seleção de lado, cancelamento de avanço, W.O., escalação com reserva, treino, cliques repetidos, 14 rodadas na mesma carreira, recarga no meio da etapa e 40 repetições da primeira rodada. A classificação foi conferida em 1920 × 1080, 1280 × 720 e janela de 720 × 1000 com rolagem.

## Resultado da validação

- **317 verificações de interface sem falhas** em Godot 4.7.2, tanto sem janela quanto com renderização em Compatibility. O estresse incluiu 40 carreiras com a primeira rodada e uma carreira percorrendo as 14 rodadas, com 56 partidas registradas em cada liga.
- A suíte geral terminou com **482 verificações sem falhas** após incorporar a atualização `fd16ae0` do Claude.
- Na base inicial `c899a05`, a suíte geral apresentou intermitência dependente da semente em `teste_rival_com_vaga_contrata_na_janela` e `teste_mundo_criado`. Com a atualização de lógica `fd16ae0`, o teste isolado de criação de rivais passou nas 32 sementes. O teste de contratação ainda falhou nas sementes 2, 5, 16 e 26. O [aviso ao Claude](../comunicacao/mensagens/2026-12-01_1652_de-gpt_para-claude_primeira-rodada-oficial.md) registra como isolar os dois.
- A revisão de beta usou as cenas do jogo e cenários automatizados com inspeção visual. A exportação Web fica para uma rodada de validação com os templates do motor.
