// Zeichnet Zombies (Gelenkteile), Waffen und Kulissen des Nahkampfs. Aufruf: node tools/bake2.js, danach python3 tools/shade.py
const{chromium}=require('playwright'),fs=require('fs'),path=require('path');const out=path.join(__dirname,'../art/');
(async()=>{const b=await chromium.launch(),p=await b.newPage();const r=await p.evaluate(()=>{
const O={},K=5,U=36;let sd=5;const R=()=>(sd=(sd*16807)%2147483647)/2147483647;
const mk=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return[c,c.getContext('2d')]};
const sh=(c,f)=>{const n=parseInt(c.slice(1),16),m=x=>Math.max(0,Math.min(255,Math.round(f>0?x+(255-x)*f:x*(1+f))));return'#'+[n>>16,n>>8&255,n&255].map(x=>m(x).toString(16).padStart(2,'0')).join('')};
const OUT='#160d0b';
// Körper mit Volumen: Kontur, Grundfarbe, weicher Schatten rechts unten, Licht links oben, Schmutz
function vol(g,P,c,o={}){g.save();g.lineJoin='round';g.lineCap='round';if(!o.nol){g.strokeStyle=OUT;g.lineWidth=o.lw||1.5;g.stroke(P)}g.fillStyle=c;g.fill(P);g.clip(P);
 g.filter='blur('+(o.b||1.6)*K+'px)';g.lineWidth=o.sw||6;g.strokeStyle=sh(c,-.62);g.save();g.translate(1.6,1.9);g.stroke(P);g.restore();g.globalAlpha=.55;g.lineWidth=2.6;g.strokeStyle=sh(c,.42);g.save();g.translate(-.6,-.9);g.stroke(P);g.restore();g.globalAlpha=1;g.filter='none';
 const n=o.n==null?26:o.n;for(let i=0;i<n;i++){g.globalAlpha=.10+R()*.16;g.fillStyle=R()<.6?sh(c,-.6):sh(c,.35);g.beginPath();g.ellipse(R()*U,R()*U,.3+R()*1.1,.2+R()*.7,R()*3,0,7);g.fill()}g.globalAlpha=1;if(o.in)o.in(g);g.restore()}
const P=s=>new Path2D(s),line=(g,s,c,w=.6,a=1)=>{g.save();g.globalAlpha=a;g.strokeStyle=c;g.lineWidth=w;g.lineCap=g.lineJoin='round';g.stroke(P(s));g.restore()},el=(x,y,a,b,r=0)=>{const q=new Path2D;q.ellipse(x,y,a,b,r,0,7);return q},fil=(g,q,c,a=1)=>{g.save();g.globalAlpha=a;g.fillStyle=c;g.fill(q);g.restore()};
const wound=(g,x,y,s,bone)=>{fil(g,el(x,y,2.5*s,1.9*s,.4),'#3a0c0a');fil(g,el(x-.1,y+.1,1.9*s,1.3*s,.4),'#7c1c14');fil(g,el(x-.4,y-.3,.8*s,.45*s,.4),'#b53a28');if(bone)for(let i=0;i<3;i++)line(g,`M${x-1.4*s} ${y-.9*s+i*.95*s}q${1.4*s} -.7 ${2.8*s} .1`,'#dccfa8',.55*s)};
const blood=(g,x,y,n)=>{for(let i=0;i<n;i++){const a=x+(R()-.5)*7,h=1+R()*4;line(g,`M${a} ${y}v${h}`,'#5e120d',.4+R()*.7,.85);fil(g,el(a,y+h,.5,.7),'#5e120d',.85)}};
const T=[
{skin:'#86986a',top:'#6d655a',leg:'#3b3f52',shoe:'#231d1a',hair:'#2c241c',eye:'#ffd56a',st:'shirt'},
{skin:'#a89468',top:'#9b3a2c',leg:'#2d3b52',shoe:'#c9c2b2',hair:'#2a1c14',eye:'#ffc04a',st:'hood'},
{skin:'#74866c',top:'#33424c',leg:'#26323a',shoe:'#15181a',hair:'#222',eye:'#ffcf5a',st:'riot'},
{skin:'#8fae3c',top:'#59643a',leg:'#443c2e',shoe:'#26201a',hair:'#3a3a1c',eye:'#eaff5a',st:'spit'},
{skin:'#8d6f52',top:'#59432e',leg:'#3b2d22',shoe:'#1d1713',hair:'#2a1d13',eye:'#ffb13a',st:'mine'},
{skin:'#bfb0b4',top:'#8b7484',leg:'#a99aa0',shoe:'#a99aa0',hair:'#d9d2c2',eye:'#ff4a3a',st:'gown',long:1},
{skin:'#8a5f60',top:'#3b2527',leg:'#2a2125',shoe:'#7a5254',hair:'#2a1719',eye:'#ff3a1e',st:'boss',big:1},
{skin:'#cfcade',top:'#dfe0ea',leg:'#c0bcd2',shoe:'#b0aac6',hair:'#6a6488',eye:'#7ae8ff',st:'zero'},
{skin:'#9a9a5c',top:'#7d7358',leg:'#4a4638',shoe:'#2a2520',hair:'#4a3d28',eye:'#ffb84a',st:'bloat',fat:1},
{skin:'#98a884',top:'#86a7ad',leg:'#6f8f98',shoe:'#d5d5cc',hair:'#6a3a22',eye:'#ffd56a',st:'nurse',tail:1},
{skin:'#8a8f62',top:'#d2702a',leg:'#4a4c50',shoe:'#5a4128',hair:'#e0b43a',eye:'#ffd56a',st:'vest'},
{skin:'#7f9276',top:'#2f4468',leg:'#1f2a40',shoe:'#17171a',hair:'#1c2740',eye:'#ffd56a',st:'cop'}];
const head=(g,t)=>{const s=t.skin,big=t.big;
 if(t.long){vol(g,P('M9 14C6 20 6 29 7 34L11 33L12 35L15 32L16 22Z'),sh(t.hair,-.25))}
 if(t.tail)vol(g,P('M9 14C3 14 3 22 5 27C8 26 8 21 10 19Z'),t.hair);
 if(t.st=='hood')vol(g,P('M7 31C5 22 5 11 15 8.5C20 8 23 10 24 13L20 16L17 30Z'),sh(t.top,-.25));
 vol(g,P('M13 23L12.5 31H19L18.5 25Z'),sh(s,-.3),{lw:1.2});
 vol(g,P('M9.6 17C9 10.5 13.5 7.8 18 8.2C23 8.6 25.3 12 25.2 15.6C25.3 17 26.6 19 26.4 20C25.8 20.8 25 20.7 24.9 21.6C24.8 23.2 23.6 23.8 21.5 23.7L16 24.5C12 24.5 10 22 9.6 17Z'),s,{in:g=>{
  g.filter='blur('+K*.6+'px)';fil(g,el(21.6,16.4,3,2.3),'#22130f',.9);fil(g,P('M14 20Q18 19 20 23L14 25Z'),'#2a1713',.5);g.filter='none';
  line(g,'M12 12q2 1 1.5 3.5M13.5 10.5q2.5 .6 2 3','#3d1512',.45,.55);line(g,'M17 19.5q2 .6 3 2.6M20 11.3q2.4-.4 4 .6',sh(s,-.6),.5,.8);line(g,'M16.5 21q1.5 .2 2.5 1.4',sh(s,.3),.4,.7);wound(g,13,20.5,big?1.1:.8)}});
 // Augen, Nase, Oberzähne
 fil(g,el(21.8,16.3,1.75,1.6),'#120a08');fil(g,el(22.1,16.4,1.2,1.1),t.eye);fil(g,el(22.4,16.5,.45,.55),'#1a0d08');fil(g,el(21.7,16,.35,.3),'#fff');line(g,'M19.4 14.2L24.6 15.2',sh(s,-.55),1.1);
 fil(g,P('M24.6 18.3l1.6 1.5l-1.5 .5z'),'#2a0f0c');fil(g,P('M18 21.8L25 21.2L24.6 23.6L18.4 23.9Z'),'#26090a');for(let i=0;i<5;i++)fil(g,P(`M${18.6+i*1.2} 21.8h.95l-.1 ${1.1+R()*.8}l-.6 .2z`),i==2?'#8a7a4a':'#dccf9f');
 fil(g,el(12.4,17.6,1.3,1.8,.2),sh(s,-.35));line(g,'M12 17q.9 .5 .4 1.7',sh(s,-.7),.4);
 const H=t.hair;
 if(t.st=='shirt')vol(g,P('M8.8 17C7.5 9 13 5.6 19 6.6C22 7 24 8.6 24.6 11L21 10.4L20.5 12L17.6 10.6L16.5 12.8L14 11.8L13.4 15.5L11 15Z'),H,{n:8});
 if(t.st=='hood')vol(g,P('M9 27C6 18 7 8.5 16 6.8C21 6.2 24.3 8.4 25 11.6C20 10 16 12 15.4 17C15 21 16 25 14.5 28Z'),t.top,{in:g=>line(g,'M16.5 12Q14 17 15 25',sh(t.top,-.5),.6)});
 if(t.st=='riot'){vol(g,P('M8 20C6.5 9.5 12 5 18 5.2C24 5.4 27 9 27 13.5L20 14.2L17 21L12 24.5Z'),'#27323a',{in:g=>{line(g,'M10 10Q14 6.5 19 7','#8fa7b4',1,.6);line(g,'M9 19L17 18','#10161a',.8)}});g.save();g.globalAlpha=.55;vol(g,P('M19 13L27.6 13.4C28.3 17 28 20.5 27 23L20 22.5Z'),'#8fb4c4',{n:0});g.restore();line(g,'M21 14.5l3 3l-1 2.5l3 2M24 17.5l3-1.5','#f2fbff',.45,.9)}
 if(t.st=='spit'){for(const[x,y,q]of[[12,10,3.4],[17,7.8,2.7],[8.8,15,2.3],[14,24.5,2.5]])vol(g,el(x,y,q,q*.92),'#b8d83e',{n:2,b:1,in:g=>fil(g,el(x-q*.35,y-q*.4,q*.25,q*.2),'#fbffd0',.9)});line(g,'M21 23.5q.4 3-.2 5M23 23.5v3','#c9f04a',.9)}
 if(t.st=='mine'){vol(g,P('M7.8 15C7 8 12 5 17.5 5.2C23 5.4 25.6 9 25.8 12.8L28 13.6L27.6 15L8 15.6Z'),'#c69a2e',{in:g=>line(g,'M16 5V14M11 7Q9.5 10 9.6 14',sh('#c69a2e',-.4),.6)});vol(g,el(25.4,10.8,2.1,2.3),'#4b4a46',{n:0});fil(g,el(26,10.8,1.3,1.6),'#fff3b8')}
 if(t.long){vol(g,P('M8.5 24C6 13 9 5.5 17 6C22 6.2 25 9 25.4 12C21 10 17 11 16 15C15 20 13 23 12.4 30Z'),t.hair,{in:g=>{for(let i=0;i<7;i++)line(g,`M${11+i*1.8} 7Q${9+i} 15 ${8.6+i*.7} 28`,sh(t.hair,-.45),.35,.7)}});fil(g,el(21.4,20.5,2.8,4),'#140506');for(let i=0;i<4;i++)fil(g,P(`M${19.5+i*1.1} 17.2h.8l-.4 1.4z`),'#dccf9f')}
 if(big){line(g,'M12 9.5Q17 7 23 9.4','#1d0d0d',.8);for(let i=0;i<5;i++)line(g,`M${13+i*2.1} ${7.6+Math.abs(i-2)*.4}v2.6`,'#1d0d0d',.6);vol(g,el(10.5,21.5,3.6,3.2),sh(s,.1),{n:4});vol(g,P('M10 12C4 8 5 4 7 3C7 7 10 8 13 8.6Z'),'#cdbf98',{n:3})}
 if(t.st=='zero'){for(const q of['M12 9l3 4l-1 4','M18 8.4l1 3.6l3 1','M11 19l3-1l2 3'])line(g,q,'#5a49a0',.7);line(g,'M9.6 17Q3 22 5 31','#7f8aa0',1.1);line(g,'M9.6 15Q1.5 19 2 29','#7f8aa0',.8)}
 if(t.st=='bloat'){vol(g,P('M12 24C9 28 17 32 24 27C25 25 23 23.5 21 23.6Z'),sh(s,.05),{n:5});line(g,'M10 12Q14 8.6 19 8.2',H,1.6)}
 if(t.tail)vol(g,P('M8.8 18C7 10 12 6 18 6.6C23 7 25 10 25.2 12.8C21 12.6 17 10.5 14.6 14.5L11.5 17Z'),H,{in:g=>{for(let i=0;i<5;i++)line(g,`M${11+i*2.4} 8Q${9.5+i} 12 ${10+i*.8} 16`,sh(H,.35),.3,.7)}}),vol(g,P('M12 7.5L20 5L22 8L13.5 10.5Z'),'#e9e6da',{n:2}),fil(g,P('M16.3 6.4h1.4v1h1v1.2h-1v1h-1.4v-1h-1v-1.2h1z'),'#b02a20');
 if(t.st=='vest')vol(g,P('M7.6 15C7 8 12 5 17.5 5.2C23 5.4 25.6 9 25.8 12.8L28.4 13.8L28 15L8 15.6Z'),H,{in:g=>line(g,'M17 5V14M12 6.5Q10.5 10 10.5 14',sh(H,-.4),.6)});
 if(t.st=='cop'){vol(g,P('M8 14.5C6 8 12 5 18 5.5C24 6 26.5 8.6 25.6 11.6L9 15Z'),H);vol(g,P('M17 12.6L28 11.6C28.6 13 27.5 13.8 25.5 14L17 14.6Z'),'#10131a',{n:0});fil(g,P('M21.4 7.4l1.8 .6l-.4 2.2l-1.4 .6l-1.2-1.2z'),'#e0bf5a')}
};
const jaw=(g,t)=>{const s=t.skin;vol(g,P('M14.5 22.5C15 26 18 28.6 22 28C24.4 27.6 25 25.6 24.6 24.4L18.6 25L17.6 22Z'),sh(s,-.12),{lw:1.3,n:6,in:g=>blood(g,21,25,3)});for(let i=0;i<4;i++)fil(g,P(`M${19.2+i*1.25} 25h.9l-.2-1.3l-.5-.2z`),'#cfc08c');if(t.st=='spit'||t.st=='bloat')line(g,'M22 27v4','#c9f04a',1)};
const torso=(g,t)=>{const c=t.top,B=t.fat?'M9 14C5 20 5 29 10 32.6H25C32 30 32 20 26 14C23 10.4 12 10.4 9 14Z':t.big?'M7 15C5 9 12 6 18 7C25 7 30 10 28.6 17L25 32.5H11Z':'M11 14.5C11 11.4 14 10.6 18 10.6C22 10.6 24.8 11.6 25 15L24.4 31.5L22.6 30.4L21.4 33L19 31L17 33.4L15 31L13 32.6L11.4 31Z';
 vol(g,P(B),c,{n:46,sw:7,in:g=>{const d=sh(c,-.55),l=sh(c,.3);line(g,'M13 20Q16 22 15 28M22 17Q20 20 22 26M17 24q2 2 1 6',d,.55,.7);line(g,'M14 20.5Q16.6 22.5 15.8 27',l,.35,.6);
  if(t.st=='shirt'){fil(g,P('M19 11l3 0l1 3l-2.6 1z'),'#d8cfb8');fil(g,P('M20.6 13.6l1.5 .3l1 8l-1.6 2l-1.5-2.4z'),'#8b2a22');wound(g,16.5,21.5,1.5,1)}
  if(t.st=='hood'){fil(g,P('M12 24h12v5h-12z'),sh(c,-.28));line(g,'M21 12v7M23 12v6','#e4ddcc',.45);wound(g,15,18,1.1)}
  if(t.st=='gown'){for(let i=0;i<6;i++)line(g,`M${12+i*2.2} 16q${R()*2-1} 8 0 17`,d,.5,.7);wound(g,19,18,1.5,1);blood(g,19,12,6)}
  if(t.st=='zero'){for(let i=0;i<20;i++)fil(g,el(11+R()*14,12+R()*19,.35,.35),'#7f93c4',.8);fil(g,P('M19 14h4.5v3h-4.5z'),'#fff');line(g,'M19.6 15.4h3.2','#c02a20',.7);for(const q of['M12 20l4 2l1 5l4 2','M22 20l-2 4'])line(g,q,'#6a58b4',.6,.8);wound(g,15.5,24,1.1)}
  if(t.st=='spit'){wound(g,14,17,1.1,1)}
  if(t.st=='mine'){line(g,'M14 11L15 31M22 11L22 31','#2a1d13',1.5);wound(g,18.4,20,1.3,1)}
  if(t.st=='nurse'){fil(g,P('M20 14h3.6v2.4h-3.6z'),'#f3f0e6');line(g,'M18 11L20 14L23 11','#e6efee',.8);blood(g,18,16,9);wound(g,15,24,1.2)}
  if(t.st=='vest'){g.fillStyle='#e9e2a0';g.fillRect(10,19,16,1.9);g.fillRect(10,25,16,1.9);g.fillRect(14.4,10,1.9,10);line(g,'M22 11V32',d,.6);wound(g,19,22.5,1.2)}
  if(t.st=='cop'){fil(g,P('M20.6 14.6l1.6 .7l1.6-.7l0 2.2l-1.6 1.6l-1.6-1.6z'),'#e0bf5a');g.fillStyle='#14161c';g.fillRect(10,27.4,16,2.4);g.fillStyle='#caa94a';g.fillRect(20,27.6,2,2);line(g,'M19 11v7','#141c2c',1.3);wound(g,15,21,1.4,1)}
  if(t.st=='boss'){wound(g,20,20,2.4,1);for(const q of['M10 13q5 3 4 9','M26 11q-4 4-3 8','M12 28q5-2 9 1'])line(g,q,'#b5525a',.6,.7)}
  if(t.st=='bloat'){for(const q of['M10 18q6 2 7 10','M27 18q-5 3-5 11','M17 14q2 4 0 8'])line(g,q,'#8fae3c',.7,.8);wound(g,20,24,1.7)}
  blood(g,18,13,t.st=='riot'?1:4)}});
 if(t.st=='spit')vol(g,el(20.5,24,7.4,7),'#a4cc38',{n:5,in:g=>{fil(g,el(18,20.6,1.9,1.3,-.4),'#f8ffc0',.9);line(g,'M16 27q4 3 9-1M22 18q3 3 3 7','#5a7a1c',.5,.8);fil(g,el(22,26,1.4,1.1),'#6d8f22')}});
 if(t.st=='riot'){vol(g,P('M10.6 13.6C12 10.6 24 10.4 25.6 13.8L25 27H11.4Z'),'#48575f',{in:g=>{fil(g,P('M16 14.6h7.6v2.8h-7.6z'),'#d9d3bc');g.fillStyle='#2b363c';for(let i=0;i<3;i++)g.fillRect(12.2+i*4.2,20.6,3.4,4.8);line(g,'M13 19h11','#1c2429',.6);line(g,'M20 13l3 5l-2 3','#cfe0e6',.4,.8)}})}
 if(t.big)vol(g,P('M5.5 15C3 8 9 3.5 15 5C19 6 19 10 16 13C12 17 7 18 5.5 15Z'),sh(t.skin,-.06),{n:10,in:g=>{line(g,'M7 10q5-3 9-1M8 14q4-1 7-4','#5a2a2e',.5,.8);fil(g,el(10,8.4,1.6,.9),'#e6b0a8',.5)}});
};
const uarm=(g,t)=>{const c=t.big||t.fat?t.skin:t.st=='riot'?'#26323a':t.top,w=t.big?3.6:t.fat?3:2.25;vol(g,P(`M${18-w} 6A${w} ${w} 0 0 1 ${18+w} 6L${18+w*.86} 16.4A${w*.86} ${w*.8} 0 0 1 ${18-w*.86} 16.4Z`),c,{lw:1.3,sw:3,b:.9,n:12,in:g=>line(g,'M17 9q1.4 1 .8 4',sh(c,-.5),.45,.7)});if(t.st=='riot')vol(g,P('M14.4 7C14 2.5 22 2.5 21.7 7L20.8 10H15.2Z'),'#5b6d77',{b:.8,n:3})};
const farm=(g,t)=>{const s=t.skin,w=t.big?3.3:t.fat?2.4:1.75,c=t.st=='hood'||t.st=='cop'?t.top:s;
 // Hand mit Krallenfingern
 const fin=t.st=='mine'?'#d8cda8':sh(s,-.08),q=t.big?1.5:1;for(const[x,a]of[[-1.5,-.5],[-.4,.1],[.7,.5],[1.8,1.6]]){line(g,`M${18+x*q} 16.6q${a*q} 1.6 ${a*.4*q} ${3.4*q}`,OUT,1.75*q);line(g,`M${18+x*q} 16.6q${a*q} 1.6 ${a*.4*q} ${3.4*q}`,fin,1*q);line(g,`M${18+x*q+a*.4*q} ${19.6*(q>1?1.05:1)}v.7`,'#2a1a12',.7*q)}
 vol(g,P(`M${18-w} 6A${w} ${w} 0 0 1 ${18+w} 6L${18+w*.8} 14L${18+w*1.15} 17Q18 18.8 ${18-w*1.1} 17L${18-w*.75} 13.5Z`),s,{lw:1.3,sw:3,b:.8,n:12,in:g=>{wound(g,18.3,10.8,.55);line(g,'M17 7q.6 3 .2 6',sh(s,-.45),.35,.7);if(c!=s){fil(g,P('M14 3h8v7l-1.4 1.6l-1.2-1.4l-1.4 1.8l-1.4-1.6l-1.4 1.2z'),c)}if(t.st=='zero'){fil(g,P('M14 13h8v1.6h-8z'),'#fff')}}})};
const thigh=(g,t)=>{const c=t.leg,w=t.big?3.9:t.fat?3.5:2.7;vol(g,P(`M${18-w} 6A${w} ${w} 0 0 1 ${18+w} 6L${18+w*.8} 17A${w*.8} ${w*.75} 0 0 1 ${18-w*.8} 17Z`),c,{lw:1.3,sw:3.4,b:1,n:12,in:g=>{line(g,'M16.6 8q1.6 3 .6 8M20 9q-1 2-.4 5',sh(c,-.55),.45,.7);if(t.st=='cop')fil(g,P('M18.4 8h3v5h-3z'),'#101114')}})};
const shin=(g,t)=>{const c=t.leg,w=t.big?3.2:t.fat?2.9:2.15,s=t.shoe;const bare=s==t.leg||t.big||t.st=='zero';
 vol(g,P(`M${18-w} 6A${w} ${w} 0 0 1 ${18+w} 6L${18+w*.75} 16L${18-w*.8} 16Z`),c,{lw:1.3,sw:3,b:.9,n:12,in:g=>{line(g,'M17 8q1.2 3 .4 7',sh(c,-.55),.45,.7);if(t.st!='riot'&&!bare){fil(g,P('M14 13.6l2 1.4l1.4-1.8l1.6 2l1.4-1.8l2 1.6v4h-8z'),t.skin)}wound(g,18.4,9,.7)}});
 vol(g,P(`M${18-w} 15.6H${18+w*.9}Q${23.5+(t.big?2:0)} 16.6 ${24+(t.big?2.4:0)} 19.2H${18-w*1.05}Z`),s,{lw:1.3,b:.7,sw:2.4,n:5,in:g=>{if(!bare)line(g,'M14 18.6H25',sh(s,-.6),1)}});if(t.st=='riot')vol(g,P('M15.6 5.4h5.4l-.6 6h-4z'),'#5b6d77',{b:.6,n:2})};
{const F=[head,jaw,torso,uarm,farm,thigh,shin],[c,g]=mk(U*K*F.length,U*K*T.length);T.forEach((t,r)=>F.forEach((f,i)=>{const[q,h]=mk(U*K,U*K);h.scale(K,K);f(h,t);g.drawImage(q,i*U*K,r*U*K)}));O.zom=c}
// Waffen: 64x24 Einheiten, Griff bei (14,14), Lauf nach rechts
{const W=64,H=24,k=5,M='#3a3d42',D='#22242a',WD='#74482a';const Q=[
 g=>{vol(g,P('M13 8.5H29V12.4H13Z'),M,{b:.6,n:4});vol(g,P('M12.4 12H18.4L16.6 19.4H11.4Z'),D,{b:.6,n:4});line(g,'M18.6 12.6q3 .4 1.6 3.2h-2.6',D,.9);line(g,'M14 9.5h12','#8d949c',.5,.8);line(g,'M15 9v3M16.2 9v3M17.4 9v3','#17181c',.4)},
 g=>{vol(g,P('M0 14L10 10H16L15 14.6L8 15.4L1 20Z'),WD,{b:.7,n:6});vol(g,P('M14 8.8H28V14H14Z'),M,{b:.6,n:4});vol(g,P('M27 8.8H54V11.2H27Z'),D,{b:.5,n:3});vol(g,P('M27 11.4H50V13.4H27Z'),M,{b:.5,n:3});vol(g,P('M31 10.8H42V15H31Z'),WD,{b:.6,n:5,in:g=>{for(let i=0;i<5;i++)line(g,`M${33+i*2} 11v4`,'#3f2412',.5)}});line(g,'M28 9.3h25','#9aa2aa',.4,.8)},
 g=>{vol(g,P('M0 9H11V14.6L3 17H0Z'),D,{b:.7,n:4});vol(g,P('M10 7.6H32V13.6H10Z'),M,{b:.7,n:5});vol(g,P('M21 13H27.4L30 21.5H24Z'),D,{b:.6,n:3});vol(g,P('M12.4 13H17L15.6 19H11.6Z'),D,{b:.5,n:3});vol(g,P('M31 8.4H43V12.6H31Z'),'#4c4a3a',{b:.6,n:4,in:g=>{for(let i=0;i<4;i++)fil(g,el(33.4+i*2.6,10.4,.8,.6),'#17181c')}});vol(g,P('M42 9.6H53V11.4H42Z'),D,{b:.4,n:2});vol(g,P('M15 5H24V7.6H15Z'),D,{b:.5,n:2});fil(g,el(23.6,6.2,.6,.9),'#ff5a3a');line(g,'M11 8.4h20','#9aa2aa',.4,.8)},
 g=>{vol(g,P('M0 10L12 9V14L4 17.4H0Z'),'#5a6246',{b:.7,n:5});vol(g,P('M11 8.8H34V13.4H11Z'),'#5a6246',{b:.7,n:5});vol(g,P('M33 9.8H60V11.6H33Z'),D,{b:.4,n:2});vol(g,P('M58 9H63V12.4H58Z'),D,{b:.4,n:2});vol(g,P('M14 3.6H30V7H14Z'),D,{b:.6,n:2});fil(g,el(29.6,5.3,.7,1.5),'#7ad8ff');line(g,'M18 7v2M26 7v2',D,1.2);vol(g,P('M12.4 13H17L15.6 19H11.6Z'),D,{b:.5,n:3});line(g,'M15 4.4h13','#9aa2aa',.4,.8)},
 g=>{vol(g,P('M0 11L12 9.4V14L4 17H0Z'),WD,{b:.7,n:5});vol(g,P('M11 8.6H24V14H11Z'),M,{b:.7,n:4});vol(g,el(27,12,6.4,5.4),'#4c5a3a',{n:4,in:g=>{for(const a of[0,1.05,2.1,3.14,4.2,5.2])fil(g,el(27+Math.cos(a)*3.8,12+Math.sin(a)*3.1,1.1,1),'#14160f')}});vol(g,P('M32 7.4H52V12.6H32Z'),M,{b:.7,n:4});vol(g,P('M50 6.6H54V13.4H50Z'),D,{b:.5,n:2});vol(g,P('M12.4 13H17L15.6 19H11.6Z'),D,{b:.5,n:3});line(g,'M33 8.4h17','#9aa2aa',.4,.8)},
 g=>{vol(g,P('M6 12H46V14.6H6Z'),WD,{b:.5,n:8});vol(g,P('M42 5C48 6 53 4 55 2C58 9 58 17 55 23C52 19 47 18 42 18.4Z'),'#8d3024',{b:1,n:6,in:g=>{fil(g,P('M53 0C62 8 60 18 54 25L52.4 21C55 15 55 9 52 4Z'),'#d5dade');blood(g,54,6,4)}})}];
 const[c,g]=mk(W*k,H*k*Q.length);Q.forEach((f,i)=>{const[q,h]=mk(W*k,H*k);h.scale(k,k);f(h);g.drawImage(q,0,i*H*k)});O.guns=c}
// Kulissen
const prop=(n,w,h,k,f)=>{const[c,g]=mk(w*k,h*k);g.scale(k,k);f(g,w,h);O['p_'+n]=c};
const V2=(g,q,c,o)=>vol(g,P(q),c,o);
prop('barrel',34,44,5,g=>{V2(g,'M5 8C5 4 29 4 29 8V37C29 41 5 41 5 37Z','#a4291c',{sw:9,b:2.4,n:60,in:g=>{line(g,'M4 15Q17 19 30 15M4 29Q17 33 30 29','#5a120c',1.4);line(g,'M4 14Q17 18 30 14','#e0705a',.5,.8);fil(g,P('M17 18.4l6 8.6h-12z'),'#f0c23a');line(g,'M17 21.6v2.6M17 25.7v.1','#1a0d08',1.2);for(let i=0;i<9;i++)fil(g,el(6+R()*22,10+R()*28,.6+R()*1.6,.5+R()),'#5a3018',.7)}});vol(g,el(17,8,11.8,3),'#7c1d13',{b:.8,n:6})});
prop('fire',34,44,5,g=>{V2(g,'M5 12C5 9 29 9 29 12V38C29 42 5 42 5 38Z','#4a3a30',{sw:9,b:2.2,n:80,in:g=>{line(g,'M4 19Q17 23 30 19M4 31Q17 35 30 31','#1d1410',1.4);for(const[x,y]of[[10,26],[17,28],[24,26],[13,36],[21,36]])fil(g,el(x,y,1.5,1.9),'#ff9a3a')}});vol(g,el(17,12,11.8,3),'#1d1410',{b:.6,n:0});fil(g,el(17,12.4,9,2),'#ff7a2a',.9)});
prop('car',170,72,4,g=>{const c='#5a6a66';V2(g,'M6 52C4 38 10 34 34 32C44 20 54 12 74 11H100C116 12 126 22 134 32C156 34 166 40 165 52L160 58H12Z',c,{sw:12,b:3.4,lw:2,n:300,in:g=>{fil(g,P('M46 31C54 21 62 16 76 16V32Z'),'#141c1e');fil(g,P('M81 16H98C110 17 118 24 125 32H81Z'),'#141c1e');line(g,'M50 30l12-9l-3 8M88 18l10 12l12-8',"#9ab4b8",.6,.8);line(g,'M79 14V56M44 34L46 56M124 34L122 56','#26302e',1);line(g,'M10 42H162',sh(c,.3),.8,.6);for(let i=0;i<26;i++)fil(g,el(8+R()*156,30+R()*28,1+R()*6,.8+R()*3,R()*3),'#6e3a1c',.55);fil(g,P('M155 38l9 1v6l-8-1z'),'#e4d9a4',.7);fil(g,P('M6 40l6-1v6l-7 1z'),'#a02a1e',.9);line(g,'M60 40l14 3M95 41l9 8',"#1a2120",1)}});
 for(const x of[36,134]){vol(g,el(x,57,13,12.5),'#1b1a1a',{n:8});vol(g,el(x,57,6.4,6),'#6a6a66',{n:4,b:.8});fil(g,el(x,57,2,2),'#1b1a1a')}});
prop('tree',150,300,3,g=>{const br=(x,y,a,l,w)=>{if(w<.7||l<6)return;const X=x+Math.cos(a)*l,Y=y+Math.sin(a)*l;g.strokeStyle='#0e0807';g.lineCap='round';g.lineWidth=w;g.beginPath();g.moveTo(x,y);g.quadraticCurveTo((x+X)/2+(R()-.5)*l*.3,(y+Y)/2,X,Y);g.stroke();const n=R()<.35?3:2;for(let i=0;i<n;i++)br(X,Y,a+(i-(n-1)/2)*(.55+R()*.5)+(R()-.5)*.3,l*(.68+R()*.16),w*.64)};br(70,300,-1.5,72,17);g.fillStyle='#0e0807';g.beginPath();g.moveTo(48,300);g.quadraticCurveTo(64,280,66,240);g.lineTo(76,240);g.quadraticCurveTo(80,282,96,300);g.fill()});
prop('grass',240,60,4,g=>{for(let i=0;i<170;i++){const x=R()*240,h=12+R()*40*(1-Math.abs(x-120)/190),b=(R()-.5)*22;g.fillStyle=R()<.5?'#0d0807':'#150d09';g.beginPath();g.moveTo(x-1.6,60);g.quadraticCurveTo(x+b*.3,60-h*.6,x+b,60-h);g.quadraticCurveTo(x+b*.3+2,60-h*.5,x+1.8,60);g.fill()}});
prop('grave',40,44,4,g=>{V2(g,'M8 42V16C8 6 32 6 32 16V42Z','#6d6a66',{sw:8,b:2,n:70,in:g=>{line(g,'M20 14v12M15 18h10','#2f2c2a',1.6);line(g,'M9 30l7 3l-2 6M30 20l-4 5','#2f2c2a',.7)}})});
const r={};for(const k in O)r[k]=O[k].toDataURL('image/png').split(',')[1];return r});
for(const k in r)fs.writeFileSync(out+k+'.png',Buffer.from(r[k],'base64'));console.log(Object.keys(r).join(' '));await b.close()})();
