# Baut die Fellkleidung (mit dem Skelett verformt, ohne Luecken in den Gelenken) und die Koepfe von Ina und Lu.
# Aufruf: blender -b -P tools/pelz_bauen.py -- AUSGABE mann|sommer|ina|lu     (braucht MPFB wie figur_bauen.py)
# Benutzt Koerper, Material und Haarkarten aus figur_bauen.py.
import sys, os
WER=sys.argv[-1]; OUT_=sys.argv[sys.argv.index('--')+1]
os.makedirs(OUT_+'/fig',exist_ok=True)
src=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'figur_bauen.py'),encoding='utf-8').read()
def tausch(s,a,b):
    assert a in s,a
    return s.replace(a,b)
koerper,rest=src.split('# ---------- Fellkleid: Oberteil')
haare='# ---------- Haare und Bart'+rest.split('# ---------- Haare und Bart')[1].split('# ---------- verdeckte Haut')[0]
if WER not in('mann','sommer'):
    a,b=koerper.split("info['phenotype'].update(",1); b=b.split("st=HS.get_default",1)[1]
    ph={'ina':"gender=0.0,age=0.52,muscle=0.55,weight=0.42,proportions=0.60,height=0.5,cupsize=0.4,firmness=0.6",'lu':"gender=0.5,age=0.17,muscle=0.45,weight=0.48,proportions=0.5,height=0.5"}[WER]
    koerper=a+f"info['phenotype'].update({ph},race=dict(asian=0.25,caucasian=0.15,african=0.60))\nT=lambda n,v:info['targets'].append(dict(target=n,value=v))\nst=HS.get_default"+b
    sk={'ina':'middleage_african_female','lu':'young_african_female'}[WER]
    koerper=tausch(koerper,"mskin=mat('haut',im(SK+'.png'),rough=.52,nrm=im(SK+'_NRM.png'))","mskin=mat('haut',im(sorted(glob_.glob(D+'skins/%s/*diffuse*.png'))[0]),rough=.55)"%sk)
    koerper=tausch(koerper,"import bpy,","import glob as glob_\nimport bpy,")
    haare=tausch(haare,'sample(V,HF,N,6500,beard)','[]')
    haare=tausch(haare,'rng.uniform(.015,.027),rng.uniform(.016,.026),W[i],rng.uniform(.35,.9),curve=.45',{'ina':'rng.uniform(.030,.055),rng.uniform(.018,.028),W[i],rng.uniform(.15,.50),curve=.42','lu':'rng.uniform(.016,.030),rng.uniform(.016,.026),W[i],rng.uniform(.25,.6),curve=.45'}[WER])
    if WER=='ina': haare=tausch(haare,'d=rng.normal(0,1,3)+np.array((0,.15,-.35)); h.add(p+n*.002','d=rng.normal(0,.42,3)+np.array((np.sign(p[0])*.25,.75,-.75)); h.add(p+n*.002')
exec(compile(koerper,'koerper','exec'))
if WER=='sommer': # das kurze Fell der ersten Epoche, Form aus figur_bauen.py
    exec(compile('# '+rest.split('# Fellbueschel')[0],'kleid','exec'))
exec(compile(haare,'haare','exec'))
# ---------- Koerperflaeche ohne Kopf und Haende
z=lambda n:B[n][0].z
nz=z('neck_01'); TAU=2*math.pi; hem=z('thigh_l')-.21; belt=z('spine_01')+.03
def lauf(p,s): # Stelle auf dem Unterarm, 0 Ellbogen .. 1 Handgelenk
    a=np.array(B['lowerarm_'+s][0]); b=np.array(B['hand_'+s][0]); return float(np.dot(p-a,b-a)/np.dot(b-a,b-a))
