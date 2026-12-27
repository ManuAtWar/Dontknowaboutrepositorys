/* ===== Tutorial, Ziele, Tipps, Automatik ===== */
/* Schritt: Text, erledigt?, was im Menü oder in der Welt markiert wird */
const STEPS=[
  {t:()=>'Tippe auf das leuchtende Feld und grabe. Gedrückt halten geht auch.',ok:()=>cell(4,1).d,w:[4,1]},
  {t:()=>'Da unten glitzert etwas. Grabe weiter!',ok:()=>cell(4,2).d,w:[4,2]},
  {t:()=>placing?'Tippe auf ein leuchtendes Feld.':sheet==='build'?'Wähle den Schlafraum.':'Jetzt dein erster Raum. Öffne „Bauen“.',ok:()=>X.rooms.length>0,p:()=>placing?null:sheet==='build'?'[data-a="room:sleep"]':'[data-a="tab:build"]',pre(){const c=roomCost('sleep',0);for(const k in c)S.res[k]=Math.max(S.res[k],c[k])}},
  {t:()=>sheet==='map'?'Tippe auf „Arbeiten gehen“. Das kostet Energie und bringt Geld.':'Du brauchst Geld. Öffne „Stadt“.',ok:()=>S.flags.job,p:()=>sheet==='map'?(mTab==='work'?'[data-a="work"]':'[data-a="mt:work"]'):'[data-a="tab:map"]',pre(){S.energy=Math.max(S.energy,CONFIG.workEnergy)}},
  {t:()=>sheet!=='map'?'Öffne „Stadt“, um einzukaufen.':mTab==='shop'?'Kaufe 10 Nahrung. Preise steigen jeden Tag.':'Wechsle zu „Einkaufen“.',ok:()=>S.flags.shop,p:()=>sheet!=='map'?'[data-a="tab:map"]':mTab==='shop'?'[data-a="buy:food:10"]':'[data-a="mt:shop"]',pre(){S.res.money=Math.max(S.res.money,60)}},
  {t:()=>sheet?'Schließe das Menü.':'Energie verbraucht? Dann beende den Tag. Am Morgen ist sie wieder voll.',ok:()=>S.day>1,p:()=>sheet?'#sheet header button':'#skip'}];
const tutOn=()=>S&&!demo&&S.tut<STEPS.length;
const foodRooms=['hydro','shroom','coop','insect'],hasRoom=(...t)=>X.rooms.some(q=>t.includes(q.o.t)),ownPower=()=>X.gen-(X.grid||0);
/* Ziele: Text, erledigt?, Belohnung, wohin der Tipp führt */
const GOALS=[
  ['Baue einen Wasserfilter',()=>hasRoom('filter'),{money:80},'b:Versorgung'],
  ['Baue eine Nahrungsquelle, z. B. eine Pilzzucht',()=>hasRoom(...foodRooms),{money:80},'b:Versorgung'],
  ['Besorge dir eine Spitzhacke',()=>S.tool>0,{mat:20},'dig'],
  ['Überzeuge jemanden, mitzukommen',()=>S.ppl.length>1,{food:15,water:15},'m:folk'],
  ['Baue eine eigene Stromquelle',()=>ownPower()>.4,{money:120},'b:Energie'],
  ['Verstärke die Panzertür auf Stufe 2',()=>S.surf.door&&S.surf.door.l>1,{ammo:20},'b:Verteidigung'],
  ['Baue ein Forschungslabor',()=>hasRoom('lab'),{rp:5},'b:Technik'],
  ['Stelle einen Zaun oder eine Mauer auf',()=>!!(S.surf.fence||S.surf.wall),{mat:25},'b:Verteidigung'],
  ['Sammle 60 Munition',()=>S.res.ammo>=60||S.phase==='after',{med:4},'m:black'],
  ['Lagere je 80 Nahrung und Wasser',()=>S.res.food>=80&&S.res.water>=80||S.phase==='after',{fuel:10},'m:shop'],
  ['Überstehe den Ausbruch',()=>S.phase==='after'&&night()>=1,{mat:40,ammo:20},null],
  ['Baue eine Krankenstation',()=>hasRoom('medbay'),{med:6},'b:Leben'],
  ['Schicke eine Expedition los',()=>S.exps.length>0||S.flags.expd,{ammo:20},'m:exp'],
  ['Baue einen Geschützturm (Forschung: Automatik)',()=>!!S.surf.turret,{ammo:40},'tech'],
  ['Überlebe die große Horde in Nacht 5',()=>S.phase==='after'&&night()>=6,{mat:60,crystal:3},null],
  ['Grabe bis Ebene 20',()=>X.deep>=19,{crystal:6},'dig'],
  ['Besiege einen Koloss',()=>S.stats.boss>0,{mat:80,med:6},null],
  ['Überlebe bis Tag 60, heile das Virus oder rufe die Evakuierung',()=>S.won,{crystal:10},'tech']];
