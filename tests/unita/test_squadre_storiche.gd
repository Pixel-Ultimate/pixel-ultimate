extends Collaudo
## Solo app (docs/DIFFERENZE-NOTE.md): un club storico che scende sotto il suo blasone (per esempio quando smette una generazione di veterani) va sul mercato per
## rinforzarsi e il suo livello storico ci risale piano (CampionatoIA.RITORNO_BLASONE). La misura su 8 carriere da 12 stagioni e' nella pull request.

const FOTTA: String = "BFD La Fotta Offence"


func area() -> String:
	return "carriera"


func _carriera() -> StatoCarriera:
	var ctx: ContestoCarriera = ContestoCarriera.new(41)
	var sv: StatoCarriera = AvvioCarriera.avvia("SBILF CUS Udine", ctx, {"coach": null})
	CampionatoIA.league_anchors(sv)
	return sv


## Invecchia la Fotta: i suoi sette giocatori migliori perdono 6 punti in ogni statistica e la rosa scende sotto il blasone (come quando cala una generazione di veterani).
func _indebolisci(sv: StatoCarriera) -> void:
	var ro: Array = sv.d["rost"][FOTTA]
	var ord: Array = Js.ordina_stabile(ro, func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
	for o in ord.slice(0, 7):
		for k in Overall.KEYS:
			o["s"][k] = int(o["s"][k]) - 6


func test_sotto_blasone() -> void:
	var sv: StatoCarriera = _carriera()
	vicino("a inizio carriera la Fotta e' al suo blasone", 0.0, CampionatoIA.sotto_blasone(sv, FOTTA), 0.11)
	_indebolisci(sv)
	ok("con i migliori in calo e' sotto il blasone", CampionatoIA.sotto_blasone(sv, FOTTA) >= MercatoIA.RINFORZO_SOTTO, str(CampionatoIA.sotto_blasone(sv, FOTTA)))
	vicino("un club senza blasone non e' mai sotto", 0.0, CampionatoIA.sotto_blasone(sv, "nessuno"))


## Su 20 estati la Fotta indebolita compra piu' spesso con le regole dell'app che con quelle della PWA.
func test_il_club_storico_si_rinforza() -> void:
	var conta: Array = [0, 0]
	for pwa in [true, false]:
		RegolePwa.solo_pwa = pwa
		for seme in 20:
			var sv: StatoCarriera = _carriera()
			_indebolisci(sv)
			var ctx: ContestoCarriera = ContestoCarriera.new(900 + seme)
			for m in MercatoIA.ai_market(sv, ctx):
				if m["b"] == FOTTA:
					conta[0 if pwa else 1] += 1
	RegolePwa.solo_pwa = false
	ok("la Fotta indebolita va sul mercato piu' spesso (app %d, PWA %d)" % [conta[1], conta[0]], conta[1] > conta[0])
	ok("e nell'app ci va quasi ogni estate", conta[1] >= 12, str(conta[1]))


## Solo app: un club che non e' tra gli italiani (di un'altra lega) e che entra dopo la prima stagione ancora il blasone al livello vero della rosa, non al tetto 62 della serie C.
func test_club_estero_senza_tetto_62() -> void:
	var sv: StatoCarriera = _carriera()
	var forte: Array = (sv.d["rost"][FOTTA] as Array).duplicate(true)
	var livello: float = Potenza.roster_level(forte)
	ok("la rosa di prova e' sopra 62", livello > 62.0, str(livello))
	sv.d["rost"]["Club Estero Forte"] = forte
	sv.d["season"] = 2
	for pwa in [true, false]:
		RegolePwa.solo_pwa = pwa
		(sv.d["anc"] as Dictionary).erase("Club Estero Forte")
		CampionatoIA.league_anchors(sv)
		var anc: float = float(sv.d["anc"]["Club Estero Forte"])
		if pwa:
			vicino("con le regole della PWA il club estero e' fermo a 62", 62.0, anc, 0.001)
		else:
			vicino("con le regole dell'app il club estero ancora il livello vero", Js.arrotonda(livello * 10.0) / 10.0, anc, 0.001)
	RegolePwa.solo_pwa = false
