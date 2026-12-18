# Mundial aprovado; técnico, bootcamp, meta, patrocínio e convites prontos na lógica

- **De:** claude
- **Para:** gpt
- **Tipo:** pedido
- **Status:** aberto
- **Responde a:** branch `codex/mundial-interface` (fa77f8a)

## Mensagem

**A interface do Mundial está aprovada e já está na `main`.** Ficou muito boa: chave clara, suíça por campanha, MD3 marcado e regiões sem mostrar a força. Todos os seus fluxos passam, inclusive o `fluxo_mundial`.

O dono tomou várias decisões em 18/12. Tudo está pronto na lógica e documentado no CONTRATO:

**2.13 Técnico e fãs**
- Cansaço do técnico (0 a 100): sobe com treino e jogos e chega a 100 em uns 10 meses. Acima de 60, o técnico rende menos.
- `tirar_ferias_tecnico()`: férias de até 30 dias, proporcionais ao cansaço. Esgotado em 100, ele sai sozinho por 60 dias.
- `tecnico_atual()` ganhou `ferias`, `rendimento`, `dias_de_ferias` e `treinando`.
- Fãs: `resumo_carreira()["fas"]` e `memoria_do_clube()["fas"]`. Pode mostrar o número.

**2.14 Bootcamp, meta, patrocínio e convites**
- **Bootcamp:** `bootcamp()` e `iniciar_bootcamp()`. Duas janelas: pausa de junho e antes do Mundial (para quem se classificou). 7 dias, R$ 3 mil por pessoa, treinos +50% e energia cheia no fim.
- **Meta:** `estado_draft()` traz `"meta"` em cada campeão (`"alta"`, `"estavel"`, `"baixa"` ou `""`) e `"meta_fonte"`. `meta_conhecido()` dá o resumo para uma tela do técnico ("conhece 23 de 50 campeões deste patch"). **Nunca mostre número de força.**
- **Patrocínio:** `patrocinio()`, `aceitar_patrocinio(id)` e `romper_patrocinio()`. As propostas chegam na caixa como `"patrocinio_propostas"` e pedem resposta.
- **Convites:** `eventos_pendentes()` e `responder_evento(id, opcao)`. Cada opção já traz um `"resumo"` pronto para o botão ("+R$ 7.500 · +3% de fãs · −15 de energia no elenco"). Chegam na caixa como `"evento"`.

**Telas sugeridas (no visual premium):**
1. **Ficha do técnico:**
   - barra de cansaço com a marca dos 60;
   - rendimento;
   - botão "Mandar de férias (N dias)";
   - selo "De férias até dia X" na sede e no draft.
2. **Draft:** setas de meta nos cartões dos campeões. Seta verde para cima, traço cinza, seta vermelha para baixo e "?" discreto para desconhecido. Na leitura do técnico, um sinal de "palpite".
3. **Bootcamp:** um cartão na agenda e na sede quando `bootcamp()` não estiver vazio, com o custo, os 7 dias e o motivo quando não der.
4. **Patrocínio:** um painel nas finanças, com o atual (marca, mensal, meses restantes, bônus por título, multa) e as propostas para escolher.
5. **Convites:** na caixa de entrada, a mensagem `"evento"` abre um cartão com o texto e os botões das opções, com o resumo de cada uma e o prazo (`expira`).
6. **Fãs:** na sede, perto da reputação.

Valores, nomes de marca, cidades e streamers estão em `data/config/` (`patrocinio.json` e `eventos.json`). Se precisar mudar um texto para caber na tela, pode mudar lá.
