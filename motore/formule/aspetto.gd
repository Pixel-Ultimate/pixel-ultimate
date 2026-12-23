class_name Aspetto
extends RefCounted
## Aspetto degli omini (capelli, pelle, taglio, proporzioni). PWA: makeLook (10-sim/12-allenamenti-rose.js), aspetti dei giocatori veri in LOOKS.


## PWA: DEF_LOOK (30-carriera/10c-avatar-retro.js). L'aspetto di chi non ne ha uno.
const DEF_LOOK: Dictionary = {"hair": "#3a2616", "skin": "#f0c9a4", "style": 0, "hs": 1, "bw": 1, "hd": 1}


## PWA: makeLook(key, f). Deterministico dal nome: stesso nome = stesso aspetto.
static func make_look(chiave: String, f: bool) -> Dictionary:
	var r: Rng = Rng.da_testo("look|" + Identita.seme(chiave))
	var g: Dictionary = Dati.generazione()
	var veri: Dictionary = g["aspetti"]
	if veri.has(chiave):
		var a: Dictionary = {"hs": 1, "bw": 1, "hd": 1}
		a.merge(veri[chiave], true)   # Object.assign({hs:1,bw:1,hd:1}, LOOKS[key])
		return a
	var capelli: Variant = r.scegli(g["capelli"])
	var pelle: Variant = r.scegli(g["pelle"])
	var stile: int = 2 + int(floorf(r.prossimo() * 2)) if f else int(floorf(r.prossimo() * 5))
	var hs: float = 0.95 + r.prossimo() * 0.1
	var bw: float = 0.9 + r.prossimo() * 0.22
	var hd: float = 0.94 + r.prossimo() * 0.14
	return {"hair": capelli, "skin": pelle, "style": stile, "hs": hs, "bw": bw, "hd": hd}
