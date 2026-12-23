"""Sala vazia em três luzes, brilho em volta das luzes e o índice final (fitas.json)."""
import numpy as np, cv2, json, os, glob
from PIL import Image
import pacote as p
from pacote import *
if __name__ == "__main__":
    al = np.clip(vz["alfa"].astype(np.float32), 0, 1); cl = cv2.imread(f"{Q}/clube.png", 0); nit = lambda x: cv2.addWeighted(x.astype(np.float32), 1.35, cv2.GaussianBlur(x.astype(np.float32), (0, 0), 1.2), -.35, 0)
    Image.fromarray(np.dstack([u8(nit(cod(V["dia"]))), u8(al)])).save(f"{PASTA}/fundo_dia.webp", quality=97, alpha_quality=95, exact=True, method=6)
    Image.fromarray(np.dstack([u8(nit(cod(V["quente"]))), cl])).save(f"{PASTA}/fundo_quente.webp", quality=97, alpha_quality=95, exact=True, method=6); Image.fromarray(u8(nit(cod(V["led"])))).save(f"{PASTA}/fundo_led.webp", quality=97, method=6)
    B = []
    for k, peso in (("dia", .16), ("quente", .8), ("led", 1.25)):
        x = cv2.resize(np.minimum(V[k], 4).mean(-1), (512, 288), interpolation=cv2.INTER_AREA); B.append(sum(cv2.GaussianBlur(x, (0, 0), s) * (.085 - .012 * i) for i, s in enumerate((1.7, 4.2, 10.5))) * peso)
    Image.fromarray(u8(cod(np.dstack(B)))).save(f"{PASTA}/brilho.webp", quality=95, method=6); print("fundos", [os.path.getsize(f"{PASTA}/{f}.webp") // 1024 for f in ("fundo_dia", "fundo_quente", "fundo_led", "brilho")])
