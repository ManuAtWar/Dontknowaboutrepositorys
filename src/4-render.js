/* ===== Zeichnen ===== */
const cv=$('#world'),G=cv.getContext('2d');let VW=390,VH=800,DPR=1,maxDpr=2;
function resize(){DPR=Math.min(maxDpr,devicePixelRatio||1);VW=innerWidth;VH=innerHeight;const w=Math.min(VW,560);cv.width=w*DPR;cv.height=VH*DPR;cv.style.width=w+'px';cv.style.height=VH+'px';VW=w;cam.z=Math.max(cam.z,fitZ())}
const fitZ=()=>VW/(WW+60);
const sx=x=>(x-cam.x)*cam.z+VW/2, sy=y=>(y-cam.y)*cam.z+VH/2, wx=x=>(x-VW/2)/cam.z+cam.x, wy=y=>(y-VH/2)/cam.z+cam.y;
function clampCam(){cam.z=clamp(cam.z,fitZ(),2.6);const hw=VW/2/cam.z,m=30;cam.x=hw*2>=WW+m*2?WW/2:clamp(cam.x,hw-m,WW+m-hw);const hh=VH/2/cam.z;const top=-430+hh-(110/cam.z),bot=ROWS*CH+80-hh+(80/cam.z);cam.y=clamp(cam.y,Math.min(top,bot),bot)}

const mkC=(w,h,k=3)=>{const c=document.createElement('canvas');c.width=w*k;c.height=h*k;const g=c.getContext('2d');g.scale(k,k);return[c,g]};
let seed=7;const sr=()=>(seed=(seed*16807)%2147483647)/2147483647;
const Rr=(g,x,y,w,h,c,r)=>{g.fillStyle=c;if(r){g.beginPath();g.roundRect(x,y,w,h,r);g.fill()}else g.fillRect(x,y,w,h)};
const Cc=(g,x,y,r,c)=>{g.fillStyle=c;g.beginPath();g.arc(x,y,r,0,7);g.fill()};
const Ln=(g,p,c,w=1.5)=>{g.strokeStyle=c;g.lineWidth=w;g.lineCap='round';g.lineJoin='round';g.beginPath();g.moveTo(p[0],p[1]);for(let i=2;i<p.length;i+=2)g.lineTo(p[i],p[i+1]);g.stroke()};
const Pg=(g,p,c)=>{g.fillStyle=c;g.beginPath();g.moveTo(p[0],p[1]);for(let i=2;i<p.length;i+=2)g.lineTo(p[i],p[i+1]);g.fill()};

/* Erdkacheln */
const SOIL=LAYERS.map((L,k)=>[0,1,2,3].map(()=>{const[c,g]=mkC(CW,CH,2);Rr(g,0,0,CW,CH,L.c[0]);
  for(let i=0;i<9;i++){const x=sr()*CW,y=sr()*CH,w=8+sr()*22;g.globalAlpha=.55;g.fillStyle=L.c[sr()<.5?1:2];g.beginPath();g.ellipse(x,y,w,3+sr()*6,sr()*.5-.25,0,7);g.fill()}g.globalAlpha=1;
  for(let i=0;i<(k>1?5:7);i++){const x=6+sr()*(CW-12),y=6+sr()*(CH-12),r=1.5+sr()*(k>1?6:3);Pg(g,[x-r,y,x-r*.4,y-r*.8,x+r*.7,y-r*.6,x+r,y+r*.3,x,y+r*.8],L.c[2]);Pg(g,[x-r*.8,y-r*.1,x-r*.3,y-r*.7,x+r*.6,y-r*.5,x,y],L.c[1])}
  if(k===0)for(let i=0;i<3;i++){const x=sr()*CW;Ln(g,[x,0,x+sr()*8-4,12,x+sr()*14-7,24+sr()*10],'#7d5538',1)}
  if(k===4)for(let i=0;i<2;i++){const x=sr()*60+6,y=sr()*50+10;Pg(g,[x-3,y,x,y-11,x+3,y],'#5d8f91');Pg(g,[x,y-11,x+3,y,x+1,y],'#8cc4bd')}
  if(k===5)for(let i=0;i<2;i++){const x=sr()*50,y=sr()*50+6;Ln(g,[x,y,x+9,y+5,x+14,y+2,x+22,y+9],'#d2521f',2);Ln(g,[x,y,x+9,y+5,x+14,y+2,x+22,y+9],'#f3a04a',.8)}
  return c}));
const glow=(c,s=128)=>{const e=document.createElement('canvas');e.width=e.height=s;const g=e.getContext('2d'),r=g.createRadialGradient(s/2,s/2,0,s/2,s/2,s/2);r.addColorStop(0,c);r.addColorStop(1,'rgba(0,0,0,0)');g.fillStyle=r;g.fillRect(0,0,s,s);return e};
const GW=glow('rgba(255,190,105,.55)'),GR=glow('rgba(230,50,30,.6)'),GG=glow('rgba(110,230,170,.5)'),GB=glow('rgba(140,205,255,.5)');

/* Einrichtung je Raum: g, Stufe. Boden bei y=57 */
const F=57,bed=(g,x,y,c)=>{Rr(g,x,y,26,3,'#4b372a');Rr(g,x+1,y-5,24,5,c,2);Rr(g,x+2,y-7,7,4,'#efe5d0',1);Rr(g,x,y,2,7,'#33251c');Rr(g,x+24,y,2,7,'#33251c')},
 shelf=(g,x,y,w,c)=>{Rr(g,x,y,w,2,'#4a3526');for(let i=0;i<w/6-.5;i++)Rr(g,x+1+i*6,y-6-(i%2),4.5,6+(i%2),c[i%c.length],.6)},
 screen=(g,x,y,w,h,c='#6fd0b5')=>{Rr(g,x,y,w,h,'#1c1f1e',1);Rr(g,x+1.5,y+1.5,w-3,h-3,c);Ln(g,[x+3,y+h*.6,x+w*.35,y+h*.4,x+w*.6,y+h*.65,x+w-3,y+h*.35],'#17352e',.9)},
 desk=(g,x,w,c='#6b4a30')=>{Rr(g,x,F-15,w,3,c);Rr(g,x+1,F-12,2.5,12,'#3c2a1d');Rr(g,x+w-3.5,F-12,2.5,12,'#3c2a1d')},
 plant=(g,x,y,s=1)=>{Rr(g,x-3*s,y-5*s,6*s,5*s,'#a4552f',1);for(const a of[-.9,-.3,.3,.9]){g.fillStyle='#5d8d47';g.beginPath();g.ellipse(x+a*5*s,y-10*s,2.2*s,6*s,a*.7,0,7);g.fill()}};
