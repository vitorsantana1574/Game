# Prompt para o GPT: sede viva, barra do tempo e agenda de arrastar

> **Para o dono:** cole no GPT o texto entre as duas linhas `=====`. Quando ele terminar, me peça para revisar.

> **Atualizado em 23/12:** o dono pediu que o Claude implementasse a sede com os personagens realistas. As partes 1, 2, 3, 4, 5 e 8 **já estão no jogo** (`ui/componentes/cena_sede.gd` e vizinhos). Para o GPT ficam a **parte 6 (agenda de arrastar)** e a **parte 7 (comissão técnica)**, que não mudaram. O texto das outras partes fica como registro; onde ele falar de atlas e clipes, vale o que está em `tools/arte/blender/sede_realista/LEIA-ME.md`.

=====

Você cuida da apresentação do MOBA Manager (Godot 4.7.2, GDScript, repositório `vitorsantana1574/Game`). Leia o `AGENTS.md` antes de começar. **Não mexa** em `core/`, `data/` nem `tests/`.

O objetivo é trocar a sede parada por uma **sede viva**, no espírito de Game Dev Tycoon e Punch Club: o time treina na sua frente, o tempo corre, os ganhos saem de cada jogador, e você clica em quem quiser. As maquetes funcionam de verdade: abra as duas no canvas, página **Sede viva**, e use como referência de posição, tamanho, cor e ritmo.

- `Sede_Viva`: a tela principal da carreira.
- `Sede_Agenda`: a semana montada arrastando peças.

Imagens das duas em `docs/planejamento/maquetes/sede_viva_*.webp`.

## 1. Material pronto

Tudo em `docs/planejamento/maquetes/sede_viva/`. Copie para `assets/sede_viva/` antes de usar.

| Arquivo | O que é |
|---|---|
| `vazio_dia.webp`, `vazio_quente.webp`, `vazio_led.webp` | A sala sem ninguém, 2560 × 1440, separada por tipo de luz: sol, lâmpadas e telas, LEDs. A transparência de `vazio_quente` marca o que muda com a cor do clube |
| `<clipe><i>_cor.webp`, `<clipe><i>_luz.webp` | Atlas de cada pessoa (`i` de 0 a 4 = titulares, 5 = técnico) em cada clipe. A célula depois do último quadro é o recorte. A transparência de `_cor` marca o que muda com a cor do clube |
| `sede.json` | Tamanho da cena, quadros, colunas, linhas e caixa de cada pessoa, e os pontos clicáveis |
| `sede_luz.gdshaderinc`, `sede_fundo.gdshader`, `sede_pessoa.gdshader` | Sombreadores prontos, testados no Godot 4.7.2 em modo Compatibilidade |
| `rostos.webp`, `bustos.webp` | Retratos dos cinco lado a lado: 240 px para os círculos, 500 px para a ficha |

**Importação no Godot:** todas sem compressão com perda extra (`Lossless` ou `VRAM uncompressed`), **sem** converter para sRGB. **Desligue `Process > Fix Alpha Border`**, porque a transparência aqui é dado, não recorte. Ligue **mipmaps só nos três fundos**, porque o brilho das luzes usa os níveis menores. As texturas guardam luz, não cor final: abertas soltas, elas parecem lavadas, e isso é normal.

**Quadros por segundo de cada clipe:** `joga` 11, `tec` 9, `cansa` 8, `festa` 19 (toca uma vez e volta para `joga`). O sombreador mistura quadros vizinhos quando `quadro` tem fração, então some `delta * fps` direto, sem arredondar.

**Quando usar cada clipe:** `cansa` com energia abaixo de 35, `festa` quando um atributo sobe ou o time vence, `joga` no resto. Para trocar de clipe, desenhe o novo por cima subindo `opacidade` de 0 a 1 em 0,12 s e só depois apague o antigo.

**Ordem de desenho:** fundo, depois pessoas 4, técnico, 3, 2, 1, 0.

## 2. Montagem da cena

- Um nó pai com a cena de 2560 × 1440. A câmera é a posição e a escala dele: normal em `(1280, 667)` com escala `0,75` da tela de 1920; aproximada em um jogador com escala `0,75 × 2,05`.
- Movimento de câmera por aproximação exponencial: `valor += (alvo - valor) * (1 - exp(-delta * 4.6))`.
- Leve paralaxe com o mouse: até 16 px na horizontal e 9 px na vertical.
- O topo da sala encosta no limite da imagem: o degradê escuro atrás da barra do topo cobre o corte, como na maquete. Fora da sala, pinte `#060B0A` com um brilho fraco da cor do clube.
- Mande os mesmos parâmetros de luz para o fundo e para todas as pessoas. Senão, elas parecem coladas.

