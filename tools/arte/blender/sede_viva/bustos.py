"""Folhas de retratos: rostos (círculos) e bustos (ficha), 5 titulares lado a lado."""
import cv2, numpy as np
from PIL import Image
C = "/home/claude/sede/cru"; W = "/home/claude/sede/web"
L = [Image.open(f"{C}/retrato{i}.png") for i in range(5)]; n = L[0].width
b = Image.new("RGBA", (5 * 500, 500)); r = Image.new("RGBA", (5 * 240, 240))
for i, m in enumerate(L):
    b.paste(m.resize((500, 500), Image.LANCZOS), (i * 500, 0))
    x0, y0, w = int(n * .23), int(n * .02), int(n * .50); r.paste(m.crop((x0, y0, x0 + w, y0 + w)).resize((240, 240), Image.LANCZOS), (i * 240, 0))
b.save(f"{W}/bustos.webp", quality=90, method=6); r.save(f"{W}/rostos.webp", quality=90, method=6)