const DRAW={
  sleep(g,l){bed(g,6,F-8,'#a5533b');bed(g,40,F-8,'#4d7a78');if(l>1)bed(g,6,F-27,'#c0924a');if(l>2)bed(g,40,F-27,'#7b5a77');Rr(g,33,F-12,6,12,'#5b4030');Rr(g,34,F-17,4,5,'#f3c878',1)},
  kitchen(g,l){Rr(g,6,F-18,30,18,'#b9b1a0');Rr(g,6,F-20,30,3,'#73563c');Rr(g,9,F-13,10,10,'#2b2724',1);Rr(g,11,F-11,6,5,'#d9692c');Rr(g,22,F-28,9,8,'#8b9693',1);Ln(g,[31,F-26,35,F-26],'#55504a',1.5);shelf(g,40,F-28,26,['#c65f3a','#d9b25a','#7d9a62']);Rr(g,44,F-14,20,3,'#7a5236');Rr(g,46,F-11,2,11,'#4a3324');Rr(g,60,F-11,2,11,'#4a3324');if(l>2)Rr(g,38,F-24,0,0,'#000');Cc(g,54,F-16,3,'#d9c9a5')},
  bath(g,l){Rr(g,4,8,64,30,'#8fb0ab');for(let i=0;i<8;i++)Ln(g,[4+i*8,8,4+i*8,38],'#7b9b97',.6);Rr(g,8,F-13,28,11,'#f1ece0',5);Ln(g,[12,F-13,12,F-22,17,F-22],'#8d8d88',1.6);Rr(g,48,F-10,9,10,'#f1ece0',2);Rr(g,55,F-20,6,12,'#ded8ca',1);Rr(g,44,F-38,12,12,'#cfe5e6',1)},
  medbay(g,l){Rr(g,6,F-11,30,4,'#e9e5da',1);Rr(g,8,F-7,2,7,'#7f8480');Rr(g,32,F-7,2,7,'#7f8480');Rr(g,7,F-15,8,4,'#fff',1);Ln(g,[38,F,38,F-32,42,F-32],'#8c918d',1.4);Rr(g,40,F-31,5,8,'#d5564b',1);Rr(g,48,F-30,18,30,'#d9dcd4',1);Rr(g,55,F-26,4,12,'#c8382b');Rr(g,51,F-22,12,4,'#c8382b');if(l>2)screen(g,14,F-34,16,11,'#8fe0b0')},
  common(g,l){Rr(g,6,F-10,30,7,'#a54e3a',2);Rr(g,6,F-18,30,9,'#bb5d45',3);Rr(g,4,F-13,5,10,'#8e4030',2);Rr(g,33,F-13,5,10,'#8e4030',2);Rr(g,44,F-9,18,2.5,'#7a5236');Rr(g,52,F-7,2,7,'#4a3324');Rr(g,49,F-13,5,4,'#e9dcc0',1);Rr(g,46,F-34,16,12,'#cf9d4f');Pg(g,[47,F-23,53,F-30,57,F-26,61,F-23],'#4d7a6a');if(l>2)plant(g,65,F)},
  cinema(g,l){Rr(g,4,10,64,26,'#5e2424');Rr(g,14,12,44,21,'#efe9d8');Cc(g,34,21,5,'#6d7f82');Rr(g,28,25,14,8,'#6d7f82',3);for(let i=0;i<4;i++){Rr(g,9+i*14,F-12,11,9,'#92302b',3);Rr(g,9+i*14,F-4,11,4,'#5b1d1c')}},
  bar(g,l){shelf(g,8,F-26,56,['#5f8f63','#c98b38','#93423a','#d9cfae']);if(l>1)shelf(g,8,F-38,56,['#c98b38','#7e9ca0','#93423a']);Rr(g,14,F-14,44,14,'#6d4327');Rr(g,12,F-16,48,3,'#9c6a3d');Rr(g,24,F-21,3,5,'#f0dfae');Rr(g,42,F-21,3,5,'#e0a845')},
  gym(g,l){Rr(g,8,F-5,26,3,'#2f2b29');Ln(g,[31,F-4,35,F-24],'#7e7f7b',2);Rr(g,30,F-26,9,3,'#c4523a');Ln(g,[46,F-8,64,F-8],'#8f918c',2);for(const x of[46,49,61,64])Rr(g,x-1.5,F-14,3,12,'#2d2a28',1);Ln(g,[55,8,55,20],'#777',1);Rr(g,50,20,10,20,'#8d3a2c',4)},
  library(g,l){for(let i=0;i<4;i++)shelf(g,6,F-2-i*12,34,['#9c4a35','#4a7270','#c39a4c','#6d5876','#d8caa6']);Rr(g,4,8,2,F-8,'#4a3526');Rr(g,40,8,2,F-8,'#4a3526');Rr(g,48,F-12,16,9,'#56705c',3);Rr(g,48,F-21,5,14,'#4a624f',2);Ln(g,[66,F,66,F-28],'#6b5136',1.5);Pg(g,[61,F-24,71,F-24,68,F-31,64,F-31],'#e8bb68')},
  chapel(g,l){Pg(g,[26,34,26,17,36,8,46,17,46,34],'#3e5866');Pg(g,[28,33,28,18,36,11,36,33],'#d08a45');Pg(g,[36,11,44,18,44,33,36,33],'#7fb0a5');Rr(g,28,F-12,16,12,'#77553a');for(const x of[30,36,42]){Rr(g,x-1,F-17,2,5,'#f2ead4');Cc(g,x,F-19,1.5,'#ffd27a')}Rr(g,6,F-8,14,3,'#5b402c');Rr(g,52,F-8,14,3,'#5b402c')},
  filter(g,l){for(let i=0;i<Math.min(3,1+l/2|0);i++){Rr(g,8+i*15,F-32,12,32,'#8fa6a8',4);Rr(g,10+i*15,F-20,8,16,'#4d9fb8',2);Rr(g,10+i*15,F-28,3,24,'rgba(255,255,255,.35)',1)}Ln(g,[6,F-38,62,F-38,62,F-14],'#6d7d7c',3);Rr(g,56,F-14,12,14,'#7d8b89',2);Cc(g,62,F-8,3,'#e8dcc0')},
  hydro(g,l){for(let k=0;k<(l>2?3:2);k++){const y=F-3-k*17;Rr(g,6,y,60,3,'#c9cdc3');Rr(g,6,y-13,60,1.6,'#e58ac0');for(let i=0;i<7;i++){Cc(g,11+i*8.5,y-3,3.4,i%3?'#6da04e':'#8bbd5e');Cc(g,13+i*8.5,y-5,2.4,i%2?'#a2cc72':'#d8583a')}}},
  shroom(g,l){for(let k=0;k<2;k++){const y=F-k*19;Rr(g,6,y-6,60,6,'#4a3222',1);for(let i=0;i<8;i++){const x=10+i*7.6,h=3+(i*5%4);Rr(g,x-1,y-6-h,2,h,'#e8dcc0');g.fillStyle=i%3?'#c98d5b':'#9fd6b4';g.beginPath();g.arc(x,y-6-h,3.2,Math.PI,0);g.fill()}}},
  coop(g,l){Rr(g,4,F-3,64,3,'#c9a24f');Rr(g,8,F-26,24,2,'#6d4c30');for(const[x,y,c]of[[14,F-28,'#efe6d2'],[25,F-28,'#a7613a'],[42,F-5,'#efe6d2'],[56,F-5,'#7c4a34']]){g.fillStyle=c;g.beginPath();g.ellipse(x,y-3,5,4,0,0,7);g.fill();Cc(g,x+4,y-7,2.3,c);Rr(g,x+3,y-10.5,2.5,2,'#c5352a');Pg(g,[x+6,y-7,x+8.5,y-6.3,x+6,y-5.6],'#e3a53c')}Rr(g,46,F-24,18,10,'#7b5636',1);Cc(g,55,F-19,3,'#2b1d13')},
  insect(g,l){for(let k=0;k<3;k++)for(let i=0;i<3;i++){const x=7+i*20,y=F-13-k*15;Rr(g,x,y,18,12,'#b8c0a8',1);Rr(g,x+1.5,y+1.5,15,9,'#6b5b34');for(let j=0;j<5;j++)Cc(g,x+4+j*2.6,y+5+(j*7%5),1.2,'#d7b466')}},
  store(g,l){const B=['#a9763f','#8f5f33','#bb8a50'];for(let i=0;i<Math.min(9,2+l*2);i++){const x=7+(i%4)*15,y=F-13-(i/4|0)*14;Rr(g,x,y,13,13,B[i%3]);Rr(g,x,y+5,13,2,'#6e4624');Rr(g,x+5,y,3,13,'rgba(0,0,0,.12)')}Rr(g,66,F-16,0,0,'#000')},
  cold(g,l){Rr(g,4,8,64,F-8,'#b9d0d2');for(let i=0;i<3;i++){Rr(g,9+i*19,F-36,16,36,'#e5edec',1);Rr(g,11+i*19,F-33,12,14,'#8fb9c2');Rr(g,11+i*19,F-16,12,13,'#8fb9c2');Rr(g,22+i*19,F-24,1.5,8,'#637573')}},
  air(g,l){Rr(g,8,F-36,36,36,'#7f8b84',3);Cc(g,26,F-18,14,'#2d3231');Ln(g,[44,F-28,62,F-28,62,8],'#929e97',6);Rr(g,50,F-14,14,14,'#5f6b65',1);for(let i=0;i<3;i++)Rr(g,52,F-12+i*4,10,1.5,'#2d3231')},
  bike(g,l){g.lineWidth=2;g.strokeStyle='#262321';for(const x of[22,46]){g.beginPath();g.arc(x,F-9,8,0,7);g.stroke()}Ln(g,[22,F-9,31,F-22,42,F-22,33,F-9,22,F-9],'#c8472e',2);Ln(g,[42,F-22,46,F-9],'#c8472e',2);Ln(g,[31,F-22,30,F-27],'#333',1.6);Rr(g,26,F-29,9,2.5,'#2a2522',1);Ln(g,[42,F-22,41,F-28,46,F-29],'#333',1.6);Rr(g,56,F-15,10,15,'#c39a3c',1);Rr(g,58,F-12,6,4,'#26211c')},
  diesel(g,l){Rr(g,8,F-24,40,20,'#b8502c',3);Rr(g,8,F-24,40,5,'#d1683f',2);for(let i=0;i<5;i++)Rr(g,13+i*5,F-16,2.5,9,'#5e2414');Rr(g,10,F-4,36,4,'#2c2522');Ln(g,[40,F-24,40,10],'#6d6660',4);Rr(g,53,F-22,13,22,'#6f7a45',2);Rr(g,53,F-16,13,2,'#4c552c');Rr(g,53,F-8,13,2,'#4c552c')},
  bio(g,l){Cc(g,24,F-18,17,'#6f8a4a');Cc(g,20,F-23,8,'#8ba862');Rr(g,6,F-5,36,5,'#46532f');Ln(g,[38,F-28,54,F-28,54,F-16],'#8a8f7c',3);Rr(g,48,F-17,18,17,'#8d9484',2);Rr(g,51,F-13,12,5,'#26291f')},
  turbine(g,l){Rr(g,4,F-10,64,10,'#3f8ca3');Cc(g,30,F-19,16,'#6c777a');Cc(g,30,F-19,12,'#2b3436');Rr(g,50,F-30,16,20,'#8a9795',2);Ln(g,[42,F-20,52,F-20],'#a8b3b0',4)},
  geo(g,l){Rr(g,8,F-14,56,14,'#3a2320',2);Rr(g,12,F-10,48,6,'#e0602a',2);for(const x of[18,34,50])Rr(g,x-4,10,8,F-22,'#8b837b',2),Rr(g,x-4,20,8,3,'#d8a04c');},
  reactor(g,l){Rr(g,18,F-40,36,40,'#7c8a8a',10);Rr(g,23,F-33,26,26,'#1d2f30',7);for(let i=0;i<4;i++)Rr(g,27+i*5.4,F-30,2.6,20,'#a8f5e2');Rr(g,5,F-18,10,18,'#d0b23c',1);Pg(g,[7,F-6,10,F-12,13,F-6],'#26211c');Ln(g,[54,F-30,64,F-30,64,F],'#94a09e',4)},
  battery(g,l){for(let i=0;i<4;i++)for(let k=0;k<Math.min(3,1+l/2|0);k++){const x=7+i*15.5,y=F-14-k*15;Rr(g,x,y,12,13,'#34403d',1);Rr(g,x+2,y-2,2.5,2,'#c8472e');Rr(g,x+8,y-2,2.5,2,'#bcbcb0');Rr(g,x+2,y+8,8,2,'#7fd49a')}},
  work(g,l){desk(g,6,36);Rr(g,10,F-21,9,6,'#8d3a2c',1);Ln(g,[24,F-16,30,F-23],'#9aa09a',2);Rr(g,6,10,38,18,'#8b6a48');for(let i=0;i<5;i++)Ln(g,[11+i*7,13,11+i*7,22+(i%2)*3],i%2?'#d1cfc4':'#c4523a',2);Rr(g,50,F-26,14,26,'#5f7a78',2);Cc(g,57,F-18,4.5,'#d7d2c2');Rr(g,48,F-3,18,3,'#393533')},
  lab(g,l){desk(g,5,60,'#d6d8d0');for(const[x,c]of[[12,'#66c7a4'],[21,'#e0793c'],[30,'#8e74b4']]){Pg(g,[x-4,F-15,x-1.3,F-22,x+1.3,F-22,x+4,F-15],c);Rr(g,x-1.3,F-26,2.6,5,'#dfe8e4')}screen(g,42,F-29,19,13);if(l>2){Rr(g,8,11,26,14,'#e6ebe4',1);Ln(g,[11,15,30,15],'#8a9a93',1);Ln(g,[11,19,24,19],'#8a9a93',1)}},
  radio(g,l){desk(g,8,54);Rr(g,12,F-31,30,16,'#4c5a4a',2);Cc(g,20,F-23,5,'#e5d9b5');Ln(g,[20,F-23,23,F-26],'#c8382b',1.2);for(let i=0;i<4;i++)Cc(g,30+i*3,F-20,1.2,'#e0a845');Rr(g,46,F-23,12,8,'#2b2a28',1);Ln(g,[50,F-23,50,8],'#9aa09a',1.2);Ln(g,[46,14,54,14],'#9aa09a',1);Ln(g,[47,11,53,11],'#9aa09a',1)},
  drone(g,l){Rr(g,6,F-4,60,4,'#d2a93b');for(let i=0;i<8;i++)Pg(g,[8+i*8,F,12+i*8,F-4,15+i*8,F-4,11+i*8,F],'#26231f');for(const[x,y]of l>2?[[22,F-14],[50,F-30]]:[[36,F-16]]){Rr(g,x-7,y,14,6,'#3b4643',2);Ln(g,[x-12,y-2,x+12,y-2],'#8a9794',1.5);for(const a of[-12,12])Rr(g,x+a-5,y-5,10,1.6,'#c9d2cc');Cc(g,x,y+4,1.6,'#e8492f')}},
  garage(g,l){Rr(g,8,F-17,50,11,'#5f7560',3);Pg(g,[18,F-17,24,F-27,42,F-27,48,F-17],'#5f7560');Pg(g,[21,F-18,25,F-25,32,F-25,32,F-18],'#bfd6d2');Pg(g,[34,F-18,34,F-25,41,F-25,45,F-18],'#bfd6d2');Cc(g,20,F-6,6,'#25211f');Cc(g,47,F-6,6,'#25211f');Cc(g,20,F-6,2.5,'#a5a69e');Cc(g,47,F-6,2.5,'#a5a69e');Rr(g,56,F-14,3,3,'#f4d58a')},
  armory(g,l){Rr(g,6,9,60,30,'#5a4a3a');for(let i=0;i<Math.min(4,1+l);i++){const y=14+i*6.5;Ln(g,[12,y,46,y],'#2a2827',2.6);Ln(g,[12,y,17,y+4],'#7b4f2e',3);Rr(g,28,y,3,4,'#2a2827')}Rr(g,51,13,12,22,'#6f7a45',2);Rr(g,8,F-12,22,12,'#5d6a3c',1);Rr(g,34,F-9,20,9,'#77844b',1);Rr(g,12,F-8,14,2,'#e6dcb8')},
  lock(g,l){Rr(g,6,8,8,F-8,'#8b9693');Rr(g,58,8,8,F-8,'#8b9693');Cc(g,36,F-22,17,'#6d7876');Cc(g,36,F-22,12,'#98a39f');for(let i=0;i<4;i++){const a=i*Math.PI/4;Ln(g,[36-Math.cos(a)*9,F-22-Math.sin(a)*9,36+Math.cos(a)*9,F-22+Math.sin(a)*9],'#4b5553',2.4)}for(let i=0;i<8;i++)Pg(g,[6+i*8,F,10+i*8,F-3,14+i*8,F-3,10+i*8,F],i%2?'#d2a93b':'#26231f')},
  watch(g,l){for(let i=0;i<3;i++)for(let k=0;k<2;k++)screen(g,8+i*19,12+k*13,17,11,['#7fc9b4','#93b7a0','#d08a55'][(i+k)%3]);desk(g,8,54);Rr(g,24,F-18,20,3,'#23211f',1)},
  train(g,l){Cc(g,20,25,12,'#e9dfca');Cc(g,20,25,8,'#c8382b');Cc(g,20,25,4,'#e9dfca');Cc(g,20,25,1.6,'#c8382b');Ln(g,[52,F,52,F-26],'#7b5636',3);Ln(g,[43,F-18,61,F-18],'#7b5636',3);Rr(g,46,F-26,12,16,'#c2a269',4);Cc(g,52,F-31,5,'#c2a269');Rr(g,6,F-4,28,4,'#4d6f77',1)},
  jail(g,l){Rr(g,8,F-9,24,3,'#6a6a64');Rr(g,8,F-12,24,3,'#a49c86',1);Rr(g,52,F-8,9,8,'#c9c7bb',2);for(let i=0;i<9;i++)Rr(g,6+i*7.5,8,2,F-8,'#33312f')},
  panic(g,l){Rr(g,4,8,64,F-8,'#59646a');for(let i=0;i<4;i++)for(let k=0;k<3;k++)Cc(g,10+i*17,14+k*14,1.4,'#8b979c');Rr(g,24,F-34,24,34,'#a8492f',2);Rr(g,27,F-31,18,28,'#c25b3c',1);Cc(g,36,F-17,5,'#e8dcc0');Ln(g,[32,F-17,40,F-17],'#6b2c1c',2)}
};
const WALL=[['#7c5a3d','#6b4c33'],['#8a7258','#7a644c'],['#8d8474','#7e7566'],['#7f8a83','#717c75'],['#96a39b','#87948c']];
const rcache={};
function roomImg(t,l,L,R){const k=t+l+L+R;if(rcache[k])return rcache[k];const[c,g]=mkC(CW,CH,3),w=WALL[l-1];
  Rr(g,0,0,CW,CH,'#2a1c14');const a=L?0:4,b=R?CW:CW-4;Rr(g,a,6,b-a,F-6,w[0]);
  if(l<3)for(let i=0;i<6;i++)Rr(g,a,6+i*9,b-a,1,w[1]);else for(let i=0;i<4;i++)Rr(g,i*18+(L?0:4),6,1,F-6,w[1]);
  const gr=g.createLinearGradient(0,6,0,F);gr.addColorStop(0,'rgba(255,205,130,.28)');gr.addColorStop(1,'rgba(20,8,0,.3)');g.fillStyle=gr;g.fillRect(a,6,b-a,F-6);
  g.save();g.beginPath();g.rect(a,6,b-a,CH);g.clip();DRAW[t](g,l);g.restore();
  Rr(g,0,F,CW,7,l<3?'#4a3324':'#4d5350');Rr(g,0,F,CW,1.6,l<3?'#8a6243':'#a3ada6');Rr(g,0,0,CW,6,l<3?'#4a3324':'#4d5350');Rr(g,0,5,CW,1,'rgba(0,0,0,.35)');
  if(!L)Rr(g,0,0,4,CH,l<3?'#5a3f2c':'#5f6763');if(!R)Rr(g,CW-4,0,4,CH,l<3?'#3b291d':'#434a47');
  Rr(g,CW/2-5,6,10,2.4,'#e9dcb8',1);
  for(let i=0;i<l;i++)Rr(g,CW/2-l*2.5+i*5,1.6,3.6,2.4,'#f0b95a',.6);
  return rcache[k]=c}