const rewTxt=r=>Object.keys(r).map(k=>k==='money'?`+${r[k]} €`:`+${r[k]} ${k==='rp'?'Forschung':RES[k]}`).join(', ');
function migrate(){ // ältere Spielstände
  if(S.goal===undefined){S.tut=S.tut>=4||S.day>1?99:Math.min(S.tut,3);S.goal=0;while(S.goal<GOALS.length&&GOALS[S.goal][1]())S.goal++;S.tips={};S.auto=1;S.ppl.forEach(p=>{if(p.room!==null||p.job)p.man=1})}}
let pulseEl=null,gT=0,goalKey='';
function guide(dt){
  gT-=dt;if(gT>0)return;gT=.2;let sel=null,txt='',sub='',act='';
  if(tutOn()){let s=STEPS[S.tut];if(s.pre)s.pre();
    if(s.ok()){S.tut++;snd('find');if(S.tut>=STEPS.length){S.tut=99;S.res.money+=100;ask({t:'Gut gemacht!',x:'Das war der Ablauf: graben, bauen, arbeiten, einkaufen, Tag beenden. Oben steht ab jetzt immer dein nächstes Ziel mit Belohnung. Vor dem Ausbruch brauchst du vor allem Wasser, Nahrung, eigenen Strom und eine starke Tür. (+100 €)',o:[{t:'Los geht’s'}]})}save();gT=0;return}
    txt=s.t();sub=`Schritt ${S.tut+1} von ${STEPS.length}`;act='x';if(s.p)sel=s.p();
  }else if(S.goal<GOALS.length){const g=GOALS[S.goal];if(!modal&&!W&&!seq&&g[1]()){gain(g[2]);S.goal++;snd('win');toast(`Ziel erreicht! ${rewTxt(g[2])}`);uiHour();return}txt=g[0];sub='Belohnung: '+rewTxt(g[2]);act=g[3]||''}
  const e=$('#goal'),hide=!txt||!!W||!!seq||(sheet&&!tutOn());e.hidden=hide;const k=txt+sub;
  if(k!==goalKey){goalKey=k;e.innerHTML=act==='x'?`<div><b>${txt}</b><small>${sub}</small></div>${btn('tutskip','Überspringen')}`:`<button data-a="goalgo" class="gl" ${act?'':'disabled'}><b>${txt}</b><small>${sub}</small></button>`}
  e.classList.toggle('tut',tutOn());
  const n=sel&&!modal?document.querySelector(sel):null;if(n!==pulseEl){if(pulseEl)pulseEl.classList.remove('pulse');pulseEl=n;if(n){n.classList.add('pulse');if(n.closest('.in'))n.scrollIntoView({block:'nearest'})}}
}
/* Einmalige Erklärungen, genau wenn sie wichtig werden */
const TIPS={
  crew:['Dein Bunker wächst','Neue Bewohner suchen sich ihre Aufgabe selbst. Willst du selbst bestimmen, ziehe sie einfach in einen Raum.',()=>S.ppl.length>1],
  sus:['Die Nachbarn schauen','Lärm, Erdhaufen und Großeinkäufe machen dich verdächtig. Ab 50 kommt die Polizei. Der Verdacht sinkt jeden Tag von allein.',()=>S.phase==='prep'&&S.sus>=30],
  dark:['Zu wenig Strom','Räume mit rotem Licht laufen nicht. Baue eine Stromquelle oder eine Batterie. Unter „Mehr“, „Vorräte und Strom“ legst du fest, was zuerst abgeschaltet wird.',()=>X.dark>0],
  sick:['Jemand ist krank','Tippe die Person an und wähle „Behandeln“. Eine Krankenstation heilt von allein.',()=>S.ppl.some(p=>p.sick)],
  rp:['Forschung bereit','Du hast genug Punkte für eine Verbesserung. Du findest sie unter „Mehr“, „Forschung“.',()=>S.rp>=4&&!Object.keys(S.tech).length],
  soon:['Noch fünf Tage','Beim Ausbruch fällt das Stadtnetz aus. Prüfe jetzt: eigene Stromquelle, Panzertür, Munition, Betten.',()=>S.phase==='prep'&&S.day>=25],
  quiet:['Der stille Modus','Links neben dem Tempo-Knopf erscheint abends ein Lautsprecher. Er schaltet alles ab. Dann zieht die Horde vielleicht vorbei, außer in jeder fünften Nacht.',()=>S.phase==='after'&&night()>=1&&S.h>=17]};
