/* ===== Symbole ===== */
const IC={energy:'M13 2 5 14h6l-1 8 8-12h-6z',money:'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM15 8.5a4.5 4.5 0 1 0 0 7M7 11h6M7 13.5h5',mat:'M3 8l9-4 9 4v8l-9 4-9-4zM3 8l9 4 9-4M12 12v8',food:'M7 3v7a2 2 0 0 0 4 0V3M9 12v9M17 3c-3 2-3 8 0 9v9',water:'M12 3c4 5 6 8 6 11a6 6 0 0 1-12 0c0-3 2-6 6-11z',power:'M4 8h14v9H4zM18 11h2v3h-2M8 10v5M12 10v5',ammo:'M8 21V10c0-3 1-5 2.5-7C12 5 13 7 13 10v11zM8 17h5M16 21v-9c0-2 .6-3 1.5-4 .9 1 1.5 2 1.5 4v9z',med:'M4 7h16v13H4zM9 7V4h6v3M12 10v7M8.5 13.5h7',fuel:'M5 21V4h9v17zM5 10h9M14 8h3l2 3v7a1.5 1.5 0 0 1-3 0v-4h-2',crystal:'M12 3l6 7-6 11-6-11zM6 10h12M12 3v18',
 dig:'M14 4l6 6M17 7 8 16M4 20c0-4 2-6 4-6l2 2c0 2-2 4-6 4z',build:'M3 21V10l9-6 9 6v11zM9 21v-6h6v6',people:'M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8zM2 21c0-5 3-7 7-7s7 2 7 7M16 4a4 4 0 0 1 0 7M18 14c3 1 4 3 4 7',tech:'M9 3h6M10 3v6L4 19a1.5 1.5 0 0 0 1.5 2h13a1.5 1.5 0 0 0 1.5-2L14 9V3M7 15h10',map:'M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2zM9 4v14M15 6v14',
 menu:'M4 7h16M4 12h16M4 17h16',pause:'M8 5v14M16 5v14',play:'M7 5l11 7-11 7z',fast:'M4 6l8 6-8 6zM12 6l8 6-8 6z',moon:'M20 14A8 8 0 1 1 10 4a7 7 0 0 0 10 10z',quiet:'M4 9v6h4l5 4V5L8 9zM16 9l5 6M21 9l-5 6',x:'M6 6l12 12M18 6 6 18',up:'M12 19V5M6 11l6-6 6 6',gren:'M12 21a6 6 0 1 0 0-12 6 6 0 0 0 0 12zM10 9V5h4v4M14 5l4 2',mine:'M4 17h16M6 17a6 6 0 0 1 12 0M12 11V7M8 8l1.5 3M16 8l-1.5 3',lock:'M6 11h12v10H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3'};
const ico=k=>`<svg viewBox="0 0 24 24" aria-hidden="true"><path d="${IC[k]}"/></svg>`;
const roomPic=(t,l=1)=>{const k='u'+t+l;return rcache[k]||(rcache[k]=roomImg(t,l,false,false).toDataURL())};
const faces={};function face(p){const k=p.id+'|'+p.look+(p.shirt||'')+(p.sick?1:0);if(faces[k])return faces[k];const[c,g]=mkC(44,44,2);Rr(g,0,0,44,44,'#4b3426',8);human(g,21,74,1.75,{skin:p.sick?'#c3cf96':SKIN[p.look[0]],hair:HAIR[p.look[1]],shirt:p.shirt||SHIRT[p.look[2]],long:p.look[3]>0,ph:0});return faces[k]=c.toDataURL()}

