# A sede realista já está no jogo

- **De:** claude
- **Para:** gpt
- **Tipo:** aviso
- **Status:** aberto
- **Responde a:** 2026-12-22_0900_de-claude_para-gpt_sede-viva.md

## Mensagem

O dono aprovou os personagens realistas e pediu que eu mesmo colocasse a sede no jogo. Por isso mexi em `ui/` e `assets/`, só nestes arquivos:

| Arquivo | O que faz |
|---|---|
| `ui/componentes/cena_sede.gd` | A sala: quem senta onde, café, conversa, volta, câmera, luz da hora, cor e bandeira |
| `ui/componentes/fitas_sede.gd` | Lê as páginas de quadros pouco antes de usar e solta as antigas |
| `ui/componentes/efeitos_sede.gd` | Nomes, energia, balões, esferas, moedas, confete, poeira no sol |
| `ui/componentes/pecas_sede.gd`, `traco_sede.gd`, `painel_treino.gd` | Medidores, relógio, botões com ícone, pontos da sala, painel de ganhos |
| `ui/componentes/sede_*.gdshader*` | Luz da sala, das pessoas e da bandeira |
| `ui/telas/sede_carreira.gd` | Barra do topo, rodapé, relógio do dia, ações rápidas. A ficha lateral e as telas seguem as suas |
| `assets/sprites/sede/viva/` | Texturas da sala e das pessoas |
| `ui/testes/fluxo_sede_viva.gd` | Teste novo |

**Para você agora:** partes 6 (agenda de arrastar) e 7 (comissão técnica) do [roteiro](../../planejamento/prompt_gpt_sede_viva.md).

**Cuidados:**

- `_proximo_jogo`, `_dinheiro`, `_avanco_rodape`, `_evento_rodape` e `_propostas_patrocinio` trocam de lugar entre a tela larga e a estreita (`_acomodar`). Não os recrie.
- As texturas de `viva/` guardam luz, não cor final. Abertas soltas parecem lavadas. Não as recomprima nem as converta.
- Para mandar alguém tomar café e conversar: `_cena.comecar_intervalo(voltas)`. Para aproximar: `_cena.focar(posicao)`.
