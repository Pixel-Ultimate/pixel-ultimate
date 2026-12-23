class_name TalentiMondo
extends RefCounted
## Solo app: i fuoriclasse del mondo del computer e l'alternanza ai vertici.
## - Ogni estate puo' affacciarsi un giovane gia' forte e con un potenziale alto: spesso nella serie piu' alta, piu' di rado nelle altre, ma capita anche li'. Cosi' in giro ci sono sempre
##   dei campioni, anche quando smette la generazione di partenza.
## - Chi vince spesso perde un po' di smalto e le sue rivali piu' vicine si rinforzano: lo stesso club non vince quasi ogni anno per vent'anni.
## Tutto passa dal generatore della carriera; con le regole della PWA questo file non fa nulla.

## Per fascia (0 = la serie piu' alta): probabilita' che un'estate porti un talento, e quella di un secondo.
const PROB: Array[float] = [0.65, 0.22, 0.16]
const PROB_SECONDO: Array[float] = [0.18, 0.03, 0.02]
## Il ritmo si regola da solo: con pochi campioni in giro (meno di uno ogni due squadre della serie piu' alta) i talenti arrivano piu' spesso, con tanti (piu' di uno a squadra) piu' di rado.
const RITMO_POCHI: float = 1.9
const RITMO_TANTI: float = 0.4
const FUORICLASSE: float = 90.0
const QUASI_FUORICLASSE: float = 86.0      # chi ha meno di 25 anni conta gia' da qui
## Quanto e' gia' forte rispetto al livello medio della sua serie, e fin dove puo' arrivare: [minimo, massimo].
const ORA: Array[Vector2] = [Vector2(3.0, 8.0), Vector2(8.0, 15.0), Vector2(14.0, 24.0)]
const TETTO: Array[Vector2i] = [Vector2i(94, 98), Vector2i(90, 97), Vector2i(85, 96)]
const ORA_MAX: float = 89.0
## Un talento e, in parte, chi e' gia' un campione non si abbassano quando il livello del club torna verso la sua media: scendono gli altri.
const ETA_PROTETTA: int = 31
const CAMPIONE: float = 88.0
const SALVA_CAMPIONE: Dictionary = {RITMO_POCHI: 0.8, 1.0: 0.4, RITMO_TANTI: 0.0}   # secondo il ritmo: chi e' gia' campione si protegge solo se ce ne sono pochi
## Alternanza: titoli contati nelle ultime MEMORIA stagioni; ogni titolo oltre il primo sposta il livello di chi vince e delle prime rivali.
const MEMORIA: int = 6
const CALO: float = 2.2
const CALO_MAX: float = 9.0
const RINCORSA: float = 0.65   # poco sotto CALO / RIVALI: la somma resta a zero e il livello della serie non si sposta
const RINCORSA_MAX: float = 2.6
const RIVALI: int = 3


## Le squadre del computer divise per serie, dalla piu' alta: in Italia A, B e C; nelle leghe europee i livelli del paese; negli USA una sola.
static func fasce(sv: StatoCarriera) -> Array:
	var gruppi: Array = []
	if Mondo.is_us(sv):
		gruppi.append((sv.d["rost"] as Dictionary).keys())
	elif Mondo.is_ln(sv):
		var divisioni: Dictionary = StagioneLega.ln(sv).get("T", {})
		for livello: Dictionary in FormatiLeghe.def(str(sv.d["lk"]))["tiers"]:
			var nomi: Array = []
			for girone: Dictionary in divisioni.get(livello["id"], []):
				nomi.append_array(girone.get("clubs", []))
			if not nomi.is_empty():
				gruppi.append(nomi)
	else:
		for sr: String in ["A", "B", "C"]:
			gruppi.append(sv.d["mem"].get(sr, []))
	var rost: Dictionary = sv.d["rost"]
	return gruppi.map(func(nomi: Array) -> Array: return nomi.filter(func(n: String) -> bool: return rost.get(n) is Array and not (rost[n] as Array).is_empty()))