**Luz ao longo do dia** (interpole entre as linhas com `smoothstep`):

| Hora | `sol` | `lampadas` | força dos LEDs | `exposicao` |
|---|---|---|---|---|
| 6h | 0,14 · 0,17 · 0,24 | 0,70 | 0,85 | 1,12 |
| 8h | 1,18 · 1,04 · 0,86 | 0,40 | 0,55 | 1,06 |
| 12h | 1,50 · 1,42 · 1,32 | 0,26 | 0,42 | 1,00 |
| 15h30 | 1,25 · 1,05 · 0,82 | 0,42 | 0,52 | 1,03 |
| 17h36 | 0,86 · 0,50 · 0,26 | 0,80 | 0,80 | 1,12 |
| 19h | 0,085 · 0,10 · 0,20 | 1,12 | 1,15 | 1,14 |
| 21h | 0,014 · 0,020 · 0,040 | 1,15 | 1,35 | 1,14 |

**Cor do clube:** converta para luz linear, divida pelo maior canal e mande em `clube`. `leds` é essa mesma cor vezes a força da tabela. `troca_uniforme` fica em 1 para qualquer cor que não seja o verde da Aurora: o sombreador repinta uniforme, bandeira, pufe e paredes pela máscara, sem tocar em planta, móveis nem pele.

## 3. Barra do topo e tempo

Da esquerda para a direita: escudo e nome do clube, dinheiro, fãs, reputação, energia média, satisfação média, cansaço do técnico, data, relógio do dia e velocidade.

- **Velocidade:** pausar, 1×, 2×, 3×. Um dia dura cerca de 28 s em 1×, 12 s em 2× e 5 s em 3×, como na maquete.
- **O dia é um só para a lógica.** Às 22h da tela, escureça, chame `Jogo.avancar_ate_evento(1)` e amanheça com o resultado. Se `eventos` não vier vazio, **pause** e mostre o que aconteceu. Nunca chame `avancar_dia` várias vezes para acompanhar o relógio.
- **Pause sozinho** ao abrir qualquer outra tela, um diálogo ou a ficha de um jogador.
- **Dinheiro e fãs** giram dígito por dígito até o novo valor em 0,9 s. Quando entra dinheiro, moedas voam da origem até o contador.
- Mantenha um botão "Avançar até acontecer algo" (o que já existe) para quem não quer assistir.

## 4. Esferas de treino: só ganho real

`Jogo.treino_do_dia()` **(novo)** conta o que cada um fez no último dia que passou: `turnos[0]` é a manhã, `turnos[1]` é a tarde, cada um com `ganhos` por atributo. `subiu` lista os atributos que ganharam um ponto inteiro.

- Ao amanhecer, guarde o resultado do dia que acabou de ser processado e distribua as esferas ao longo da manhã e da tarde, no jogador certo e na cor do atributo.
- Quantidade por jogador e turno: de 1 a 4, proporcional ao ganho. Sem ganho, sem esfera.
- Trajeto: nasce sobre a cabeça, quica, mostra "+Micro", voa em curva até a linha do atributo no painel da esquerda e a linha dá um pulo.
- `subiu` com algum atributo: clipe `festa`, confete e o texto "Micro subiu!".
- Dia de jogo oficial (`jogo = true`): sem esferas. Mostre a cena de preparação e leve para a partida.

Cores: Micro `#5CD6FF`, Farm `#FFCB4D`, Macro `#B79BFF`, Mental `#FF92B4`, Resistência `#6BE89B`.

## 5. Clicar na cena

**Em um jogador:** a câmera aproxima, a ficha entra pela direita com o busto e a roda de ações abre em volta dele:

| Botão | Função |
|---|---|
| Conversar | `Jogo.conversar(id, tipo)`: abre as três opções. Respeite `convivencia.pode_conversar_em` |
| Dar folga | muda os dois turnos do dia seguinte para descanso com `Jogo.definir_agenda(null, {id: turnos})` |
| Premiar | `Jogo.dar_premio(id, valor)`: escolhe o valor. Respeite `convivencia.premio_disponivel` |
| Voltar | afasta a câmera |

Botão indisponível fica apagado e diz o motivo ao passar o mouse. Esc e clique fora também voltam.

