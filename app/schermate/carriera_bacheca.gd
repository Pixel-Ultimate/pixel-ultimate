class_name BachecaCarriera
extends RefCounted
## La Bacheca della Societa' (PWA: 50-schermate/11-traguardi-albo.js e la scheda «hon/ach/rec» di 04-club.js): i trofei, l'albo d'oro della lega (numeri romani), le tue stagioni (piazzamento e campioni),
## i traguardi con la barra, i record di sempre del club e la Hall of Fame. Solo costruzione di controlli (nessuno stato): la schermata del Club li mette in colonna. Provvisoria (tappa M6): mancano gli stemmi e i volti.


static func roman(n: int) -> String:
	n = maxi(1, n)
	var s: String = ""
	for p in [[1000, "M"], [900, "CM"], [500, "D"], [400, "CD"], [100, "C"], [90, "XC"], [50, "L"], [40, "XL"], [10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while n >= int(p[0]):
			s += p[1]
			n -= int(p[0])
	return s


static func _titolo(t: String) -> Label:
	var titolo := TemaPixel.intestazione(t, 18)
	var stile := TemaPixel.riquadro(TemaPixel.BORDO, TemaPixel.INTESTAZIONE, 0, Vector2(8, 3))
	stile.border_width_left = 3
	titolo.add_theme_stylebox_override("normal", stile)
	return titolo


static func _nota(t: String, colore: Color = TemaPixel.MUTE, dim: int = 15) -> Label:
	var l: Label = TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## PWA: leagueHonours(). Il nome della competizione e le edizioni dell'albo d'oro.
static func albo_lega(sv: StatoCarriera) -> Dictionary:
	if Mondo.is_us(sv):
		return {"name": "Nationals USA", "entries": sv.d.get("usAlb", [])}
	if Mondo.is_ln(sv):
		var lk: String = str(sv.d.get("lk", ""))
		return {"name": Campionato.SERIES_NAME[Traguardi.national_key(lk)], "entries": (sv.d.get("lnAlb", []) as Array).filter(func(e: Dictionary) -> bool: return e.get("lk") == lk)}
	return {"name": "Serie A", "entries": sv.d.get("alb", [])}


## PWA: honoursTrophies(). [chiave dei trofei, etichetta].
static func trofei_elenco(sv: StatoCarriera) -> Array:
	var lk: String = Mondo.lg_now(sv)
	var titoli: Array
	if Mondo.is_us(sv):
		titoli = [[sv.sr, "Nationals USA"]]
	elif Mondo.is_ln(sv):
		titoli = [[Traguardi.national_key(lk), "Scudetti Women" if Mondo.lega_donne(lk) else ("Nationals britannici" if lk == "UK" else "Titoli " + str(FormatiLeghe.def(lk)["de"]))]]
	else:
		titoli = [["A", "Scudetti Serie A"], ["B", "Titoli Serie B"], ["C", "Titoli Serie C"]]
	if Traguardi.league_has_promotion(lk):
		titoli.append(["promo", "Promozioni"])
	if Traguardi.league_has_europe(lk):
		titoli.append(["eu", "Titoli europei"])
	return titoli + [["aw", "Premi individuali"], ["b7", "Presenze in squadra ideale"]]


static func _griglia(numero: int, minimo: int) -> GridContainer:
	var g := GridContainer.new()
	g.add_theme_constant_override("h_separation", 7)
	g.add_theme_constant_override("v_separation", 7)
	g.resized.connect(func() -> void: g.columns = clampi(int(g.size.x / minimo), 1, numero))
	return g


## «I tuoi trofei»: i trofei si accendono quando li vinci.
static func trofei(sv: StatoCarriera) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_child(_titolo("I tuoi trofei"))
	var f := _griglia(4, 142)
	for t in trofei_elenco(sv):
		var n: int = Traguardi.trophy(sv, t[0])
		var c := PezziClub.scheda("")
		var p := c.get_parent()
		var r := HBoxContainer.new()
		c.add_child(r)
		r.add_child(IconaSezione.new("event", 23, TemaPixel.ACCENT if n else TemaPixel.MUTE))
		r.add_child(TemaPixel.etichetta(str(n), 21, TemaPixel.ACCENT if n else TemaPixel.MUTE, true))
		var nome := _nota(str(t[1]), TemaPixel.INK, 15)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(nome)
		f.add_child(p)
	v.add_child(f)
	return v


## PWA: albHTML(). Una riga per edizione, la tua squadra in evidenza.
static func albo(sv: StatoCarriera) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	var h: Dictionary = albo_lega(sv)
	v.add_child(_titolo("Albo d’oro · %s" % h["name"]))
	var righe: Array = h["entries"]
	if righe.is_empty():
		v.add_child(_nota("La prima squadra campione comparirà qui a fine stagione."))
		return v
	for e in righe:
		var punteggio: Variant = e.get("ft") if e.get("ft") != null else e.get("sc")
		var finale: String = ""
		if e.get("run") != null and str(e["run"]) != "":
			finale = ((" – ".join((punteggio as Array).map(func(x: Variant) -> String: return str(int(x)))) + " su ") if punteggio is Array else "Finale contro ") + str(e["run"])
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		var mia: bool = e.get("champ") == sv.team
		r.add_child(TemaPixel.etichetta(roman(int(e["s"])), 15, TemaPixel.MUTE))
		var n: Label = TemaPixel.etichetta(str(e["champ"]), 16, TemaPixel.ACCENT if mia else TemaPixel.INK)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.clip_text = true
		r.add_child(StemmaClub.accanto(str(e["champ"]), 18, n))
		r.add_child(TemaPixel.etichetta(finale, 13, TemaPixel.MUTE))
		v.add_child(r)
	return v


## PWA: honoursSeasonNames(x). La lega della stagione, i campioni (una riga per serie) e il nome della competizione.
static func nomi_stagione(sv: StatoCarriera, x: Dictionary) -> Dictionary:
	var sr: String = str(x.get("sr", ""))
	var tier: Variant = FormatiLeghe.livelli_registrati().get(sr)
	var lk: String = str(tier["lk"]) if tier != null else ""
	var usa: bool = sr == "U" or sr == "UW" or sr == "UM"
	var lega: String
	if usa:
		lega = StagioneUsa.conf_name(str(x["us"]["conf"])) if (x.get("us") is Dictionary and x["us"].get("conf") != null) else Campionato.SERIES_NAME.get(sr, sr)
	else:
		lega = Campionato.SERIES_NAME.get(sr, sr)
	var chiavi: Array = [sr] if usa else ([lk] if lk != "" else ["A", "B", "C"])
	var lista: Array = []
	var champs: Variant = x.get("champs")
	for k in chiavi:
		if champs is Dictionary and champs.get(k) != null:
			var nome: String = "Nationals USA" if usa else (Campionato.SERIES_NAME[Traguardi.national_key(lk)] if lk != "" else Campionato.SERIES_NAME[k])
			lista.append([nome, str(champs[k])])
	return {"league": lega, "list": lista}


## «Le tue stagioni»: ogni stagione con risultato e campioni.
static func stagioni(sv: StatoCarriera) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.add_child(_titolo("Le tue stagioni"))
	var hist: Array = sv.d.get("hist", [])
	if hist.is_empty():
		v.add_child(_nota("Qui vedrai i piazzamenti e i campioni di ogni stagione."))
		return v
	var griglia := _griglia(2, 300)
	v.add_child(griglia)
	for x in hist:
		var c := PezziClub.scheda("")
		var p := c.get_parent()
		var nm: Dictionary = nomi_stagione(sv, x)
		var posizione := "#%d" % int(x["rank"])
		if Js.vero(x.get("n")):
			posizione += " / %d" % int(x["n"])
		var testa := HBoxContainer.new()
		var anno := _nota("%s · %s" % [Traduttore.tr_testo("Stagione %d" % int(x["season"])), nm["league"]], TemaPixel.INK, 18)
		anno.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testa.add_child(anno)
		testa.add_child(TemaPixel.etichetta(posizione, 18, TemaPixel.ACCENT))
		c.add_child(TemaPixel.fascia_riepilogo(testa))
		var res: String = "%d %s · %d %s" % [int(x.get("w", 0)), Traduttore.sigla("V"), int(x.get("l", 0)), Traduttore.sigla("S")]
		if Js.vero(x.get("obj")):
			res += " · " + Traduttore.tr_testo("Bonus dello sponsor")
		if Js.vero(x.get("short")):
			res += " · " + Traduttore.tr_testo(x["short"])
		if Js.vero(x.get("mvp")):
			res += " · MVP %s%s" % [x["mvp"], (" (%s)" % Traduttore.tr_testo(str(x["mvpS"]))) if Js.vero(x.get("mvpS")) else ""]
		c.add_child(_nota(res))
		if not (nm["list"] as Array).is_empty():
			c.add_child(_nota("Campioni", TemaPixel.ACCENT, 14))
			for l in nm["list"]:
				c.add_child(_nota("%s: %s" % [l[0], l[1]], TemaPixel.INK, 14))
		griglia.add_child(p)
	return v


## PWA: achHTML(). I traguardi con la barra; prima quelli in corso (i piu' vicini in alto), gli ottenuti in fondo.
static func traguardi(sv: StatoCarriera) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	var g: Dictionary = Traguardi.ach_pct(sv)
	v.add_child(_titolo("Traguardi"))
	v.add_child(TemaPixel.etichetta("%d%% · %d su %d completati" % [int(g["pct"]), int(g["n"]), int(g["tot"])], 18, TemaPixel.INK))
	v.add_child(_barra(float(g["pct"])))
	var st: Array = (Traguardi.ach_list(sv) as Array).map(func(a: Array) -> Dictionary: return Traguardi.ach_state(sv, a))
	st = Js.ordina_stabile(st, func(a: Dictionary, b: Dictionary) -> float:
		var d: float = float(int(Js.vero(a["done"])) - int(Js.vero(b["done"])))
		return d if d != 0.0 else float(int(b["pct"]) - int(a["pct"])))
	var griglia := _griglia(3, 197)
	v.add_child(griglia)
	for a in st:
		var c := PezziClub.scheda("")
		var r := HBoxContainer.new()
		c.add_child(r)
		var tinta := TemaPixel.GOOD if a["done"] else TemaPixel.ACCENT
		r.add_child(IconaSezione.new("event", 22, tinta))
		var nome := _nota(str(a["name"]), tinta, 17)
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(nome)
		c.add_child(_nota(str(a["txt"]), TemaPixel.MUTE, 13))
		c.add_child(_barra(float(a["pct"])))
		c.add_child(_nota(("Raggiunto · stagione %d" % int(a["s"])) if a["done"] else "%d / %d · premio %d" % [int(a["v"]), int(a["goal"]), int(a["rw"])], TemaPixel.MUTE, 13))
		griglia.add_child(c.get_parent())
	return v


static func _barra(pct: float) -> Control:
	var b: ProgressBar = ProgressBar.new()
	b.min_value = 0.0
	b.max_value = 100.0
	b.value = pct
	b.show_percentage = false
	b.add_theme_stylebox_override("background", TemaPixel.riquadro(Color("#152336"), Color.BLACK, 1))
	b.add_theme_stylebox_override("fill", TemaPixel.riquadro(TemaPixel.GOOD if pct >= 100 else TemaPixel.ACCENT, Color.BLACK, 1))
	b.custom_minimum_size = Vector2(0, 10)
	return b


static func _categoria(titolo: String) -> VBoxContainer:
	var col := PezziClub.scheda("")
	var pannello := col.get_parent() as PanelContainer
	pannello.size_flags_vertical = Control.SIZE_FILL
	pannello.custom_minimum_size.y = 52
	col.add_child(_titolo(titolo))
	return col


## Le classifiche di sempre del club: i giocatori in rosa piu' chi e' stato ceduto o si e' ritirato, i record di una stagione, la Hall of Fame.
static func record(sv: StatoCarriera) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	var tutti: Array = []
	for p in sv.squad:
		var car: Variant = p.get("car")
		if car is Dictionary and int(car.get("mp", 0)) > 0:
			tutti.append({"name": p.get("label", p.get("name")), "mp": int(car["mp"]), "g": int(car.get("g", 0)), "a": int(car.get("a", 0)), "b": int(car.get("b", 0)), "aw": (p.get("aw", []) as Array).size(), "cur": true})
	tutti.append_array(sv.d.get("former", []))
	var griglia: GridContainer = GridContainer.new()
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 8)
	griglia.resized.connect(func() -> void: griglia.columns = clampi(int(griglia.size.x / 245.0), 1, 3))
	v.add_child(griglia)
	for k in [["g", "Mete di sempre"], ["a", "Assist di sempre"], ["b", "Difese di sempre"], ["mp", "Presenze"], ["aw", "Premi vinti"]]:
		var r: Array = Js.ordina_stabile(tutti.filter(func(q: Dictionary) -> bool: return int(q.get(k[0], 0)) > 0), func(a: Dictionary, b: Dictionary) -> float: return float(int(b.get(k[0], 0)) - int(a.get(k[0], 0)))).slice(0, 6)
		var scheda: VBoxContainer = _categoria(k[1])
		griglia.add_child(scheda.get_parent())
		if r.is_empty():
			scheda.add_child(_nota("Ancora nessun dato."))
		var posto: int = 0
		for i in r.size():
			var q: Dictionary = r[i]
			if i == 0 or int(q[k[0]]) != int(r[i - 1][k[0]]):
				posto = i + 1
			scheda.add_child(_riga_record(posto, q, int(q[k[0]])))
	var stagione: VBoxContainer = _categoria("Record di una stagione")
	griglia.add_child(stagione.get_parent())
	var rec: Variant = sv.d.get("rec")
	var righe: int = 0
	if rec is Dictionary:
		for k in ["g", "a", "b"]:
			var x: Variant = rec.get(k)
			if x is Dictionary and Js.vero(x.get("v")):
				stagione.add_child(_nota("%s · %s" % [Traduttore.tr_testo(str(x["lab"]).capitalize()), Traduttore.tr_testo("Stagione %d" % int(x["season"]))], TemaPixel.MUTE, 14))
				stagione.add_child(_riga_record(1, {"name": x["name"], "cur": true}, int(x["v"])))
				righe += 1
	if righe == 0:
		stagione.add_child(_nota("Ancora nessun dato."))
		v.add_child(_nota("I record di una stagione compariranno qui. In grigio, nelle classifiche, chi non è più in rosa."))
	var famosi: VBoxContainer = _categoria("Hall of Fame")
	famosi.add_child(hall(sv))
	v.add_child(famosi.get_parent())
	return v


static func _riga_record(posto: int, q: Dictionary, valore: int) -> Control:
	var pannello: PanelContainer = PanelContainer.new()
	var medaglie: Array[Color] = [TemaPixel.ACCENT, Color("#d8e6f4"), Color("#f0ad79")]
	var colore: Color = medaglie[posto - 1] if posto <= 3 else TemaPixel.MUTE
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#21324c") if posto == 1 else Color("#354e70"), colore, 0, Vector2(6, 2))
	stile.border_width_left = 3 if posto <= 3 else 0
	pannello.add_theme_stylebox_override("panel", stile)
	var riga: HBoxContainer = HBoxContainer.new()
	pannello.add_child(riga)
	var numero: Label = TemaPixel.etichetta(str(posto), 12, colore, true)
	numero.custom_minimum_size.x = 18
	numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(numero)
	var nome: Label = _nota(str(q["name"]), TemaPixel.INK if Js.vero(q.get("cur")) else TemaPixel.MUTE, 16)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(nome)
	var punti: Label = TemaPixel.etichetta(str(valore), 18, colore)
	punti.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(punti)
	return pannello


## PWA: hofHTML() e coachCard(). La carta dell'allenatore e dei grandi ritirati.
static func hall(sv: StatoCarriera) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	if Js.vero(sv.d.get("coach")):
		v.add_child(_nota(Traduttore.tr_testo("In panchina · %s · stagione %d con %s · vittorie %d · titoli %d") % [Allenatore.nome(sv), sv.season, sv.team, Traguardi.wins_tot(sv), Traguardi.italian_titles(sv) + Traguardi.trophy(sv, "U") + Traguardi.trophy(sv, "UW") + Traguardi.trophy(sv, "UM")], TemaPixel.INK))
	var hof: Array = sv.d.get("hof", [])
	if hof.is_empty():
		v.add_child(_nota("I grandi giocatori che si ritirano dopo una carriera speciale (molte partite e mete, due premi o tre titoli) entrano qui."))
	for x in hof.slice(0, 12):
		v.add_child(_nota("%s%s · %d %s · %d partite · mete %d · assist %d · difese %d" % [x.get("nk", x.get("name")), (" (%s)" % Overall.POS_NAME.get(x.get("pos"), "")) if Overall.POS_NAME.has(x.get("pos")) else "", int(x.get("yrs", 0)), "stagioni" if int(x.get("yrs", 0)) != 1 else "stagione", int(x.get("mp", 0)), int(x.get("g", 0)), int(x.get("a", 0)), int(x.get("b", 0))], TemaPixel.ACCENT, 14))
	return v
