# Retratos modulares da sede

As fichas do elenco, dos agentes livres e da comissão técnica usam o lote realista aprovado em 09/12/2026. O componente `ui/componentes/retrato_pessoa.gd` monta o retrato com as seis partes da seção 2.11 do CONTRATO. A carreira guarda os mesmos IDs, inclusive após a conversão de saves antigos.

Os nove biótipos usam bustos próprios de 414 × 414 px. Corte, barba e óculos são posicionados pelos pontos de cada rosto. As máscaras do atlas controlam a pele no canal vermelho e os detalhes do uniforme no canal verde. O cabelo e a barba usam a cor do catálogo com a luminosidade de cada fio. O uniforme de jogadores e técnicos contratados acompanha a cor predominante da bandeira. Agentes livres e candidatos usam o uniforme padrão.

Os três atlas WebP pesam cerca de 411 KiB juntos. `corpos_realistas.webp` e `mascaras_realistas.webp` usam a mesma grade de nove células. `pecas_realistas.webp` guarda as peças na ordem definida em `assets/sprites/pessoas/fontes/montar_atlas_realistas.py`. As máscaras são WebP sem perda. As fontes nessa pasta também incluem a modelagem das armações e os scripts da arte anterior, preservados como referência.

## Validação

O fluxo `ui/testes/fluxo_retratos_pessoas.gd` abre as fichas pela sede e verifica os biótipos, os acessórios, a cor da bandeira e a aparência depois de salvar e carregar. O teste de escalação continua cobrindo a previsão do próximo jogo.

Godot 4.7.2 em Compatibility. O fluxo passou 44 verificações sem janela e 49 em 1280 × 720 e em 1920 × 1080. A suíte da lógica passou 846 verificações e o fluxo da base visual passou 15.

[Galeria e fichas na Godot](capturas/retratos_pessoas.webp) · [Escalação prevista](capturas/escalacao_prevista.webp)

O roteiro de poses de corpo inteiro, ciclos animados e personagens no cenário continua em `docs/planejamento/prompt_gpt_interface.md`.