HAND=np.array([share(i,('hand','thumb','index','middle','ring','pinky')) for i in range(len(V))]); FORE=np.array([share(i,('lowerarm','hand','thumb','index','middle','ring','pinky')) for i in range(len(V))])
LR=np.array([lauf(V[i],'l' if V[i][0]>0 else 'r') if FORE[i]>.3 else 0 for i in range(len(V))])
drin=np.array([not(V[i][2]>nz+.045-(V[i][1]-B['neck_01'][0].y)*-.25 or share(i,('head',))>.5 or HAND[i]>.55 or LR[i]>.97) for i in range(len(V))])
KF=[f for f in F if all(drin[i] for i in f)]
ks=sorted({i for f in KF for i in f}); km={i:j for j,i in enumerate(ks)}; kf=[tuple(km[i] for i in f) for f in KF]; ks=np.array(ks)
P=V[ks].copy(); n_=len(P); nb=[set() for _ in range(n_)]; ec={}
for f in kf:
    for a,b in zip(f,f[1:]+f[:1]): nb[a].add(b); nb[b].add(a); e=(min(a,b),max(a,b)); ec[e]=ec.get(e,0)+1
rand=np.zeros(n_,bool)
for (a,b),c in ec.items():
    if c==1: rand[a]=rand[b]=True
nb=[np.array(sorted(x)) for x in nb]
zeh=np.array([share(i,('ball',)) for i in ks]); rumpf=(ARM[ks]<.4)&(P[:,2]>belt-.1)
zehlang=P[zeh>.5][:,1].min() if (zeh>.5).any() else 0
for it in range(90): # Kleidung ist glatter als der Koerper; Zehen verschwinden im Stiefel
    Q=np.array([P[x].mean(0) for x in nb]); k=np.where(zeh>.3,.8 if it<59 else .3,np.where(rumpf,.5 if it<26 else 0,(.5 if it<8 else 0)))
    k[rand]=0; k=np.where((zeh>.02)&(zeh<=.3),.5,k); P+= (Q-P)*k[:,None]
sp=zeh>.3; by=B['ball_l'][0].y; vorn=P[sp][:,1].min(); P[sp,1]=by+(P[sp,1]-by)*np.where(P[sp,1]<by,(zehlang-.004-by)/(vorn-by),1)
def normalen(P,fs):
    N_=np.zeros_like(P)
    for f in fs:
        n=np.cross(P[f[1]]-P[f[0]],P[f[2]]-P[f[0]])+(np.cross(P[f[2]]-P[f[0]],P[f[3]]-P[f[0]]) if len(f)>3 else 0); N_[list(f)]+=n
    return N_/np.maximum(np.linalg.norm(N_,axis=1),1e-9)[:,None]
NN=normalen(P,kf)
BRAUN=np.array((.370,.245,.155)); DUNKEL=BRAUN*.60; HELL=np.array((.740,.655,.540)); STIEFEL=np.array((.200,.135,.095))
sm=lambda a,b,x:max(0.,min(1.,(x-a)/(b-a)))**2*(3-2*max(0.,min(1.,(x-a)/(b-a))))
dick=np.zeros(n_); farbe=np.zeros((n_,3)); lang=np.zeros(n_)
bt=z('foot_l')+.20 # Stiefelrand
for j in range(n_):
    i=ks[j]; p=V[i]; ist_arm=ARM[i]>.5
    if ist_arm:
        t=LR[i]; m=sm(.80,.86,t); dick[j]=.018+.008*m-.016*sm(.93,.97,t); farbe[j]=BRAUN*(1-m)+HELL*m; lang[j]=.55+.30*m-.45*sm(.93,.97,t)
    elif p[2]>belt-.12:
        k=sm(nz-.055,nz-.030,p[2]+.10*max(0,p[1]-B['neck_01'][0].y)); dick[j]=.024+.012*k-.026*sm(nz+.022,nz+.045,p[2]); farbe[j]=BRAUN*(1-k)+HELL*k; lang[j]=.62+.30*k-.5*sm(nz+.022,nz+.045,p[2])
    elif p[2]>bt+.03: dick[j]=.019; farbe[j]=DUNKEL; lang[j]=.50
    else:
        k=1-sm(.030,.040,abs(p[2]-bt)); s=sm(.10,.05,p[2]) if False else 0; dick[j]=.018+.014*k; farbe[j]=STIEFEL*(1-k)+HELL*k; lang[j]=.26+.45*k
        if p[2]<.018 and NN[j][2]<-.4: dick[j]=.004; lang[j]=0.02
    if rand[j]: dick[j]=.002; lang[j]=.10
