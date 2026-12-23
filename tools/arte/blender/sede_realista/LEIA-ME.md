# Sede com personagens realistas

Aprovada em 23/12 e em uso no jogo (`assets/sprites/sede/viva/`, tocada por `ui/componentes/cena_sede.gd`). São 10 corpos de jogador e 2 de técnico.

Os caminhos dos scripts apontam para `/home/claude/real` e `/home/claude/sede` (sala da pasta `sede_viva`). Copie a pasta para lá ou crie atalhos. Os arquivos de `dados/` ficam na raiz da pasta de trabalho, menos `proj.npy`, que fica em `cache/`.

## De onde vem cada coisa

- **Corpo:** MakeHuman (extensão MPFB 2 no Blender), recursos CC0.
- **Rosto:** retratos do próprio jogo (`assets/sprites/pessoas/corpos_*.webp`).
- **Movimento:** CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), clipes 16_16, 79_41, 113_15 e 86_15. Livre para usar em produto vendido; não se pode revender os dados em si. Pôr nos créditos: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Cabelo, roupa e sala:** feitos aqui, por código.

## Ordem

1. `cab1.py`, `marcos.py`, `marcos2.py` (Python 3.11 com mediapipe), `ajusta.py`, `pele.py`, `repouso.py`: rosto de cada pessoa a partir do retrato e pose de repouso.
2. `fila.py`: faz o resto em ordem, dois trabalhos por vez, e continua de onde parou. Por dentro, para cada papel de `quem.json`:
   - `simula.py <papel>`: movimento (`papeis.py`, `volta.py`, com as emendas de `suaviza.py`) e tecido;
   - `alisa_pano.py <papel>`: tira estalos e pontas esticadas do pano;
   - `grava.py <papel>`: quadros em três grupos de luz mais a máscara de pele e cabelo, 4096 × 2304, cerca de 4,5 s cada em 2 núcleos.
3. `clube_real.py`, `camera.py`: máscara do clube e matriz da câmera.
4. `pacote.py objetos <papel>...`, `fundos.py`, `indice.py`: páginas, sala vazia e `fitas.json`, direto na pasta do jogo.

Papéis: `jogador` e `jogadora` (joga, levanta, café, conversa), `volta` e `voltaa` (volta ao computador), `tecnico` e `tecnica`, `posto0` a `posto8` (só sentados).

## Formato das fitas

- Páginas de até 2048 × 640. `_cor`: cor sem luz e, na transparência, o recorte. `_luz`: sol, lâmpadas e LEDs em R, G e B e, na transparência, a máscara (1 pele, 0,5 resto, 0 cabelo).
- `fitas.json`: por quadro, página, x, y, largura, altura, posição na cena e ponto da cabeça; por corpo, sexo, tons de base e quais fitas ele tem; mais os pontos da sala.
- O recorte usa a malha projetada na câmera: sem isso, a camisa escura do técnico some contra a parede escura.
- Quem está sentado pode trocar de cadeira: o jogo desloca o recorte pela diferença entre `cadeiras`.

## Para acrescentar um corpo

Ponha a pessoa em `elenco.json` (retrato, corpo, cabelo), dê um papel a ela em `quem.json`, rode a fila e os passos 4. O jogo passa a usá-la sozinho; se o cabelo for novo, inclua em `CORPOS` de `cena_sede.gd`.

## Roupa e cabelo das mulheres (23/12)

- O quadril das mulheres é mais largo que o ombro. O molde da camiseta (`pessoa.py`, função `roupa`) confundia o lado do quadril com o braço e cortava o tecido ali: a camiseta voava ao andar. Corrigido.
- Nas mulheres, antebraço e mão ficam **fora** da simulação, porque prendiam a barra. `alisa_pano.py` (`afasta`, `barra`) faz o pano ceder ao braço depois e tira as pontas da barra.
- Cabelo preso: a linha (`LINHA_F` em `cabelos.py`) desce na têmpora e contorna a orelha.
- Antes de gravar uma pessoa nova, rode `prova_modelo.py <id>` (rosto e roupa em repouso, 3 minutos) e olhe a simulação andando. `fila_mulheres.py` só grava depois que existir `cache/<papel>.visto`.
