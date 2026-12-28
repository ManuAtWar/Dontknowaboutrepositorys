extends Node
## Spieldaten (data.json) und gemeinsame Zeichenhilfen.
var CONFIG; var LAYERS; var TOOLS; var LIFTS; var RES; var ROOMS; var SURF; var DECO; var BRANCH; var TECH
var CHARS; var JOBS; var JOBN; var NAMES; var STRONG; var WEAK; var STORY; var ZT; var FINDS; var LOCS; var CARS
var BOONS; var ACH; var NEWS; var SKIN; var HAIR; var SHIRT; var icons; var spr
var F5: Font; var F7: Font; var F8: Font
var tx := {}

const WEAPONS := {
	"pistol": {"n": "Pistole", "ic": "gun", "d": 13.0, "rate": 0.2, "mag": 12, "rel": 1.0, "ammo": 0.0, "t": "Kostet nie Munition. Gut für Kopfschüsse."},
	"shotgun": {"n": "Schrotflinte", "ic": "shot", "d": 30.0, "rate": 0.6, "mag": 6, "rel": 1.5, "ammo": 1.0, "cost": {"money": 260, "mat": 15}, "t": "Trifft ganze Gruppen und wirft sie zurück."},
	"mg": {"n": "Sturmgewehr", "ic": "mg", "d": 10.0, "rate": 0.085, "mag": 40, "rel": 1.9, "ammo": 0.4, "cost": {"money": 700, "mat": 40}, "t": "Dauerfeuer. Einfach gedrückt halten."},
	"sniper": {"n": "Präzisionsgewehr", "ic": "snip", "d": 95.0, "rate": 0.9, "mag": 5, "rel": 1.8, "ammo": 1.5, "cost": {"money": 1100, "mat": 60, "crystal": 2}, "t": "Durchschlägt alles in einer Reihe."},
	"launcher": {"n": "Granatwerfer", "ic": "gren", "d": 62.0, "rate": 0.8, "mag": 4, "rel": 2.3, "ammo": 3.0, "cost": {"money": 1700, "mat": 90, "crystal": 4}, "t": "Sprengt ganze Gruppen in die Luft."}}
const CARDS := {
	"dmg": ["Harte Ladung", "+15 % Waffenschaden", "gun"], "head": ["Ruhige Hand", "+35 % Schaden bei Kopfschüssen", "skull"], "mag": ["Großes Magazin", "+30 % Schuss pro Magazin", "ammo"],
	"reload": ["Schnelle Finger", "25 % schneller nachladen", "fast"], "save": ["Sparschütze", "Jeder vierte Schuss ist gratis", "ammo"], "door": ["Extra Stahl", "+20 % Haltbarkeit für alle Barrikaden", "lock"],
	"loot": ["Plünderer", "+35 % Beute nach jeder Nacht", "mat"], "food": ["Grüner Daumen", "+18 % Nahrung", "food"], "water": ["Klare Quelle", "+18 % Wasser", "water"], "gen": ["Gute Kontakte", "+15 % Strom", "energy"],
	"dig": ["Maulwurfsarme", "+25 % Grabkraft", "dig"], "energy": ["Frühaufsteher", "+6 Energie pro Tag", "energy"], "mood": ["Galgenhumor", "Bessere Stimmung für alle", "heart"], "heal": ["Hausapotheke", "Alle heilen schneller", "med"],
	"rp": ["Notizbuch", "+30 % Forschung", "tech"], "gren": ["Bastelstunde", "Jeden Morgen eine Granate", "gren"]}
