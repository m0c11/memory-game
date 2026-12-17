"""Build the original vector artwork offline. Run from the project root, then raster.gd."""
from math import degrees, sin, cos
from pathlib import Path
import random
import re

out = Path('art/atlas')
elements = []
add = elements.append

def start(w, h, top, bottom):
    elements.clear()
    random.seed(734)
    add(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs><linearGradient id="wash" x1="0%" y1="0%" x2="0%" y2="100%"><stop stop-color="#{top}" offset="0"/><stop stop-color="#{bottom}" offset="1"/></linearGradient></defs><rect width="{w}" height="{h}" fill="url(#wash)"/>')

def finish(name):
    (out/(name+'.svg')).write_text(''.join(elements)+'</svg>')

def box(x,y,w,h,c,r=0,a=1):
    add(f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" rx="{r}" fill="#{c}" opacity="{a}"/>')

def dot(x,y,r,c,a=1):
    add(f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="#{c}" opacity="{a}"/>')

def shape(d,c,a=1):
    add(f'<path d="{d}" fill="#{c}" opacity="{a}"/>')

def line(d,c,w,a=1):
    add(f'<path d="{d}" fill="none" stroke="#{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{a}"/>')

def fir(x,y,h,dark,light):
    add(f'<g transform="translate({x:.1f} {y:.1f}) scale({h/20:.3f})">')
    box(-1,-5,2,6,dark)
    shape('M0 -21 L-4 -14 H-2 L-6 -8 H-3 L-8 -2 Q0 1 8 -2 L3 -8 H6 L2 -14 H4Z',dark)
    shape('M0 -21 L-4 -14 H-2 L-6 -8 H-3 L-8 -2 L0 -4Z',light)
    add('</g>')

def cabin(x,y,w,h,roof,wall):
    add(f'<g transform="translate({x} {y}) scale({w/100} {h/64})">')
    box(-50,-22,105,63,'092b32',5,0.38)
    box(-46,-6,92,38,wall)
    box(-46,-6,92,14,'1b2935',0,0.4)
    for u in (-37,22):
        box(u,11,15,13,'633c34')
        box(u+1,12,13,10,'ffdb89')
        box(u+7,12,1,10,'ad6040')
    box(-8,9,16,23,'383331')
    box(-11,30,22,4,'fde2ab')
    box(25,-36,8,15,'914f3e')
    shape('M-42 -30H42L52 4H-52Z',roof)
    for i in range(-4,5):
        line(f'M{i*9} -27 L{i*11} 2','331b35',1,0.35)
    line('M-42 -30H42 M-51 4H51','ffe3ae',2)
    add('</g>')

def postcard(k):
    colors = [('2e2145','d57858'),('388099','ffcd82'),('112143','519891'),('263765','d18488')]
    start(280,136,*colors[k])
    if k==0:
        for i in (0,1):
            add(f'<g transform="translate({280*i} 0) scale({1-2*i} 1)">')
            shape('M0 0 H89 Q58 62 32 73 Q53 102 48 136 H0Z','8b284a')
            shape('M0 0 H54 Q48 50 21 73 Q39 100 30 136 H0Z','591d40')
            shape('M22 0 L158 136 H258 L40 0Z','ffe3ae',0.17)
            add('</g>')
        line('M126 85V41L168 33V75','ffe9ac',5)
        line('M126 49L168 41','ffe9ac',3)
        dot(117,86,10,'ffe9ac')
        dot(159,76,10,'ffe9ac')
        for i in range(20): dot(i*15,136,random.randint(9,18),'281e38')
    else:
        if k!=1:
            for _ in range(55): dot(random.randrange(280),random.randrange(74),random.choice([0.6,1,1.3]),'fff1ba')
        dot(188,41,20,'ffe1a0' if k==1 else 'fff4cc')
        if k==2: dot(196,33,18,'233e57')
        shape('M0 77Q35 40 95 71Q170 12 280 84V136H0Z','3b696c')
        shape('M0 85Q150 112 280 58V136H0Z','183e48')
        if k==3:
            for i in range(13):
                y=random.randrange(50,87)
                box(i*23,y,22,92,'223447')
                for j in range(6): box(i*23+4+9*(j%2),y+5+10*(j//2),4,5,random.choice(['ffda8b','375065']))
            box(0,115,280,21,'99b9c9')
            box(55,73,170,59,'744057')
            box(65,84,150,24,'ffe4a9')
            for i in range(12): dot(74+i*12,95,3,'b35557')
            for i in range(3): box(103+26*i,109,22,22,'142b41')
            for _ in range(65): dot(random.randrange(280),random.randrange(136),1.2,'fffcef')
        else:
            for i in range(19): fir(i*16,100,random.randint(18,53),'14404a','23605d')
            shape('M0 109L280 92V136H0Z','609674' if k==1 else '275c59')
            shape('M130 106L141 106L184 136H132Z','fbc98d',0.75)
            cabin(135,81,91,54,'c15c3e' if k==1 else '3f6990','b57753')
            for x in (4,32,57,224,255,276): fir(x,133,random.randint(55,109),'102e3b','1a4c4a')
            if k==1:
                line('M58 25Q65 23 70 30Q77 23 83 25 M92 39Q97 37 102 43Q107 38 114 39','264754',2)
    finish('chapter'+str(k))

def nodes(name):
    s=Path('scenes/venevitino/'+name+'.tscn').read_text()
    for block in s.split('[node name="')[1:]:
        if 'parent="."' not in block.splitlines()[0]: continue
        def v(key,default):
            match=re.search(key+r' = Vector3\((.*?)\)',block)
            return list(map(float,match.group(1).split(','))) if match else default
        x,_,y=v('position',[0]*3)
        sx,_,sy=v('scale',[1]*3)
        yield block.split('"')[0],x,y,sx,sy,-v('rotation',[0]*3)[1]

def map_art(night):
    start(864,648,*(['244950','315f57'] if night else ['93bb83','c6c677']))
    olive='507456' if night else '769f65'
    for _ in range(240):
        dot(random.randrange(864),random.randrange(648),random.randint(8,76),olive,0.14)
    for i in range(1600):
        x,y=random.randrange(864),random.randrange(648)
        line(f'M{x} {y}l2 -3m1 4l3 -2','fff6bd',1,0.18)
    if night:
        # Plan transform matches the X/Z ground plane used by the live markers.
        X=lambda x:184+x*2.52
        Y=lambda y:20+y*2.52
        box(0,0,188,648,'d9bb7b')
        box(0,0,181,648,'2a627e')
        for i in range(90):
            x,y=random.randrange(135),random.randrange(648)
            line(f'M{x} {y}q5 4 10 0t10 0t10 0','a1ddd8',1.8,0.35)
        line('M172 0V648','88cebb',2,0.8)
        border='M184 47 L483 133 L611 280 L620 603 L338 591 M298 591 H184'
        line(border,'173d43',5)
        line(border,'b29869',2)
        paths=list(nodes('paths'))
        for col,width in [('5c614b',13),('d1ac79',9)]:
            for _,x,y,sx,sy,r in paths:
                u,v=-sin(r)*sy*5.04,cos(r)*sy*5.04
                line(f'M{X(x)-u:.2f} {Y(y)-v:.2f}l{2*u:.2f} {2*v:.2f}',col,width)
        box(150,Y(89)-5,48,10,'dcb07a')
        for i in range(6): box(153+i*7,Y(89)-5,1,10,'734940')
        for name,x,y,sx,sy,rot in list(nodes('public_spaces'))+list(nodes('east_cabins'))+list(nodes('west_cabins')):
            if name.endswith('Surface'):
                box(X(x)-13,Y(y)-24,26,48,'409486')
                line(f'M{X(x)-12} {Y(y)}h24v22h-24v-44h24v22','e9d39c',1)
            if name.startswith(('Building','Cabin','Bathhouse')) or name.endswith('Shelter'):
                small=name.startswith('Cabin')
                w,h=(5,7) if small else (7.5,4.7)
                if name.endswith('Shelter'): w,h=6,8
                add(f'<g transform="translate({X(x)} {Y(y)}) rotate({degrees(rot)}) scale({w*sx*2.52} {h*sy*2.52})">')
                box(-0.49,-0.41,1.09,1.06,'082634')
                box(-0.5,-0.5,1,1,'c88460' if small else '59849a')
                box(-0.5,0,1,0.49,'874b42' if small else '385568')
                box(-0.5,-0.05,1,0.07,'ffe6ae')
                box(-0.33,0.45,0.23,0.12,'ffce72')
                add('</g>')
        box(X(156)-16,Y(127)-16,32,32,'1d3948',4)
        box(X(156)-13,Y(127)-13,26,26,'3c90a3',3)
        box(X(74)-19,Y(159)-12,38,24,'788580',2)
        for i in range(5): box(X(74)-15+i*7,Y(159)-10,1,12,'e6cb99')
    else:
        line('M310 596H29V37H832V596H363','6c7651',6)
        line('M310 596H29V37H832V596H363','ffe3a2',2)
        roads='M339 54V596 M169 181H483 M169 363H483 M170 536H338 M336 572H703 M339 454H668'
        line(roads,'9e9d67',37)
        line(roads,'edce91',31)
        box(297,394,86,76,'edce91',14)
        for x in [166,454]:
            for y in [113,298]:
                cabin(x,y,146,86,'436f7a','dba761')
        cabin(161,472,128,88,'914e39','ae6a46')
        cabin(657,390,115,77,'488699','8abaaf')
        cabin(700,513,88,68,'aa5941','e4c594')
        for x in (294,372):
            for y in (414,445): box(x,y,21,6,'945636',2)
    # Woodland clusters, kept clear of structures and paths.
    for _ in range(650):
        x,y=random.randrange(864),random.randrange(648)
        if night:
            if x<198 or not (y<0.293*x-20 or x>640 or (y>625 and x>373) or (x<332 and 470<y<558) or (x>457 and y<120)): continue
        elif not (x<75 or (x>749 or x>560 and y<310) or y<31 or y>620 and abs(x-345)>95 or (104<x<278 or 400<x<524) and 214<y<257 or 400<x<613 and 485<y<542): continue
        fir(x,y,random.randrange(14,39),*random.choice([('153841','2a5b56'),('143746','28726a')] if night else [('265957','52815e'),('387160','669654')]))
    # Printed compass rose and fine double rule.
    dot(799,66,35,'102f3c',0.92)
    for ang in range(0,360,90):
        add(f'<g transform="translate(799 66) rotate({ang})">')
        shape('M0 -30L6 -6L0 0Z','f08459' if ang==0 else 'ffe2a0')
        shape('M0 -30L-6 -6L0 0Z','b95c43' if ang==0 else 'b0986c')
        add('</g>')
    dot(799,66,4,'ffeec9')
    line('M5 5H859V643H5Z','fff1c3',1.5,0.78)
    finish('night' if night else 'summer')

for k in range(4): postcard(k)
for night in (False,True): map_art(night)
