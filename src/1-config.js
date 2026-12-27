'use strict';
/* ===== CONFIG: alle Balancing-Werte ===== */
const CONFIG={
  cols:9, rows:40, cw:72, ch:64,
  hourSec:2.5,               // Echtzeitsekunden pro Spielstunde (24 h = 60 s)
  outbreakDay:30, outbreakSpread:2, surviveGoal:60,
  energy:40, workEnergy:10, workPay:150,
  start:{money:500,mat:40,food:24,water:24,fuel:6,med:3,ammo:15,crystal:0},
  capBase:80, capStore:70, batBase:20, batRoom:60,
  grid:7,                    // kW aus dem Stadtnetz vor dem Ausbruch
  eat:.12, drink:.12, airBase:5, maxPeople:15,
  dirtCap:12,
  loan:1500, loanBack:2000, loanDay:25,
  price:{food:4,water:3,fuel:9,med:18,ammo:3,mat:3.6}, priceRise:.035,
  waveBase:5, waveGrow:1.25, hordeMul:1.8, waveMax:50,
  zHpGrow:.05, tapDmg:11, tapDelay:90,
  diff:{leicht:{n:'Leicht',wave:.7,eat:.85,money:1.25},normal:{n:'Normal',wave:1,eat:1,money:1},hart:{n:'Albtraum',wave:1.4,eat:1.15,money:.85}},
  researchCost:[4,8,14,22,32,45]
};
const {cols:COLS,rows:ROWS,cw:CW,ch:CH}=CONFIG, WW=COLS*CW;

const LAYERS=[
  {n:'Erde',to:4,hp:3,c:['#5b3a26','#6b4730','#472c1c']},
  {n:'Lehm',to:11,hp:6,c:['#7a4a2b','#8d5a36','#5f3820']},
  {n:'Stein',to:19,hp:13,c:['#5c5651','#6f6862','#46413d']},
  {n:'Granit',to:27,hp:26,c:['#4b4549','#61585e','#363135']},
  {n:'Kristallschicht',to:34,hp:46,c:['#37404a','#4a5966','#262c34']},
  {n:'Magma-Nähe',to:39,hp:75,c:['#3f221d','#5b2d22','#2a1512']}];
const TOOLS=[
  {n:'Schaufel',p:1,noise:.15},{n:'Spitzhacke',p:2,noise:.25,cost:{money:280,mat:15}},
  {n:'Presslufthammer',p:4,noise:.8,cost:{money:900,mat:40}},{n:'Bohrmaschine',p:8,noise:.9,cost:{money:2200,mat:90}},
  {n:'Tunnelbohrer',p:15,noise:1.2,cost:{money:4500,mat:200,crystal:8}}];
const LIFTS=[{n:'Leiter',f:1},{n:'Aufzug',f:.65,cost:{money:600,mat:50}},{n:'Lorenbahn',f:.4,cost:{money:1500,mat:120}}];

const RES={energy:'Energie',money:'Geld',mat:'Material',food:'Nahrung',water:'Wasser',power:'Strom',ammo:'Munition',med:'Medizin',fuel:'Treibstoff',crystal:'Kristalle'};

