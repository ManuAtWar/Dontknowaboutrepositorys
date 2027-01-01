# Baut Gazelle, Leopard und Tuepfelhyaene fuer "Das Tal" komplett per Skript (Blender 5): Form, Skelett, Fellbild
# Aufruf: blender -b --factory-startup --python tools/tiere_bauen.py -- <Zielordner>
import bpy, bmesh, sys, math, os
import numpy as np
from mathutils import Vector, Quaternion
from mathutils.kdtree import KDTree
OUT=sys.argv[sys.argv.index('--')+1]; os.makedirs(OUT,exist_ok=True)
P=lambda x,f,z:Vector((x,-f,z))   # f = nach vorn, z = hoch
SEG=20
def tube(bm,pts,part=0,SEG=SEG):
    """Schlauch: [(x,f,z,rx,rn)], rx seitlich, rn in der Ebene der Laengsachse"""
    if len(pts)<40: # Zwischenringe auf weicher Kurve
        q=[pts[0]]+list(pts)+[pts[-1]]; o=[]
        for i in range(1,len(q)-2):
            for k in range(4):
                u=k/4; o.append(tuple(.5*(2*b+(c_-a)*u+(2*a-5*b+4*c_-d)*u*u+(3*b-a-3*c_+d)*u**3) if j<3 else b+(c_-b)*u*u*(3-2*u) for j,(a,b,c_,d) in enumerate(zip(q[i-1],q[i],q[i+1],q[i+2]))))
        pts=o+[tuple(pts[-1])]
    c=[P(*p[:3]) for p in pts]; rings=[]
    for i,p in enumerate(pts):
        t=(c[min(i+1,len(c)-1)]-c[max(i-1,0)]).normalized(); x=Vector((1,0,0)); x=(x-t*x.dot(t)).normalized(); n=t.cross(x)
        rings.append([bm.verts.new(c[i]+x*math.cos(a)*p[3]+n*math.sin(a)*p[4]) for a in [2*math.pi*k/SEG for k in range(SEG)]])
    for a,b in zip(rings,rings[1:]):
        for k in range(SEG): bm.faces.new((a[k],a[(k+1)%SEG],b[(k+1)%SEG],b[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
def ball(bm,c,r,rot=0.0):
    m=bmesh.ops.create_uvsphere(bm,u_segments=16,v_segments=10,radius=1)
    q=Quaternion((1,0,0),rot)
    for v in m['verts']: v.co=P(*c)+q@Vector((v.co.x*r[0],v.co.y*r[1],v.co.z*r[2]))
def mirror(l): return [(-p[0],)+tuple(p[1:]) for p in l]
def noise3(p,f,seed):
    """glattes Rauschen, p: n x 3, f: Frequenz je Achse"""
    q=p*np.array(f)+seed*17.3; i=np.floor(q).astype(int); u=q-i; u=u*u*(3-2*u); o=0
    for d in range(8):
        k=np.array([d&1,d>>1&1,d>>2&1]); h=i+k; n=(h[:,0]*374761393+h[:,1]*668265263+h[:,2]*2147483647+seed*144665)&0x7fffffff
        n=((n^(n>>13))*1274126177)&0x7fffffff; v=((n^(n>>16))&0xffff)/65535.0
        o=o+v*np.prod(np.where(k,u,1-u),axis=1)
    return o
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
mix=lambda a,b,t:a+(np.array(b)-a)*t[:,None]

def build(name,cat):
    ma=name=='mammut' # Koerper wie der Baer behandelt, aber eigene Form, Ruessel, Stosszaehne, Haarrock
    ba=name in('baer','mammut') # massig, dicke Beine, Buckel, Stummelschwanz, einfarbig zottig
    re=name=='rentier'; hu=name=='hund'; wo=name=='wolf' or hu; loew=name=='loewe' # Eiszeit; der Hund ist ein Wolf mit anderem Fell
    sf=name=='schaf'; sw=name=='schwein'; hir=name=='hirsch' # erste Bauern
    hy=name=='hyaene' # Huefte tief, Hals kraeftig, runde grosse Ohren, volle Tupfen
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    bm=bmesh.new(); J={}
    if not cat:
        body=[(-.47,.560,.025,.04),(-.43,.560,.066,.082),(-.33,.555,.092,.110),(-.18,.562,.092,.094),(-.05,.540,.108,.116),(.08,.515,.112,.142),(.19,.505,.100,.154),(.28,.520,.084,.142),(.35,.550,.064,.108),(.40,.575,.036,.06)]
        neck=[(.27,.58,.068,.116),(.355,.675,.049,.086),(.42,.77,.040,.058),(.455,.86,.038,.050),(.47,.915,.034,.044)]
        head=[(.435,.925,.026,.030),(.475,.925,.043,.048),(.52,.905,.044,.052),(.565,.878,.034,.043),(.61,.848,.026,.033),(.65,.822,.0215,.0265),(.678,.804,.017,.020),(.688,.798,.009,.011)]
        fl=dict(x=.066,j=[(.215,.60),(.150,.405),(.215,.235),(.208,.075),(.232,.012)],r=[(.030,.060),(.034,.050),(.030,.036),(.0185,.023),(.0165,.021),(.0125,.0145),(.0118,.0140),(.0155,.0175),(.0125,.0150),(.0165,.0215)])
        hl=dict(x=.068,j=[(-.330,.575),(-.215,.430),(-.400,.275),(-.360,.080),(-.332,.012)],r=[(.050,.100),(.056,.096),(.044,.062),(.027,.036),(.0165,.0265),(.0130,.0170),(.0125,.0155),(.0160,.0180),(.0130,.0150),(.0165,.0215)])
        tail=[(-.455,.60),(-.485,.565),(-.505,.51),(-.512,.45),(-.512,.40)]; tr=[.016,.014,.012,.010,.004]
        spine=[(-.36,.575),(-.15,.58),(.08,.575),(.25,.575),(.36,.69),(.45,.885),(.68,.81)]
        ear=(.036,.462,.955); vox=.0052; tris=17000
    else:
        body=[(-.61,.515,.035,.05),(-.55,.51,.088,.098),(-.42,.510,.108,.126),(-.22,.512,.100,.108),(-.02,.492,.118,.134),(.18,.468,.122,.166),(.34,.475,.110,.160),(.45,.500,.084,.118),(.50,.52,.05,.07)]
        neck=[(.34,.54,.100,.125),(.46,.59,.088,.102),(.55,.635,.080,.086),(.60,.655,.072,.076)]
        head=[(.555,.665,.050,.055),(.60,.675,.080,.078),(.65,.675,.087,.081),(.695,.660,.074,.068),(.735,.642,.054,.052),(.765,.632,.049,.045),(.790,.627,.041,.038),(.803,.624,.020,.021)]
        fl=dict(x=.098,j=[(.29,.575),(.205,.370),(.262,.150),(.272,.045),(.325,.022)],r=[(.045,.085),(.052,.078),(.050,.060),(.038,.046),(.036,.042),(.027,.032),(.028,.031),(.034,.032),(.040,.027),(.034,.020)])
        hl=dict(x=.092,j=[(-.43,.550),(-.290,.385),(-.500,.205),(-.468,.048),(-.415,.022)],r=[(.065,.120),(.072,.118),(.058,.078),(.038,.050),(.026,.038),(.024,.030),(.026,.028),(.032,.030),(.038,.026),(.032,.020)])
        tail=[(-.585,.545),(-.68,.46),(-.76,.34),(-.86,.24),(-1.0,.19),(-1.14,.19),(-1.26,.235)]; tr=[.034,.030,.028,.027,.026,.025,.016]
        spine=[(-.45,.56),(-.20,.56),(.06,.56),(.28,.56),(.44,.60),(.585,.665),(.81,.62)]
        ear=(.062,.612,.742); vox=.0075; tris=17000
    if hy:
        dz=lambda f:-.085*float(1-ss(-.50,.30,f))
        body=[(f,z+dz(f),a,b) for f,z,a,b in body]; spine=[(f,z+dz(f)) for f,z in spine]
        neck=[(.08,.500,.085,.115),(.21,.528,.108,.142)]+[(f,z+.016,a*1.16,b*1.22) for f,z,a,b in neck]; head=[(f,z,a*(1.0 if f<.68 else 1.12),b*(1.0 if f<.68 else 1.12)) for f,z,a,b in head]
        hl['j']=[(f*(.96),z*(.85 if z>.1 else 1)) for f,z in hl['j']]; hl['r']=[(a*.86,b*.86) for a,b in hl['r']]
        tail=[(-.575,.455),(-.625,.41),(-.665,.35),(-.690,.29),(-.705,.24),(-.712,.20),(-.715,.165)]; tr=[.028,.030,.034,.036,.034,.028,.012]
        ear=(.062,.600,.738)
    if re: # schwer, dicker Hals mit Maehne, breite Hufe, kurzer Schwanz
        body=[(f,z-.006,a*1.26,b*1.15) for f,z,a,b in body]; neck=[(f,z-(.020 if i<3 else .004),a*(1.42 if i<3 else 1.22),b*(1.52 if i<3 else 1.25)) for i,(f,z,a,b) in enumerate(neck)]
        head=[(f,z,a*(1.16 if f<.6 else 1.42),b*(1.10 if f<.6 else 1.28)) for f,z,a,b in head]; fl['r']=[(a*1.28,b*1.22) for a,b in fl['r']]; hl['r']=[(a*1.25,b*1.18) for a,b in hl['r']]
        tail=[(-.455,.595),(-.485,.575),(-.502,.548),(-.508,.520)]; tr=[.020,.022,.018,.007]; ear=(.044,.452,.940); tris=20000
    if wo: # schmal und hochbeinig, Halskrause, buschiger Schwanz
        body=[(f,z+.012,a*.86,b*(.86 if f<.05 else .96)) for f,z,a,b in body]; neck=[(.08,.520,.070,.095),(.21,.545,.088,.118)]+[(f,z+.006,a*1.08,b*1.12) for f,z,a,b in neck]
        fl['r']=[(a*.80,b*.80) for a,b in fl['r']]; hl['r']=[(a*.82,b*.82) for a,b in hl['r']]; fl['x']*=.80; hl['x']*=.84
        tail=[(-.585,.545),(-.655,.485),(-.710,.405),(-.745,.320),(-.765,.240),(-.772,.165)]; tr=[.030,.044,.054,.054,.042,.012]; ear=(.050,.612,.735)
    if hu: # kleiner Ringelschwanz, kuerzeres Fell
        tail=[(-.585,.545),(-.650,.580),(-.700,.630),(-.715,.690),(-.685,.735),(-.640,.735)]; tr=[.028,.034,.038,.036,.028,.010]; body=[(f,z,a*1.06,b*.97) for f,z,a,b in body]
    if sf: # Wildschaf: rund, kraeftiger Hals
        body=[(f,z-.004,a*1.30,b*1.14) for f,z,a,b in body]; neck=[(f,z-(.014 if i<3 else .002),a*(1.50 if i<3 else 1.30),b*(1.40 if i<3 else 1.18)) for i,(f,z,a,b) in enumerate(neck)]
        head=[(f,z,a*(1.12 if f<.6 else 1.25),b*(1.10 if f<.6 else 1.22)) for f,z,a,b in head]; fl['r']=[(a*1.16,b*1.14) for a,b in fl['r']]; hl['r']=[(a*1.14,b*1.12) for a,b in hl['r']]
        tail=[(-.455,.595),(-.482,.570),(-.496,.540),(-.500,.505)]; tr=[.018,.018,.015,.006]; ear=(.046,.455,.925)
    if hir: # Rothirsch: schlank, Halsmaehne
        body=[(f,z,a*1.10,b*1.06) for f,z,a,b in body]; neck=[(f,z-(.012 if i<3 else .002),a*(1.34 if i<3 else 1.16),b*(1.36 if i<3 else 1.16)) for i,(f,z,a,b) in enumerate(neck)]
        head=[(f,z,a*1.08,b*1.06) for f,z,a,b in head]; fl['r']=[(a*1.08,b*1.06) for a,b in fl['r']]; hl['r']=[(a*1.08,b*1.05) for a,b in hl['r']]
        tail=[(-.455,.595),(-.483,.570),(-.498,.535),(-.502,.500)]; tr=[.017,.017,.014,.006]; ear=(.044,.452,.945)
    if sw: # Keil: vorn hoch und schwer, hinten schmal, langer tiefer Kopf
        body=[(-.50,.465,.03,.05),(-.46,.470,.085,.110),(-.34,.475,.118,.155),(-.16,.482,.130,.168),(.02,.492,.138,.186),(.17,.508,.138,.205),(.29,.520,.122,.196),(.37,.520,.098,.155),(.42,.515,.06,.10)]
        neck=[(.20,.520,.126,.196),(.34,.518,.110,.168),(.44,.502,.096,.138),(.50,.487,.08,.110)]
        head=[(.40,.510,.06,.09),(.47,.505,.086,.122),(.54,.482,.077,.106),(.61,.447,.059,.079),(.68,.411,.044,.056),(.74,.383,.036,.044),(.785,.365,.034,.040),(.800,.360,.030,.035)]
        fl=dict(x=.080,j=[(.205,.470),(.155,.315),(.205,.178),(.200,.062),(.222,.012)],r=[(.046,.085),(.050,.070),(.042,.050),(.026,.031),(.022,.027),(.0165,.0195),(.0155,.0185),(.0190,.0210),(.0160,.0185),(.0190,.0240)])
        hl=dict(x=.076,j=[(-.335,.450),(-.230,.330),(-.390,.208),(-.355,.066),(-.330,.012)],r=[(.060,.110),(.062,.100),(.048,.064),(.031,.040),(.021,.030),(.0165,.0205),(.0155,.0185),(.0190,.0210),(.0160,.0180),(.0190,.0240)])
        tail=[(-.485,.505),(-.520,.475),(-.538,.425),(-.543,.370),(-.545,.315)]; tr=[.013,.010,.008,.010,.005]
        spine=[(-.38,.505),(-.16,.515),(.06,.525),(.24,.530),(.37,.520),(.46,.500),(.78,.368)]; ear=(.056,.445,.600); tris=18000
        ball(bm,(0,.10,.640),(.055,.26,.075)) # Kamm
    if loew: # schwer, grosser Kopf, Quaste
        body=[(f,z,a*1.14,b*1.10) for f,z,a,b in body]; neck=[(.06,.500,.085,.115),(.20,.525,.112,.145)]+[(f,z-.004,a*1.18,b*1.16) for f,z,a,b in neck]; head=[(f,z,a*1.10,b*1.10) for f,z,a,b in head]
        fl['r']=[(a*1.14,b*1.12) for a,b in fl['r']]; hl['r']=[(a*1.12,b*1.10) for a,b in hl['r']]; tr=[.034,.028,.024,.022,.022,.036,.012]
    if ba:
        body=[(f,z-.030-.020*math.cos(f*3),a*1.62,b*(1.52 if f<.2 else 1.38)) for f,z,a,b in body]; neck=[(.16,.535,.150,.195),(.28,.560,.158,.195)]+[(f,z-.012,a*1.62,b*1.60) for f,z,a,b in neck]
        head=[(f,z,a*w,b*h) for (f,z,a,b),w,h in zip(head,(1.5,1.42,1.32,1.10,.98,.98,1.0,1.05),(1.5,1.34,1.18,1.06,1.08,1.16,1.18,1.1))]
        fl['r']=[(a*k,b*k) for (a,b),k in zip(fl['r'],(1.35,1.45,1.6,1.8,1.85,2.1,2.0,1.6,1.45,1.4))]; hl['r']=[(a*k,b*k) for (a,b),k in zip(hl['r'],(1.3,1.35,1.5,1.7,2.0,2.1,2.0,1.6,1.45,1.4))]
        fl['x']*=1.22; hl['x']*=1.22; tail=[(-.60,.54),(-.635,.515),(-.665,.485),(-.69,.455)]; tr=[.040,.038,.030,.014]; ear=(.086,.592,.752)
        if not ma: ball(bm,(0,.24,.640),(.135,.20,.095)); ball(bm,(0,-.40,.55),(.150,.20,.140)); ball(bm,(0,-.10,.565),(.150,.36,.115)) # Buckel, Hinterteil, Ruecken
        if not ma:
            for s in (-1,1): ball(bm,(s*.070,.630,.635),(.052,.070,.060)) # Backen
    if ma:
        body=[(-.53,.50,.05,.08),(-.49,.505,.125,.150),(-.37,.520,.170,.185),(-.19,.545,.190,.200),(.0,.565,.195,.215),(.16,.590,.185,.225),(.30,.605,.160,.205),(.40,.62,.12,.16),(.46,.63,.07,.10)]
        neck=[(.26,.640,.150,.175),(.39,.675,.135,.155),(.49,.700,.120,.140),(.55,.71,.10,.12)]
        head=[(.45,.72,.07,.09),(.51,.735,.110,.150),(.59,.725,.120,.170),(.66,.685,.102,.145),(.71,.635,.078,.100),(.74,.600,.060,.070),(.757,.575,.040,.045)]
        fl=dict(x=.112,j=[(.245,.560),(.215,.360),(.248,.155),(.254,.052),(.282,.022)],r=[(.085,.110),(.085,.100),(.074,.082),(.066,.070),(.062,.066),(.060,.064),(.064,.068),(.068,.070),(.068,.062),(.056,.040)])
        hl=dict(x=.108,j=[(-.400,.545),(-.330,.365),(-.425,.180),(-.410,.052),(-.380,.022)],r=[(.090,.130),(.092,.120),(.078,.092),(.066,.074),(.060,.068),(.058,.062),(.062,.066),(.066,.068),(.066,.060),(.054,.040)])
        tail=[(-.525,.58),(-.565,.52),(-.580,.44),(-.583,.37),(-.583,.30)]; tr=[.026,.020,.016,.020,.008]
        spine=[(-.42,.60),(-.18,.62),(.06,.64),(.28,.65),(.42,.69),(.53,.715),(.77,.62)]; ear=(.112,.560,.735); tris=22000
        ball(bm,(0,.565,.845),(.080,.085,.085)); ball(bm,(0,.22,.745),(.115,.17,.105)); ball(bm,(0,-.05,.690),(.13,.30,.09)); ball(bm,(0,-.40,.57),(.150,.13,.130))
    tube(bm,[(0,)+p for p in body]); tube(bm,[(0,)+p for p in neck]); tube(bm,[(0,)+p for p in head])
    def leg(L,s):
        j=L['j']; r=L['r']; pts=[]
        for i in range(4):
            a,b=j[i],j[i+1]; m=.5 if i else .45
            x=lambda q:s*(L['x']-(.010 if q>1 else 0)*(1 if not cat else .4))
            pts.append((x(i),a[0],a[1],*r[2*i])); pts.append((x(i+m),a[0]+(b[0]-a[0])*m,a[1]+(b[1]-a[1])*m,*r[2*i+1]))
        e=j[4]; pts.append((x(4),e[0],e[1],*r[9])); tube(bm,pts)
        if ma: # runde Saeulenfuesse mit Naegeln
            ball(bm,(x(4),e[0]-.022,.030),(.066,.068,.030))
            for k in (-1,0,1): ball(bm,(x(4)+k*.030,e[0]+.036-abs(k)*.012,.018),(.016,.012,.016))
        elif cat: # Pfote mit vier Zehen
            for k in range(4):
                dx=(k-1.5)*.019; f=e[0]+.008-abs(k-1.5)*.009; ball(bm,(x(4)+dx,f,.021),(.0125,.026,.017))
            ball(bm,(x(4),e[0]-.032,.020),(.030,.030,.018))
        else:
            for k in (-1,1): ball(bm,(x(4)+k*.0085,e[0]+.006,.014),(.0095,.022,.015),.25) # gespaltener Huf
            ball(bm,(x(3),j[3][0]-.018,j[3][1]-.004),(.006,.007,.009))
    for s in (-1,1):
        leg(fl,s); leg(hl,s)
        k=1.0 if not cat else 1.25
        ball(bm,(s*fl['x']*.86,fl['j'][0][0]+.015*k,fl['j'][0][1]-.085*k),(.040*k,.075*k,.115*k),-.35) # Schulter
        ball(bm,(s*hl['x']*.80,hl['j'][0][0]-.01,hl['j'][0][1]-.06),(.046*k,.095*k,.115*k),.30)      # Keule
        a,b=fl['j'][0],hl['j'][0]
        if ma: pass
        elif cat:
            ball(bm,(s*.060,a[0]-.015,a[1]+.018),(.034,.085,.052),.4)      # Schulterblatt
            ball(bm,(s*.112,a[0]-.055,a[1]-.085),(.034,.050,.088),-.45)    # Oberarm
            ball(bm,(s*.098,b[0]+.015,b[1]-.035),(.046,.100,.098),.55)     # Keule vorn
            ball(bm,(s*.070,b[0]-.075,b[1]-.025),(.044,.062,.098),-.25)    # Keule hinten
        else:
            ball(bm,(s*.046,a[0]-.010,a[1]+.004),(.026,.058,.050),.4)
            ball(bm,(s*.079,a[0]-.050,a[1]-.090),(.022,.034,.066),-.5)
            ball(bm,(s*.078,b[0]+.020,b[1]-.045),(.034,.078,.082),.55)
            ball(bm,(s*.056,b[0]-.062,b[1]-.030),(.034,.050,.088),-.25)
        if ma: ball(bm,(s*.062,.690,.600),(.040,.055,.050)) # Wurzel der Stosszaehne
        elif cat:
            ball(bm,(s*.046,.665,.655),(.040,.050,.038)); ball(bm,(s*.022,.778,.612),(.026,.027,.022)); ball(bm,(s*.044,.703,.695),(.027,.030,.013),.55); ball(bm,(s*.058,.640,.690),(.030,.045,.034))
        elif not sw:
            ball(bm,(s*.027,.515,.925),(.017,.028,.016),.5); ball(bm,(s*.020,.51,.880),(.022,.046,.030),.5)
    if cat and not ma: ball(bm,(0,.798,.636),(.015,.013,.010)); ball(bm,(0,.768,.590),(.027,.028,.016))
    tube(bm,[(0,p[0],p[1],r,r) for p,r in zip(tail,tr)])
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free(); ob=bpy.data.objects.new(name,me); bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active=ob; ob.select_set(True)
    def ap(t,**k):
        m=ob.modifiers.new('m',t); [setattr(m,a,b) for a,b in k.items()]; bpy.ops.object.modifier_apply(modifier=m.name)
    ap('REMESH',mode='VOXEL',voxel_size=vox); ap('SMOOTH',factor=.5,iterations=7 if cat else 5)
    WX=lambda f:.62*np.maximum(f-.715,0) # Wolf: Schnauze laenger und schmaler
    if wo:
        for v in ob.data.vertices:
            f=-v.co.y; u=float(ss(.70,.76,f)); v.co.y-=float(WX(f)); v.co.x*=1-.16*u; v.co.z+=(.006*u)
    vg=ob.vertex_groups.new(name='rumpf'); lim=(.34,.34,.50) if sw else (.40,.36,.50) if not cat else (.36,.52,.56)
    for v in ob.data.vertices:
        f_,z_=-v.co.y,v.co.z; w=min(1,max(0,(z_-lim[0])/.07))*min(1,max(0,(lim[1]+.06-f_)/.08))*min(1,max(0,(f_+lim[2])/.06))
        if w>0: vg.add([v.index],w,'REPLACE')
    ap('SMOOTH',factor=.5,iterations=13,vertex_group='rumpf'); ob.vertex_groups.clear()
    n=sum(len(p.vertices)-2 for p in ob.data.polygons); ap('DECIMATE',ratio=min(1,tris/n)); 
    me=ob.data; nbody=len(me.vertices)
    ziel=(.0385,.522,.913,.0130,.86,.50) if not cat else (.0400,.716,.676,.0150,.60,.79)
    if ma: ziel=(.085,.665,.690,.0100,.80,.55)
    if sw: ziel=(.060,.575,.505,.0092,.86,.42)
    dr=Vector((ziel[4],-ziel[5],.10)).normalized(); bpy.context.view_layer.update(); hit=ob.ray_cast(P(*ziel[:3])+dr*.15,-dr)
    assert hit[0]; q=hit[1]-dr*ziel[3]*(.50 if not cat else .62); eye=(q.x,-q.y,q.z,ziel[3]); print('Auge',eye)
    # ---- Einzelteile, die nicht verschmelzen: Ohren, Hoerner, Augen (Kennung je Punkt)
    bm=bmesh.new(); bm.from_mesh(me); pid=bm.verts.layers.int.new('teil'); done=set(bm.verts)
    def mark(k):
        for v in bm.verts:
            if v not in done: v[pid]=k; done.add(v)
    ex,ef,ez=ear
    for s in (-1,1):
        H,Wd=(.078,.034) if sw else (.085,.026) if sf else (.100,.030) if not cat else (.095,.050) if ma else ((.088,.050) if hy else (.046,.040) if ba else (.086,.040) if wo else (.050,.032)); ax=Vector((s*.62,.42,.66)).normalized() if not cat and not sw else Vector((s*.42,.16,.88)).normalized() if sw else Vector((s*.52,.50,-.62)).normalized() if ma else Vector((s*.42,.10,.90)).normalized()
        front=Vector((s*.35,-1,.1)); front=(front-ax*front.dot(ax)).normalized(); side=ax.cross(front); g=[]
        for sh in (0,1):
            for i in range(9):
                u=i/8; w=Wd*(math.sin(math.pi*min(1,u*.86+.14))**.75 if not cat else (1-u*.97)**.72*(.8+.2*math.sin(math.pi*min(1,u*1.6))) if wo else math.sqrt(max(0,1-(u*.98)**2.6))); row=[]
                for k in range(9):
                    a=(k/8-.5)*2; cup=.55*w*(1-a*a); row.append(bm.verts.new(P(s*ex,ef,ez)+ax*(H*u-.012)+side*w*a-front*(cup+(.0035 if sh else 0)*(1-a*a*.8))))
                g.append(row)
        for sh in (0,1):
            for i in range(8):
                for k in range(8):
                    q=(g[sh*9+i][k],g[sh*9+i][k+1],g[sh*9+i+1][k+1],g[sh*9+i+1][k]); bm.faces.new(q if sh==0 else q[::-1])
        for sh in (0,1):
            for r in g[sh*9:sh*9+9]:
                for v in r: v[pid]=1+sh; done.add(v)   # 1 innen, 2 aussen
        if ma: # Stosszahn: hinaus, nach vorn, im Bogen hoch und wieder zueinander
            q=[(.058,.700,.575),(.085,.745,.470),(.130,.830,.375),(.172,.945,.325),(.190,1.065,.340),(.170,1.160,.410),(.120,1.205,.505),(.070,1.195,.585)]
            tube(bm,[(s*a,b,c,.0245*(1-i/7)**.55+.0035,.0245*(1-i/7)**.55+.0035) for i,(a,b,c) in enumerate(q)],SEG=14); mark(3)
        elif re: # Geweih: Hauptstange nach hinten, oben und vorn, dazu Sprossen
            st=lambda u:(s*(.026+.20*math.sin(u*2.0)),.478-.17*math.sin(u*2.6)+.16*u**3,.945+.50*u-.05*math.sin(u*3.1)); pts=[]
            for i in range(8):
                u=i/7; r=.0145*(1-u)**.55+.0022; pts.append((*st(u),r,r*1.05))
            tube(bm,pts,SEG=9)
            for u,d,l,r in ((.03,(.10,.80,.12),.17,.0085),(.05,(.55,.62,.25),.10,.007),(.20,(.05,.80,.55),.19,.0085),(.46,(.10,-.75,.60),.09,.007),(.70,(-.15,.80,.75),.12,.007),(.82,(-.25,.55,.95),.11,.006),(.92,(-.30,.10,1.0),.09,.005)):
                a=st(u); n=(d[0]**2+d[1]**2+d[2]**2)**.5; q=[]
                for i in range(4):
                    w=i/3; q.append((a[0]+s*d[0]/n*l*w,a[1]+d[1]/n*l*w,a[2]+d[2]/n*l*w+.030*w*w,r*(1-w)**.6+.0015,r*(1-w)**.6+.0015))
                tube(bm,q,SEG=7)
                if u in(.03,.20): # kleine Schaufel vorn
                    for k in (-1,0,1):
                        e=q[2]; g=[(e[0]+s*.004*k,e[1]+(.040-.008*abs(k))*i/2,e[2]+k*.022*i/2+.012*i/2,.0055*(1-i/2)**.6+.001,.0055*(1-i/2)**.6+.001) for i in range(3)]; tube(bm,g,SEG=6)
            mark(3)
        elif sf: # Schnecke: vom Scheitel nach hinten, unten und wieder nach vorn
            pts=[]
            for i in range(60):
                u=i/59; a=1.15-u*5.3; rr=.098*(1-.30*u); r=(.0265*(1-u)**.62+.0022)*(1+(.07*math.sin(u*2*math.pi*19) if u<.85 else 0))
                pts.append((s*(.022+.085*u**.8+.020*math.sin(u*3)),.452+rr*math.cos(a)-.035,.920+rr*math.sin(a)-.020*u,r*.86,r))
            tube(bm,pts,SEG=14); mark(3)
        elif hir: # Geweih: geschwungene Stangen mit Augsprosse, Mittelsprosse und Krone
            st=lambda u:(s*(.024+.165*math.sin(u*1.75)-.020*u**3),.480-.150*math.sin(u*2.3)+.085*u**2,.948+.53*u); pts=[]
            for i in range(9):
                u=i/8; r=.0130*(1-u)**.5+.0024; pts.append((*st(u),r,r))
            tube(bm,pts,SEG=9)
            for u,d,l,r in ((.04,(.20,.85,.35),.15,.0078),(.13,(.30,.80,.50),.10,.0062),(.45,(.30,.80,.55),.13,.0068),(.78,(.35,.55,.80),.12,.0060),(.86,(-.50,.20,.85),.10,.0055),(.90,(.10,-.55,.85),.09,.0050)):
                a=st(u); n=(d[0]**2+d[1]**2+d[2]**2)**.5; q=[]
                for i in range(5):
                    w=i/4; q.append((a[0]+s*d[0]/n*l*w,a[1]+d[1]/n*l*w,a[2]+d[2]/n*l*w+.032*w*w,r*(1-w)**.6+.0012,r*(1-w)**.6+.0012))
                tube(bm,q,SEG=7)
            mark(3)
        elif sw: # Hauer: kurz, aus dem Kiefer nach aussen und oben
            tube(bm,[(s*a,b,c,r,r) for a,b,c,r in((.026,.690,.368,.0075),(.044,.702,.372,.0070),(.053,.712,.390,.0058),(.055,.716,.410,.0042),(.050,.714,.428,.0015))],SEG=8); mark(3)
        elif not cat: # geringelte Hoerner
            pts=[]
            for i in range(46):
                u=i/45; r=.0125*(1-u)**.6+.0012; r*=1+(.13*math.sin(u*2*math.pi*15) if u<.72 else 0)
                pts.append((s*(.020+.030*u+.022*math.sin(u*math.pi)),.490-.115*math.sin(u*2.3)+.055*u*u*1.4,.945+.27*u,r,r))
            tube(bm,pts); mark(3)
    for s in (-1,1): ball(bm,(s*eye[0],eye[1],eye[2]),(eye[3],)*3); mark(4)
    bmesh.ops.recalc_face_normals(bm,faces=[f for f in bm.faces if f.verts[0][pid] in(0,3,4)])
    if ma: # Ruessel und Haarrock
        q=[(.690,.640,.060),(.745,.585,.054),(.785,.490,.044),(.800,.385,.036),(.795,.280,.030),(.800,.190,.025),(.835,.130,.022),(.880,.125,.018),(.905,.150,.014)]
        tube(bm,[(0,a,b,r*1.06,r) for a,b,r in q],SEG=18); mark(6)
        q=np.random.default_rng(8)
        def haar(x,f,z,l,w):
            a=P(x,f,z); d=Vector((q.normal()*.10+math.copysign(.10,x),q.normal()*.14,-1)).normalized(); s_=Vector((q.normal()*.5,1,0)).normalized()*w; m=a+d*l*.55+Vector((math.copysign(.006,x),0,0))
            v=[bm.verts.new(p) for p in(a-s_,a+s_,m+s_*.7,m-s_*.7,a+d*l)]; bm.faces.new(v[:4]); bm.faces.new((v[3],v[2],v[4]))
        for i in range(2400): # Bauch und Flanken
            f=q.uniform(-.50,.46); u=q.uniform(0,1); sd=q.choice((-1,1)); br=.185*(1-abs(f+.02)**2.4*2.2); haar(sd*br*(.55+.45*u),f,.375+.30*u*u+q.uniform(-.03,.03),q.uniform(.11,.22)*(.75+.25*math.cos(f*3)),q.uniform(.0028,.0065))
        for i in range(260): # Kehle
            haar(q.choice((-1,1))*q.uniform(.01,.085),q.uniform(.46,.66),q.uniform(.55,.62),q.uniform(.09,.17),q.uniform(.0025,.0055))
        for i in range(60): haar(q.normal()*.010+.0001,-.583+q.normal()*.008,.33,q.uniform(.08,.14),.004)
        mark(7)
    if sw: # Borsten auf dem Kamm, hinten spitz
        q=np.random.default_rng(6); hz=lambda f:np.interp(f,[-.42,-.20,0,.14,.28,.40,.50],[.590,.640,.690,.712,.705,.655,.600])
        for i in range(1500):
            f=q.uniform(-.40,.50); x=q.normal()*.020; a=P(x,f,float(hz(f))-.020-abs(x)*.5); d=Vector((x*6+q.normal()*.10,.75+q.normal()*.14,.62)).normalized(); l=q.uniform(.045,.085)*(1.25-.9*abs(f-.10)); w=Vector((.0016,0,0))
            bm.faces.new([bm.verts.new(v) for v in(a-w,a+w,a+d*l)])
        mark(7)
    if cat and not wo and not ma: # Schnurrhaare
        for s in (-1,1):
            for k in range(7):
                a=P(s*.034,.780-.004*(k%3),.618+.004*(k//3)); d=Vector((s,.10+.32*(k%3),-.42+.30*(k//3))).normalized()*.062; w=Vector((0,0,.00022))
                bm.faces.new([bm.verts.new(q) for q in (a-w,a+w,a+d*.6+w*.6-Vector((0,0,.006)),a+d-Vector((0,0,.018)))])
        mark(5)
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=True
    # ---- Skelett
    arm=bpy.data.objects.new('rig',bpy.data.armatures.new('rig')); bpy.context.collection.objects.link(arm); bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT'); eb=arm.data.edit_bones
    def bone(n,a,b,par=None):
        e=eb.new(n); e.head=P(*a); e.tail=P(*b); e.parent=eb.get(par) if par else None; return e
    sp=['becken','ruecken','brust','hals1','hals2','kopf']; sp_=spine
    for i,n in enumerate(['becken','ruecken','brust']): bone(n,(0,*sp_[i]),(0,*sp_[i+1]),['',]and ([None,'becken','ruecken'][i]))
    for i,n in enumerate(['hals1','hals2','kopf']): bone(n,(0,*sp_[i+3]),(0,*sp_[i+4]) if i<3 else None,['brust','hals1','hals2'][i])
    tl=[tail[0],tail[len(tail)//3],tail[2*len(tail)//3],tail[-1]]
    for i in range(3): bone(f'schwanz{i+1}',(0,*tl[i]),(0,*tl[i+1]),'becken' if i==0 else f'schwanz{i}')
    if ma:
        for i,(a,b) in enumerate((((.700,.630),(.790,.450)),((.790,.450),(.797,.270)),((.797,.270),(.900,.150)))): bone(f'ruessel{i+1}',(0,*a),(0,*b),'kopf' if i==0 else f'ruessel{i}')
    for s,c in ((-1,'r'),(1,'l')):
        for L,k,par in ((fl,'v','brust'),(hl,'h','becken')):
            nm=['ober','unter','mittel','fuss']
            for i in range(4):
                a,b=L['j'][i],L['j'][i+1]; bone(f'{nm[i]}_{k}{c}',(s*L['x'],*a),(s*L['x'],*b),par if i==0 else f'{nm[i-1]}_{k}{c}')
        bone(f'ohr_{c}',(s*ex,ef,ez),(s*(ex+.03),ef-.02,ez+.05),'kopf')
    bpy.ops.object.mode_set(mode='OBJECT')
    # Gewichte: Naehe zur Knochenstrecke, Gliedmassen nur auf ihrer Seite
    V=np.array([v.co for v in me.vertices]); pv=np.array([a.value for a in me.attributes['teil'].data]); B=[(b.name,np.array(b.head_local),np.array(b.tail_local)) for b in arm.data.bones]
    D=np.zeros((len(V),len(B)))
    for i,(n,a,b) in enumerate(B):
        ab=b-a; t=np.clip(((V-a)@ab)/(ab@ab),0,1); d=np.linalg.norm(V-a-t[:,None]*ab,axis=1)
        rad={'becken':.10,'ruecken':.12,'brust':.13,'hals1':.05,'hals2':.03,'kopf':.03}.get(n,0)*(1.15 if cat else 1); d=np.maximum(d-rad,0)+.004
        if n[-1] in 'rl' and '_' in n: d=np.where(V[:,0]*(1 if n[-1]=='l' else -1)<.004,9,d)
        if n.startswith('ober'): d=d*1.25+.012
        if n.startswith('ober_h'): d=d*(1+5*ss(hl['j'][0][0]+.055,hl['j'][0][0]+.135,-V[:,1])) # Bauchhaut bleibt am Rumpf
        if n.startswith('unter_h'): d=d*(1+6*ss(hl['j'][1][1]-.035,hl['j'][1][1]+.025,V[:,2]))+.02*ss(hl['j'][1][1]-.035,hl['j'][1][1]+.025,V[:,2])
        if n.startswith('ohr'): d=np.where((pv==1)|(pv==2),d,9)
        if n.startswith('schwanz'): d=np.where((-V[:,1])<tail[0][0]+.012,d*.6,9)
        D[:,i]=d
    Wt=1/D**3.2
    for i,(n,_,_) in enumerate(B):
        if n.startswith('ruessel'): Wt[pv!=6,i]=0
        elif n!='kopf': Wt[pv==6,i]=0
        if n=='kopf': Wt[pv==6,i]*=ss(.52,.62,V[pv==6,2])
        if n[-2:] in('vl','vr','hl','hr') or n.startswith('ohr'): Wt[pv==7,i]=0
    for i,(n,_,_) in enumerate(B):
        if n=='kopf': h_=(pv>=3)&(pv<6); Wt[h_]=0; Wt[h_,i]=1
    for s,c in((-1,'r'),(1,'l')):
        k=[i for i,b in enumerate(B) if b[0]==f'ohr_{c}'][0]; m=((pv==1)|(pv==2))&(V[:,0]*s>0); Wt[m]=0; Wt[m,k]=1
    Wt/=Wt.sum(1,keepdims=True)
    # ueber Nachbarn glaetten
    E=np.array([e.vertices for e in me.edges]); 
    for _ in range(5):
        A=Wt.copy(); c=np.ones(len(V)); np.add.at(A,E[:,0],Wt[E[:,1]]); np.add.at(A,E[:,1],Wt[E[:,0]]); np.add.at(c,E[:,0],1); np.add.at(c,E[:,1],1); Wt=np.where((pv==0)[:,None],A/c[:,None],Wt)
    o4=np.argsort(-Wt,axis=1)[:,:4]; gs=[ob.vertex_groups.new(name=b[0]) for b in B]
    for i in range(len(V)):
        w=Wt[i,o4[i]]; w=w/w.sum()
        for k,x in zip(o4[i],w):
            if x>.01: gs[k].add([i],float(x),'REPLACE')
    ob.parent=arm; ob.modifiers.new('a','ARMATURE').object=arm
    # ---- UV und Fellbild
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True); bpy.context.view_layer.objects.active=ob
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.004); bpy.ops.object.mode_set(mode='OBJECT')
    R=2048; pos=np.zeros((R,R,3)); nor=np.zeros((R,R,3)); tid=np.full((R,R),-1); N=np.array([v.normal for v in me.vertices]); me.calc_loop_triangles(); uv=me.uv_layers[0].data
    for t in me.loop_triangles:
        q=np.array([uv[l].uv for l in t.loops])*R-.5; lo=np.maximum(np.floor(q.min(0)).astype(int)-1,0); hi=np.minimum(np.ceil(q.max(0)).astype(int)+2,R)
        if (hi<=lo).any(): continue
        xx,yy=np.meshgrid(np.arange(lo[0],hi[0]),np.arange(lo[1],hi[1])); d=(q[1,1]-q[2,1])*(q[0,0]-q[2,0])+(q[2,0]-q[1,0])*(q[0,1]-q[2,1])
        if abs(d)<1e-9: continue
        a=((q[1,1]-q[2,1])*(xx-q[2,0])+(q[2,0]-q[1,0])*(yy-q[2,1]))/d; b=((q[2,1]-q[0,1])*(xx-q[2,0])+(q[0,0]-q[2,0])*(yy-q[2,1]))/d; c=1-a-b; m=(a>-.02)&(b>-.02)&(c>-.02)
        if not m.any(): continue
        v=list(t.vertices); bc=np.stack([a[m],b[m],c[m]],1); pos[yy[m],xx[m]]=bc@V[v]; nor[yy[m],xx[m]]=bc@N[v]; tid[yy[m],xx[m]]=pv[v[0]]
    M=tid>=0; p=pos[M]; nn=nor[M]; nn/=np.linalg.norm(nn,axis=1,keepdims=True)+1e-9; k=tid[M]; x=np.abs(p[:,0]); f=-p[:,1]; z=p[:,2]
    fur=noise3(p,(260,42,150),1)*.5+noise3(p,(420,70,260),2)*.5; big=noise3(p,(9,7,9),3)
    legz=.40 if not cat else .34; z0,f0=z,f; hd=np.where(f>(.44 if not cat else .60),.22,1.0); z=z+((fur-.5)*.016+(big-.5)*.010)*hd; f=f+(noise3(p,(300,60,200),8)-.5)*.018*hd
    if wo: f=np.where(f>.715,.715+(f-.715)/1.62,f); f0=f; z=z-.006*ss(.70,.76,f)
    trunk=(z>legz)&(f<(.42 if not cat else .55))
    if re:
        col=np.tile(np.array((.175,.120,.080)),(len(p),1)); col=mix(col,(.105,.070,.048),ss(.58,.66,z)*(f<.25)*(.5+.5*big)); col=mix(col,(.50,.44,.36),ss(.12,.30,f+(big-.5)*.10)*ss(.42,.52,z)*(f<.50)*.92); col=mix(col,(.62,.56,.47),ss(.24,.34,f)*ss(.15,.65,nn@np.array((0,-.75,-.66)))*(z>.45)*(z<.88)*.8)
        col=mix(col,(.52,.46,.38),ss(.47,.42,z)*trunk*.75); col=mix(col,(.70,.65,.57),ss(-.405,-.435,f+(big-.5)*.02)*(z>.42)*(z<.63)); col=mix(col,(.72,.68,.60),(f<-.476)*(z<.60)*(x<.024)*.9)
        col=mix(col,(.085,.060,.042),ss(.42,.34,z)*.9); col=mix(col,(.55,.50,.42),ss(.045,.055,z)*ss(.085,.072,z)*.85); h=ss(.415,.500,f+(big-.5)*.03)*ss(.74,.86,z+(big-.5)*.03); col=mix(col,(.125,.088,.060),h); col=mix(col,(.58,.52,.44),h*ss(.630,.655,f)*.85); col=mix(col,(.035,.028,.025),h*ss(.676,.684,f)); col=mix(col,(.040,.032,.028),ss(.034,.027,z))
        col=mix(col,(.42,.36,.29),h*ss(.026,.017,np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2))*.6)
    elif sf or hir or sw:
        up=ss(.47,.60,z); dn=ss(-.25,-.80,nn[:,2]); blk=(f<-.40)*(z>.42)*(z<.63); h=ss(.415,.500,f+(big-.5)*.03)*ss(.74,.86,z+(big-.5)*.03); ed=np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2)
        if sf:
            col=np.tile(np.array((.235,.130,.068)),(len(p),1)); col=mix(col,(.165,.090,.050),up*(.4+.6*big)); col=mix(col,(.085,.055,.038),ss(.18,.34,f+(big-.5)*.10)*ss(.66,.50,z)*.85)
            sat=ss(1.25,.55,np.hypot((f+.05)/.105,(z-.585)/.062)+(big-.5)*1.1); col=mix(col,(.50,.43,.34),sat*.6)
            col=mix(col,(.62,.57,.48),dn*trunk*.95); col=mix(col,(.66,.61,.52),blk*ss(-.405,-.435,f)*(x<.060)); col=mix(col,(.060,.042,.032),ss(.44,.36,z)*ss(-.15,.45,-nn[:,1]*np.sign(f+.02))*.5); col=mix(col,(.62,.57,.49),ss(.27,.20,z+(big-.5)*.02)*.92)
            col=mix(col,(.20,.115,.066),h); col=mix(col,(.60,.55,.47),h*ss(.615,.650,f)*.95); col=mix(col,(.55,.49,.41),h*ss(.032,.020,ed)*.6); col=mix(col,(.045,.033,.028),h*ss(.677,.684,f)); col=mix(col,(.040,.032,.028),ss(.034,.027,z))
        elif hir:
            col=np.tile(np.array((.265,.140,.066)),(len(p),1)); col=mix(col,(.175,.088,.042),ss(.58,.655,z)*(f<.3)*(.5+.5*big)); col=mix(col,(.135,.080,.048),ss(.24,.34,f)*ss(.50,.60,z)*(f<.47)*(z<.84)*(.55+.45*big)); col=mix(col,(.42,.30,.19),dn*trunk*.85)
            col=mix(col,(.56,.42,.26),blk*ss(-.405,-.435,f+(big-.5)*.02)); col=mix(col,(.060,.038,.024),ss(-.385,-.400,f)*ss(-.425,-.412,f)*blk*.6); col=mix(col,(.155,.090,.050),ss(.42,.30,z)*.75)
            col=mix(col,(.205,.115,.060),h); col=mix(col,(.40,.30,.20),h*ss(.012,-.004,(z-(.835-(f-.60)*.62)+.018))*(f>.50)*.9); col=mix(col,(.42,.31,.21),h*ss(.030,.019,ed)*.55); col=mix(col,(.10,.062,.040),h*ss(.620,.650,f)*ss(.805,.822,z)*.8); col=mix(col,(.030,.024,.022),h*ss(.676,.684,f)); col=mix(col,(.040,.032,.028),ss(.034,.027,z))
        else:
            col=np.tile(np.array((.088,.066,.050)),(len(p),1)); col=mix(col,(.150,.118,.088),(.15+.85*big)*ss(.40,.55,z)*.8); col=mix(col,(.046,.034,.027),ss(.62,.68,z)*.8); col=mix(col,(.030,.024,.020),ss(.30,.20,z)*.92); col=mix(col,(.050,.038,.031),dn*.5)
            col=mix(col,(.185,.150,.115),ss(.60,.68,f)*ss(.775,.74,f)*ss(.42,.36,z)*.75); col=mix(col,(.075,.050,.043),ss(.772,.782,f)); nl=np.hypot((x-.013)/.0062,(z-.363)/.0085); col=mix(col,(.010,.007,.006),(f>.785)*ss(1.1,.8,nl)); col=mix(col,(.035,.026,.022),ss(.022,.014,ed)*.9); col=mix(col,(.022,.018,.016),ss(.034,.026,z))
            col=np.where((k==7)[:,None],np.array((.060,.045,.035))*(.5+1.2*fur)[:,None],col)
    elif not cat:
        col=np.tile(np.array((.40,.235,.115)),(len(p),1)); col=mix(col,(.55,.375,.225),ss(.60,.50,z)*trunk); col=mix(col,(.30,.175,.09),ss(.60,.66,z)*(f<.3)*.5)       # Flanke heller
        line=.462+.020*np.sin(f*5+.6)+.10*np.maximum(f,0)**2-.10*np.minimum(f+.05,0)                                                                    # Seitenstreif
        white=ss(line-.012,line-.026,z+(big-.5)*.012)*ss(-.27,-.18,f+(big-.5)*.04)*ss(.33,.24,f+(big-.5)*.05)*np.maximum(ss(.372,.412,z),ss(.075,.045,x)*(z>.34)); col=mix(col,(.86,.82,.74),white)
        st=ss(line-.022,line-.012,z)*ss(line+.040,line+.026,z)*ss(-.27,-.18,f)*ss(.24,.13,f); col=mix(col,(.075,.045,.028),st)
        rump=ss(-.405,-.435,f+(big-.5)*.02)*(z>.42)*(z<.63); col=mix(col,(.88,.84,.77),rump); edge=ss(-.385,-.402,f)*ss(-.425,-.408,f)*(z>.44)*(z<.61); col=mix(col,(.10,.06,.035),edge*.8)
        inner=ss(.46,.40,z)*ss(-.15,-.65,nn[:,0]*np.sign(p[:,0])); col=mix(col,(.80,.74,.64),inner*.8)
        tl_=(f<-.476)&(z<.585)&(x<.022); col=mix(col,(.05,.035,.025),tl_*1.0)
        h=(f>.44)&(z>.78); u=(f-.52)
        def seg(a,b,r): # Strich im Gesicht (f,z)
            a=np.array(a);b=np.array(b);q=np.stack([f,z],1);t=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1); return ss(r,r*.55,np.linalg.norm(q-a-t[:,None]*(b-a),axis=1))
        col=mix(col,(.84,.78,.68),h*seg((.50,.932),(.645,.838),.0125)*(x>.012)); col=mix(col,(.085,.05,.03),h*seg((.533,.903),(.645,.822),.0085)*(x>.010))
        col=mix(col,(.80,.74,.65),h*ss(.012,-.004,(z-(.835-(f-.60)*.62)+.018))*(f>.50)); col=mix(col,(.10,.065,.045),h*ss(.622,.640,f)*ss(.808,.822,z)*(x<.016)*.75)
        col=mix(col,(.035,.025,.022),h*ss(.676,.682,f)); col=mix(col,(.05,.035,.03),h*seg((.625,.806),(.672,.790),.0028))
        col=mix(col,(.86,.82,.74),(f>.30)*(f<.52)*(z>.55)*ss(.15,.65,nn@np.array((0,-.75,-.66)))*.85*(z<.88))                                          # Kehle
        col=mix(col,(.045,.035,.030),ss(.030,.024,z)); col=mix(col,(.14,.085,.05),ss(.33,.24,z)*ss(.10,.30,nn[:,1]*-1)*(f>0)*.45)
    else:
        top=ss(.42,.60,z); col=np.tile(np.array((.56,.350,.165)),(len(p),1)); col=mix(col,(.45,.260,.105),top*(.6+.4*big))
        if hy: col=np.tile(np.array((.36,.275,.165)),(len(p),1)); col=mix(col,(.29,.205,.115),top*(.5+.5*big)); col=mix(col,(.20,.13,.075),ss(.30,.12,z)*.6); col=mix(col,(.15,.10,.06),ss(.63,.69,z)*ss(.05,.16,f)*ss(.62,.54,f)*.85)
        if wo: col=np.tile(np.array((.30,.265,.215)),(len(p),1)); col=mix(col,(.105,.095,.085),ss(.50,.60,z+(big-.5)*.05)*ss(.70,.56,f)*(.55+.45*big)); col=mix(col,(.40,.335,.250),ss(.36,.24,z)*.85); col=mix(col,(.060,.052,.046),(f<-.60)*(z<.24)*.9); col=mix(col,(.17,.15,.13),ss(.655,.70,z)*ss(.56,.66,f)*ss(.75,.71,f)*.8); col=mix(col,(.135,.115,.095),ss(.725,.765,f)*ss(.630,.642,z)*.8)
        if hu: # Hund: sandfarben, dunkler Sattel, weisse Brust und Pfoten
            col=np.tile(np.array((.40,.245,.115)),(len(p),1)); col=mix(col,(.085,.060,.042),ss(.535,.585,z+(big-.5)*.09)*ss(.52,.36,f)*ss(-.56,-.44,f)*(.6+.4*big)); col=mix(col,(.46,.30,.155),ss(.36,.24,z)*.7)
            weiss=np.maximum(ss(.14,.09,z+(big-.5)*.05),np.maximum(ss(.30,.42,f+(big-.5)*.10)*ss(.56,.48,z)*(z>.33),(f<-.60)*(z>.690))); col=mix(col,(.78,.73,.64),weiss*.95); col=mix(col,(.10,.065,.042),ss(.660,.700,z)*ss(.56,.64,f)*ss(.74,.70,f)*.55); col=mix(col,(.78,.73,.64),ss(.010,.004,x)*ss(.66,.70,f)*(z>.63)*.9)
        if loew: col=np.tile(np.array((.42,.325,.215)),(len(p),1)); col=mix(col,(.33,.245,.155),top*(.5+.5*big)); col=mix(col,(.10,.070,.045),(f<-1.13)*.95)
        if ba: col=np.tile(np.array((.085,.050,.028)),(len(p),1)); col=mix(col,(.150,.090,.048),top*(.35+.65*big)); col=mix(col,(.060,.036,.022),ss(.34,.14,z)*.8); col=mix(col,(.19,.125,.075),ss(.690,.745,f)*.75)
        dn=ss(-.35,-.85,nn[:,2]); belly=(ss(.42,.35,z)*(f<.42)*(f>-.55)*(z>.27)); inn=ss(-.2,-.7,nn[:,0]*np.sign(p[:,0]))*(z<.36); col=mix(col,(.83,.76,.64) if not ba else (.10,.062,.036),np.clip(np.maximum(np.maximum(dn*(z>.28),belly*dn),inn*.8),0,1))
        if not ba: col=mix(col,(.84,.78,.67),((f>.70)*ss(.628,.612,z)+ss(.628,.60,z)*(f>.56)*(f<=.70)*(ss(.555,.66,f) if wo or loew else 1))*.95) # Kinn, Kehle
        # Flecken gleichmaessig verteilt; am Rumpf Rosetten, sonst volle Tupfen
        rng=np.random.default_rng(5); pick=[]; kd=None; base=np.where(pv==0)[0]; rng.shuffle(base); base=np.concatenate([base,base]); cell={}
        def rad(q):
            fq,zq,xq=-q[1],q[2],abs(q[0])
            if ba or wo or loew: return .0001
            if hy: return .0001 if fq>.60 or (fq>.34 and rng.random()<(fq-.30)*3.2) else ((.0125 if zq>.30 else .0085) if fq<.34 else .0095)
            if fq>.70: return .0050
            if fq>.56: return .0085
            if fq<-.66: return .021
            if zq<.16: return .0085
            if zq<.33: return .0125
            if fq>.38: return .0145
            return .0250
        for i in base:
            q=V[i]; r0=rad(q); r=r0*rng.uniform(.80,1.22); g=tuple(np.floor(q/.06).astype(int)); ok=True
            if r0<.001 and rng.random()>.002: continue
            for a in range(-1,2):
                for b in range(-1,2):
                    for c in range(-1,2):
                        for (w,rw) in cell.get((g[0]+a,g[1]+b,g[2]+c),()):
                            if np.linalg.norm(w-q)<(r+rw)*.90: ok=False
            if ok: cell.setdefault(g,[]).append((q,r)); pick.append((q,r,rng.uniform(0,6.28),r0))
        kd=KDTree(len(pick)); [kd.insert(q[0],i) for i,q in enumerate(pick)]; kd.balance(); wob=(noise3(p,(95,95,95),6)-.5); pj=p+np.stack([0*z,(noise3(p,(300,60,200),8)-.5)*.010,(fur-.5)*.008],1); dark=np.zeros(len(p)); core=np.zeros(len(p))
        for i in range(len(p)):
            if k[i]!=0: continue
            c,j,d=kd.find(pj[i]); q,r,ph,r0=pick[j]; dd=d/r+wob[i]*.42
            if r0<.001: continue
            if r0>.022:
                e=pj[i]-q; a=math.atan2(e[2],e[1]); gap=math.sin(a*3+ph)+.55*math.sin(a*5+ph*2)
                if .46<dd<.90 and gap>-.85: dark[i]=1
                elif dd<=.46: core[i]=1
            elif dd<.70: dark[i]=1
        white=np.clip(dn*(z>.28)*(f<.6)*1.2,0,1); col=mix(col,(.40,.215,.075),core*.55*(1-white)); col=mix(col,(.045,.030,.020),dark*np.where((f>.70)&(z<.628),0,.94)*(0 if ba or wo or loew else 1))
        h=f>.60
        if hy: col=mix(col,(.075,.055,.042),ss(.700,.760,f)*.92); col=mix(col,(.05,.035,.026),(f<-.64)*(z<.33)*.95)
        col=mix(col,(.86,.80,.70) if not (hy or ba or wo) else (.30,.22,.14),h*ss(.017,.010,np.hypot(f-.724,z-.654))*(x>.026)*(z<.664)*(0 if loew else .7))
        col=mix(col,(.05,.03,.02),h*ss(.0262,.0205,np.sqrt((x-eye[0])**2+(f-eye[1])**2+((z-eye[2])*1.15)**2))*.96)                                     # Lidrand
        d=np.abs((z-.640)-(f-.735)*-.55); col=mix(col,(.06,.035,.022),h*ss(.0045,.0025,d)*(f>.722)*(f<.765)*(x>.022)*(0 if ba or wo or loew else .85))              # Traenenstrich
        col=mix(col,(.16,.075,.065) if not (hy or ba or wo) else (.035,.026,.022),ss(.786,.793,f)*(z>.622)*(x<.003+(z-.622)*.52)*(z<.644)); col=mix(col,(.05,.03,.025),(f>.735)*ss(.0026,.0012,np.abs(z-(.608-.22*x)))*(x<.044))
        col=mix(col,(.04,.03,.02),(f<-1.10)*(np.sin(f*62)>.0)*(0 if loew else 1.0)); col=mix(col,(.05,.035,.03),ss(.012,.006,z))
    if ma:
        col=np.tile(np.array((.120,.066,.034)),(len(p),1)); col=mix(col,(.215,.125,.066),ss(.50,.78,z)*(.25+.75*big)); col=mix(col,(.062,.036,.022),ss(.40,.10,z)*.85); col=mix(col,(.155,.085,.042),ss(.42,.60,f)*.6)
        col=mix(col,(.105,.074,.056),(k==6)*.75); col=mix(col,(.055,.040,.032),(k==6)*(np.sin(z*330+np.sin(f*40))>.55)*.6); col=mix(col,(.045,.030,.022),ss(.030,.018,np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2))*.8); col=mix(col,(.16,.13,.105),ss(.034,.024,z)*(f-np.where(f>0,.282,-.380)>.012))
        s7=(k==7); col=np.where(s7[:,None],np.array((.150,.083,.042))*(.45+1.1*fur)[:,None],col)
    col*=(.62+.76*fur)[:,None]*(.86+.28*big)[:,None]
    z,f=z0,f0; ao=np.clip(.62+.38*ss(-1.0,.1,nn[:,2]),0,1)*(1-.30*ss(-.2,-.9,nn[:,0]*np.sign(p[:,0]))*(z<.45)); col*=ao[:,None]   # Schatten unten und zwischen den Beinen
    sp3=lambda c:np.tile(np.array(c),(len(p),1))*(.75+.5*fur)[:,None]
    col=np.where((k==1)[:,None],sp3((.74,.62,.50) if not cat else (.70,.58,.42) if not hy else (.30,.22,.15)) if not ba else sp3((.13,.08,.048)),col); er=sp3((.070,.052,.040) if sw else (.20,.115,.066) if sf or hir else (.36,.22,.11) if hu else (.42,.25,.12) if not cat else (.05,.035,.025) if not ba else (.14,.085,.048))
    if cat and not hy and not ba and not wo and not loew: er=np.where(((z>.758)&(z<.775))[:,None],sp3((.80,.72,.58)),er)
    col=np.where((k==2)[:,None],er,col); col=np.where((k==3)[:,None],sp3((.24,.185,.120) if sf else (.20,.145,.095) if hir else (.66,.60,.48) if sw else (.085,.068,.055) if not re and not ma else (.60,.52,.40) if ma else (.27,.205,.140)),col); col=np.where((k==5)[:,None],np.array((.55,.52,.47) if not (hy or ba) else (.10,.075,.055)),col)
    c0=np.array([[np.sign(q)*eye[0],-eye[1],eye[2]] for q in p[:,0]]); e=(p-c0)/eye[3]; lk=np.array([[np.sign(q)*ziel[4],-ziel[5],.05] for q in p[:,0]]); a=(e*lk).sum(1)/np.linalg.norm(lk,axis=1)/(np.linalg.norm(e,axis=1)+1e-9)
    if cat: ec=np.where((a>.90)[:,None],(.012,.010,.008),np.where((a>.45)[:,None],np.array((.27,.205,.055) if not ba else (.075,.038,.014)),(.05,.035,.025)))
    if cat: # Lider: oben schraeg zur Nase hin, unten schmal
        ez=e[:,2]; ef=-e[:,1]; lid=(ez>.42-.40*(ef-.6))|(ez<-.52); ec=np.where(lid[:,None],(.040,.027,.018),ec)
    else: ec=np.where((a>.80)[:,None],(.010,.008,.007),(.055,.032,.018))
    col=np.where((k==4)[:,None],ec,col)
    ln=np.where(z<(.33 if not cat else .22),.45,.8)*np.where(f>(.46 if not cat else .60),.32,1.0)
    if cat: ln=np.maximum(ln,ss(.42,.36,z)*(z>.28)*(f<.5)); ln=np.where(f>.735,.20,ln); ln=np.where(z<.03,.05,ln); ln=np.where((f>.782)&(z>.620)&(x<.022),.05,ln); de=np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2); ln=np.where(de<.035,.14,ln); ln=np.where(de<.0195,.05,ln)
    else: ln=np.where(f>.60,.2,ln); ln=np.where((f>.665)|(z<.035),.05,ln); de=np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2); ln=np.where(de<.030,.18,ln); ln=np.where(de<.017,.05,ln); ln=np.where((f<-.45)&(z<.60),1.0,ln)
    if sw: ln=np.where(z<.035,.05,np.where(f>.775,.05,np.where(f>.56,.35,np.where(z<.22,.45,1.0)))); de=np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2); ln=np.where(de<.020,.10,ln)
    if sf: ln=np.where((f<.40)&(z>.36),1.0,ln)
    if ma: de=np.sqrt((x-eye[0])**2+(f-eye[1])**2+(z-eye[2])**2); ln=np.where(z<.05,.08,np.where(f>.60,.60,1.0)); ln=np.where(de<.034,.12,ln)
    ln=np.where(k==0,ln,np.where(k<=2,.12 if not ma else .5,.0)); ln=np.where(k==6,.22,ln); al=np.zeros((R,R)); al[M]=ln
    img=np.zeros((R,R,3)); img[M]=np.clip(col,0,1); F=M.copy()
    for _ in range(6): # Raender ausdehnen
        acc=np.zeros_like(img); cn=np.zeros((R,R))
        for dy,dx in((0,1),(0,-1),(1,0),(-1,0)):
            sF=np.roll(F,(dy,dx),(0,1)); acc+=np.roll(img,(dy,dx),(0,1))*sF[...,None]; cn+=sF
        g=(~F)&(cn>0); img[g]=acc[g]/cn[g][:,None]; F|=g
    a4=np.ones((R,R,4),'f'); a4[...,3]=np.maximum(al,.02); lin=img; a4[...,:3]=np.where(lin<=.0031308,lin*12.92,1.055*np.power(np.maximum(lin,1e-6),1/2.4)-.055)
    im=bpy.data.images.new(name+'_fell',R,R,alpha=True); im.alpha_mode='CHANNEL_PACKED'; im.pixels=a4.ravel(); im.filepath_raw=f'{OUT}/{name}_fell.png'; im.file_format='PNG'; im.save(); im.pack()
    def mat(n,rough):
        m=bpy.data.materials.new(n); m.use_nodes=True; q=m.node_tree.nodes['Principled BSDF']; q.inputs['Roughness'].default_value=rough; t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=im; m.node_tree.links.new(t.outputs[0],q.inputs['Base Color']); return m
    me.materials.clear(); me.materials.append(mat('fell',.88)); me.materials.append(mat('auge',.08))
    for q in me.polygons: q.material_index=1 if pv[q.vertices[0]]==4 else 0
    me.attributes.remove(me.attributes['teil'])
    print(name,'Dreiecke',sum(len(q.vertices)-2 for q in me.polygons),'Knochen',len(B))
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.gltf',export_format='GLTF_SEPARATE',use_selection=True,export_animations=False,export_skins=True,export_yup=True)
    # Vorschau
    sc=bpy.context.scene
    try: sc.render.engine='BLENDER_EEVEE'
    except TypeError: sc.render.engine='BLENDER_EEVEE_NEXT'
    if not sc.world: sc.world=bpy.data.worlds.new('w')
    sc.world.use_nodes=True; sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.5,.55,.62,1); sc.world.node_tree.nodes['Background'].inputs[1].default_value=.8
    s=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); s.data.energy=3; s.rotation_euler=(.7,.25,.5); bpy.context.collection.objects.link(s); cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); bpy.context.collection.objects.link(cam); sc.camera=cam; cam.data.lens=60; sc.render.resolution_x=1000; sc.render.resolution_y=562; sc.view_settings.view_transform='Standard'
    if '--bild' in sys.argv:
        for i,(ang,d,c) in enumerate([(1.57,3.0 if not cat else 3.6,P(0,0 if not cat else -.15,.55 if not cat else .42)),(.55,1.25,P(0,.52 if not cat else .68,.88 if not cat else .64)),(2.6,2.6,P(0,-.1,.5))]):
            cam.location=c+Vector((math.sin(ang)*d,-math.cos(ang)*d,.18*d)); cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler(); sc.render.filepath=f'{OUT}/r_{name}{i}.png'; bpy.ops.render.render(write_still=True)
which=[a for a in ('gazelle','leopard','hyaene','baer','rentier','wolf','loewe','mammut','schaf','hirsch','schwein','hund') if '--nur' not in sys.argv or a in sys.argv]
for n in which: build(n,n not in('gazelle','rentier','schaf','hirsch','schwein'))
print('FERTIG')
