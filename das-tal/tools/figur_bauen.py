# Baut den Menschen fuer "Das Tal": MakeHuman-Koerper (CC0) + eigenes Fellkleid, Haare, Bart
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
OUT=sys.argv[sys.argv.index('--')+1]; TEX=OUT+'/fig'
import importlib
base=[m for m in sys.modules if m.endswith('.mpfb')][0]
HS=importlib.import_module(base+'.services.humanservice').HumanService
ES=importlib.import_module(base+'.services.exportservice').ExportService
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
info=HS._create_default_human_info_dict()
info.update(name='mensch',rig='game_engine',eyes='low-poly/low-poly.mhclo',eyebrows='eyebrow009/eyebrow009.mhclo',eyelashes='eyelashes01/eyelashes01.mhclo')
info['phenotype'].update(gender=1.0,age=0.58,muscle=0.74,weight=0.29,proportions=0.62,height=0.44,race=dict(asian=0.0,caucasian=0.0,african=1.0))
T=lambda n,v:info['targets'].append(dict(target=n,value=v))
T('eyebrows-trans-forward',.45); T('forehead-trans-backward',.25); T('nose-scale-horiz-incr',.25); T('chin-width-incr',.25)
for s in 'lr': T(s+'-cheek-bones-incr',.45); T(s+'-cheek-volume-decr',.35)
st=HS.get_default_deserialization_settings(); st.update(subdiv_levels=0)
body=HS.deserialize_from_dict(info,st)
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
ES.bake_modifiers_remove_helpers(body,bake_masks=True,bake_subdiv=False,remove_helpers=True,also_proxy=False)
if body.data.shape_keys: 
    bpy.context.view_layer.objects.active=body; bpy.ops.object.shape_key_remove(all=True,apply_mix=True)
print('OBJ',[(o.name,o.type,len(o.data.vertices) if o.type=='MESH' else '',[m.type for m in o.modifiers]) for o in bpy.data.objects])
# auf 1,70 m bringen
zs=[ (body.matrix_world@v.co).z for v in body.data.vertices]; k=1.70/(max(zs)-min(zs)); print('HOEHE',max(zs)-min(zs))
root=[o for o in bpy.data.objects if o.parent is None]
for o in root: o.scale=(k,k,k)
bpy.context.view_layer.update(); bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); bpy.context.view_layer.update()
B={b.name:(arm.matrix_world@b.head_local,arm.matrix_world@b.tail_local) for b in arm.data.bones}
for n in ('pelvis','spine_01','spine_02','spine_03','neck_01','head','upperarm_l','lowerarm_l','hand_l','middle_01_l','thigh_l','calf_l','foot_l','ball_l'): print('BONE',n,[round(x,3) for x in B[n][0]])
me=body.data; V=np.array([body.matrix_world@v.co for v in me.vertices]); N=np.array([v.normal for v in me.vertices])
gn={g.index:g.name for g in body.vertex_groups}; bones=set(B)
W=[{gn[g.group]:g.weight for g in v.groups if gn[g.group] in bones and g.weight>0} for v in me.vertices]
def share(i,keys): return sum(w for n,w in W[i].items() if any(n.startswith(q) for q in keys))
ARM=np.array([share(i,('upperarm','lowerarm','hand','thumb','index','middle','ring','pinky')) for i in range(len(V))])
rng=np.random.default_rng(7)
eye=[o for o in bpy.data.objects if 'low-poly' in o.name.lower() or 'eyes' in o.name.lower()][0]
E=np.array([eye.matrix_world@v.co for v in eye.data.vertices]); ez=E[:,2].mean(); ey=E[:,1].min(); print('AUGEN',ez,ey,'Kopf oben',V[:,2].max())
# ---------- Texturen
def save(name,a):
    h,w,_=a.shape; im=bpy.data.images.new(name,w,h,alpha=True); im.pixels=np.clip(a,0,1).astype('f').ravel(); im.filepath_raw=f'{TEX}/{name}.png'; im.file_format='PNG'; im.save(); im.pack(); return im
