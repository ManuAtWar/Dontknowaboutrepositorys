import wave, math, random, array
R=22050
random.seed(11)
def save(n,x,peak=.85):
    m=max(abs(v) for v in x) or 1
    f=int(.004*R)
    for i in range(f): x[-1-i]*=i/f
    a=array.array('h',[int(max(-1,min(1,v/m*peak))*32767) for v in x])
    w=wave.open(f'assets/audio/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(a.tobytes()); w.close(); print(n,round(len(x)/R,2),'s')
def lp(x,fc):
    a=1-math.exp(-2*math.pi*fc/R); y=0; o=[]
    for v in x: y+=a*(v-y); o.append(y)
    return o
def hp(x,fc):
    l=lp(x,fc); return [a-b for a,b in zip(x,l)]
def noise(n): return [random.uniform(-1,1) for _ in range(n)]
def modes(n,ms):
    o=[0.0]*n
    for f,d,g in ms:
        p=random.random()*6
        for i in range(n):
            e=math.exp(-i/R/d)
            if e<.001: break
            o[i]+=g*e*math.sin(2*math.pi*f*i/R+p)
    return o
def add(o,x,at,g=1):
    k=int(at*R)
    for i,v in enumerate(x):
        if k+i<len(o): o[k+i]+=v*g
# Hacken: dumpfer Holzkoerper + kurzer scharfer Biss
for v in range(3):
    n=int(.38*R); q=random.uniform(.92,1.08)
    o=modes(n,[(118*q,.07,1.0),(205*q,.05,.8),(392*q,.028,.55),(710*q,.016,.35),(1180*q,.009,.25)])
    b=hp(noise(int(.03*R)),900); add(o,[s*math.exp(-i/R/.005) for i,s in enumerate(b)],0,.9)
    c=lp(noise(int(.09*R)),1500); add(o,[s*math.exp(-i/R/.022) for i,s in enumerate(c)],.002,1.1)
    for k in range(4): add(o,modes(int(.02*R),[(random.uniform(1500,3200),.004,1)]),random.uniform(.03,.14),.10)
    save(f'holz{v}',o)
# Knarren: Reiben-Loslassen, wird dichter
n=int(2.1*R); o=[0.0]*n; t=.02
while t<1.95:
    u=t/2; f=random.uniform(240,420)*(1.15-.35*u)
    add(o,modes(int(.05*R),[(f,.012,1),(f*2.3,.007,.6),(f*4.1,.004,.3)]),t,(.25+.75*u)*random.uniform(.5,1))
    t+=(.052-.034*u)*random.uniform(.7,1.4)
for k in range(9): add(o,modes(int(.05*R),[(random.uniform(700,1900),.008,1)]),random.uniform(.3,2.0),random.uniform(.5,1.1))
save('knarren',lp(o,3800),.8)
# Bruch: viele Fasern reissen kurz hintereinander
n=int(.9*R); o=[0.0]*n
for k in range(46):
    at=.7*random.random()**2.2
    b=hp(noise(int(.02*R)),random.uniform(500,1800)); d=random.uniform(.002,.007)
    add(o,[s*math.exp(-i/R/d) for i,s in enumerate(b)],at,random.uniform(.3,1)*(1-at*.8))
add(o,modes(int(.3*R),[(140,.07,1),(260,.04,.7)]),0,.9)
save('bruch',o)
# Aufprall: schwerer dumpfer Schlag, nachrollend
n=int(1.1*R)
o=modes(n,[(46,.20,1.3),(71,.14,1.0),(112,.08,.6)])
c=lp(noise(n),420); add(o,[s*math.exp(-i/R/.12) for i,s in enumerate(c)],0,3.0)
for k in range(8): add(o,modes(int(.1*R),[(random.uniform(90,260),.03,1)]),random.uniform(.06,.5),random.uniform(.1,.35))
save('aufprall',o,.95)
# Laub
n=int(1.0*R); c=hp(noise(n),2200); g=[0]*n; lv=0
for i in range(n):
    if i%int(.018*R)==0: tg=random.random()**2
    lv+=(tg-lv)*.004; g[i]=c[i]*lv*math.sin(math.pi*i/n)
save('laub',lp(g,6500),.5)
