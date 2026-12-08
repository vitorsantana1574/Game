# Retratos modulares das pessoas da sede

Primeiro lote visual da seção 7.1 do roteiro. As fichas da equipe, dos agentes livres e dos técnicos usam bustos pré-renderizados no Blender. A aparência vem do contrato 2.11, inclusive para carreiras antigas após a conversão feita pelo jogo.

O Godot sobrepõe o biótipo, o corte de cabelo, a barba e os óculos. A máscara de pele e a cor do cabelo usam o catálogo do jogo. Os nove biótipos variam o ombro, o pescoço e o queixo. Os três atlas WebP de 240 × 240 por peça ocupam cerca de 51 KB juntos. O script do Blender e a montagem dos atlas estão em `assets/sprites/pessoas/fontes/`. As células dos atlas correspondem aos IDs em `ui/componentes/retrato_pessoa.gd`.

O quadro da sede também lê `proximo_compromisso()["escalacao"]`. Mostra a troca por posição, o motivo e a data de volta dos indispostos e o risco de W.O. quando pertinente. Para uma partida futura, identifica explicitamente a previsão.

## Validação

21 verificações em modo headless e 25 em cada resolução com as capturas. O teste abre as fichas pelo jogo, confere os nove biótipos, a composição do técnico, a recuperação da aparência após salvar e carregar e a escalação antes e no dia da partida. A lógica passou em 846 verificações e a Liga em 362. O pacote Web sem threads ficou em cerca de 54,7 MB.

[Galeria e fichas](capturas/retratos_pessoas.webp) · [Escalação prevista](capturas/escalacao_prevista.webp).

As poses de corpo inteiro, os ciclos animados e a integração deles no cenário da sede ficam para a etapa seguinte da arte.