/* Figuren */
const SKIN=['#f0c8a0','#d9a273','#b67a4e','#8a5636','#f6d9bb'],HAIR=['#2a1d15','#5b3520','#b77b35','#8f3b22','#d8cdb8','#1a1a1c'],SHIRT=['#c4523a','#4d7f7c','#c79a3f','#7a5a7e','#6f8a4c','#54708a','#d9cdb4'];
function human(g,x,y,s,o){ // Füße bei x,y ; Höhe ca. 40*s
  const w=o.walk?Math.sin(o.ph):0,d=o.dir||1;g.save();g.translate(x,y);g.scale(s*d,s);
  g.lineCap='round';const leg=(a,c)=>{g.strokeStyle=c;g.lineWidth=5;g.beginPath();g.moveTo(0,-15);g.lineTo(a*5,-1.5);g.stroke()};leg(-w-.35,o.pant2||'#2c2a30');leg(w+.35,o.pant||'#3b3942');
  const by=-Math.abs(w)*1.2;g.strokeStyle=o.skin2||o.skin;g.lineWidth=3.6;
  if(o.z){const r=Math.sin(o.ph*.7)*2;g.beginPath();g.moveTo(-1,-25+by);g.lineTo(11,-24+r+(o.atk?-4:0));g.stroke()}else if(o.gun){g.beginPath();g.moveTo(-1,-25);g.lineTo(9,-23);g.stroke()}else{g.beginPath();g.moveTo(-3,-26+by);g.lineTo(-5+w*4,-15+by);g.stroke()}
  g.fillStyle=o.shirt;g.beginPath();g.roundRect(-6,-29+by,12,16,4);g.fill();g.fillStyle='rgba(0,0,0,.18)';g.fillRect(-6,-27+by,3.4,13);
  if(o.z){g.fillStyle='#6d231b';g.fillRect(0,-22+by,4,5);g.fillStyle=o.shirt;}
  g.strokeStyle=o.skin;g.beginPath();if(o.z){const r=Math.sin(o.ph*.7+1)*2;g.moveTo(1,-26+by);g.lineTo(13,-27+r+(o.atk?3:0))}else if(o.gun){g.moveTo(1,-25);g.lineTo(10,-24)}else{g.moveTo(3,-26+by);g.lineTo(5-w*4,-15+by)}g.stroke();
  if(o.gun){g.fillStyle='#23211f';g.fillRect(6,-26,14,3)}
  Cc(g,o.z?1.5:0,-35+by,6.6,o.skin);
  if(o.hair!=null){g.fillStyle=o.hair;g.beginPath();g.arc(o.z?1:-.6,-36.6+by,6.8,Math.PI*.95,Math.PI*1.95);g.fill();if(o.long)g.fillRect(-7.2,-38+by,4,10)}
  if(o.z){Cc(g,4.5,-36+by,1.5,'#ffe9a8');Rr(g,3,-32+by,4,1.8,'#3b1512')}else Cc(g,3.6,-35.4+by,1,'#2a1a12');
  g.restore()}
