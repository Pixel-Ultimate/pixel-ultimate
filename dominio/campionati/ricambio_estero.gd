class_name RicambioEstero
extends RefCounted
## Solo app: gli anni che passano nelle squadre che la carriera non simula. Le rose degli altri campionati nascono sempre uguali (quelle del 2026): qui si portano alla stagione della
## carriera. Chi arriva a fine carriera lascia il posto a un giovane, che negli anni matura; il livello del club oscilla piano. Serve per EUCF, scambi e mercato estero, e per il
## campionato in cui si arriva cambiando lega (prima tutti erano solo invecchiati: una lega di anziani).
## Tutto dipende solo da seme della carriera, club e stagione: la stessa squadra e' la stessa ovunque la si incontri, senza salvare niente. Il costo e' di pochi millisecondi a rosa.

const RITIRO_MIN: int = 33        # si smette tra 33 e 36 anni
const RITIRO_VARIA: int = 4
const ARRIVO_MIN: int = 18        # i nuovi arrivano tra 18 e 21 anni
const ARRIVO_VARIA: int = 4
## Quanto manca a un nuovo per valere quanto il giocatore di cui ha preso il posto, da 18 anni in su; poi e' maturo e dai 31 cala.
const MATURA: Array[float] = [-9.0, -7.0, -5.5, -4.0, -2.5, -1.5, -0.5]
const PIENO: float = 1.0
const CALO_ETA: int = 30
const CALO_ANNO: float = 1.3
const CRESCITA_VERI: float = 1.0  # Overall all'anno di chi era giovane nel 2026, fino al suo potenziale
const RARO: int = 25              # un nuovo ogni RARO e' molto piu' forte di chi sostituisce
const RARO_PIU: float = 7.0
const TETTO: float = 95.0
const ONDA_ANNI: int = 4          # il livello del club si sposta da un valore all'altro ogni ONDA_ANNI stagioni
const ONDA: float = 4.0


## Il seme da cui dipende il ricambio: quello della carriera. Chi cambia lega comincia con un seme nuovo ma tiene questo, cosi' trova le squadre che ha gia' visto da fuori.
static func seme_mondo(sv: StatoCarriera) -> String:
	return Js.stringa(sv.d.get("semeMondo", sv.d.get("seed")))


## Quello che passa alla carriera nuova chi cambia lega (AvvioCarriera.inizia, opt «mondo»).
static func eredita(sv: StatoCarriera) -> Dictionary:
	return {"semeMondo": seme_mondo(sv), "eup": sv.d.get("eup")}


## La forza da mostrare per un club offerto (dopo un esonero): quella della rosa che si troverebbe accettando, con la stessa formula di tutte le altre.
static func forza(sv: StatoCarriera, club: String) -> float:
	return Potenza.roster_power(rosa(sv, club, Mondo.rosa_anteprima(club, sv.season)))


## Lo spostamento del livello di un club in una stagione, rispetto a quello di partenza (0 alla prima stagione). I club che l'EUCF segue hanno gia' la loro forza (SV.eup): vale quella.
static func onda(sv: StatoCarriera, club: String, stagione: int) -> float:
	if RegolePwa.solo_pwa or stagione <= 1:
		return 0.0
	var eup: Variant = sv.d.get("eup")
	if eup is Dictionary and Js.vero(eup.get(club)):
		return clampf(float(eup[club]) - Mondo.club_lv(club), -2.0 * ONDA, 2.0 * ONDA)
	var t: float = float(stagione - 1) / float(ONDA_ANNI)
	var i: int = int(t)
	return lerpf(_nodo(sv, club, i), _nodo(sv, club, i + 1), t - float(i))


static func _nodo(sv: StatoCarriera, club: String, i: int) -> float:
	return 0.0 if i == 0 else (float(Js.hash_str("%s|onda|%s|%d" % [seme_mondo(sv), club, i]) % 1001) / 500.0 - 1.0) * ONDA


## La rosa di partenza (una copia nuova, la si modifica) portata alla stagione della carriera. `con_onda`: falso se chi chiama ha gia' messo l'oscillazione nel livello della rosa.
static func rosa(sv: StatoCarriera, club: String, ro: Array, con_onda: bool = true) -> Array:
	var anni: int = sv.season - 1
	if RegolePwa.solo_pwa or anni <= 0:
		return ro
	var seme: String = seme_mondo(sv)
	var lk: String = Mondo.club_lega(club)
	if lk == "IT":
		lk = ""
	var spinta: float = onda(sv, club, sv.season) if con_onda else 0.0
	var posti: Array = Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	var out: Array = []
	for j in posti.size():
		out.append(_posto(posti[j], anni, "%s|ric|%s|%d" % [seme, club, j], lk, spinta))
	return RoseLega.ln_roster_names(out) if out.all(func(o: Dictionary) -> bool: return o.has("n") and Js.vero(o.get("sur"))) else out   # la tua rosa ha gia' le schede complete: i nomi li rifa' RosaLinee


