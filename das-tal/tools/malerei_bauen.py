# Malt die Hoehlenbilder fuer "Das Tal": Tierumrisse kommen von den eigenen Tiermodellen, dazu Striche und Punkte
# Aufruf: blender -b --factory-startup --python tools/malerei_bauen.py -- <assets/tiere> <Zielordner>
import bpy, sys, math, os
import numpy as np
from mathutils import Vector, Quaternion
A,OUT=sys.argv[sys.argv.index('--')+1:][:2]; os.makedirs(OUT,exist_ok=True); R=512; rng=np.random.default_rng(3)
Y,X=np.mgrid[0:R,0:R].astype('f4'); X=X/R; Y=1-Y/R            # 0..1, Y nach oben
def rausch(n,seed):
    g=np.random.default_rng(seed).random((n+2,n+2)); x=X*n; y=Y*n; i=x.astype(int); j=y.astype(int); u=x-i; v=y-j; u=u*u*(3-2*u); v=v*v*(3-2*v)
    return (g[j,i]*(1-u)+g[j,i+1]*u)*(1-v)+(g[j+1,i]*(1-u)+g[j+1,i+1]*u)*v
KORN=rausch(170,1)*.5+rausch(75,2)*.3+rausch(22,4)*.2; WOLKE=rausch(7,5); ZITTER=(rausch(28,6)-.5,rausch(28,7)-.5)
ROT=(.40,.085,.035); OCKER=(.62,.33,.09); KOHLE=(.055,.042,.036); WEISS=(.78,.70,.58)
def umriss(art,bein=(0,0,0,0),kopf=0.0):
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    bpy.ops.import_scene.gltf(filepath=f'{A}/{art}.gltf'); rig=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
    def dreh(n,w):
        b=rig.pose.bones.get(n)
        if b: b.rotation_mode='QUATERNION'; m=b.bone.matrix_local.to_quaternion(); b.rotation_quaternion=m.inverted()@Quaternion((1,0,0),w)@m
    for k,w in zip(('ober_vr','ober_vl','ober_hr','ober_hl'),bein): dreh(k,w)
    dreh('hals1',kopf)
    sc=bpy.context.scene; sc.render.engine='BLENDER_WORKBENCH'; sc.display.shading.light='FLAT'; sc.display.shading.color_type='SINGLE'; sc.display.shading.single_color=(1,1,1); sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=R; sc.render.resolution_percentage=100
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(c); sc.camera=c; c.data.type='ORTHO'; c.data.ortho_scale=2.1; c.location=(-6,.12,.60); c.rotation_euler=(math.pi/2,0,-math.pi/2)
    f=f'{OUT}/_u.png'; sc.render.filepath=f; bpy.ops.render.render(write_still=True); im=bpy.data.images.load(f,check_existing=False); a=np.array(im.pixels[:],'f4').reshape(R,R,4)[::-1,:,3].copy(); bpy.data.images.remove(im); os.remove(f)
    return a
def weich(a,n):
    for _ in range(n): a=(a+np.roll(a,1,0)+np.roll(a,-1,0)+np.roll(a,1,1)+np.roll(a,-1,1))/5
    return a
