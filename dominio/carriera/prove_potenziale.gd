class_name ProvePotenziale
extends RefCounted
## Due blocchi di partite e un progresso tecnico verificano lo spazio di crescita nascosto.

const ETA_MINIMA: int = 19
const ETA_MASSIMA: int = 25
const PUNTI_MINIMI: float = 40.0
# Revisione di dicembre 2026: soglia 0,45 -> 0,32 e probabilita' 0,40 -> 0,70. In 7 stagioni simulate (Serie A e B) i giovani con un'apertura salgono dall'1,8-2,8% al 5,3-5,9%:
# i talenti tardivi restano rari, ma si vedono.
const SOGLIA: float = 0.32
const PROBABILITA_BASE: float = 0.70
const BONUS_VIVAIO: float = 0.05
const LIMITE_APERTURE: int = 2
const MARGINE_OVR: float = 4.0
# La resa minima di chi e' molto piu' forte della sua serie o dei suoi avversari (era 0,65): un talento in una serie bassa cresce un po' meno, non molto meno.
const SFIDA_MIN: float = 0.72


static func _eta_valida(p: Dictionary) -> bool:
	return int(p["age"]) >= ETA_MINIMA and int(p["age"]) <= ETA_MASSIMA


static func _prove(p: Dictionary, stagione: int) -> Dictionary:
	var prove: Dictionary = p.get("prove_sviluppo", {})
	if int(prove.get("stagione", -1)) != stagione:
		prove = {"stagione": stagione, "blocchi": [{}, {}], "allenate": {}, "chiuse": false}
		p["prove_sviluppo"] = prove
	return prove


static func blocco(giornata: int, totale: int) -> int:
	return 0 if giornata * 2 < maxi(1, totale) else 1


static func probabilita(vivaio: float) -> float:
	return PROBABILITA_BASE + BONUS_VIVAIO * clampf(vivaio / Economia.FAC_MAX, 0.0, 1.0)


## Quanto rende la crescita secondo il divario tra avversari (o serie) e giocatore: chi e' molto piu' forte rende meno, fino a SFIDA_MIN.
static func sfida(divario: float) -> float:
	if divario < 0.0:
		return lerpf(SFIDA_MIN, 1.0, clampf(inverse_lerp(-16.0, 0.0, divario), 0.0, 1.0))
	if divario <= 7.0:
		return lerpf(1.0, 1.10, divario / 7.0)
	return lerpf(1.10, 0.75, clampf(inverse_lerp(7.0, 20.0, divario), 0.0, 1.0))


## Le partite confrontano le azioni utili con le opportunità attese per ruolo.
## I punti sono espressi sulla durata standard, in modo da rendere confrontabili i formati.
static func partita(p: Dictionary, stagione: int, meta: int, punti: float, avversario: float, azioni: Vector3, vivaio: int) -> void:
	if RegolePwa.solo_pwa or not _eta_valida(p) or punti <= 0.0:
		return
	var ruolo: String = Overall.pos_of(p)
	var divario: float = avversario - Overall.rate(p["s"], ruolo)
	if divario < -12.0 or divario > 20.0:
		return
	var prove: Dictionary = _prove(p, stagione)
	if prove["chiuse"]:
		return
	var dati: Dictionary = prove["blocchi"][meta]
	var spazio: float = maxf(0.0, 130.0 - float(dati.get("punti", 0.0)))
	if spazio <= 0.0:
		return
	azioni *= minf(1.0, spazio / punti)
	punti = minf(punti, spazio)
	var atteso: Vector3 = _atteso(ruolo, punti, divario)
	var scarti: Vector3 = azioni.clamp(Vector3(), Vector3.ONE * punti * 0.3) - atteso
	dati["punti"] = float(dati.get("punti", 0.0)) + punti
	dati["vivaio"] = float(dati.get("vivaio", 0.0)) + punti * vivaio
	var residui: Array = dati.get("scarti", [0.0, 0.0, 0.0])
	var opportunita: Array = dati.get("atteso", [0.0, 0.0, 0.0])
	for i: int in 3:
		residui[i] += scarti[i]
		opportunita[i] += atteso[i]
	dati["scarti"] = residui
	dati["atteso"] = opportunita



