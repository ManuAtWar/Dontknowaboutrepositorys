/* ===== Hilfen ===== */
const $=s=>document.querySelector(s), rnd=(a,b)=>a+Math.random()*(b-a), ri=(a,b)=>Math.floor(rnd(a,b+1)), pick=a=>a[Math.floor(Math.random()*a.length)], clamp=(v,a,b)=>v<a?a:v>b?b:v, chance=p=>Math.random()<p;
const esc=s=>String(s).replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';');
const fmt=n=>{n=Math.floor(n+1e-6);return n>=10000?(n/1000).toFixed(1).replace('.',',')+'k':String(n)};
const calmMotion=matchMedia('(prefers-reduced-motion: reduce)').matches;
const store={get(k){try{return JSON.parse(localStorage.getItem(k))}catch(e){return null}},set(k,v){try{localStorage.setItem(k,JSON.stringify(v));return true}catch(e){return false}},del(k){try{localStorage.removeItem(k)}catch(e){}}};
const META=Object.assign({pts:0,boons:{},ach:{},runs:0,best:0,mute:false,vib:true},store.get('bz_meta')||{});
const saveMeta=()=>store.set('bz_meta',META);

/* ===== Laufzeit (nicht gespeichert) ===== */
let S=null, W=null, demo=true, paused=false, modal=null, queue=[], fx=[], floats=[], shake=0, placing=null, assigning=null, bombMode=false, seq=null, over=false, clock=0;
const cam={x:WW/2,y:60,z:.55,ty:null};

/* ===== Welt ===== */
const idx=(c,r)=>r*COLS+c, cell=(c,r)=>c<0||r<0||c>=COLS||r>=ROWS?null:S.cells[idx(c,r)];
const layerOf=r=>LAYERS.findIndex(l=>r<=l.to);
function makeWorld(){
  const a=[];
  for(let r=0;r<ROWS;r++)for(let c=0;c<COLS;c++){const k=layerOf(r);a.push({c,r,hp:LAYERS[k].hp,d:0,m:0,s:0,g:0,f:null,o:null})}
  const free=(r0,r1)=>{for(let i=0;i<80;i++){const x=a[idx(ri(0,8),ri(r0,r1))];if(!x.f&&!(x.c===4&&x.r<4))return x}return a[idx(0,r1)]};
  const put=(f,n,r0,r1)=>{for(let i=0;i<n;i++)free(r0,r1).f=f};
  put('iron',7,2,18);put('iron',6,19,34);put('copper',8,3,26);put('coal',8,3,24);put('crystal',4,12,20);put('crystal',12,24,39);put('fossil',4,6,26);put('chest',5,3,30);
  put('water',2,7,14);put('water',2,18,30);put('gas',5,8,36);put('bomb',3,5,16);put('rats',4,3,20);
  a[idx(ri(1,2),ri(13,16))].f='metro';a[idx(ri(5,7),ri(8,10))].f='sewer';a[idx(ri(1,7),ri(17,19))].f='ww2';a[idx(ri(2,6),ri(22,25))].f='cave';a[idx(ri(2,6),31)].f='lab';
  a[idx(4,0)].d=1;a[idx(4,0)].hp=0;a[idx(4,0)].s=1;
  a[idx(4,1)].f=null;a[idx(4,2)].f='chest';a[idx(3,1)].f=null;a[idx(5,1)].f=null;
  return a;
}
function nearDug(c,r){return [[1,0],[-1,0],[0,1],[0,-1]].some(([x,y])=>{const q=cell(c+x,r+y);return q&&q.d})}
const NB=[[1,0],[-1,0],[0,1],[0,-1]];
function flow(targets){ // Entfernungsfeld über freigelegte Felder
  const D=new Int16Array(COLS*ROWS).fill(-1),q=[];
  for(const t of targets)if(t>=0&&S.cells[t].d&&D[t]<0){D[t]=0;q.push(t)}
  for(let i=0;i<q.length;i++){const x=S.cells[q[i]];for(const[a,b]of NB){const n=cell(x.c+a,x.r+b);if(n&&n.d){const j=idx(n.c,n.r);if(D[j]<0){D[j]=D[q[i]]+1;q.push(j)}}}}
  return D;
}
function step(D,i){const x=S.cells[i];let best=i,b=D[i]<0?999:D[i];for(const[a,c]of NB){const n=cell(x.c+a,x.r+c);if(n&&n.d){const j=idx(n.c,n.r);if(D[j]>=0&&D[j]<b){b=D[j];best=j}}}return best}
const cx=c=>c*CW+CW/2, fy=r=>(r+1)*CH-7;

