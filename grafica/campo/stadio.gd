class_name Stadio
extends RefCounted
## Lo stadio della partita e la sua tavolozza: impianto (livello 0-5), tipo di campo, usura, taglio del prato, colori del prato e delle mete,
## divise delle due squadre. PWA: venueNow, mowKind, mowK, venuePal (20-ui/17-stadi-pubblico.js), vnLv, fieldKind, fieldWear, turfCover
## (22-campo-retro.js), matchLook ed ezColor (02-pixel-art.js). Tutto deriva da nomi e dati della partita: lo stesso campo e' sempre uguale.
## venue_now scrive G.vn come nella PWA (lo chiama la sessione all'avvio, non il disegno: la grafica non scrive lo stato).

## PWA: PAL (02-pixel-art.js), la tavolozza di partenza; i colori del prato li sostituisce venue_pal().
const PAL_BASE: Dictionary = {"out": "#161a2b", "grass": "#8ab66b", "grass2": "#83af64", "dot": "#a8cb8d", "apron": "#6f9c58", "apron2": "#648f4f",
	"line": "#f6f8f2", "dim": "#b7d6a0", "num": "#a3c888", "blueZ": "#6f9ad2", "redZ": "#d7826f", "gold": "#ffd23f", "green": "#4fe58f", "red": "#ff6b70", "sky": "#7fd8ff"}
## PWA: UNI, le divise di partenza (01-base-camera.js).
const UNI_BASE: Array = [{"shirt": "#2f7bff", "shorts": "#f2f5fa", "socks": "#2f7bff", "shoe": "#18202e"}, {"shirt": "#ff4b4b", "shorts": "#1f2740", "socks": "#ff4b4b", "shoe": "#18202e"}]
const KIT_AWAY: Dictionary = {"shirt": "#f2f5fa", "shorts": "#1f2740", "socks": "#f2f5fa"}   # PWA: KIT_AWAY, la divisa dell'avversaria se ti vesti di rosso o arancione
## PWA: utKitNow(). La divisa scelta in Ultimate Team (Equipaggiamento), o {} fuori da Ultimate Team: {shirt, shorts, socks, shirtB, pat, hot}. La imposta l'app prima della partita.
static var kit_ut: Dictionary = {}
const KIT_RESET: Dictionary = {"pat": "", "shirtB": "", "shoe": "#18202e", "man": "", "trim": "", "oro": false, "ez": ""}
## La divisa Oro Nero di chi sostiene il gioco: maniche e fascia (man), filetto dei pantaloncini (trim), riflesso e scintille (oro), colore delle mete (ez).
const KIT_ORO: Dictionary = {"shirt": "#282331", "shorts": "#282331", "socks": "#ffcb3d", "shoe": "#ffe27a", "shirtB": "#ffcb3d", "pat": "oro", "man": "#ffcb3d", "trim": "#ffcb3d", "oro": true, "ez": "#9c7a1e"}

## PWA: premiKit(). KIT_ORO se chi gioca la indossa, o {}. La imposta l'app prima della partita.
static var kit_premi: Dictionary = {}
const WEAR_LV: Array = [1.0, 1.0, 1.0, 0.85, 0.05, 0.0]
const TERRE: Array = [["#b4966a", "#c8ad80"], ["#a9825c", "#bf9a72"], ["#9d8b6c", "#b3a183"]]


## Divisa di Ultimate Team usata in campo e nell’anteprima.
static func divisa_ut(e: Dictionary) -> Dictionary:
	var kit: Dictionary = EquipaggiamentoUt.divisa(e)
	var un: Dictionary = UNI_BASE[0].duplicate()
	un.merge({"skin": e["skin"], "shirt": kit["s"], "shorts": kit["p"], "socks": kit["c"], "shirtB": kit["b"], "pat": "" if kit["m"] == "uni" else kit["m"], "hot": EquipaggiamentoUt.EQ_KIT_HOT.has(kit["s"])}, true)
	if e.get("skin_own", []).has("colori") and e["skin"] != "blu":
		un["personalizzata"] = true
		return un
	match e["skin"]:
		"pirata":
			un.merge({"shirtB": "#f2f5fa", "pat": "rig"}, true)
		"astronauta":
			un.merge({"shirt": "#edf4fa", "shorts": "#e6eefb", "socks": "#6097d3", "shoe": "#687a94"}, true)
	return un