function drawPerson(g,p){const o=p._o||(p._o=0);human(g,p.x,p.y,1,{walk:p.walk,ph:p.ph,dir:p.dir,skin:p.sick?'#c3cf96':SKIN[p.look[0]],hair:HAIR[p.look[1]],shirt:p.shirt||SHIRT[p.look[2]],long:p.look[3]>0,gun:p.up&&W});
  if(p.hp<60||W&&!p.up&&p.hp<95){Rr(g,p.x-11,p.y-49,22,3.4,'#1a1210');Rr(g,p.x-10,p.y-48.3,20*p.hp/100,2,p.hp<35?'#e8492f':'#8fc26a')}
  if(p.food<15||p.water<15)Cc(g,p.x+9,p.y-46,3,'#e8a04a');if(p.jail)Rr(g,p.x-7,p.y-22,14,3,'#e8dcc0')}
function drawZ(g,z){const T=z.T,s=T.s;if(z.st==='dig'){Cc(g,z.x,z.y-14,17,'#2a1a10');g.globalAlpha=.9}
  const sh=z.fl>0?'#fff':z.k==='run'?'#8c4a3c':z.k==='tank'?'#4a5560':z.k==='boss'?'#4b3236':z.k==='zero'?'#e5e1ea':z.k==='spit'?'#5b6b34':z.k==='scream'?'#8d6d7c':z.k==='dig'?'#5c4632':'#5b5f58';
  human(g,z.x,z.y+(z.st==='out'?z.j*.35+3:0),s,{z:1,walk:1,ph:z.ph,atk:z.atk&&Math.sin(clock*12)>0,dir:z.st==='out'?-z.side:(z.nx?Math.sign(cx(S.cells[z.nx-1].c)-z.x)||1:1),skin:z.fl>0?'#fff':T.c,shirt:sh,pant:'#38342f',pant2:'#26231f',hair:z.k==='zero'||z.k==='boss'?null:'#3a3128'});
  if(z.k==='tank'&&z.st!=='x'){Rr(g,z.x-9,z.y-42,18,15,'#6f7c84',3);Rr(g,z.x-8,z.y-58,16,7,'#6f7c84',3)}
  if(z.k==='spit')Cc(g,z.x,z.y-20,5+Math.sin(z.ph)*1,'#b4d84a');
  g.globalAlpha=1;if(z.hp<z.max){const w=20*s,y=z.y-50*s;Rr(g,z.x-w/2-1,y-1,w+2,4,'#1a1210');Rr(g,z.x-w/2,y,w*z.hp/z.max,2,'#e8492f')}}