/* ===== Neues Spiel ===== */
let pid=1;
function person(o={}){
  const used=(S?S.ppl:[]).map(p=>p.n);
  return Object.assign({id:pid++,n:pick(NAMES.filter(n=>!used.includes(n)))||pick(NAMES),j:pick(JOBS),st:pick(STRONG),wk:pick(WEAK),story:pick(STORY),lvl:1,xp:0,str:ri(3,7),
    food:90,water:90,sleep:90,hp:100,moral:65,calm:75,room:null,job:null,sick:0,bite:0,away:0,sec:chance(.14)?'verrat':pick([null,null,'schatz','talent']),
    look:[ri(0,4),ri(0,5),ri(0,6),ri(0,2)],x:cx(4),y:fy(0),at:4,ph:Math.random()*9},o);
}
function newGame(slot,ch,diff){
  pid=1;S=null;const b=META.boons,r={...CONFIG.start};
  r.money=r.money*CONFIG.diff[diff].money+(b.geld||0)*250;r.mat+=(b.mat||0)*25;r.food+=(b.vorrat||0)*12;r.water+=(b.vorrat||0)*12;
  if(ch==='bau')r.money-=200;if(ch==='soldat')r.ammo=50;if(ch==='prepper'){r.food*=2;r.water*=2;r.med*=2;r.fuel*=2}
  S={v:1,slot,ch,diff,day:1,h:7,phase:'prep',outbreak:CONFIG.outbreakDay+ri(-CONFIG.outbreakSpread,CONFIG.outbreakSpread),spd:1,energy:0,res:r,bat:8,sus:ch==='soldat'?18:0,dirt:0,bags:0,tool:0,lift:0,charges:0,
    cells:makeWorld(),surf:{door:{l:1,hp:SURF.door.hp}},stock:{mines:0,grenades:0},ppl:[],tech:{},rp:(b.wissen||0)*4,deco:{},loan:0,exps:[],car:0,pets:{},weather:'klar',wind:.5,quiet:0,
    prio:['Versorgung','Verteidigung','Technik','Leben'],rel:{},rivals:[{n:'Nordstern',rel:40,k:'freundlich'},{n:'Die Eisernen',rel:-20,k:'aggressiv'},{n:'Kolonie 7',rel:10,k:'vorsichtig'}],
    flags:{},log:[],stats:{dug:0,kills:0,lost:0,boss:0,nights:0},cands:null,tut:0,goal:0,tips:{},auto:1,won:0,evac:0,lastEv:{}};
  S.energy=maxEnergy();
  S.ppl.push(person({me:1,n:'Du',j:CHARS[ch].j,str:ch==='soldat'?9:ch==='elektro'?3:6,sec:null,look:[1,1,ch,0],shirt:CHARS[ch].c}));
  refresh();demo=false;over=false;W=null;fx=[];floats=[];queue=[];
  cam.z=fitZ();cam.x=WW/2;cam.y=20;
  save();
}
const maxEnergy=()=>CONFIG.energy+(META.boons.kraft||0)*4;
function save(){if(!S||demo||W||seq||over)return;S.pid=pid;store.set('bz_slot'+S.slot,S)}
function load(slot){const d=store.get('bz_slot'+slot);if(!d)return false;S=d;pid=d.pid||99;demo=false;over=false;W=null;seq=null;fx=[];floats=[];queue=[];refresh();migrate();cam.z=fitZ();cam.x=WW/2;cam.y=20;return true}