static func _atteso(ruolo: String, punti: float, divario: float) -> Vector3:
	var tassi: Vector3 = Vector3(0.095, 0.032, 0.045) if ruolo == "H" else Vector3(0.042, 0.081, 0.050)
	if ruolo == "D":
		tassi = Vector3(0.034, 0.048, 0.085)
	return tassi * punti * clampf(1.0 - divario * 0.012, 0.76, 1.16)


static func livello_ia(sv: StatoCarriera, club: String) -> int:
	# Gli investimenti IA seguono il livello storico, con lo stesso tetto del club gestito.
	var livelli: Dictionary = sv.d.get("bacini_potenziale", {})
	return clampi(int(Js.arrotonda((float(livelli.get(club, 60.0)) - 45.0) / 9.0)), 0, Economia.FAC_MAX)


## Il risultato di una partita degli altri club non porta con sé i contatori individuali.
## Si stimano le azioni dalla rotazione, con un seme separato da quello del calendario.
static func partita_ia(sv: StatoCarriera, a: String, b: String, punti: int, giornata: int, totale: int) -> void:
	if RegolePwa.solo_pwa or a == sv.team or punti <= 0:
		return
	var rosa: Array = sv.d.get("rost", {}).get(a, [])
	if rosa.is_empty():
		return
	var sette: Array = Potenza.best_seven(rosa)
	var avversario: float = Forza.team_level(sv, b)
	var vivaio: int = livello_ia(sv, a)
	var durata: float = 15.0 / float(Forza.car_len(sv))
	var totale_punti: float = punti * durata
	var riserve: int = mini(4, rosa.size() - sette.size())
	var altre: Array = rosa.filter(func(p: Dictionary) -> bool: return not sette.any(func(o: Dictionary) -> bool: return is_same(o, p)))
	var quota_titolari: float = (7.0 - 0.4 * riserve) / 7.0
	for p: Dictionary in rosa:
		if not _eta_valida(p) or int(p.get("inj", 0)) > 0:
			continue
		var riserva: bool = not sette.any(func(o: Dictionary) -> bool: return is_same(o, p))
		# Le seconde linee ruotano, senza assegnare più di sette posti per punto.
		if riserva and posmod(altre.find(p) - giornata, altre.size()) >= riserve:
			continue
		var esposizione: float = totale_punti * (0.4 if riserva else quota_titolari)
		var ruolo: String = Overall.pos_of(p)
		var atteso: Vector3 = _atteso(ruolo, esposizione, avversario - Overall.rate(p["s"], ruolo))
		var rng: Rng = Rng.da_testo("gara|%s|%s|%d|%d" % [Identita.seme(str(p.get("full", ""))), b, sv.season, giornata])
		var forma: float = 0.7 + float(Js.hash_str("rendimento|" + Identita.seme(str(p.get("full", "")))) % 61) / 100.0
		var azioni: Vector3 = atteso * forma
		for i: int in 3:
			azioni[i] *= rng.intervallo(0.55, 1.45)
		partita(p, sv.season, blocco(giornata, totale), esposizione, avversario, azioni, vivaio)


static func allenamento(p: Dictionary, stagione: int, cambi: Array) -> void:
	if RegolePwa.solo_pwa or not _eta_valida(p) or cambi.is_empty():
		return
	var prove: Dictionary = _prove(p, stagione)
	if prove["chiuse"]:
		return
	var allenate: Dictionary = prove["allenate"]
	for cambio: Dictionary in cambi:
		allenate[cambio["k"]] = true