/* Himmel und Oberfläche */
function mix(a,b,t){const p=h=>[1,3,5].map(i=>parseInt(h.substr(i,2),16)),x=p(a),y=p(b);return`rgb(${x.map((v,i)=>Math.round(v+(y[i]-v)*t))})`}
const SKY={day:['#7fa6a8','#dcd3b4'],night:['#141c24','#2f4147'],dusk:['#4b4a5c','#d98a58'],after:['#5d5a4e','#a98f66'],anight:['#1c1416','#5a2a22']};
const STARS=Array.from({length:60},()=>[sr()*800-70,-sr()*380-90,sr()*1.3+.4]),SKYL=Array.from({length:18},(_,i)=>[i*46-70,40+sr()*90,30+sr()*18,sr()]);
const DROPS=Array.from({length:70},()=>[sr()*760-50,sr()*460,sr()]);
function sky(g){
  const h=S.h%24,l=Math.max(0,Math.min(1,h<12?(h-5)/2.5:(20.5-h)/2.5)),du=Math.max(0,1-Math.abs(h-19)/2,1-Math.abs(h-6.3)/1.6),A=S.phase==='after'||seq,d=A?SKY.after:SKY.day,n=A?SKY.anight:SKY.night;
  let a=mix(n[0],d[0],l),b=mix(n[1],d[1],l);const top=-520;const gr=g.createLinearGradient(0,top,0,0);gr.addColorStop(0,a);gr.addColorStop(1,b);g.fillStyle=gr;g.fillRect(-100,top-900,WW+200,900-top);
  if(du>0||seq||W&&!W.zeroOnly){g.globalAlpha=seq||W?.55:du*.6;const e=g.createLinearGradient(0,-300,0,0);e.addColorStop(0,'rgba(190,60,30,0)');e.addColorStop(1,seq||W?'#a82a1a':'#d87a45');g.fillStyle=e;g.fillRect(-100,-300,WW+200,300);g.globalAlpha=1;if(seq||W){g.fillStyle='rgba(120,18,8,.42)';g.fillRect(-100,-1400,WW+200,1400)}}
  if(l<.6){g.fillStyle='#f3e9d3';g.globalAlpha=(1-l)*.7;for(const s of STARS)g.fillRect(s[0],s[1],s[2],s[2]);g.globalAlpha=1}
  const t=(h-6)/13;if(l>.05)Cc(g,-40+t*730,-120-Math.sin(clamp(t,0,1)*Math.PI)*190,22,A?'#e0b070':'#f7e6b0');else Cc(g,480,-300,18,A?'#d9825f':'#e9e3cf'),Cc(g,488,-305,16,a);
  g.fillStyle=mix(l>.5?'#8b9c97':'#232c31',A?'#4a3a33':'#6f8583',.4);for(const s of SKYL){g.fillRect(s[0],-60-s[1],s[2],s[1]+60);}
  if(l<.5||A){for(const s of SKYL)if(!A||s[3]>.8)for(let i=0;i<4;i++)if((i*7+s[0]*3|0)%3){g.fillStyle=A?'#e06a35':'#e9c477';g.fillRect(s[0]+6+(i%2)*12,-50-s[1]+(i>>1)*16+8,4,6)}}
  if(A)for(let i=0;i<4;i++){const x=60+i*170;g.globalAlpha=.25;for(let k=0;k<6;k++)Cc(g,x+Math.sin(clock*.3+k+i)*8+k*6,-150-k*30,12+k*6,'#241c1a');g.globalAlpha=1}
  g.fillStyle=mix('#1d2422',A?'#4d4632':'#5f7a5a',l);g.beginPath();g.moveTo(-100,0);for(let x=-100;x<=WW+100;x+=30)g.lineTo(x,-48-Math.sin(x*.013)*16-Math.sin(x*.031)*7);g.lineTo(WW+100,0);g.fill();
  g.globalAlpha=S.weather==='Nebel'?.55:.2;const f=g.createLinearGradient(0,-150,0,0);f.addColorStop(0,'rgba(190,205,195,0)');f.addColorStop(1,l>.4?'#c8d2c4':'#5f7272');g.fillStyle=f;g.fillRect(-100,-150,WW+200,150);g.globalAlpha=1;
  return l;
}
function ground(g,l){
  const A=S.phase==='after',sn=S.weather==='Schnee'||season()==='Winter'&&S.day>=22;
  // Nachbarhaus, Baum, Laterne
  Rr(g,-20,-80,66,80,A?'#4b443b':'#8c8069');Pg(g,[-30,-80,13,-122,56,-80],'#4f3a34');Rr(g,2,-60,16,18,A?'#1d1815':l<.4?'#e9c477':'#b9ccc8');if(A){Ln(g,[0,-62,20,-40],'#7b5b3c',3);Ln(g,[0,-42,20,-60],'#7b5b3c',3)}
  Ln(g,[600,0,600,-92,584,-92],'#2e3331',4);Rr(g,574,-93,14,5,'#2e3331');if(l<.4&&!A){g.globalCompositeOperation='lighter';g.drawImage(GW,530,-140,100,150);g.globalCompositeOperation='source-over'}
  Ln(g,[88,0,90,-40,84,-66],'#3e2b20',7);Ln(g,[89,-36,102,-56],'#3e2b20',4);if(season()!=='Winter'||!sn)for(const[x,y,r]of[[82,-78,20],[102,-68,16],[70,-64,14],[90,-92,15]])Cc(g,x,y,r,A?'#5b4a2e':'#b06a34');
  // Schutzbauten hinten
  if(S.surf.wind){const n=S.surf.wind.l;Ln(g,[150,0,150,-150],'#c9cbc2',4);for(let i=0;i<3;i++){const a=clock*(1+S.wind*5)+i*2.094;Ln(g,[150,-150,150+Math.cos(a)*(26+n*3),-150+Math.sin(a)*(26+n*3)],'#e9e7da',4)}Cc(g,150,-150,4,'#c8472e')}
  // Haus
  const wall=A?'#a08a6c':'#d9c29a',lit=!S.quiet&&(l<.5);
  Rr(g,216,-128,216,128,wall);Rr(g,216,-128,40,128,'rgba(80,50,30,.18)');for(let i=0;i<9;i++)Rr(g,216,-118+i*14,216,1,'rgba(70,40,20,.13)');
  Pg(g,[196,-124,250,-196,398,-196,452,-124],'#7a3527');Pg(g,[196,-124,250,-196,290,-196,250,-124],'#92432f');for(let i=1;i<5;i++)Ln(g,[196+i*13,-124-i*17,452-i*13,-124-i*17],'rgba(40,10,5,.3)',1);Rr(g,380,-226,20,44,'#6b4a3c');Rr(g,376,-230,28,6,'#4d342a');
  for(const x of[250,398]){Rr(g,x-19,-114,38,34,'#5a3e2b');Rr(g,x-16,-111,32,28,lit?'#f3c56f':'#526b70');Rr(g,x-1,-111,2,28,'#5a3e2b');Rr(g,x-16,-98,32,2,'#5a3e2b');if(A){Ln(g,[x-20,-90,x+20,-84],'#8b6844',5)}}
  // offener Kellerschacht mit Panzertür
  Rr(g,290,-66,68,66,'#2a1c14');Rr(g,284,-72,80,8,'#5a3e2b');const D=S.surf.door,dh=D?D.hp/surfMax('door'):0;
  if(D&&D.hp>0&&A){const c=['#8a6a48','#7b837f','#6d7a7a','#5f7076','#4e6470'][D.l-1];Rr(g,293,-63,62,63,c,2);Rr(g,297,-59,54,55,'rgba(255,255,255,.1)',2);Cc(g,324,-32,11,'#2e3533');Cc(g,324,-32,7,c);Ln(g,[316,-32,332,-32],'#2e3533',3);Ln(g,[324,-40,324,-24],'#2e3533',3);if(dh<.6)Ln(g,[300,-55,312,-40,306,-28,318,-14],'#1d1512',2);if(dh<.3)Ln(g,[350,-58,336,-44,346,-30,338,-8],'#1d1512',2);if(W&&W.lock>0){g.globalAlpha=.4;Rr(g,293,-63,62,63,'#8fd8e8',2);g.globalAlpha=1}}
  else{g.globalCompositeOperation='lighter';g.drawImage(GW,280,-80,90,100);g.globalCompositeOperation='source-over';Ln(g,[312,-2,312,-40],'#a37a4e',2.5);Ln(g,[336,-2,336,-40],'#a37a4e',2.5);for(let i=0;i<4;i++)Ln(g,[312,-8-i*9,336,-8-i*9],'#a37a4e',2)}
  if(S.surf.solar)for(let i=0;i<S.surf.solar.l;i++){const x=262+i*24;Pg(g,[x,-168,x+20,-168,x+15,-146,x-5,-146],'#24425a');Ln(g,[x+9,-168,x+4,-146],'#6c93a8',.8);Ln(g,[x-2,-157,x+18,-157],'#6c93a8',.8)}
  if(S.surf.turret){const a=W&&W.tx?(W.tx<HX?-1:1):Math.sin(clock*.5);Rr(g,308,-212,32,16,'#4d5753',2);Rr(g,314,-226,20,15,'#6d7a74',4);for(let i=0;i<Math.min(3,S.surf.turret.l);i++)Rr(g,a<0?290:334,-222+i*4,24,2.6,'#23211f')}
  // Barrikaden links und rechts
  for(const s of[-1,1]){const at=d=>HX+s*d;const st=(k,f)=>{const o=S.surf[k];if(o&&(o.hp===undefined||o.hp>0))f(o.l,o.hp===undefined?1:o.hp/surfMax(k));else if(o)Rr(g,at(DIST[k])-8,-4,16,4,'#5b4a3a')};
    st('fence',(n,h)=>{const x=at(268);for(let i=0;i<3;i++)Pg(g,[x-9+i*7,0,x-9+i*7,-26-n*2,x-6+i*7,-31-n*2,x-3+i*7,-26-n*2,x-3+i*7,0],h<.5&&i===1?'#6b4a30':'#a37a4e');Rr(g,x-11,-20,23,3,'#7a5636')});
    st('wire',n=>{g.strokeStyle='#a9ada4';g.lineWidth=1.2;for(let i=0;i<4+n;i++){g.beginPath();g.arc(at(216+i*5),-6,6,0,7);g.stroke()}});
    st('efence',(n,h)=>{const x=at(238);for(const a of[-7,7])Rr(g,x+a-1.5,-42,3,42,'#c9b04a');const on=X.pdef;for(let i=0;i<4;i++)Ln(g,[x-7,-10-i*9,x+7,-10-i*9],on&&Math.sin(clock*20+i*3)>.2?'#c8f0ff':'#7f8b88',1.4)});
    st('wall',(n,h)=>{const x=at(200),H=30+n*5;Rr(g,x-8,-H,16,H,n>3?'#6d7a7a':'#8d8273');for(let i=0;i<H/8;i++)Rr(g,x-8,-i*8,16,1,'rgba(0,0,0,.3)');Rr(g,x-10,-H-3,20,4,'#a39a8a');if(h<.6)Ln(g,[x-6,-H,x,-H*.6,x-4,-H*.3],'#2a201a',2)});
    st('spikes',n=>{Rr(g,at(160)-32,-2,64,4,'#1f1510');for(let i=0;i<8;i++)Pg(g,[at(160)-32+i*8,1,at(160)-28+i*8,-9-n,at(160)-24+i*8,1],'#c0b39a')});
    if(S.stock.mines)for(let i=0;i<Math.min(3,S.stock.mines);i++)Rr(g,at(292+i*9)-3,-2.5,6,3,'#c8382b',1);
    st('flame',n=>{const x=at(112);Rr(g,x-5,-24,10,24,'#7a2f22',2);Ln(g,[x,-20,x+s*14,-22],'#3a3432',4);if(W&&W.flame>0)for(let i=0;i<8;i++)Cc(g,x+s*(16+i*5),-22+rnd(-3,3)+i*.8,3+i*.9,['#ffe09a','#f39a3a','#d8481f'][i%3])});
    if(S.surf.lights){const x=at(104);Ln(g,[x,-124,x,-140],'#3a3432',3);Rr(g,x-6,-148,12,9,'#d9d2bc',2);if((W||A&&l<.4)&&X.pdef){g.globalAlpha=.13;Pg(g,[x,-144,x+s*70,0,x+s*210,0],'#fff1c4');g.globalAlpha=1}}
    if(S.bags>0)for(let i=0;i<Math.min(6,S.bags);i++)Rr(g,at(128)-14+(i%3)*9,-7-(i/3|0)*6,10,6,'#b59b6c',3)}
  if(W&&W.flame>0)W.flame-=.016;
  Rr(g,-100,-2,WW+200,8,A?'#4c4a2c':'#5f7d3c');for(let i=0;i<60;i++){const x=i*13.7-70;Pg(g,[x,-1,x+2,-6-(i*7%4),x+4,-1],A?'#5b5732':'#7d9b4a')}
  if(sn){Rr(g,-100,-4,WW+200,6,'#e6ebe4',3);Pg(g,[196,-124,250,-196,398,-196,452,-124,446,-124,396,-188,254,-188,204,-124],'#e6ebe4')}
  const dm=Math.min(14,S.dirt);if(dm>0){g.fillStyle='#6b4730';g.beginPath();g.moveTo(462,0);g.quadraticCurveTo(488,-dm*4,518,0);g.fill()}
  Rr(g,290,-3,68,9,'#2a1c14');
}
function weather(g){if(S.weather==='Regen'||S.weather==='Sturm'){g.strokeStyle='rgba(200,220,220,.4)';g.lineWidth=1;g.beginPath();for(const d of DROPS){const y=-(d[1]+460-(clock*520*(1+d[2]*.3))%460)%460;g.moveTo(d[0],y);g.lineTo(d[0]-(S.weather==='Sturm'?9:3),y+13)}g.stroke()}
  if(S.weather==='Schnee'){g.fillStyle='#f4f4ea';for(const d of DROPS){const y=-(d[1]+460-(clock*42*(1+d[2]))%460)%460;g.fillRect(d[0]+Math.sin(clock+d[1])*8,y,2.4,2.4)}}}

