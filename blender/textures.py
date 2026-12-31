# Lancer : python3 textures.py (demande Pillow et numpy)
# Textures NIVEAU : atlas KayKit repeint avec la palette, papiers peints, page de cahier (sèche → détrempée)
from PIL import Image, ImageDraw, ImageFilter
import numpy as np, random
import os
D=os.path.dirname(os.path.abspath(__file__))+'/'
F=D+'sources/kaykit-meubles/furniturebits_texture.png'
R=D+'sources/kaykit-cuisine/restaurantbits_texture.png'
h=lambda s:np.array([int(s[i:i+2],16) for i in (1,3,5)],float)
WOOD=('#B4623C','#7C3A26'); WOOD2=('#C97A4C','#94492E'); LWOOD=('#F0C489','#D9A05C'); MET=('#9FB3AE','#5C7470'); PAP=('#FBFCF7','#D3DDD6')
LAMP=('#FFD23F','#F2A81E'); ROSE=('#F7B3C1','#E07F95'); COR=('#F2694A','#C23E2C'); INK=('#2B4642','#0E2422'); EAU=('#3E9C8C','#0B5F57'); LIL=('#CDBDF0','#9A83D6'); FEU=('#8CC152','#3F8A3C'); CRE=('#FBE9D2','#E9C9A4')
FA=[[WOOD,WOOD,WOOD,WOOD2,WOOD2,LWOOD,MET,PAP],[LAMP,LAMP,LIL,LIL,PAP,PAP,PAP,COR],[PAP,CRE,INK,PAP,LWOOD,WOOD,FEU,FEU],[MET,INK,INK,INK,PAP,INK,PAP,INK]]
RA=[[INK,INK,MET,MET,PAP,LAMP,WOOD,WOOD],[LIL,COR,EAU,CRE,CRE,LWOOD,LAMP,MET],[FEU,EAU,LAMP,LAMP,COR,ROSE,COR,COR],[EAU,EAU,INK,INK,COR,PAP,COR,PAP]]
def atlas(src,tab,out):
    im=np.array(Image.open(src).convert('RGB').resize((512,512),Image.BILINEAR),float); o=np.zeros_like(im)
    for r in range(4):
        for c in range(8):
            y0,x0=r*128,c*64; l,d=map(h,tab[r][c])
            if r==3:   # rangée de dégradés gris : garder la luminance
                v=1-im[y0:y0+128,x0:x0+64].mean(2)/255
            else: v=np.repeat(np.linspace(0,1,128)[:,None],64,1)
            o[y0:y0+128,x0:x0+64]=l*(1-v[...,None])+d*v[...,None]
    Image.fromarray(o.clip(0,255).astype('uint8')).save(out)
atlas(F,FA,D+'../textures/atlas_meubles.png'); atlas(R,RA,D+'../textures/atlas_cuisine.png')

def tile(name,bg,fn,s=512):
    im=Image.new('RGB',(s*2,s*2),bg); fn(ImageDraw.Draw(im),s*2); im.resize((s,s),Image.LANCZOS).save(D+f'../textures/{name}.png')
def cuisine(d,s):   # carreaux inclinés, deux roses
    n=4;k=s//n
    for i in range(n):
        for j in range(n):
            x,y=i*k+k//2,j*k+k//2; q=k*0.30
            d.polygon([(x,y-q),(x+q,y),(x,y+q),(x-q,y)],fill='#F7B3C1')
            d.polygon([(x,y-q*.42),(x+q*.42,y),(x,y+q*.42),(x-q*.42,y)],fill='#E98BA0')
def biblio(d,s):    # rayures de papier peint
    n=8;k=s//n
    for i in range(n): d.rectangle([i*k,0,i*k+k*0.46,s],fill='#FFDD6B')
def chambre(d,s):   # petits triangles pliés
    n=4;k=s//n
    for i in range(n):
        for j in range(n):
            x,y=i*k+(k//2 if j%2 else 0)+k//4,j*k+k//4; q=k*0.22
            d.polygon([(x,y+1.6*q),(x+q,y),(x+2*q,y+1.6*q)],fill='#D6C9F4' if (i+j)%2 else '#AE97E2')
def grenier(d,s):   # planches
    n=6;k=s/n
    cs=['#D9643A','#E27548','#D46038','#E67D50','#DB6A40','#CF5A34']
    for i in range(n):
        d.rectangle([0,i*k,s,(i+1)*k],fill=cs[i]); d.rectangle([0,i*k,s,i*k+5],fill='#A8432A')
        x=(i*389)%s; d.rectangle([x,i*k,x+6,(i+1)*k],fill='#A8432A')
def carrelage(d,s):
    n=4;k=s//n
    for i in range(n):
        for j in range(n): d.rectangle([i*k,j*k,(i+1)*k,(j+1)*k],fill='#FBFCF7' if (i+j)%2 else '#2B4642')
def parquet(d,s):
    n=8;k=s/n; cs=['#B4623C','#BE6C44','#A95A37','#C4744A']
    for i in range(n):
        off=(i*271)%s
        for q in range(-1,2):
            x=off+q*s; d.rectangle([x,i*k,x+s,(i+1)*k],fill=cs[(i*3+q)%4])
            d.rectangle([x,i*k,x+5,(i+1)*k],fill='#7C3A26')
        d.rectangle([0,i*k,s,i*k+5],fill='#7C3A26')
tile('mur_cuisine','#F49FB0',cuisine); tile('mur_bibliotheque','#F7C531',biblio); tile('mur_chambre','#BBA6E6',chambre); tile('mur_grenier','#DB6A40',grenier); tile('sol_carrelage','#FBFCF7',carrelage); tile('sol_parquet','#B4623C',parquet)

# page de cahier, réglure Seyès
def page(wet,name):
    s=1024; im=Image.new('RGB',(s,s),'#FBFCF7'); d=ImageDraw.Draw(im); g=s/10
    for i in range(41):
        y=i*g/4; main=i%4==0
        d.line([(0,y),(s,y)],fill='#7C74C9' if main else '#C6CDE9',width=7 if main else 3)
    for i in range(11): d.line([(i*g,0),(i*g,s)],fill='#A7A3DB',width=5)
    d.line([(g*2,0),(g*2,s)],fill='#E8506B',width=9)
    # écriture : boucles à l'encre
    random.seed(4)
    for l in (3,4,5,6,7):
        x=g*2.3; y=l*g
        while x<s*(.96 if l<7 else .6):
            w=random.uniform(.35,1.1)*g; pts=[]
            for k in range(int(w/5)):
                t=k*.62; pts.append((x+k*5,y-g*.13-g*.11*np.sin(t)-(g*.2 if random.random()<.06 else 0)))
            d.line(pts,fill='#2B3FA0',width=8,joint='curve'); x+=w+g*.3
    if wet>0:
        a=np.array(im,float)
        for k in range(int(4+wet*18)):   # l'encre coule vers le bas
            a=np.minimum(a,np.roll(a,5,0)*(.90)+255*.10)
        a=np.array(Image.fromarray(a.clip(0,255).astype('uint8')).filter(ImageFilter.GaussianBlur(3+wet*11)),float)
        tint=h('#A9CFC4'); a=a*(1-.52*wet)+tint*(.52*wet)
        im=Image.fromarray(a.clip(0,255).astype('uint8'))
    im.save(D+f'../textures/{name}.png')
for i,w in enumerate((0,.33,.66,1)): page(w,f'papier_{i}')
