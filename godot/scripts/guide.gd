class_name Guide
## Tutorial, Ziele, einmalige Tipps und Bauempfehlungen.
const FOOD := ["hydro", "shroom", "coop", "insect"]
static func has_room(a: Array) -> bool: return G.X.rooms.any(func(q): return a.has(q.o.t))
static func own_power() -> float: return G.X.gen - G.X.grid
static func tut_on() -> bool: return not G.demo and not G.S.is_empty() and G.S.tut < 6
## [Text, markierter Knopf]
static func step() -> Array:
	var u = G.ui; var s = u.sheet
	match G.S.tut:
		0: return ["Tippe auf das leuchtende Feld und grabe. Gedrückt halten geht auch.", ""]
		1: return ["Da unten glitzert etwas. Grabe weiter!", ""]
		2:
			var c := G.room_cost("sleep", 0)
			for k in c: G.S.res[k] = maxf(G.S.res[k], c[k])
			if G.world.mode.has("t"): return ["Tippe auf ein leuchtendes Feld.", ""]
			return ["Wähle den Schlafraum.", "room:sleep"] if s == "build" else ["Jetzt dein erster Raum. Öffne „Bauen“.", "tab:build"]
		3:
			G.S.energy = maxf(G.S.energy, G.C.workEnergy)
			if s != "map": return ["Du brauchst Geld. Öffne „Stadt“.", "tab:map"]
			return ["Tippe auf „Arbeiten gehen“. Das kostet Energie und bringt Geld.", "work" if u.mtab == "work" else "mt:work"]
		4:
			G.S.res.money = maxf(G.S.res.money, 60)
			if s != "map": return ["Öffne „Stadt“, um einzukaufen.", "tab:map"]
			return ["Kaufe 10 Nahrung. Preise steigen jeden Tag.", "buy:food:10"] if u.mtab == "shop" else ["Wechsle zu „Einkaufen“.", "mt:shop"]
	return ["Schließe das Menü.", "close"] if s else ["Energie verbraucht? Dann beende den Tag. Am Morgen ist sie wieder voll.", "skip"]
static func step_ok() -> bool:
	match G.S.tut:
		0: return G.cell(4, 1).d
		1: return G.cell(4, 2).d
		2: return G.X.rooms.size() > 0
		3: return G.fl("job")
		4: return G.fl("shop")
	return G.S.day > 1
static var GOALS := [
	["Baue einen Wasserfilter", func(): return has_room(["filter"]), {"money": 80}, "b:Versorgung"],
	["Baue eine Nahrungsquelle, z. B. eine Pilzzucht", func(): return has_room(FOOD), {"money": 80}, "b:Versorgung"],
	["Besorge dir eine Spitzhacke", func(): return G.S.tool > 0, {"mat": 20}, "dig"],
	["Überzeuge jemanden, mitzukommen", func(): return G.S.ppl.size() > 1, {"food": 15, "water": 15}, "m:folk"],
	["Baue eine eigene Stromquelle", func(): return own_power() > 0.4, {"money": 120}, "b:Energie"],
	["Kaufe eine Schrotflinte", func(): return G.S.guns.has("shotgun"), {"ammo": 25}, "b:Waffen"],
	["Verstärke die Panzertür auf Stufe 2", func(): return G.S.surf.door.l > 1, {"ammo": 20}, "b:Verteidigung"],
	["Baue ein Forschungslabor", func(): return has_room(["lab"]), {"rp": 5}, "b:Technik"],
	["Stelle einen Zaun oder eine Mauer auf", func(): return G.S.surf.has("fence") or G.S.surf.has("wall"), {"mat": 25}, "b:Verteidigung"],
	["Sammle 60 Munition", func(): return G.S.res.ammo >= 60 or G.S.phase == "after", {"med": 4}, "m:black"],
	["Lagere je 80 Nahrung und Wasser", func(): return G.S.res.food >= 79.5 and G.S.res.water >= 79.5 or G.S.phase == "after", {"fuel": 10}, "m:shop"],
	["Überstehe den Ausbruch", func(): return G.S.phase == "after" and G.night() >= 1, {"mat": 40, "ammo": 20}, ""],
	["Baue eine Krankenstation", func(): return has_room(["medbay"]), {"med": 6}, "b:Leben"],
	["Schicke eine Expedition los", func(): return G.S.exps.size() > 0 or G.fl("expd"), {"ammo": 20}, "m:exp"],
	["Baue einen Geschützturm (Forschung: Automatik)", func(): return G.S.surf.has("turret"), {"ammo": 40}, "tech"],
	["Überlebe die große Horde in Nacht 5", func(): return G.S.phase == "after" and G.night() >= 6, {"mat": 60, "crystal": 3}, ""],
	["Grabe bis Ebene 20", func(): return G.X.deep >= 19, {"crystal": 6}, "dig"],
	["Besiege einen Koloss", func(): return G.S.stats.boss > 0, {"mat": 80, "med": 6}, ""],
	["Überlebe bis Tag 60, heile das Virus oder rufe die Evakuierung", func(): return G.S.won, {"crystal": 10}, "tech"]]