/* ===== Abgeleitete Werte ===== */
let X={}; // Cache, wird von refresh() gefüllt
const has=t=>!!(S.tech[t]);
const lvlOf=t=>X.lv[t]||0, sf=k=>S.surf[k]&&(S.surf[k].hp===undefined||S.surf[k].hp>0)?S.surf[k].l:0;
const rooms=()=>X.rooms;
const alive=()=>S.ppl.filter(p=>p.hp>0), home=()=>S.ppl.filter(p=>p.hp>0&&!p.away);
function runLen(q){let n=1;for(let c=q.c-1;c>=0;c--){const x=cell(c,q.r);if(x.o&&x.o.t===q.o.t)n++;else break}for(let c=q.c+1;c<COLS;c++){const x=cell(c,q.r);if(x.o&&x.o.t===q.o.t)n++;else break}return n}
function nextTo(q,fn){return NB.some(([a,b])=>{const n=cell(q.c+a,q.r+b);return n&&fn(n)})}
function refresh(){
  const R=S.cells.filter(q=>q.o),lv={};
  for(const q of R)if(q.o.hp>0)lv[q.o.t]=(lv[q.o.t]||0)+q.o.l;
  let cap=CONFIG.capBase+(lv.store||0)*CONFIG.capStore;if(S.tech.s5)cap*=1.5;
  X={rooms:R,lv,cap,foodCap:cap+(lv.cold||0)*120,batCap:(CONFIG.batBase+(lv.battery||0)*CONFIG.batRoom)*(S.tech.e3?1.5:1),beds:(lv.sleep||0)*2,air:CONFIG.airBase+(lv.air||0)*4,
    deep:S.cells.reduce((m,q)=>q.d?Math.max(m,q.r):m,0)};
  power(0);
}
const capOf=k=>k==='money'||k==='crystal'?1e9:k==='food'?X.foodCap:X.cap;
function add(k,n){if(k==='rp'){S.rp+=n;return}if(k==='grenades'||k==='mines'){S.stock[k]+=n;return}S.res[k]=clamp((S.res[k]||0)+n,0,Math.max(capOf(k),n<0?1e9:S.res[k]||0))}
function gain(o){for(const k in o)add(k,o[k])}
const can=c=>Object.keys(c||{}).every(k=>(S.res[k]||0)>=c[k]);
function pay(c){if(!can(c))return false;for(const k in c)S.res[k]-=c[k];return true}
const late=c=>{if(S.phase==='prep'||!c.money)return c;const o={...c,mat:Math.round(c.mat+c.money*.05)};delete o.money;return o}; // nach dem Ausbruch zählt nur noch Material
const costTxt=c=>Object.keys(c||{}).map(k=>{const t=k==='money'?`${c[k]} €`:`${c[k]} ${RES[k]}`;return(S.res[k]||0)<c[k]?`<s>${t}</s>`:t}).join(', ')||'kostenlos';
function roomCost(t,l){let f=l===0?1:Math.pow(1.55,l)*.9;if(S.ch==='elektro'&&ROOMS[t].c==='Energie')f*=.65;if(S.ch==='call')f*=1.12;const o={mat:Math.round(ROOMS[t].t*f)};if(S.phase==='prep')o.money=Math.round(ROOMS[t].m*f/5)*5;else o.mat=Math.round(ROOMS[t].t*f*1.5+ROOMS[t].m*f*.06);if(l>=3)o.crystal=l*2-4;return o}
function surfCost(k){const d=SURF[k],l=d.stock?0:(S.surf[k]?S.surf[k].l:0);let f=Math.pow(1.55,l);if(S.ch==='call')f*=1.12;const o={mat:Math.round(d.t*f)};if(S.phase==='prep')o.money=Math.round(d.m*f/5)*5;else o.mat=Math.round(d.t*f*1.3+d.m*f*.06);if(d.stock&&S.phase!=='prep')o.ammo=6;return o}
const surfMax=k=>S.surf[k]?Math.round(SURF[k].hp*S.surf[k].l*(has('v5')?1.4:1)*(k==='door'?1+lvlOf('lock')*.08:1)):0;
const price=k=>Math.max(1,Math.round(CONFIG.price[k]*(1+S.day*CONFIG.priceRise)*(S.day>=20?1.5:1)*(S.ch==='call'?.8:1)*10)/10);
const daylight=()=>{const h=S.h%24;return h>7&&h<19?Math.sin((h-7)/12*Math.PI):0};
const season=()=>S.day<20?'Herbst':S.day<50?'Winter':S.day<80?'Frühling':'Sommer';
const eff=(p,job)=>(.55+p.lvl*.15)*(.5+p.moral/130)*(p.j===job?1.5:1)*(p.sick?.5:1)*(p.st==='geschickt'?1.1:1);
const staff=q=>S.ppl.filter(p=>p.hp>0&&!p.away&&!p.jail&&p.room===idx(q.c,q.r));

/* ===== Strom ===== */
function genOf(q){
  const t=q.o.t,d=ROOMS[t];if(!d.gen||q.o.off||q.o.hp<=0)return 0;const st=staff(q);let g=d.gen*q.o.l;
  if(t==='bike')g=q.o.l*.5+st.reduce((s,p)=>s+2.2*eff(p,'Graben'),0)*(1+q.o.l*.15);
  if(t==='diesel'&&S.res.fuel<=0)return 0;
  if(t==='bio')g=Math.min(g,1+home().length*1.4);
  if(st.length&&t!=='bike')g*=1.15;
  return g*(1+.12*(runLen(q)-1));
}
function power(dt){
  let gen=0;for(const q of X.rooms)gen+=genOf(q);
  if(sf('solar'))gen+=sf('solar')*3*daylight()*(S.weather==='klar'?1:.4)*(season()==='Winter'?.6:1);
  if(sf('wind'))gen+=sf('wind')*4*S.wind;
  X.grid=S.phase==='prep'?CONFIG.grid:0;gen*=1+(has('e1')?.1:0)+(has('e6')?.25:0);
  gen+=X.grid;const f=has('e2')?.8:1;let avail=dt?gen*dt+S.bat:(S.bat>.5?1e9:gen),used=0;
  const L=X.rooms.filter(q=>ROOMS[q.o.t].use>0).sort((a,b)=>S.prio.indexOf(ROOMS[a.o.t].c)-S.prio.indexOf(ROOMS[b.o.t].c)||a.r-b.r);
  let want=0,dark=0;
  const need=(n,on)=>{want+=n;const e=n*(dt||1);if(on&&avail>=e){avail-=e;used+=e;return true}return false};
  const defFirst=S.prio.indexOf('Verteidigung')<S.prio.indexOf('Leben');
  const defs=()=>{X.pdef=!S.quiet&&need((sf('turret')*.6+sf('efence')*.5+sf('lights')*.3)*f,true)};
  if(defFirst)defs();
  for(const q of L){const o=q.o;if(o.off||o.hp<=0||S.quiet){o.p=0;continue}o.p=need(ROOMS[o.t].use*(1+(o.l-1)*.45)*f,true)?1:0;if(!o.p)dark++}
  if(!defFirst)defs();
  if(dt){S.bat=clamp(S.bat+gen*dt-used,0,X.batCap)}
  X.gen=gen;X.want=want;X.dark=dark;
}
const on=q=>q.o.hp>0&&!q.o.off&&(ROOMS[q.o.t].use>0?!!q.o.p:!S.quiet||q.o.t!=='diesel');
const onLvl=t=>X.rooms.reduce((s,q)=>s+(q.o.t===t&&on(q)?q.o.l:0),0);