/* Untergrund */
function under(g,y0,y1){
  const r0=clamp(Math.floor(y0/CH),0,ROWS-1),r1=clamp(Math.floor(y1/CH),0,ROWS-1);
  Rr(g,-100,0,WW+200,Math.max(0,y1)+200,'#2a1a11');
  for(let r=r0;r<=r1;r++){const k=layerOf(r);for(let c=-2;c<COLS+2;c++)if(c<0||c>=COLS){g.drawImage(SOIL[k][(c+r*3+8)%4],c*CW,r*CH,CW+.5,CH+.5)}
    for(let c=0;c<COLS;c++){const q=S.cells[idx(c,r)],x=c*CW,y=r*CH;
      if(!q.d){g.drawImage(SOIL[k][(c*5+r*3)%4],x,y,CW+.5,CH+.5);const nd=nearDug(c,r);
        const near=nd||[[2,0],[-2,0],[0,2],[0,-2],[1,1],[1,-1],[-1,1],[-1,-1]].some(([a,b])=>{const n=cell(c+a,r+b);return n&&n.d});
        if(q.f&&(nd||has('g3')&&near)){const f=FINDS[q.f];const cc=f.bad&&!has('g3')?'#c9b98f':f.c;g.globalAlpha=.75+Math.sin(clock*3+c)*.25;for(let i=0;i<5;i++){const a=i*1.26+c+r;Pg(g,[x+36+Math.cos(a)*15-4,y+34+Math.sin(a)*11,x+36+Math.cos(a)*15,y+28+Math.sin(a)*11,x+36+Math.cos(a)*15+5,y+34+Math.sin(a)*11,x+36+Math.cos(a)*15,y+38+Math.sin(a)*11],cc)}g.globalAlpha=1}
        const m=LAYERS[k].hp,dd=1-q.hp/m;if(dd>0){const n=Math.ceil(dd*5);for(let i=0;i<n;i++){const a=i*2.1+c*1.7;Ln(g,[x+36,y+32,x+36+Math.cos(a)*14,y+32+Math.sin(a)*12,x+36+Math.cos(a+.3)*28,y+32+Math.sin(a+.3)*24],'rgba(15,8,4,.75)',2)}}
        const dk=nd?0:near?.34:.6;if(dk){g.fillStyle=`rgba(14,8,6,${dk})`;g.fillRect(x,y,CW+.5,CH+.5)}
        if(q.m){g.strokeStyle='#f0b95a';g.lineWidth=2;g.setLineDash([7,5]);g.strokeRect(x+5,y+5,CW-10,CH-10);g.setLineDash([])}
        continue}
      if(q.o){const o=q.o,L=c>0&&S.cells[idx(c-1,r)].o,R=c<COLS-1&&S.cells[idx(c+1,r)].o;g.drawImage(roomImg(o.t,o.l,!!(L&&L.t===o.t),!!(R&&R.t===o.t)),x,y,CW,CH);live(g,q,x,y);continue}
      // leerer Gang
      const L=LAYERS[k].c;Rr(g,x,y,CW+.5,CH+.5,'#21150e');g.globalAlpha=.4;g.drawImage(SOIL[k][(c+r)%4],x,y,CW,CH);g.globalAlpha=1;Rr(g,x,y+F,CW+.5,7,L[2]);Rr(g,x,y+F,CW+.5,1.5,L[1]);
      if(q.metro){Rr(g,x,y+F-3,CW,2.5,'#a5a59a');for(let i=0;i<5;i++)Rr(g,x+4+i*15,y+F-1,8,3,'#5b4030');Rr(g,x,y+14,CW,3,'#c9b36a')}
      if(q.sewer){Rr(g,x,y+F-7,CW,8,'#4f6b45');Ln(g,[x,y+12,x+CW,y+12],'#6d7a66',5)}
      if(q.ww2){Rr(g,x,y,CW,F,'#6d6f5c');Rr(g,x,y+20,CW,2,'#53553f');bed(g,x+20,y+F-8,'#7a7a55')}
      if(q.cave){for(let i=0;i<4;i++){Pg(g,[x+6+i*17,y,x+12+i*17,y+12+(i*5%9),x+18+i*17,y],L[1]);Rr(g,x+12+i*16,y+F-7,2,7,'#d9f0e0');Cc(g,x+13+i*16,y+F-8,4,'#7ef0b8')}g.globalCompositeOperation='lighter';g.drawImage(GG,x-10,y,CW+20,CH+10);g.globalCompositeOperation='source-over'}
      if(q.g){Rr(g,x,y+F-11+Math.sin(clock*2)*1,CW,12,'rgba(74,155,180,.85)');Rr(g,x,y+F-11+Math.sin(clock*2)*1,CW,1.5,'#a6dbe6')}
      if(q.s&&!q.ww2&&!(c===4&&r===0)){Rr(g,x+4,y+4,5,F-4,'#8a6240');Rr(g,x+CW-9,y+4,5,F-4,'#6d4c30');Rr(g,x+1,y+2,CW-2,5,'#9c7048')}
      const up=cell(c,r-1),dn=cell(c,r+1);if(up&&up.d||dn&&dn.d||r===0&&c===4)ladder(g,x,y+(up&&up.d||r===0?0:F-4),up&&up.d||r===0?CH:8);
    }
    // Leitern zwischen Räumen
    for(let c=0;c<COLS;c++){const q=S.cells[idx(c,r)],dn=cell(c,r+1);if(q.o&&dn&&dn.d)ladder(g,c*CW,r*CH+F-2,9);if(q.o){const up=cell(c,r-1);if(up&&up.d){g.globalAlpha=.6;ladder(g,c*CW,r*CH,F);g.globalAlpha=1}}}
  }
}
function ladder(g,x,y,h){if(S.lift){Rr(g,x+25,y,3,h,'#7d8784');Rr(g,x+44,y,3,h,'#7d8784');Rr(g,x+35,y,1.5,h,'#3a3f3c');return}Rr(g,x+27,y,2.4,h,'#a37a4e');Rr(g,x+43,y,2.4,h,'#8a6440');for(let i=4;i<h;i+=9)Rr(g,x+27,y+i,18,2,'#b98d5d')}
function live(g,q,x,y){
  const o=q.o,t=o.t,ok=on(q),noP=ROOMS[t].use>0&&!o.p;
  if(ok){ // Bewegtes
    if(t==='air'){for(let i=0;i<4;i++){const a=clock*7+i*1.57;Ln(g,[x+26,y+F-18,x+26+Math.cos(a)*11,y+F-18+Math.sin(a)*11],'#a9b5ae',4)}}
    if(t==='turbine')for(let i=0;i<6;i++){const a=clock*4+i*1.05;Ln(g,[x+30,y+F-19,x+30+Math.cos(a)*11,y+F-19+Math.sin(a)*11],'#9fc6cc',2.5)}
    if(t==='diesel'&&S.res.fuel>0){if(chance(.06)&&!paused)fx.push({x:x+40,y:y+12,vx:rnd(-4,4),vy:-22,l:1,c:'#4a423c',s:5,g:-8});}
    if(t==='reactor'){g.globalCompositeOperation='lighter';g.drawImage(GB,x+4,y-6,64,70);g.globalCompositeOperation='source-over'}
    if(t==='cinema'){g.globalAlpha=.25+Math.sin(clock*9)*.1;Rr(g,x+14,y+12,44,21,'#9fc3d0');g.globalAlpha=1}
    if((t==='work')&&staffOf('work')&&chance(.1)&&!paused)fx.push({x:x+57,y:y+F-10,vx:rnd(-50,20),vy:rnd(-60,0),l:.3,c:'#ffd27a',s:2,g:200});
  }
  if(o.hp<=0){g.fillStyle='rgba(15,8,6,.72)';g.fillRect(x,y,CW,CH);Ln(g,[x+14,y+14,x+54,y+48],'#7a5236',6);Ln(g,[x+56,y+12,x+18,y+50],'#6b4730',6);return}
  if(noP||S.quiet||o.off){g.fillStyle='rgba(12,8,10,.62)';g.fillRect(x,y,CW,CH);if(noP&&!S.quiet&&!o.off){const p=.5+Math.sin(clock*4)*.5;g.globalAlpha=.5+p*.5;Rr(g,x+CW/2-4,y+6,8,3,'#ff4a2e',1);g.globalCompositeOperation='lighter';g.drawImage(GR,x+4,y-14,64,64);g.globalCompositeOperation='source-over';g.globalAlpha=1}}
  else{g.globalCompositeOperation='lighter';g.globalAlpha=t==='hydro'?.6:.75+(X.gen<X.want&&S.bat<X.batCap*.15?Math.sin(clock*23+x)*.25:0);g.drawImage(GW,x-14,y-26,CW+28,CH+34);g.globalAlpha=1;g.globalCompositeOperation='source-over'}
  if(S.deco.lights&&ok)for(let i=0;i<5;i++)Cc(g,x+8+i*14,y+9+(i%2)*2,1.6,['#f0b95a','#d8583a','#7fc9b4'][(i+(clock*2|0))%3]);
  if(o.hp<100){Rr(g,x+16,y+F-3,40,3,'#1a1210');Rr(g,x+16,y+F-3,40*o.hp/100,3,'#e8a04a')}
}