class Bild:
    def __init__(s): s.c=np.zeros((R,R,3),'f4'); s.a=np.zeros((R,R),'f4')
    def farbe(s,m,c,k=1.0):
        m=np.clip(m,0,1)*k*np.clip((KORN-.27)*4.2,.12,1)*(.72+.45*WOLKE); m=np.clip(m,0,1); na=m+s.a*(1-m); c=np.array(c,'f4')*(.80+.45*KORN)[...,None]
        s.c=np.where(na[...,None]>1e-4,(c*m[...,None]+s.c*(s.a*(1-m))[...,None])/np.maximum(na,1e-4)[...,None],s.c); s.a=na
    def tier(s,u,x,y,g,c,links=False,dreh=0.0,rand=KOHLE,voll=.80):
        dx=(X-x+ZITTER[0]*.008)/g; dy=(Y-y+ZITTER[1]*.008)/g; q=dx*math.cos(dreh)+dy*math.sin(dreh); w=-dx*math.sin(dreh)+dy*math.cos(dreh); q=-q if links else q
        i=((.5-w)*R).astype(int); j=((q+.5)*R).astype(int); ok=(i>=0)&(j>=0)&(i<R)&(j<R); m=np.where(ok,u[np.clip(i,0,R-1),np.clip(j,0,R-1)],0); m=weich(m,2); b=weich(m,7); s.farbe(m*(.45+.9*np.clip(1-b+.35*WOLKE+.2,0,1)),c,voll); s.farbe(np.clip(1-np.abs(m-.5)*2.4,0,1)*1.3,rand,.92)
    def strich(s,p,b,c,k=.95):
        d=np.full((R,R),9.,'f4'); x=X+ZITTER[0]*.012; y=Y+ZITTER[1]*.012; n=len(p)-1
        for i in range(n):
            (ax,ay),(bx,by)=p[i],p[i+1]; l=(bx-ax)**2+(by-ay)**2+1e-9; t=np.clip(((x-ax)*(bx-ax)+(y-ay)*(by-ay))/l,0,1); d=np.minimum(d,np.hypot(x-ax-t*(bx-ax),y-ay-t*(by-ay)))
        s.farbe(np.clip((b*(.75+.5*WOLKE)-d)/.004+.5,0,1),c,k)
    def punkt(s,x,y,r,c,k=.95): s.farbe(np.clip((r*(.86+.3*rausch(9,int(x*99)))-np.hypot(X-x,Y-y))/.005+.5,0,1),c,k)
    def mensch(s,x,y,g,c,arm1=(.16,.10),arm2=(-.16,.10),bein=.09,speer=None,b=.0125):
        P=lambda dx,dy:(x+dx*g,y+dy*g); b*=g*1.35; s.punkt(*P(0,.47),.052*g,c); s.strich([P(0,.42),P(.012,.30),P(0,.12)],b*1.5,c); s.strich([P(0,.13),P(bein*.8,-.03),P(bein,-.19)],b,c); s.strich([P(0,.13),P(-bein*.9,-.02),P(-bein*1.3,-.18)],b,c)
        for a in(arm1,arm2): s.strich([P(.0,.36),P(a[0]*.55,.36+a[1]*.25),P(a[0],.36+a[1])],b*.85,c)
        if speer: s.strich([P(*speer[0]),P(*speer[1])],b*.42,KOHLE)
    def ab(s,n):
        px=np.zeros((R,R,4),'f4'); l=np.clip(s.c,0,1); px[...,:3]=np.where(l<=.0031308,l*12.92,1.055*np.power(np.maximum(l,1e-6),1/2.4)-.055); px[...,3]=np.clip(s.a*1.25,0,1)**.55*np.clip(np.minimum(np.minimum(X,1-X),np.minimum(Y,1-Y))/.03,0,1)
        im=bpy.data.images.new(n,R,R,alpha=True); im.pixels=px[::-1].ravel(); im.filepath_raw=f'{OUT}/{n}.png'; im.file_format='PNG'; im.save(); print('Bild',n)
gz=umriss('gazelle',(-.7,-.95,.75,.5),-.15); gs=umriss('gazelle'); hy=umriss('hyaene',(-.35,.25,.3,-.2),.1); le=umriss('leopard',(-.45,.15,.35,-.2)); ba=umriss('baer',(-.25,.15,.2,-.15))
# Hand: Farbe um die aufgelegte Hand gepustet, die Hand bleibt frei
b=Bild(); d=np.full((R,R),9.,'f4')
def fin(p,r0,r1):
    global d
    for i in range(len(p)-1):
        (ax,ay),(bx,by)=p[i],p[i+1]; l=(bx-ax)**2+(by-ay)**2; t=np.clip(((X-ax)*(bx-ax)+(Y-ay)*(by-ay))/l,0,1); d=np.minimum(d,np.hypot(X-ax-t*(bx-ax),Y-ay-t*(by-ay))-(r0+(r1-r0)*t))