P=P+NN*dick[:,None]; P[:,2]=np.maximum(P[:,2],-.004)
NN=normalen(P,kf)
R=V[ks].copy() # Lage in Ruhe: daraus rechnet der Shader die Haare
pv=list(P); pn=list(NN); pf=list(kf); pw=[W[i] for i in ks]; pr=list(R); pc=[(*farbe[j],lang[j]) for j in range(n_)]
SEG_S=40
# ---------- Schoss der Jacke: Ringe, die weich zwischen Becken und Schenkeln haengen
from mathutils.kdtree import KDTree
tors=P[(ARM[ks]<.3)]; SEG=48; RI=13; Z=np.linspace(belt+.03,hem,RI); base=len(pv); rxm=rym=0; hv=[];hw=[]
def ell(z_):
    b=tors[abs(tors[:,2]-z_)<.022]; return (b[:,1].max()+b[:,1].min())/2,abs(b[:,0]).max(),(b[:,1].max()-b[:,1].min())/2
cy0=ell(belt-.05)[0]
hj=[j for j in range(n_) if ARM[ks[j]]<.3 and hem-.05<P[j][2]<belt+.1]; hk=KDTree(len(hj)); [hk.insert(P[j],q) for q,j in enumerate(hj)]; hk.balance()
def schoss(p,lf,leg):
    s=g_=0
    for co,q,d in hk.find_n(p,6):
        w_=W[ks[hj[q]]]; s+=(w_.get('thigh_l',0)+w_.get('thigh_r',0)+w_.get('calf_l',0)+w_.get('calf_r',0))/(d+.004); g_+=1/(d+.004)
    t=max(s/g_,leg*.6); return {'pelvis':1-t,'thigh_l':t*lf,'thigh_r':t*(1-lf)}
for ri,zz in enumerate(Z):
    u=ri/(RI-1); cy,rx,ry=ell(zz); cy=cy*(1-u)+cy0*u; rxm=max(rxm,rx); rym=max(rym,ry); ab=-.006+.022*min(1,u*5)
    rx=max(rx,rxm*.98)+ab+.030*u; ry=max(ry,rym*.96)+ab+.032*u
    for j in range(SEG):
        t=TAU*j/SEG; fo=1+.030*u*math.sin(t*6+1)+.015*u*math.sin(t*11); h=zz+u*u*(.012*math.sin(t*3+.5)+.008*math.sin(t*8)); p=np.array((math.sin(t)*rx*fo,cy-math.cos(t)*ry*fo,h)); hv.append(p)
        lf=.5+.5*max(-1,min(1,p[0]/(rx*.42))); leg=.96*min(1,max(0,(u-.04)/.62))**.75; hw.append(schoss(p,lf,leg))
        m=sm(.86,.92,u); c=BRAUN*(1-m)+HELL*m; pc.append((*c,(.60+.28*m)*(0.15 if ri==0 else 1)))
hf=[(r*SEG+j,(r+1)*SEG+j,(r+1)*SEG+(j+1)%SEG,r*SEG+(j+1)%SEG) for r in range(RI-1) for j in range(SEG)]
hv=np.array(hv); hn=normalen(hv,hf)
pv+=list(hv); pn+=list(hn); pw+=hw; pr+=list(hv+np.array((0,.9,0))); pf+=[tuple(base+i for i in f) for f in hf]
def huelle(name,vs,fs,ws,ns,rs,cs):
    m=bpy.data.meshes.new(name); m.from_pydata([tuple(v) for v in vs],[],fs); a=m.uv_layers.new(name='A'); b=m.uv_layers.new(name='B')
    for l in m.loops:
        r=rs[l.vertex_index]; a.data[l.index].uv=(r[0]*.25+.5,1-(r[1]*.25+.5)); b.data[l.index].uv=(r[2]*.5,.0)
    ca=m.color_attributes.new('Farbe','FLOAT_COLOR','POINT')
    for i,c in enumerate(cs): ca.data[i].color=c
    m.color_attributes.active_color=ca; m.color_attributes.render_color_index=0
    for p in m.polygons: p.use_smooth=True
    m.normals_split_custom_set_from_vertices([tuple(n) for n in ns]); m.materials.append(mat('pelz',None,tint=(.4,.3,.2)))
    o=bpy.data.objects.new(name,m); bpy.context.collection.objects.link(o); weight_obj(o,ws); return o
