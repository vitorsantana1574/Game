# Retratos de campeões em Crystal Legends

Padrão de apresentação registrado em 01/12/2026. A mesma pintura serve como fonte para três recortes, cada um preparado para o tamanho em que aparece. Os 30 campeões estão no draft, na Caldeira e nos placares. A inspeção do campeão no draft carrega o retrato de sumário ao abrir a ficha e o libera ao fechá-la.

## Tamanhos, recortes e usos

| Uso | WebP | Como enquadrar |
| --- | --- | --- |
| Ficha redonda da partida, placar no TAB e placar final | **64 × 64 px por estado** como base. **96 × 96 px** no lugar de 64 quando a interface exibir o ícone acima de 64 px físicos com frequência. | Recorte próprio, fechado no rosto ou equivalente e no traço que identifica o campeão. Deixe margem para o círculo. Partida e placares reaproveitam o recorte vivo. Para a partida, use um WebP transparente de duas linhas (vivo em cima e abatido embaixo), com o mesmo enquadramento nas duas. |
| Carta na grade do draft e listas com arte média | **256 × 256 px**, WebP com qualidade inicial 82. | Preserve rosto e equipamento que explica o papel do campeão. Confira o corte horizontal da carta e a faixa escura do texto. Em 1080p, a carta do Dorsálio mediu cerca de 208 × 118 px. 192 px funcionou na prévia, e 256 px dá margem para essa largura. |
| Retrato grande no sumário ou perfil do campeão | **768 × 768 px**, WebP com qualidade inicial 78. Ajuste para 82 se surgirem blocos ou se as bordas de olhos, armas e carapaças perderem definição. | Use a composição ampla com a proporção preservada. Para a primeira versão, planeje uma área quadrada de até 360 px na referência 1920 × 1080 (240 px em 720p, 480 px em 1440p e 720 px em 2160p, quando o layout escalar proporcionalmente). Abra essa textura somente ao entrar no sumário ou na ficha grande. |

Os limites referem-se aos pixels **da área que desenha o retrato**, já com a escala da janela, do monitor e, na partida, da câmera. Confira as dimensões no quadro renderizado em vez de inferir pela resolução do monitor. Se um ícone chegar perto de 80 px com câmera e tela 4K, a variante de 96 px evita ampliação. Distribua só a variante escolhida para esse uso. Se o retrato grande ocupar mais de 768 px físicos em uma futura tela, derive a versão maior diretamente da pintura original.

## Preparação e renderização

1. Guarde a pintura original em alta resolução como matriz. Gere cada WebP diretamente dessa matriz, com redução de alta qualidade (por exemplo, Lanczos). Prepare o recorte antes de reduzir. Use transparência nas fichas e preserve a proporção dos retratos maiores.
2. Centre o detalhe que sobrevive no menor ícone. Em Prismora, use o rosto e a luz da lente. Em Kordume, as presas e a faixa vermelha são mais legíveis que a quilha inteira. Em Dorsálio, as costelas claras precisam continuar separadas da carapaça escura, com os olhos visíveis quando o tamanho permitir. Em 19 px, avalie se a ficha é reconhecível pela forma e pelo contraste.
3. Use filtragem linear para essas pinturas na Godot. Para atlas, limite a amostragem à região do ícone (`AtlasTexture.filter_clip` ou `clip_uv` no desenho manual). Se houver grande redução ou cintilação no movimento, compare mipmaps em Compatibility. O carregador atual decodifica WebP em `ImageTexture`; mipmaps exigem geração explícita nesse caminho. Confira também nitidez quando a câmera muda de zoom, borda do círculo, estado abatido, legibilidade do nome e proporção do rosto.
4. Mantenha os identificadores do catálogo. [O carregador de retratos](../../ui/componentes/retratos_campeoes.gd) consulta `assets/sprites/campeoes/<id>.webp` para a carta, `assets/sprites/campeoes/icones/<id>.webp` para os estados da ficha e `assets/sprites/campeoes/sumario/<id>.webp` para a arte grande. Carregue por demanda pelo `id`. O vínculo entre campeão e arte pertence à apresentação.

## Medições

Tamanhos em KB decimais de arquivos WebP. Para as fichas, o valor inclui os dois estados. A referência de qualidade foi 80 para fichas, 82 para cartas e 78/82 para o sumário.

| Campeão | Ícone 64 px | Ícone 96 px | Carta 192 px | Carta 256 px | Sumário 512 px (q82) | Sumário 768 px (q78 / q82) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Prismora | 3,1 | 6,1 | 10,1 | 15,4 | 44,0 | 67,8 / 82,5 |
| Kordume | 2,8 | 5,5 | 8,3 | 13,1 | 39,7 | 62,6 / 74,7 |
| Dorsálio | 2,9 | 5,6 | 7,5 | 11,2 | 30,4 | 45,5 / 55,8 |

Com ícone de 64 px, carta de 256 px e sumário de 768 px a qualidade 78, os três pilotos ficaram entre **60 e 86 KB por campeão**. Para 30 artes com peso semelhante, a projeção é de **1,8 a 2,6 MB em disco**. Uma textura de 768 × 768 px em RGBA8 equivale a cerca de **2,25 MiB decodificados** antes de mipmaps. Mostre os retratos grandes sob demanda; a grade e a partida usam os arquivos menores.

## O que foi verificado

- Dorsálio numa cópia da Caldeira na Godot 4.7.2 Compatibility. A ficha apareceu com aproximadamente 19 px em 720p, 28 px em 1080p e 40 px com aproximação em 1080p. Foram verificados também seleção, abate, renascimento, retrato no TAB e carta no draft.
- A arte maior foi comparada nas três pinturas. Uma bancada na Godot exibiu o Dorsálio em áreas de 360, 480 e 720 px físicos, além dos ícones de 19 a 80 px. O quadro de 720 px representa o tamanho previsto para a área de retrato em 4K.
- Na integração, confirme o sumário definitivo em tela cheia, janela estreita e exportação Web. O teste da bancada verificou a renderização da arte nesses tamanhos.