fin([(.47,.10),(.48,.30)],.075,.085); fin([(.45,.36),(.53,.37)],.095,.095)
for a,e in(((.40,.42),(.315,.70)),((.465,.44),(.435,.79)),((.53,.44),(.555,.77)),((.59,.41),(.665,.67))): fin([a,((a[0]+e[0])/2,(a[1]+e[1])/2),e],.034,.026)
fin([(.40,.30),(.27,.40),(.20,.49)],.036,.027)
hof=np.clip(1-(d-.0)/(.20+.09*WOLKE),0,1)**1.4*np.clip(d/.008,0,1); b.farbe(hof*1.25,ROT,1.0)
for _ in range(240):
    a=rng.random()*6.28; q=.24+rng.random()**1.6*.24; x,y=.46+math.cos(a)*q*.9,.43+math.sin(a)*q
    if 0<x<1 and 0<y<1 and d[int((1-y)*(R-1)),int(x*(R-1))]>.02: b.punkt(x,y,rng.uniform(.002,.007),ROT,.8)
b.ab('hand')
b=Bild() # Feuer
for i in range(9):
    x=.5+(i-4)*.045; h=.42-abs(i-4)*.065; b.strich([(x,.28),(x+.03*math.sin(i*2.1),.28+h*.45),(x-.025*math.cos(i*1.7),.28+h*.8),(x+.012,.28+h)],.017,ROT if i%2 else OCKER)
for p in(((.32,.20),(.68,.28)),((.32,.28),(.68,.20)),((.30,.24),(.70,.235))): b.strich(p,.014,KOHLE)
b.mensch(.17,.33,.62,KOHLE,(.20,.02),(.17,-.10)); [b.punkt(.5+rng.normal()*.11,.76+rng.random()*.13,.006,ROT) for _ in range(16)]; b.ab('feuer')
b=Bild(); b.tier(gz,.62,.46,.74,OCKER,dreh=.10); b.mensch(.15,.34,.66,KOHLE,(.21,.09),(-.16,.05),.14,((-.10,.44),(.42,.47))); b.strich([(.44,.57),(.66,.50)],.0045,KOHLE); [b.punkt(.62+.02*i,.36-.045*i,.007,ROT) for i in range(5)]; b.ab('jagd')
b=Bild() # Huette
for i in range(9): u=(i-4)/4; b.strich([(.5+u*.30,.20),(.5+u*.24,.42),(.5+u*.03,.72)],.011,OCKER if i%2 else ROT)
for y in(.30,.42,.54): w=.29*(1-(y-.2)/.56); b.strich([(.5-w,y),(.5,y+.03),(.5+w,y)],.007,KOHLE)
b.mensch(.88,.34,.52,KOHLE,(-.18,.06),(.10,-.12)); b.ab('huette')
b=Bild() # Rudel
for x,y,g,l in((.30,.70,.50,0),(.70,.62,.55,1),(.26,.36,.55,0),(.72,.26,.50,1)): b.tier(hy,x,y,g,KOHLE if l else ROT,bool(l))
b.mensch(.50,.44,.34,WEISS,(.16,.16),(-.16,.16)); b.ab('rudel')
b=Bild(); b.mensch(.36,.36,.92,ROT,(.155,-.10),(-.17,-.12)); b.mensch(.645,.36,.88,KOHLE,(.17,-.12),(-.165,-.08)); [b.punkt(.5+math.cos(a)*.40,.50+math.sin(a)*.40,.010,OCKER) for a in np.linspace(0,6.28,30)[:-1]]; b.ab('bruder')
b=Bild(); b.punkt(.5,.74,.155,ROT); [b.strich([(.5+math.cos(a)*.19,.74+math.sin(a)*.19),(.5+math.cos(a)*.235,.74+math.sin(a)*.235)],.006,ROT) for a in np.linspace(0,6.28,18)[:-1]] # Blutnacht
for x,y,g,l in((.17,.33,.40,0),(.84,.33,.40,1),(.26,.15,.42,0),(.76,.15,.42,1)): b.tier(hy,x,y,g,KOHLE,bool(l))
b.mensch(.45,.22,.42,WEISS,(-.18,.14),(.12,-.04),speer=((-.20,.30),(-.14,.72))); b.mensch(.56,.22,.40,WEISS,(.18,.14),(-.12,-.04),speer=((.20,.30),(.14,.72))); b.ab('blutnacht')
b=Bild(); b.tier(le,.52,.52,.92,OCKER,True); 
for _ in range(70):
    x,y=rng.uniform(.18,.84),rng.uniform(.42,.66); i,j=int((1-y)*R),int(x*R)
    if b.a[i,j]>.3: b.punkt(x,y,rng.uniform(.006,.011),KOHLE)
