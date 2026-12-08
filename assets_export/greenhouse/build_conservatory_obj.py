#!/usr/bin/env python3
"""Create a low-poly Victorian conservatory OBJ kit without Blender dependencies.

Units match Roblox studs. The OBJ is a modeling/import handoff, not yet a Roblox asset.
"""
from __future__ import annotations
import math
from pathlib import Path
from typing import Iterable

ROOT = Path(__file__).resolve().parent

class Mesh:
    def __init__(self, name: str, materials: dict[str, tuple[tuple[float,float,float], float, float]]):
        self.name=name; self.materials=materials; self.vertices=[]; self.faces=[]
    def add_face(self, indices, material):
        self.faces.append((tuple(indices), material))
    def box(self, center, size, material):
        x,y,z=center; sx,sy,sz=(v/2 for v in size)
        base=len(self.vertices)
        self.vertices.extend([(x+dx*sx,y+dy*sy,z+dz*sz) for dx,dy,dz in [
            (-1,-1,-1),(1,-1,-1),(1,1,-1),(-1,1,-1),
            (-1,-1,1),(1,-1,1),(1,1,1),(-1,1,1)]])
        for f in [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
            self.add_face([base+i for i in f], material)
    def beam(self, a, b, width, material, depth=None, sides=8):
        # Beveled octagonal-section architectural bar, aligned between endpoints.
        depth=depth or width
        d=[b[i]-a[i] for i in range(3)]; length=math.sqrt(sum(v*v for v in d))
        if length < 1e-6: return
        d=[v/length for v in d]
        ref=[0,1,0] if abs(d[1])<0.92 else [0,0,1]
        u=[d[1]*ref[2]-d[2]*ref[1],d[2]*ref[0]-d[0]*ref[2],d[0]*ref[1]-d[1]*ref[0]]
        ul=math.sqrt(sum(v*v for v in u)); u=[v/ul for v in u]
        v=[d[1]*u[2]-d[2]*u[1],d[2]*u[0]-d[0]*u[2],d[0]*u[1]-d[1]*u[0]]
        # Clip square corners to make subtle bevel highlights in silhouette.
        profile=[]
        hw=width/2; hd=depth/2; c=0.23
        profile=[(-hw*(1-c),-hd),(hw*(1-c),-hd),(hw,-hd*(1-c)),(hw,hd*(1-c)),
                 (hw*(1-c),hd),(-hw*(1-c),hd),(-hw,hd*(1-c)),(-hw,-hd*(1-c))]
        base=len(self.vertices)
        for endpoint in (a,b):
            for pu,pv in profile:
                self.vertices.append(tuple(endpoint[i]+u[i]*pu+v[i]*pv for i in range(3)))
        self.add_face([base+i for i in reversed(range(sides))],material)
        self.add_face([base+sides+i for i in range(sides)],material)
        for i in range(sides):
            j=(i+1)%sides
            self.add_face([base+i,base+j,base+sides+j,base+sides+i],material)
    def pane(self, corners, material):
        base=len(self.vertices); self.vertices.extend(corners)
        self.add_face([base,base+1,base+2,base+3],material)
    def write(self, path: Path):
        mtl=path.with_suffix('.mtl')
        with mtl.open('w',encoding='utf-8') as f:
            f.write('# Procedural conservatory handoff materials\n')
            for name,(rgb,metallic,roughness) in self.materials.items():
                f.write(f'newmtl {name}\nKd {rgb[0]:.5f} {rgb[1]:.5f} {rgb[2]:.5f}\n')
                f.write(f'Ks {max(0.04, metallic):.4f} {max(0.04, metallic):.4f} {max(0.04, metallic):.4f}\nNs {max(8, (1-roughness)*96):.2f}\n')
                f.write('d 0.42\n' if name=='glass' else 'd 1.0\n')
                f.write('illum 2\n')
        triangles=0
        with path.open('w',encoding='utf-8') as f:
            f.write(f'mtllib {mtl.name}\no {self.name}\n')
            for v in self.vertices: f.write('v %.6f %.6f %.6f\n'%v)
            active=None
            for face,material in self.faces:
                if material!=active: f.write(f'usemtl {material}\n'); active=material
                f.write('f '+' '.join(str(i+1) for i in face)+'\n'); triangles+=len(face)-2
        print(f'{path.name}: {len(self.vertices)} vertices, {triangles} triangles, {path.stat().st_size:,} bytes')
        return triangles

IRON=(0.08,0.13,0.11); BRASS=(0.84,0.66,0.31); STONE=(0.48,0.52,0.55); GLASS=(0.62,0.84,0.93)
FRAME_MATS={'iron_deep':(IRON,0.72,0.28),'warm_brass':(BRASS,0.68,0.24),'ivory_stone':(STONE,0.12,0.62)}
GLASS_MATS={'glass':(GLASS,0.08,0.18)}
frame=Mesh('Conservatory_Frame',FRAME_MATS)
glass=Mesh('Conservatory_Glazing',GLASS_MATS)
W,D=48.0,24.0; EX=W/2; EZ=D/2; EAVE=9.5; RIDGE=13.7; BASE=0.7

# Stone plinth: thin perimeter curb sections, leaving the entry path open.
for x in (-18,-6,6,18):
    frame.box((x,0.32,-EZ),(11.6,0.64,0.75),'ivory_stone')
    frame.box((x,0.32,EZ),(11.6,0.64,0.75),'ivory_stone')
for z in (-8,0,8):
    frame.box((-EX,0.32,z),(0.75,0.64,7.6),'ivory_stone')
    frame.box((EX,0.32,z),(0.75,0.64,7.6),'ivory_stone')

# Main posts and eaves. Front/back center posts are omitted at the doorway.
for x in (-23,-8,8,23):
    for z in (-EZ,EZ):
        if abs(x)<8 and z==-EZ: continue
        frame.beam((x,BASE,z),(x,EAVE,z),0.72,'iron_deep')
        frame.box((x,BASE+0.38,z),(1.15,0.55,1.15),'ivory_stone')
        frame.beam((x,EAVE-0.24,z),(x,EAVE+0.14,z),0.9,'warm_brass',depth=0.9)
# Longitudinal eaves, ridge, and brass crest
for z in (-EZ,EZ): frame.beam((-EX,EAVE, z),(EX,EAVE,z),0.62,'iron_deep')
frame.beam((-EX,RIDGE,0),(EX,RIDGE,0),0.78,'iron_deep')
frame.beam((-EX,RIDGE+0.48,0),(EX,RIDGE+0.48,0),0.20,'warm_brass',depth=0.20)
for x in (-22,0,22):
    frame.beam((x,RIDGE+0.42,0),(x,RIDGE+1.25,0),0.38,'warm_brass')

# Curved roof ribs, faceted in small segments. Each tube gets a beveled cross-section.
SEGMENTS=10
RIB_X=(-22,-7.5,7.5,22)
def arch(zsign,t):
    a=t*math.pi/2
    return (0,EAVE+(RIDGE-EAVE)*math.sin(a),zsign*EZ*math.cos(a))
for x in RIB_X:
    for side in (-1,1):
        for i in range(SEGMENTS):
            a=arch(side,i/SEGMENTS); b=arch(side,(i+1)/SEGMENTS)
            frame.beam((x,a[1],a[2]),(x,b[1],b[2]),0.34,'iron_deep',depth=0.34)
# Continuous longitudinal purlins follow the arch on both slopes.
for side in (-1,1):
    for t in (0.22,0.48,0.74,1.0):
        p=arch(side,t)
        frame.beam((-EX,p[1],p[2]),(EX,p[1],p[2]),0.22,'iron_deep',depth=0.22)
# Side-wall mullions in the outer two bays; preserve a wide clear central aisle on both long sides.
for side in (-1,1):
    for x in (-23,-20,-17,-14,14,17,20,23):
        frame.beam((x,BASE,side*(EZ-0.18)),(x,EAVE-0.15,side*(EZ-0.18)),0.20,'iron_deep')
    for y in (3.0,6.1):
        frame.beam((-23,y,side*(EZ-0.18)),(-14,y,side*(EZ-0.18)),0.18,'warm_brass',depth=0.18)
        frame.beam((14,y,side*(EZ-0.18)),(23,y,side*(EZ-0.18)),0.18,'warm_brass',depth=0.18)
# Front/back gable frameworks and door frame, with a high, open-feeling entrance.
for z in (-EZ,EZ):
    for x in (-22,-14,-7,7,14,22):
        top=EAVE+(RIDGE-EAVE)*(1-abs(x)/EX)
        if z==-EZ and abs(x)<7: continue
        frame.beam((x,BASE,z),(x,top-0.18,z),0.20,'iron_deep')
    for y in (3.0,6.0):
        frame.beam((-23,y,z),(23,y,z),0.18,'warm_brass',depth=0.18)
    # Door jambs and header centered on front face.
    if z==-EZ:
        for x in (-3.2,3.2): frame.beam((x,BASE,z),(x,7.1,z),0.42,'warm_brass',depth=0.42)
        frame.beam((-3.2,7.1,z),(3.2,7.1,z),0.42,'warm_brass',depth=0.42)
# Door crest and small corner braces; asymmetry is subtle and kept out of traversal space.
for z in (-EZ,EZ):
    for x in (-22,22):
        frame.beam((x,BASE+0.9,z),(x+(-1 if x>0 else 1)*1.1,BASE+2.0,z),0.20,'warm_brass')

# Roof glazing: individual panes between arch stations and across six x bays.
XBINS=(-24,-16,-8,0,8,16,24)
for side in (-1,1):
    for xi in range(len(XBINS)-1):
        x0,x1=XBINS[xi],XBINS[xi+1]
        for i in range(SEGMENTS):
            a=arch(side,i/SEGMENTS); b=arch(side,(i+1)/SEGMENTS)
            inset=0.07
            glass.pane([(x0+inset,a[1],a[2]),(x1-inset,a[1],a[2]),
                        (x1-inset,b[1],b[2]),(x0+inset,b[1],b[2])],'glass')
# Side glazing only in outer bays to match existing walkway openings.
for side in (-1,1):
    z=side*(EZ-0.08)
    for x0,x1 in ((-22,-14),(14,22)):
        for y0,y1 in ((1.0,4.9),(5.05,8.9)):
            glass.pane([(x0+0.10,y0,z),(x1-0.10,y0,z),(x1-0.10,y1,z),(x0+0.10,y1,z)],'glass')
# End wall panes above the door and on both sides, leaving a clear doorway.
for z in (-EZ+0.08,EZ-0.08):
    for x0,x1 in ((-22,-3.45),(3.45,22)):
        for y0,y1 in ((1.0,6.9),): glass.pane([(x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z)],'glass')
    # upper gable panels divided into strips, following the sloped outline
    for x0,x1 in ((-22,-14),(-14,-7),(-7,0),(0,7),(7,14),(14,22)):
        y0=EAVE+(RIDGE-EAVE)*(1-abs(x0)/EX)
        y1=EAVE+(RIDGE-EAVE)*(1-abs(x1)/EX)
        glass.pane([(x0,EAVE,z),(x1,EAVE,z),(x1,y1,z),(x0,y0,z)],'glass')

tri_frame=frame.write(ROOT/'Conservatory_Frame.obj')
tri_glass=glass.write(ROOT/'Conservatory_Glazing.obj')
assert tri_frame < 10000, f'Frame triangle budget exceeded: {tri_frame}'
assert tri_glass < 3000, f'Glazing triangle budget exceeded: {tri_glass}'
print(f'Triangle budgets OK: frame={tri_frame}, glazing={tri_glass}, combined={tri_frame+tri_glass}')
