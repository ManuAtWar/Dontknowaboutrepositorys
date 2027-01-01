# Eiszeit: Tannenzweig als Bild und Wolfsstimmen. Aufruf: python tools/eiszeit_bauen.py <assets>   (braucht numpy; zlib schreibt das PNG)
import numpy as np, sys, wave, zlib, struct, os
from numpy.fft import rfft,irfft,rfftfreq
A=sys.argv[1]; r=np.random.default_rng(4); R=1024
# ---- Zweig: Stiel unten in der Mitte nach oben, Seitentriebe mit Nadeln. r Helligkeit, b Nadel oder Holz, a Umriss
hell=np.zeros((R,R),'f4'); blau=np.ones((R,R),'f4'); al=np.zeros((R,R),'f4'); Y,X=np.mgrid[0:R,0:R].astype('f4')
def strich(a,b,w0,w1,h,holz=False):
    a=np.array(a)*R; b=np.array(b)*R; m=int(max(w0,w1)*R+3); x0,x1=int(max(min(a[0],b[0])-m,0)),int(min(max(a[0],b[0])+m,R)); y0,y1=int(max(min(a[1],b[1])-m,0)),int(min(max(a[1],b[1])+m,R))
    if x1<=x0 or y1<=y0: return
    x=X[y0:y1,x0:x1]; y=Y[y0:y1,x0:x1]; d=b-a; t=np.clip(((x-a[0])*d[0]+(y-a[1])*d[1])/(d@d+1e-6),0,1); e=np.hypot(x-a[0]-t*d[0],y-a[1]-t*d[1]); c=np.clip((w0+(w1-w0)*t)*R-e+.5,0,1); k=c>.35
    al[y0:y1,x0:x1]=np.maximum(al[y0:y1,x0:x1],c); hell[y0:y1,x0:x1][k]=h*(.8+.35*t[k]); blau[y0:y1,x0:x1][k]=0 if holz else 1
def trieb(p,w,l,dicht):
    p=np.array(p,float); e=p+l*np.array((np.sin(w),-np.cos(w))); n=int(l*dicht)
    strich(p,e,.0045,.002,.5,True)
    for i in range(n):
        u=i/n; q=p+(e-p)*u
        for s in(-1,1):
            a=w+s*r.uniform(.55,1.05)*(1-.35*u); ln=r.uniform(.034,.050)*(1-.35*u); strich(q,q+ln*np.array((np.sin(a),-np.cos(a))),.0030,.0014,r.uniform(.35,1.0))
for i in range(15):
    u=i/15; y=.95-.80*u
    for s in(-1,1):
        L=.41*(1-u)**.75*r.uniform(.85,1.05)+.05; trieb((.5,y+r.uniform(-.012,.012)),s*(1.02-.30*u+r.uniform(-.08,.08)),L,150)
trieb((.5,.985),0,.93,150); strich((.5,.995),(.5,.30),.008,.003,.55,True)
im=np.stack([hell,hell*.9,blau,al],2); im=(np.clip(im,0,1)*255).astype('u1'); F=al>.3
for _ in range(10): # Farbe unter den Rand ziehen
    for dy,dx in((0,1),(0,-1),(1,0),(-1,0)):
        q=np.roll(F,(dy,dx),(0,1)); g=~F&q; im[g,:3]=np.roll(im,(dy,dx),(0,1))[g,:3]; F=F|g
