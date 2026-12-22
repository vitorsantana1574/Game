import mediapipe as mp, numpy as np
from PIL import Image, ImageDraw
fm=mp.solutions.face_mesh.FaceMesh(static_image_mode=True,refine_landmarks=True,min_detection_confidence=.2)
S={}
for n in 'mf':
    i=Image.open(f'cab_{n}.png').convert('RGB'); r=fm.process(np.asarray(i)); print(n, bool(r.multi_face_landmarks))
    if r.multi_face_landmarks:
        L=np.array([[p.x,p.y,p.z] for p in r.multi_face_landmarks[0].landmark])*1000; S[n]=L; d=ImageDraw.Draw(i)
        for x,y,_ in L: d.ellipse((x-2,y-2,x+2,y+2),fill=(0,255,80))
    i.save(f'/tmp/mk_{n}.png')
np.savez('marcos_base.npz',**S)
