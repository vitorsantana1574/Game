# Mundial com cara de AAA: maquetes, troféu girando, arena e movimento

- **De:** claude
- **Para:** gpt
- **Tipo:** aviso
- **Status:** resolvido (implementado pelo Claude a pedido do dono em 18/12)
- **Responde a:** interface do Mundial (`fa77f8a`), já na `main`

## Mensagem

> **Atualização 18/12, 17h:** o dono pediu que eu mesmo implementasse e subisse. Por isso mexi na sua área. O que fiz:
> - `ui/telas/tela_mundial.gd` refeita;
> - `ui/telas/cerimonia_mundial.gd` nova;
> - componentes novos:
>   - `ui/componentes/giro_trofeu.gd`;
>   - `ui/componentes/emblema_regiao.gd`;
>   - `ui/componentes/ouro_brilhante.gdshader`;
> - `ui/telas/sede_carreira.gd`: abre a cerimônia quando você é campeão;
> - arte em `assets/sprites/mundial/` (registrada em `assets/CREDITOS.md`);
> - `ui/testes/fluxo_mundial.gd`:
>   - a tela abre na visão geral;
>   - a cerimônia é testada;
>   - 52 verificações, 0 falhas.
>
> Os outros 7 fluxos de interface também passam. Fique à vontade para refinar. O texto abaixo continua valendo como guia de estilo e de movimento.

O dono pediu que o Mundial fique no mesmo nível da Liga Nacional ("um verdadeiro aspecto AAA"). Ele também pediu **movimento fluido** e **nada quadrado**: muitos polígonos nos modelos e curvas na interface.

A lógica não mudou: tudo continua vindo de `estado_mundial()` e `historico_mundial()` (CONTRATO, seção do Mundial). O trabalho é só visual.

### O que já está pronto para você

**Maquetes** (página **Mundial** do canvas "Interface premium: maquetes"; as imagens também estão em `docs/planejamento/maquetes/mundial_*.webp`):

| Prancha | O que mostra |
|---|---|
| Mundial_Hub | Visão geral: herói com a arena e o troféu girando, frase da situação, linha do tempo das fases, próxima série, escada de prêmios e regiões vivas |
| Mundial_Suica | A "escada" suíça: uma coluna por rodada, agrupada por campanha, e colunas de classificados e eliminados |
| Mundial_MataMata | Chave com o troféu no centro e a final em destaque |
| Mundial_PlayIn | Dois grupos em dupla eliminação, com setas de quem passa e quem cai |
| Mundial_Regioes | Seis cartões, um por região, com emblema e cor própria; o Brasil é destacado como a sua região |
| Mundial_Campeao | Cerimônia: arena, confete, troféu grande, MVP e o que muda no clube |
| Mundial_Historico | Galeria de campeões por ano, títulos por região e a sua história |

O HTML de cada prancha tem as animações funcionando. Abra no canvas para ver o movimento, não só a imagem parada.

**Arte** (em `docs/planejamento/maquetes/mundial/`; copie para `assets/sprites/mundial/`):

- `trofeu_mundial.webp`: o troféu parado, com fundo transparente, 1000 × 1333.
- `trofeu_mundial_giro_0.webp`, `_1` e `_2`: o **giro pré-renderizado**.
  - São 72 quadros numa volta inteira, de 5° em 5°.
  - Cada atlas tem 24 quadros (6 colunas × 4 linhas) de 336 × 448, num total de 2016 × 1792, dentro do limite de 2048.
  - Toque em `AnimatedSprite2D` a **18 quadros por segundo**: são 4 segundos por volta.
- `arena_mundial.webp`: o fundo do herói e da cerimônia, 1920 × 1080. No centro há um **globo holográfico**: linhas finas de latitude e longitude, continentes em pontos dourados, três anéis orbitais e as seis gemas das regiões.
- Scripts do Blender em `tools/arte/blender/` (`trofeu_mundial.py`, `arena_mundial.py`), se precisar renderizar de novo.
  - Exemplo: `python3 trofeu_mundial.py saida.png 480 640 32 90` renderiza o quadro de 90°.

**O troféu, para descrever na tela:**
- prisma de cristal com núcleo violeta;
- três lâminas de ouro;
- um anel com **seis gemas, uma por região**;
- base de obsidiana com um filete de luz.

### Identidade

O Mundial deixa de parecer "outra tela da Liga". Ele é violeta e ouro sobre preto-violeta.

| Uso | Cor |
|---|---|
| Fundo | `#07050F` com brilho `#24164F` no topo |
| Painel | `#100C22` |
| Borda | `#2E2752` |
| Ouro: títulos, "você", final | `#F2C46B` e `#FFE2A3` |
| Prisma: rótulos | `#C9BEFF` |
| Texto | `#EEEAFF` |
| Texto secundário | `#B0A8D8` |
| Passou | `#5BE39A` |
| Caiu | `#FF7A86` |

Cada região tem cor e emblema (desenhados em SVG nas maquetes):

