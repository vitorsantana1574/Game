
from PIL import Image
L=[Image.open(f"/home/claude/real/busto_{n}.png") for n in ("alpha","bento","lume","peds","caju")]; b=Image.new("RGBA",(2500,500))
for i,m in enumerate(L): b.paste(m.resize((500,500),Image.LANCZOS),(i*500,0))
b.save("/home/claude/real/web/bustos.webp",quality=90,method=6)