const RELICS := [["Verrostete Taschenuhr", "Sie steht auf 19:04 Uhr."], ["Römische Münze", "Schon damals hat hier jemand gegraben."], ["Zinnsoldat", "Ihm fehlt der Kopf. Passend."], ["Grammophonplatte", "„Wir seh'n uns wieder“, zerkratzt."], ["Bärenzahn", "So lang wie dein Daumen."], ["Glasauge", "Es schaut immer zur Tür."], ["Silberner Schlüssel", "Er passt in keine deiner Türen."], ["Feldpostbrief", "„Grabt nicht tiefer“, steht am Rand."], ["Bernstein mit Mücke", "Die Mücke zuckt. Oder das Licht."], ["Alte Gasmaske", "Kindergröße."], ["Messingkompass", "Er zeigt nach unten."], ["Schwarzer Kristall", "Warm. Und er summt."]]
const PAGES := ["„14. März 1961. Man hat uns das Haus gekauft. Niemand fragt, warum ein Labor einen Vorgarten braucht.“", "„2. Juni. Patient N. ist seit neun Tagen tot. Heute hat er nach Wasser gefragt.“", "„19. Juni. Er schläft nie. Er hört uns durch den Beton. Dr. Hale redet nachts mit ihm.“", "„8. Juli. Hale ist gebissen worden. Sie sagt, es gehe ihr gut. Sie sagt es immer wieder, im selben Ton.“", "„9. Juli. Wir versiegeln Ebene 32. Das Gegenmittel ist halb fertig. Es liegt bei ihm.“", "„Letzter Eintrag. Das Grundwasser läuft durch die Kammer. In sechzig Jahren erreicht es die Stadt. Ich habe es ausgerechnet.“", "Eine Kinderzeichnung: ein Haus, darunter ein Mann. Auf der Rückseite steht deine Adresse. Und das Datum von morgen."]
const EARLY := {5: 3, 12: 5, 19: 8, 25: 11}

func _init() -> void:
	var j = fix(JSON.parse_string(FileAccess.get_file_as_string("res://data.json")))
	for k in j: set(k, j[k])
	FINDS["relic"] = {"n": "Relikt", "c": "#ffd27a"}
	ZT["bloat"] = {"n": "Aufgeblähter", "hp": 46, "v": 13, "d": 6, "s": 1.12, "c": "#9a9a5c"}
	FINDS["page"] = {"n": "Tagebuchseite", "c": "#f2e7d0"}
	F5 = load("res://fonts/barlow-condensed-latin-500-normal.woff2")
	F7 = load("res://fonts/barlow-condensed-latin-700-normal.woff2")
	F8 = load("res://fonts/barlow-condensed-latin-800-normal.woff2")

## JSON kennt nur Kommazahlen: ganze Zahlen wieder zu int machen.
func fix(v):
	if v is float: return int(v) if v == floorf(v) else v
	if v is Array: return v.map(fix)
	if v is Dictionary:
		var o := {}
		for k in v: o[k] = fix(v[k])
		return o
	return v

func t(n: String) -> Texture2D:
	if not tx.has(n): tx[n] = load("res://art/%s.png" % n)
	return tx[n]

func icon_tex(k: String) -> AtlasTexture:
	var key := "i_" + k
	if not tx.has(key):
		var a := AtlasTexture.new(); a.atlas = t("icons"); a.region = Rect2(maxi(0, icons.find(k)) * 72, 0, 72, 72); tx[key] = a
	return tx[key]

func icon(ci: CanvasItem, k: String, r: Rect2, c := Color.WHITE) -> void:
	ci.draw_texture_rect_region(t("icons"), r, Rect2(maxi(0, icons.find(k)) * 72, 0, 72, 72), c)

## Sprite mit Boden-Nullpunkt wie im Original zeichnen
func sp(ci: CanvasItem, n: String, x: float, y: float, c := Color.WHITE, k := 1.0) -> void:
	var s = spr[n]; ci.draw_texture_rect(t("s_" + n), Rect2(x - s[2] * k, y - s[3] * k, s[0] * k, s[1] * k), false, c)

func room_rect(ty: String, l: int) -> Rect2:
	var n: int = ROOMS.keys().find(ty) * 5 + l - 1
	return Rect2(n % 17 * 216, int(n / 17.0) * 192, 216, 192)

