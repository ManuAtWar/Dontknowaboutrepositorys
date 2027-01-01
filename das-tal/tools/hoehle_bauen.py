# Baut die Hoehle fuer "Das Tal": Fels als Netz, dazu Karten fuer Boden, Decke und Abstand zur Wand (Blender 5)
# Aufruf: blender -b --factory-startup --python tools/hoehle_bauen.py -- <Zieldatei.bin> [--bild ordner]
# Koordinaten wie in Godot: x rechts, y hoch, z nach hinten; der Eingang liegt bei 0,0, die Hoehle geht nach -z
import bpy, bmesh, sys, math, struct
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree
from mathutils.bvhtree import BVHTree
OUT=sys.argv[sys.argv.index('--')+1]; rng=np.random.default_rng(7)
B=lambda p:Vector((p[0],-p[2],p[1]))
# Wege: (x, z, Boden, halbe Breite, Hoehe)
WEGE=[
 [(0,3,10.0,1.9,2.9),(0,0,10.0,1.8,2.8),(1.2,-5,9.9,1.45,2.5),(2.4,-10,9.6,1.35,2.4),(0.6,-15,9.2,1.4,2.3),(-2,-20,8.8,2.2,3.0),(-4,-26,8.5,6.2,5.2),(-3,-31,8.4,5.2,4.8)],
 [(-3,-31,8.4,3.0,3.6),(1,-37,8.2,1.35,2.3),(5,-42,7.4,1.2,2.2),(8,-46,6.6,1.5,2.5),(12,-51,5.9,2.6,3.6),(19,-60,5.0,9.5,8.5),(23,-66,4.9,9.5,8.8)],
 [(-8,-27,8.5,2.5,3.0),(-14,-28,8.7,1.15,2.0),(-19,-31,9.1,1.2,2.0),(-24,-34,9.3,3.6,3.6)],
 [(24,-72,5.0,4.5,4.5),(23,-79,5.4,1.3,2.2),(20,-84,5.7,1.4,2.3),(18,-90,5.8,4.6,4.0)],
 [(27,-62,4.9,5.0,4.5),(34,-59,5.4,1.6,2.3),(39,-55,5.9,2.8,2.9)]]
WEGE=[[(x,z,y,r+(.6 if r<2.4 else 0),h+(.55 if r<2.4 else .1)) for x,z,y,r,h in w] for w in WEGE] # breit genug fuer Mensch, Baer und Kamera
P=[]
for w in WEGE:
    for a,b in zip(w,w[1:]):
        n=max(2,int(math.dist(a[:2],b[:2])/.7))
        for i in range(n+1):
            u=i/n; s=u*u*(3-2*u); P.append([a[k]+(b[k]-a[k])*(u if k<2 else s) for k in range(5)])
P=np.array(P)
def boden(x,z):
    d=(x[:,None]-P[None,:,0])**2+(z[:,None]-P[None,:,1])**2; w=1/(d/(P[None,:,3]**2)+.02)**3; return (w*P[None,:,2]).sum(1)/w.sum(1)
def noise3(p,f,seed):
    q=p*f+seed*17.3; i=np.floor(q).astype(np.int64); u=q-i; u=u*u*(3-2*u); o=0
    for d in range(8):
        k=np.array([d&1,d>>1&1,d>>2&1]); h=i+k; n=(h[:,0]*374761393+h[:,1]*668265263+h[:,2]*2147483647+seed*144665)&0x7fffffff
        n=((n^(n>>13))*1274126177)&0x7fffffff; o=o+((n^(n>>16))&0xffff)/65535.0*np.prod(np.where(k,u,1-u),axis=1)
    return o
TEICH=(17.0,-68.0,3.6); SCHACHT=(20.5,-61.0); WAND=(18.0,-94.2)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
bm=bmesh.new()
def ei(c,r):
    m=bmesh.ops.create_icosphere(bm,subdivisions=3,radius=1)
    for v in m['verts']: q=v.co; v.co=B((c[0]+q.x*r[0],c[1]+q.y*r[1],c[2]+q.z*r[2]))
for x,z,y,r,h in P: ei((x+rng.uniform(-.12,.12)*r,y+h*.34,z+rng.uniform(-.12,.12)*r),(r,h*.66,r))
for i in range(9): ei((SCHACHT[0]+i*.12,12+i*1.6,SCHACHT[1]),(2.1-.08*i,1.8,1.7-.05*i)) # Schacht zum Himmel
def kasten(a,b):
    v=[bm.verts.new(B((x,y,z))) for x in(a[0],b[0]) for y in(a[1],b[1]) for z in(a[2],b[2])]
    for f in((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)): bm.faces.new([v[i] for i in f])
