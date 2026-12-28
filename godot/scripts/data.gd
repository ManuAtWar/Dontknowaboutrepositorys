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
	"sniper": {"n": "Präzisionsgewehr", "ic": "snip", "d": 95.0, "rate": 0.9, "mag": 5, "rel": 1.8, "ammo": 1.5, "cost": {"money": 1100, "mat": 60, "crystal": 2}, "t": "Durchschlägt alles in einer Reihe."}}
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

const ZROW := {"walk": 0, "run": 1, "tank": 2, "spit": 3, "dig": 4, "scream": 5, "boss": 6, "zero": 7}

func part(ci: CanvasItem, tn: String, col: int, row: int, xf: Transform2D, piv: Vector2, rot: float, at: Vector2, c: Color, k := Vector2.ONE) -> void:
	ci.draw_set_transform_matrix(xf * Transform2D(rot, k, 0, at))
	ci.draw_texture_rect_region(t(tn), Rect2(-piv, Vector2(32, 32)), Rect2(col * 192, row * 192, 192, 192), c)

## Zombie: Nullpunkt zwischen den Füßen, blickt nach rechts, etwa 48 Einheiten hoch
func zombie(ci: CanvasItem, k: String, xf: Transform2D, ph: float, atk: float, c: Color, head := true, helm := true) -> void:
	var r: int = ZROW[k]; var run := k == "run"; var sw := sin(ph) * (0.75 if run else 0.42); var bob := absf(cos(ph)) * 1.4
	var lean := 0.24 if run else 0.05 if k == "tank" else 0.12; var up := Vector2(0, -bob)
	var arm := -1.25 + sin(ph * 0.7) * 0.16 - atk * 0.55
	if k == "tank" or k == "boss": arm = -0.45 + sin(ph) * 0.25 - atk * 1.5
	if run: arm = -0.9 + sin(ph) * 0.7 - atk
	if k == "scream": arm = -2.3 + sin(ph * 3) * 0.12
	part(ci, "zombies", 5, r, xf, Vector2(16, 8), -sw, Vector2(-1.5, -15.5), c)
	part(ci, "zombies", 3, r, xf, Vector2(16, 8), arm + 0.35 + sin(ph * 0.9) * 0.1, Vector2(1.5 + lean * 14, -31) + up, c)
	part(ci, "zombies", 4, r, xf, Vector2(16, 8), sw, Vector2(1.5, -15.5), c)
	part(ci, "zombies", 1, r, xf, Vector2(16, 25), lean, Vector2(0, -14) + up, c)
	if head: part(ci, "zombies" , 0, r if helm else 0, xf, Vector2(14, 22), lean * 0.4 + sin(ph * 0.5) * 0.09, Vector2(lean * 19, -33.5) + up, c)
	part(ci, "zombies", 2, r, xf, Vector2(16, 8), arm, Vector2(lean * 15 - 1, -31) + up, c)
	ci.draw_set_transform_matrix(Transform2D())

## Mensch: gleiche Maße, blickt nach rechts. gun = Zielwinkel oder null
func human(ci: CanvasItem, p: Dictionary, xf: Transform2D, ph: float, walk: bool, c := Color.WHITE, gun = null) -> void:
	var skin := Color(SKIN[p.look[0] % SKIN.size()]) * c; var hair := Color(HAIR[p.look[1] % HAIR.size()]) * c
	if p.get("sick", 0): skin = Color("#c3cf96") * c
	var sh := Color(p.shirt if p.get("shirt") else SHIRT[p.look[2] % SHIRT.size()]) * c; var pa := Color("#5a5f6b") * c
	var sw := sin(ph) * 0.5 if walk else 0.0; var br := Vector2(0, -absf(cos(ph)) * 1.2 if walk else sin(ph) * 0.35); var v := Vector2(16, 8)
	var a := -sw * 0.9; var b := sw * 0.9
	if gun != null: a = gun - 1.45; b = gun - 1.15
	part(ci, "human", 7, 0, xf, v, -sw, Vector2(-1.4, -15), pa.darkened(0.25)); part(ci, "human", 8, 0, xf, v, -sw, Vector2(-1.4, -15), c)
	part(ci, "human", 5, 0, xf, v, b, Vector2(2.5, -30) + br, sh.darkened(0.3)); part(ci, "human", 6, 0, xf, v, b, Vector2(2.5, -30) + br, skin.darkened(0.2))
	part(ci, "human", 7, 0, xf, v, sw, Vector2(1.4, -15), pa); part(ci, "human", 8, 0, xf, v, sw, Vector2(1.4, -15), c)
	part(ci, "human", 4, 0, xf, Vector2(16, 25), 0, Vector2(0, -14) + br, sh)
	part(ci, "human", 0, 0, xf, Vector2(15, 22.5), 0, Vector2(0.4, -32) + br, skin); part(ci, "human", 1, 0, xf, Vector2(15, 22.5), 0, Vector2(0.4, -32) + br, c)
	part(ci, "human", 3 if p.look[3] > 0 else 2, 0, xf, Vector2(15, 22.5), 0, Vector2(0.4, -32) + br, hair)
	if gun != null: part(ci, "human", 9, 0, xf, Vector2(9, 15.5), gun, Vector2(4, -27) + br, c, Vector2(1.15, 1.15))
	part(ci, "human", 5, 0, xf, v, a, Vector2(-1.5, -30) + br, sh); part(ci, "human", 6, 0, xf, v, a, Vector2(-1.5, -30) + br, skin)
	ci.draw_set_transform_matrix(Transform2D())