func wall_rect(l: int, m: int) -> Rect2: return Rect2(m * 216, (l - 1) * 192, 216, 192)

func txt(ci: CanvasItem, s: String, p: Vector2, sz: int, c: Color, al := 1, f: Font = null, ol := 0, w := 400.0) -> void:
	if f == null: f = F7
	var q := p - Vector2(0 if al == 0 else w / 2 if al == 1 else w, 0)
	if ol > 0: ci.draw_string_outline(f, q, s, al, w, sz, ol, Color(0.09, 0.05, 0.03, c.a))
	ci.draw_string(f, q, s, al, w, sz, c)

const ZROW := {"walk": 0, "run": 1, "tank": 2, "spit": 3, "dig": 4, "scream": 5, "boss": 6, "zero": 7, "bloat": 8}
const ZVAR := [0, 9, 10, 11] # Schlurfer: Hemd, Krankenschwester, Bauarbeiter, Polizist

## Textur mit Normal-Map, damit Lampen, Feuer und Mündungsblitze sie beleuchten
func lit(n: String, shiny := 0.0) -> Texture2D:
	var key := "l_" + n
	if not tx.has(key):
		var a := CanvasTexture.new(); a.diffuse_texture = t(n); a.normal_texture = t(n + "_n") if ResourceLoader.exists("res://art/%s_n.png" % n) else null; a.specular_color = Color(shiny, shiny, shiny); a.specular_shininess = 0.5; tx[key] = a
	return tx[key]
func spl(ci: CanvasItem, n: String, x: float, y: float, c := Color.WHITE, k := 1.0) -> void:
	var s = spr[n]; ci.draw_texture_rect(lit("s_" + n), Rect2(x - s[2] * k, y - s[3] * k, s[0] * k, s[1] * k), false, c)

func part(ci: CanvasItem, tn: String, col: int, row: int, xf: Transform2D, piv: Vector2, rot: float, at: Vector2, c: Color, k := Vector2.ONE) -> void:
	ci.draw_set_transform_matrix(xf * Transform2D(rot, k, 0, at))
	ci.draw_texture_rect_region(lit(tn), Rect2(-piv, Vector2(32, 32)), Rect2(col * 192, row * 192, 192, 192), c)
func zp(ci: CanvasItem, col: int, row: int, xf: Transform2D, piv: Vector2, c: Color) -> void:
	ci.draw_set_transform_matrix(xf); ci.draw_texture_rect_region(lit("zom"), Rect2(-piv, Vector2(36, 36)), Rect2(col * 180, row * 180, 180, 180), c)

