# Base visual da interface

Etapa 3 do [roteiro de interface](../planejamento/prompt_gpt_interface.md), com tema azul na Liga e acento verde na sede. A Liga mantém a composição atual até a reforma da etapa 5.

- `ui/temas/estilo.gd` reúne paleta, escala tipográfica e componentes. A sede e a Liga usam a mesma base. A moldura metálica da premiação é um WebP pré-renderizado no Blender.
- `ui/temas/movimento.gd` reúne as transições, a cascata de linhas e a contagem do saldo. As opções permitem reduzir e ajustar a velocidade das animações.
- `ui/componentes/audio_interface.gd` reúne efeitos e vinhetas. As opções guardam os três volumes em `user://preferencias_apresentacao.cfg`.
- Créditos em `assets/CREDITOS.md` e `audio/CREDITOS.md`.

## Validação

Godot 4.7.2 em Compatibility. A suíte de lógica passou em 593 verificações, a da Liga em 362 e a da base visual em 15 por resolução. O menu da exportação Web abriu no Chromium em WebGL 2 a 1280 × 720. O pacote Web sem threads ficou em cerca de 54,5 MB sem compactação HTTP, com 14,7 MB de dados e 39,5 MB no WebAssembly.

[Capturas da sede, da Liga e das opções](capturas/base_visual.webp). Colunas de 1920 × 1080 e 1280 × 720, na ordem esquerda e direita. Para gravar os PNGs completos, passe a pasta de saída depois de `--`.

```sh
godot --path . --rendering-method gl_compatibility --resolution 1920x1080 -s res://ui/testes/fluxo_base_visual.gd -- /tmp/capturas
```