/* ===== Meldungen ===== */
const DU={hat:'hast',ist:'bist',wird:'wirst',wurde:'wurdest',kommt:'kommst',steht:'stehst',schleppt:'schleppst',löst:'löst',wirkt:'wirkst',meldet:'meldest',flüstert:'flüsterst',hört:'hörst',bekommt:'bekommst'},gr=t=>String(t).replace(/\bDu ([a-zäöüß]+)/g,(m,v)=>DU[v]?'Du '+DU[v]:m).replace('meldest sich','meldest dich');
function say(t,bad){t=gr(t);S.log.unshift({d:S.day,h:Math.floor(S.h%24),t,b:bad?1:0});if(S.log.length>40)S.log.pop();ticker(t,bad)}
function ach(id){if(demo||META.ach[id])return;META.ach[id]=1;META.pts+=3;saveMeta();toast('Erfolg: '+ACH[id][0]+' (+3 Punkte)');snd('win')}

/* ===== Graben ===== */
const digPower=r=>TOOLS[S.tool].p*(S.ch==='bau'?1.5:S.ch==='arzt'?.8:1)*(has('g1')?1.3:1)*(has('g6')&&r>=20?1.6:1);
const digCost=r=>Math.max(.5,(1+r*.035*LIFTS[S.lift].f));
function dirtFull(){return S.dirt>=CONFIG.dirtCap+S.lift*8}
function hit(q,pw,auto){
  if(q.d||!nearDug(q.c,q.r))return false;
  if(dirtFull()){if(!auto){P.clear();dirtAsk();buzz(30)}return false}
  if(!auto){if(S.energy<digCost(q.r)){toast('Keine Energie mehr. Morgen früh geht es weiter.');return false}S.energy-=digCost(q.r)}
  q.hp-=pw;const L=LAYERS[layerOf(q.r)],x=cx(q.c),y=q.r*CH+CH/2;
  burst(x,y,auto?3:7,L.c[1],70);if(!auto){shake=Math.max(shake,2);snd('dig',layerOf(q.r));buzz(8)}
  if(S.phase==='prep')S.sus=clamp(S.sus+TOOLS[S.tool].noise*.12,0,100);
  if(q.hp<=0)open(q);
  return true;
}
function open(q,quiet){
  q.d=1;q.hp=0;q.m=0;S.dirt+=1;S.stats.dug++;burst(cx(q.c),q.r*CH+CH/2,18,LAYERS[layerOf(q.r)].c[1],120);snd('break');
  const f=q.f;q.f=null;X.deep=Math.max(X.deep,q.r);
  if(S.stats.dug>=30)ach('dig10');if(q.r>=28)ach('deep');
  if(q.r>=28&&!S.flags.knock&&S.cells.some(z=>z.f==='lab')){S.flags.knock=1;ask({t:'Klopfen',x:'Aus der Tiefe kommt ein dumpfes Klopfen. Drei Schläge. Pause. Drei Schläge. Etwas unter dir weiß, dass du gräbst.',o:[{t:'Weitergraben'}]})}
  if(f)found(q,f);
}
function found(q,f){
  const F=FINDS[f],x=cx(q.c),y=q.r*CH+20;
  if(F.r){gain(F.r);float(x,y,F.n+' +'+Object.values(F.r)[0],F.c==='#17130f'?'#e8dcc0':F.c);snd('find');burst(x,y,14,F.c,130);say(`${F.n} gefunden: ${Object.keys(F.r).map(k=>`+${F.r[k]} ${k==='money'?'€':RES[k]}`).join(', ')}`);return}
  const openRow=(n,mark)=>{for(let i=0;i<n;i++)for(const s of[1,-1]){const z=cell(q.c+i*s,q.r);if(z&&!z.f&&z.r===q.r&&Math.abs(z.c-q.c)<n){z.d=1;z.hp=0;z.s=1;z[mark]=1}}};
  if(f==='water'){q.g=1;add('water',25);NB.forEach(([a,b])=>{const n=cell(q.c+a,q.r+b);if(n&&n.o)n.o.hp=Math.max(0,n.o.hp-35)});say('Wassereinbruch! Hier sprudelt Grundwasser. Nachbarräume sind beschädigt, aber Turbine und Filter lohnen sich hier.',1);snd('water');burst(x,y,24,'#5fb4c9',150)}
  if(f==='gas'){const me=S.ppl.find(p=>p.me&&p.hp>0)||home()[0];if(lvlOf('air')){say('Gasblase angebohrt. Der Luftfilter hat sie abgesaugt.');add('fuel',6)}else if(me){me.hp=Math.max(5,me.hp-30);say('Gasblase! Verletzung beim Graben (−30 Gesundheit). Ein Luftfilter hätte geholfen.',1);shake=10;snd('boom')}}
  if(f==='rats'){if(S.pets.katze)say('Rattennest! Die Katze hat sich darum gekümmert.');else{const n=Math.min(8,Math.floor(S.res.food*.3));add('food',-n);say(`Riesenratten fressen ${n} Nahrung.`,1)}}
  if(f==='bomb')bombGame(q);
  if(f==='metro'){openRow(4,'metro');add('mat',45);S.flags.metro=1;ask({t:'Alte U-Bahn',x:'Du brichst in einen vergessenen Tunnel durch. Mehrere Felder sind frei und abgestützt, dazu 45 Material aus den Gleisen. Aber wer weiß, was sonst noch diese Tunnel benutzt.',o:[{t:'Tunnel übernehmen'}]})}
  if(f==='sewer'){openRow(3,'sewer');S.flags.sewer=1;ask({t:'Kanalisation',x:'Ein alter Kanal. Ein geheimer Weg nach draußen: Expeditionen sind ab jetzt sicherer. Gräber finden dich hier allerdings leichter.',o:[{t:'Gut zu wissen'}]})}
  if(f==='ww2'){openRow(2,'ww2');gain({ammo:40,grenades:3});ask({t:'Weltkriegsbunker',x:'Staub, Feldbetten und eine verschlossene Kiste: 40 Munition und 3 Granaten, noch brauchbar.',o:[{t:'Einpacken'}]})}
  if(f==='cave'){openRow(3,'cave');S.flags.cave=1;add('food',20);ask({t:'Tropfsteinhöhle',x:'Leuchtpilze tauchen die Höhle in grünes Licht. +20 Nahrung, und jede Pilzzucht bringt ab jetzt 60 % mehr.',o:[{t:'Wunderschön'}]})}
  if(f==='lab')labEvent(q);
  refresh();
}
function labEvent(q){
  ask({t:'Das versiegelte Labor',x:'Eine Stahltür, Jahrzehnte alt. Dahinter hört das Klopfen auf. An der Wand steht: „PROJEKT NULL. Nicht öffnen. Er schläft nicht.“',o:[
    {t:'Öffnen',s:'Starke Technik, aber etwas ist da drin',f(){S.flags.lab=1;gain({crystal:15,rp:20,med:10});ach('lab');setTimeout(()=>{startWave({zero:q});},300);return'Akten, Proben, Kristalle. Der Ausbruch war kein Unfall: Jemand hat Patient Null hier unten vergessen. Das Heilmittel ist jetzt viel leichter zu entwickeln. Dann bewegt sich etwas im Dunkeln.'}},
    {t:'Zuschweißen',s:'Sicher ist sicher',f(){S.flags.sealed=1;gain({mat:30});q.o=null;return'Du schweißt die Tür zu. Das Klopfen beginnt wieder. Leiser.'}}]});
}
function blast(q){
  const rad=has('g5')?2:1;S.charges--;shake=16;snd('boom');buzz(80);
  for(const z of S.cells)if(!z.d&&Math.abs(z.c-q.c)+Math.abs(z.r-q.r)<=rad){z.hp-=40;if(z.hp<=0)open(z);burst(cx(z.c),z.r*CH+30,6,'#e8a04a',160)}
  if(S.phase==='prep')S.sus=clamp(S.sus+6,0,100);refresh();
}
function autodig(){ // Bewohner mit Grabauftrag und Roboter
  let pw=S.ppl.filter(p=>p.hp>0&&!p.away&&p.job==='dig').reduce((s,p)=>s+1.3*eff(p,'Graben'),0);if(has('g4'))pw+=2;
  if(!pw)return;const m=S.cells.filter(q=>q.m&&!q.d&&nearDug(q.c,q.r)).sort((a,b)=>a.r-b.r)[0];
  if(m)hit(m,pw*digPower(m.r)*.6,true);
}
function collapse(){
  const p=(has('g2')?.004:.02);
  for(const q of S.cells){if(!q.d||q.o||q.s)continue;let n=1;for(const s of[1,-1])for(let c=q.c+s;c>=0&&c<COLS;c+=s){const z=cell(c,q.r);if(z.d&&!z.o&&!z.s)n++;else break}
    if(n>=3&&chance(p*(n-2))){q.d=0;q.hp=Math.ceil(LAYERS[layerOf(q.r)].hp*.6);shake=12;snd('boom');burst(cx(q.c),q.r*CH+20,22,'#8a6a4c',130);
      const v=home().find(z=>z.at===idx(q.c,q.r));if(v){v.hp=Math.max(1,v.hp-35);v.at=4;v.x=cx(4);v.y=fy(0)}
      say(`Einsturz auf Ebene ${q.r+1}! Breite Gänge brauchen Stützbalken oder Räume.`,1);refresh();return}}
}

