"""Reúne os renders 240 × 240 do Blender nos atlas que o Godot carrega."""
import argparse
from pathlib import Path

from PIL import Image


CELULA = 240
BIOTIPOS = [f"{altura}_{porte}" for altura in ("baixo", "medio", "alto")
            for porte in ("magro", "medio", "forte")]
PECAS = [
    "cabelo_raspado", "cabelo_curto", "cabelo_degrade", "cabelo_topete",
    "cabelo_cacheado", "cabelo_crespo", "cabelo_black",
    "cabelo_longo_preso", "cabelo_longo_solto",
    "barba_rala", "barba_cavanhaque", "barba_cheia",
    "oculos_redondo", "oculos_retangular",
]


def atlas(origem, destino, blocos, colunas, sem_perda=False, mascara=False):
    linhas = (len(blocos) + colunas - 1) // colunas
    quadro = Image.new("RGBA", (colunas * CELULA, linhas * CELULA))
    for indice, nome in enumerate(blocos):
        render = Image.open(origem / f"{nome}.png").convert("RGBA")
        if render.size != (CELULA, CELULA):
            raise ValueError(f"{nome}: esperado {CELULA} × {CELULA}, veio {render.size}")
        if mascara:
            alpha = render.getchannel("A")
            render = Image.new("RGBA", render.size, (255, 255, 255, 0))
            render.putalpha(alpha)
        quadro.paste(render, (indice % colunas * CELULA, indice // colunas * CELULA))
    quadro.save(destino, "WEBP", lossless=sem_perda, quality=86, method=6)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("renders", type=Path)
    parser.add_argument("destino", type=Path)
    args = parser.parse_args()
    args.destino.mkdir(parents=True, exist_ok=True)
    atlas(args.renders, args.destino / "corpos.webp", ["corpo_" + id for id in BIOTIPOS], 3)
    atlas(args.renders, args.destino / "tons.webp", ["pele_" + id for id in BIOTIPOS], 3, sem_perda=True, mascara=True)
    atlas(args.renders, args.destino / "acessorios.webp", PECAS, 4)
