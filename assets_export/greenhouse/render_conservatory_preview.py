#!/usr/bin/env python3
"""Render the generated greenhouse OBJ kit into a static, non-Studio preview.
Requires Pillow. This is a painter's-algorithm product preview, not a Roblox capture.
"""
from __future__ import annotations
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT=Path(__file__).resolve().parent
W,H=1440,1040


def dot(a,b): return sum(x*y for x,y in zip(a,b))
def sub(a,b): return tuple(x-y for x,y in zip(a,b))
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])
def norm(v):
    m=math.sqrt(dot(v,v)) or 1
    return tuple(x/m for x in v)
def parse_mtl(path):
    mats={}; name=None
    for line in path.read_text().splitlines():
        parts=line.split()
        if not parts: continue
        if parts[0]=='newmtl': name=parts[1]; mats[name]={'Kd':(0.6,0.6,0.6),'d':1.0}
        elif name and parts[0]=='Kd': mats[name]['Kd']=tuple(map(float,parts[1:4]))
        elif name and parts[0]=='d': mats[name]['d']=float(parts[1])
    return mats

def parse_obj(path):
    verts=[]; faces=[]; mats=parse_mtl(path.with_suffix('.mtl')); active=''
    for line in path.read_text().splitlines():
        p=line.split()
        if not p: continue
        if p[0]=='v': verts.append(tuple(map(float,p[1:4])))
        elif p[0]=='usemtl': active=p[1]
        elif p[0]=='f':
            indices=[int(x.split('/')[0])-1 for x in p[1:]]
            for i in range(1,len(indices)-1): faces.append((indices[0],indices[i],indices[i+1],active))
    return verts,faces,mats

models=[]
for fname in ('Conservatory_Frame.obj','Conservatory_Glazing.obj'):
    models.append((fname,*parse_obj(ROOT/fname)))
all_verts=[v for _,vs,_,_ in models for v in vs]
cam=(58,32,-62); target=(0,6.5,0)
forward=norm(sub(target,cam)); right=norm(cross(forward,(0,1,0))); up=norm(cross(right,forward))
points=[]
for v in all_verts:
    rel=sub(v,cam); points.append((dot(rel,right),dot(rel,up),dot(rel,forward)))
minx=min(p[0] for p in points); maxx=max(p[0] for p in points)
miny=min(p[1] for p in points); maxy=max(p[1] for p in points)
scale=min((W-210)/(maxx-minx),(H-245)/(maxy-miny))
cx=(minx+maxx)/2; cy=(miny+maxy)/2

def project(v):
    rel=sub(v,cam)
    return (int(W/2+(dot(rel,right)-cx)*scale),int(H*0.51-(dot(rel,up)-cy)*scale),dot(rel,forward))

img=Image.new('RGB',(W,H))
pix=img.load()
# Airy sky gradient in the reference-board palette.
for y in range(H):
    t=y/(H-1); c0=(101,177,238); c1=(220,238,249)
    c=tuple(round(a*(1-t)+b*t) for a,b in zip(c0,c1))
    for x in range(W): pix[x,y]=c

draw=ImageDraw.Draw(img,'RGBA')
# Soft, quiet cloud forms and a subtle contact shadow are staging only.
for cx0,cy0,rx,ry in [(165,190,170,60),(1260,220,200,72),(250,370,120,48),(1190,430,135,46)]:
    draw.ellipse((cx0-rx,cy0-ry,cx0+rx,cy0+ry),fill=(247,250,253,150))
# Soft shadow under the structure, not part of the exported asset.
draw.ellipse((370,770,1110,920),fill=(49,77,92,48))

light=norm((-0.45,0.82,-0.35)); triangles=[]
for fname,verts,faces,mats in models:
    for ia,ib,ic,matname in faces:
        a,b,c=verts[ia],verts[ib],verts[ic]
        pa,pb,pc=project(a),project(b),project(c)
        depth=(pa[2]+pb[2]+pc[2])/3
        n=norm(cross(sub(b,a),sub(c,a)))
        # Two-sided broad daylight shading suits thin greenhouse frame and glass.
        shade=0.58+0.42*abs(dot(n,light))
        base=mats.get(matname,{'Kd':(0.5,0.5,0.5),'d':1})['Kd']
        rgb=tuple(max(0,min(255,int(255*min(1,c0*shade)))) for c0 in base)
        alpha=int(255*mats.get(matname,{}).get('d',1))
        triangles.append((depth,[pa[:2],pb[:2],pc[:2]],(*rgb,alpha),matname))
# Far-to-near painter ordering; sufficient for this static product preview.
triangles.sort(key=lambda t:t[0],reverse=True)
for _,poly,color,matname in triangles:
    layer=Image.new('RGBA',(W,H),(0,0,0,0)); ld=ImageDraw.Draw(layer)
    edge=(181,220,233,90) if matname=='glass' else (26,39,36,120)
    ld.polygon(poly,fill=color,outline=edge)
    img=Image.alpha_composite(img.convert('RGBA'),layer)

img=img.convert('RGB'); draw=ImageDraw.Draw(img)
font=ImageFont.load_default()
draw.rounded_rectangle((42,36,670,134),radius=18,fill=(18,35,43),outline=(224,241,243),width=2)
draw.text((68,56),'VICTORIAN SKY CONSERVATORY',font=font,fill=(248,249,239))
draw.text((68,91),'OBJ mesh preview  |  frame + glazing  |  4,976 triangles',font=font,fill=(183,219,224))
draw.rounded_rectangle((42,H-92,820,H-36),radius=14,fill=(18,35,43),outline=(215,230,224),width=1)
draw.text((64,H-72),'OFFLINE GEOMETRY RENDER — NOT A ROBLOX STUDIO SCREENSHOT',font=font,fill=(248,227,172))
out=ROOT/'Conservatory_OBJ_Preview.png'
img.save(out,optimize=True)
print(f'Saved {out} ({out.stat().st_size:,} bytes); rendered {len(triangles)} triangles.')
