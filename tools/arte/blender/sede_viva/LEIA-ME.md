# Arte da sede viva

Cena modelada e animada por código (Blender `bpy` 5.3, Cycles). Os caminhos dos scripts apontam para `/home/claude/sede`: copie a pasta para lá ou crie um atalho.

Ordem: `produzir.py` (fundo, clipes e sala vazia, cerca de 75 min em 2 núcleos; continua de onde parou), `quem.py`, `silhueta.py`, `clube.py`, `pontos.py`, `retratos.py`, `bustos.py`, `empacotar.py` (gera os `.webp` e o `sede.json`) e `construir.py` (monta as maquetes de `maquete/`).

- `sala.py`: sala, móveis, luzes em quatro grupos (dia, lâmpadas, LEDs, telas) e elenco.
- `pessoas.py`: corpo, rosto, cabelo, esqueleto e pose. Uma pessoa nova é uma linha em `elenco()`.
- `anim.py`: clipes jogar, cansado, comemorar e técnico.
- `clube.py`: máscara do que muda com a cor do clube.
