"""Bake the patrol uniform, head and torch to one opaque glTF primitive. Python + NumPy.
Coordinates in mm, +Y up, +Z forward. Scene rotates the finished model by pi.
"""
import json
import struct
from pathlib import Path
import numpy as np

vertices, colors, triangles = [], [], []
ink, leather, navy, blue, trim = '182338','263148','233453','3c5880','7798b1'
white, amber, coral, skin, hair = 'e9e4ce','f3ac4e','d94a36','dd9065','39212a'


def unit(v):
    return v / np.maximum(1e-10, np.linalg.norm(v, axis=-1, keepdims=True))


def loft(color, rows, n=10, axis=(0, 1, 0), power=1):
    """Section = height, horizontal/depth radii, centre X/Z, baked light."""
    y = unit(np.array(axis))
    x = unit(np.cross(y, [0, 0, 1] if abs(y[2]) < .95 else [0, -1, 0]))
    z = np.cross(x, y)
    rgb = (np.array(list(bytes.fromhex(color))) / 255.)
    first = len(vertices)
    for i, (h, w, d, cx, cz, light) in enumerate(rows):
        for j in range(n):
            angle = (j+.5)*2*np.pi/n
            a, b = np.sin(angle), np.cos(angle)
            pos = x*w*np.sign(a)*abs(a)**power + z*d*np.sign(b)*abs(b)**power
            vertices.append([cx,h,cz]+pos)
            colors.append(rgb * light * (.91 + .09*b - .05*a))
            u = first+i*n+j
            v = first+i*n+(j+1)%n
            if i:
                triangles.extend([(u-n,v-n,u), (v-n,v,u)])
    for start, sign in [(first,-1),(first+(len(rows)-1)*n,1)]:
        for i in range(1,n-1):
            triangles.append((start,start+i+(sign<0),start+i+(sign>0)))


def oval(c, pos, size, n=7, rings=4):
    x,y,z = pos
    w,h,d = size
    loft(c, [(y+h*np.sin(t), w*np.cos(t), d*np.cos(t), x,z,1+.24*np.sin(t))
             for t in np.linspace(-1.39,1.39,rings)],n)


def tube(c, a, b, r, end=None, n=5):
    axis = np.subtract(b,a)
    end = r if end is None else end
    loft(c,[(a[1],r,r,a[0],a[2],.83),(b[1],end,end,b[0],b[2],1)],n,axis)


def patch(c, center, size):
    x,y,z = center
    w,h,d = size
    loft(c, [(y+i*h,w*1.41,d*1.41,x,z,1+i*.15) for i in [-1,1]],4)


# Fitted track jacket with a ribbed waistband, storm collar and zip.
loft(blue,[(796,169,117,0,0,.49),(844,183,122,0,0,.72),(868,202,135,0,2,1),
           (925,182,117,0,0,.74),(1050,174,113,0,0,.94),(1190,203,133,0,4,1),
           (1280,222,116,0,0,1.16),(1337,192,103,0,0,1.28),(1373,88,84,0,0,.64)],16,power=.77)
loft(navy,[(789,173,117,0,0,.71),(837,181,125,0,0,1)],14,power=.8)
loft(navy,[(1310,119,124,0,0,.7),(1400,103,108,0,-13,1.2),(1417,94,99,0,-14,1.1)],14)
loft(skin,[(1340,66,74,0,0,.3),(1500,65,68,0,0,.74)])
for y,z,h,d in [(798,121,868,140),(868,140,935,121),(935,121,1050,117),
                (1050,117,1190,140),(1190,140,1310,119),(1310,119,1400,95)]:
    tube(ink,(0,y,z),(0,h,d),6)
patch(amber,(0,1314,127),(6,15,4))
for s in (-1,1):
    x=122*s
    # Trouser leg, knee pleat, rolled ankle and trainer.
    loft(leather,[(88,55,61,x,-s*44,.53),(153,56,66,x,-s*44,1),(182,63,76,x,-s*44,1.2),
                  (209,55,67,x,-s*44,.81),(349,67,81,x,-s*35,.96),(437,69,77,x,13-s*35,.75),
                  (476,75,84,x,17-s*30,1.18),(520,73,80,x,13-s*27,.93),
                  (739,87,107,s*92,0,.88),(858,88,100,s*86,0,.52)],10)
    z=-s*44
    loft(ink,[(20,66,130,x,z+47,.6),(60,66,133,x,z+47,1),(85,60,115,x,z+32,1.35),
              (128,58,77,x,z-4,.98),(149,60,71,x,z-4,.73)],10,power=.62)
    loft('b5bbb8',[(2,66,135,x,z+48,.58),(30,69,139,x,z+48,1.2)],10,power=.62)
    for i in range(3):
        tube(trim,(x-33,90+i*11,z+128-i*17),(x+33,90+i*11,z+128-i*17),5)
    tube(ink,(148*s,993,75),(72*s,879,130),10)
    tube(trim,(146*s,997,80),(70*s,883,136),4)
    # Bent sleeve, contrast piping, reflective bands.
    wrist=890 if s>0 else 787
    forward=140 if s>0 else 53
    loft(blue,[(wrist,56,60,324*s,forward,.58),(wrist+55,67,74,322*s,forward-16,1.08),
               (wrist+85,58,70,315*s,forward-29,.76),(1040,72,78,288*s,-6,.92),
               (1065,76,80,282*s,-13,.82),(1101,71,79,274*s,-9,1.04),
               (1254,84,97,225*s,0,1.14),(1315,75,86,206*s,0,1.23),
               (1344,46,61,195*s,0,1.31)],10)
    for h,c in [(1152,amber),(1183,white)]:
        loft(c,[(h,83,93,260*s,-5,1),(h+18,84,93,254*s,-5,1.2)],10)
    loft(navy,[(wrist-10,53,60,325*s,forward,.76),(wrist+27,62,70,323*s,forward-6,1)],10)
    # Lanyard and shoulder seams.
    tube(coral,(s*95,1399,40),(s*77,1290,115),9)
    tube(coral,(s*77,1290,115),(s*50,1180,142),9)
    tube(coral,(s*50,1180,142),(0,1068,138),9)
    tube(trim,(s*106,1359,31),(s*237,1312,78),6)
