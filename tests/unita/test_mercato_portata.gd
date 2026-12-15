extends Collaudo
## Revisione di dicembre 2026 (scelta dell'app, docs/DIFFERENZE-NOTE.md): il mercato mette sempre alla portata almeno PORTATA_MIN giocatori firmabili, e mai piu' forti dei titolari.
## Con le regole della PWA (solo_pwa) il mercato resta com'era.


func area() -> String:
	return "carriera"


func _avvia(squadra: String, seme: int, pwa: bool) -> StatoCarriera:
	var ctx: ContestoCarriera = ContestoCarriera.new(seme)
	Mercato.collega(ctx)
	RegolePwa.solo_pwa = pwa
	var sv: StatoCarriera = AvvioCarriera.inizia(squadra, ctx, {"coach": null})
	RegolePwa.solo_pwa = false
	return sv


func test_il_mercato_iniziale_ha_giocatori_firmabili() -> void:
	for squadra in ["BFD La Fotta Offence", "One Tribe", "Canieporci", "DISCOVER-CUS VERONA (B)", "Pittsburgh Temper"]:
		var sv: StatoCarriera = _avvia(squadra, 5, false)
		var firmabili: Array = (sv.d["market"] as Array).filter(func(m: Dictionary) -> bool: return Mercato.can_sign(sv, m) == "")
		ok("%s: almeno %d firmabili nel mercato iniziale" % [squadra, Mercato.PORTATA_MIN], firmabili.size() >= Mercato.PORTATA_MIN, str(firmabili.size()))


func test_alla_portata_sceglie_solo_firmabili_sotto_i_titolari() -> void:
	var sv: StatoCarriera = _avvia("BFD La Fotta Offence", 5, false)
	var lv: float = Forza.squad_level(sv)
	var fa: Array = []
	for m in sv.d["market"]:
		fa.append({"o": (m["o"] as Dictionary).duplicate(true), "n": null, "v": Overall.ovr_x(m["o"])})
	# i giocatori del mercato come svincolati: forti (non firmabili per reputazione o cassa) e meno forti (firmabili)
	var out: Array = []
	var n: int = Mercato.alla_portata(sv, out, [], fa, "prova", lv)
	ok("ne aggiunge qualcuno, ma mai piu' di quanti ne servono (il campione del test ne offre pochi firmabili)", n >= 1 and n <= Mercato.PORTATA_MIN, str(n))
	uguale("...e sono nell'elenco", n, out.size())
	ok("tutti firmabili", out.all(func(m: Dictionary) -> bool: return Mercato.can_sign(sv, m) == ""))
	ok("tutti almeno %d punti sotto i titolari" % int(Mercato.PORTATA_SOTTO), out.all(func(m: Dictionary) -> bool: return Overall.ovr_x(m["o"]) <= lv - Mercato.PORTATA_SOTTO))
	ok("sono svincolati, con il tipo giusto", out.all(func(m: Dictionary) -> bool: return m["kind"] == "Svincolato" and m.get("fa") == true))
	var out2: Array = []
	Mercato.alla_portata(sv, out2, [], fa, "prova", lv)
	ok("stesso seme, stessa scelta", JSON.stringify(out) == JSON.stringify(out2))
	var pieno: Array = out.duplicate()
	while pieno.size() < Mercato.PORTATA_MIN:
		pieno.append(out[0])
	uguale("se ce ne sono gia' abbastanza non ne aggiunge", 0, Mercato.alla_portata(sv, pieno, [], fa, "prova", lv))


func test_con_le_regole_della_pwa_il_mercato_non_cambia() -> void:
	var a: StatoCarriera = _avvia("BFD La Fotta Offence", 5, true)
	var b: StatoCarriera = _avvia("BFD La Fotta Offence", 5, true)
	ok("stesso seme, stesso mercato", JSON.stringify(a.d["market"]) == JSON.stringify(b.d["market"]))
	var n: int = (a.d["market"] as Array).filter(func(m: Dictionary) -> bool: return Mercato.can_sign(a, m) == "").size()
	ok("senza le scelte dell'app in Serie A i firmabili restano pochi (come nella PWA)", n < Mercato.PORTATA_MIN, str(n))