static func rew(r: Dictionary) -> String:
	var L := []
	for k in r: L.append("+%d %s" % [r[k], "€" if k == "money" else "Forschung" if k == "rp" else "Granaten" if k == "grenades" else D.RES[k]])
	return ", ".join(L)
static var TIPS := {
	"crew": ["Dein Bunker wächst", "Neue Bewohner suchen sich ihre Aufgabe selbst. Willst du selbst bestimmen, ziehe sie einfach in einen Raum.", func(): return G.S.ppl.size() > 1],
	"bub": ["Sammeln lohnt sich", "Über Räumen erscheinen runde Blasen. Tippe sie an: Das ist ein Extra zusätzlich zur normalen Produktion.", func(): return G.X.rooms.any(func(q): return q.o.get("b", 0.0) >= 1.5)],
	"sus": ["Die Nachbarn schauen", "Lärm, Erdhaufen und Großeinkäufe machen dich verdächtig. Ab 50 kommt die Polizei. Der Verdacht sinkt jeden Tag von allein.", func(): return G.S.phase == "prep" and G.S.sus >= 30],
	"dark": ["Zu wenig Strom", "Räume mit rotem Licht laufen nicht. Baue eine Stromquelle oder eine Batterie. Unter „Mehr“, „Vorräte und Strom“ legst du fest, was zuerst abgeschaltet wird.", func(): return G.X.dark > 0],
	"sick": ["Jemand ist krank", "Tippe die Person an und wähle „Behandeln“. Eine Krankenstation heilt von allein.", func(): return G.S.ppl.any(func(p): return p.sick)],
	"rp": ["Forschung bereit", "Du hast genug Punkte für eine Verbesserung. Du findest sie unter „Mehr“, „Forschung“.", func(): return G.S.rp >= 4 and G.S.tech.is_empty()],
	"soon": ["Noch fünf Tage", "Beim Ausbruch fällt das Stadtnetz aus. Prüfe jetzt: eigene Stromquelle, Panzertür, Waffen, Munition, Betten.", func(): return G.S.phase == "prep" and G.S.day >= 25],
	"quiet": ["Der stille Modus", "Neben dem Tempo-Knopf erscheint abends ein Lautsprecher. Er schaltet alles ab. Dann zieht die Horde vielleicht vorbei, außer in jeder fünften Nacht.", func(): return G.S.phase == "after" and G.night() >= 1 and G.S.h >= 17]}
static func tips() -> void:
	if tut_on() or G.modal != null or G.in_battle or G.seq != null or G.ui.sheet: return
	for k in TIPS:
		if not G.S.tips.has(k) and TIPS[k][2].call(): G.S.tips[k] = 1; G.ask({"t": TIPS[k][0], "x": TIPS[k][1], "o": [{"t": "Verstanden"}]}); return
static func advice() -> Array:
	var n: int = G.S.ppl.size(); var a := []; var X = G.X
	var f := func(t: String, w: String):
		if (not D.ROOMS[t].has("need") or G.has(D.ROOMS[t].need)) and not a.any(func(z): return z[0] == t): a.append([t, w])
	if X.beds < n: f.call("sleep", "Nicht alle haben ein Bett")
	if not has_room(["filter"]): f.call("filter", "Wasser, das nachkommt")
	if not has_room(FOOD): f.call("shroom", "Nahrung ganz ohne Strom")
	if X.air < n: f.call("air", "Die Luft reicht nicht für alle")
	if own_power() < X.want:
		if not has_room(["bike"]): f.call("bike", "Günstiger eigener Strom")
		else: f.call("diesel", "Mehr Strom nötig")
	if not has_room(["lab"]): f.call("lab", "Schaltet Verbesserungen frei")
	if G.S.ppl.any(func(p): return p.sick or p.hp < 60) and not has_room(["medbay"]): f.call("medbay", "Jemand braucht Hilfe")
	if not has_room(["hydro"]) and has_room(["shroom"]): f.call("hydro", "Viel mehr Nahrung")
	for q in [["store", "Mehr Platz für Vorräte"], ["battery", "Strom für die Nacht"], ["work", "Material auch nach dem Ausbruch"], ["armory", "Eigene Munition"], ["radio", "Genauer Ausbruchstag"], ["medbay", "Heilt Kranke und Verletzte"], ["common", "Bessere Stimmung"]]:
		if not has_room([q[0]]): f.call(q[0], q[1])
	if a.is_empty(): f.call("hydro", "Mehr Nahrung")
	return a.slice(0, 5)
