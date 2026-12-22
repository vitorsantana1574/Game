import numpy as np, cv2
from PIL import Image
from pacote import *
al = np.clip(vz["alfa"].astype(np.float32), 0, 1); cl = cv2.imread(f"{Q}/clube.png", 0); print(V["dia"].shape, cl.shape)
Image.fromarray(np.dstack([u8(cod(V["dia"])), u8(al)])).save(f"{W}/fundo_dia.webp", quality=93, alpha_quality=95, exact=True, method=6)
Image.fromarray(np.dstack([u8(cod(V["quente"])), cl])).save(f"{W}/fundo_quente.webp", quality=93, alpha_quality=90, exact=True, method=6); Image.fromarray(u8(cod(V["led"]))).save(f"{W}/fundo_led.webp", quality=93, method=6)