/* Bild */
function draw(dt){
  const g=G;clampCam();g.setTransform(DPR,0,0,DPR,0,0);
  let ox=0,oy=0;if(shake>0){if(!calmMotion){ox=rnd(-shake,shake)*.6;oy=rnd(-shake,shake)*.6}shake=Math.max(0,shake-dt*30)}
  const z=cam.z;g.translate(VW/2+ox-cam.x*z,VH/2+oy-cam.y*z);g.scale(z,z);
  const y0=wy(0),y1=wy(VH);if(y0<60){const l=sky(g);under(g,0,y1);ground(g,l)}else under(g,y0,y1);
  const inn=p=>p.y>y0-20&&p.y<y1+80;
  for(const p of S.ppl)if(!p.away&&inn(p)&&!p.up)drawPerson(g,p);
  if(S.pets.hund){const x=cx(4)+Math.sin(clock*.4)*20;const y=fy(S.cells[idx(4,1)].d?1:0);g.save();g.translate(x,y);g.scale(Math.cos(clock*.4)>0?1:-1,1);Rr(g,-9,-11,16,7,'#8a5a35',3);Cc(g,9,-13,4.4,'#8a5a35');Pg(g,[6,-17,8,-21,10,-16],'#5e3b22');for(const a of[-7,4])Rr(g,a+Math.sin(clock*8+a)*1.2,-5,2.4,5,'#6d4526');Ln(g,[-9,-10,-13,-14-Math.sin(clock*14)*2],'#8a5a35',2);g.restore()}
  if(y0<60)for(const p of S.ppl)if(!p.away&&p.up)drawPerson(g,p);
  if(W){for(const q of W.z)if(inn(q))drawZ(g,q);for(const s of W.sh)Ln(g,[s.x,s.y,s.X,s.Y],s.c||'#ffe6a8',2);for(const b of W.bl){g.globalAlpha=b.l/.35;Cc(g,b.x,b.y,b.r*(1.2-b.l),'#f3a04a');Cc(g,b.x,b.y,b.r*(.8-b.l),'#fff0c0');g.globalAlpha=1}}
  if(y0<20)weather(g);
  // Anschluss-Kabel und Platzierungshilfe
  if(placing||bombMode||assigning){const a=.35+Math.sin(clock*5)*.2;for(const q of S.cells){const ok=placing?canPlace(q,placing):bombMode?!q.d&&nearDug(q.c,q.r):q.o;if(ok&&q.r*CH<y1&&q.r*CH+CH>y0){g.globalAlpha=a;Rr(g,q.c*CW+3,q.r*CH+3,CW-6,CH-6,'#9fdcc0',4);g.globalAlpha=1;g.strokeStyle='#e4fff0';g.lineWidth=2;g.strokeRect(q.c*CW+3,q.r*CH+3,CW-6,CH-6)}}}
  for(let i=fx.length-1;i>=0;i--){const f=fx[i];f.l-=dt;if(f.l<=0){fx.splice(i,1);continue}f.x+=f.vx*dt;f.y+=f.vy*dt;f.vy+=f.g*dt;g.globalAlpha=Math.min(1,f.l*2.5);g.fillStyle=f.c;g.fillRect(f.x-f.s/2,f.y-f.s/2,f.s,f.s)}g.globalAlpha=1;
  g.textAlign='center';for(let i=floats.length-1;i>=0;i--){const f=floats[i];f.l-=dt;if(f.l<=0){floats.splice(i,1);continue}f.y-=dt*26;g.globalAlpha=Math.min(1,f.l);g.font=`800 ${15/z}px ${FONT}`;g.lineWidth=4/z;g.strokeStyle='#1a100b';g.strokeText(f.t,f.x,f.y);g.fillStyle=f.c;g.fillText(f.t,f.x,f.y)}g.globalAlpha=1;
  if(!demo&&!W&&S.tut<3)hint(g);
  g.setTransform(DPR,0,0,DPR,0,0);
  if(y1>200&&!demo){g.font=`700 13px ${FONT}`;g.textAlign='left';let last=-1;for(let r=Math.max(0,Math.floor(y0/CH));r<ROWS;r++){const y=sy(r*CH);if(y>VH-90)break;const k=layerOf(r);if(k!==last&&y>150){last=k;g.fillStyle='rgba(20,12,8,.65)';const t=`${LAYERS[k].n}, Ebene ${r+1}`;g.beginPath();g.roundRect(6,y+4,g.measureText(t).width+14,20,5);g.fill();g.fillStyle='#eadfc6';g.fillText(t,13,y+18.5)}}}
}
const FONT='"Avenir Next Condensed","Roboto Condensed","Arial Narrow",sans-serif-condensed,system-ui,sans-serif';
function hint(g){const t=S.tut===0?[4,1]:S.tut===1?[4,2]:null;if(!t)return;const q=cell(...t);if(q.d)return;const x=t[0]*CW,y=t[1]*CH,p=Math.sin(clock*5)*3;g.strokeStyle='#ffd27a';g.lineWidth=3;g.strokeRect(x+4-p/2,y+4-p/2,CW-8+p,CH-8+p);Pg(g,[x+36,y+42+p,x+28,y+30+p,x+44,y+30+p],'#ffd27a');Rr(g,x+33,y+16+p,6,16,'#ffd27a')}