def strands(w,h,n,curl,width,col0,col1,tipmin=.45):
    a=np.zeros((h,w,4),'f'); a[...,:3]=np.array(col0)*.8
    for i in range(n):
        x0=rng.uniform(.06,.94); L=rng.uniform(tipmin,1.0); bend=rng.normal(0,.10); ph=rng.uniform(0,6.3); f=rng.uniform(.7,1.3)
        c=np.array(col0)+(np.array(col1)-np.array(col0))*rng.random(); x0=.5+(x0-.5)*1.0
        for y in range(int(h*L)):
            u=y/(h*L); xc=(x0+bend*u*u+ (.5-x0)*u*u*.35 + curl*math.sin(ph+u*f*22)*min(1,u*3))*w; r=width*w*(1-u*.8)
            for x in range(int(xc-r-1),int(xc+r+2)):
                if 0<=x<w:
                    q=max(0,min(1,r+.5-abs(x-xc)))
                    if q>0:
                        sh=.55+.55*u+.15*math.cos((x-xc)/max(r,.5)*1.5)
                        yy=h-1-y; al=a[yy,x,3]; a[yy,x,:3]=a[yy,x,:3]*(1-q)+c*sh*q; a[yy,x,3]=max(al,q)
    return a
fell=save('fell',strands(128,128,70,.0,.016,(.20,.115,.055),(.56,.37,.20)))
haar=save('haar',strands(128,128,30,.085,.026,(.010,.008,.006),(.085,.055,.036),.6))
# Leder: gekachelt
n=256; g=np.zeros((n,n)); fx=np.fft.fftfreq(n)[:,None]; fy=np.fft.fftfreq(n)[None,:]
for (sx,sy,amp) in ((1,1,1.0),(.35,3,.8)):
    q=np.fft.ifft2(np.fft.fft2(rng.normal(size=(n,n)))/(1e-3+((fx*sx)**2+(fy*sy)**2)**.62*n**.2)).real; g+=amp*(q-q.mean())/q.std()
g=(g-g.mean())/g.std()
a=np.ones((n,n,4),'f'); a[...,:3]=np.array((.33,.215,.125))*(1+g[...,None]*.17); leder=save('leder',a)
def mat(name,img,alpha=None,rough=.8,nrm=None,tint=None):
    m=bpy.data.materials.new(name); m.use_nodes=True; nt=m.node_tree; p=nt.nodes['Principled BSDF']; p.inputs['Roughness'].default_value=rough
    if img:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=img; nt.links.new(t.outputs['Color'],p.inputs['Base Color'])
        if alpha=='clip':
            c=nt.nodes.new('ShaderNodeMath'); c.operation='GREATER_THAN'; c.inputs[1].default_value=.4; nt.links.new(t.outputs['Alpha'],c.inputs[0]); nt.links.new(c.outputs[0],p.inputs['Alpha'])
        elif alpha: nt.links.new(t.outputs['Alpha'],p.inputs['Alpha'])
    else: p.inputs['Base Color'].default_value=(*tint,1)
    if nrm:
        t=nt.nodes.new('ShaderNodeTexImage'); t.image=nrm; nrm.colorspace_settings.name='Non-Color'; q=nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(t.outputs['Color'],q.inputs['Color']); nt.links.new(q.outputs[0],p.inputs['Normal'])
    m.use_backface_culling=False; return m
D=os.environ['BLENDER_USER_RESOURCES']+'/extensions/.user/user_default/mpfb/data/'
im=bpy.data.images.load
SK=D+'skins/mindfront_skin_male_african_middleage/skin_male_african_middleage'
mskin=mat('haut',im(SK+'.png'),rough=.52,nrm=im(SK+'_NRM.png'))
mfell=mat('fell',fell,'clip',.85); mhaar=mat('haar',haar,'clip',.6); mled=mat('leder',leder,None,.9)
mkopf=mat('kopfhaut',None,rough=.9,tint=(.018,.013,.010))
body.data.materials.clear(); body.data.materials.append(mskin)
for p in me.polygons: p.material_index=0; p.use_smooth=True
import glob
def braun(i): # rote Iris zu dunklem Braun
    a=np.array(i.pixels[:],'f').reshape(i.size[1],i.size[0],4); q=(a[...,0]-a[...,2])>.10
    l=a[...,:3].mean(-1); 
    for k,f in enumerate((1.05,.62,.36)): a[...,k]=np.where(q,l*f*.85,a[...,k]*.90)
    return save('auge',a)