## I giovani dell'estate: chi arriva entra nella rosa di un club a caso della sua serie. Ritorna i giocatori nuovi (con il club in `club`), per la notizia.
static func estate(sv: StatoCarriera, ctx: ContestoCarriera) -> Array:
	var nuovi: Array = []
	if RegolePwa.solo_pwa:
		return nuovi
	var gruppi: Array = fasce(sv)
	if gruppi.is_empty():
		return nuovi
	var r: float = ritmo(sv, gruppi[0].size())
	for i in gruppi.size():
		var nomi: Array = gruppi[i]
		if nomi.is_empty():
			continue
		var f: int = mini(i, PROB.size() - 1)
		var quanti: int = (1 if ctx.rng.prossimo() < PROB[f] * r else 0) + (1 if ctx.rng.prossimo() < PROB_SECONDO[f] * r else 0)
		if quanti == 0:
			continue
		var medio: float = 0.0
		for n: String in nomi:
			medio += Potenza.roster_level(sv.d["rost"][n])
		medio /= nomi.size()
		for j in quanti:
			var club: String = nomi[int(floorf(ctx.rng.prossimo() * nomi.size()))]
			var o: Dictionary = talento(sv, ctx, club, medio, f, "%s|tal|%s|%d|%d" % [Js.stringa(sv.d.get("seed")), club, sv.season, j])
			(sv.d["rost"][club] as Array).append(o)
			nuovi.append({"o": o, "club": club, "fascia": i})
	return nuovi


static func ritmo(sv: StatoCarriera, squadre: int) -> float:
	var in_giro: int = campioni(sv)
	return RITMO_POCHI if in_giro * 2 < squadre else (RITMO_TANTI if in_giro > squadre else 1.0)


## Quanti campioni ci sono nelle squadre del computer: chi e' almeno a FUORICLASSE e i giovani che ci stanno arrivando.
static func campioni(sv: StatoCarriera) -> int:
	var n: int = 0
	for rosa: Array in (sv.d["rost"] as Dictionary).values():
		for o: Dictionary in rosa:
			n += int(Overall.ovr_x(o) >= (QUASI_FUORICLASSE if int(o["age"]) < 25 else FUORICLASSE))
	return n


static func talento(sv: StatoCarriera, ctx: ContestoCarriera, club: String, medio: float, f: int, seme: String) -> Dictionary:
	var ora: float = minf(ORA_MAX, medio + lerpf(ORA[f].x, ORA[f].y, ctx.rng.prossimo()))
	var tetto: int = maxi(ceili(ora) + 4, int(floorf(lerpf(TETTO[f].x, TETTO[f].y + 1, ctx.rng.prossimo()))))
	var o: Dictionary = GiocatoriGenerati.gen_player(ora, 18 + int(floorf(ctx.rng.prossimo() * 4.0)), seme, Potenziali.pot_b(float(tetto)), str(sv.d.get("lk", "")))
	ProfiliPotenziale.assegna(o, ProfiliPotenziale.riferimento(sv, club), seme, mini(98, tetto))
	o["fen"] = sv.season
	return o


## Vero se la correzione in giu' del livello del club non deve toccare questo giocatore (`r`: il ritmo della stagione).
static func protetto(o: Dictionary, r: float, R: Callable) -> bool:
	if RegolePwa.solo_pwa or int(o["age"]) > ETA_PROTETTA:
		return false
	return o.has("fen") or (Overall.ovr_x(o) >= CAMPIONE and R.call() < float(SALVA_CAMPIONE[r]))


## Lo spostamento del livello di ogni squadra per l'alternanza ({club: punti}). `sv.d["cicli"]` = {serie: vincitori delle ultime stagioni}; la tua squadra conta come vincitrice ma non viene toccata.
static func alternanza(sv: StatoCarriera) -> Dictionary:
	var out: Dictionary = {}
	if RegolePwa.solo_pwa:
		return out
	var cicli: Dictionary = sv.d["cicli"] if sv.d.get("cicli") is Dictionary else {}
	sv.d["cicli"] = cicli
	var nxt: Variant = sv.d.get("next")
	if nxt is Dictionary and nxt.get("champs") is Dictionary:
		for sr: String in nxt["champs"]:
			if nxt["champs"][sr] is String:
				cicli[sr] = ([nxt["champs"][sr]] + (cicli.get(sr, []) as Array)).slice(0, MEMORIA)
	var gruppi: Array = fasce(sv)
	for sr: String in cicli:
		var titoli: Dictionary = {}
		for n: String in cicli[sr]:
			titoli[n] = int(titoli.get(n, 0)) + 1
		for n: String in titoli:
			var oltre: int = int(titoli[n]) - 1
			if oltre <= 0 or n == sv.team:
				continue
			for nomi: Array in gruppi:
				if not nomi.has(n):
					continue
				out[n] = float(out.get(n, 0.0)) - minf(CALO_MAX, CALO * oltre)
				var altre: Array = nomi.filter(func(x: String) -> bool: return x != n)
				altre = Js.ordina_stabile(altre, func(a: String, b: String) -> float: return Potenza.roster_level(sv.d["rost"][b]) - Potenza.roster_level(sv.d["rost"][a]))
				for x: String in altre.slice(0, RIVALI):
					out[x] = float(out.get(x, 0.0)) + minf(RINCORSA_MAX, RINCORSA * oltre)
	return out