/* ===== Sheet ===== */
let sheet=null,sArg=null,bCat='Leben',ff=0,expSel=null,markMode=false;
const btn=(a,t,o={})=>`<button data-a="${a}" ${o.off?'disabled':''} class="${o.c||''}">${t}</button>`;
function openSheet(k,arg){sheet=k;sArg=arg===undefined?null:arg;placing=null;assigning=null;bombMode=false;$('#sheet').scrollTop=0;renderSheet();snd('ui')}
function closeSheet(){sheet=null;sArg=null;renderSheet()}
function renderSheet(){
  const e=$('#sheet');document.querySelectorAll('#tabs button').forEach(b=>b.classList.toggle('on',b.dataset.a==='tab:'+sheet));
  e.hidden=!sheet;if(!sheet){uiMode();return}
  const [t,h]=SHEETS[sheet]();const st=e.querySelector('.in')?e.querySelector('.in').scrollTop:0,same=e.dataset.k===sheet+sArg+bCat;e.dataset.k=sheet+sArg+bCat;
  e.innerHTML=`<header><h2>${t}</h2><button data-a="close" class="sq" aria-label="Schließen">${ico('x')}</button></header><div class="in">${h}</div>`;if(same)e.querySelector('.in').scrollTop=st;uiMode();
}
const bar=(v,c,t)=>`<span class="bar" title="${t}"><i style="width:${clamp(v,0,100)}%;background:${c}"></i></span>`;
const SHEETS={
  dig(){
    const T=TOOLS[S.tool+1],L=LIFTS[S.lift+1],cap=CONFIG.dirtCap+S.lift*8,D=S.phase==='prep';
    return['Graben',`<p class="note">Feld antippen oder gedrückt halten. Halte Gänge schmaler als 3 Felder oder stütze sie ab, sonst stürzen sie ein.</p>
    <div class="row"><b>Aushub ${S.dirt}/${cap}</b>${bar(S.dirt/cap*100,'#c98a4b','Aushub')}</div>
    <div class="g3">${btn('dump:garden',`<b>Garten</b><small>${D?'gratis, +7 Verdacht':'gratis, 3 Energie'}</small>`,{off:!S.dirt})}${btn('dump:truck',`<b>Wegfahren</b><small>${D?'25 €, 5 Energie':'2 Treibstoff'}</small>`,{off:!S.dirt})}${btn('dump:bags',`<b>Sandsäcke</b><small>5 Material, stärkt Mauer und Tür</small>`,{off:!S.dirt})}</div>
    <h3>Werkzeug und Transport</h3>
    <div class="card"><div><b>${TOOLS[S.tool].n}</b><small>Grabkraft ${digPower(0).toFixed(1).replace('.',',')}${T?`. Nächstes: ${T.n} (${T.p}-fach)`:'. Besser geht nicht.'}</small></div>${T?btn('tool',`${ico('up')}<small>${costTxt(T.cost)}</small>`,{off:!can(T.cost),c:'buy'}):''}</div>
    <div class="card"><div><b>${LIFTS[S.lift].n}</b><small>Tiefes Graben kostet weniger Energie, mehr Platz für Aushub${L?`. Nächstes: ${L.n}`:''}</small></div>${L?btn('lift',`${ico('up')}<small>${costTxt(L.cost)}</small>`,{off:!can(L.cost),c:'buy'}):''}</div>
    <h3>Aufträge</h3>
    <div class="g3">${btn('mark',`<b>Markieren ${markMode?'beenden':''}</b><small>Bewohner mit Aufgabe „Graben“ arbeiten das ab</small>`,{c:markMode?'on':''})}${btn('support',`<b>Stützbalken</b><small>4 Material je Feld</small>`,{off:S.res.mat<4})}${btn('charge',`<b>Sprengen (${S.charges})</b><small>${S.charges?'Feld wählen':D?'Kauf: Schwarzmarkt':'Bauen: 25 Material, 4 Treibstoff'}</small>`,{off:!S.charges&&(D||!can({mat:25,fuel:4}))})}</div>`]},
  build(){
    const cats=['Leben','Versorgung','Energie','Technik','Verteidigung','Oberfläche','Deko'];let h=`<div class="chips">${cats.map(c=>btn('cat:'+c,c,{c:c===bCat?'on':''})).join('')}</div>`;
    if(sArg!=null)h+=`<p class="note">Wird auf Ebene ${S.cells[sArg].r+1} gebaut.</p>`;
    if(bCat==='Oberfläche')h+=Object.keys(SURF).map(k=>{const d=SURF[k],s=S.surf[k],l=s?s.l:0,lock=d.need&&!has(d.need),max=!d.stock&&l>=(d.max||5),c=surfCost(k),rep=s&&s.hp!==undefined&&s.hp<surfMax(k)*.98;
      return`<div class="card"><div><b>${d.n}${d.stock?` (${S.stock[k]})`:l?` Stufe ${l}`:''}</b><small>${d.d}${s&&s.hp!==undefined?` Zustand ${Math.round(s.hp/surfMax(k)*100)} %.`:''}${lock?` Forschung nötig: ${TECH[d.need][0]}.`:''}</small></div><div class="col">${rep?btn('rep:'+k,`<b>Reparieren</b><small>${repCost(k)} Material</small>`,{off:S.res.mat<1,c:'buy'}):''}${lock||max?`<em>${max?'Maximal':'Gesperrt'}</em>`:btn('surf:'+k,`${ico('up')}<small>${costTxt(c)}</small>`,{off:!can(c),c:'buy'})}</div></div>`}).join('');
    else if(bCat==='Deko')h+=DECO.map(d=>{const c=S.phase==='prep'?{money:d.m}:{mat:Math.ceil(d.m/5)};return`<div class="card"><div><b>${d.n}</b><small>+3 Moral für alle, dauerhaft</small></div>${S.deco[d.id]?'<em>Vorhanden</em>':btn('deco:'+d.id,`${ico('up')}<small>${costTxt(c)}</small>`,{off:!can(c),c:'buy'})}</div>`}).join('');
    else h+=Object.keys(ROOMS).filter(t=>ROOMS[t].c===bCat).map(t=>{const d=ROOMS[t],c=roomCost(t,0),lock=d.need&&!has(d.need);return`<div class="card"><img src="${roomPic(t)}" alt=""><div><b>${d.n}</b><small>${d.d}${d.gen?` ${String(d.gen).replace('.',',')} kW.`:d.use?` Braucht ${String(d.use).replace('.',',')} kW.`:''}${lock?` Forschung nötig: ${TECH[d.need][0]}.`:''}</small></div>${lock?'<em>Gesperrt</em>':btn('room:'+t,`<b>Bauen</b><small>${costTxt(c)}</small>`,{off:!can(c),c:'buy'})}</div>`}).join('');
    return['Bauen',h]},
  cell(){
    const q=S.cells[sArg],o=q.o;if(!o)return['Freies Feld',`<p class="note">${LAYERS[layerOf(q.r)].n}, Ebene ${q.r+1}.${q.g?' Hier sprudelt Grundwasser.':''}${q.s?' Abgestützt.':''}</p><div class="g3">${btn('here','<b>Raum bauen</b><small>Auswahl öffnen</small>')}${q.s?'':btn('sup1','<b>Abstützen</b><small>4 Material</small>',{off:S.res.mat<4})}</div>`];
    const d=ROOMS[o.t],c=roomCost(o.t,o.l),st=staff(q),n=runLen(q);
    let info=d.gen?`Erzeugt gerade ${genOf(q).toFixed(1).replace('.',',')} kW.`:d.use?`Verbraucht ${(d.use*(1+(o.l-1)*.45)).toFixed(1).replace('.',',')} kW. ${o.off?'Abgeschaltet.':o.p?'Läuft.':'Kein Strom!'}`:'';
    return[`${d.n}, Stufe ${o.l}`,`<div class="hero"><img src="${roomPic(o.t,o.l)}" alt=""><p>${d.d} ${info}${n>1?` Verbund aus ${n} Räumen: +${(n-1)*12} %.`:''}${d.job?` Passende Fähigkeit: ${JOBN[d.job]}.`:''}${o.hp<100?` <b>Zustand ${Math.round(o.hp)} %.</b>`:''}</p></div>
      <h3>Personal</h3><div class="chips">${st.map(p=>btn('p:'+p.id,esc(p.n))).join('')||'<span class="note">Niemand zugewiesen.</span>'}${S.ppl.some(p=>p.room!==sArg&&!p.away&&!p.jail)?btn('staff','+ Zuweisen',{c:'on'}):''}</div>
      <div class="g3">${o.l<5?btn('uproom',`<b>Stufe ${o.l+1}</b><small>${costTxt(c)}</small>`,{off:!can(c)||o.hp<=0,c:'buy'}):'<em>Höchste Stufe</em>'}${o.hp<100?btn('reproom',`<b>Reparieren</b><small>${Math.ceil((100-o.hp)/8)} Material</small>`,{off:S.res.mat<Math.ceil((100-o.hp)/8)}):''}${d.use||d.gen?btn('toggle',`<b>${o.off?'Einschalten':'Abschalten'}</b><small>${d.gen?'spart Lärm':'spart Strom'}</small>`):''}${btn('demolish','<b>Abreißen</b><small>Halbes Material zurück</small>',{c:'bad'})}</div>
      ${o.t==='radio'&&S.phase==='after'?`<h3>Evakuierung</h3><p class="note">Fünf Notrufe an fünf verschiedenen Tagen rufen den Hubschrauber. Gesendet: ${S.evac}/5.</p>${btn('evac',`<b>Notruf senden</b><small>${lvlOf('radio')<5?'Funkraum Stufe 5 nötig':'40 kWh aus den Batterien'}</small>`,{off:lvlOf('radio')<5||S.bat<40||S.flags.evac||S.evac>=5,c:'buy'})}`:''}`]},
  staff(){return['Wer arbeitet hier?',S.ppl.filter(p=>!p.away&&!p.jail).map(p=>{const j=ROOMS[S.cells[sArg].o.t].job;return`<button class="card" data-a="put:${p.id}"><img src="${face(p)}" alt=""><div><b>${esc(p.n)}</b><small>${JOBN[p.j]}, Stufe ${p.lvl}${p.j===j?' (passt perfekt)':''}. Jetzt: ${jobTxt(p)}</small></div></button>`}).join('')]},
  people(){
    const n=S.ppl.length;return[`Bewohner ${n}/${CONFIG.maxPeople}`,`<p class="note">Betten: ${X.beds}. Luft reicht für ${X.air} Personen. Tipp: Bewohner lassen sich direkt in einen Raum ziehen.</p>`+S.ppl.map(p=>`<button class="card" data-a="p:${p.id}"><img src="${face(p)}" alt=""><div><b>${esc(p.n)}${p.sick?' · krank':''}${p.bite&&p.known?' · gebissen':''}</b><small>${JOBN[p.j]} ${p.lvl}. ${jobTxt(p)}</small><span class="bars">${bar(p.hp,'#d5564b','Gesundheit')}${bar(p.food,'#d9a24a','Hunger')}${bar(p.water,'#5fa9bd','Durst')}${bar(p.sleep,'#8a7bb0','Schlaf')}${bar(p.moral,'#86b45e','Moral')}</span></div></button>`).join('')]},
  person(){
    const p=S.ppl.find(p=>p.id===sArg);if(!p)return['Nicht mehr da','<p class="note">Diese Person ist nicht mehr im Bunker.</p>'];
    const R=S.ppl.filter(z=>z!==p).map(z=>[z,relOf(p,z)]).filter(z=>Math.abs(z[1])>15).sort((a,b)=>Math.abs(b[1])-Math.abs(a[1])).slice(0,4);
    const need=[['Gesundheit','hp','#d5564b'],['Satt','food','#d9a24a'],['Durst gestillt','water','#5fa9bd'],['Schlaf','sleep','#8a7bb0'],['Moral','moral','#86b45e'],['Ruhe','calm','#c7b79a']];
    return[esc(p.n),`<div class="hero"><img src="${face(p)}" alt=""><p>${JOBN[p.j]}, Stufe ${p.lvl}, Kampfkraft ${p.str}. ${p.me?CHARS[S.ch].plus+'. '+CHARS[S.ch].minus+'.':`Ist ${p.st}, aber auch ${p.wk}. ${p.n} ${p.story}.`} Gerade: ${jobTxt(p)}.</p></div>
      <div class="needs">${need.map(n=>`<label>${n[0]}${bar(p[n[1]],n[2],n[0])}</label>`).join('')}</div>
      ${p.away?'':`<h3>Aufgabe</h3><div class="g3">${btn('assign','<b>Raum</b><small>danach Raum antippen</small>')}${btn('job:guard','<b>Wache</b><small>schießt nachts mit</small>',{c:p.job==='guard'?'on':''})}${btn('job:dig','<b>Graben</b><small>arbeitet Markierungen ab</small>',{c:p.job==='dig'?'on':''})}${btn('job:','<b>Frei</b><small>erholt sich</small>',{c:!p.job&&p.room===null?'on':''})}</div>`}
      ${R.length?`<h3>Beziehungen</h3><p>${R.map(([z,v])=>`${esc(z.n)}: ${v>=60?'unzertrennlich':v>25?'befreundet':v>0?'kommen klar':v>-50?'angespannt':'verfeindet'}`).join('<br>')}</p>`:''}
      <div class="g3">${p.bite&&p.known?btn('cure1','<b>Antiserum</b><small>8 Medizin</small>',{off:!has('s4')||S.res.med<8,c:'buy'}):''}${p.sick||p.hp<60?btn('heal','<b>Behandeln</b><small>2 Medizin</small>',{off:S.res.med<2,c:'buy'}):''}${p.me||p.away?'':(p.jail?btn('free','<b>Freilassen</b><small>Zelle öffnen</small>'):btn('accuse','<b>Zur Rede stellen</b><small>Verdacht auf Verrat</small>',{c:'bad'}))+btn('banish','<b>Verbannen</b><small>Moral sinkt</small>',{c:'bad'})}</div>`]},
  tech(){
    const node=(b,i)=>{const k=b+i,c=CONFIG.researchCost[i-1],d=has(k),ok=i===1||has(b+(i-1));return btn('tech:'+k,`<b>${TECH[k][0]}</b><small>${TECH[k][1]}</small><i>${d?'erforscht':c+' P'}</i>`,{off:d||!ok||S.rp<c,c:'node '+(d?'done':ok?'':'locked')})};
    const cc=cureCost();return[`Forschung: ${Math.floor(S.rp)} Punkte`,`<p class="note">Punkte kommen aus Labor und Bibliothek.</p><div class="tree">${Object.keys(BRANCH).map(b=>`<div><h3>${BRANCH[b]}</h3>${[1,2,3,4,5,6].map(i=>node(b,i)).join('')}</div>`).join('')}</div>
      <h3>Projekt Hoffnung</h3><div class="card"><div><b>Heilmittel</b><small>Labor-Stufen gesamt mindestens 3.${S.flags.lab?' Die Akten aus dem Labor halbieren die Kosten.':' In der Tiefe liegt vielleicht eine Abkürzung.'} ${cc.rp} Punkte, ${cc.crystal} Kristalle, ${cc.med} Medizin.</small></div>${S.flags.cure?'<em>Entwickelt</em>':btn('cure','<b>Entwickeln</b>',{off:lvlOf('lab')<3||S.rp<cc.rp||S.res.crystal<cc.crystal||S.res.med<cc.med,c:'buy'})}</div>`]},
  map(){return S.phase==='prep'?mapPrep():mapAfter()},
  info(){
    const L=[['Vorräte',['money','mat','food','water','ammo','med','fuel','crystal'].map(k=>`<span class="kv">${ico(k)}<b>${fmt(S.res[k])}${k==='money'?' €':capOf(k)<1e8?'/'+Math.round(capOf(k)):''}</b>${RES[k]}</span>`).join('')]];
    const eat=home().length*24*CONFIG.eat;
    return['Vorräte und Strom',`<div class="kvs">${L[0][1]}</div><p class="note">Der Bunker isst etwa ${Math.round(eat)} Nahrung und trinkt etwa ${Math.round(home().length*24*CONFIG.drink)} Wasser am Tag, ohne Boni.</p>
    <h3>Strom</h3><p>Erzeugung ${X.gen.toFixed(1).replace('.',',')} kW, Bedarf ${X.want.toFixed(1).replace('.',',')} kW, ${X.grid?`davon ${X.grid} kW aus dem Stadtnetz (fällt beim Ausbruch aus), `:''}Speicher ${Math.floor(S.bat)}/${Math.round(X.batCap)} kWh.${X.dark?` <b>${X.dark} Räume ohne Strom.</b>`:''}</p>
    <p class="note">Reihenfolge bei Strommangel. Was oben steht, bleibt am längsten an.</p>${S.prio.map((p,i)=>`<div class="card slim"><div><b>${i+1}. ${p}</b></div>${i?btn('prio:'+i,ico('up'),{c:'sq'}):''}</div>`).join('')}`]},
  menu(){return['Menü',`<div class="g3">${btn('mute',`<b>Ton ${META.mute?'aus':'an'}</b>`,{c:META.mute?'':'on'})}${btn('vib',`<b>Vibration ${META.vib?'an':'aus'}</b>`,{c:META.vib?'on':''})}${btn('quit','<b>Hauptmenü</b><small>Spiel wird gespeichert</small>')}</div>
    <h3>Tagebuch</h3>${S.log.slice(0,25).map(l=>`<p class="log ${l.b?'badt':''}"><b>Tag ${l.d}, ${l.h} Uhr</b> ${esc(l.t)}</p>`).join('')||'<p class="note">Noch leer.</p>'}`]}
};
const repCost=k=>Math.ceil((1-S.surf[k].hp/surfMax(k))*SURF[k].t*S.surf[k].l*.4);
const cureCost=()=>S.flags.lab?{rp:60,crystal:18,med:10}:{rp:120,crystal:36,med:20};
const jobTxt=p=>p.away?'auf Expedition':p.jail?'sitzt in der Zelle':p.job==='guard'?'hält Wache':p.job==='dig'?'gräbt':p.room!==null&&S.cells[p.room].o?'arbeitet: '+ROOMS[S.cells[p.room].o.t].n:'hat frei';
function mapPrep(){
  const h=S.h%24,openS=h>=7&&h<21,dark=S.h>=20;
  const buy=(k,n)=>{const c=Math.round(price(k)*n);return btn(`buy:${k}:${n}`,`<b>${n} ${RES[k]}</b><small>${c} €</small>`,{off:!openS||S.res.money<c||S.res[k]>=capOf(k)})};
  if(!S.cands)S.cands=[0,1].map(()=>person());
  return['Stadt',`<div class="card"><div><b>Arbeiten gehen</b><small>${CONFIG.workEnergy} Energie</small></div>${btn('work',`<b>+${workPay()} €</b>`,{off:S.energy<CONFIG.workEnergy,c:'buy'})}</div>
  <div class="card"><div><b>Schrottplatz plündern</b><small>8 Energie, Material und manchmal mehr</small></div>${btn('scrap','<b>Suchen</b>',{off:S.energy<8,c:'buy'})}</div>
  <h3>Supermarkt und Baumarkt ${openS?'':'(öffnet um 7 Uhr)'}</h3><p class="note">Preise steigen jeden Tag. Großeinkäufe fallen auf.</p><div class="g3">${buy('food',10)}${buy('water',10)}${buy('mat',15)}${buy('mat',40)}${buy('med',2)}${buy('fuel',5)}${buy('food',30)}</div>
  <h3>Schwarzmarkt ${dark?'':'(ab 20 Uhr)'}</h3><p class="note">7 % Risiko einer Razzia pro Kauf.</p><div class="g3">${[['ammo','20 Munition',90],['charge','Sprengladung',150],['gren','2 Granaten',120],['crys','3 Kristalle',240]].map(b=>btn('bm:'+b[0],`<b>${b[1]}</b><small>${bmPrice(b[2])} €</small>`,{off:!dark||S.res.money<bmPrice(b[2])})).join('')}</div>
  <h3>Leute überzeugen</h3>${S.cands.length?S.cands.map((p,i)=>`<div class="card"><img src="${face(p)}" alt=""><div><b>${esc(p.n)}</b><small>${JOBN[p.j]}. ${p.st}, ${p.wk}. Chance ${recChance()} %, 8 Energie</small></div>${btn('rec:'+i,'<b>Ansprechen</b>',{off:S.energy<8||S.ppl.length>=CONFIG.maxPeople,c:'buy'})}</div>`).join(''):'<p class="note">Heute glaubt dir niemand mehr. Morgen wieder.</p>'}
  <h3>Bank</h3><div class="card"><div><b>${S.loan?'Kredit läuft':'Kredit aufnehmen'}</b><small>${S.loan?`${CONFIG.loanBack} € fällig an Tag ${CONFIG.loanDay}. Wer nicht zahlt, bekommt Besuch.`:`${CONFIG.loan} € sofort, ${CONFIG.loanBack} € zurück bis Tag ${CONFIG.loanDay}.`}</small></div>${S.loan?btn('repay','<b>Zurückzahlen</b>',{off:S.res.money<CONFIG.loanBack,c:'buy'}):btn('loan','<b>Unterschreiben</b>',{off:S.flags.loaned||S.day>=CONFIG.loanDay,c:'buy'})}</div>`]}
