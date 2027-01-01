# Klaenge fuer die Hoehle: Tropfen, Baer, Fledermaeuse, Knochenfloete, Malen. Aufruf: python tools/hoehle_klaenge.py <Zielordner>
import numpy as np, sys, wave
from numpy.fft import rfft,irfft,rfftfreq
SR=44100; out=sys.argv[1]; r=np.random.default_rng(11)
def band(n,a,b,loop=False):
    f=rfftfreq(n,1/SR); return irfft(rfft(r.standard_normal(n))*np.exp(-((np.log(np.maximum(f,1))-np.log((a*b)**.5))/(np.log(b/a)/2))**2),n)
def hall(x,s,k,loop=False):
    n=int(s*SR); h=r.standard_normal(n)*np.exp(-np.arange(n)/SR*6.9/s); h=np.convolve(h,np.ones(9)/9,'same'); h[0]=0; h/=np.sqrt((h**2).sum()); m=len(x)+(0 if loop else n); H=np.zeros(m); H[:n]=h; y=irfft(rfft(x,m)*rfft(H),m); z=np.zeros(m); z[:len(x)]=x; return z+k*y
def ab(n,x,g):
    x=x/np.abs(x).max()*g; w=wave.open(f'{out}/{n}.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close(); print(n,round(len(x)/SR,2),'s')
t=lambda s:np.arange(int(s*SR))/SR
# Tropfen, 16 s Schleife
n=16*SR; x=np.zeros(n); q=0.3
while q<15.6:
    u=t(.13); f0=r.uniform(700,1900); d=np.sin(2*np.pi*(f0*u+f0*2.2*u*u))*np.exp(-u*r.uniform(28,60))*np.minimum(u*900,1)*r.uniform(.15,1)**2; i=int(q*SR); x[i:i+len(d)]+=d[:n-i]; q+=r.exponential(.62)+.08
b=band(n,45,160); ab('tropfen',hall(x,2.6,.55,True)+b/np.abs(b).max()*.10,.6)
# Baer: tiefe rauhe Stimme
def stimme(s,f,hoch,roh):
    u=t(s); p=f*(1+.16*np.sin(np.pi*u/s))*(1+.03*np.interp(u,np.linspace(0,s,40),r.standard_normal(40))); ph=2*np.pi*np.cumsum(p)/SR; y=sum(np.sin(k*ph+r.random()*6)/k**.75*(1.6 if 350<k*f<750 else 1)*(.9 if 1000<k*f<1500 else 1) for k in range(1,26)); am=.55+.45*np.sin(2*np.pi*27*u+2*np.sin(2*np.pi*7*u)); y=y/np.abs(y).max()*am+band(len(u),300,1700)/3*roh; return y*np.minimum(u/hoch,1)*np.minimum((s-u)/(.4*s),1)
ab('baer_bruell',hall(np.tanh(stimme(1.9,62,.12,.55)*2.2),1.6,.35),.92)
ab('baer_brumm',hall(stimme(1.3,46,.3,.18),1.0,.25),.6)
u=t(4.4); at=np.clip(np.sin(2*np.pi*u/4.4),0,1)**1.5; aus=np.clip(-np.sin(2*np.pi*u/4.4),0,1)**1.2; ab('baer_schnarch',band(len(u),130,520)*at*(.6+.4*np.sin(2*np.pi*23*u))+band(len(u),90,900)*aus*.45,.5)
# Fledermaeuse
n=int(3*SR); x=np.zeros(n)
for _ in range(90):
    q=r.beta(1.6,2.6)*2.8; u=t(r.uniform(.02,.05)); f=r.uniform(5200,8200); d=np.sin(2*np.pi*(f*u-f*3*u*u))*np.hanning(len(u))*r.uniform(.2,1); i=int(q*SR); d=d[:n-i]; x[i:i+len(d)]+=d
u=t(3); fl=band(n,200,1500)*(.5+.5*np.sign(np.sin(2*np.pi*13*u)))*np.interp(u,[0,.4,1.6,3],[0,1,.7,0]); ab('fleder',hall(x*.4+fl/np.abs(fl).max()*.6,1.4,.4),.55)
# Knochenfloete: fuenf Toene, leicht unsicher geblasen
x=np.zeros(int(6.4*SR)); q=0.05
for f,s in((587,.62),(698,.34),(784,.80),(698,.30),(587,.42),(523,.95),(587,.36),(784,.40),(880,1.35)):
    u=t(s+.10); v=1+.006*np.sin(2*np.pi*5.2*u)*np.minimum(u/.3,1)-.025*np.exp(-u*30); ph=2*np.pi*np.cumsum(f*v)/SR; e=np.minimum(u/.045,1)*np.minimum((s+.10-u)/.09,1); d=(np.sin(ph)+.22*np.sin(2*ph)+.07*np.sin(3*ph))*e+band(len(u),f*.9,f*3.2)*.13*e; i=int(q*SR); x[i:i+len(d)]+=d[:len(x)-i]; q+=s
ab('floete',hall(x,1.8,.30),.5)
u=t(.55); ab('malen',band(len(u),900,4200)*np.sin(np.pi*u/.55)**1.5*(.7+.3*np.sin(2*np.pi*11*u)),.35)