static func maglia_ospite(casa: Dictionary, ospite: String) -> String:
	var colori := [Color(casa.shirt)]
	if casa.get("pat", "") != "":
		colori.append(Color(casa.shirtB))
	if casa.get("skin") == "pirata":
		colori.append(Color("#d8443c"))
	elif AspettoSkin.TINTE.has(casa.get("skin")):
		colori.append(Color(AspettoSkin.TINTE[casa.skin]))
	var scelta := ospite
	var migliore := -1.0
	for tinta in [ospite, KIT_AWAY.shirt, "#101827", "#ffe32b", "#22eaff", "#de2489"]:
		var c := Color(tinta)
		var minimo := INF
		for base: Color in colori:
			var distanza := Vector3(c.r - base.r, c.g - base.g, c.b - base.b).length()
			minimo = minf(minimo, distanza + absf(c.get_luminance() - base.get_luminance()) * 0.6)
		if minimo > migliore:
			scelta = tinta
			migliore = minimo
		if minimo >= 0.95:
			break
	return scelta


static func _tab() -> Dictionary:
	return Dati.tabella("grafica")


## PWA: venueNow(). Fuori dalla carriera l'impianto segue il prestigio del club di casa: un grande club gioca in un grande stadio, con un po' di varieta'.
static func venue_now(g: StatoPartita) -> Dictionary:
	if g.vn != null:
		return g.vn
	var on: bool = g.in_match and g.drill == null
	var home: Variant = g.my_name if (on and Js.vero(g.my_name)) else null
	var h: int = Js.hash_str("stadio|" + ("" if home == null else str(home)))
	var lv: int = 0
	if home != null:
		var cl: float = clampf(Mondo.club_lvl(str(home)), 0.0, 1.0)
		lv = clampi(int(Js.arrotonda(cl * 4.4 + ((h >> 7) % 3) * 0.5 - 0.3)), 0, 5)
	var base: Dictionary = {"v": "H", "n": 0, "cap": 0, "my": 0.12, "big": false, "ev": "", "spon": "", "comp": "", "care": -1}
	if on:
		base.merge({"home": home, "tier": 2 if lv >= 4 else (1 if lv >= 2 else 0), "lv": lv, "fill": 0.45 + ((h >> 4) % 5) * 0.12})
	elif g.drill != null:
		base.merge({"home": null, "tier": 0, "lv": 0, "fill": 0.1})
	else:
		base.merge({"home": null, "tier": 2, "lv": 5, "fill": 0.85})   # dietro i menu il campo grande: lo stadio pieno
	g.vn = base
	return g.vn


## PWA: vnLv(V).
static func vn_lv(v: Dictionary) -> int:
	if v.get("lv") != null:
		return clampi(int(v["lv"]), 0, 5)
	return [0, 2, 4][clampi(int(v.get("tier", 0)), 0, 2)]


## PWA: fieldKind(V). 0 terra battuta (livelli 0-1), 1 prato consumato (2-3), 2 prato curato (4-5); le prove su prato consumato.
static func field_kind(g: StatoPartita, v: Dictionary) -> int:
	if g.drill != null:
		return 1
	var l: int = vn_lv(v)
	return 0 if l <= 1 else (1 if l <= 3 else 2)


## PWA: careK(V).
static func care_k(v: Dictionary) -> float:
	var c: float = float(v.get("care", -1))
	return clampi(int(c), 0, 5) / 5.0 if c >= 0.0 else -1.0


## PWA: fieldWear(V). Quanto e' consumato il prato (0 perfetto, 1 del tutto).
static func field_wear(g: StatoPartita, v: Dictionary) -> float:
	if v.get("vip") == true:
		return 0.0
	var k: int = field_kind(g, v)
	var c: float = care_k(v)
	if k == 0:
		return 1.0
	if k == 1:
		return WEAR_LV[clampi(vn_lv(v), 2, 3)] if c < 0.0 else 1.0 - 0.3 * c
	return WEAR_LV[vn_lv(v)] if c < 0.0 else 0.08 * (1.0 - c)


## PWA: turfCover(V). Sui campi di terra, quanti ciuffi d'erba restano.
static func turf_cover(v: Dictionary) -> float:
	var c: float = care_k(v)
	var b: float = 0.3 if vn_lv(v) == 0 else 0.42
	return b if c < 0.0 else b + 0.25 * c


## PWA: mowKind(V). 0 strisce di 4 m, 1 strisce larghe 8 m, 2 a quadri, 3 sintetico (solo negli stadi).
static func mow_kind(g: StatoPartita, v: Dictionary) -> int:
	if v.get("home") == null:
		return 0
	var k: int = (Js.hash_str("taglio|" + str(v["home"])) >> 3) % 4
	return 0 if (k == 3 and field_kind(g, v) < 2) else k