for o in bpy.data.objects:
    if o.type!='MESH' or o is body: continue
    l=o.name.lower()
    if o is eye: m=mat('auge',braun(im(D+'eyes/materials/brown_eye.png')),None,.12)
    elif 'brow' in l: m=mat('braue',im(glob.glob(D+'eyebrows/eyebrow009/*.png')[0]),'blend',.8)
    else: m=mat('wimper',im(D+'eyelashes/eyelashes01/eyelashes01.png'),'blend',.8)
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index=0
# ---------- Hilfen
def weight_obj(o,wl):
    for i,w in enumerate(wl):
        t=sorted(w.items(),key=lambda x:-x[1])[:4]; s=sum(x[1] for x in t) or 1
        for n,v in t:
            g=o.vertex_groups.get(n) or o.vertex_groups.new(name=n); g.add([i],v/s,'REPLACE')
    o.parent=arm; m=o.modifiers.new('Armature','ARMATURE'); m.object=arm
def mesh_obj(name,vs,fs,uvs,mt,wl,ns=None):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in vs],[],fs); u=m.uv_layers.new(name='UVMap')
    for p in m.polygons:
        p.use_smooth=True
        for li in p.loop_indices: u.data[li].uv=uvs[m.loops[li].vertex_index]
    if ns is not None: m.normals_split_custom_set_from_vertices([tuple(n) for n in ns])
    m.materials.append(mt); o=bpy.data.objects.new(name,m); bpy.context.collection.objects.link(o); weight_obj(o,wl); return o
class Cards:
    def __init__(s): s.v=[];s.f=[];s.u=[];s.w=[];s.n=[]
    def add(s,p,n,d,L,wd,w,lift=.25,side=None,curve=0.0):
        """Karte ab p entlang d, leicht nach aussen gehoben, Normalen wie die Flaeche (weiches Licht)"""
        n=n/np.linalg.norm(n); d=d-n*np.dot(d,n)*.6; d=d/np.linalg.norm(d); x=np.cross(d,n); x/=np.linalg.norm(x)+1e-9; b=len(s.v)
        for i in range(3):
            u=i/2; c=p+d*L*u+n*L*(lift*u-curve*u*u)
            for sg in (-1,1): s.v.append(c+x*sg*wd*.5); s.u.append((.5+.5*sg,1-u)); s.w.append(w); s.n.append(n)
        s.f+= [(b,b+1,b+3,b+2),(b+2,b+3,b+5,b+4)]
    def obj(s,name,mt): return mesh_obj(name,s.v,s.f,s.u,mt,s.w,s.n)
def sample(vs,fs,ns,count,keep):
    """zufaellige Punkte auf Dreiecken"""
    tri=[(f[0],f[i],f[i+1]) for f in fs for i in range(1,len(f)-1)]; tri=np.array(tri); P=vs[tri]
    ar=np.linalg.norm(np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]),axis=1); ix=rng.choice(len(tri),count,p=ar/ar.sum()); r=rng.random((count,2)); r[r.sum(1)>1]=1-r[r.sum(1)>1]
    b=np.c_[1-r.sum(1),r]; q=(P[ix]*b[...,None]).sum(1); nn=(ns[tri[ix]]*b[...,None]).sum(1); near=tri[ix][np.arange(count),b.argmax(1)]
    return [(q[i],nn[i],near[i]) for i in range(count) if keep(q[i],nn[i])]
