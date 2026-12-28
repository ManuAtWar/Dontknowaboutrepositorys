class_name Events
## Zufallsereignisse mit Entscheidungen. s = Zusatztext, c = Kosten, f = Folge (Rückgabe: Antworttext)
static func hurt(p, n: float) -> void: p.hp = maxf(5, p.hp - n)
static func mood(n: float) -> void:
	for p in G.home(): p.moral = clampf(p.moral + n, 0, 100)
static func ev(t: String, x: String, o: Array) -> Dictionary: return {"t": t, "x": x, "o": o}
static func quarrel(a, b) -> Dictionary:
	return ev("Streit", "%s und %s schreien sich an. Es geht um Socken, eigentlich aber um alles." % [a.n, b.n], [
		{"t": "%s recht geben" % a.n, "f": func(): a.moral += 8; b.moral -= 15}, {"t": "%s recht geben" % b.n, "f": func(): b.moral += 8; a.moral -= 15},
		{"t": "Beide putzen das Bad", "s": "Moral leidet, Streit endet", "f": func(): a.moral -= 5; b.moral -= 5; G.S.rel[G.rel_key(a, b)] = 0}])
static func radio(e, P: Array) -> void:
	var l: String = P[0].n
	var a := func(): e.bonus = 1.7; e.risk += 15
	var b := func(): e.left += 3; e.risk -= 5
	var c := func(): e.risk += 10; e.kid = 1
	var d := func():
		for p in P: p.moral -= 15
	G.ask(G.pick([
		ev("Funkspruch", "%s meldet sich: „Hier ist eine verschlossene Hintertür. Dahinter könnte viel liegen. Oder viele.“" % l, [{"t": "Aufbrechen", "s": "Mehr Beute, +15 % Risiko", "f": a}, {"t": "Finger weg", "s": "Sicher weitermachen", "f": func(): e.risk -= 3}]),
		ev("Funkspruch", "%s flüstert: „Eine Horde auf der Straße. Wir könnten warten oder durchrennen.“" % l, [{"t": "Warten", "s": "Dauert 3 Stunden länger", "f": b}, {"t": "Durchrennen", "s": "+12 % Risiko", "f": func(): e.risk += 12}]),
		ev("Funkspruch", "%s hört ein Kind hinter einer Wand weinen." % l, [{"t": "Nachsehen", "s": "+10 % Risiko", "f": c}, {"t": "Weitergehen", "s": "Schlechtes Gewissen", "f": d}])]))
