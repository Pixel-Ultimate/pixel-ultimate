class_name Tratti
extends RefCounted
## Tratti dei giocatori e velocita' di crescita individuale.
## PWA: TRAITS, traitFor, hasT, devOf (10-sim/02-overall-tratti.js). Circa un giocatore su quattro ha un tratto, legato a cio' che sa fare meglio.

const TRAITS: Dictionary = {
	"deep": ["Deep Threat", "Sui lanci lunghi parte prima e arriva più in alto"],
	"break": ["Break Specialist", "Il marcatore lo disturba la metà quando lancia sul lato chiuso"],
	"general": ["Field General", "Con lui al disco i compagni tagliano con i tempi giusti e lo stall pesa meno"],
	"lock": ["Lockdown", "Segue il suo uomo più da vicino e vince più duelli in difesa"],
	"sky": ["Sky Dominator", "Più forte nei duelli in aria"],
	"hands": ["Safe Hands", "Perde molte meno prese difficili"],
	"explosive": ["Explosive Cutter", "Accelera e cambia direzione più in fretta"],
	"iron": ["Ironman", "Si stanca molto meno"],
	"poser": ["Poser", "Con il disco in mano, più lo stall sale più tutte le sue statistiche aumentano"],
}


## PWA: traitFor(name, st, role). Restituisce la chiave del tratto o "" (null nella PWA).
static func trait_for(nome: String, st: Dictionary, ruolo: String) -> String:
	if Js.hash_str("trait|" + Identita.seme(nome)) % 100 >= 42:
		return ""
	var somma: int = 0
	for k in Overall.KEYS:
		somma += st[k]
	var m: float = float(somma) / Overall.KEYS.size()
	var h: bool = ruolo == "H"
	var c: Array = [
		["deep", (st["vel"] + st["sal"]) / 2.0 - m - (6 if h else 0)],
		["break", st["buc"] - m - (2 if h else 8)],
		["general", st["vis"] - m - (2 if h else 9)],
		["lock", st["dif"] - m - 2],
		["sky", st["sal"] - m - 3],
		["hands", st["pre"] - m - 2],
		["explosive", (st["sca"] + st["agi"]) / 2.0 - m - 2],
		["iron", st["res"] - m - 3],
		["poser", (st["lan"] + st["spa"]) / 2.0 - m - (3 if h else 12)],
	]
	var migliore: Array = c[0]
	for i in range(1, c.size()):
		if c[i][1] > migliore[1]:
			migliore = c[i]
	return migliore[0] if migliore[1] >= 2 else ""


## PWA: devOf. Velocita' di crescita individuale: da 0,70 (lenta) a 1,40 (rapida).
static func dev_of(nome: String) -> float:
	return 0.7 + float(Js.hash_str("dev|" + Identita.seme(nome)) % 71) / 100