const workPay=()=>Math.round(CONFIG.workPay*(1+S.day*.02)*(S.day>=24?.6:1)), bmPrice=n=>Math.round(n*(S.ch==='call'?.8:1)), recChance=()=>clamp(Math.round((25+S.day*2)+(S.ch==='call'?30:0)-(S.ch==='prepper'?20:0)+(S.day>=20?15:0)),5,95);
function mapAfter(){
  const g=lvlOf('garage'),carMax=Math.min(CARS.length-1,g?1+Math.floor((g+1)/2):0),N=CARS[S.car+1];
  let h=S.exps.map(e=>`<div class="card"><div><b>Unterwegs: ${LOCS[e.loc].n}</b><small>Zurück in ${e.left} Stunden. Risiko ${e.risk} %.</small></div></div>`).join('');
  if(expSel){const L=LOCS[expSel.loc],free=S.ppl.filter(p=>!p.away&&!p.jail&&p.hp>25),r=expSel.ids.length?expRisk(expSel.loc,expSel.ids,S.car):null;
    h+=`<h3>${L.n}: Wer geht?</h3><p class="note">1 bis 3 Personen. Dauer ${L.h} Stunden, ${CARS[S.car].n}. Fähige Leute senken das Risiko.</p><div class="chips">${free.map(p=>btn('sel:'+p.id,`${esc(p.n)} (Kampf ${p.str+p.lvl})`,{c:expSel.ids.includes(p.id)?'on':''})).join('')}</div>
    ${r!==null?`<div class="row"><b>Risiko ${r} %</b>${bar(r,r>45?'#e8492f':r>25?'#d9a24a':'#86b45e','Risiko')}</div>`:''}<div class="g3">${btn('go','<b>Losschicken</b>',{off:!expSel.ids.length||S.h>=20,c:'buy'})}${btn('nogo','<b>Abbrechen</b>')}</div>`;return['Expedition',h]}
  h+=`<h3>Ziele</h3>${S.h>=20?'<p class="note">Zu dunkel. Expeditionen starten vor 20 Uhr.</p>':''}`+Object.keys(LOCS).map(k=>{const L=LOCS[k];return`<div class="card"><div><b>${L.n}</b><small>${Object.keys(L.l).map(x=>x==='rp'?'Forschung':x==='grenades'?'Granaten':RES[x]).join(', ')}. Grundrisiko ${L.risk} %, ${L.h} h</small></div>${btn('exp:'+k,'<b>Planen</b>',{off:S.h>=20||S.exps.length>=2,c:'buy'})}</div>`}).join('');
  h+=`<h3>Fahrzeug: ${CARS[S.car].n}</h3>${N?`<div class="card"><div><b>${N.n} bauen</b><small>Mehr Beute, weniger Risiko${N.fuel?`, ${N.fuel} Treibstoff pro Fahrt`:''}.${S.car>=carMax?' Größere Garage nötig.':''}</small></div>${btn('car',`<small>${costTxt(N.cost)}</small>`,{off:S.car>=carMax||!can(N.cost),c:'buy'})}</div>`:''}`;
  h+='<h3>Andere Bunker</h3>'+(lvlOf('radio')?S.rivals.map((r,i)=>`<div class="card"><div><b>${r.n}</b><small>${r.k}. Verhältnis ${r.rel}${r.rel>=60?' (verbündet, hilft nachts)':''}</small></div><div class="col">${btn('trade:'+i,'<small>25 Material gegen 15 Nahrung</small>',{off:S.res.mat<25||r.rel<-10||r.day===S.day})}${btn('gift:'+i,'<small>Geschenk: 10 Nahrung</small>',{off:S.res.food<10||r.gd===S.day})}</div></div>`).join(''):'<p class="note">Baue einen Funkraum, um andere Bunker zu erreichen.</p>');
  return['Karte',h]}

