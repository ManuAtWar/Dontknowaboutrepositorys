/* ===== Sound ===== */
let AC=null,master=null,drone=null,noiseBuf=null;
function audio(){if(AC){if(AC.state==='suspended')AC.resume();return}try{AC=new (window.AudioContext||window.webkitAudioContext)();master=AC.createGain();master.gain.value=META.mute?0:.5;master.connect(AC.destination);
  noiseBuf=AC.createBuffer(1,AC.sampleRate,AC.sampleRate);const d=noiseBuf.getChannelData(0);for(let i=0;i<d.length;i++)d[i]=Math.random()*2-1;
  drone=AC.createGain();drone.gain.value=.05;const f=AC.createBiquadFilter();f.type='lowpass';f.frequency.value=190;for(const h of[46,46.6,69.3]){const o=AC.createOscillator();o.type='sawtooth';o.frequency.value=h;o.connect(f);o.start()}f.connect(drone);drone.connect(master)}catch(e){AC=null}}
function tone(f,t,ty='square',v=.12,to=f,dl=0){if(!AC)return;const o=AC.createOscillator(),g=AC.createGain(),n=AC.currentTime+dl;o.type=ty;o.frequency.setValueAtTime(f,n);o.frequency.exponentialRampToValueAtTime(Math.max(20,to),n+t);g.gain.setValueAtTime(v,n);g.gain.exponentialRampToValueAtTime(.001,n+t);o.connect(g);g.connect(master);o.start(n);o.stop(n+t+.02)}
function hiss(t,fr,v=.3,ty='lowpass'){if(!AC)return;const s=AC.createBufferSource(),f=AC.createBiquadFilter(),g=AC.createGain(),n=AC.currentTime;s.buffer=noiseBuf;f.type=ty;f.frequency.value=fr;g.gain.setValueAtTime(v,n);g.gain.exponentialRampToValueAtTime(.001,n+t);s.connect(f);f.connect(g);g.connect(master);s.start(n,Math.random()*.4,t+.05)}
const lastS={};
function snd(k,a){if(!AC||META.mute||demo)return;const n=performance.now();if(n-(lastS[k]||0)<45)return;lastS[k]=n;
  if(k==='dig'){hiss(.07,500+a*260,.35);tone(130+a*50,.05,'triangle',.12,70)}
  else if(k==='break'){hiss(.28,700,.45);tone(90,.2,'sine',.25,40)}
  else if(k==='find')[520,660,880].forEach((f,i)=>tone(f,.16,'triangle',.13,f,i*.07));
  else if(k==='build'){[0,.09,.18].forEach(d=>tone(190,.05,'square',.09,120,d));tone(420,.2,'triangle',.1,560,.26)}
  else if(k==='ui')tone(340,.04,'triangle',.07,400);
  else if(k==='no')tone(150,.14,'square',.06,100);
  else if(k==='shot'){hiss(.09,2600,.3);tone(210,.06,'square',.1,60)}
  else if(k==='boom'){hiss(.8,260,.9);tone(80,.6,'sine',.5,24)}
  else if(k==='groan')tone(rnd(70,110),.6,'sawtooth',.05,rnd(45,65));
  else if(k==='scream')tone(700,.7,'sawtooth',.07,240);
  else if(k==='water')hiss(.7,900,.3,'bandpass');
  else if(k==='death'){tone(220,.7,'triangle',.16,90);tone(165,.9,'triangle',.12,60,.15)}
  else if(k==='win')[392,494,587,784].forEach((f,i)=>tone(f,.3,'triangle',.13,f,i*.1));
  else if(k==='siren'){tone(300,1.3,'sawtooth',.09,640);tone(640,1.3,'sawtooth',.09,300,1.3)}
  else if(k==='clang'){tone(95,.8,'square',.22,50);hiss(.5,1500,.4);tone(1100,.5,'triangle',.05,900)}}
const buzz=n=>{if(META.vib&&navigator.vibrate&&!demo)try{navigator.vibrate(n)}catch(e){}};

/* ===== Partikel ===== */
function burst(x,y,n,c,v){for(let i=0;i<n&&fx.length<260;i++)fx.push({x,y,vx:rnd(-v,v),vy:rnd(-v,v*.3),l:rnd(.3,.8),c,s:rnd(1.5,4.5),g:260})}
function float(x,y,t,c='#f3e9d3'){floats.push({x,y,t,c,l:1.5})}

/* ===== Ausbruch ===== */
const SEQ=[[0,'19:04 Uhr. Alle Sirenen der Stadt heulen gleichzeitig.'],[3,'Der Himmel wird rot. Im Radio nur noch Rauschen.'],[6,'Die Nachbarn rennen. Hinter ihnen rennt noch etwas.'],[9,'Du ziehst die Luke zu.']];
function startOutbreak(){S.spd=1;seq={t:0,i:-1,done:0};closeSheet();cam.ty=-60;cam.z=fitZ();if(S.loan){S.loan=0;say('Die Bank gibt es nicht mehr. Deine Schulden auch nicht.')}}
function seqTick(dt){
  seq.t+=dt;const i=SEQ.filter(s=>seq.t>=s[0]).length-1;if(i!==seq.i){seq.i=i;$('#seq p').textContent=SEQ[i][1];$('#seq').hidden=false;snd(i===3?'clang':'siren');if(i===3){shake=18;buzz([90,60,200])}}
  if(chance(dt*3))shake=Math.max(shake,3);
  if(seq.t>12){seq=null;$('#seq').hidden=true;S.phase='after';S.sus=0;say('Das Stadtnetz ist tot. Ab jetzt zählt nur noch euer eigener Strom.',1);S.h=22;S.outbreak=S.day;S.flags.day0=S.day;ach('outbreak');say('Der Ausbruch hat begonnen.',1);startWave({first:1});refresh()}
}

