class_name Scuse
extends RefCounted
## Le scuse: con il morale basso i giocatori trovano scuse per non giocare o arrivano in cattive condizioni. Sono imprevisti (SV.evt) con un sorteggio a parte.
## PWA: SCUSE_*, HANG_*, scuseTierK, scuseChance, scuseChi, scusaNome, scusaFuori, scusaGiu, SCUSE, rollScusa (30-carriera/34-scuse.js).
## Una scusa e' {id, a:{f: nome completo}}: titolo e testo con `testo`, le scelte con `opzioni`, l'effetto di una scelta con `applica`.

const SCUSE_MOR: float = 55.0
const SCUSE_P: float = 0.08
const SCUSE_STEP: float = 0.01
const SCUSE_MAX: float = 0.5
const SCUSE_FIT: int = 10
const SCUSE_RAISE: float = 0.2
const SCUSE_NO: float = 6.0
## Solo app (docs/DIFFERENZE-NOTE.md): le scuse sono imprevisti, non un appuntamento fisso. Nella PWA con il morale a 30 arrivavano dopo una
## partita su tre e allo stesso giocatore anche piu' volte. Qui la probabilita' e' moltiplicata per SCUSE_K_APP, tra una scusa e l'altra
## passano almeno SCUSE_PAUSA_APP partite e ogni giocatore ne trova al massimo una a stagione (Imprevisti).
const SCUSE_K_APP: float = 0.5
const SCUSE_PAUSA_APP: int = 4
const HANG_RAVE: float = 0.15
const HANG_FUMO: float = 0.2
# per ogni scusa: soglia di morale, chi puo' capitare (adulti, salta, senza aumento)
const SCUSE: Dictionary = {
	"rave": {"mor": 55.0, "adulti": true},
	"judo": {"mor": 50.0, "salta": true},
	"basket": {"mor": 50.0, "salta": true},
	"fumo": {"mor": 55.0, "adulti": true},
	"ferie": {"mor": 40.0, "adulti": true, "senza_aumento": true},
}

# Le soglie originali servono alle prove di parità con la PWA.
const SOGLIE_PWA: Dictionary = {"basket": 45.0, "fumo": 40.0, "ferie": 35.0}


## PWA: scuseTierK(). Quanto pesa il livello del campionato: 1 nell'ultima serie, 0,8 in quelle di mezzo, 0,6 nella principale.
static func tier_k(sv: StatoCarriera) -> float:
	if Mondo.is_us(sv):
		return 0.6
	if Mondo.is_ln(sv):
		var t: Array = StagioneLega.tiers(sv)
		var i: int = 0
		for j in t.size():
			if t[j]["id"] == sv.d["ln"]["tier"]:
				i = j
		return 0.6 if (t.size() < 2 or i <= 0) else (1.0 if i == t.size() - 1 else 0.8)
	return 1.0 if sv.sr == "C" else (0.8 if sv.sr == "B" else 0.6)


## PWA: scuseChance(). La probabilita' di una scusa dopo una partita (zero con il morale alto).
static func chance(sv: StatoCarriera) -> float:
	if sv.mor >= SCUSE_MOR:
		return 0.0
	return minf(SCUSE_MAX, SCUSE_P + (SCUSE_MOR - sv.mor) * SCUSE_STEP) * tier_k(sv)


## PWA: scuseChi(o). A chi puo' capitare: di preferenza a chi e' in una linea; chi salta partite solo se ne restano abbastanza. Ritorna {f} o null.
static func chi(sv: StatoCarriera, ctx: ContestoCarriera, o: Dictionary) -> Variant:
	var sani: int = 0
	for p in sv.squad:
		if int(p.get("inj", 0)) == 0:
			sani += 1
	if o.get("salta") and sani < SCUSE_FIT:
		return null
	var gia: Array = [] if RegolePwa.solo_pwa else Imprevisti.di_stagione(sv, "scuse")   # solo app: una scusa a testa per stagione
	var ok: Array = sv.squad.filter(func(p: Dictionary) -> bool:
		return int(p.get("inj", 0)) == 0 and not p.get("hang") and (not o.get("adulti") or p["age"] >= 18) and (not o.get("senza_aumento") or not p.get("raise")) and not gia.has(p["full"]))
	var lo: Array = sv.d.get("lineO", [])
	var ld: Array = sv.d.get("lineD", [])
	var in_l: Array = ok.filter(func(p: Dictionary) -> bool: return lo.has(p["full"]) or ld.has(p["full"]))
	var L: Array = in_l if not in_l.is_empty() else ok
	if L.is_empty():
		return null
	return {"f": L[int(floorf(ctx.rng.prossimo() * L.size()))]["full"]}


static func _giocatore(sv: StatoCarriera, a: Dictionary) -> Variant:
	var i: int = RosaLinee.by_full(sv, str(a["f"]))
	return sv.squad[i] if i >= 0 else null


## PWA: scusaNome(a).
static func nome(sv: StatoCarriera, a: Dictionary) -> String:
	var p: Variant = _giocatore(sv, a)
	return Notizie.pname(p) if p != null else "Un giocatore"


