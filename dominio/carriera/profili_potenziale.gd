class_name ProfiliPotenziale
extends RefCounted
## Fasce comuni di potenziale e profilo individuale dei prospetti della Carriera Godot.

const FASCE: Array[Vector2i] = [Vector2i(44, 58), Vector2i(59, 71), Vector2i(72, 82), Vector2i(83, 90)]
const PESI: Array[Vector4] = [
	Vector4(76.75, 18.0, 4.5, 0.75),
	Vector4(59.0, 31.0, 9.0, 1.0),
	Vector4(38.0, 40.0, 19.0, 3.0),
]
# Mediane dei sette titolari delle rose di anteprima di C, B e A.
const NODI: Vector3 = Vector3(49.36, 67.71, 80.89)
const FAMIGLIE: Array[Array] = [
	["lan", "buc", "spa", "pre"],
	["vel", "sca", "agi", "sal", "tuf"],
	["res"],
	["dif", "vis"],
]
const CAMPI: Array[String] = ["cap_sviluppo", "riserva_sviluppo", "base_sviluppo", "prove_sviluppo", "aperture_sviluppo"]


static func pesi(livello: float) -> Vector4:
	if livello <= NODI.y:
		return PESI[0].lerp(PESI[1], clampf(inverse_lerp(NODI.x, NODI.y, livello), 0.0, 1.0))
	return PESI[1].lerp(PESI[2], clampf(inverse_lerp(NODI.y, NODI.z, livello), 0.0, 1.0))


## La forza di riferimento è salvata prima che gli Overall della carriera inizino a muoversi.
static func inizializza_bacini(sv: StatoCarriera) -> void:
	if RegolePwa.solo_pwa or sv.d.has("bacini_potenziale"):
		return
	var livelli: Dictionary = {}
	if not sv.squad.is_empty():
		livelli[sv.team] = Forza.squad_level(sv)
	var rose: Dictionary = sv.d.get("rost", {})
	for nome: String in rose:
		if rose[nome] is Array and not (rose[nome] as Array).is_empty():
			livelli[nome] = Potenza.roster_level(rose[nome])
	sv.d["bacini_potenziale"] = livelli


static func _divisione(sv: StatoCarriera, club: String, livelli: Dictionary) -> Array:
	if Mondo.is_us(sv):
		return livelli.keys() # Le conference appartengono alla stessa divisione.
	if Mondo.is_ln(sv):
		var divisioni: Dictionary = StagioneLega.ln(sv).get("T", {})
		for competizioni: Array in divisioni.values():
			var nomi: Array = []
			for competizione: Dictionary in competizioni:
				nomi.append_array(competizione.get("clubs", []))
			if club in nomi:
				return nomi
	var iscritti: Dictionary = sv.d.get("mem", {})
	for nomi: Array in iscritti.values():
		if club in nomi:
			return nomi
	return livelli.keys()


static func riferimento(sv: StatoCarriera, club: String) -> float:
	inizializza_bacini(sv)
	var livelli: Dictionary = sv.d.get("bacini_potenziale", {})
	var valori: Array = []
	for nome: String in _divisione(sv, club, livelli):
		if livelli.has(nome):
			valori.append(float(livelli[nome]))
	valori = Js.ordina_stabile(valori, func(a: float, b: float) -> float: return a - b)
	var centro: float = float(livelli.get(club, NODI.y))
	if not valori.is_empty():
		@warning_ignore("integer_division")
		var meta: int = valori.size() / 2
		centro = (valori[meta] + valori[meta - 1]) * 0.5 if valori.size() % 2 == 0 else valori[meta]
	return lerpf(centro, float(livelli.get(club, centro)), 0.25)


static func _estrai(livello: float, attuale: int, rng: Rng) -> int:
	var distribuzione: Vector4 = pesi(livello)
	var totale: float = 0.0
	for i: int in FASCE.size():
		if FASCE[i].y >= attuale:
			totale += distribuzione[i]
	var scelta: float = rng.prossimo() * totale
	for i: int in FASCE.size():
		var fascia: Vector2i = FASCE[i]
		if fascia.y < attuale:
			continue
		scelta -= distribuzione[i]
		if scelta < 0.0:
			return int(floorf(rng.intervallo(float(maxi(fascia.x, attuale)), float(fascia.y + 1))))
	return attuale


## `scelto`: il potenziale voluto (i talenti di TalentiMondo superano le fasce comuni); -1 = si estrae.
static func assegna(p: Dictionary, livello: float, seme: String, scelto: int = -1) -> void:
	var rng: Rng = Rng.da_testo("potenziale|" + seme)
	var obiettivo: int = _estrai(livello, ceili(Overall.ovr_x(p) - 0.00001), rng)
	if scelto > 0:
		obiettivo = maxi(scelto, ceili(Overall.ovr_x(p)))
	var scarti: Dictionary = {}
	for famiglia: Array in FAMIGLIE:
		var scarto: float = rng.intervallo(-6.0, 6.0)
		for k: String in famiglia:
			scarti[k] = scarto + rng.intervallo(-2.0, 2.0)
	var st: Dictionary = p["s"]
	var ruolo: String = Overall.role_r(p)
	var limiti: Dictionary = {}
	var basso: int = 0
	var alto: int = 110
	# I tetti si adattano agli attributi attuali, mai il contrario.
	while basso < alto:
		@warning_ignore("integer_division")
		var centro: int = (basso + alto) / 2
		_calcola_limiti(st, scarti, centro, limiti)
		if Overall.valuta(limiti, ruolo) >= float(obiettivo) - 0.5:
			alto = centro
		else:
			basso = centro + 1
	_calcola_limiti(st, scarti, basso, limiti)
	p["cap_sviluppo"] = limiti
	prepara_riserva(p)


static func _calcola_limiti(st: Dictionary, scarti: Dictionary, base: int, limiti: Dictionary) -> void:
	for k: String in Overall.KEYS:
		limiti[k] = clampi(int(Js.arrotonda(base + float(scarti[k]))), int(st[k]), 99)


## Per i giocatori già esistenti, i vecchi talenti continuano a dare i limiti iniziali.
static func prepara_riserva(p: Dictionary) -> void:
	if p.has("riserva_sviluppo"):
		return
	var limiti: Dictionary = p.get("cap_sviluppo", {})
	var st: Dictionary = p["s"]
	for k: String in Overall.KEYS:
		if not limiti.has(k):
			limiti[k] = ceili(maxf(float(st[k]), Progressione.cap_val(str(p.get("full", "")), k, Progressione.tal_of(p, k))))
	p["cap_sviluppo"] = limiti
	p["base_sviluppo"] = limiti.duplicate()
	var rng: Rng = Rng.da_testo("riserva|" + Identita.seme(str(p.get("full", ""))))
	var riserva: Dictionary = {}
	for famiglia: Array in FAMIGLIE:
		var margine: int = 3 + int(floorf(rng.prossimo() * 5.0)) if rng.prossimo() < 0.38 else 0
		for k: String in famiglia:
			riserva[k] = mini(99, int(limiti[k]) + margine)
	p["riserva_sviluppo"] = riserva