/* ===== Angriffswellen ===== */
const night=()=>S.day-S.outbreak;
function nightfall(){
  const n=night(),horde=n%5===0;
  if(S.quiet&&!horde&&chance(.55)){say('Alles dunkel, alles still. Die Horde zieht über euch hinweg.');skipNight();return}
  startWave({});
}
function waveInfo(){const n=night(),D=CONFIG.diff[S.diff];let c=CONFIG.waveBase+n*CONFIG.waveGrow;c*=D.wave*(1+Math.min(.8,((S.noise||0)+(S.flags.horn?25:0))*.018));if(n%5===0&&n)c*=CONFIG.hordeMul;if(S.quiet)c*=.65;if(S.rivals.some(r=>r.rel>=60))c*=.8;if(S.weather==='Schnee')c*=.9;return Math.min(130,Math.round(c))}
function startWave(o){
  closeSheet();S.spd=1;const n=Math.max(0,night());W={z:[],q:[],t:0,sh:[],bl:[],lock:0,lcd:0,kills:0,mode:null,dead:[],fT:0,gT:0,tT:0,dmg:0,zeroOnly:o.zero?1:0};uiMode();
  if(o.zero){const q=o.zero;const z=mk('zero');z.st='in';z.at=idx(q.c,q.r);z.x=cx(q.c);z.y=fy(q.r);W.z.push(z);cam.ty=z.y-60;toast('Patient Null ist frei! Tippe, um zu schießen.');snd('scream');return}
  cam.z=fitZ();cam.ty=-50;const c=o.first?Math.round(7*CONFIG.diff[S.diff].wave):waveInfo();
  const T=['walk','walk','walk'];if(n>=1)T.push('run');if(n>=3)T.push('run','spit');if(n>=4)T.push('dig');if(n>=6)T.push('tank','scream');if(n>=10)T.push('dig','spit','tank');
  let t=.6;for(let i=0;i<c;i++){W.q.push({t,k:pick(T)});t+=rnd(.25,1.15)*Math.max(.35,1-n*.012)}
  if(n&&n%10===0)W.q.push({t:t*.6,k:'boss'});W.q.sort((a,b)=>a.t-b.t);W.total=W.q.length;uiWave();snd('siren');
  if(!S.flags.w1){S.flags.w1=1;ask({t:'Verteidige den Bunker',x:'Tippe auf Zombies, um zu schießen (1 Munition pro Schuss, gedrückt halten für Dauerfeuer). Unten kannst du Granaten werfen, Minen zünden und die Panzertür verriegeln. Bewohner mit der Aufgabe „Wache“ schießen von allein.',o:[{t:'Laden und los'}]})}
}
function mk(k){const T=ZT[k],n=Math.max(0,night()),h=T.hp*(1+n*CONFIG.zHpGrow);return{k,T,hp:h,max:h,x:0,y:-3,st:'out',side:1,ph:rnd(0,9),cd:0,v:T.v*rnd(.85,1.2),j:rnd(-7,7)}}
const HX=WW/2, DIST={fence:268,efence:238,wall:200,door:6};
function spawn(k){
  const z=mk(k);z.side=chance(.5)?1:-1;z.x=HX+z.side*(HX+rnd(40,70));
  if(k==='dig'){const rs=S.cells.filter(q=>q.d&&q.r>0);const q=rs.length?pick(rs):null;if(q){z.st='dig';z.r=q.r;z.x=z.side>0?WW+20:-20;z.y=fy(q.r);if(S.pets.hund||lvlOf('watch'))toast(`${S.pets.hund?'Der Hund knurrt':'Sensoren'}: Gräber auf Ebene ${q.r+1}!`)}}
  if(k==='scream')snd('scream');if(k==='boss'){toast('Ein Koloss!');shake=12;snd('scream')}W.z.push(z);
}
const dmgMul=()=>(1+onLvl('armory')*.2)*(1+(X.pdef?sf('lights')*.1:0));
function hurt(z,d,c='#8f2f24'){if(z.hp<=0)return;z.hp-=d;if(d>z.max*.05)z.fl=.06;if(d>1||chance(.08))burst(z.x,z.y-24*z.T.s,2,c,60);if(z.hp<=0){S.stats.kills++;W.kills++;burst(z.x,z.y-20,12,'#7a2a20',110);if(z.k==='boss'){S.stats.boss++;ach('boss');gain({crystal:5,mat:40});float(z.x,z.y-60,'+5 Kristalle','#8fe0d2');shake=16;snd('boom')}else if(chance(.3))snd('groan')}}
let lastShot=0;
function shootAt(x,y){
  const n=performance.now();if(n-lastShot<CONFIG.tapDelay)return true;
  if(W.mode==='gren'){W.mode=null;S.stock.grenades--;lastShot=n;boomAt(x,y,has('v6')?110:62,60*(1+night()*.03));uiWave();return true}
  let b=null,bd=46/cam.z*.55+16;for(const z of W.z){const d=Math.hypot(z.x-x,z.y-24*z.T.s-y);if(d<bd){bd=d;b=z}}
  if(!b)return false;lastShot=n;const a=S.res.ammo>=1;if(a)S.res.ammo--;
  const d=(a?CONFIG.tapDmg*dmgMul()*(has('v1')?1.3:1)*(S.ch==='soldat'?1.35:S.ch==='elektro'?.85:1):4)*(b.st==='dig'?.6:1);
  W.sh.push({x:HX+(b.x>HX?60:-60),y:b.st==='out'?-100:b.y-24,X:b.x,Y:b.y-24*b.T.s,l:.07});if(b.st!=='out')W.sh.pop();hurt(b,d);snd(a?'shot':'dig',1);buzz(6);if(!a&&!W.na){W.na=1;toast('Keine Munition! Du wirfst nur noch Steine.')}return true;
}
function boomAt(x,y,r,d){shake=14;snd('boom');buzz(60);burst(x,y-10,30,'#e8a04a',200);burst(x,y-10,14,'#4a4038',140);W.bl.push({x,y,r,l:.35});for(const z of W.z)if(Math.hypot(z.x-x,z.y-20-y)<r)hurt(z,d)}
function mines(){if(S.stock.mines<1)return;const o=W.z.filter(z=>z.st==='out');if(!o.length)return;S.stock.mines--;let b=o[0],bn=-1;for(const z of o){const n=o.filter(a=>Math.abs(a.x-z.x)<60).length;if(n>bn){bn=n;b=z}}boomAt(b.x,-10,75,75*(1+night()*.03))}
function hitS(k,d){const s=S.surf[k];if(!s)return;if(k==='door'&&W.lock>0)return;s.hp=Math.max(0,s.hp-d);W.dmg+=d;if(s.hp<=0){shake=14;snd('clang');say(k==='door'?'Die Panzertür ist gebrochen! Sie sind drin!':`${SURF[k].n} zerstört!`,1);burst(HX,-20,20,'#8b8174',140);if(k==='door')cam.ty=40}}
function waveTick(dt){
  W.t+=dt;W.lock=Math.max(0,W.lock-dt);W.lcd=Math.max(0,W.lcd-dt);
  while(W.q.length&&W.q[0].t<=W.t&&W.z.length<CONFIG.waveMax)spawn(W.q.shift().k);
  if(W.q.length&&W.q[0].t<=W.t)W.t=W.q[0].t; // Warteschlange wartet auf Platz
  const scream=W.z.some(z=>z.k==='scream'),ppl=home();
  W.fT-=dt;if(W.fT<=0){W.fT=.4;W.D=flow(ppl.filter(p=>!p.up).map(p=>p.at))}
  for(const z of W.z){
    z.fl=Math.max(0,(z.fl||0)-dt);let v=z.v*(scream&&z.k!=='scream'?1.25:1);z.ph+=dt*v*.13;z.atk=0;
    if(z.st==='out'){
      const d=Math.abs(z.x-HX);
      if(sf('wire')&&d<256&&d>210){v*=Math.max(.3,.65-sf('wire')*.06);hurt(z,sf('wire')*1.6*dt)}
      if(sf('spikes')&&d<195&&d>125)hurt(z,sf('spikes')*4.5*dt);
      let bl=null;for(const k of['fence','efence','wall','door']){const s=S.surf[k];if(s&&s.hp>0&&d>=DIST[k]&&d-DIST[k]<(z.T.range||0)+10+Math.abs(z.j)+v*dt){bl=k;break}}
      if(bl){z.atk=1;hitS(bl,z.T.d*dt*(1+night()*.015));if(bl==='efence'&&X.pdef&&d-DIST.efence<22)hurt(z,sf('efence')*9*dt,'#bfe6ff');
        if(z.T.range&&chance(dt*1.2))W.sh.push({x:z.x,y:-34,X:HX+z.side*DIST[bl],Y:-20,l:.25,c:'#a5c93f'})}
      else if(d<=9){if(S.surf.door&&S.surf.door.hp>0){z.atk=1;hitS('door',z.T.d*dt)}else{z.st='in';z.at=4;z.x=HX;z.y=fy(0);z.nx=0}}
      else z.x-=z.side*v*dt;
      if(z.x*z.side<HX*z.side)z.x=HX;
      if(sf('flame')&&d<135&&S.res.fuel>0){hurt(z,sf('flame')*8*dt,'#e87a2a');W.flame=.2;S.res.fuel=Math.max(0,S.res.fuel-dt*.03)}
    }else if(z.st==='dig'){
      z.x-=z.side*v*dt;if(chance(dt*8))burst(z.x,z.y-10,2,'#7a5238',50);const c=Math.floor(z.x/CW),q=cell(c,z.r);if(q&&q.d){z.st='in';z.at=idx(c,z.r);z.nx=0;shake=8;snd('break');toast(`Gräber durchgebrochen auf Ebene ${z.r+1}!`)}
    }else inside(z,v,dt,ppl);
  }
  // Wachen, Türme
  W.gT-=dt;if(W.gT<=0){W.gT=.65;for(const p of ppl)if(p.job==='guard'&&p.up&&S.res.ammo>=.4){const o=W.z.filter(z=>z.st==='out').sort((a,b)=>Math.abs(a.x-p.x)-Math.abs(b.x-p.x))[0];if(o){S.res.ammo-=.4;W.sh.push({x:p.x,y:p.y-24,X:o.x,Y:-22,l:.08});hurt(o,(3+p.str*.7+p.lvl*1.6)*(p.j==='Kampf'?1.4:1)*(S.ch==='elektro'&&p.me?.6:1)*dmgMul());snd('shot')}}}
  W.tT-=dt;if(W.tT<=0&&sf('turret')&&X.pdef&&S.res.ammo>0){W.tT=.3;const o=W.z.filter(z=>z.st==='out').sort((a,b)=>Math.abs(a.x-HX)-Math.abs(b.x-HX))[0];if(o){S.res.ammo=Math.max(0,S.res.ammo-.12);W.sh.push({x:HX,y:-222,X:o.x,Y:-22,l:.06,c:'#ffd9a0'});W.tx=o.x;hurt(o,sf('turret')*3.2*dmgMul());snd('shot')}}
  W.z=W.z.filter(z=>z.hp>0);W.sh=W.sh.filter(s=>(s.l-=dt)>0);W.bl=W.bl.filter(s=>(s.l-=dt)>0);
  for(const p of ppl)p.calm=clamp(p.calm-dt*(W.z.some(z=>z.st==='in')?.9:.12)*(p.st==='furchtlos'?.4:1),0,100);
  if(!alive().length||!home().length&&S.surf.door.hp<=0&&!S.exps.length){gameOver();return}
  uiWaveTick();
  if(!W.q.length&&!W.z.length)endWave();
}
function inside(z,v,dt,ppl){
  const q=S.cells[z.at],v1=ppl.find(p=>!p.up&&Math.abs(p.x-z.x)<26&&Math.abs(p.y-z.y)<30);
  if(q.o&&q.o.t==='panic'&&q.o.hp>0){z.atk=1;q.o.hp-=z.T.d*.8*dt;return}
  if(v1){z.atk=1;v1.hp-=z.T.d*1.1*dt*(v1.st==='zäh'?.75:1);hurt(z,(4+v1.str*.8+v1.lvl*1.5)*(v1.j==='Kampf'?1.6:1)*dmgMul()*(v1.calm<25?.6:1)*dt);
    if(!v1.bite&&chance(dt*.012))v1.bite=rnd(1.5,3.5);
    if(v1.hp<=0){W.dead.push(v1);die(v1,'von Zombies überrannt')}return}
  if(q.o&&q.o.hp>0){q.o.hp=Math.max(0,q.o.hp-z.T.d*.55*dt);if(q.o.hp<=0){say(`${ROOMS[q.o.t].n} wurde verwüstet.`,1);refresh()}}
  if(!z.nx){const n=step(W.D||flow([4]),z.at);if(n===z.at){z.x+=Math.sin(z.ph)*dt*10;return}z.nx=n+1}
  const t=S.cells[z.nx-1],a=S.cells[z.at];const g=t.r!==a.r&&Math.abs(z.x-cx(a.c))>1.5;
  if(!moveTo(z,g||t.r!==a.r?cx(a.c):cx(t.c),g?z.y:fy(t.r),v*dt)&&!g){z.at=z.nx-1;z.nx=0}
}
function endWave(){
  const w=W;W=null;uiWave();
  if(w.zeroOnly){gain({crystal:10});say('Patient Null ist besiegt. +10 Kristalle aus den Proben.');refresh();save();return}
  const m=Math.round(w.kills*.7),a=Math.round(w.kills*.35);gain({mat:m,ammo:a});
  S.ppl.forEach(p=>{if(!p.away)p.moral=clamp(p.moral+4,0,100);p.xp+=p.job==='guard'?12:0});
  say(`Nacht überstanden: ${w.kills} Zombies ausgeschaltet, +${m} Material, +${a} Munition.`);snd('win');
  if(S.quiet)S.quiet=0;skipNight();
}
function gameOver(){
  if(over)return;const dead=W?W.dead:[];
  if(S.surf.exit&&dead.length){delete S.surf.exit;const back=dead.slice(-Math.max(1,Math.ceil(dead.length/2)));back.forEach(p=>{p.hp=35;p.at=4;p.x=cx(4);p.y=fy(0);p.nx=0;p.up=0;S.ppl.push(p);S.stats.lost--});W=null;for(const k of['food','water','mat','ammo'])S.res[k]*=.5;X.rooms.forEach(q=>q.o.hp=Math.max(0,q.o.hp-40));S.surf.door.hp=surfMax('door')*.4;uiWave();refresh();ask({t:'Notausgang',x:`Im letzten Moment kriechen ${back.map(p=>p.n).join(', ')} durch den Notausgang. Am Morgen kehrt ihr zurück. Die Hälfte der Vorräte ist weg.`,o:[{t:'Neu aufbauen'}]});skipNight();return}
  over=true;W=null;uiWave();closeSheet();store.del('bz_slot'+S.slot);
  const pts=endPoints();META.pts+=pts;META.runs++;META.best=Math.max(META.best,S.day);saveMeta();snd('death');
  showEnd(pts);
}
const endPoints=()=>Math.round(S.day*.5+S.stats.kills*.05+X.rooms.length+S.stats.boss*4+(S.won?25:0));
function win(t,x){S.won=1;META.pts+=25;META.best=Math.max(META.best,S.day);saveMeta();snd('win');ask({t,x:x+' (+25 Punkte für dauerhafte Boni)',o:[{t:'Im Endlosmodus weiterspielen'}]})}