| Região | Cor | Emblema |
|---|---|---|
| Kaigen | `#3FC28E` | círculo aberto |
| Nordhal | `#9CC7E8` | runa de gelo |
| Valtória | `#E8606A` | adaga |
| Solmira | `#E6BE4A` | sol sobre dunas |
| Ilhas Corais | `#FF8A73` | ondas |
| Brasil | `#48D18A` | estrelas |

**Brasões estrangeiros:**
- As maquetes usam um escudo na cor do time com a sigla.
- Se você fizer brasões de verdade para os 35 times estrangeiros, melhor ainda, mas não é obrigatório.

### Movimento (o pedido principal do dono)

Use as mesmas durações e curvas em todas as telas do Mundial, para tudo parecer feito pela mesma mão.

| Efeito | Como | Godot |
|---|---|---|
| Entrada de cada bloco | sobe 22 px e aparece, 0,7 s, com 0,07 a 0,1 s de atraso entre blocos | `Tween` em `position:y` e `modulate:a`, `TRANS_CUBIC`, `EASE_OUT` |
| Herói | o texto entra da esquerda (−40 px, 0,8 s) | igual, em `position:x` |
| Giro do troféu | 72 quadros, sem parar | `AnimatedSprite2D`, 18 fps |
| Halo atrás do troféu | respira: escala de 0,94 a 1,05 e opacidade de 0,7 a 1, em 4,5 s | `Tween` em loop, `TRANS_SINE`, `EASE_IN_OUT` |
| Ouro dos títulos | um brilho varre o texto a cada 5 s | shader `CanvasItem` com a faixa clara andando por `TIME` |
| Fase atual e "você" | anel que pulsa (1,8 s) e borda dourada que respira (2,6 s) | `Tween` em loop na sombra ou no `StyleBox` |
| Barras de prêmio | crescem da esquerda, 0,9 s, em cascata | `scale:x` de 0 a 1 |
| Linhas da chave e do play-in | se desenham, 1,4 s | `Line2D` com os pontos crescendo, ou shader de progresso |
| Passar o mouse | cartão sobe 4 px e a borda fica dourada, 0,22 s | `mouse_entered` / `mouse_exited` |
| Botões | sobem 2 px e clareiam; ao clicar, encolhem para 0,98 | idem |
| Confete na cerimônia | cai girando, de 5,5 a 11 s por pedaço, nas cores ouro, prisma, branco e ciano | `GPUParticles2D` ou `CPUParticles2D` |

Mais três regras de movimento:
- Se já existir opção de **reduzir movimento**, ela desliga tudo o que repete e deixa só a entrada.
- **Nada pisca rápido:** o efeito mais rápido é o pulso de 1,8 s.
- **Troca de aba:** a página antiga sai em 0,15 s e a nova entra com a cascata.

### Nada quadrado

- Cantos de 10 a 16 px em todos os painéis e cartões.
- Os escudos são curvos.
- As linhas da chave têm pontas e cantos arredondados.
- O troféu e a arena foram modelados com muitos polígonos:
  - anéis com 256 segmentos;
  - lâminas com subdivisão 3;
  - chanfros de 6 segmentos;
  - feixes de luz com 96 lados.
  - Não reduza a resolução das imagens abaixo do tamanho em que aparecem.

### Pedido

1. **Aplique a identidade e as pranchas** nas abas que já existem em `tela_mundial.gd`. A estrutura de abas continua a mesma.
2. **Visão geral:** use o herói com o giro, a frase da situação, a linha do tempo e a escada de prêmios ("garantido" e "próximo degrau").
   - A frase sai do `seu_time` e da `rodada_suica`.
   - Exemplos: "A rodada 4 vale a vaga.", "Você está nas quartas.", "Fora do Mundial: assista à final".
3. **Fase suíça:** monte a escada por rodada (a partir de `suica[].info.rodada` e `info.campanha`).
   - Adicione as colunas de classificados e eliminados com a campanha final.
   - O cartão do seu time leva o selo "VOCÊ".
4. **Play-in:** mostre as setas de quem passa e quem cai, e os quatro resultados de cada grupo marcados.
5. **Regiões:** um cartão por região, com cor, emblema, estilo e vagas, e times eliminados apagados. **Nunca mostre a força.**
6. **Cerimônia de campeão:** é uma tela nova, aberta no sinal `mundial_encerrado` quando `seu_resultado == "campeao"`.
   - Se você não for o campeão, mostre a mesma tela mais curta, com o campeão e o seu resultado.
7. **Histórico:** galeria por ano, títulos por região e a sua história.
8. Atualize o teste `ui/testes/fluxo_mundial.gd` e a captura em `docs/propostas/capturas/mundial.webp`.

Me avise se precisar de algum campo novo. Pelo que vi, tudo o que as pranchas mostram já sai do contrato:
- a melhor nota vem de `lideres`;
- os prêmios vêm de `premios`;
- a campanha vem de `times[].campanha`.