function tips(){if(tutOn()||modal||W||seq)return;for(const k in TIPS)if(!S.tips[k]&&TIPS[k][2]()){S.tips[k]=1;ask({t:TIPS[k][0],x:TIPS[k][1],o:[{t:'Verstanden'}]});return}}
/* Automatische Aufgaben */
function autoAssign(){
  if(!S.auto||W)return;let L=S.ppl.filter(p=>!p.away&&!p.jail&&!p.man);if(!L.length)return;const sc=(p,j)=>p.lvl+(p.j===j?6:0)-p.id*.001,take=(j,f)=>{const p=L.sort((a,b)=>(f||(x=>sc(x,j)))(b)-(f||(x=>sc(x,j)))(a))[0];L=L.filter(z=>z!==p);return p};
  if(S.phase==='after'){let g=Math.max(1,Math.ceil(home().length/3))-S.ppl.filter(p=>p.man&&p.job==='guard').length;while(g-->0&&L.length){const p=take('',x=>x.str+x.lvl*2+(x.j==='Kampf'?5:0)-x.id*.001);p.job='guard';p.room=null}}
  const O=S.res.water<S.res.food?['filter','hydro']:['hydro','filter'];O.push('work','lab','bike','coop','shroom','armory','medbay','diesel','kitchen','reactor');
  for(const t of O)for(const q of X.rooms.filter(q=>q.o.t===t&&q.o.hp>0&&!q.o.off)){if(!L.length)return;if(staff(q).some(p=>p.man))continue;const p=take(ROOMS[t].job);p.room=idx(q.c,q.r);p.job=null}
  for(const p of L){p.room=null;p.job=S.cells.some(q=>q.m)?'dig':null}
}
/* Bauempfehlungen mit Begründung */
function advice(){
  const n=S.ppl.length,a=[],f=(t,w)=>{if(!ROOMS[t].need||has(ROOMS[t].need))a.push([t,w])};
  if(X.beds<n)f('sleep','Nicht alle haben ein Bett');
  if(!hasRoom('filter'))f('filter','Wasser, das nachkommt');
  if(!hasRoom(...foodRooms))f('shroom','Nahrung ganz ohne Strom');
  if(X.air<n)f('air','Die Luft reicht nicht für alle');
  if(ownPower()<X.want){if(!hasRoom('bike'))f('bike','Günstiger eigener Strom');else f('diesel','Mehr Strom nötig')}
  if(!hasRoom('lab'))f('lab','Schaltet Verbesserungen frei');
  if(S.ppl.some(p=>p.sick||p.hp<60)&&!hasRoom('medbay'))f('medbay','Jemand braucht Hilfe');
  if(!hasRoom('hydro')&&hasRoom('shroom'))f('hydro','Viel mehr Nahrung');if(!hasRoom('store'))f('store','Mehr Platz für Vorräte');if(!hasRoom('battery'))f('battery','Strom für die Nacht');if(!hasRoom('work'))f('work','Material auch nach dem Ausbruch');if(!hasRoom('armory'))f('armory','Eigene Munition');if(!hasRoom('radio'))f('radio','Genauer Ausbruchstag');if(!hasRoom('medbay'))f('medbay','Heilt Kranke und Verletzte');if(!hasRoom('common'))f('common','Bessere Stimmung');
  if(!a.length)f('hydro','Mehr Nahrung');return a.filter((x,i)=>a.findIndex(y=>y[0]===x[0])===i).slice(0,5);
}
function dirtAsk(){const P=S.phase==='prep';ask({t:'Wohin mit der Erde?',x:'Der Haufen neben dem Haus ist voll. Er muss weg, bevor du weitergräbst.',o:[
  {t:'Im Garten verteilen',s:P?'Gratis, aber +7 Verdacht':'3 Energie',f(){A.dump('garden')}},{t:'Wegfahren',s:P?'25 €, 5 Energie':'2 Treibstoff',c:P?{money:25}:{fuel:2},f(){add(P?'money':'fuel',P?25:2);A.dump('truck')}},{t:'In Sandsäcke füllen',s:'5 Material, stärkt Tür und Mauer',c:{mat:5},f(){add('mat',5);A.dump('bags')}}]})}