/* ===== Expeditionen ===== */
function expRisk(loc,ids,car){const L=LOCS[loc];let r=L.risk+Math.min(25,Math.max(0,night())*.45);for(const i of ids){const p=S.ppl.find(p=>p.id===i);r-=p.str*.6+p.lvl*1.4+(p.j==='Kampf'?4:0)}r-=CARS[car].r+(S.flags.sewer?5:0)+(S.res.ammo>=5*ids.length?5:0)-(S.weather==='Sturm'||S.weather==='Schnee'?6:0);return Math.round(clamp(r,3,85))}
function sendExp(loc,ids,car){
  const C=CARS[car];if(C.fuel&&!pay({fuel:C.fuel}))return toast('Zu wenig Treibstoff.');const am=Math.min(S.res.ammo,5*ids.length);S.res.ammo-=am;
  const risk=expRisk(loc,ids,car);ids.forEach(i=>{const p=S.ppl.find(p=>p.id===i);p.away=1;p.nx=0});S.exps.push({loc,ids,left:LOCS[loc].h,mid:Math.floor(LOCS[loc].h/2),risk,car,bonus:1});S.flags.expd=1;say(`Aufbruch zu: ${LOCS[loc].n}. Risiko ${risk} %.`);refresh();
}
function expTick(){
  for(const e of[...S.exps]){e.left--;const P=S.ppl.filter(p=>e.ids.includes(p.id));if(!P.length){S.exps=S.exps.filter(x=>x!==e);continue}
    if(e.left===e.mid&&chance(.65)){const lead=P[0].n;ask(pick([
      {t:'Funkspruch',x:`${lead} meldet sich: „Hier ist eine verschlossene Hintertür. Dahinter könnte viel liegen. Oder viele.“`,o:[{t:'Aufbrechen',s:'Mehr Beute, +15 % Risiko',f(){e.bonus=1.7;e.risk+=15}},{t:'Finger weg',s:'Sicher weitermachen',f(){e.risk-=3}}]},
      {t:'Funkspruch',x:`${lead} flüstert: „Eine Horde auf der Straße. Wir könnten warten oder durchrennen.“`,o:[{t:'Warten',s:'Dauert 3 Stunden länger',f(){e.left+=3;e.risk-=5}},{t:'Durchrennen',s:'+12 % Risiko',f(){e.risk+=12}}]},
      {t:'Funkspruch',x:`${lead} hört ein Kind hinter einer Wand weinen.`,o:[{t:'Nachsehen',s:'+10 % Risiko',f(){e.risk+=10;e.kid=1}},{t:'Weitergehen',s:'Schlechtes Gewissen',f(){P.forEach(p=>p.moral-=15)}}]}]))}
    if(e.left<=0){S.exps=S.exps.filter(x=>x!==e);const L=LOCS[e.loc],bad=chance(e.risk/100),got={};
      for(const k in L.l)got[k]=Math.round(rnd(...L.l[k])*e.bonus*CARS[e.car].m*(1+(P.length-1)*.35)*(bad?.5:1));gain(got);P.forEach(p=>{p.away=0;p.at=4;p.x=cx(4);p.y=fy(0);p.up=0;p.xp+=25});
      let x='Beute: '+Object.keys(got).map(k=>`+${got[k]} ${k==='rp'?'Forschung':k==='grenades'?'Granaten':RES[k]}`).join(', ')+'.';
      if(bad){const v=pick(P);if(chance(.22)){die(v,'auf Expedition gefallen');x+=` ${v.n} hat es nicht zurück geschafft.`}else{v.hp=Math.max(8,v.hp-ri(25,55));x+=` ${v.n} ist verletzt.`;if(chance(.4)){v.bite=rnd(1.5,3);if(lvlOf('lock'))x+=` Die Schleuse hat einen Biss entdeckt. ${has('s4')?'Behandle ihn mit dem Antiserum.':'Ohne Antiserum bleibt wenig Zeit.'}`;else x+=` ${v.n} wirkt seltsam still.`;v.known=lvlOf('lock')?1:0}}}
      if(e.kid&&S.ppl.length<CONFIG.maxPeople&&!bad){const k=person({lvl:1,str:2,j:pick(JOBS),sec:null,story:'wurde auf einer Expedition gerettet'});S.ppl.push(k);x+=` Und jemand Neues ist dabei: ${k.n}.`}
      ask({t:'Zurück von: '+L.n,x,o:[{t:'Willkommen daheim'}]});refresh()}}
}