raw=b''.join(b'\0'+im[i].tobytes() for i in range(R)); ch=lambda t,d:struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
open(f'{A}/textures/zweig_tanne.png','wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',R,R,8,6,0,0,0))+ch(b'IDAT',zlib.compress(raw,7))+ch(b'IEND',b''))
# ---- Klaenge
SR=44100; t=lambda s:np.arange(int(s*SR))/SR
def band(n,a,b): f=rfftfreq(n,1/SR); return irfft(rfft(r.standard_normal(n))*np.exp(-((np.log(np.maximum(f,1))-np.log((a*b)**.5))/(np.log(b/a)/2))**2),n)
def hall(x,s,k): n=int(s*SR); h=r.standard_normal(n)*np.exp(-np.arange(n)/SR*6.9/s); h=np.convolve(h,np.ones(12)/12,'same'); h/=np.sqrt((h**2).sum()); m=len(x)+n; z=np.zeros(m); z[:len(x)]=x; return z+k*irfft(rfft(x,m)*rfft(h,m),m)
def ab(n,x,g): x=x/np.abs(x).max()*g; w=wave.open(f'{A}/audio/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close(); print(n,round(len(x)/SR,2),'s')
def heulen(s,f,seed):
    u=t(s); q=np.random.default_rng(seed); p=f*np.interp(u/s,[0,.10,.22,.60,.82,1],[.62,.86,1,.97,.88,.66])*(1+.006*np.sin(2*np.pi*4.7*u)*np.interp(u/s,[0,.4,1],[0,1,1]))*(1+.004*np.interp(u,np.linspace(0,s,30),q.standard_normal(30)))
    ph=2*np.pi*np.cumsum(p)/SR; y=np.sin(ph)+.42*np.sin(2*ph)+.20*np.sin(3*ph)+.07*np.sin(4*ph)+.03*np.sin(5*ph); return (y+band(len(u),500,2200)/np.sqrt(2)*.035)*np.interp(u/s,[0,.09,.5,.85,1],[0,.8,1,.7,0])
x=np.zeros(int(6.2*SR))
for q,s,f,g,k in((.05,4.2,455,1,1),(1.1,3.9,540,.55,2),(1.9,3.6,392,.45,3)): y=heulen(s,f,k); i=int(q*SR); y=y[:len(x)-i]; x[i:i+len(y)]+=y*g
ab('wolf0',hall(x,2.8,.5),.8)
u=t(1.5); f=74*(1+.10*np.sin(np.pi*u/1.5)); ph=2*np.pi*np.cumsum(f)/SR; y=sum(np.sin(k*ph+k)/k**.8*(1.7 if 300<k*74<900 else 1) for k in range(1,24)); y=np.tanh(y/np.abs(y).max()*(.45+.55*np.sin(2*np.pi*24*u)**2)*2.4)+band(len(u),350,1600)/3*.28; ab('wolf1',hall(y*np.interp(u,[0,.2,1.0,1.5],[0,1,.8,0]),.5,.2),.7)
for i in range(3): # Schritte im Schnee: knirschen
    n=int(.30*SR); u=t(.30)[:n]; k=np.zeros(n); q=r.integers(0,int(.17*SR),130); k[q]=r.standard_normal(130)*np.exp(-q/SR*9); y=irfft(rfft(k)*rfft(np.r_[np.exp(-np.arange(500)/70.)*r.standard_normal(500),np.zeros(n-500)]),n)+band(n,900,5200)*.35*np.exp(-u*17); ab(f'schnee{i}',y*np.minimum(u*250,1)*np.minimum((.30-u)*20,1),.5)
# Mammut: Trompeten, tiefes Grollen, schwerer Tritt
u=t(2.1); f=np.interp(u,[0,.12,.5,1.1,1.7,2.1],[230,430,520,560,430,250])*(1+.02*np.sin(2*np.pi*27*u)); ph=2*np.pi*np.cumsum(f)/SR
y=sum(np.sin(k*ph+k*.7)/k**.55 for k in range(1,14)); rau=1+.45*np.sign(np.sin(2*np.pi*np.cumsum(np.interp(u,[0,1,2.1],[62,85,48]))/SR))*.6; y=np.tanh(y*rau*.30)+band(len(u),900,3500)/3e2*.1
z=band(len(u),700,4200); z/=np.abs(z).max(); y=(y+z*.35)*np.interp(u,[0,.06,.3,1.2,1.8,2.1],[0,.7,1,.9,.5,0]); ab('mammut0',hall(y,2.2,.35),.85)
u=t(2.6); f=31*(1+.12*np.sin(np.pi*u/2.6)); ph=2*np.pi*np.cumsum(f)/SR; y=sum(np.sin(k*ph+k*k)/k**.6 for k in range(1,16)); y=np.tanh(y*.5)*(.7+.3*np.sin(2*np.pi*9*u))*np.interp(u,[0,.3,1.7,2.6],[0,1,.8,0]); ab('mammut1',hall(y,1.6,.3),.85)
u=t(.55); z=band(len(u),200,1800); z/=np.abs(z).max(); y=np.sin(2*np.pi*(52*u-24*u*u))*np.exp(-u*9)+z*np.exp(-u*16)*.4; ab('stampf',y*np.minimum(1,u*400),.85)