/* ===== Aktionen ===== */
function buildAt(q){
  if(placing.sup){if(!pay({mat:4}))return toast('Zu wenig Material.');q.s=1;snd('build');burst(cx(q.c),q.r*CH+20,8,'#b98d5d',60);if(S.res.mat<4)placing=null;uiMode();return}
  const t=placing.t;if(!pay(roomCost(t,0)))return toast('Dafür reicht es nicht.');q.o={t,l:1,hp:100,p:1};placing=null;snd('build');buzz(20);shake=5;burst(cx(q.c),q.r*CH+40,20,'#d9b98a',100);float(cx(q.c),q.r*CH+10,ROOMS[t].n);if(S.phase==='prep')S.sus=clamp(S.sus+1,0,100);refresh();uiMode();save()}
function canPlace(q,p){if(!q.d||q.o||q.c===4&&q.r===0)return false;if(p.sup)return!q.s;if(p.t==='geo')return q.r>=27;if(p.t==='turbine')return!!(q.g||nextTo(q,n=>n.g));return true}
const A={
  close:closeSheet,tab(k){if(sheet===k)return closeSheet();expSel=null;openSheet(k)},cat(c){bCat=c;renderSheet()},
  room(t){if(sArg!=null&&sheet==='build'){const q=S.cells[sArg];placing={t};if(canPlace(q,placing)){closeSheet();placing={t};buildAt(q);return}}
    closeSheet();placing={t};if(!S.cells.some(q=>canPlace(q,placing))){placing=null;toast(t==='geo'?'Geothermie braucht ein freies Feld ab Ebene 28.':t==='turbine'?'Die Turbine braucht Grundwasser.':'Kein freies Feld. Grabe erst Platz frei.')}uiMode()},
  here(){const a=sArg;bCat='Leben';openSheet('build',a)},sup1(){const q=S.cells[sArg];if(pay({mat:4})){q.s=1;snd('build')}renderSheet()},
  support(){closeSheet();placing={sup:1};uiMode()},mark(){markMode=!markMode;closeSheet();if(markMode)toast('Felder antippen, um sie zu markieren.');uiMode()},
  charge(){if(!S.charges){if(!pay({mat:25,fuel:4}))return;S.charges++;snd('build');renderSheet();return}closeSheet();bombMode=true;uiMode()},cancel(){placing=null;assigning=null;bombMode=false;markMode=false;uiMode()},
  tool(){const T=TOOLS[S.tool+1];if(pay(T.cost)){S.tool++;snd('build');toast('Neu: '+T.n)}renderSheet()},lift(){const T=LIFTS[S.lift+1];if(pay(T.cost)){S.lift++;snd('build');toast('Neu: '+T.n)}renderSheet()},
  dump(k){const P=S.phase==='prep';if(k==='garden'){if(P)S.sus=clamp(S.sus+7,0,100);else{if(S.energy<3)return toast('Keine Energie.');S.energy-=3}}if(k==='truck'){if(P){if(S.energy<5||!pay({money:25}))return toast('Dafür fehlt Geld oder Energie.');S.energy-=5}else if(!pay({fuel:2}))return toast('Kein Treibstoff.')}if(k==='bags'){if(!pay({mat:5}))return toast('Zu wenig Material.');S.bags++;for(const s of['wall','door','fence'])if(S.surf[s])S.surf[s].hp=Math.min(surfMax(s)*1.3,S.surf[s].hp+90)}S.dirt=0;snd('break');renderSheet();uiHour()},
  surf(k){const c=surfCost(k),d=SURF[k];if(!pay(c))return;if(d.stock)S.stock[k]+=3;else{const s=S.surf[k]||(S.surf[k]={l:0});s.l++;if(d.hp)s.hp=surfMax(k)}snd('build');shake=4;if(S.phase==='prep'&&k!=='door')S.sus=clamp(S.sus+4,0,100);refresh();renderSheet()},
  rep(k){const n=repCost(k),m=Math.min(n,Math.floor(S.res.mat));S.res.mat-=m;S.surf[k].hp=Math.min(surfMax(k),S.surf[k].hp+(surfMax(k)-S.surf[k].hp)*m/n);snd('build');renderSheet()},
  deco(k){const d=DECO.find(d=>d.id===k);if(pay(S.phase==='prep'?{money:d.m}:{mat:Math.ceil(d.m/5)})){S.deco[k]=1;home().forEach(p=>p.moral=clamp(p.moral+4,0,100));snd('build')}renderSheet()},
  uproom(){const q=S.cells[sArg];if(pay(roomCost(q.o.t,q.o.l))){q.o.l++;q.o.hp=100;snd('build');shake=5;burst(cx(q.c),q.r*CH+30,20,'#ffd27a',110);if(q.o.l===5)ach('max')}refresh();renderSheet()},
  reproom(){const q=S.cells[sArg];if(pay({mat:Math.ceil((100-q.o.hp)/8)})){q.o.hp=100;snd('build')}refresh();renderSheet()},toggle(){const o=S.cells[sArg].o;o.off=!o.off;refresh();renderSheet()},
  demolish(){const q=S.cells[sArg],a=sArg;ask({t:'Wirklich abreißen?',x:`${ROOMS[q.o.t].n} Stufe ${q.o.l} wird entfernt.`,o:[{t:'Abreißen',f(){add('mat',Math.round(ROOMS[q.o.t].t*q.o.l*.5));q.o=null;S.ppl.forEach(p=>{if(p.room===a)p.room=null});refresh();closeSheet()}},{t:'Behalten'}]})},
  staff(){openSheet('staff',sArg)},put(id){const p=S.ppl.find(p=>p.id==id);p.room=sArg;p.job=null;refresh();openSheet('cell',sArg)},
  p(id){openSheet('person',+id)},assign(){const id=sArg;closeSheet();assigning=id;uiMode()},job(k){const p=S.ppl.find(p=>p.id===sArg);p.job=k||null;p.room=null;p.wt=0;renderSheet()},
  heal(){const p=S.ppl.find(p=>p.id===sArg);if(pay({med:2})){p.sick=0;p.hp=clamp(p.hp+(S.ch==='arzt'?60:35),0,100);snd('find')}renderSheet()},cure1(){const p=S.ppl.find(p=>p.id===sArg);if(pay({med:8})){p.bite=0;p.known=0;say(p.n+' ist geheilt.');snd('win')}renderSheet()},
  free(){S.ppl.find(p=>p.id===sArg).jail=0;renderSheet()},
  accuse(){const p=S.ppl.find(p=>p.id===sArg);if(p.sec==='verrat'){const o=[{t:'Verbannen',f(){S.ppl=S.ppl.filter(z=>z!==p);refresh();closeSheet()}},{t:'Verzeihen',s:'Vielleicht ändert sich etwas',f(){if(chance(.6)){p.sec=null;p.moral+=20;return`${p.n} weint und meint es diesmal ernst.`}return`${p.n} nickt. Etwas zu schnell.`}}];if(lvlOf('jail'))o.unshift({t:'Einsperren',f(){p.jail=1;p.room=null;p.job=null}});ask({t:'Ertappt!',x:`${p.n} bricht zusammen und gesteht: Die fehlenden Vorräte gingen nach draußen.`,o})}else ask({t:'Falscher Verdacht',x:`${p.n} sieht dich lange an. „Nach allem, was wir durchgemacht haben?“ Die anderen haben es gehört.`,o:[{t:'Entschuldigen',f(){p.moral=clamp(p.moral-20,0,100);home().forEach(z=>z.moral=clamp(z.moral-5,0,100))}}]})},
  banish(){const p=S.ppl.find(p=>p.id===sArg);ask({t:'Verbannen?',x:`${p.n} müsste sofort gehen.`,o:[{t:'Ja, raus',f(){S.ppl=S.ppl.filter(z=>z!==p);home().forEach(z=>z.moral=clamp(z.moral-(relOf(p,z)>40?25:8),0,100));refresh();closeSheet()}},{t:'Nein'}]})},
  tech(k){const c=CONFIG.researchCost[+k[1]-1];if(S.rp<c||has(k))return;S.rp-=c;S.tech[k]=1;snd('win');toast('Erforscht: '+TECH[k][0]);refresh();renderSheet()},
  cure(){const c=cureCost();S.rp-=c.rp;S.res.crystal-=c.crystal;S.res.med-=c.med;S.flags.cure=1;ach('cure');S.ppl.forEach(p=>{p.bite=0;p.sick=0});closeSheet();win('Das Heilmittel','Die Probe wird klar. Einmal, zweimal, zehnmal. Über Funk gibst du die Formel an jeden durch, der noch zuhört. Es sind mehr, als du dachtest.')},
  evac(){S.bat-=40;S.flags.evac=1;S.evac++;snd('siren');if(S.evac>=5){ach('evac');closeSheet();win('Evakuiert','Rotorblätter über dem Garten. Zum ersten Mal seit Wochen macht jemand die Luke auf, ohne vorher zu lauschen.')}else toast(`Notruf ${S.evac} von 5 gesendet.`);renderSheet()},
  prio(i){i=+i;[S.prio[i-1],S.prio[i]]=[S.prio[i],S.prio[i-1]];refresh();renderSheet()},
  work(){S.energy-=CONFIG.workEnergy;S.res.money+=workPay();snd('find');if(S.tut===3)S.tut=4;renderSheet();uiHour()},
  scrap(){S.energy-=8;const n=ri(9,18);add('mat',n);let t=`+${n} Material`;if(chance(.2)){add('ammo',8);t+=', +8 Munition'}else if(chance(.2)){add('fuel',4);t+=', +4 Treibstoff'}toast(t);snd('find');renderSheet();uiHour()},
  buy(a){const[k,n]=a.split(':'),c=Math.round(price(k)*n);if(S.res.money<c)return;S.res.money-=c;add(k,+n);S.sus=clamp(S.sus+(n>=30?5:1.2),0,100);snd('ui');renderSheet();uiHour()},
  bm(k){const pr=bmPrice({ammo:90,charge:150,gren:120,crys:240}[k]);if(S.res.money<pr)return;S.res.money-=pr;if(chance(.07)){S.sus=clamp(S.sus+25,0,100);toast('Razzia! Ware weg, Verdacht steigt.');snd('siren')}else{if(k==='ammo')add('ammo',20);if(k==='charge')S.charges++;if(k==='gren')S.stock.grenades+=2;if(k==='crys')S.res.crystal+=3;snd('find')}renderSheet();uiHour()},
  rec(i){S.energy-=8;const p=S.cands[i];S.cands.splice(i,1);if(chance(recChance()/100)){S.ppl.push(p);p.at=4;p.x=cx(4);p.y=fy(0);say(`${p.n} glaubt dir und zieht ein.`);snd('win');S.sus=clamp(S.sus+3,0,100)}else{S.sus=clamp(S.sus+6,0,100);toast(`${p.n} hält dich für verrückt.`);snd('no')}refresh();renderSheet();uiHour()},
  loan(){S.loan=1;S.flags.loaned=1;S.res.money+=CONFIG.loan;snd('find');renderSheet()},repay(){S.res.money-=CONFIG.loanBack;S.loan=0;renderSheet()},
  exp(k){expSel={loc:k,ids:[]};renderSheet()},sel(id){id=+id;const a=expSel.ids;a.includes(id)?a.splice(a.indexOf(id),1):a.length<3&&a.push(id);renderSheet()},nogo(){expSel=null;renderSheet()},
  go(){if(expSel.ids.length>=home().length&&home().length>0&&S.h>12)toast('Achtung: Der Bunker ist unbesetzt!');sendExp(expSel.loc,expSel.ids,S.car);expSel=null;closeSheet()},
  car(){if(pay(CARS[S.car+1].cost)){S.car++;snd('build')}renderSheet()},
  trade(i){const r=S.rivals[i];if(pay({mat:25})){add('food',15);r.rel=clamp(r.rel+5,-100,100);r.day=S.day}renderSheet()},gift(i){const r=S.rivals[i];if(pay({food:10})){r.rel=clamp(r.rel+12,-100,100);r.gd=S.day}renderSheet()},
  mute(){META.mute=!META.mute;if(master)master.gain.value=META.mute?0:.5;saveMeta();renderSheet()},vib(){META.vib=!META.vib;saveMeta();renderSheet()},
  quit(){save();showTitle()},spd(n){n=+n;ff=0;paused=n===0;if(n)S.spd=n;uiMode()},skip(){ff=ff?0:1;paused=false;uiMode()},quiet(){S.quiet=S.quiet?0:1;toast(S.quiet?'Stiller Modus: Alles aus. Kein Ton, kein Licht.':'Der Bunker läuft wieder.');refresh();uiMode()},
  gren(){if(!W||S.stock.grenades<1)return;W.mode=W.mode?null:'gren';uiWave()},mines(){if(W)mines();uiWave()},lockd(){if(!W||W.lcd>0||S.bat<10)return;S.bat-=10;W.lock=7;W.lcd=22;snd('clang');uiWave()},
  opt(i){modalPick(+i)},bomb(){bombTap()},
  slot(i){const d=store.get('bz_slot'+i);if(d){load(+i);startPlay()}else showNew(+i)},del(i){ask({t:'Spielstand löschen?',x:'Dieser Durchlauf ist dann endgültig weg.',o:[{t:'Löschen',f(){store.del('bz_slot'+i);renderTitle()}},{t:'Behalten'}]})},
  ch(k){nw.ch=k;renderNew()},df(k){nw.d=k;renderNew()},start(){newGame(nw.slot,nw.ch,nw.d);startPlay()},back(){showTitle()},boon(k){const l=META.boons[k]||0,c=boonCost(l);if(l<5&&META.pts>=c){META.pts-=c;META.boons[k]=l+1;saveMeta();snd('win')}renderBoons()},boons(){renderBoons()},achs(){renderAch()}
};
document.addEventListener('click',e=>{const b=e.target.closest('[data-a]');if(!b||b.disabled)return;audio();const s=b.dataset.a,i=s.indexOf(':'),k=i<0?s:s.slice(0,i);A[k](i<0?undefined:s.slice(i+1))});