## All'avvio di una carriera a stagione avanzata (cambio di lega, esonero): il campionato in cui si arriva ha vissuto le stesse stagioni della carriera, con ritiri, giovani cresciuti e
## livelli cambiati. Con il solo invecchiamento della PWA dopo dieci anni era una lega di anziani. Va chiamata prima di `begin_season`: obiettivi, sponsor e mercato leggono queste rose.
static func porta_a_oggi(sv: StatoCarriera, opt: Dictionary) -> void:
	if RegolePwa.solo_pwa or sv.season <= 1:
		return
	sv.d.merge(opt.get("mondo", {}), true)
	var rost: Dictionary = sv.d["rost"]
	for n: String in rost:
		if rost[n] is Array:
			rost[n] = rosa(sv, n, rost[n])
	sv.d["squad"] = rosa(sv, sv.team, sv.squad).map(func(o: Dictionary) -> Dictionary: return o if o.has("role") else AvvioCarriera.da_voce_roster(o))
	RosaLinee.apply_surnames(sv)


## Chi occupa un posto della rosa dopo `anni`: ancora il giocatore di partenza, o uno dei suoi successori.
static func _posto(o: Dictionary, anni: int, seme: String, lk: String, spinta: float) -> Dictionary:
	var livello: float = Overall.ovr_x(o)
	var fine: int = maxi(RITIRO_MIN + Js.hash_str(seme + "|0") % RITIRO_VARIA, int(o["age"]) + 1 + Js.hash_str(seme + "|p") % 2)
	var restano: int = anni - (fine - int(o["age"]))
	if restano < 0:
		return _invecchia(o, anni, seme, spinta)
	var g: int = 1
	while true:
		var arrivo: int = ARRIVO_MIN + Js.hash_str("%s|a%d" % [seme, g]) % ARRIVO_VARIA
		var durata: int = RITIRO_MIN + Js.hash_str("%s|%d" % [seme, g]) % RITIRO_VARIA - arrivo
		if restano < durata:
			return _successore(livello + spinta, arrivo + restano, "%s|g%d" % [seme, g], lk)
		restano -= durata
		g += 1
	return o


static func _invecchia(o: Dictionary, anni: int, seme: String, spinta: float) -> Dictionary:
	var rg: Rng = Rng.da_testo(seme + "|eta")
	var crescita: float = 0.0
	for _y in anni:
		crescita += CRESCITA_VERI if int(o["age"]) < 25 else 0.0
		Progressione.age_player(rg, o)
	if crescita > 0.0:
		_sposta(o, minf(crescita, maxf(0.0, Progressione.pot_x(o) - Overall.ovr_x(o))))
	_sposta(o, spinta)
	return o


static func _successore(livello: float, eta: int, seme: String, lk: String) -> Dictionary:
	var pieno: float = minf(TETTO, livello + PIENO + (RARO_PIU if Js.hash_str(seme + "|r") % RARO == 0 else 0.0))
	var ora: float = pieno
	if eta - ARRIVO_MIN < MATURA.size():
		ora += MATURA[eta - ARRIVO_MIN]
	elif eta > CALO_ETA:
		ora -= CALO_ANNO * float(eta - CALO_ETA)
	var o: Dictionary = GiocatoriGenerati.gen_player(ora, eta, seme, Potenziali.pot_b(maxf(pieno + 2.0, ora + 2.0)), lk)
	o["nato"] = 1   # nato nel gioco ma giocatore a tutti gli effetti del suo club: il mercato estero lo puo' offrire
	return o


## Sposta tutte le caratteristiche dello stesso valore (in su non oltre i limiti del giocatore).
static func _sposta(o: Dictionary, di: float) -> void:
	var d: int = int(Js.arrotonda(di))
	if d == 0:
		return
	for k: String in Overall.KEYS:
		var ora: float = float(o["s"][k])
		o["s"][k] = int(clampf(ora + d, 25.0, maxf(ora, Progressione.cap_x(o, k)) if d > 0 else 99.0))