/* use = Stromverbrauch, out = Produktion je Stunde und Stufe, needs = braucht Personal */
const ROOMS={
  sleep:{n:'Schlafraum',c:'Leben',m:110,t:14,use:.3,d:'2 Betten je Stufe. Ohne Bett schläft man schlecht.'},
  kitchen:{n:'Küche',c:'Leben',m:160,t:15,use:.8,job:'Koch',d:'Senkt den Nahrungsverbrauch um 9 % je Stufe.'},
  bath:{n:'Bad',c:'Leben',m:130,t:14,use:.4,d:'Halbiert das Krankheitsrisiko und hebt die Moral.'},
  medbay:{n:'Krankenstation',c:'Leben',m:260,t:20,use:1,job:'Medizin',d:'Heilt Verletzte, Kranke und Gebissene mit Medizin.'},
  common:{n:'Gemeinschaftsraum',c:'Leben',m:150,t:18,use:.5,moral:5,d:'Hebt die Moral, fördert Freundschaften.'},
  cinema:{n:'Kino',c:'Leben',m:420,t:25,use:2,moral:9,d:'Viel Moral, viel Strom.'},
  bar:{n:'Bar',c:'Leben',m:240,t:20,use:.6,moral:5,calm:3,d:'Moral und weniger Angst. Manchmal gibt es Streit.'},
  gym:{n:'Fitnessraum',c:'Leben',m:220,t:25,use:.4,calm:1,d:'Bewohner werden langsam stärker und gesünder.'},
  library:{n:'Bibliothek',c:'Leben',m:200,t:18,use:.3,moral:2,out:{rp:.09},d:'Forschung und Ruhe, braucht kein Personal.'},
  chapel:{n:'Kapelle',c:'Leben',m:140,t:15,use:.1,calm:5,d:'Nimmt Angst und lindert Trauer.'},
  filter:{n:'Wasserfilter',c:'Versorgung',m:170,t:18,use:1,out:{water:.24},job:'Technik',d:'Reinigt Wasser. Neben Grundwasser doppelt so stark.'},
  hydro:{n:'Hydroponik',c:'Versorgung',m:260,t:22,use:1.8,out:{food:.26},job:'Garten',d:'Gemüse unter Kunstlicht.'},
  shroom:{n:'Pilzzucht',c:'Versorgung',m:130,t:14,use:0,out:{food:.11},job:'Garten',d:'Wenig Ertrag, aber ganz ohne Strom. Höhle gibt Bonus.'},
  coop:{n:'Hühnerstall',c:'Versorgung',m:190,t:18,use:.2,out:{food:.16},job:'Garten',noise:3,moral:1,d:'Eier und Gesellschaft, aber laut.'},
  insect:{n:'Insektenfarm',c:'Versorgung',m:120,t:12,use:.3,out:{food:.2},moral:-3,d:'Sehr ergiebig. Schmeckt niemandem.'},
  store:{n:'Lager',c:'Versorgung',m:90,t:16,use:0,d:'+70 Platz je Vorrat und Stufe.'},
  cold:{n:'Kühlraum',c:'Versorgung',m:180,t:20,use:1.4,d:'+120 Nahrung, verhindert Verderben.'},
  air:{n:'Luftfilter',c:'Versorgung',m:200,t:20,use:1,job:'Technik',d:'Luft für 4 weitere Personen je Stufe. Schützt vor Gas und Seuchen.'},
  bike:{n:'Fahrradgenerator',c:'Energie',m:60,t:10,gen:1,d:'Strom durch Strampeln. Braucht Personal für volle Leistung.'},
  diesel:{n:'Dieselgenerator',c:'Energie',m:240,t:20,gen:7,noise:7,job:'Technik',d:'Stark, aber laut. Verbraucht Treibstoff.'},
  bio:{n:'Biogas',c:'Energie',m:260,t:24,gen:3.5,d:'Macht Abfall zu Strom. Mehr Bewohner, mehr Gas.'},
  turbine:{n:'Wasserturbine',c:'Energie',m:480,t:40,gen:8,d:'Nur auf oder neben Grundwasser.'},
  geo:{n:'Geothermie',c:'Energie',m:900,t:80,gen:15,need:'e4',d:'Nur ab Ebene 28. Läuft ewig und leise.'},
  reactor:{n:'Mini-Reaktor',c:'Energie',m:2600,t:180,gen:40,need:'e5',job:'Technik',d:'Enorme Leistung. Kann ohne Personal schmelzen.'},
  battery:{n:'Batterieraum',c:'Energie',m:180,t:22,use:0,d:'Speichert 60 kWh je Stufe.'},
  work:{n:'Werkstatt',c:'Technik',m:220,t:15,use:1,out:{mat:.32},needs:1,noise:2,job:'Technik',d:'Stellt Material her und repariert nachts. Braucht Personal.'},
  lab:{n:'Forschungslabor',c:'Technik',m:380,t:30,use:1.6,out:{rp:.3},needs:1,job:'Forschung',d:'Erzeugt Forschungspunkte. Braucht Personal.'},
  radio:{n:'Funkraum',c:'Technik',m:260,t:24,use:.8,d:'Genaue Ausbruchsprognose, Kontakt zu anderen Bunkern, ab Stufe 5 Evakuierung.'},
  drone:{n:'Drohnenhangar',c:'Technik',m:700,t:60,use:2,out:{mat:.12,food:.06,ammo:.1},d:'Drohnen bringen täglich Fundstücke.'},
  garage:{n:'Garage',c:'Technik',m:500,t:50,use:.4,d:'Fahrzeuge für Expeditionen: Fahrrad, Pick-up, Panzerwagen.'},
  armory:{n:'Waffenkammer',c:'Verteidigung',m:320,t:30,use:.4,out:{ammo:.22},job:'Kampf',d:'Stellt Munition her. +20 % Schaden je Stufe.'},
  lock:{n:'Schleuse',c:'Verteidigung',m:260,t:35,use:.5,d:'Entdeckt Bisse bei Heimkehrern und Fremden. Verstärkt die Panzertür.'},
  watch:{n:'Überwachungsraum',c:'Verteidigung',m:300,t:25,use:1.2,d:'Zeigt die nächste Welle und warnt vor Gräbern und Verrätern.'},
  train:{n:'Trainingsraum',c:'Verteidigung',m:260,t:25,use:.4,d:'Bewohner sammeln schneller Erfahrung und kämpfen besser.'},
  jail:{n:'Gefängniszelle',c:'Verteidigung',m:120,t:30,use:.1,d:'Sperrt Verräter und Banditen ein.'},
  panic:{n:'Panikraum',c:'Verteidigung',m:420,t:70,use:.2,d:'Hier überleben Bewohner, wenn der Bunker fällt.'}
};
const SURF={
  door:{n:'Panzertür',m:180,t:30,hp:700,d:'Die letzte Barriere vor dem Bunker.'},
  fence:{n:'Zaun',m:60,t:12,hp:180,d:'Hält Zombies kurz auf.'},
  wall:{n:'Mauer',m:200,t:45,hp:520,d:'Massiver Schutz um das Haus.'},
  wire:{n:'Stacheldraht',m:80,t:12,d:'Verlangsamt und verletzt.'},
  spikes:{n:'Stachelgruben',m:110,t:20,d:'Schaden bei jedem Schritt.'},
  mines:{n:'Minen',m:90,t:10,stock:1,d:'3 Stück. Zünden mit dem Fallen-Knopf.'},
  grenades:{n:'Granaten',m:110,t:6,stock:1,d:'3 Stück. Während des Angriffs werfen.'},
  efence:{n:'Elektrozaun',m:350,t:30,hp:260,need:'v3',d:'Röstet alles, was ihn berührt. Braucht Strom.'},
  lights:{n:'Scheinwerfer',m:140,t:15,d:'+10 % Schaden je Stufe. Braucht Strom.'},
  turret:{n:'Geschützturm',m:450,t:40,need:'v2',d:'Schießt selbst. Braucht Strom und Munition.'},
  flame:{n:'Flammenwerfer',m:500,t:45,need:'v4',d:'Verbrennt Gegner am Haus. Braucht Treibstoff.'},
  exit:{n:'Notausgang',m:300,t:50,max:1,d:'Fällt der Bunker, entkommt ein Teil der Bewohner einmalig.'},
  solar:{n:'Solaranlage',m:260,t:18,d:'3 kW je Stufe bei Tag. Kann zerstört werden.'},
  wind:{n:'Windrad',m:240,t:22,d:'Bis 4 kW je Stufe, abhängig vom Wetter.'}
};
const DECO=[{id:'poster',n:'Poster',m:40},{id:'lights',n:'Lichterketten',m:70},{id:'plants',n:'Topfpflanzen',m:90},{id:'vinyl',n:'Plattenspieler',m:160},{id:'paint',n:'Bunte Wände',m:220},{id:'aquarium',n:'Aquarium',m:320}];