/* ===== Stundentakt ===== */
function hourTick(){
  autoAssign();
  const D=CONFIG.diff[S.diff],R=X.rooms,ppl=home();
  power(1);
  let noise=TOOLS[S.tool].noise,mor=0,calm=0;
  for(const q of R){
    const o=q.o,d=ROOMS[o.t];if(o.hp<=0||o.off)continue;const st=staff(q),live=on(q);
    if(d.noise&&live)noise+=d.noise*(1+.3*(o.l-1));
    if(o.t==='diesel'&&!S.quiet)add('fuel',-.14*o.l);
    if(o.t==='reactor'&&!st.length&&chance(.004)){o.hp=0;shake=20;snd('boom');say('Kernschmelze! Der Reaktor ist zerstört, alle sind verstrahlt.',1);home().forEach(p=>p.hp-=35);continue}
    for(const p of st){p.xp+=1+lvlOf('train')*.25;if(p.xp>45*p.lvl&&p.lvl<5){p.xp=0;p.lvl++;toast(`${p.n} ist jetzt Stufe ${p.lvl}`)}}
    if(!live)continue;
    if(d.moral)mor+=d.moral*(1+.4*(o.l-1));if(d.calm)calm+=d.calm*(1+.4*(o.l-1));
    if(d.out){let m=o.l*(1+.12*(runLen(q)-1));const e=st.reduce((s,p)=>s+eff(p,d.job),0);m*=d.needs?(st.length?.4+e*.7:0):1+e*.55;
      if(o.t==='filter'&&(q.g||nextTo(q,n=>n.g)))m*=2;
      if(d.out.food){if(has('s2'))m*=1.3;if(has('s6'))m*=1.5;if(o.t==='shroom'&&S.flags.cave)m*=1.6;if(nextTo(q,n=>n.o&&n.o.t==='kitchen'))m*=1.15}
      for(const k in d.out)add(k,d.out[k]*m)}
  }
  S.noise=S.quiet?0:noise;add('rp',.05);
  const decoN=Object.keys(S.deco).length;mor+=decoN*2+(S.pets.hund?4:0)+(S.pets.katze?2:0);
  const kit=Math.min(.5,onLvl('kitchen')*.09),eat=CONFIG.eat*D.eat*(1-kit)*(has('s1')?.85:1),drk=CONFIG.drink*D.eat*(has('s3')?.75:1),night=S.h>=22,air=X.air-ppl.length;
  let beds=X.beds;
  for(const p of ppl){
    const e=eat*(p.wk==='verfressen'?1.4:1);
    if(S.res.food>=e){add('food',-e);p.food=Math.min(100,p.food+7)}else p.food=Math.max(0,p.food-4);
    if(S.res.water>=drk){add('water',-drk);p.water=Math.min(100,p.water+8)}else p.water=Math.max(0,p.water-6);
    if(night){const b=beds-->0;p.sleep=clamp(p.sleep+(b?13:8),0,100)}else p.sleep=clamp(p.sleep-(p.wk==='Langschläfer'?5:4),0,100);
    let dh=0;if(p.food<=0)dh-=2.5;if(p.water<=0)dh-=4;if(p.sick){dh-=(p.wk==='kränklich'?1.4:.9)*(S.phase==='prep'&&p.hp<35?0:1);if(chance(.02)){p.sick=0;toast(p.n+' ist wieder gesund')}}if(S.phase==='after'&&air<0){dh-=.8;p.calm-=1}
    if(!dh&&p.food>40&&p.water>40)dh+=.5+lvlOf('gym')*.15;
    const mb=onLvl('medbay');if(mb&&(p.sick||p.hp<70)&&S.res.med>=.12){add('med',-.12);dh+=2.2*Math.min(3,mb)*(S.ch==='arzt'?2:1);if(p.sick&&chance(.12*mb)){p.sick=0;toast(p.n+' ist wieder gesund')}}
    p.hp=clamp(p.hp+dh,0,100);
    const tm=clamp(46+mor*1.5+(p.food<30?-25:0)+(p.water<30?-25:0)+(p.sleep<30?-15:0)+(X.dark>2?-8:0)+(p.st==='humorvoll'?6:0)-(p.grief||0),0,100);
    p.moral+=clamp(tm-p.moral,-1.6,1.2);if(p.grief)p.grief=Math.max(0,p.grief-.3-lvlOf('chapel')*.2);
    p.calm=clamp(p.calm+.35+calm*.12-(S.phase==='after'?.35:0)-(p.wk==='ängstlich'?.15:0),0,100);
    if(p.hp<=0)die(p,p.sick?'einer Krankheit':'Hunger, Durst oder Erschöpfung');
    else if(p.bite){p.bite-=1/24;if(p.bite<=0)turn(p)}
  }
  if(!lvlOf('cold')&&S.res.food>60)add('food',-S.res.food*.0008);
  if(S.h<21)autodig();collapse();expTick();
  const w=staffOf('work');if(w&&chance(.5))repairOne(.06);
  if(S.ppl.length>=10)ach('crew');if(R.length>=10)ach('room10');
  if(S.stats.kills>=100)ach('kill100');if(S.stats.kills>=500)ach('kill500');
  if(!alive().length)gameOver();
}
const staffOf=t=>X.rooms.filter(q=>q.o.t===t).reduce((s,q)=>s+staff(q).length,0);
function repairOne(f){for(const k in S.surf){const s=S.surf[k];if(s.hp!==undefined&&s.hp<surfMax(k)&&S.res.mat>=1){s.hp=Math.min(surfMax(k),s.hp+surfMax(k)*f);add('mat',-1);return}}
  const q=X.rooms.find(q=>q.o.hp<100);if(q&&S.res.mat>=1){q.o.hp=Math.min(100,q.o.hp+12);add('mat',-1);refresh()}}