## PWA: mowK(V). Contrasto tra le strisce.
static func mow_k(g: StatoPartita, v: Dictionary) -> float:
	if mow_kind(g, v) == 3:
		return -0.04
	var care: float = float(v.get("care", -1))
	if care >= 0.0:
		return -0.17 if care >= 3.0 else (-0.135 if care >= 1.0 else -0.09)
	return [-0.09, -0.11, -0.13, -0.15, -0.16, -0.17][vn_lv(v)]


## PWA: venuePal(). Colori del prato del club di casa, con terra battuta, usura, pioggia e neve; nello Stadio d'Oro la sua tavolozza.
static func venue_pal(g: StatoPartita) -> Dictionary:
	var v: Dictionary = venue_now(g)
	var venues: Array = _tab()["venues"]
	var con_casa: bool = v.get("home") != null
	var p: Dictionary = _tab()["syn"] if (con_casa and mow_kind(g, v) == 3) else venues[Js.hash_str("campo|" + str(v["home"])) % venues.size() if con_casa else 0]
	var o: Dictionary = p.duplicate()
	var wx: int = int(g.wx)
	var w: float = field_wear(g, v)
	var fk: int = field_kind(g, v)
	o["turf"] = Pittore.c_mix(p["grass"], "#8f9358", 0.25)   # il verde dei ciuffi d'erba sui campi di terra
	if fk == 0:   # terra battuta: sabbiosa, rossa o grigia secondo il club; niente strisce di taglio, il gesso per le linee
		var d: Array = TERRE[Js.hash_str("terra|" + str(v["home"])) % 3 if con_casa else 0]
		o["grass"] = d[0]
		o["dot"] = d[1]
		o["grass2"] = Pittore.c_shade(d[0], -0.03)
		o["apron"] = Pittore.c_mix(p["apron"], "#7f7c52", 0.32)
		o["apron2"] = Pittore.c_mix(p["apron2"], "#726f49", 0.32)
		o["dim"] = "#e6dfcc"
		o["num"] = "#ece6d6"
		o["line"] = "#eee8d8"
	elif w > 0.0:   # campo consumato: erba secca e spenta, linee e numeri di gesso
		o["grass"] = Pittore.c_mix(o["grass"], "#8f9358", 0.34 * w)
		o["dot"] = Pittore.c_mix(o["dot"], "#a3a067", 0.3 * w)
		o["apron"] = Pittore.c_mix(o["apron"], "#7f7c52", 0.3 * w)
		o["apron2"] = Pittore.c_mix(o["apron2"], "#726f49", 0.3 * w)
		o["dim"] = Pittore.c_mix(o["dim"], o["grass"], 0.3 * w)
		o["num"] = Pittore.c_mix(o["num"], o["grass"], 0.34 * w)
	if fk > 0:
		o["line"] = Pittore.c_mix("#f6f8f2", o["grass"], 0.2 * w)
		o["grass2"] = Pittore.c_shade(o["grass"], mow_k(g, v) * (1.0 - 0.6 * w))
	if wx == 1:   # bagnato: piu' scuro e freddo (la terra bagnata molto di piu')
		for k in ["grass", "grass2", "dot", "apron", "apron2", "turf"]:
			o[k] = Pittore.c_mix(Pittore.c_shade(o[k], -0.22 if (fk == 0 and k != "turf" and not k.begins_with("apron")) else -0.13), "#24506a", 0.1)
	if wx == 2:   # neve: il prato e' solo piu' chiaro, fuori dal campo e' tutto bianco
		for k in ["grass", "grass2", "dot", "turf"]:
			o[k] = Pittore.c_mix(o[k], "#e6eeea", 0.3)
		o["apron"] = "#dde7f1"
		o["apron2"] = "#cfdbe8"
	if StadioOro.attivo(v):
		StadioOro.tavolozza(o, wx)
	return o


## PWA: rgb2hsl(c) (02c-ombre-16bit.js).
static func rgb2hsl(c: Array) -> Array:
	var r: float = c[0] / 255.0
	var gg: float = c[1] / 255.0
	var b: float = c[2] / 255.0
	var mx: float = maxf(r, maxf(gg, b))
	var mn: float = minf(r, minf(gg, b))
	var l: float = (mx + mn) / 2.0
	var h: float = 0.0
	var s: float = 0.0
	if mx != mn:
		var d: float = mx - mn
		s = d / (2.0 - mx - mn) if l > 0.5 else d / (mx + mn)
		if mx == r:
			h = ((gg - b) / d + (6.0 if gg < b else 0.0)) * 60.0
		elif mx == gg:
			h = ((b - r) / d + 2.0) * 60.0
		else:
			h = ((r - gg) / d + 4.0) * 60.0
	return [h, s, l]


