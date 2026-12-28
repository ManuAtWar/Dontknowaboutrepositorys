# Erzeugt alle Klänge und die drei Musikstücke. Aufruf: python3 godot/tools/audio.py
import numpy as np,wave,subprocess,os
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../audio/');R=32000;rng=np.random.default_rng(4)
T=lambda d:np.arange(int(R*d))/R
def lp(x,f):
    X=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/R);return np.fft.irfft(X/(1+(q/f)**4)**.5,len(x))
def bp(x,a,b):
    X=np.fft.rfft(x);q=np.fft.rfftfreq(len(x),1/R);X[(q<a)|(q>b)]*=.05;return np.fft.irfft(X,len(x))
N=lambda d:rng.uniform(-1,1,int(R*d))
E=lambda d,k:np.exp(-T(d)*k)
def sw(a,b,d,f=np.sin):
    t=T(d);p=2*np.pi*np.cumsum(a*(b/a)**(t/d))/R;return f(p)
saw=lambda p:(p/np.pi%2)-1
def mix(*a):
    n=max(len(x)+int(o*R) for o,x in a);z=np.zeros(n)
    for o,x in a:i=int(o*R);z[i:i+len(x)]+=x
    return z
def save(n,x,g=.85,ogg=False):
    x=np.tanh(x/max(1e-6,np.abs(x).max())*1.15)*g;f=min(300,len(x)//8)
    if not ogg:x[-f:]*=np.linspace(1,0,f)
    p=O+n+'.wav'
    with wave.open(p,'wb') as w:w.setnchannels(1);w.setsampwidth(2);w.setframerate(R);w.writeframes((x*32767).astype('<i2').tobytes())
    if ogg:subprocess.run(['ffmpeg','-loglevel','error','-y','-i',p,'-c:a','libvorbis','-q:a','2',O+n+'.ogg'],check=True);os.remove(p)
for i,f in enumerate([600,900,1500]):save(f'dig{i}',lp(N(.16),f)*E(.16,34)+.7*sw(150+i*70,60,.16)*E(.16,30),.7)
save('break',mix((0,lp(N(.5),900)*E(.5,9)),(0,sw(110,35,.4)*E(.4,9)),*[(.05+i*.05,lp(N(.08),2000)*E(.08,50)*.5) for i in range(5)]))
bell=lambda f,d:(np.sin(2*np.pi*f*T(d))+.4*np.sin(2*np.pi*f*2.76*T(d))*E(d,12)+.25*np.sin(2*np.pi*f*2*T(d)))*E(d,7)
save('find',mix(*[(i*.07,bell(f,.6)) for i,f in enumerate([523,659,784,1046])]),.6);save('collect',mix((0,bell(880,.25)),(.05,bell(1318,.35))),.5);save('crit',mix((0,bell(1560,.3)),(0,sw(200,50,.2)*E(.2,18)*1.4)),.7)
save('build',mix(*[(i*.1,(lp(N(.09),2400)*E(.09,60)+sw(260,130,.09)*E(.09,40))) for i in range(3)],(.33,bell(523,.5)*.6),(.4,bell(784,.5)*.5)),.7)
save('ui',(sw(520,620,.05)*E(.05,60)),.35);save('no',mix((0,sw(170,120,.16,saw)*E(.16,14)),(.1,sw(130,90,.2,saw)*E(.2,14))),.4)
shot=lambda f,d,k:np.tanh(3*(lp(N(d),f)*E(d,k)+.9*sw(240,45,d)*E(d,k*.9)))+.25*bp(N(d),2500,7000)*E(d,k*2)
save('pistol',shot(3200,.3,22),.65);save('shotgun',mix((0,shot(1900,.7,9)),(.42,bp(N(.05),900,3000)*E(.05,50)*.5),(.55,bp(N(.05),900,3000)*E(.05,50)*.5)),.9);save('mg',shot(2600,.14,36),.55);save('sniper',mix((0,shot(4200,1.1,6)),(.18,shot(900,.8,6)*.3)),.95)
save('boom',np.tanh(4*(lp(N(1.6),320)*E(1.6,3.2)+sw(90,22,1.6)*E(1.6,3.4))),.98);save('hit',lp(N(.09),1100)*E(.09,48)+.5*sw(170,70,.09)*E(.09,40),.5);save('head',mix((0,lp(N(.12),1800)*E(.12,40)),(0,sw(900,120,.12)*E(.12,30))),.7)
def groan(f,d,s):
    t=T(d);p=2*np.pi*np.cumsum(f*(1+.12*np.sin(2*np.pi*3.1*t+s)+.05*lp(N(d),12)*8)*np.linspace(1.15,.7,len(t)))/R;x=saw(p)+.5*saw(p*1.01);return (bp(x,250,900)+.7*bp(x,60,250)+.12*lp(N(d),1500))*np.sin(np.pi*t/d)**.6
for i,(f,d) in enumerate([(82,1.1),(66,1.4),(104,.8)]):save(f'groan{i}',groan(f,d,i*2),.6)
save('roar',np.tanh(3*groan(48,2.2,1)),.95)
t=T(1.5);save('scream',(saw(2*np.pi*np.cumsum(720+260*np.sin(np.pi*t/1.5)+60*np.sin(2*np.pi*23*t))/R)*.6+bp(N(1.5),1200,4200)*.7)*np.sin(np.pi*t/1.5)**.5,.6)
save('water',bp(N(1.2),300,1400)*np.sin(np.pi*T(1.2)/1.2),.6);save('death',mix((0,sw(220,82,1.4)*E(1.4,2.4)),(.1,sw(174,65,1.6)*E(1.6,2.2))),.7);save('win',mix(*[(i*.13,bell(f,1.1)) for i,f in enumerate([392,494,587,784,988])]),.65)
t=T(4);save('siren',lp(saw(2*np.pi*np.cumsum(330+190*np.sin(2*np.pi*t/4-np.pi/2))/R),1500)*np.minimum(1,t*2)*np.minimum(1,(4-t)*2),.5);save('clang',mix((0,sum(np.sin(2*np.pi*f*T(1.8))*E(1.8,k) for f,k in[(92,3),(187,4),(411,5),(733,7),(1120,9)])),(0,lp(N(.4),2500)*E(.4,14))),.9)
# Musik: Schleifen ohne Naht (Ausklang wird vorn eingemischt)
def loop(ev,L):
    n=int(L*R);z=np.zeros(n)
    for o,x in ev:
        i=(int(o*R)+np.arange(len(x)))%n;np.add.at(z,i,x)
    return z
hz=lambda m:440*2**((m-69)/12)
def pluck(m,d=2.4,v=1):
    f=hz(m);t=T(d);return v*(np.sin(2*np.pi*f*t)+.35*np.sin(4*np.pi*f*t)*E(d,5)+.12*np.sin(6*np.pi*f*t)*E(d,9))*E(d,2.6)*np.minimum(1,t*200)
def pad(m,d,v=1,f=700):
    t=T(d);x=sum(saw(2*np.pi*hz(m)*(1+q)*t) for q in(-.004,0,.005));return v*lp(x,f)*np.sin(np.pi*t/d)**.7*.33
b=60/76;ev=[];ch=[[45,52,57,60,64],[41,48,53,57,60],[48,55,60,64,67],[43,50,55,59,62]]
for bar in range(8):
    c=ch[bar%4];o=bar*4*b;ev+=[(o,pad(m,4.6*b,.5)) for m in c[:4]];ev.append((o,pluck(c[0]-12,3.4,1.1)))
    pat=[0,2,3,4,3,2,4,3] if bar%2==0 else [1,3,4,2,4,3]
    for i,p in enumerate(pat):
        if rng.random()<.8:ev.append((o+i*b/2,pluck(c[p]+12,2.2,.5+.25*rng.random())));ev.append((o+i*b/2+.38,pluck(c[p]+12,1.6,.16)))
save('music_day',loop(ev,32*b),.55,True)
b=60/60;ev=[]
for bar,c in enumerate([[38,45,50,53],[36,43,48,51],[34,41,46,50],[33,40,45,49]]):
    o=bar*4*b;ev+=[(o,pad(m,5*b,.7,420)) for m in c];ev.append((o,sw(55,38,1.2)*E(1.2,4)*1.6));ev.append((o+.35,sw(52,38,1)*E(1,4)*1.1));ev.append((o+2.5*b,pluck(c[3]+24,3,.35)));ev.append((o+3*b,pluck(c[2]+25,3,.25)))
save('music_night',loop(ev+[(0,lp(N(16),260)*.12)],16*b),.6,True)
b=60/138;ev=[]
kick=sw(150,42,.3)*E(.3,12)*2.2;sn=(bp(N(.22),900,6000)*E(.22,18)+sw(220,150,.22)*E(.22,20))*1.0;hh=bp(N(.05),6000,14000)*E(.05,60)*.8
for bar in range(8):
    o=bar*4*b;r=[38,38,41,36,38,38,43,44][bar]
    for i in range(8):
        m=r-(0 if i%4 else 0)+(12 if i in(3,6) else 0);d=b*.55;ev.append((o+i*b/2,np.tanh(2.2*lp(saw(2*np.pi*hz(m)*T(d)),900))*E(d,5)*.75));ev.append((o+i*b/2+b/4,hh*.6));ev.append((o+i*b/2,hh*(1 if i%2 else .5)))
    for i in(0,1.5,2.5):ev.append((o+i*b,kick))
    for i in(1,3):ev.append((o+i*b,sn))
    if bar%4==3:ev+=[(o+(3+k/4)*b,sn*.7) for k in range(4)]
    ev+=[(o,pad(r+q,4*b,.45,1200)) for q in(12,15,19)]
    if bar>3:ev+=[(o+i*b,pluck(r+24+q,.7,.5)) for i,q in((0,0),(.75,3),(1.5,7),(2.5,6),(3,3))]
save('music_battle',loop(ev,32*b),.7,True)
print(len(os.listdir(O)),'Klänge')