const BRANCH={e:'Energie',v:'Verteidigung',s:'Versorgung',g:'Graben'};
const TECH={
  e1:['Dicke Kabel','+10 % Stromerzeugung'],e2:['Sparlampen','−20 % Verbrauch'],e3:['Akkutechnik','+50 % Speicher'],e4:['Tiefenwärme','Schaltet Geothermie frei'],e5:['Kernspaltung','Schaltet Mini-Reaktor frei'],e6:['Intelligentes Netz','+25 % Stromerzeugung'],
  v1:['Zielwasser','+30 % eigener Schaden'],v2:['Automatik','Schaltet Geschütztürme frei'],v3:['Hochspannung','Schaltet Elektrozaun frei'],v4:['Brandwaffen','Schaltet Flammenwerfer frei'],v5:['Stahllegierung','+40 % Haltbarkeit'],v6:['Splittergranaten','Doppelter Granatenradius'],
  s1:['Rationierung','−15 % Nahrungsverbrauch'],s2:['Pflanzenlicht','+30 % Nahrung'],s3:['Wasserkreislauf','−25 % Wasserverbrauch'],s4:['Antiserum','Bisse sind heilbar'],s5:['Stapeltechnik','+50 % Lagerplatz'],s6:['Superknolle','+50 % Nahrung'],
  g1:['Hebeltechnik','+30 % Grabkraft'],g2:['Statik','Einstürze viel seltener'],g3:['Geoscan','Zeigt Funde in der Nähe'],g4:['Grabroboter','Gräbt Markierungen selbst'],g5:['Sprengmeister','Größere Sprengungen'],g6:['Diamantkopf','+60 % in tiefen Schichten']};