kasten((WAND[0]-2.9,5.5,WAND[1]),(WAND[0]+2.9,9.0,WAND[1]+3.5)) # die glatte Malwand
bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
me=bpy.data.meshes.new('h'); bm.to_mesh(me); bm.free(); ob=bpy.data.objects.new('h',me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; ob.select_set(True)
def ap(t,**k):
    m=ob.modifiers.new('m',t); [setattr(m,a,b) for a,b in k.items()]; bpy.ops.object.modifier_apply(modifier=m.name)
ap('REMESH',mode='VOXEL',voxel_size=.24); ap('SMOOTH',factor=.5,iterations=3); me=ob.data
n=len(me.vertices); co=np.zeros(n*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); no=np.array([v.normal for v in me.vertices])
g=np.stack([co[:,0],co[:,2],-co[:,1]],1); gn=np.stack([no[:,0],no[:,2],-no[:,1]],1); F=boden(g[:,0],g[:,2])
glatt=1-np.clip((np.abs(g[:,2]-WAND[1])-.5)/.6,0,1)*1.0; glatt=glatt*(np.abs(g[:,0]-WAND[0])<3.0)*(g[:,1]>5.9)
schicht=np.abs(((g[:,1]*1.3+noise3(g,.25,5)*2.2)%1)-.5)*2                                   # Gesteinsschichten
d=(noise3(g,.42,1)-.5)*1.15+(noise3(g,1.1,2)-.5)*.50+(noise3(g,2.4,3)-.5)*.20+(schicht-.5)*.16*(np.abs(gn[:,1])<.7)
g=g+gn*(d*(1-glatt*.96))[:,None]
f=F+(noise3(g,.55,4)-.5)*.22+(noise3(g,1.7,6)-.5)*.07
t=np.hypot(g[:,0]-TEICH[0],(g[:,2]-TEICH[1])*1.25); f-=.75*np.clip(1-(t/TEICH[2])**2,0,1)
g[:,1]=np.where(g[:,1]<f,f,g[:,1])
co=np.stack([g[:,0],-g[:,2],g[:,1]],1); me.vertices.foreach_set('co',co.ravel()); me.update()
tri=sum(len(p.vertices)-2 for p in me.polygons); ap('DECIMATE',ratio=min(1,85000/tri)); me=ob.data
# ---- Tropfsteine
tree=BVHTree.FromObject(ob,bpy.context.evaluated_depsgraph_get()); bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.reverse_faces(bm,faces=bm.faces) # Fels schaut nach innen
def zapfen(x,z,y0,l,r,up):
    pts=9; ring=[]; k=1 if up else -1; ph=rng.uniform(0,6)
    for i in range(pts):
        u=i/(pts-1); rr=max(.012,r*((1-u)**1.25*(1+.16*math.sin(u*19+ph))+.05*(1-u)))*(1.5 if i==0 else 1); ring.append([bm.verts.new(B((x+math.cos(a)*rr*(1+.12*math.sin(3*a+ph))+.03*math.sin(u*4+ph),y0+k*l*u,z+math.sin(a)*rr))) for a in [2*math.pi*j/9 for j in range(9)]])
    for a,b in zip(ring,ring[1:]):
        for j in range(9):
            q=(a[j],a[(j+1)%9],b[(j+1)%9],b[j]); bm.faces.new(q if not up else q[::-1])
STEIN=[]
def oben(x,z,y): h=tree.ray_cast(B((x,y,z)),Vector((0,0,1))); return h[0].z if h[0] else None
frei=lambda x,z:min(math.hypot(x-a[0],z-a[1]) for a in P[::1] if a[3]<3.2) if len(P) else 9
for i in range(520):
    p=P[rng.integers(len(P))]; a=rng.uniform(0,6.28); rr=p[3]*math.sqrt(rng.uniform(0,.95)); x,z=p[0]+math.cos(a)*rr,p[1]+math.sin(a)*rr
    y=float(boden(np.array([x]),np.array([z]))[0]); c=oben(x,z,y+1.2)
    if c is None or z>-3 or math.hypot(x-SCHACHT[0],z-SCHACHT[1])<3 or z<WAND[1]+2.5: continue
    room=c-y
    if room<2.2: continue
    l=min(room-2.05,rng.uniform(.15,.5)+(rng.uniform(0,1)**3)*2.6)
    if l>.1:
        for k in range(rng.integers(1,4)): zapfen(x+rng.normal()*.18*k,z+rng.normal()*.18*k,c+.12,l*(1-.28*k)+.12,.05+l*.085,False)
    big=p[3]>4 and rng.random()<.22 and math.hypot(x-TEICH[0],z-TEICH[1])>4 and math.hypot(x-28,z+69)>3.4
    if big and frei(x,z)>1.9 and rr>p[3]*.45:
        r=rng.uniform(.16,.38); zapfen(x,z,y-.15,rng.uniform(.5,1.9),r,True); STEIN.append((x,z,r*1.2))
bmesh.ops.triangulate(bm,faces=bm.faces); bm.normal_update(); bm.verts.index_update()
V=np.array([(v.co.x,v.co.z,-v.co.y) for v in bm.verts],'f4'); N=np.array([(v.normal.x,v.normal.z,-v.normal.y) for v in bm.verts],'f4'); T=np.array([[v.index for v in f.verts] for f in bm.faces],'i4')[:,::-1]
bm.free()
# ---- Karten
ST=.25; x0,x1,z0,z1=-30.0,46.0,-97.0,5.0; nx,nz=int((x1-x0)/ST)+1,int((z1-z0)/ST)+1; FL=np.zeros((nz,nx),'f4'); CE=np.zeros((nz,nx),'f4'); ok=np.zeros((nz,nx),bool)
xs=x0+np.arange(nx)*ST; zs=z0+np.arange(nz)*ST
for j in range(nz):
    F=boden(xs,np.full(nx,zs[j]))
    for i in range(nx):
        o=B((xs[i],F[i]+1.0,zs[j])); FL[j,i]=F[i]; CE[j,i]=F[i]+.1
        lo=tree.ray_cast(o,Vector((0,0,-1)),6); up=tree.ray_cast(o,Vector((0,0,1)),40)
        if lo[0] and up[0] and False:
            pass
        if lo[0] and up[0]:
            nah=tree.find_nearest(o); innen=(o-nah[0]).dot(nah[1])<0 # Normalen des Rohnetzes zeigen nach aussen
            if innen: FL[j,i]=lo[0].z; CE[j,i]=up[0].z; ok[j,i]=up[0].z-lo[0].z>1.72 and lo[0].z<F[i]+.55
# nur was vom Eingang aus zusammenhaengt
seen=np.zeros_like(ok); st=[(int(round((0-z0)/ST)),int(round((0-x0)/ST)))]; assert ok[st[0]]
while st:
    j,i=st.pop()
    if j<0 or i<0 or j>=nz or i>=nx or seen[j,i] or not ok[j,i]: continue
    seen[j,i]=True; st+=[(j+1,i),(j-1,i),(j,i+1),(j,i-1)]
ok=seen; edge=[(j,i) for j in range(nz) for i in range(nx) if not ok[j,i] and ok[max(0,j-1):j+2,max(0,i-1):i+2].any()]
kd=KDTree(len(edge)); [kd.insert((xs[i],zs[j],0),k) for k,(j,i) in enumerate(edge)]; kd.balance(); D=np.zeros((nz,nx),'f4'); inn=[(j,i) for j in range(nz) for i in range(nx) if ok[j,i]]
for j in range(nz):
    for i in range(nx):
        q=kd.find((xs[i],zs[j],0)); D[j,i]=q[2]-ST*.5 if ok[j,i] else -q[2]
for (n_,p) in {'Halle':(-4,-26),'Grosse Halle':(20,-62),'Malwand':(18,-91),'Kammer':(-24,-34),'Nest':(39,-55)}.items():
    j,i=int(round((p[1]-z0)/ST)),int(round((p[0]-x0)/ST)); print(n_,'frei',bool(ok[j,i]),'Boden %.2f Decke %.2f Abstand %.2f'%(FL[j,i],CE[j,i],D[j,i]))
with open(OUT,'wb') as fh:
    fh.write(struct.pack('<5i4f',len(V),len(T)*3,nx,nz,len(STEIN),x0,z0,ST,0)); [fh.write(a.astype('<f4').tobytes()) for a in(V,N)]; fh.write(T.astype('<i4').tobytes()); [fh.write(a.astype('<f4').tobytes()) for a in(FL,CE,D)]; fh.write(np.array(STEIN,'<f4').tobytes())
print('Punkte',len(V),'Dreiecke',len(T),'begehbar m2',ok.sum()*ST*ST,'Tropfsteine am Boden',len(STEIN))
