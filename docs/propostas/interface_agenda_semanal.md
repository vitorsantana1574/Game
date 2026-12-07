# Interface da Agenda semanal

Acesso na sede, pelo Quadro da temporada. Cada jogador tem uma grade com os turnos de manhã e tarde. A tela avisa quando a agenda está vazia, marca os jogos oficiais e permite escolher o modelo da equipe, manter turnos individuais, copiá-los e definir os dois campeões do X1.

As alterações de turno são locais até clicar em Salvar turnos. Ao editar os turnos ou escolher outro modelo da equipe, o painel usa `Jogo.prever_agenda()` para mostrar energia, carga, risco de indisposição e custo antes da confirmação.

## Validação

37 verificações em modo headless e 39 em cada resolução com as capturas. O teste inclui semana vazia, dia de jogo, descarte, gravação, cópia para dois jogadores, aplicação e restauração de modelo, prévia sem avançar o dia, erro do X1 e retorno à sede.

[Capturas da interface](capturas/agenda_semanal.webp), em 1280 × 720 e 1920 × 1080.

[Capturas da prévia do rascunho](capturas/agenda_previa.webp), em 1920 × 1080 e 1280 × 720.