b.strich([(.20,.74),(.27,.60)],.007,ROT); b.strich([(.62,.86),(.54,.60)],.006,KOHLE); b.ab('narbe')
b=Bild(); b.tier(ba,.56,.50,.98,ROT,True); b.mensch(.13,.25,.42,KOHLE,(.18,.13),(-.12,-.06)); b.strich([(.205,.44),(.235,.52)],.008,KOHLE); [b.strich([(.232+.010*i,.52),(.226+.016*i,.58+.012*(i%2))],.006,OCKER) for i in range(3)]; b.ab('baer')
b=Bild() # das Tal: Berge, Fluss, Sonne, Herde
b.strich([(.05,.55),(.20,.78),(.30,.62),(.46,.88),(.62,.60),(.78,.80),(.95,.55)],.010,KOHLE); b.strich([(.46,.60),(.52,.48),(.40,.36),(.55,.22),(.46,.08)],.017,OCKER); b.punkt(.80,.90,.045,ROT)
for x,y,l in((.20,.40,0),(.76,.42,1),(.22,.20,0),(.78,.20,1)): b.tier(gs,x,y,.34,ROT,bool(l))
b.ab('tal')
if os.path.exists(f'{A}/wolf.gltf'): # Eiszeit
    rt=umriss('rentier',(-.6,-.35,.5,.25),-.10); wf=umriss('wolf',(-.35,.25,.3,-.2),.1)
    b=Bild()
    for x,y,g,c in((.66,.60,.62,OCKER),(.42,.40,.66,ROT)): b.tier(rt,x,y,g,c)
    b.mensch(.12,.24,.52,KOHLE,(.21,.09),(-.16,.05),.14,((-.10,.44),(.42,.50))); b.ab('eisjagd')
    b=Bild()
    for x,y,g,c,l in((.25,.72,.50,KOHLE,0),(.74,.70,.50,KOHLE,1),(.20,.26,.52,KOHLE,0),(.80,.26,.52,KOHLE,1)): b.tier(wf,x,y,g,c,bool(l))
    b.mensch(.42,.42,.36,ROT,(-.16,.14),(.14,-.10)); b.strich([(.52,.36),(.54,.47),(.565,.36),(.58,.45),(.60,.36)],.014,OCKER); b.ab('woelfe')
if os.path.exists(f'{A}/mammut.gltf'): # der Berg, der geht: gross, drei kleine Jaeger davor
    mm=umriss('mammut',(-.12,.10,.14,-.10)); b=Bild(); b.tier(mm,.58,.56,.98,ROT,True)
    for x,y,g in((.10,.24,.36),(.24,.17,.34),(.38,.13,.32)): b.mensch(x,y,g,KOHLE,(.20,.10),(-.14,.04),.12,((-.08,.44),(.46,.60)))
    b.strich([(.50,.12),(.60,.05),(.76,.05),(.86,.12)],.008,OCKER); b.strich([(.215,.505),(.150,.440),(.085,.440),(.045,.500),(.050,.565)],.011,WEISS); b.strich([(.215,.490),(.150,.425),(.080,.425),(.032,.495)],.004,KOHLE); b.ab('mammut')
print('FERTIG')