static func make(k: String):
	var S = G.S; var H := G.home()
	match k:
		"police":
			var a := func():
				if G.chance(0.5): S.sus -= 35; return "„Schön, im Herbst.“ Sie glauben es. Knapp."
				S.sus += 5; S.energy = maxf(0, S.energy - 15); return "Sie wollen den Bauantrag sehen. Das kostet dich den halben Tag."
			var b := func():
				if G.chance(0.7): S.sus -= 40; return "Du schenkst eine Flasche her. Alle zufrieden."
				return "Sie trinken nicht im Dienst. Und schreiben alles auf."
			return ev("Polizei am Gartentor", "„Guten Tag. Nachbarn melden Lärm und Berge von Erde. Was bauen Sie da eigentlich?“", [{"t": "„Einen Pool!“", "s": "50 % Erfolg", "f": a}, {"t": "„Einen Weinkeller.“", "s": "70 % Erfolg", "c": {"money": 80}, "f": b}, {"t": "Bestechen", "c": {"money": 300}, "f": func(): S.sus -= 60; return "Ein Umschlag wechselt den Besitzer. Man hat nichts gesehen."}])
		"raid": return ev("Hausdurchsuchung", "Zu viele Meldungen. Sie finden den Schacht und beschlagnahmen, was sie tragen können.", [{"t": "Zähne zusammenbeißen", "f": func(): S.res.money *= 0.6; S.res.ammo *= 0.3; S.res.mat *= 0.7; S.sus = 30.0; S.energy = 0.0; return "Geldstrafe, Munition weg, Tag vorbei. Aber den Bunker halten sie für einen verrückten Keller."}])
		"neighbor":
			var a := func():
				if G.chance(0.6) and S.ppl.size() < G.C.maxPeople: var p = G.person({"sec": ""}); S.ppl.append(p); return "%s glaubt dir, packt eine Tasche und zieht in den Keller." % p.n
				S.sus += 20; return "Du wirst ausgelacht. Bis zum Abend weiß es die ganze Straße."
			return ev("Neugierige Nachbarschaft", "Am Zaun steht jemand von nebenan. „Sag mal ehrlich. Weißt du etwas, das wir nicht wissen?“", [{"t": "Einweihen", "s": "Neue Person oder Panik", "f": a}, {"t": "Abwimmeln", "f": func(): S.sus += 5; return "„Na dann.“ Der Vorhang nebenan bewegt sich noch lange."}])
		"debt":
			var a := func():
				if G.chance(0.4): return "Er geht. Er kommt morgen wieder."
				hurt(S.ppl[0], 45); S.res.money *= 0.4; S.loan = 0; return "Die Tür hält nicht. Das Geld ist weg, zwei Rippen auch."
			return ev("Der Geldeintreiber", "Dein Kredit ist fällig: %d €. Der Mann an der Tür hat sehr breite Schultern." % G.C.loanBack, [{"t": "Zahlen", "c": {"money": G.C.loanBack}, "f": func(): S.loan = 0; return "„Angenehm, mit Ihnen Geschäfte zu machen.“"}, {"t": "Material mitnehmen lassen", "s": "Hälfte von Material und Geld weg", "f": func(): S.res.mat *= 0.5; S.loan = 0; S.res.money *= 0.5; return "Er nimmt mit, was in den Lieferwagen passt."}, {"t": "Tür zu und Licht aus", "s": "Riskant", "f": a}])
		"dog": return ev("Ein streunender Hund", "Er sitzt vor der Luke, zittert und hat ein halbes Ohr. Er geht nicht weg.", [{"t": "Aufnehmen", "s": "Hebt die Moral, beißt im Kampf mit", "f": func(): S.pets["hund"] = 1; return "Er bekommt eine Decke und den Namen Bunker."}, {"t": "Wegschicken", "f": func(): mood(-8); return "Er sieht sich noch dreimal um."}])
		"cat": return ev("Katze im Lüftungsschacht", "Irgendwie ist sie hereingekommen. Sie tut so, als gehöre ihr alles.", [{"t": "Sie bleibt", "s": "Hält Ratten fern", "f": func(): S.pets["katze"] = 1; return "Sie sucht sich das beste Bett aus."}, {"t": "Raussetzen", "f": func(): return "Sie verschwindet beleidigt."}])
		"sale": return ev("Räumungsverkauf", "Ein Baumarkt schließt „wegen Krankheit im Team“. 60 Material zum halben Preis.", [{"t": "Zuschlagen", "c": {"money": 140}, "f": func(): G.add("mat", 60)}, {"t": "Lieber nicht"}])
		"overtime": return ev("Anruf von der Arbeit", "Die Hälfte der Belegschaft fehlt. Doppelte Bezahlung, wenn du heute einspringst.", [{"t": "Einspringen", "s": "−15 Energie, +350 €", "f": func(): S.energy = maxf(0, S.energy - 15); S.res.money += 350}, {"t": "Krankmelden", "f": func(): return "„Du auch?“, fragt die Stimme leise."}])
		"looters": return ev("Plünderer im Garten", "Drei Gestalten mit Brechstangen. Sie haben dein Vorratsregal gesehen.", [{"t": "Drohen", "c": {"ammo": 5}, "f": func(): return "Ein Schuss in die Luft genügt. Heute noch."}, {"t": "Teilen", "c": {"food": 12}, "f": func(): S.sus -= 5; return "Sie nehmen die Dosen und nicken. Einer sagt sogar danke."}, {"t": "Verstecken", "f": func(): S.res.mat *= 0.75; return "Sie räumen den Schuppen leer."}])
		"stranger":
			var p = G.person(); var b := G.chance(0.28); var lock: bool = G.lvl_of("lock") > 0
			var a := func():
				if S.ppl.size() >= G.C.maxPeople: return "Es gibt keinen Platz mehr. Die Luke bleibt zu."
				if b and lock and not G.has("s4"): return "Die Schleuse schlägt an: ein Biss. %s versteht es, bevor du es aussprichst, und geht." % p.n
				if b and not lock: p.bite = G.rnd(1, 3)
				S.ppl.append(p); return "%s ist drin. Neue Fähigkeit im Bunker: %s." % [p.n, D.JOBN[p.j]]
			return ev("Es klopft an der Luke", "„Bitte. Ich heiße %s. Ich kann arbeiten: %s.“ %s" % [p.n, D.JOBN[p.j], "Ein Ärmel ist auffällig fest umwickelt." if b and G.chance(0.6) else "Die Stimme zittert vor Kälte."], [{"t": "Hereinlassen", "s": "Die Schleuse prüft auf Bisse" if lock else "Ohne Schleuse ein Risiko", "f": a}, {"t": "Vorräte durchreichen", "s": "Moral steigt", "c": {"food": 6}, "f": func(): mood(5)}, {"t": "Still bleiben", "f": func(): mood(-6); return "Nach zehn Minuten hört das Klopfen auf."}])
		"trader": return ev("Die Händlerin", "Eine Gestalt mit Gasmaske und Bollerwagen. „Tausche alles. Frage nichts.“", [{"t": "30 Munition", "c": {"mat": 40}, "f": func(): G.add("ammo", 30)}, {"t": "8 Medizin", "c": {"mat": 30}, "f": func(): G.add("med", 8)}, {"t": "5 Kristalle", "c": {"food": 20}, "f": func(): G.add("crystal", 5)}, {"t": "Heute nichts"}])
		"bandits":
			var a := func():
				if G.chance(0.45 + H.filter(func(p): return p.job == "guard").size() * 0.15): G.add("mat", 35); return "Sie fliehen und lassen ihren Karren stehen: +35 Material."
				var v = G.pick(H); hurt(v, 40); return "%s wird getroffen, aber sie ziehen ab." % v.n
			return ev("Banditen", "„Schönes Loch habt ihr da. 30 % von allem, oder wir rufen die Toten.“ Einer hält eine Autohupe hoch.", [{"t": "Zahlen", "s": "−30 % Nahrung und Wasser", "f": func(): S.res.food *= 0.7; S.res.water *= 0.7; return "Sie zählen langsam und grinsen viel."}, {"t": "Schießen", "c": {"ammo": 15}, "f": a}, {"t": "Luke zu", "s": "Heute Nacht kommen mehr", "f": func(): S.flags["horn"] = 1; S.surf.door.hp *= 0.7; return "Die Hupe dröhnt stundenlang. Die Panzertür bekommt Beulen."}])
		"filter":
			var a := func():
				var p = G.pick(H)
				if G.chance(0.5): hurt(p, 30); return "%s löst ihn. Und verliert fast zwei Finger." % p.n
				return "%s löst ihn mit einem Löffel. Legendär." % p.n
			return ev("Filterausfall", "Die Luft schmeckt nach Metall. Ein Lüfter hat sich verklemmt.", [{"t": "Ersatzteil einbauen", "c": {"mat": 20}, "f": func(): return "Der Lüfter surrt wieder. Alle atmen hörbar auf."}, {"t": "Mit der Hand lösen", "s": "Riskant", "f": a}])
		"plague":
			var a := func():
				for p in H: p.sick = 0
				return "Am Abend sinkt das Fieber."
			var b := func(): mood(-12); var p = G.pick(H); p.sick = 1; return "Nur %s wird richtig krank." % p.n
			var c := func():
				for p in H:
					if G.chance(0.5): p.sick = 1
			return ev("Seuche", "Drei Leute husten im gleichen Takt. Das ist nicht das Virus, aber schön ist es auch nicht.", [{"t": "Medizin für alle", "c": {"med": 5}, "f": a}, {"t": "Quarantäne", "s": "Moral sinkt", "f": b}, {"t": "Aussitzen", "f": c}])
		"music":
			var a := func():
				mood(18)
				for p in H: p.calm = minf(100, p.calm + 15)
				return "Für eine Stunde ist es einfach nur ein Abend unter Leuten."
			return ev("Musik im Bunker", "Jemand hat eine Gitarre mit vier Saiten gefunden. Man hört sie bis in den Lüftungsschacht.", [{"t": "Fest feiern", "s": "Viel Moral", "c": {"food": 10}, "f": a}, {"t": "Leise, bitte", "f": func(): mood(-4)}])
		"crash":
			var a := func():
				var p = G.pick(H)
				if G.chance(0.55): G.gain({"ammo": 35, "med": 5, "grenades": 2}); return "%s schleppt Kisten zurück: 35 Munition, 5 Medizin, 2 Granaten." % p.n
				hurt(p, 45); G.add("ammo", 12); return "Die Toten waren schneller. %s kommt verletzt mit 12 Munition zurück." % p.n
			return ev("Hubschrauberabsturz", "Hinter den Feldern steigt Rauch auf. Das Wrack trägt Militärzeichen.", [{"t": "Sofort hin", "s": "Riskant, gute Beute", "f": a}, {"t": "Zu gefährlich"}])
		"breakdown":
			var L := H.filter(func(p): return not p.me and (p.calm < 20 or p.moral < 20))
			if L.is_empty(): return null
			var p = L[0]
			var a := func():
				p.calm += 35; p.moral += 20
				if G.chance(0.2): hurt(p, 25); return "Es wird knapp, aber der Himmel war es wert."
				return "Sterne. So viele wie nie, seit die Stadt dunkel ist."
			return ev("%s hält es nicht mehr aus" % p.n, "%s steht an der Luke und dreht am Rad. „Ich muss raus. Nur eine Minute. Ich muss den Himmel sehen.“" % p.n, [{"t": "Zusammen kurz hochgehen", "s": "Etwas Risiko", "f": a}, {"t": "Festhalten", "f": func(): p.moral -= 10; p.calm += 10; return "%s spricht den Rest des Tages kein Wort." % p.n}, {"t": "Gehen lassen", "f": func(): S.ppl.erase(p); return "Die Luke schließt sich. %s kommt nicht zurück." % p.n}])
		"letter":
			var p = G.pick(H.filter(func(z): return not z.me))
			if p == null: return null
			return ev("Ein Brief", "%s hat einen Brief geschrieben, den nie jemand zustellen wird, und fragt, ob du zuhörst." % p.n, [{"t": "Zuhören", "s": "−5 Energie", "f": func(): S.energy = maxf(0, S.energy - 5); p.moral += 25; p.grief = 0.0; return "Am Ende ist es still. Eine gute Stille."}, {"t": "Keine Zeit", "f": func(): p.moral -= 8}])
		"iron":
			var r = S.rivals[1]
			var a := func():
				r.rel -= 15
				if G.chance(0.5 + G.on_lvl("armory") * 0.08): G.gain({"ammo": 25, "fuel": 12, "mat": 20}); return "Ihr gewinnt. Beute: Munition, Treibstoff, Material."
				S.surf.door.hp *= 0.5; var v = G.pick(H); hurt(v, 35); return "Sie ziehen ab, aber die Tür ist halb zerstört und %s verletzt." % v.n
			var b := func():
				if S.ch == "call" or H.any(func(p): return p.j == "Handel") or G.chance(0.35): r.rel += 20; G.add("fuel", 6); return "Zwanzig Minuten reden, null Schüsse. Sie lassen sogar einen Kanister da. (+6 Treibstoff)"
				r.rel -= 10; G.add("food", -15); return "Sie lachen und nehmen 15 Nahrung mit."
			return ev("Die Eisernen", "Fünf Leute in Motorradleder. „Euer Bunker gefällt uns. Tribut oder Krieg?“", [{"t": "Tribut zahlen", "c": {"mat": 50}, "f": func(): r.rel += 25; return "„Klug.“ Sie notieren sich euren Namen freundlicher."}, {"t": "Kämpfen", "c": {"ammo": 20}, "f": a}, {"t": "Verhandeln", "s": "Handelstalent hilft", "f": b}])
	return null
