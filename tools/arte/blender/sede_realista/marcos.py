"""Pontos faciais (478) dos 18 retratos da carreira. Roda no Python 3.11 com mediapipe 0.10.14."""
import mediapipe as mp, numpy as np, sys
from PIL import Image
P='/home/claude/game/assets/sprites/pessoas/'
fm=mp.solutions.face_mesh.FaceMesh(static_image_mode=True,refine_landmarks=True,min_detection_confidence=.3)
S={}
for g in ('masculinos','femininos'):
    im=Image.open(P+f'corpos_{g}.webp').convert('RGB'); n=im.width/3
    for k in range(9):
        c=im.crop((round(k%3*n),round(k//3*n),round((k%3+1)*n),round((k//3+1)*n))).resize((1272,1272),Image.LANCZOS)
        r=fm.process(np.asarray(c)); c.save(f'/home/claude/real/ret_{g[0]}{k}.png')
        if r.multi_face_landmarks: S[f'{g[0]}{k}']=np.array([[p.x,p.y,p.z] for p in r.multi_face_landmarks[0].landmark])*1272
        else: print('sem rosto',g,k)
np.savez('/home/claude/real/marcos.npz',**S); print(len(S))