## Zombie mit Knien, Ellbogen und Kiefer. Nullpunkt zwischen den Füßen, blickt nach rechts, etwa 50 Einheiten hoch.
## s: v Kleidung, arm verlorene Arme (Bits), crawl kriecht, die Sekunden seit dem Tod, dt Sturzart, sd Zufallswert; schreibt "eye" zurück
func zombie(ci: CanvasItem, k: String, xf: Transform2D, ph: float, atk: float, c: Color, head := true, helm := true, s := {}) -> void:
	var r: int = ZVAR[int(s.get("v", 0)) % 4] if k == "walk" else ZROW[k]; var run := k == "run"; var big := k == "boss" or k == "tank"; var sd: float = s.get("sd", 0.0); var L := Vector2(18, 6)
	var A := 0.78 if run else 0.3 if big else 0.42; var die: float = s.get("die", -1.0); var e := 0.0; var bc := Color(c.r * 0.62, c.g * 0.62, c.b * 0.66, c.a); var lost: int = s.get("arm", 0)
	var lean := 0.42 if run else 0.16 if big else 0.13 + sin(sd * 3) * 0.07; lean += sin(ph) * 0.05
	var bx := xf * Transform2D(0, Vector2(0.8, 0.8), 0, Vector2.ZERO); var crawl: bool = s.get("crawl", false)
	if die >= 0: # Sturz: 0 nach hinten, 1 auf die Knie und nach vorn, 2 weggeschleudert
		var ty: int = s.get("dt", 0); e = clampf(die / (0.42 if ty != 1 else 0.7), 0, 1); e = e * e; var bo := sin(clampf((die - 0.42) * 7, 0, PI)) * 1.6
		if not crawl: bx = bx * Transform2D([-1.5, 1.45, -1.62][ty] * (e if ty != 1 else maxf(0, e * 1.6 - 0.6)), Vector2(0, -5 * e - bo - (sin(minf(1, die / 0.42) * PI) * 16 if ty == 2 else 0.0)))
	var hipy := 0.0; var th := []; var sh := []
	for i in 2:
		var q := ph + i * PI; var a := -sin(q) * A + lean * 0.2; var b := a + maxf(0, cos(q)) * A * 1.7 + 0.1
		if die >= 0: var kn := (1.25 if s.get("dt", 0) == 1 else 0.35 + sd * 0.1) * e; a = lerpf(a, -kn * (0.6 + i * 0.4), e); b = lerpf(b, kn * (1.1 - i * 0.3), e)
		th.append(a); sh.append(b); hipy = maxf(hipy, 11 * cos(a) + 13.2 * maxf(0.12, cos(b)))
	if k == "boss": hipy -= 1
	if crawl: hipy = 5; lean = 1.32 + sin(ph) * 0.06
	var hip := bx * Transform2D(0, Vector2(-14 if crawl else 0, -hipy)); var sway := sin(ph * 2) * 0.03
	for i in [1, 0]:
		if crawl:
			zp(ci, 5, r, hip * Transform2D(1.35 + i * 0.25 + sin(ph) * 0.08, Vector2.ZERO), L, bc if i else c); continue
		if i == 0: break
		var T := hip * Transform2D(th[1], Vector2(2, 0)); zp(ci, 6, r, T * Transform2D(sh[1] - th[1], Vector2(0, 11)), L, bc); zp(ci, 5, r, T, L, bc)
	var tor := hip * Transform2D(lean + sway, Vector2(0, 1)); var up := -1.28 + sin(ph * 0.7 + sd) * 0.16; var el := -0.4 + sin(ph * 0.9 + sd * 2) * 0.16
	if run: up = -0.75 + sin(ph) * 0.8; el = -0.9
	if big: up = -0.42 + sin(ph) * 0.35; el = -0.35
	if k == "scream": up = -2.2 + sin(ph * 3) * 0.14; el = -0.5
	if s.get("ch", 0.0) > 0: up = -2.5; el = -0.7
	if atk > 0: up = lerpf(-2.35, -0.75, atk); el = lerpf(-0.75, -0.1, atk)
	if crawl: up = -2.35 + sin(ph) * 0.5; el = -0.35 - cos(ph) * 0.35
	if die >= 0: up = lerpf(up, -2.3 + sd, e); el = lerpf(el, -0.5, e)
	var sx := 6.0 if k == "boss" else 0.0; var up2 := up + 0.3 + (sin(ph + 1) * 0.12 if not crawl else -sin(ph)); if run: up2 = -0.75 - sin(ph) * 0.8
	if not lost & 2: var T := tor * Transform2D(up2 - lean, Vector2(4 + sx, -15)); zp(ci, 4, r, T * Transform2D(el, Vector2(0, 10)), L, bc); zp(ci, 3, r, T, L, bc)
	if not crawl: var T := hip * Transform2D(th[0], Vector2(-1.5, 0)); zp(ci, 6, r, T * Transform2D(sh[0] - th[0], Vector2(0, 11)), L, c); zp(ci, 5, r, T, L, c)
	zp(ci, 2, r, tor, Vector2(18, 30), c)
	if head:
		var hr := r if helm or k != "tank" else 0; var H := tor * Transform2D(-lean * 0.72 + sin(ph * 0.5 + sd) * 0.13 + (0.35 * e) - (0.5 if crawl else 0.0), Vector2(1 + (5 if k == "boss" else 0), -17)); var jw := 0.12 + absf(sin(ph * 0.8 + sd)) * 0.2 + atk * 0.3 + (0.5 if k == "scream" else 0.0)
		zp(ci, 1, hr, H * Transform2D(jw, Vector2(-1.5, -6)), Vector2(14.5, 23), c); zp(ci, 0, hr, H, Vector2(16, 29), c); s["eye"] = H * Vector2(6, -12.7)
	if not lost & 1: var T := tor * Transform2D(up - lean, Vector2(-1.5 - sx * 0.6, -15)); zp(ci, 4, r, T * Transform2D(el, Vector2(0, 10)), L, c); zp(ci, 3, r, T, L, c)
	ci.draw_set_transform_matrix(Transform2D())