function die(p,why){
  p.hp=0;S.stats.lost++;S.ppl=S.ppl.filter(z=>z!==p);say(`${p.n} ${p.me?'bist':'ist'} gestorben: ${why}.`,1);snd('death');
  for(const z of S.ppl){const r=relOf(p,z);z.moral=clamp(z.moral-(r>50?28:10),0,100);z.grief=r>50?25:8}
  if(p.me&&S.ppl.length)ask({t:'Du bist tot',x:`${S.ppl[0].n} übernimmt das Kommando. Der Bunker lebt weiter, solange noch jemand atmet.`,o:[{t:'Weiterkämpfen'}]});
}
function turn(p){const v=home().filter(z=>z!==p);S.ppl=S.ppl.filter(z=>z!==p);S.stats.lost++;let t=p.me?'Der Biss war tiefer, als du zugegeben hast. In der Nacht hast du dich verwandelt.':`${p.n} hatte einen Biss verheimlicht und hat sich in der Nacht verwandelt.`;if(v.length){const z=pick(v);z.hp=Math.max(1,z.hp-45);t+=` ${z.n} wurde schwer verletzt, bevor es vorbei war.`;v.forEach(a=>{a.calm=clamp(a.calm-25,0,100);a.moral=clamp(a.moral-10,0,100)})}
  ask({t:'Verwandelt',x:t,o:[{t:'Nie wieder ohne Schleuse'}]});if(!alive().length)gameOver()}