## PWA: SCUSE[id].t(a). [titolo, testo]. Nell'app i titoli sono quelli delle vignette e la scusa «fumo» e' anonima (scelta dell'app, docs/DIFFERENZE-NOTE.md).
static func testo(sv: StatoCarriera, id: String, a: Dictionary) -> Array:
	var n: String = nome(sv, a)
	var pwa: bool = RegolePwa.solo_pwa
	match id:
		"rave":
			return ["Notte lunga" if pwa else "Serata tecno", "%s la sera prima della partita era a un rave." % n]
		"judo":
			return ["Lezione di judo", "%s ha una lezione di judo proprio il giorno della prossima partita." % n]
		"basket":
			return ["Basket al parchetto" if pwa else "Baskettino", "%s ha preso una storta giocando a basket con gli amici al parchetto." % n]
		"fumo":
			if pwa:
				return ["Riflessi lenti", "%s ha fumato troppe canne prima di giocare." % n]
			return ["Testa tra le nuvole", "Anonimo ha la testa tra le nuvole: ieri sera ha esagerato."]
	var p: Variant = _giocatore(sv, a)
	return ["Vacanze in coppia" if pwa else "Vacanza", "%s deve andare in vacanza con %s e chiede un aumento di stipendio del %d%%." % [n, "il fidanzato" if (p != null and p.get("f")) else "la fidanzata", int(Js.arrotonda(SCUSE_RAISE * 100.0))]]


## La battuta che il giocatore dice nella vignetta (scelta dell'app, la PWA non ha le vignette).
static func frase(id: String) -> String:
	match id:
		"rave":
			return "Che serata, mister… ho ancora la musica nelle orecchie."
		"judo":
			return "Mister, il giorno della partita ho lezione di judo: non ci sono."
		"basket":
			return "Ahi! Giocavo a basket con gli amici e ho preso una storta."
		"fumo":
			return "Scusa mister… ho la testa annebbiata."
	return "Mister, devo andare in vacanza: mi serve un aumento."


## Cio' che succede con la scusa (le righe della vignetta). I numeri sono quelli di HANG_*, SCUSE_RAISE e SCUSE_NO.
static func effetto(id: String) -> Array:
	match id:
		"rave":
			return ["Statistiche −15% nella prossima partita."]
		"judo":
			return ["Salta la prossima partita."]
		"basket":
			return ["Infortunio: salta due partite."]
		"fumo":
			return ["Statistiche −20% nella prossima partita."]
	return ["Se accetti: stipendio +20% fino a fine stagione.", "Se rifiuti: morale −6."]


## PWA: SCUSE[id].o(a). Le etichette delle scelte.
static func opzioni(id: String) -> Array:
	if id == "ferie":
		return ["Accetta: stipendio +%d%% fino a fine stagione" % int(Js.arrotonda(SCUSE_RAISE * 100.0)), "Rifiuta: −%d morale" % int(SCUSE_NO)]
	return ["Capito"]


static func _giu(sv: StatoCarriera, a: Dictionary, k: float) -> String:
	var p: Variant = _giocatore(sv, a)
	if p != null:
		p["hang"] = k
	return "Nella prossima partita le sue statistiche calano del %d%%." % int(Js.arrotonda(k * 100.0))


static func _fuori(sv: StatoCarriera, a: Dictionary, n: int, abs_: bool) -> void:
	var p: Variant = _giocatore(sv, a)
	if p != null:
		p["inj"] = n
		p["abs"] = 1 if abs_ else 0
		p["injNew"] = false
		RosaLinee.fix_lines(sv)


## L'effetto della scelta `i` di una scusa. Ritorna il messaggio.
static func applica(sv: StatoCarriera, id: String, a: Dictionary, i: int) -> String:
	match id:
		"rave":
			return _giu(sv, a, HANG_RAVE)
		"fumo":
			return _giu(sv, a, HANG_FUMO)
		"judo":
			_fuori(sv, a, 1, true)
			return "Salta la prossima partita."
		"basket":
			_fuori(sv, a, 2, false)
			return "Infortunio: salta due partite."
	if i == 0:
		var p: Variant = _giocatore(sv, a)
		if p != null:
			p["raise"] = SCUSE_RAISE
		return "Aumento concesso: resta sereno fino a fine stagione."
	sv.mor = clampf(sv.mor - SCUSE_NO, 0.0, 100.0)
	return "Aumento rifiutato: lo spogliatoio mormora."


## PWA: rollScusa(force). Dopo ogni partita di campionato, se non c'e' gia' un imprevisto in attesa.
static func roll(sv: StatoCarriera, ctx: ContestoCarriera, force: bool = false) -> void:
	var app: bool = not RegolePwa.solo_pwa
	if app and sv.event == "camp":
		Imprevisti.conta_partita(sv)
	if sv.d.get("evt") or sv.event != "camp" or sv.d.get("done", false) or sv.d.get("fired"):
		return
	if app and not force and Imprevisti.partite_dall_ultima_scusa(sv) < SCUSE_PAUSA_APP:
		return
	var pr: float = chance(sv) * (SCUSE_K_APP if app else 1.0)
	if not force:
		if pr == 0.0:
			return
		if ctx.rng.prossimo() >= pr:
			return
	var ids: Array = []
	for k in SCUSE:
		var scusa: Dictionary = SCUSE[k]
		var soglia: float = SOGLIE_PWA.get(k, scusa["mor"]) if RegolePwa.solo_pwa else scusa["mor"]
		if sv.mor < soglia and chi(sv, ctx, scusa) != null:
			ids.append(k)
	if ids.is_empty():
		return
	var k2: String = ids[int(floorf(ctx.rng.prossimo() * ids.size()))]
	var a: Variant = chi(sv, ctx, SCUSE[k2])
	sv.d["evt"] = {"id": "sc_" + k2, "a": a}
	if app:
		Imprevisti.segna_scusa(sv, str((a as Dictionary)["f"]))