/* ===== Dialoge ===== */
function ask(o){o.x=gr(o.x);queue.push(o);nextModal()}
function nextModal(){if(modal||!queue.length)return;modal=queue.shift();ff=0;renderModal()}
function renderModal(){const m=modal,e=$('#modal');e.hidden=!m;if(!m)return;e.innerHTML=`<div role="dialog" aria-modal="true"><h2>${esc(m.t)}</h2><p>${esc(m.x)}</p>${m.html||''}${m.o.map((o,i)=>btn('opt:'+i,`<b>${esc(o.t)}</b>${o.s?`<small>${esc(o.s)}</small>`:''}`,{off:o.c&&!can(o.c)})).join('')}</div>`}
function modalPick(i){const m=modal;if(!m)return;const o=m.o[i];if(o.c&&!pay(o.c))return;modal=null;let r;if(o.f)r=o.f();if(typeof r==='string')queue.unshift({t:m.t,x:gr(r),o:[{t:'Weiter'}]});renderModal();snd('ui');
  if(!demo){S.sus=clamp(S.sus,0,100);S.ppl.forEach(p=>{p.moral=clamp(p.moral,0,100);p.calm=clamp(p.calm,0,100);p.hp=Math.min(100,p.hp)});refresh();if(sheet)renderSheet();uiHour()}nextModal()}