static func fresh(k: String, d: int) -> bool: return G.S.day - G.S.last.get(k, -99) >= d
static func fire(k: String) -> void:
	var o = make(k)
	if o != null: G.S.last[k] = G.S.day; G.ask(o)
static func roll(_h: int) -> void:
	var S = G.S
	if G.modal != null or G.queue.size() or S.tut < 6: return
	var H := G.home(); var weak := H.any(func(p): return not p.me and (p.calm < 20 or p.moral < 20)); var L := []
	if S.phase == "prep":
		if S.sus >= 95: fire("raid"); return
		if S.sus >= 50 and fresh("police", 3): fire("police"); return
		if S.loan and S.day >= G.C.loanDay: fire("debt"); return
		if S.day < 3 or not G.chance(0.26): return
		L = ["neighbor", "sale", "overtime"]
		if S.day > 6 and not S.pets.has("hund"): L.append("dog")
		if S.day >= 18: L.append_array(["looters", "looters"])
		L = L.filter(func(k): return fresh(k, 7))
	else:
		if weak and fresh("breakdown", 4): fire("breakdown"); return
		if H.is_empty() or not G.chance(0.3): return
		L = ["stranger", "stranger", "trader", "bandits", "music", "crash", "letter"]
		if G.lvl_of("air"): L.append("filter")
		if H.size() > 4: L.append("plague")
		if G.night() > 4 and S.rivals[1].rel < 30: L.append("iron")
		if not S.pets.has("hund"): L.append("dog")
		if not S.pets.has("katze"): L.append("cat")
		L = L.filter(func(k): return fresh(k, 5))
	if L.size(): fire(G.pick(L))