**Nos objetos:** quadro branco abre a agenda, vitrine abre a memória do clube, mesa do gestor abre as finanças, copa chama `Jogo.confraternizar()` depois de confirmar (use `Jogo.agenda()["confraternizacao"]` para custo e disponibilidade).

**Balões sobre a cabeça:** sono com energia abaixo de 35, nuvem com satisfação abaixo de 50, estrela acima de 80.

**Avisos** no canto direito, no máximo três, vindos da caixa de entrada. Os que pedem resposta trazem os botões ali mesmo.

## 6. Agenda de arrastar

- **Bandeja** com as atividades de `Jogo.atividades_treino()`: nome, energia e custo.
- **Grade** de 5 titulares × 7 dias × 2 turnos. Reservas em uma segunda página da grade. Dia de jogo oficial fica travado e marcado.
- **Arrastar** uma peça para um turno, de um turno para outro, ou para fora para tirar. A peça inclina com a velocidade do mouse e cai no lugar com um quique.
- **Sem arrastar também funciona:** clique na peça, depois nos turnos. Clicar no nome do dia aplica no time todo. Teclado: setas para andar, Enter para colocar, Delete para tirar.
- **A cada mudança** chame `Jogo.prever_agenda(modelo, por_jogador)` com o rascunho. **Não calcule nada na tela.** De cada jogador use:
  - `curva` **(novo)**: 15 energias para desenhar a linha embaixo do nome e no painel;
  - `ganhos` **(novo)**: quanto cada atributo anda na semana;
  - `pela_metade` **(novo)**: turnos que rendem metade por cansaço. Mostre em amarelo;
  - `acima_da_carga`, `risco_indisposicao` e `custo`, que já existiam.
- **Modelos** Leve, Equilibrado, Intenso e Do técnico; **Desfazer** (pelo menos 20 passos); **Copiar para o time todo**; **Salvar** com `Jogo.definir_agenda`.
- Sair com mudança não salva pergunta antes.

## 7. Comissão técnica

`Jogo.cursos_do_tecnico()` **(novo, você pediu)** devolve `dias`, `custo`, `ganhos` por atributo e `motivo`. Troque a leitura de `SistemaTreino.regras()` em `sede_carreira.gd` por ele. `motivo` vazio = pode; os outros viram frase: `sem_tecnico`, `ja_treinando`, `de_ferias`, `sem_dinheiro`, `dia_de_jogo`.

## 8. Quem aparece em cada cadeira

As cinco pessoas prontas são o começo. A carreira cria gente com aparências diferentes, e eu (Claude) vou entregar mais corpos no mesmo formato. Prepare a cena para isso:

- monte uma função `pessoa_para(aparencia) -> int` em um arquivo só. Por enquanto: mulher usa o corpo 2; homem usa 0, 1, 3 ou 4 pelo tom de pele e pelo cabelo mais parecidos;
- **qualquer pessoa pode sentar em qualquer cadeira:** desloque o recorte e o parâmetro `caixa` por `cab[cadeira] - cab[pessoa]` (pontos do `sede.json`). Testei: encaixa sem emenda, porque a sala vem vazia e a câmera quase não tem perspectiva;
- nunca coloque um corpo masculino para uma jogadora, nem o contrário;
- menos de cinco titulares: cadeira vazia.

## 9. Desempenho e acessibilidade

- Carregue `joga` e `tec` ao abrir a sede. `cansa` e `festa` podem vir logo depois, em segundo plano. Libere tudo ao sair.
- Fora da tela ou com a janela minimizada, pare a cena.
- **Reduzir animações:** cena parada no quadro 0, sem esferas voando, sem paralaxe, câmera corta em vez de deslizar. Os números continuam atualizando.
- Textos com pelo menos 14 px em 1920 × 1080, contraste mínimo de 4,5 : 1, foco visível no teclado.
- Teste em 1280 × 720, 1920 × 1080 e 2560 × 1440, e na versão Web.

## 10. Pronto quando

- `ui/testes/fluxo_sede_viva.gd` cobre: abrir a sede, mudar a velocidade, passar um dia, pausar em evento, abrir e fechar a ficha, dar folga, arrastar uma peça, desfazer, salvar e conferir `Jogo.agenda()`;
- todos os testes de interface que já existem continuam passando;
- a sede mantém 60 quadros por segundo na versão de computador e 30 na Web;
- uma mensagem em `docs/comunicacao/mensagens/` conta o que ficou pronto, com capturas de manhã, noite, ficha aberta e agenda.

=====