static func _segnale(dati: Dictionary, indice: int) -> float:
	var atteso: Array = dati["atteso"]
	var scarti: Array = dati["scarti"]
	# La metà di stagione attenua il peso di pochi eventi fortunati.
	return scarti[indice] / sqrt(atteso[indice] + 4.0)


## Valuta la stagione e poi butta i conteggi: servono solo finche' la stagione e' in corso (a salvarli, in sei stagioni, erano circa 240 KB di carriera).
static func valuta(p: Dictionary, stagione: int) -> bool:
	var esito: bool = _valuta(p, stagione)
	_compatta(p, stagione)
	return esito


## Dopo la valutazione restano solo la stagione e il segno «chiuse»: `partita`, `allenamento` e `valuta` si fermano li' prima di leggere i blocchi,
## e una stagione nuova ricomincia da una scheda vuota (`_prove`). La chiave resta, perche' age_players la usa per riconoscere chi ha una scheda.
static func _compatta(p: Dictionary, stagione: int) -> void:
	var prove: Variant = p.get("prove_sviluppo")
	if prove is Dictionary and prove.has("blocchi") and int(prove.get("stagione", -1)) <= stagione:
		p["prove_sviluppo"] = {"stagione": int(prove.get("stagione", -1)), "chiuse": true}


static func _valuta(p: Dictionary, stagione: int) -> bool:
	if RegolePwa.solo_pwa or not _eta_valida(p) or int(p.get("aperture_sviluppo", p.get("ext", 0))) >= LIMITE_APERTURE:
		return false
	var prove: Dictionary = p.get("prove_sviluppo", {})
	if int(prove.get("stagione", -1)) != stagione or bool(prove.get("chiuse", false)):
		return false
	prove["chiuse"] = true
	var prima: Dictionary = prove["blocchi"][0]
	var seconda: Dictionary = prove["blocchi"][1]
	var minimo: float = minf(float(prima.get("punti", 0.0)), float(seconda.get("punti", 0.0)))
	if minimo < PUNTI_MINIMI:
		return false
	var allenate: Dictionary = prove["allenate"]
	var famiglia: Array = []
	var miglior: float = SOGLIA
	for i: int in ProfiliPotenziale.FAMIGLIE.size():
		var segnale: int = [0, 1, 1, 2][i]
		var valore: float = minf(_segnale(prima, segnale), _segnale(seconda, segnale))
		if valore >= miglior and ProfiliPotenziale.FAMIGLIE[i].any(func(k: String) -> bool: return allenate.has(k)):
			famiglia = ProfiliPotenziale.FAMIGLIE[i]
			miglior = valore
	if famiglia.is_empty():
		return false
	var vivaio: float = 0.5 * (float(prima["vivaio"]) / float(prima["punti"]) + float(seconda["vivaio"]) / float(seconda["punti"]))
	var rng: Rng = Rng.da_testo("apertura|%s|%d" % [Identita.seme(str(p.get("full", ""))), stagione])
	if rng.prossimo() >= probabilita(vivaio):
		return false
	ProfiliPotenziale.prepara_riserva(p)
	var limiti: Dictionary = p["cap_sviluppo"]
	var riserva: Dictionary = p["riserva_sviluppo"]
	var ruolo: String = Overall.role_r(p)
	var base: float = Overall.valuta(p["base_sviluppo"], ruolo)
	var modificato: bool = false
	for k: String in famiglia:
		var precedente: int = int(limiti[k])
		if not allenate.has(k) or precedente >= int(riserva[k]):
			continue
		limiti[k] = mini(int(riserva[k]), precedente + 1 + int(floorf(rng.prossimo() * 3.0)))
		while int(limiti[k]) > precedente and Overall.valuta(limiti, ruolo) > base + MARGINE_OVR:
			limiti[k] -= 1
		modificato = modificato or int(limiti[k]) > precedente
	if modificato:
		p["aperture_sviluppo"] = int(p.get("aperture_sviluppo", p.get("ext", 0))) + 1
	return modificato