let bomb=null;
function bombGame(q){bomb={q,n:0,a:0,w:.2,z:.4,v:.9};ask({t:'Blindgänger!',x:'Ein alter Zünder. Tippe dreimal genau dann, wenn der Zeiger im hellen Bereich steht.',bomb:1,html:'<div id="bz"><i id="bzz"></i><i id="bzn"></i></div><p id="bzt">0 von 3</p><button data-a="bomb" class="buy big"><b>Jetzt!</b></button>',o:[]})}
function bombTick(dt){if(!bomb||!modal||!modal.bomb)return;bomb.a+=dt*bomb.v;const p=Math.abs((bomb.a%2)-1);bomb.p=p;const n=$('#bzn'),z=$('#bzz');if(n){n.style.left=p*100+'%';z.style.left=bomb.z*100+'%';z.style.width=bomb.w*100+'%'}}
function bombTap(){const b=bomb;if(!b)return;if(b.p>=b.z-.01&&b.p<=b.z+b.w+.01){b.n++;b.w-=.04;b.v+=.25;b.z=rnd(.05,.75);snd('find');buzz(15);$('#bzt').textContent=b.n+' von 3';if(b.n<3)return;bomb=null;modal=null;add('ammo',10);S.stock.grenades+=2;S.charges++;ach('bomb');queue.unshift({t:'Entschärft',x:'Stille. Dann atmest du wieder. Aus dem Sprengstoff werden 2 Granaten, 1 Sprengladung und 10 Munition.',o:[{t:'Puh'}]})}
  else{bomb=null;modal=null;shake=22;snd('boom');buzz([100,50,200]);const c=b.q;burst(cx(c.c),c.r*CH+30,50,'#e8a04a',260);for(const[x,y]of NB){const n=cell(c.c+x,c.r+y);if(n&&n.o)n.o.hp=Math.max(0,n.o.hp-60)}const m=S.ppl.find(p=>p.me)||S.ppl[0];if(m)m.hp=Math.max(5,m.hp-40);queue.unshift({t:'Explosion',x:'Es wird sehr hell und sehr laut. Du lebst, aber die Räume nebenan sind schwer beschädigt.',o:[{t:'Aufstehen'}]});refresh()}
  renderModal();nextModal()}

/* ===== Anzeige ===== */
let toastT=0,tickT=0;
function toast(t){if(demo)return;t=gr(t);const e=$('#toast');e.textContent=t;e.hidden=false;toastT=2.8}
function ticker(t,b){if(demo)return;const e=$('#tick');e.textContent=t;e.className=b?'bad':'';e.hidden=false;tickT=6}
function uiHour(){
  if(demo||!S)return;const P=S.phase==='prep',h=Math.floor(S.h%24),exact=lvlOf('radio')>=2,d=P?(exact?S.outbreak:CONFIG.outbreakDay)-S.day:0;
  $('#day').innerHTML=`<b>Tag ${S.day}</b> ${String(h).padStart(2,'0')}:00`;
  $('#count').innerHTML=P?`<b>${Math.max(0,d)}</b><span>${d===1?'Tag':'Tage'} bis zum Ausbruch${exact?'':lvlOf('radio')?' (±1)':' (±2)'}</span>`:`<b>${night()+1}</b><span>${night()===0?'Nacht der Toten':'Nächte seit dem Ausbruch'}</span>`;$('#count').classList.toggle('hot',!P||d<=5);
  const v={energy:Math.floor(S.energy),money:fmt(S.res.money),mat:fmt(S.res.mat),food:fmt(S.res.food),water:fmt(S.res.water),power:Math.round(S.bat),ammo:fmt(S.res.ammo),med:fmt(S.res.med)},n=home().length;
  const low={energy:S.energy<3,food:S.res.food<n*4,water:S.res.water<n*4,power:X.dark>0,ammo:!P&&S.res.ammo<10};
  for(const k in v){const e=$('#r-'+k);if(e.dataset.v!==String(v[k])+low[k]){e.dataset.v=String(v[k])+low[k];e.querySelector('b').textContent=v[k];e.classList.toggle('low',!!low[k])}}
  const s=$('#sus');if(P){s.hidden=false;s.querySelector('i').style.width=S.sus+'%';s.querySelector('span').textContent=S.sus>=50?'Verdacht: gefährlich hoch':'Verdacht'}
  else{s.hidden=false;const w=Math.min(100,(S.noise||0)*4);s.querySelector('i').style.width=w+'%';s.querySelector('span').textContent=lvlOf('watch')&&onLvl('watch')?`Lärm. Heute Nacht etwa ${waveInfo()} Zombies`:'Lärm lockt Zombies an'}
  tut();
}
const TUT=['Tippe auf das Feld unter dem Schacht und grabe. Gedrückt halten geht auch.','Da unten glitzert etwas. Grabe weiter!','Platz genug! Öffne „Bauen“ und setze deinen ersten Raum, zum Beispiel einen Schlafraum.','Alles kostet Geld. Öffne „Karte“ und geh arbeiten.'];
function tut(){if(S.tut===0&&S.cells[idx(4,1)].d)S.tut=1;if(S.tut===1&&S.cells[idx(4,2)].d)S.tut=2;if(S.tut===2&&X.rooms.length)S.tut=3;if(S.tut===4){S.tut=5;ask({t:'Der Plan',x:'Bis zum Ausbruch brauchst du: Nahrung und Wasser, die nachwachsen. Strom. Betten. Eine starke Panzertür. Das Stadtnetz liefert nur bis dahin Strom, danach bist du auf dich gestellt. Munition. Und Leute. Alles schaffst du nicht. Wähle klug.',o:[{t:'Verstanden'}]})}
  const e=$('#tut');e.hidden=S.tut>3||!!W||!!seq||!!sheet;if(S.tut<4)e.textContent=TUT[S.tut]}