## Mensch: gleiche Maße, blickt nach rechts. gun = Zielwinkel oder null
func human(ci: CanvasItem, p: Dictionary, xf: Transform2D, ph: float, walk: bool, c := Color.WHITE, gun = null, gn := "") -> void:
	var skin := Color(SKIN[p.look[0] % SKIN.size()]) * c; var hair := Color(HAIR[p.look[1] % HAIR.size()]) * c
	if p.get("sick", 0): skin = Color("#c3cf96") * c
	var sh := Color(p.shirt if p.get("shirt") else SHIRT[p.look[2] % SHIRT.size()]) * c; var pa := Color("#5a5f6b") * c
	var sw := sin(ph) * 0.5 if walk else 0.0; var br := Vector2(0, -absf(cos(ph)) * 1.2 if walk else sin(ph) * 0.35); var v := Vector2(16, 8)
	var a := -sw * 0.9; var b := sw * 0.9
	if gun != null: a = gun - 1.45; b = gun - 1.15
	part(ci, "human2", 7, 0, xf, v, -sw, Vector2(-1.4, -15), pa.darkened(0.25)); part(ci, "human2", 8, 0, xf, v, -sw, Vector2(-1.4, -15), c)
	part(ci, "human2", 5, 0, xf, v, b, Vector2(2.5, -30) + br, sh.darkened(0.3)); part(ci, "human2", 6, 0, xf, v, b, Vector2(2.5, -30) + br, skin.darkened(0.2))
	part(ci, "human2", 7, 0, xf, v, sw, Vector2(1.4, -15), pa); part(ci, "human2", 8, 0, xf, v, sw, Vector2(1.4, -15), c)
	part(ci, "human2", 4, 0, xf, Vector2(16, 25), 0, Vector2(0, -14) + br, sh)
	part(ci, "human2", 0, 0, xf, Vector2(15, 22.5), 0, Vector2(0.4, -32) + br, skin); part(ci, "human2", 1, 0, xf, Vector2(15, 22.5), 0, Vector2(0.4, -32) + br, c)
	part(ci, "human2", 3 if p.look[3] > 0 else 2, 0, xf, Vector2(15, 22.5), 0, Vector2(0.4, -32) + br, hair)
	if gun != null and gn != "": var gi := WEAPONS.keys().find(gn) if gn != "axe" else 5; ci.draw_set_transform_matrix(xf * Transform2D(gun, Vector2(3, -27) + br)); ci.draw_texture_rect_region(lit("guns"), Rect2(-7.7, -6.6, 35.2, 13.2), Rect2(0, gi * 120, 320, 120), c)
	elif gun != null: part(ci, "human2", 9, 0, xf, Vector2(9, 15.5), gun, Vector2(4, -27) + br, c, Vector2(1.15, 1.15))
	part(ci, "human2", 5, 0, xf, v, a, Vector2(-1.5, -30) + br, sh); part(ci, "human2", 6, 0, xf, v, a, Vector2(-1.5, -30) + br, skin)
	ci.draw_set_transform_matrix(Transform2D())