## PWA: hsl2hex(h,s,l).
static func hsl2hex(h: float, s: float, l: float) -> String:
	h = fmod(fmod(h, 360.0) + 360.0, 360.0)
	s = clampf(s, 0.0, 1.0)
	l = clampf(l, 0.0, 1.0)
	var a: float = s * minf(l, 1.0 - l)
	var out: Array = []
	for n in [0.0, 8.0, 4.0]:
		var k: float = fmod(n + h / 30.0, 12.0)
		out.append(255.0 * (l - a * maxf(-1.0, minf(minf(k - 3.0, 9.0 - k), 1.0))))
	return Pittore.c_hex(out)


## PWA: ezColor(t). Il colore della meta: la maglia (i pantaloncini se la maglia e' bianca), velata dal verde del prato.
static func ez_color(g: StatoPartita, uni: Array, pal: Dictionary, t: int) -> String:
	var v: Dictionary = venue_now(g)
	var u: Dictionary = uni[t]
	var c: String = u["ez"] if Js.vero(u.get("ez")) else (u["shorts"] if Pittore.c_lum(u["shirt"]) > 0.78 else u["shirt"])
	var hsl: Array = rgb2hsl(Pittore.c_rgb(c))
	var p: String = hsl2hex(hsl[0], minf(hsl[1], 0.62), clampf(hsl[2], 0.33, 0.5))
	var z: String = Pittore.c_mix(p, pal["grass"], 0.5 if field_kind(g, v) == 0 else 0.1 + 0.36 * field_wear(g, v))
	var wx: int = int(g.wx)
	return Pittore.c_mix(z, "#eef3f8", 0.22) if wx == 2 else (Pittore.c_shade(z, -0.14) if wx == 1 else z)


static func divisa_club(nome: String, lato: int) -> Dictionary:
	var kits: Array = _tab()["kits"][lato]
	var un: Dictionary = UNI_BASE[lato].duplicate()
	un.merge(kits[Js.hash_str("kit|" + nome) % kits.size() if nome != "" else 0], true)
	return un


## PWA: matchLook(). Divise del giorno (dai nomi delle squadre) e tavolozza dello stadio: {pal, uni}. Una scelta di Ultimate Team ha la precedenza sul premio.
static func match_look(g: StatoPartita) -> Dictionary:
	var on: bool = g.in_match
	var kits: Array = _tab()["kits"]
	var uni: Array = [UNI_BASE[0].duplicate(), UNI_BASE[1].duplicate()]
	var uk: Dictionary = kit_ut   # la skin scelta vale anche in allenamento
	uni[0].merge(KIT_RESET, true)
	var pk: Dictionary = kit_premi if on and not g.opt.get("divisa_ut", false) else {}
	uni[0].merge(pk if not pk.is_empty() else uk if not uk.is_empty() else kits[0][Js.hash_str("kit|" + str(g.my_name)) % kits[0].size() if (on and Js.vero(g.my_name)) else 0], true)
	if pk.is_empty() and not uk.is_empty() and uk.get("skin", "blu") != "blu":
		uni[0]["skin"] = uk["skin"]
	uni[1].merge(KIT_AWAY if (pk.is_empty() and not uk.is_empty() and Js.vero(uk.get("hot"))) else kits[1][Js.hash_str("kit|" + str(g.opp_name)) % kits[1].size() if (on and Js.vero(g.opp_name)) else 0], true)
	if pk.is_empty() and not uk.is_empty():
		var maglia := maglia_ospite(uni[0], uni[1].shirt)
		if maglia != uni[1].shirt:
			uni[1].merge(KIT_RESET, true)
			uni[1].merge({"shirt": maglia, "socks": maglia, "shorts": "#101827" if Color(maglia).get_luminance() > 0.5 else "#f2f5fa"}, true)
	var pal: Dictionary = PAL_BASE.duplicate()
	pal.merge(venue_pal(g), true)
	pal["blueZ"] = ez_color(g, uni, pal, 0)
	pal["redZ"] = ez_color(g, uni, pal, 1)
	pal["tick"] = Pittore.c_mix(pal["dim"], pal["grass"], 0.5)   # le tacche ogni 2 m: piu' discrete delle linee
	return {"pal": pal, "uni": uni}