const CHARS={
  bau:{n:'Bauarbeiterin',j:'Graben',plus:'Gräbt 50 % stärker',minus:'Wenig Startgeld',c:'#d8692f'},
  elektro:{n:'Elektriker',j:'Technik',plus:'Energie-Räume 35 % günstiger',minus:'Schwach im Kampf',c:'#4d8f8a'},
  soldat:{n:'Ex-Soldat',j:'Kampf',plus:'Doppelte Munition, mehr Schaden',minus:'Hoher Verdacht',c:'#6f7748'},
  arzt:{n:'Ärztin',j:'Medizin',plus:'Heilt doppelt so gut',minus:'Gräbt langsamer',c:'#d9d4c6'},
  prepper:{n:'Prepper',j:'Garten',plus:'Doppelte Startvorräte',minus:'Anwerben ist schwer',c:'#7d5a3a'},
  call:{n:'Callcenter-Agent',j:'Handel',plus:'Wirbt leicht an, 20 % Rabatt',minus:'Zwei linke Hände: Bauen kostet mehr',c:'#b8456b'}};
const JOBS=['Koch','Medizin','Technik','Garten','Forschung','Kampf','Graben','Handel'];
const JOBN={Koch:'Küche',Medizin:'Medizin',Technik:'Mechanik',Garten:'Gartenbau',Forschung:'Wissenschaft',Kampf:'Sicherheit',Graben:'Bergbau',Handel:'Handel'};
const NAMES='Mila,Jonas,Aylin,Emre,Lena,Tarek,Nora,Milan,Sofia,Luka,Amira,Felix,Zoe,Karim,Greta,Matteo,Jana,Ravi,Elif,Oskar,Priya,Theo,Dana,Viktor,Ines,Samir,Hanna,Leo,Marta,Niko'.split(',');
const STRONG=['kräftig','geduldig','furchtlos','geschickt','humorvoll','zäh'], WEAK=['ängstlich','verfressen','streitsüchtig','kränklich','tollpatschig','Langschläfer'];
const STORY=['hat früher Züge gefahren','stand nachts immer am Fenster','hat alles verloren und fängt neu an','sucht noch nach der Schwester','hat ein Restaurant geleitet','war bei der Freiwilligen Feuerwehr','spricht im Schlaf','sammelt alte Schlüssel'];

const ZT={
  walk:{n:'Schlurfer',hp:22,v:17,d:4,s:1,c:'#7d8f62'},
  run:{n:'Renner',hp:15,v:46,d:3.5,s:.92,c:'#a08a5c'},
  tank:{n:'Panzer-Zombie',hp:130,v:11,d:15,s:1.4,c:'#5d6b58'},
  spit:{n:'Spucker',hp:24,v:15,d:5,s:1,c:'#8fae3f',range:90},
  dig:{n:'Gräber',hp:34,v:15,d:5,s:1,c:'#7d6248'},
  scream:{n:'Schreier',hp:26,v:20,d:2,s:1.05,c:'#b9a6ad'},
  boss:{n:'Koloss',hp:620,v:9,d:34,s:2.1,c:'#6b4c52'},
  zero:{n:'Patient Null',hp:420,v:22,d:20,s:1.5,c:'#c9c4d6'}};

const FINDS={
  iron:{n:'Eisenader',r:{mat:14},c:'#b0805f'},copper:{n:'Kupferader',r:{mat:9,money:60},c:'#d9824a'},coal:{n:'Kohle',r:{fuel:9},c:'#17130f'},
  crystal:{n:'Kristalle',r:{crystal:4},c:'#8fe0d2'},fossil:{n:'Fossil',r:{money:260},c:'#e2d3ae'},chest:{n:'Schatzkiste',r:{money:200,mat:15},c:'#e0a640'},
  water:{n:'Grundwasser',c:'#4fa3b8'},gas:{n:'Gasblase',c:'#a9b84a',bad:1},bomb:{n:'Blindgänger',c:'#7c8576',bad:1},rats:{n:'Rattennest',c:'#8a6a5c',bad:1},
  metro:{n:'Alte U-Bahn',c:'#c9b36a'},sewer:{n:'Kanalisation',c:'#6d8a66'},ww2:{n:'Weltkriegsbunker',c:'#9aa07e'},cave:{n:'Tropfsteinhöhle',c:'#7bd0a8'},lab:{n:'Versiegeltes Labor',c:'#e9efe9'}};