const relKey=(a,b)=>a.id<b.id?a.id+'-'+b.id:b.id+'-'+a.id, relOf=(a,b)=>S.rel[relKey(a,b)]||0;

function newDay(){
  S.day++;S.energy=maxEnergy();S.quiet=0;S.cands=null;S.flags.horn=0;S.flags.evac=0;
  const se=season();S.weather=pick(se==='Winter'?['Schnee','Schnee','Nebel','klar']:['klar','klar','Regen','Nebel','Sturm']);S.wind=S.weather==='Sturm'?1:S.weather==='Nebel'?.15:rnd(.3,.8);
  if(S.weather==='Sturm'&&S.surf.solar&&chance(.25)){S.surf.solar.l--;if(!S.surf.solar.l)delete S.surf.solar;say('Der Sturm hat Solarmodule beschädigt.',1)}
  if(S.phase==='prep'){S.sus=clamp(S.sus-3*(1+(META.boons.ruhe||0)*.35),0,100);const nn=home().length*3;if(S.res.food<nn)say('Die Nahrung reicht keinen Tag mehr!',1);if(S.res.water<nn)say('Das Wasser reicht keinen Tag mehr!',1);const n=NEWS.filter(z=>z[0]===S.day)[0];if(n)say(n[1]);if(S.day===20)toast('Panik in der Stadt: Preise steigen stark!')}
  // Beziehungen
  const h=home();if(h.length>1){const a=pick(h),b=pick(h.filter(z=>z!==a)),k=relKey(a,b);const o=S.rel[k]||0;S.rel[k]=clamp(o+ri(-8,14)+lvlOf('common')*3-(a.wk==='streitsüchtig'?12:0),-100,100);
    if(o<60&&S.rel[k]>=60){say(`${a.n} und ${b.n} sind sich sehr nah gekommen.`);a.moral+=10;b.moral+=10}
    if(o>-50&&S.rel[k]<=-50)queue.push(EV.quarrel(a,b))}
  // Krankheit
  if(h.length&&chance(.05*(lvlOf('bath')?.5:1)*(1+h.length*.08)*(S.phase==='after'?1.4:.6))){const p=pick(h);if(!p.sick){p.sick=1;say(`${p.n} hat Fieber. Eine Krankenstation hilft.`,1)}}
  if(h.some(p=>p.sick)&&!lvlOf('air')&&chance(.3)){const p=pick(h);p.sick=1}
  // Verräter
  const tr=h.find(p=>p.sec==='verrat');if(tr&&S.day>10&&!tr.jail&&chance(.4)){const k=pick(['food','water','mat','ammo']),n=Math.floor(Math.min(S.res[k]*.15,20));if(n>2){add(k,-n);const o=pick(h.filter(z=>z!==tr&&!z.me));const names=lvlOf('watch')||!o?tr.n:chance(.5)?`${tr.n} oder ${o.n}`:`${o.n} oder ${tr.n}`;say(`${n} ${RES[k]} fehlen! Verdächtig: ${names}.`,1)}}
  // Geheimnisse
  const se2=h.find(p=>p.moral>72&&(p.sec==='schatz'||p.sec==='talent')&&chance(.25));if(se2){if(se2.sec==='schatz'){add('mat',30);S.res.money+=300;say(`${se2.n} vertraut dir und verrät ein Versteck: +30 Material, +300 €.`)}else{se2.lvl=Math.min(5,se2.lvl+1);say(`${se2.n} zeigt ein verborgenes Talent und steigt eine Stufe auf.`)}se2.sec=null}
  if(S.phase==='after'){S.stats.nights++;if(S.day>=40)ach('d40');if(S.day>=CONFIG.surviveGoal)ach('d60');if(S.day===CONFIG.surviveGoal&&!S.won)win('Tag 60','Du hast überlebt, was niemand überleben sollte. Dein Bunker ist zur Legende geworden, und im Funk nennt man euch „die Letzten“.')}
  S.res.crystal=Math.floor(S.res.crystal);
  refresh();save();
}

