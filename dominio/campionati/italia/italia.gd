class_name Italia
extends RefCounted
## Campionato italiano Open (Serie A, B, C): rose dei club. PWA: realOpt, flavorOf, aiRoster, LEAGUES[0].roster (30-carriera/03-calendario-stagione.js, 50-schermate/16-scelta-campionato.js).


## PWA: flavorOf(n). Tipo di squadra giovanile: cambia l'eta' dei riempitivi.
static func flavor_of(n: String) -> String:
	if n.contains("U17"):
		return "u17"
	if n.contains("U20"):
		return "u20"
	for t in ["NewGen", "NextGen", "Next Gen", "Rookies"]:
		if n.contains(t):
			return "newgen"
	return "wise" if n.contains("Wise") else ""


## PWA: realOpt(n, min). In A e in B il livello della rosa viene portato alla forza della squadra; in C dipende solo da assist e mete.
static func real_opt(n: String, minimo: int) -> Dictionary:
	return opzioni_rosa(n, minimo, Dati.italia()["team"])


static func opzioni_rosa(n: String, minimo: int, team: Dictionary) -> Dictionary:
	var o: Dictionary = {"min": minimo, "flavor": flavor_of(n)}
	if team.has(n) and team[n]["series"] != "C":
		o["target"] = team[n]["power"]
	return o


const FOTTA_DEFENSE := "BFD La Fotta Defense"
const CRISAFULLI := "Crisafulli Liam"


## Rose reali condivise fra Carriera, Partita veloce e Torneo.
static func rosa_reale(n: String, seme: String, minimo: int) -> Array:
	var real: Dictionary = Dati.italia()["real"]
	var righe: Array = real.get(n, [])
	if n == FOTTA_DEFENSE and not RegolePwa.solo_pwa:
		# La fonte importata resta intatta. Senza data di nascita usiamo la mediana della rosa.
		righe = righe.duplicate()
		righe.append({"sur": "Crisafulli", "nm": "Liam", "a": 0, "g": 0, "ae": true, "rl": "D", "ov": 88})
	var rosa: Array = RoseVere.real_roster(righe, seme, real_opt(n, minimo), Precocita.valore)
	RevisioneOvr.applica_tornei(n, rosa)
	return SostituzioniAtleti.rosa(n, rosa)


## PWA: LEAGUES[0].roster(n): la rosa mostrata prima di scegliere il club (seme «preview|club», 9 giocatori minimi).
static func rosa_anteprima(n: String) -> Array:
	return rosa_reale(n, "preview|" + n, 9)


## PWA: aiRoster(n) con il seme della carriera: SV.seed + '|' + n.
static func rosa_avversaria(n: String, seme_carriera: String) -> Array:
	var team: Dictionary = Dati.italia()["team"]
	var real: Dictionary = Dati.italia()["real"]
	if real.has(n):
		return rosa_reale(n, seme_carriera + "|" + n, 7)
	return GenerazioneRose.make_roster(team[n]["power"], seme_carriera + "|" + n)