/* ===== Ereignisse ===== */
const EV={
  quarrel:(a,b)=>({t:'Streit',x:`${a.n} und ${b.n} schreien sich an. Es geht um Socken, eigentlich aber um alles.`,o:[{t:`${a.n} recht geben`,f(){a.moral+=8;b.moral-=15}},{t:`${b.n} recht geben`,f(){b.moral+=8;a.moral-=15}},{t:'Beide putzen das Bad',s:'Moral leidet, Streit endet',f(){a.moral-=5;b.moral-=5;S.rel[relKey(a,b)]=0}}]}),
  police(){return{t:'Polizei am Gartentor',x:'„Guten Tag. Nachbarn melden Lärm und Berge von Erde. Was bauen Sie da eigentlich?“',o:[
    {t:'„Einen Pool!“',s:'50 % Erfolg',f(){if(chance(.5)){S.sus-=35;return'„Schön, im Herbst.“ Sie glauben es. Knapp.'}S.sus+=5;S.energy=Math.max(0,S.energy-15);return'Sie wollen den Bauantrag sehen. Das kostet dich den halben Tag.'}},
    {t:'„Einen Weinkeller.“',s:'70 % Erfolg, kostet 80 €',c:{money:80},f(){if(chance(.7)){S.sus-=40;return'Du schenkst eine Flasche her. Alle zufrieden.'}return'Sie trinken nicht im Dienst. Und schreiben alles auf.'}},
    {t:'Bestechen',s:'300 €',c:{money:300},f(){S.sus=Math.max(0,S.sus-60);return'Ein Umschlag wechselt den Besitzer. Man hat nichts gesehen.'}}]}},
  raid(){return{t:'Hausdurchsuchung',x:'Zu viele Meldungen. Sie finden den Schacht und beschlagnahmen, was sie tragen können.',o:[{t:'Zähne zusammenbeißen',f(){S.res.money=Math.max(0,S.res.money*.6);S.res.ammo=Math.floor(S.res.ammo*.3);S.res.mat*=.7;S.sus=30;S.energy=0;return'Geldstrafe, Munition weg, Tag vorbei. Aber den Bunker halten sie für einen verrückten Keller.'}}]}},
  neighbor(){return{t:'Neugierige Nachbarschaft',x:'Am Zaun steht jemand von nebenan. „Sag mal ehrlich. Weißt du etwas, das wir nicht wissen?“',o:[
    {t:'Einweihen',s:'Neue Person oder Panik',f(){if(chance(.6)&&S.ppl.length<CONFIG.maxPeople){const p=person({sec:null});S.ppl.push(p);refresh();return`${p.n} glaubt dir, packt eine Tasche und zieht in den Keller.`}S.sus+=20;return'Du wirst ausgelacht. Bis zum Abend weiß es die ganze Straße.'}},{t:'Abwimmeln',f(){S.sus+=5;return'„Na dann.“ Der Vorhang nebenan bewegt sich noch lange.'}}]}},
  debt(){return{t:'Der Geldeintreiber',x:`Dein Kredit ist fällig: ${CONFIG.loanBack} €. Der Mann an der Tür hat sehr breite Schultern.`,o:[{t:'Zahlen',c:{money:CONFIG.loanBack},f(){S.loan=0;return'„Angenehm, mit Ihnen Geschäfte zu machen.“'}},{t:'Material mitnehmen lassen',s:'Halbes Material weg, Schulden bleiben halb',f(){S.res.mat*=.5;S.loan=0;S.res.money*=.5;return'Er nimmt mit, was in den Lieferwagen passt. Und die Hälfte deines Geldes.'}},{t:'Tür zu und Licht aus',s:'Riskant',f(){if(chance(.4)){return'Er geht. Er kommt morgen wieder.'}const m=S.ppl.find(p=>p.me);if(m)m.hp=Math.max(5,m.hp-45);S.res.money*=.4;S.loan=0;return'Die Tür hält nicht. Das Geld ist weg, zwei Rippen auch.'}}]}},
  dog(){return{t:'Ein streunender Hund',x:'Er sitzt vor der Luke, zittert und hat ein halbes Ohr. Er geht nicht weg.',o:[{t:'Aufnehmen',s:'Warnt vor Gräbern, hebt Moral, frisst mit',f(){S.pets.hund=1;return'Er bekommt eine Decke und den Namen Bunker.'}},{t:'Wegschicken',f(){home().forEach(p=>p.moral-=8);return'Er sieht sich noch dreimal um.'}}]}},
  cat(){return{t:'Katze im Lüftungsschacht',x:'Irgendwie ist sie hereingekommen. Sie tut so, als gehöre ihr alles.',o:[{t:'Sie bleibt',s:'Hält Ratten fern',f(){S.pets.katze=1;return'Sie sucht sich das beste Bett aus.'}},{t:'Raussetzen',f(){return'Sie sitzt eine Stunde später wieder in der Küche und verschwindet dann beleidigt.'}}]}},
  sale(){return{t:'Räumungsverkauf',x:'Ein Baumarkt schließt „wegen Krankheit im Team“. 60 Material für 140 €.',o:[{t:'Zuschlagen',c:{money:140},f(){add('mat',60)}},{t:'Lieber nicht'}]}},
  overtime(){return{t:'Anruf von der Arbeit',x:'Die Hälfte der Belegschaft fehlt. Doppelte Bezahlung, wenn du heute einspringst.',o:[{t:'Einspringen',s:'−15 Energie, +350 €',f(){S.energy=Math.max(0,S.energy-15);S.res.money+=350}},{t:'Krankmelden',f(){return'„Du auch?“, fragt die Stimme leise.'}}]}},
  looters(){return{t:'Plünderer im Garten',x:'Drei Gestalten mit Brechstangen. Sie haben dein Vorratsregal gesehen.',o:[{t:'Drohen',s:'5 Munition',c:{ammo:5},f(){return'Ein Schuss in die Luft genügt. Heute noch.'}},{t:'Teilen',s:'−12 Nahrung',c:{food:12},f(){S.sus-=5;return'Sie nehmen die Dosen und nicken. Einer sagt sogar danke.'}},{t:'Verstecken',f(){add('mat',-S.res.mat*.25);return'Sie räumen den Schuppen leer.'}}]}},
  stranger(){const p=person();const b=chance(.28);return{t:'Es klopft an der Luke',x:`„Bitte. Ich heiße ${p.n}. Ich kann arbeiten: ${JOBN[p.j]}.“ ${b&&chance(.6)?'Ein Ärmel ist auffällig fest umwickelt.':'Die Stimme zittert vor Kälte.'}`,o:[
    {t:'Hereinlassen',s:lvlOf('lock')?'Die Schleuse prüft auf Bisse':'Ohne Schleuse ein Risiko',f(){if(S.ppl.length>=CONFIG.maxPeople)return'Es gibt keinen Platz mehr. Die Luke bleibt zu.';if(b&&lvlOf('lock')&&!has('s4'))return`Die Schleuse schlägt an: ein Biss. ${p.n} versteht es, bevor du es aussprichst, und geht.`;if(b&&!lvlOf('lock'))p.bite=rnd(1,3);S.ppl.push(p);refresh();return`${p.n} ist drin. Neue Fähigkeit im Bunker: ${JOBN[p.j]}.`}},
    {t:'Vorräte durchreichen',s:'−6 Nahrung, Moral steigt',c:{food:6},f(){home().forEach(z=>z.moral=clamp(z.moral+5,0,100))}},{t:'Still bleiben',f(){home().forEach(z=>z.moral-=6);return'Nach zehn Minuten hört das Klopfen auf.'}}]}},
  trader(){return{t:'Die Händlerin',x:'Eine Gestalt mit Gasmaske und Bollerwagen. „Tausche alles. Frage nichts.“',o:[{t:'40 Material gegen 30 Munition',c:{mat:40},f(){add('ammo',30)}},{t:'30 Material gegen 8 Medizin',c:{mat:30},f(){add('med',8)}},{t:'20 Nahrung gegen 5 Kristalle',c:{food:20},f(){add('crystal',5)}},{t:'Heute nichts'}]}},
  bandits(){return{t:'Banditen',x:'„Schönes Loch habt ihr da. 30 % von allem, oder wir rufen die Toten.“ Einer hält eine Autohupe hoch.',o:[{t:'Zahlen',s:'−30 % Nahrung und Wasser',f(){S.res.food*=.7;S.res.water*=.7;return'Sie zählen langsam und grinsen viel.'}},{t:'Schießen',s:'15 Munition',c:{ammo:15},f(){const g=home().filter(p=>p.job==='guard').length;if(chance(.45+g*.15)){add('mat',35);return'Sie fliehen und lassen ihren Karren stehen: +35 Material.'}const v=pick(home());v.hp=Math.max(5,v.hp-40);return`${v.n} wird getroffen, aber sie ziehen ab.`}},{t:'Luke zu',s:'Heute Nacht wird es laut',f(){S.flags.horn=1;S.surf.door.hp*=.7;return'Die Hupe dröhnt stundenlang. Die Panzertür bekommt Beulen.'}}]}},
  filterFail(){return{t:'Filterausfall',x:'Die Luft schmeckt nach Metall. Ein Lüfter hat sich verklemmt.',o:[{t:'Ersatzteil einbauen',s:'20 Material',c:{mat:20},f(){return'Der Lüfter surrt wieder. Alle atmen hörbar auf.'}},{t:'Kriechen und mit der Hand lösen',f(){const p=pick(home());if(chance(.5)){p.hp=Math.max(5,p.hp-30);return`${p.n} löst ihn. Und verliert fast zwei Finger.`}return`${p.n} löst ihn mit einem Löffel. Legendär.`}}]}},
  plague(){return{t:'Seuche',x:'Drei Leute husten im gleichen Takt. Das ist nicht das Virus, aber schön ist es auch nicht.',o:[{t:'Medizin für alle',s:'5 Medizin',c:{med:5},f(){home().forEach(p=>p.sick=0);return'Am Abend sinkt das Fieber.'}},{t:'Lüftung schließen, Quarantäne',s:'Moral sinkt',f(){home().forEach(p=>p.moral-=12);const p=pick(home());p.sick=1;return`Nur ${p.n} wird richtig krank.`}},{t:'Aussitzen',f(){home().forEach(p=>{if(chance(.5))p.sick=1})}}]}},
  music(){return{t:'Musik im Bunker',x:'Jemand hat eine Gitarre mit vier Saiten gefunden. Man hört sie bis in den Lüftungsschacht.',o:[{t:'Fest feiern',s:'−10 Nahrung, viel Moral, etwas Lärm',c:{food:10},f(){home().forEach(p=>{p.moral=clamp(p.moral+18,0,100);p.calm=clamp(p.calm+15,0,100)});S.noise+=6;return'Für eine Stunde ist es einfach nur ein Abend unter Leuten.'}},{t:'Leise, bitte',f(){home().forEach(p=>p.moral-=4)}}]}},
  crash(){return{t:'Hubschrauberabsturz',x:'Hinter den Feldern steigt Rauch auf. Das Wrack trägt Militärzeichen.',o:[{t:'Sofort hin',s:'Riskant, gute Beute',f(){const p=pick(home());if(chance(.55)){gain({ammo:35,med:5,grenades:2});return`${p.n} schleppt Kisten zurück: 35 Munition, 5 Medizin, 2 Granaten.`}p.hp=Math.max(5,p.hp-45);add('ammo',12);return`Die Toten waren schneller. ${p.n} kommt blutend mit 12 Munition zurück.`}},{t:'Zu gefährlich'}]}},
  breakdown(){const p=home().find(p=>!p.me&&(p.calm<20||p.moral<20));if(!p)return null;return{t:`${p.n} hält es nicht mehr aus`,x:`${p.n} steht an der Luke und dreht am Rad. „Ich muss raus. Nur eine Minute. Ich muss den Himmel sehen.“`,o:[{t:'Zusammen kurz hochgehen',s:'Etwas Risiko',f(){p.calm+=35;p.moral+=20;if(chance(.2)){p.hp=Math.max(5,p.hp-25);return'Es wird knapp, aber der Himmel war es wert.'}return'Sterne. So viele wie nie, seit die Stadt dunkel ist.'}},{t:'Festhalten',f(){p.moral-=10;p.calm+=10;return`${p.n} spricht den Rest des Tages kein Wort.`}},{t:'Gehen lassen',f(){S.ppl=S.ppl.filter(z=>z!==p);refresh();return`Die Luke schließt sich. ${p.n} kommt nicht zurück.`}}]}},
  letter(){const p=pick(home().filter(p=>!p.me));if(!p)return null;return{t:'Ein Brief',x:`${p.n} hat einen Brief geschrieben, den nie jemand zustellen wird, und fragt, ob du zuhörst.`,o:[{t:'Zuhören',s:'−5 Energie',f(){S.energy=Math.max(0,S.energy-5);p.moral=clamp(p.moral+25,0,100);p.grief=0;return'Am Ende ist es still. Eine gute Stille.'}},{t:'Keine Zeit',f(){p.moral-=8}}]}},
  iron(){const r=S.rivals[1];return{t:'Die Eisernen',x:'Fünf Leute in Motorradleder. „Euer Bunker gefällt uns. Tribut oder Krieg?“',o:[{t:'50 Material zahlen',c:{mat:50},f(){r.rel+=25;return'„Klug.“ Sie notieren sich euren Namen freundlicher.'}},{t:'Kämpfen',s:'20 Munition',c:{ammo:20},f(){r.rel-=15;if(chance(.5+onLvl('armory')*.08)){gain({ammo:25,fuel:12,mat:20});return'Ihr gewinnt. Beute: Munition, Treibstoff, Material.'}S.surf.door.hp*=.5;const v=pick(home());v.hp=Math.max(5,v.hp-35);return`Sie ziehen ab, aber die Tür ist halb zerstört und ${v.n} verletzt.`}},{t:'Verhandeln',s:'Handelstalent hilft',f(){if(S.ch==='call'||home().some(p=>p.j==='Handel')||chance(.35)){r.rel+=20;return'Zwanzig Minuten reden, null Schüsse. Sie lassen sogar einen Kanister da. (+6 Treibstoff)'+(add('fuel',6)||'')}r.rel-=10;add('food',-15);return'Sie lachen und nehmen 15 Nahrung mit.'}}]}},
  baby(){return{t:'Neues Leben',x:'Mitten in all dem: Jemand im Bunker erwartet ein Kind. Alle reden durcheinander, zum ersten Mal seit Wochen über die Zukunft.',o:[{t:'Feiern',f(){home().forEach(p=>{p.moral=clamp(p.moral+15,0,100)});return'Jemand strickt schon. Aus Kabelisolierung.'}}]}}
};
function rollEvent(h){
  if(tutOn())return;
  if(modal||queue.length)return;const e=k=>{const o=EV[k]();if(o){S.lastEv[k]=S.day;ask(o)}};const fresh=(k,d)=>!(S.day-(S.lastEv[k]||-99)<d);
  if(S.phase==='prep'){
    if(S.sus>=95)return e('raid');if(S.sus>=50&&fresh('police',3))return e('police');if(S.loan&&S.day>=CONFIG.loanDay&&fresh('debt',1))return e('debt');
    if(S.day<4||!chance(.24))return;const L=['neighbor','sale','overtime'];if(S.day>7&&!S.pets.hund)L.push('dog');if(S.day>=18)L.push('looters','looters');const k=pick(L.filter(k=>fresh(k,7)));if(k)e(k);
  }else{
    if(home().some(p=>!p.me&&(p.calm<20||p.moral<20))&&fresh('breakdown',4))return e('breakdown');if(!home().length||!chance(.3))return;
    const L=['stranger','stranger','trader','bandits','music','crash','letter'];if(lvlOf('air'))L.push('filterFail');if(home().length>4)L.push('plague');if(night()>4&&S.rivals[1].rel<30)L.push('iron');if(!S.pets.hund)L.push('dog');if(!S.pets.katze)L.push('cat');if(night()>12&&Object.values(S.rel).some(v=>v>70)&&!S.lastEv.baby)L.push('baby');
    const k=pick(L.filter(k=>fresh(k,5)));if(k)e(k);
  }
}