F=[tuple(p.vertices) for p in me.polygons]
# ---------- Fellkleid: Oberteil aus der Koerperflaeche, schraeg ueber die linke Schulter
z_belt=B['spine_01'][0].z+.045; hem=B['thigh_l'][0].z-.235; sh=B['upperarm_l'][0]; nk=B['neck_01'][0]
bm=bmesh.new(); bm.from_mesh(me); wl=bm.verts.layers.int.new('src')
for v in bm.verts: v[wl]=v.index
bm.verts.ensure_lookup_table()
bmesh.ops.delete(bm,geom=[f for f in bm.faces if np.mean([ARM[v.index] for v in f.verts])>.80 or np.mean([V[v.index][2] for v in f.verts])<z_belt-.06 or np.mean([V[v.index][2] for v in f.verts])>nk.z+.10],context='FACES')
A0=Vector((-.19,0,sh.z-.15)); A1=Vector((.055,0,nk.z+.01)); d=(A1-A0).normalized(); nrm=Vector((-d.z,0,d.x))
def cut(co,no): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=co,plane_no=no,clear_outer=True)
cut(A0,nrm); cut(Vector((sh.x-.005,0,sh.z)),Vector((1,0,.25)).normalized()); cut(Vector((0,0,z_belt-.01)),Vector((0,0,-1)))
# lose Teile weg, glaetten, abheben
for r in range(3): bmesh.ops.smooth_vert(bm,verts=[v for v in bm.verts if not v.is_boundary],factor=.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
bm.normal_update()
for v in bm.verts: v.co+=v.normal*(.011+.004*math.sin(v.co.z*31+v.co.x*17)*math.cos(v.co.x*23+v.co.y*19))
bm.normal_update(); bm.verts.index_update(); 
tv=np.array([v.co for v in bm.verts]); tn=np.array([v.normal for v in bm.verts]); tf=[tuple(v.index for v in f.verts) for f in bm.faces]
from mathutils.kdtree import KDTree
kd=KDTree(len(V)); [kd.insert(v,i) for i,v in enumerate(V)]; kd.balance()
def bw(p,noarm=False):
    w={}
    for co,i,dd in kd.find_n(p,4):
        for n,x in W[i].items():
            if noarm and n.startswith(('upperarm','lowerarm')): n='clavicle'+n[-2:]
            w[n]=w.get(n,0)+x/(dd+.004)
    s=sum(w.values()); return {n:x/s for n,x in w.items()}
tw=[bw(p) for p in tv]; uvc=lambda p:(math.atan2(p[0],-p[1])*.16/.12+.5*0,p[2]/.35)
bound=[(tv[e.verts[0].index],tv[e.verts[1].index],(tn[e.verts[0].index]+tn[e.verts[1].index])/2) for e in bm.edges if e.is_boundary and max(e.verts[0].co.z,e.verts[1].co.z)>z_belt+.03]
def fixuv(o): # Naht hinten
    u=o.data.uv_layers[0].data
    for p in o.data.polygons:
        xs=[u[l].uv[0] for l in p.loop_indices]
        if max(xs)-min(xs)>4:
            for l in p.loop_indices:
                if u[l].uv[0]<0: u[l].uv[0]+=2*math.pi*.16/.12
top=mesh_obj('kleid_oben',tv,tf,[uvc(p) for p in tv],mled,tw); fixuv(top)
# ---------- Rock: Ringe um den Koerper, unten weiter
tors=V[ARM<.3]; SEG=40; rows=[]; Z=np.linspace(z_belt+.015,hem,12)
def ell(z):
    b=tors[abs(tors[:,2]-z)<.025]; cx=0; cy=(b[:,1].max()+b[:,1].min())/2; return cy,abs(b[:,0]).max(),(b[:,1].max()-b[:,1].min())/2
sv=[];sw=[];sn=[]; rxm=rym=0
for ri,z in enumerate(Z):
    u=ri/11; cy,rx,ry=ell(z); rxm=max(rxm*1.0,rx); rym=max(rym,ry); rx=max(rx,rxm*.98)+.014+.030*u; ry=max(ry,rym*.95)+.014+.034*u
    for j in range(SEG):
        t=TAU*j/SEG if (TAU:=2*math.pi) else 0; fold=1+.035*u*math.sin(t*7+1)+.02*u*math.sin(t*13)
        zz=z+u*u*(.03*math.sin(t*3+.5)+.018*math.sin(t*8)); p=np.array((math.sin(t)*rx*fold,cy-math.cos(t)*ry*fold,zz)); sv.append(p)
        lf=.5+.5*max(-1,min(1,p[0]/(rx*.42))); leg=.96*min(1,max(0,(u-.04)/.62))**.75
        sw.append({'pelvis':1-leg,'thigh_l':leg*lf,'thigh_r':leg*(1-lf)}); sn.append((math.sin(t),-math.cos(t),.15))
sv=np.array(sv); sn=np.array(sn); sf=[(r*SEG+j,(r+1)*SEG+j,(r+1)*SEG+(j+1)%SEG,r*SEG+(j+1)%SEG) for r in range(11) for j in range(SEG)]
sk=mesh_obj('kleid_unten',sv,sf,[uvc(p) for p in sv],mled,sw); fixuv(sk)
# Guertel
gv=[];gf=[];gw=[];gu=[]
for j in range(SEG):
    t=TAU*j/SEG; cy,rx,ry=ell(z_belt)
    for q in range(6):
        a=TAU*q/6; r=.011; gv.append(np.array((math.sin(t)*(rx+.022+r*math.cos(a)),cy-math.cos(t)*(ry+.022+r*math.cos(a)),z_belt+.008+r*1.3*math.sin(a)+.004*math.sin(t*5)))); gu.append((j/3,q/6)); gw.append(bw(gv[-1]))
        gf.append((j*6+q,((j+1)%SEG)*6+q,((j+1)%SEG)*6+(q+1)%6,j*6+(q+1)%6))
mg=mat('guertel',None,rough=.8,tint=(.10,.055,.03)); mesh_obj('guertel',gv,gf,gu,mg,gw)
# Fellbueschel
c=Cards(); down=np.array((0,0,-1.0))
for p,n,i in sample(tv,tf,tn,1500,lambda p,n:True): c.add(p,n,down+rng.normal(0,.28,3),rng.uniform(.035,.062),rng.uniform(.030,.050),tw[i],.10)
for p,n,i in sample(sv,sf,sn,1900,lambda p,n:True): c.add(p,n,down+rng.normal(0,.22,3),rng.uniform(.04,.07),rng.uniform(.034,.055),sw[i],.10)
for a,b,n in bound: # Raender zottelig
    for r in range(max(1,int(np.linalg.norm(a-b)/.008))):
        p=a+(b-a)*rng.random(); out=np.array((nrm.x,0,nrm.z)) if p[0]<sh.x-.03 else np.array((1.0,0,-.6))
        c.add(p-n*.003,n,out*rng.uniform(.1,.9)+down*.55+rng.normal(0,.3,3),rng.uniform(.025,.045),.034,bw(p),.25)
for j in range(SEG*5): # Saum
    i=11*SEG+int(rng.integers(SEG)); q=11*SEG+(i+1-11*SEG)%SEG; f=rng.random(); p=sv[i]*(1-f)+sv[q]*f+np.array((0,0,.012)); c.add(p,sn[i],down+rng.normal(0,.2,3),rng.uniform(.05,.095),rng.uniform(.03,.05),sw[i],.03)
c.obj('fell',mfell)
# ---------- Haare und Bart
hc=np.array((0,B['head'][0].y-.0,ez+.03)); hd=[i for i in range(len(V)) if V[i][2]>ez-.14 and W[i].get('head',0)>.5]; hs=set(hd); HF=[f for f in F if all(i in hs for i in f)]
front=V[hd][:,1].min(); back=V[hd][:,1].max(); yy=lambda p:(p[1]-front)/(back-front) # 0 vorn, 1 hinten
topz=V[:,2].max(); wide=abs(V[hd][:,0]).max(); print('KOPF front',front,'back',back,'breit',wide)
def scalp(p,n=None):
    y=yy(p); z=(p[2]-ez)/(topz-ez); s=abs(p[0])/wide
    line=.62+.10*s if y<.34 else (.62-(y-.34)*3.6 if y<.5 else (.05-(y-.5)*1.7))
    return z>max(line,-.62) and not (s>.86 and z<.25 and y<.72)
def beard(p,n=None):
    y=yy(p); z=(p[2]-ez)/(topz-ez); s=abs(p[0])/wide
    if y>.52 or p[2]<ez-.128: return False
    m=mouth; 
    if abs(p[0])<.029 and abs(p[2]-m)<.0085: return False      # Lippen frei
    if y<.30 and abs(p[0])<.034 and p[2]>m: return p[2]<m+.021  # Schnurrbart
    lim=m-.012+max(0,s-.30)*.095
    return p[2]<lim
mv=[v for v in V[hd] if abs(v[0])<.004 and v[2]<ez-.02]; mouth=ez-.068
prof=sorted([(round(v[2]-ez,4),round(v[1],4)) for v in mv if v[1]<front+.05],reverse=True)
capf=[f for f in HF if all(scalp(V[i]+np.array((0,-.012,0))) and scalp(V[i]) and scalp(V[i]-np.array((0,0,.014))) for i in f)]; ci=sorted({i for f in capf for i in f}); cm={i:j for j,i in enumerate(ci)}
mesh_obj('haaransatz',[V[i]+N[i]*.004 for i in ci],[tuple(cm[i] for i in f) for f in capf],[(0,0)]*len(ci),mkopf,[W[i] for i in ci])
h=Cards()
for p,n,i in sample(V,HF,N,9000,scalp):
    d=rng.normal(0,1,3)+np.array((0,.15,-.35)); h.add(p+n*.002,n,d,rng.uniform(.015,.027),rng.uniform(.016,.026),W[i],rng.uniform(.35,.9),curve=.45)
for p,n,i in sample(V,HF,N,6500,beard):
    ch=max(0,(mouth-p[2])/.05); must=p[2]>mouth; L=rng.uniform(.009,.014) if must else rng.uniform(.014,.024)*(1+min(ch,1)*.9)
    d=np.array((np.sign(p[0])*.5 if must else 0,-.25,-1.0))+rng.normal(0,.28,3); h.add(p-n*.001,n,d,L,rng.uniform(.014,.024),W[i],rng.uniform(.15,.40),curve=.15)
h.obj('haare',mhaar)
# ---------- verdeckte Haut entfernen (nichts schaut durch, nichts liegt nackt darunter)
bm=bmesh.new(); bm.from_mesh(me); kill=[]
for f in bm.faces:
    p=np.mean([V[v.index] for v in f.verts],0); a=np.mean([ARM[v.index] for v in f.verts])
    skirt=a<.3 and hem+.045<p[2]<=z_belt; inside=(Vector(p)-A0).dot(nrm)<-.035 and p[0]<sh.x-.04 and p[2]>z_belt and a<.5
    if skirt or inside: kill.append(f)
bmesh.ops.delete(bm,geom=kill,context='FACES'); bm.to_mesh(me); bm.free()
print('DREIECKE',{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in bpy.data.objects if o.type=='MESH'})
os.makedirs(OUT+'/fig/gltf',exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
for i_ in bpy.data.images:
    if i_.size[0]>2048: i_.scale(2048,2048)
for i_ in bpy.data.images:
    if 'skin_male' in i_.name: i_.name='haut_normal' if 'NRM' in i_.name else 'haut'
    elif 'eyebrow' in i_.name: i_.name='braue'
    elif 'eyelash' in i_.name: i_.name='wimper'
bpy.ops.export_scene.gltf(filepath=OUT+'/fig/gltf/mensch.gltf',export_format='GLTF_SEPARATE',use_selection=True,export_animations=False,export_yup=True,export_skins=True,export_morph=False,export_def_bones=False,export_tangents=False)
bpy.ops.wm.save_as_mainfile(filepath=OUT+'/fig/mensch.blend')
# ---------- Bilder
sc=bpy.context.scene; sc.render.engine=[e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items if 'EEVEE' in e.identifier][0] if any('EEVEE' in e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items) else 'BLENDER_EEVEE'
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.45,.52,.62,1); w.node_tree.nodes['Background'].inputs[1].default_value=.7
sun=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); sun.data.energy=3.2; sun.rotation_euler=(.9,.15,.6); bpy.context.collection.objects.link(sun)
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam); sc.camera=cam; cam.data.lens=60; sc.render.resolution_x=560; sc.render.resolution_y=760; sc.view_settings.view_transform='Standard'
for i,(ang,dist,z) in enumerate([(0,.75,ez-.02),(1.2,.75,ez-.02),(0.35,3.9,.86),(2.6,3.9,.86)]):
    t=Vector((0,-.02,z)); cam.location=t+Vector((math.sin(ang)*dist,-math.cos(ang)*dist,.05)); cam.rotation_euler=(t-cam.location).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=f'{OUT}/fig/r_{i}.png'; bpy.ops.render.render(write_still=True)
print('FERTIG')
