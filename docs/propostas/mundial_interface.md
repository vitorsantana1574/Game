# Interface do Mundial

O Mundial abre pelo rodapé da sede, pelo quadro da temporada, pela Liga e pelos avisos de definição e encerramento na caixa de entrada.

- **Play-in.** Grupos A e B, séries por etapa, placar de cada jogo e equipes classificadas.
- **Fase suíça.** Seletor de rodada, confrontos agrupados pela campanha no momento do sorteio e situação atual das equipes. As séries decisivas exibem MD3.
- **Mata-mata.** Quartas, semifinais e final em uma chave navegável. Cada confronto abre a lista de jogos disputados.
- **Regiões.** Nível, estilo, vagas e fichas das equipes. A classificação por força vem da lógica. O valor fica fora da tela.
- **Histórico.** Seletor de edição, campeão, vice, campanha da sua equipe, MVP e seleção por posição.
- **Líderes e premiação.** Estatísticas do torneio e valores por colocação.

O formato exibido nos compromissos vem de `formato`. Os cartões de série leem `melhor_de`. Antes do sorteio, o quadro mostra “A definir”. Após jogar no automático, a sede abre o placar da série do Mundial.

O fluxo `ui/testes/fluxo_mundial.gd` usa a simulação de um Mundial inteiro para verificar acesso, séries, regiões, histórico e a caixa de entrada.

[Capturas no Godot](capturas/mundial.webp)
