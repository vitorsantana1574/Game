# Sede com personagens realistas (teste de 22/12)

Teste do novo estilo dos personagens: cinco jogadores e o técnico, com Caju levantando, andando até a copa, tomando café, sentando na mesa e conversando com o técnico. **Em aprovação.** Nada disto entra em `assets/` antes do sim do dono do projeto.

Os caminhos dos scripts apontam para `/home/claude/real` e `/home/claude/sede` (sala da pasta `sede_viva`). Copie a pasta para lá ou crie atalhos. Os arquivos de `dados/` ficam na raiz da pasta de trabalho, menos `proj.npy`, que fica em `cache/`.

## De onde vem cada coisa

- **Corpo:** MakeHuman (extensão MPFB 2 no Blender), recursos CC0.
- **Rosto:** retratos do próprio jogo (`assets/sprites/pessoas/corpos_*.webp`).
- **Movimento:** CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), clipes 16_16, 79_41, 113_15 e 86_15. Livre para usar em produto vendido; não se pode revender os dados em si. Pôr nos créditos: "The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217."
- **Cabelo, roupa e sala:** feitos aqui, por código.

## Ordem

1. `cab1.py`, `marcos.py`, `marcos2.py` (Python 3.11 com mediapipe), `ajusta.py`, `pele.py`: rosto de cada pessoa a partir do retrato.
2. `simula.py <papel>`: movimento e tecido, para `jogador`, `tecnico` e `posto0` a `posto3`.
3. `grava.py vazio`, `grava.py extras`, `grava.py <papel>`: quadros em três grupos de luz, cerca de 3 s cada em 2 núcleos (1.316 quadros).
4. `clube_real.py`, `camera.py`, `fundos.py`, `pacote.py`: máscara do clube, matriz da câmera, fundos e fitas de quadros.
5. `bustos_real.py`, `faz_busto.py`: retratos da ficha.
6. `construir_real.py local`: monta a maquete de `maquete/`.

## Formato das fitas

Cada quadro é recortado justo e guardado em páginas de até 2048 × 1024. `_cor` traz a cor e, na transparência, o recorte; `_luz` traz dia, lâmpadas e LED em R, G e B. O `fitas.json` diz, por quadro: página, x, y, largura, altura, posição na cena e ponto da cabeça. O recorte usa a malha projetada na câmera: sem isso, a camisa escura do técnico some contra a parede escura.

Tamanho do teste: 16 MB para o conjunto todo (jogador 8 MB, técnico 5,3 MB, cada posto 0,5 MB).