/* Kulisse fürs Titelbild */
function demoState(){
  seed=11;META.boons=META.boons||{};newGame(0,'bau','normal');store.del('bz_slot0');demo=true;S.phase='after';S.day=44;S.outbreak=30;S.h=21;S.weather='Nebel';S.tech={e3:1,v2:1};
  const put=(c,r,t,l)=>{const q=cell(c,r);q.d=1;q.f=null;q.s=1;if(t)q.o={t,l,hp:100,p:1}};
  for(let r=0;r<9;r++)put(4,r);[[3,1,'sleep',3],[2,1,'sleep',3],[5,1,'kitchen',3],[6,1,'common',3],[3,2,'hydro',4],[2,2,'hydro',4],[1,2,'coop',2],[5,2,'armory',3],[6,2,'watch',3],[7,2,'lock',4],[3,3,'diesel',2],[2,3,'battery',4],[5,3,'lab',4],[6,3,'radio',3],[3,4,'bar',3],[5,4,'medbay',4],[6,4,'store',4],[2,4,'cinema',4],[3,5,'reactor',5],[5,5,'work',3],[5,6,'filter',4],[3,6,'shroom',2],[2,6,'chapel',3],[6,5,'garage',4]].forEach(a=>put(...a));
  S.surf={door:{l:4,hp:9999},wall:{l:3,hp:9999},wire:{l:3},fence:{l:2,hp:999},turret:{l:2},lights:{l:2},solar:{l:4}};S.res.fuel=60;S.bat=400;S.ppl=[];for(let i=0;i<8;i++)S.ppl.push(person({sec:null}));refresh();S.bat=X.batCap;X.pdef=true;
  const rs=X.rooms;S.ppl.forEach((p,i)=>{p.room=idx(rs[i*3%rs.length].c,rs[i*3%rs.length].r);p.at=p.room;p.x=cx(S.cells[p.at].c);p.y=fy(S.cells[p.at].r);p.look=[i%5,i%6,i%7,i%3]});
  W=null;cam.z=fitZ()*1.25;cam.x=WW/2;cam.y=170;
}