function uiMode(){
  if(demo)return;const P=S.phase==='prep';$('#tabs').hidden=!!W||!!seq;$('#wave').hidden=!W;$('#side').hidden=!!W||!!seq||!!sheet;
  const m=placing?(placing.sup?'Feld zum Abstützen antippen':`Platz für ${ROOMS[placing.t].n} wählen`):assigning?'Raum für die Zuweisung antippen':bombMode?'Feld zum Sprengen antippen':markMode?'Felder zum Graben markieren':'';$('#mode').hidden=!m||!!sheet;$('#mode span').textContent=m;
  $('#s0').classList.toggle('on',paused);$('#s1').classList.toggle('on',!paused&&!ff&&S.spd===1);$('#s2').classList.toggle('on',!paused&&!ff&&S.spd===2);$('#skip').classList.toggle('on',!!ff);$('#skip').setAttribute('aria-label',P?'Bis zum Morgen vorspulen':'Bis zum Abend vorspulen');
  $('#quiet').hidden=P;$('#quiet').classList.toggle('on',!!S.quiet);uiHour();if(W)uiWave()}
function uiWave(){if(!W){$('#wave').hidden=true;uiMode();return}$('#gren').innerHTML=ico('gren')+`<b>Granate</b><small>${S.stock.grenades} übrig</small>`;$('#gren').disabled=!S.stock.grenades;$('#gren').classList.toggle('on',W.mode==='gren');$('#mines').innerHTML=ico('mine')+`<b>Minen</b><small>${S.stock.mines} übrig</small>`;$('#mines').disabled=!S.stock.mines;uiWaveTick(1)}
let uw=0;function uiWaveTick(f){const n=performance.now();if(!f&&n-uw<160)return;uw=n;const D=S.surf.door,l=W.q.length+W.z.length;
  $('#wv').textContent=W.zeroOnly?'Patient Null':`Noch ${l} Zombie${l===1?'':'s'}`;$('#wd').style.width=clamp(D.hp/surfMax('door')*100,0,100)+'%';$('#r-ammo b').textContent=fmt(S.res.ammo);$('#r-power b').textContent=Math.round(S.bat);const b=$('#lockd'),t=W.lock>0?'zu!':W.lcd>0?Math.ceil(W.lcd)+' s':'10 kWh';b.disabled=W.lcd>0||S.bat<10||D.hp<=0;const h=ico('lock')+`<b>Verriegeln</b><small>${t}</small>`;if(b._h!==h){b._h=h;b.innerHTML=h}}

/* ===== Titel ===== */
let nw={slot:1,ch:'bau',d:'normal'};
const show=(id)=>{for(const k of['title'])$('#'+k).hidden=k!==id;$('#hud').hidden=!!id;$('#tabs').hidden=!!id;if(id){for(const k of['side','wave','tut','mode','tick','toast','seq'])$('#'+k).hidden=true}};
function showTitle(){closeSheetQuiet();demoState();W={z:[],sh:[],bl:[],q:[],lock:0};['walk','run','tank','walk','spit','scream','walk'].forEach((k,i)=>{const z=mk(k);z.side=i%2?1:-1;z.x=HX+z.side*(150+i*26);z.hp=z.max;W.z.push(z)});paused=false;modal=null;queue=[];renderModal();show('title');renderTitle()}
function closeSheetQuiet(){sheet=null;$('#sheet').hidden=true;placing=assigning=null;bombMode=markMode=false;ff=0;expSel=null}
function renderTitle(){
  $('#title').innerHTML=`<div class="logo"><h1>Bunker Zero</h1><p>Die letzten 30 Tage</p></div><div class="panel">${[1,2,3].map(i=>{const d=store.get('bz_slot'+i);return`<div class="slot">${btn('slot:'+i,d?`<b>Weiterspielen: Tag ${d.day}</b><small>${CHARS[d.ch].n}, ${CONFIG.diff[d.diff].n}, ${d.phase==='prep'?'Vorbereitung':'nach dem Ausbruch'}</small>`:`<b>Neues Spiel</b><small>Speicherplatz ${i}</small>`,{c:d?'buy':''})}${d?btn('del:'+i,ico('x'),{c:'sq'}):''}</div>`}).join('')}<div class="g2">${btn('boons',`<b>Boni</b><small>${META.pts} Punkte</small>`)}${btn('achs',`<b>Erfolge</b><small>${Object.keys(META.ach).length} von ${Object.keys(ACH).length}</small>`)}</div>${META.best?`<p class="note">Bester Durchlauf: Tag ${META.best}</p>`:''}</div>`}
function showNew(i){nw.slot=i;renderNew()}
function renderNew(){const c=CHARS[nw.ch];$('#title').innerHTML=`<div class="panel tall"><h2>Wer bist du?</h2><div class="chs">${Object.keys(CHARS).map(k=>btn('ch:'+k,`<img src="${face({id:'c'+k,look:[1,1,0,0],shirt:CHARS[k].c})}" alt=""><b>${CHARS[k].n}</b>`,{c:nw.ch===k?'on':''})).join('')}</div><p class="desc"><b>${c.plus}.</b> ${c.minus}.</p><h2>Wie schlimm wird es?</h2><div class="g3">${Object.keys(CONFIG.diff).map(k=>btn('df:'+k,`<b>${CONFIG.diff[k].n}</b>`,{c:nw.d===k?'on':''})).join('')}</div><div class="g2">${btn('back','<b>Zurück</b>')}${btn('start','<b>Anfangen zu graben</b>',{c:'buy'})}</div></div>`}
const boonCost=l=>8+l*8;
function renderBoons(){$('#title').innerHTML=`<div class="panel tall"><h2>Dauerhafte Boni</h2><p class="note">${META.pts} Punkte. Du bekommst sie am Ende jedes Durchlaufs und für Erfolge.</p>${Object.keys(BOONS).map(k=>{const l=META.boons[k]||0;return`<div class="card"><div><b>${BOONS[k][0]} ${l}/5</b><small>${BOONS[k][1]}</small></div>${l<5?btn('boon:'+k,`<b>${boonCost(l)} P</b>`,{off:META.pts<boonCost(l),c:'buy'}):'<em>Maximal</em>'}</div>`}).join('')}${btn('back','<b>Zurück</b>')}</div>`}
function renderAch(){$('#title').innerHTML=`<div class="panel tall"><h2>Erfolge</h2>${Object.keys(ACH).map(k=>`<div class="card ${META.ach[k]?'':'dim'}"><div><b>${ACH[k][0]}</b><small>${ACH[k][1]}</small></div><em>${META.ach[k]?'geschafft':'offen'}</em></div>`).join('')}${btn('back','<b>Zurück</b>')}</div>`}
function showEnd(p){modal=null;queue=[];renderModal();show('title');$('#title').innerHTML=`<div class="logo"><h1>${S.won?'Legende':'Gefallen'}</h1><p>${S.phase==='prep'?`Tag ${S.day}, noch vor dem Ausbruch`:`Tag ${S.day}, ${night()+1}. Nacht nach dem Ausbruch`}</p></div><div class="panel"><div class="kvs">${[['Zombies',S.stats.kills],['Gegrabene Felder',S.stats.dug],['Tiefste Ebene',X.deep+1],['Räume',X.rooms.length],['Verluste',S.stats.lost],['Kolosse',S.stats.boss]].map(a=>`<span class="kv"><b>${a[1]}</b>${a[0]}</span>`).join('')}</div><p class="desc">${S.log.filter(l=>l.b).slice(0,2).map(l=>esc(l.t)).join(' ')}</p><p><b>+${p} Punkte</b> für dauerhafte Boni.</p><div class="g2">${btn('boons','<b>Boni kaufen</b>')}${btn('back','<b>Hauptmenü</b>',{c:'buy'})}</div></div>`}
function startPlay(){W=null;paused=false;ff=0;modal=null;queue=[];show(null);$('#tick').hidden=true;closeSheet();uiMode();if(S.tut===0)say('Du hast es gesehen. In 30 Tagen ist alles vorbei. Außer, du gräbst.')}