const LOCS={
  market:{n:'Supermarkt',risk:14,h:5,l:{food:[16,34],water:[10,24]}},
  pharm:{n:'Krankenhaus',risk:26,h:7,l:{med:[7,16],water:[4,10]}},
  gas:{n:'Tankstelle',risk:18,h:5,l:{fuel:[10,24],food:[3,8]}},
  hard:{n:'Baumarkt',risk:20,h:6,l:{mat:[35,70]}},
  police:{n:'Polizeiwache',risk:32,h:7,l:{ammo:[30,60],med:[1,4]}},
  uni:{n:'Universität',risk:34,h:8,l:{rp:[7,14],crystal:[1,4]}},
  mil:{n:'Militärbasis',risk:48,h:10,l:{ammo:[45,90],mat:[30,60],crystal:[3,8],grenades:[2,4]}}};
const CARS=[{n:'Zu Fuß',r:0,m:1},{n:'Fahrrad',r:4,m:1.15,cost:{mat:20}},{n:'Pick-up',r:9,m:1.6,cost:{mat:90},fuel:3},{n:'Panzerwagen',r:20,m:2,cost:{mat:240,crystal:6},fuel:6}];
const BOONS={geld:['Erspartes','+250 € Startgeld'],kraft:['Ausdauer','+4 Energie pro Tag'],mat:['Alte Bestände','+25 Material zum Start'],vorrat:['Notpaket','+12 Nahrung und Wasser'],wissen:['Tagebuch','+4 Forschungspunkte'],ruhe:['Gute Ausrede','−10 % Verdacht']};
const ACH={
  dig10:['Maulwurf','30 Felder graben'],deep:['Tief unten','Ebene 28 erreichen'],room10:['Architekt','10 Räume besitzen'],max:['Perfektion','Einen Raum auf Stufe 5 bringen'],
  outbreak:['Es beginnt','Den Ausbruch erleben'],d40:['Zehn Nächte','Tag 40 erreichen'],d60:['Überlebenskünstler','Tag 60 erreichen'],kill100:['Aufräumdienst','100 Zombies ausschalten'],kill500:['Legende','500 Zombies ausschalten'],
  boss:['Riesentöter','Einen Koloss besiegen'],crew:['Volles Haus','10 Bewohner gleichzeitig'],lab:['Was klopft da?','Das Labor öffnen'],cure:['Hoffnung','Das Heilmittel entwickeln'],evac:['Rotorblätter','Evakuiert werden'],bomb:['Ruhige Hand','Einen Blindgänger entschärfen']};
const NEWS=[
  [1,'Radio: Das Wetter bleibt freundlich. In Übersee rätseln Ärzte über ein Fieber.'],[2,'Chat: „Bist du heute Abend beim Grillen dabei?“'],[4,'Radio: Fieberfälle in drei Hafenstädten. Kein Grund zur Sorge.'],[6,'Chat: „Warum liegt bei dir so viel Erde im Garten?“'],
  [8,'Radio: Klinik meldet aggressive Patienten.'],[10,'Radio: Behörden raten, Hände zu waschen.'],[12,'Chat: „Mein Kollege hat jemanden gebissen. Kein Witz.“'],[14,'Radio: Erste Flughäfen schließen.'],[16,'Radio: Das Virus greift das Gehirn an, sagt eine Forscherin. Die Sendung bricht ab.'],
  [18,'Chat: „Die Regale sind leer. Hast du noch Nudeln?“'],[20,'Radio: Ausgangssperre ab 22 Uhr. Plünderungen in der Innenstadt.'],[22,'Radio: Bitte rufen Sie bei Bissen NICHT Ihre Angehörigen.'],[24,'Chat: „Mama macht die Tür nicht mehr auf. Sie kratzt nur.“'],[26,'Radio: Das Militär zieht sich aus der Stadt zurück.'],[28,'Radio: … bleiben Sie … nicht … nach draußen …'],[29,'Chat: „Du wusstest es, oder?“']];
