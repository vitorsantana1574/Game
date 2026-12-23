"""Refaz as mulheres com o molde corrigido: simula, e só grava depois de cache/<p>.visto existir."""
import subprocess,time,os
C=lambda p:f"cache/{p}.ok"; J=[]
def j(n,c,p,f): J.append(dict(n=n,c=c,p=p,f=f,h=None,ok=False,t=0))
O=["tecnica","jogadora","voltaa","posto2","posto6","posto7","posto8"]
for p in O[:3]: j("s_"+p,f"python3 simula.py {p} && python3 alisa_pano.py {p}",[],C(p))
for p in O[:3]: j("g_"+p,f"python3 grava.py {p}",[C(p),f"cache/{p}.visto"],f"quadros/{p}.ok")
for p in O[3:]: j("s_"+p,f"python3 simula.py {p} && python3 alisa_pano.py {p}",[],C(p)); j("g_"+p,f"python3 grava.py {p}",[C(p)],f"quadros/{p}.ok")
for x in J: x["ok"]=os.path.exists(x["f"])
while not all(x["ok"] for x in J):
    for x in J:
        if x["h"] and x["h"].poll() is not None:
            r=x["h"].returncode; x["h"]=None; b=r==0 and "FIM" in open(f"log_{x['n']}.txt").read(); x["ok"]=b; x["t"]+=not b; print(time.strftime("%H:%M"),x["n"],"ok" if b else "FALHOU",flush=True)
            if b: open(x["f"],"w").close()
    n=sum(1 for x in J if x["h"])
    for x in J:
        if n>=2: break
        if not x["ok"] and not x["h"] and x["t"]<2 and all(os.path.exists(q) for q in x["p"]): x["h"]=subprocess.Popen(x["c"],shell=True,stdout=open(f"log_{x['n']}.txt","w"),stderr=subprocess.STDOUT); n+=1; print(time.strftime("%H:%M"),x["n"],"começou",flush=True)
    time.sleep(3)
print("FILA PRONTA",flush=True)