if WER=='sommer':
    TON=np.array((.330,.215,.130)); nah_=KDTree(len(bound)); [nah_.insert((a+b)/2,i) for i,(a,b,n) in enumerate(bound)]; nah_.balance(); pc=[]
    for p in tv: k=1-sm(.012,.035,nah_.find(p)[2]); pc.append((*(TON*(1-k)+TON*1.5*k),.50+.30*k))
    for j in range(len(sv)): k=sm(.80,.95,(j//SEG_S)/11); pc.append((*(TON*(1-k)+TON*1.5*k),(.52+.40*k)*(.3 if j<SEG_S else 1)))
    pv=list(tv)+list(sv); pn=list(tn)+list(normalen(sv,sf)); pw=tw+sw; pf=tf+[tuple(i+len(tv) for i in f) for f in sf]; pr=[np.array(p) for p in pv]
huelle('pelz',pv,pf,pw,pn,pr,pc)
# ---------- Lederguertel mit Knebel
gv=[];gf=[];gw=[];gu=[]
kd=KDTree(n_); [kd.insert(v,i) for i,v in enumerate(P)]; kd.balance()
def ring(zz,ab,rr,hoch,wob):
    b0=len(gv); cy,rx,ry=ell(zz)
    for j in range(64):
        t=TAU*j/64
        for q in range(8):
            a=TAU*q/8; p=np.array((math.sin(t)*(rx+ab+rr*math.cos(a)),cy-math.cos(t)*(ry+ab+rr*math.cos(a)),zz+hoch*math.sin(a)+wob*math.sin(t*3))); gv.append(p); gu.append((j/5,q/8)); w_=W[ks[kd.find(p)[1]]]; w_={k_:v_ for k_,v_ in w_.items() if k_.startswith(('spine','pelvis'))}; gw.append(w_ or {'pelvis':1.0})
            gf.append((b0+j*8+q,b0+((j+1)%64)*8+q,b0+((j+1)%64)*8+(q+1)%8,b0+j*8+(q+1)%8))
if WER!='sommer': ring(belt+.012,.020,.007,.019,.003)
mg=mat('guertel',leder,rough=.8); WER=='sommer' or mesh_obj('pelz_guertel',gv,gf,gu,mg,gw)
# ---------- verdeckte Haut weg: nur Kopf, Hals und Haende bleiben
weg=set(int(i) for j,i in enumerate(ks) if not rand[j]); nah=set(int(ks[j]) for j in range(n_) if rand[j]); [nah.update(int(ks[q]) for q in nb[j]) for j in range(n_) if rand[j]]
bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(v.index in weg and v.index not in nah for v in f.verts)],context='FACES'); bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS'); bm.to_mesh(me); bm.free()
for i_ in bpy.data.images:
    if i_.size[0]>1024: i_.scale(1024,1024)
for i_ in list(bpy.data.images):
    if 'eyebrow' in i_.name: i_.name=WER+'_braue'
    elif 'eyelash' in i_.name: i_.name=WER+'_wimper'
    elif 'diffuse' in i_.name: i_.name=WER+'_haut'
    elif i_.name in('haar','auge','leder','fell'): i_.name=WER+'_'+i_.name
if WER=='mann': # die Haut kommt im Spiel vom Koerper selbst, hier nur die Form
    body.data.materials.clear(); body.data.materials.append(mat('haut_rest',None,tint=(.2,.1,.07)))
    body.name='pelz_haut'
print('DREIECKE',{o.name:sum(len(p.vertices)-2 for p in o.data.polygons) for o in bpy.data.objects if o.type=='MESH'})
bpy.ops.object.select_all(action='DESELECT')
for o in bpy.data.objects: o.select_set(o.type=='ARMATURE' or (o.name=='pelz' if WER=='sommer' else o.name.startswith('pelz') or WER!='mann'))
os.makedirs(OUT_+'/aus',exist_ok=True); datei={'mann':'pelz','sommer':'sommer','ina':'ina','lu':'lu'}[WER]
bpy.ops.export_scene.gltf(filepath=f'{OUT_}/aus/{datei}.gltf',export_format='GLTF_SEPARATE',use_selection=True,export_animations=False,export_yup=True,export_skins=True,export_morph=False,export_def_bones=False,export_tangents=False,export_vertex_color='ACTIVE',export_all_vertex_colors=False)
print('FERTIG',WER)