patch(ink,(0,1029,141),(49,60,7))
patch(white,(0,1029,150),(43,53,3))
patch(coral,(0,1067,155),(43,15,2))
patch(blue,(-19,1025,155),(14,19,2))
for y in [1017,1032]:
    patch(trim,(17,y,155),(15,4,2))
# Thumb and fingers wrapped around a torch aligned with the existing spotlight.
oval(skin,(-325,738,64),(44,75,41))
oval(skin,(-295,747,92),(18,41,20))
oval(skin,(333,853,153),(56,55,66))
tube(ink,(340,874,51),(340,846,229),33,37,10)
for i in range(4):
    oval(skin,(359,837,112+i*25),(33,33,16),7,4)
oval(skin,(304,878,176),(21,26,48))
for c,z,h,r,r2 in [(ink,208,60,36,65),(amber,252,11,59,61),(leather,263,18,65,65),
                    (white,281,3,54,54),('fff5be',284,2,34,34)]:
    tube(c,(340,878-.16*z,z),(340,878-.16*(z+h),z+h),r,r2,12)

# Cheekbones, jaw and swept hair under a short-brimmed cap.
loft('e69c71',[(1416,36,40,0,55,.63),(1435,62,72,0,38,.96),(1477,89,99,0,19,.98),
               (1523,105,107,0,15,1.09),(1560,103,105,0,13,.83),(1605,104,107,0,9,.71),
               (1667,88,91,0,6,.58),(1696,47,51,0,6,.5)],18,power=.86)
oval(hair,(0,1580,-42),(115,123,95),12,7)
for s in (-1,1):
    oval(skin,(s*106,1528,5),(21,36,21))
    oval('b4604a',(s*113,1527,18),(10,22,10))
    oval(hair,(s*97,1588,35),(16,63,37))
    oval('f6dfc5',(s*41,1547,113),(23,10,7))
    oval('30202a',(s*39,1547,120),(9,10,5))
    tube(hair,(s*17,1571,120),(s*58,1577,105),6,5)
    tube(hair,(s*58,1577,105),(s*72,1570,94),5,2)
    tube('7c3d38',(0,1476,122),(s*33,1479,114),3,2)
loft(skin,[(1500,15,11,0,122,.78),(1511,16,19,0,126,1.17),(1566,8,7,0,114,.89)],8)
loft(ink,[(1601,118,134,0,-6,.83),(1641,123,141,0,-8,1.1),
          (1696,112,118,0,-14,1.35),(1725,69,72,0,-16,1.45),(1730,25,30,0,-14,1.25)],14)
oval(navy,(0,1607,120),(126,12,89),14,4)
oval(amber,(0,1661,127),(24,24,7),10)
tube(amber,(0,1730,-14),(0,1736,-14),13)


def export(path):
    v=np.array(vertices)/1000
    f=np.array(triangles)
    a,b,c=v[f].transpose(1,0,2)
    normals=np.zeros_like(v)
    for ix in f.T:
        np.add.at(normals,ix,unit(np.cross(b-a,c-a)))
    blob=bytearray()
    views, accessors=[], []
    for data,kind in [(v,'VEC3'),(unit(normals),'VEC3'),(np.column_stack((np.clip(colors,0,1),np.ones(len(colors)))),'VEC4'),(f.flatten(),'SCALAR')]:
        indices=kind=='SCALAR'
        raw=np.array(data,dtype='<u2' if indices else '<f4').tobytes()
        accessors.append(dict(bufferView=len(views),componentType=5123 if indices else 5126,
                              count=len(data),type=kind))
        views.append(dict(buffer=0,byteOffset=len(blob),byteLength=len(raw)))
        blob.extend(raw)
    accessors[0].update(min=v.min(0).tolist(),max=v.max(0).tolist())
    prim=dict(attributes=dict(POSITION=0,NORMAL=1,COLOR_0=2),indices=3,material=0)
    doc=dict(asset=dict(version='2.0'),scene=0,scenes=[dict(nodes=[0])],
             nodes=[dict(name='Patrol',mesh=0)],meshes=[dict(primitives=[prim])],
             materials=[dict(name='Uniform',pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=0,roughnessFactor=.93))],
             accessors=accessors,bufferViews=views,buffers=[dict(byteLength=len(blob))])
    data=json.dumps(doc).encode()
    data+=b' '*(-len(data)%4)
    blob.extend(b'\0'*(-len(blob)%4))
    path.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(data)+len(blob),len(data),b'JSON')
                     +data+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
    print(path,len(f),'triangles')


if __name__=='__main__':
    export(Path(__file__).resolve().parents[2]/'assets/optimized/patrol.glb')
