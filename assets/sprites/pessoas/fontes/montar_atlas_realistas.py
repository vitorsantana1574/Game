"""Empacota os retratos, as máscaras RGB e as peças com transparência já recortadas."""
import argparse
from pathlib import Path

from PIL import Image


QUADRO_CORPO = 414
PASSO_CORPO = 424
PASSO_PECA = 368
MARGEM_PECA = 4
PECAS = (
    "cabelo_curto", "cabelo_degrade", "cabelo_topete", "cabelo_cacheado", "cabelo_crespo",
    "cabelo_black", "cabelo_longo_preso", "cabelo_longo_solto", "cabelo_raspado",
    "barba_rala", "barba_cavanhaque", "barba_cheia", "oculos_redondo", "oculos_retangular",
)


def atlas_corpos(origem, destino, prefixo, primeiro, sem_perda):
    atlas = Image.new("RGB", (PASSO_CORPO * 3, PASSO_CORPO * 3))
    margem = (PASSO_CORPO - QUADRO_CORPO) // 2
    for indice in range(9):
        with Image.open(origem / f"{prefixo}{primeiro + indice}.png") as arquivo:
            quadro = arquivo.convert("RGB")
        if quadro.size != (QUADRO_CORPO, QUADRO_CORPO):
            raise ValueError(f"Tamanho inválido em {prefixo}{primeiro + indice}")
        x = indice % 3 * PASSO_CORPO + margem
        y = indice // 3 * PASSO_CORPO + margem
        atlas.paste(quadro, (x, y))
        for inicio, caixa in (
            ((x - margem, y), (0, 0, 1, QUADRO_CORPO)),
            ((x + QUADRO_CORPO, y), (QUADRO_CORPO - 1, 0, QUADRO_CORPO, QUADRO_CORPO)),
            ((x, y - margem), (0, 0, QUADRO_CORPO, 1)),
            ((x, y + QUADRO_CORPO), (0, QUADRO_CORPO - 1, QUADRO_CORPO, QUADRO_CORPO)),
        ):
            borda = quadro.crop(caixa)
            largura = margem if borda.width == 1 else borda.width
            altura = margem if borda.height == 1 else borda.height
            atlas.paste(borda.resize((largura, altura)), inicio)
    atlas.save(destino, "WEBP", lossless=sem_perda, quality=92, method=6)


def atlas_pecas(origem, destino):
    atlas = Image.new("RGBA", (PASSO_PECA * 4, PASSO_PECA * 4))
    for indice, nome in enumerate(PECAS):
        with Image.open(origem / f"{nome}.png") as arquivo:
            peca = arquivo.convert("RGBA")
        esperado = (345, 345) if indice < 9 else (250, 250) if indice < 12 else (360, 132)
        if peca.size != esperado:
            raise ValueError(f"Tamanho inválido em {nome}: {peca.size}, esperado {esperado}")
        atlas.paste(peca, (indice % 4 * PASSO_PECA + MARGEM_PECA, indice // 4 * PASSO_PECA + MARGEM_PECA))
    atlas.save(destino, "WEBP", quality=93, method=6)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("quadros", type=Path)
    parser.add_argument("destino", type=Path)
    args = parser.parse_args()
    args.destino.mkdir(parents=True, exist_ok=True)
    # A ordem de cada grupo é altura e porte, como no componente de retrato.
    for sexo, primeiro in (("femininos", 0), ("masculinos", 9)):
        atlas_corpos(args.quadros, args.destino / f"corpos_{sexo}.webp", "corpo", primeiro, False)
        atlas_corpos(args.quadros, args.destino / f"mascaras_{sexo}.webp", "mascara", primeiro, True)
    atlas_pecas(args.quadros, args.destino / "pecas_realistas.webp")
