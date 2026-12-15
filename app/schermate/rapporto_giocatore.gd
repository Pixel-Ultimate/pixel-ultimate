class_name RapportoGiocatore
extends RefCounted
## Il rapporto dell'osservatore, il confronto tra due giocatori e i limiti di crescita, come righe da mettere nella scheda e nel Mercato.
## PWA: scoutReport, compareHTML (30-carriera/12-progressione-club.js), roomHTML (50-schermate/01-cruscotto-rosa.js), FIT_TXT (30-carriera/18-motivazioni.js).
## Le frasi si compongono da pezzi tradotti uno per uno, come i nodi di testo della PWA; sulla riga intera passano poi forma femminile e moneta.

const FIT_TXT: Dictionary = {1: "adatto al tuo gioco: si inserisce subito", 0: "neutro", -1: "poco adatto al tuo gioco: ci metterà di più a inserirsi"}
const OSSERVA_AZZURRO: Color = Color("#7fd8ff")


static func t(s: String) -> String:
	return Traduttore.tr_testo(s)


static func riga(testo: String, colore: Color = TemaPixel.INK, dimensione: int = 16) -> Label:
	var l: Label = TemaPixel.etichetta(testo, dimensione, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func pot_txt(o: Dictionary) -> String:
	var r: Array = Progressione.pot_range(o)
	return str(int(r[0])) if r[0] == r[1] else "%d–%d" % [int(r[0]), int(r[1])]


## PWA: roleKeys(o): le statistiche che contano per il suo ruolo.
static func chiavi_ruolo(o: Dictionary) -> Array:
	var pos: String = Overall.pos_of(o)
	var w: Dictionary = Overall.ROLE_W.get(pos if pos in ["H", "D"] else "C", {})
	return Overall.KEYS.filter(func(k: String) -> bool: return float(w.get(k, 0.0)) >= 0.06)


static func _tratto(o: Dictionary) -> String:
	var tr: String = str(o.get("trait", "")) if Js.vero(o.get("trait")) else ""
	if not Tratti.TRAITS.has(tr):
		return ""
	return "%s: %s." % [Tratti.TRAITS[tr][0], t(Tratti.TRAITS[tr][1]).to_lower()]


static func _voci(o: Dictionary, chiavi: Array) -> String:
	return ", ".join(chiavi.map(func(k: String) -> String: return "%s %d" % [t(Overall.LBL[k]), int(o["s"][k])]))


## PWA: scoutReport(o). Le righe del rapporto: ne rivela di piu' a ogni osservazione.
static func righe_osservatore(sv: StatoCarriera, o: Dictionary) -> Array:
	var sk: int = int(o.get("sk", 0))
	if sk < 1:
		return [t("Osservalo almeno una volta per leggere il rapporto.")]
	var s: Dictionary = o["s"]
	var chiavi: Array = Js.ordina_stabile(chiavi_ruolo(o), func(a: String, b: String) -> float: return float(s[b]) - float(s[a]))
	var out: Array = ["%s: %s." % [t("Punti di forza"), _voci(o, chiavi.slice(0, 2))]]
	if sk >= 2:
		var deboli: Array = chiavi.slice(-2)
		deboli.reverse()
		out.append("%s: %s." % [t("Punti deboli"), _voci(o, deboli)])
		if _tratto(o) != "":
			out.append(_tratto(o))
	else:
		out.append(t("Con una seconda osservazione: punti deboli e tratto."))
	if sk >= 3:
		var lungo: float = float(s["vel"] + s["sal"] + s["spa"]) / 3.0
		var corto: float = float(s["agi"] + s["pre"] + s["vis"]) / 3.0
		var largo: float = float(s["sca"] + s["vel"]) / 2.0
		var meglio: float = maxf(lungo, maxf(corto, largo))
		var schema: String = "Verticale o T1 (gioco lungo)" if meglio == lungo else ("Esagono o Weave (gioco corto)" if meglio == corto else "Orizzontale (campo largo)")
		var idn: Dictionary = Punto.team_identity("club|" + sv.team, Potenza.best_seven(sv.squad))
		var stile: String = "lungo" if idn["deep"] > 0.3 else ("corto" if idn["deep"] < -0.3 else "misto")
		var uguale: bool = (meglio == lungo and idn["deep"] > 0.3) or (meglio == corto and idn["deep"] < -0.3)
		out.append("%s: %s. %s %s: %s." % [t("Schemi adatti"), t(schema), t("Il vostro gioco è"), t(stile), t("si inserisce bene" if uguale else "porterebbe qualcosa di diverso")])
		var pos: String = Overall.pos_of(o)
		var stessi: Array = Js.ordina_stabile(sv.squad.filter(func(p: Dictionary) -> bool: return Overall.pos_of(p) == pos), func(a: Dictionary, b: Dictionary) -> float: return Overall.ovr_x(b) - Overall.ovr_x(a))
		var posto: int = (3 if pos == "H" else 4) - 1
		var fuori: Variant = stessi[posto] if posto < stessi.size() else null
		if fuori != null and Overall.ovr_x(o) > Overall.ovr_x(fuori):
			out.append("%s: %s %s (Overall %d)." % [t("In squadra"), t("prenderebbe il posto di"), Notizie.pname(fuori), Overall.ovr(fuori)])
		else:
			out.append("%s: %s%s." % [t("In squadra"), t("sarebbe una riserva"), (" (%s %d)" % [t("il titolare più debole ha Overall"), Overall.ovr(fuori)]) if fuori != null else ""])
	elif sk == 2:
		out.append(t("Alla terza osservazione: schemi adatti e posto in squadra."))
	return out


## PWA: compareHTML(a,b,la,lb). Statistiche una per una con la differenza, poi stipendio e valore. `stretto`: dentro una carta del mercato.
static func confronto(a: Dictionary, b: Dictionary, nome_a: String, nome_b: String, stretto: bool = false) -> GridContainer:
	var g: GridContainer = GridContainer.new()
	g.name = "confronto"
	g.columns = 4
	g.add_theme_constant_override("h_separation", 6 if stretto else 16)
	g.add_theme_constant_override("v_separation", 1)
	var cella: Callable = func(testo: String, colore: Color, destra: bool, nome_proprio: bool = false) -> void:
		var l: Label = TemaPixel.etichetta(testo, 13 if stretto else 16, colore)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		if nome_proprio:
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		if destra:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g.add_child(l)
	var lungo: int = 12 if stretto else 14
	# Il nome nell'intestazione non si taglia a meta' parola: se non ci sta va su due righe all'ultimo spazio («Baraldi» / «F.»); solo se non basta si accorcia.
	var taglia: Callable = func(s: String) -> String:
		if s.length() <= lungo:
			return s
		var i: int = s.rfind(" ")
		if i > 0 and i <= lungo and s.length() - i - 1 <= lungo:
			return s.left(i) + "\n" + s.substr(i + 1)
		return s.left(lungo - 1) + "…"
	var numero: Callable = func(nome: String, x: int, y: int) -> void:
		var d: int = x - y
		cella.call(nome, TemaPixel.MUTE, false)
		cella.call(str(x), TemaPixel.INK, true)
		cella.call(str(y), TemaPixel.INK, true)
		cella.call("+%d" % d if d > 0 else (str(d) if d < 0 else "="), TemaPixel.GOOD if d > 0 else (TemaPixel.BAD if d < 0 else TemaPixel.MUTE), true)
	var testo: Callable = func(nome: String, x: String, y: String) -> void:
		cella.call(nome, TemaPixel.MUTE, false)
		cella.call(x, TemaPixel.INK, true)
		cella.call(y, TemaPixel.INK, true)
		cella.call("", TemaPixel.INK, true)
	cella.call("", TemaPixel.INK, false)
	cella.call(taglia.call(nome_a), TemaPixel.ACCENT, true, true)
	cella.call(taglia.call(nome_b), TemaPixel.ACCENT, true, true)
	cella.call("", TemaPixel.INK, false)
	numero.call("Overall", Overall.ovr(a), Overall.ovr(b))
	testo.call("Potenziale", pot_txt(a), pot_txt(b))
	numero.call("Età", int(a["age"]), int(b["age"]))
	testo.call("Ruolo", Overall.POS_NAME[Overall.pos_of(a)], Overall.POS_NAME[Overall.pos_of(b)])
	for k in Overall.SHOW:
		numero.call(Overall.LBL[k], int(a["s"][k]), int(b["s"][k]))
	numero.call("Stipendio", int(Js.arrotonda(Economia.wage_of(a))), int(Js.arrotonda(Economia.wage_of(b))))
	numero.call("Valore", Economia.price_of(a), Economia.price_of(b))
	return g


## PWA: roomHTML(p,sure). Quanto manca al limite, per categoria (si sa solo dopo averlo osservato a fondo).
static func limiti(p: Dictionary, sicuro: bool) -> String:
	if not sicuro:
		return "%s: %s" % [t("Limiti"), t("ancora da scoprire. Osservalo (oppure tienilo in rosa: ogni stagione lo conosci meglio).")]
	var voci: Array = []
	for c in Allenamenti.CATS:
		var spazio: float = 0.0
		for k in c["keys"]:
			spazio += maxf(0.0, Progressione.cap_x(p, k) - float(p["s"][k]))
		voci.append("%s %s" % [t(c["name"]), ("+%d" % int(spazio)) if spazio > 0.0 else t("al massimo")])
	return "%s: %s (%s)" % [t("Limiti"), " · ".join(voci), t("punti ancora raggiungibili")]