/* ===== Eingabe ===== */
const P=new Map();let G0=null;
const cellAt=(x,y)=>cell(Math.floor(wx(x)/CW),Math.floor(wy(y)/CH));
cv.addEventListener('pointerdown',e=>{if(demo||modal||seq)return;audio();try{cv.setPointerCapture(e.pointerId)}catch(_){}const o={x:e.clientX-cv.offsetLeft,y:e.clientY,t:performance.now(),mv:0,rep:0};o.x0=o.x;o.y0=o.y;P.set(e.pointerId,o);cam.ty=null;
  if(P.size===2){const[a,b]=[...P.values()];G0={d:Math.hypot(a.x-b.x,a.y-b.y),z:cam.z};a.pin=b.pin=1;return}
  if(W){o.shoot=shootAt(wx(o.x),wy(o.y));return}
  if(!placing&&!assigning&&!bombMode&&!markMode){const p=S.ppl.find(p=>!p.away&&!p.jail&&!p.up&&Math.hypot(sx(p.x)-o.x,sy(p.y-20)-o.y)<20);if(p)o.p=p}});
cv.addEventListener('pointermove',e=>{const o=P.get(e.pointerId);if(!o)return;const x=e.clientX-cv.offsetLeft,y=e.clientY,dx=x-o.x,dy=y-o.y;o.x=x;o.y=y;o.mv=Math.max(o.mv,Math.hypot(x-o.x0,y-o.y0));
  if(P.size===2&&G0){const[a,b]=[...P.values()],mx=(a.x+b.x)/2,my=(a.y+b.y)/2,wx0=wx(mx),wy0=wy(my);cam.z=clamp(G0.z*Math.hypot(a.x-b.x,a.y-b.y)/G0.d,fitZ(),2.6);cam.x+=wx0-wx(mx);cam.y+=wy0-wy(my);cam.x-=dx/2/cam.z;cam.y-=dy/2/cam.z;clampCam();return}
  if(o.shoot||o.dug)return;if(o.mv>9){if(o.p){o.p.drag=1;o.p.x=wx(x);o.p.y=wy(y)+14;return}cam.x-=dx/cam.z;cam.y-=dy/cam.z;clampCam()}});
function up(e){const o=P.get(e.pointerId);if(!o)return;P.delete(e.pointerId);if(P.size<2)G0=null;
  if(o.p&&o.p.drag){const p=o.p,q=cellAt(o.x,o.y);p.drag=0;p.nx=0;if(q&&q.d){p.at=idx(q.c,q.r);p.x=clamp(p.x,q.c*CW+10,q.c*CW+CW-10);p.y=fy(q.r);if(q.o){p.room=p.at;p.job=null;toast(`${p.n}: ${ROOMS[q.o.t].n}`);snd('ui');refresh()}}else{const c=S.cells[p.at];p.x=cx(c.c);p.y=fy(c.r)}return}
  if(e.type==='pointercancel'||o.pin||o.mv>9||o.shoot||o.dug||W||modal||seq)return;tap(o.x,o.y,o.p)}
cv.addEventListener('pointerup',up);cv.addEventListener('pointercancel',up);
cv.addEventListener('wheel',e=>{if(demo)return;e.preventDefault();if(e.ctrlKey){cam.z*=Math.exp(-e.deltaY*.01)}else cam.y+=e.deltaY/cam.z;clampCam()},{passive:false});
function tap(x,y,p){
  const q=cellAt(x,y);if(sheet){closeSheet();return}
  if(placing){if(q&&canPlace(q,placing))buildAt(q);else toast('Hier geht es nicht. Freie Felder leuchten.');return}
  if(assigning){if(q&&q.o){const a=S.ppl.find(p=>p.id===assigning);a.room=idx(q.c,q.r);a.job=null;toast(`${a.n}: ${ROOMS[q.o.t].n}`);snd('ui');refresh();assigning=null;uiMode()}return}
  if(bombMode){if(q&&!q.d&&nearDug(q.c,q.r)){blast(q);bombMode=false;uiMode()}return}
  if(markMode){if(q&&!q.d){q.m=q.m?0:1;snd('ui')}return}
  if(p&&!(q&&!q.d)){openSheet('person',p.id);return}
  if(!q){if(wy(y)<0&&wy(y)>-240){bCat='Oberfläche';openSheet('build')}return}
  if(q.d){if(q.c===4&&q.r===0)return;openSheet('cell',idx(q.c,q.r));return}
  if(!hit(q,digPower(q.r))&&!nearDug(q.c,q.r))toast('Da kommst du noch nicht hin.');uiHour()}
function holdTick(){if(demo||modal||P.size!==1)return;const o=[...P.values()][0],n=performance.now();if(o.pin)return;
  if(W){if(o.shoot&&n-o.t>190){o.t=n-60;shootAt(wx(o.x),wy(o.y))}return}
  if(o.mv>9||placing||assigning||bombMode||markMode||sheet||paused)return;if(n-o.t>(o.dug?130:260)){const q=cellAt(o.x,o.y);if(q&&!q.d&&nearDug(q.c,q.r)){o.t=n;o.dug=1;if(!hit(q,digPower(q.r)))P.clear();uiHour()}}}

/* ===== Schleife ===== */
let last=performance.now(),slow=0;
function frame(n){
  requestAnimationFrame(frame);const raw=n-last;if(raw<250){slow=slow*.97+raw*.03;if(slow>24&&maxDpr>1){maxDpr=Math.max(1,maxDpr-.35);slow=16;resize()}}const dt=Math.min(.05,(n-last)/1000);last=n;if(!S)return;clock+=dt;
  if(demo){cam.y=150+Math.sin(clock*.12)*70;movePeople(dt);for(const z of W?W.z:[]){z.ph+=dt*2;z.x-=z.side*dt*5;if(Math.abs(z.x-HX)<125)z.x=HX+z.side*(HX+50)}}
  else{holdTick();bombTick(dt);if(!paused&&!modal&&!sheet&&!over){const k=ff?14:S.spd,m=k>4?Math.ceil(k/2):1;for(let i=0;i<m&&!modal&&!over;i++)sim(dt*k/m);
      if(ff&&(W||seq||S.phase==='prep'&&S.h<7&&S.h>=6||S.phase==='after'&&S.h>=20.9)){ff=0;save();uiMode()}}
    if(cam.ty!=null){cam.y+=(cam.ty-cam.y)*Math.min(1,dt*5);if(Math.abs(cam.ty-cam.y)<2)cam.ty=null}
    if(toastT>0&&(toastT-=dt)<=0)$('#toast').hidden=true;if(tickT>0&&(tickT-=dt)<=0)$('#tick').hidden=true;
    if(drone)drone.gain.value=W||seq?.13:S.phase==='after'?.07:.035}
  draw(dt)}
addEventListener('resize',resize);document.addEventListener('visibilitychange',()=>{if(document.hidden){if(!demo&&!over){save();paused=true;uiMode()}if(AC)AC.suspend()}else{last=performance.now();if(AC)AC.resume()}});addEventListener('pagehide',()=>save());
document.addEventListener('gesturestart',e=>e.preventDefault());addEventListener('keydown',e=>{if(e.key==='Escape'&&sheet)closeSheet();if(e.key===' '&&!demo&&e.target===document.body){paused=!paused;uiMode()}});
for(const[i,k]of[['s0','pause'],['s1','play'],['s2','fast'],['skip','moon'],['quiet','quiet'],['mbtn','menu']])$('#'+i).innerHTML=ico(k);
$('#res').innerHTML=['energy','money','mat','food','water','power','ammo','med'].map(k=>`<span id="r-${k}" title="${RES[k]}">${ico(k)}<b>0</b></span>`).join('');
$('#tabs').innerHTML=[['dig','Graben'],['build','Bauen'],['people','Bewohner'],['tech','Forschung'],['map','Karte']].map(t=>`<button data-a="tab:${t[0]}">${ico(t[0])}<span>${t[1]}</span></button>`).join('');
resize();showTitle();requestAnimationFrame(frame);