/* ===== Hauptsimulation ===== */
let hAcc=0,saveT=0;
function sim(dt){
  if(seq){seqTick(dt);return}
  movePeople(dt);
  if(W){waveTick(dt);return}
  const o=Math.floor(S.h);S.h+=dt/CONFIG.hourSec;
  if(Math.floor(S.h)!==o){
    hourTick();if(over)return;
    const h=Math.floor(S.h);
    if(S.phase==='prep'&&S.day>=S.outbreak&&h>=19){startOutbreak();return}
    if(h===9||h===13||h===17)rollEvent(h);
    if(S.phase==='after'&&h===20&&!S.flags.warn){S.flags.warn=1;const n=S.day-S.outbreak;toast(n%10===0&&n?'Heute Nacht: ein Koloss!':n%5===0&&n?'Heute Nacht: große Horde!':'Es wird dunkel. Macht euch bereit.')}
    if(S.phase==='after'&&h===22){S.flags.warn=0;nightfall();return}
    if(S.h>=30){S.h=6;newDay()}
    uiHour();
  }
  saveT+=dt;if(saveT>6){saveT=0;save()}
}
function skipNight(){while(S.h<30&&!over){S.h=Math.floor(S.h)+1;hourTick()}if(over)return;S.h=6;newDay();uiHour()}

function targetCell(p){
  if(W&&!W.zeroOnly){if(p.job==='guard')return -2;const q=X.rooms.find(q=>q.o.t==='panic'&&q.o.hp>0);if(q)return idx(q.c,q.r)}
  if(p.jail){const q=X.rooms.find(q=>q.o.t==='jail');if(q)return idx(q.c,q.r)}
  if(S.h>=22||S.h<6.5){const b=X.rooms.filter(q=>q.o.t==='sleep');if(b.length){const q=b[p.id%b.length];return idx(q.c,q.r)}}
  if(p.room!==null&&S.cells[p.room].o)return p.room;
  if(p.job==='dig'){const m=S.cells.find(q=>q.m&&!q.d&&nearDug(q.c,q.r));if(m){const n=NB.map(([a,b])=>cell(m.c+a,m.r+b)).find(n=>n&&n.d);if(n)return idx(n.c,n.r)}}
  if(p.job==='guard')return 4;
  if(!p.wt||clock>p.wt){p.wt=clock+rnd(5,12);const c=X.rooms.filter(q=>['common','bar','kitchen','cinema','library'].includes(q.o.t)&&!q.o.off);const q=c.length?pick(c):pick(S.cells.filter(q=>q.d));p.wd=idx(q.c,q.r)}
  return p.wd;
}
function movePeople(dt){
  for(const p of S.ppl){
    if(p.away||p.drag)continue;let t=targetCell(p);const v=58*dt;p.walk=0;
    if(p.up||t===-2){ // Wache oben am Haus
      const gx=t===-2?(p.id%2?250:398):cx(4),gy=t===-2?-96:fy(0);
      if(t===-2)p.up=1;
      if(!moveTo(p,gx,gy,v*1.6)&&t!==-2){p.up=0;p.at=4}continue}
    if(!S.cells[p.at]||!S.cells[p.at].d){p.at=4;p.x=cx(4);p.y=fy(0)}
    if(t==null||t<0||!S.cells[t].d)t=4;
    if(p.at!==t&&!p.nx){if(p.fT!==t||p.fV!==S.stats.dug){p.fT=t;p.fV=S.stats.dug;p.fD=flow([t])}const n=step(p.fD,p.at);if(n!==p.at)p.nx=n+1}
    const off=((p.id*37)%5-2)*9;
    if(p.nx){const q=S.cells[p.nx-1],a=S.cells[p.at];const tx=q.r!==a.r?cx(a.c):cx(q.c),busy=q.r!==a.r&&Math.abs(p.x-tx)>1;
      if(!(busy?moveTo(p,tx,p.y,v):moveTo(p,tx,fy(q.r),v))&&!busy){p.at=p.nx-1;p.nx=0}}
    else moveTo(p,cx(S.cells[p.at].c)+off,fy(S.cells[p.at].r),v*.6);
  }
}
function moveTo(p,x,y,v){const dx=x-p.x,dy=y-p.y,d=Math.hypot(dx,dy);if(d<=v||d<.5){p.x=x;p.y=y;return false}p.x+=dx/d*v;p.y+=dy/d*v;p.dir=dx>0?1:dx<0?-1:p.dir;p.walk=1;p.ph+=v*.14;return true}
