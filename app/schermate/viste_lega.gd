class_name VisteLega
extends RefCounted
## Le viste del Campionato per l'Italia e le leghe europee e quelle comuni a tutte le carriere (PWA: 50-schermate/01-cruscotto-rosa.js, 19-leghe-schermate.js, 30-carriera/17 e 22):
## classifiche a zone, calendario, migliori del campionato, tabellone dei playoff, fasi finali e livelli. Leggono soltanto lo stato della carriera. Provvisorie nella veste (tappa M6).


# ---- comuni ----

## PWA: derbyTxt().
static func derby_txt(sv: StatoCarriera) -> String:
	if not Js.vero(sv.d.get("riv")):
		return ""
	var r: Variant = sv.d.get("rivRec")
	return "Rivalità con %s: %d vittorie, %d sconfitte" % [sv.d["riv"], int(r.get("w", 0)) if r is Dictionary else 0, int(r.get("l", 0)) if r is Dictionary else 0]


## L'avversaria della giornata `r` del tuo girone (PWA: oppAt).
static func _avversaria(sv: StatoCarriera, r: int) -> String:
	var nomi: Array = sv.d["mem"][sv.sr]
	var ui: int = nomi.find(sv.team)
	var turni: Array = sv.d.get("sched", [])
	if r < 0 or r >= turni.size():
		return ""
	for m in turni[r]:
		if m[0] == ui or m[1] == ui:
			return str(nomi[m[1] if m[0] == ui else m[0]])
	return ""


## PWA: eventCalendar(). Le righe {etichetta, avversaria, su, so, prossima}: su e so sono null per le partite da giocare.
static func righe_calendario(sv: StatoCarriera) -> Array:
	var res: Array = sv.d.get("res", [])
	var prossima: Variant = GiroStagione.next_match(sv)
	var regolare: bool = Stagione.regular_phase(sv)
	var righe: Array = []
	var aggiungi: Callable = func(etichetta: String, nome: String, r: Variant, in_arrivo: bool) -> void:
		if nome == "" and r == null:
			return
		var avv: String = str(r["opp"]) if r is Dictionary and r.get("opp") != null else nome
		righe.append({"etichetta": etichetta, "avversaria": avv, "su": null if r == null else int(r["su"]), "so": null if r == null else int(r["so"]), "prossima": r == null and in_arrivo})
	if Mondo.is_us(sv):
		var U: Dictionary = sv.d["us"]
		var giornata: int = 0
		var incrocio: int = 0
		var ci: int = int(U.get("ci", 0))
		for i in StagioneUsa.US_CAL.size():
			var giocata: bool = i < ci
			var mostra: bool = giocata or regolare
			var in_arrivo: bool = regolare and i == ci
			if StagioneUsa.US_CAL[i] == "c":
				var r: Variant = res[giornata] if giornata < res.size() else null
				if mostra and (not giocata or r != null):
					aggiungi.call("Giornata %d di Conference" % (giornata + 1), _avversaria(sv, giornata), r if giocata else null, in_arrivo)
				giornata += 1
			else:
				var xl: Array = U.get("xl", [])
				var r2: Variant = xl[incrocio] if incrocio < xl.size() else null
				if mostra and (not giocata or r2 != null):
					aggiungi.call("Interregionale %d" % (incrocio + 1), StagioneUsa.cross_opp(sv, incrocio), r2 if giocata else null, in_arrivo)
				incrocio += 1
	else:
		var giocate: int = 0
		var segnata: bool = false
		for turno in (sv.d.get("sched", []) as Array).size():
			var nome: String = _avversaria(sv, turno)
			if nome == "":
				continue
			var etichetta: String = "Giornata %d" % (turno + 1)
			if turno < sv.round:
				var r3: Variant = res[giocate] if giocate < res.size() else null
				giocate += 1
				if r3 != null:
					aggiungi.call(etichetta, nome, r3, false)
			elif regolare:
				aggiungi.call(etichetta, nome, null, not segnata)
				segnata = true
	var F: Variant = sv.d["ln"].get("F") if Mondo.is_ln(sv) else null
	if F is Dictionary and sv.event == "camp":
		for lv in (F.get("pools", []) as Array) + (F["lv"] as Array):
			for rd in (lv["R"] as Array).size():
				for k in (lv["R"][rd] as Array).size():
					var m: Array = lv["R"][rd][k]
					if not Js.vero(m[0]) or not Js.vero(m[1]) or (m[0] != sv.team and m[1] != sv.team):
						continue
					var casa: bool = m[0] == sv.team
					var avv: String = m[1] if casa else m[0]
					var esito: Variant = null if m[2] == null else {"opp": avv, "su": m[2] if casa else m[3], "so": m[3] if casa else m[2]}
					var po: Variant = sv.d.get("po")
					aggiungi.call(StagioneLega.lv_label(lv, rd, k), avv, esito, esito == null and prossima != null and prossima["name"] == avv and po is Dictionary and int(po.get("round", -1)) == rd)
	elif prossima != null and not regolare:
		aggiungi.call(str(prossima["label"]), str(prossima["name"]), null, true)
	return righe


static func calendario(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var righe: Array = righe_calendario(sv)
	if righe.is_empty():
		VisteTorneo.nota(col, "Il calendario comparirà quando inizierà il campionato.")
	for r in righe:
		col.add_child(_riga_calendario(r))
	return col


## PWA: .elist li. Giornata e avversaria a sinistra, risultato a destra (sempre chiaro: nel web il colore di vinta e persa non prende, vedi docs/DIFFERENZE-NOTE.md); la prossima ha il bordo giallo.
static func _riga_calendario(r: Dictionary) -> Control:
	var punteggio: String = "Prossima" if r["prossima"] else "Da giocare"
	var c: Color = RiquadriCasa.PICCOLA
	if r["su"] != null:
		punteggio = "%d – %d" % [r["su"], r["so"]]
		c = TemaPixel.INK
	var p: PanelContainer = VisteTorneo.riga_esito("%s · %s" % [r["etichetta"], r["avversaria"]], punteggio, c, r["prossima"])
	p.add_to_group("riga_calendario")
	return p


## PWA: le colonne di leadersHTML(). I primi cinque per mete ("g"), assist ("a") o difese ("b"): a parita' chi ha giocato meno partite, poi il nome.
static func migliori(tutti: Array, chiave: String) -> Array:
	var r: Array = tutti.filter(func(x: Dictionary) -> bool: return x[chiave] > 0)
	r = Js.ordina_stabile(r, func(a: Dictionary, b: Dictionary) -> float:
		if b[chiave] != a[chiave]:
			return float(b[chiave] - a[chiave])
		if a["mp"] != b["mp"]:
			return float(a["mp"] - b["mp"])
		return float(str(a["name"]).naturalnocasecmp_to(str(b["name"]))))
	return r.slice(0, 5)


## PWA: leadersHTML().
static func statistiche(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var tutti: Array = Statistiche.ls_all(sv) if Statistiche.ls_live(sv) else []
	if tutti.is_empty():
		VisteTorneo.nota(col, "Le statistiche compariranno dopo le prime partite.")
		return col
	VisteTorneo.titolo(col, "I migliori di %s" % Campionato.SERIES_NAME.get(sv.sr, ""))
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 10)
	col.add_child(riga)
	for x in [["g", "Mete"], ["a", "Assist"], ["b", "Difese"]]:
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#304564"), Color("#3f5a7f"), 2, Vector2(10, 8)))   # PWA: .ccard
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riga.add_child(p)
		var v: VBoxContainer = VBoxContainer.new()
		p.add_child(v)
		var testa: Label = TemaPixel.etichetta(x[1], 11, TemaPixel.INTESTAZIONE, true)   # PWA: .ccard h3
		testa.uppercase = true
		v.add_child(testa)
		var primi: Array = migliori(tutti, x[0])
		if primi.is_empty():
			VisteTorneo.nota(v, "Ancora nessun dato.")
		for i in primi.size():
			var q: Dictionary = primi[i]
			var r: HBoxContainer = HBoxContainer.new()
			var posto: Label = TemaPixel.etichetta("%d." % (i + 1), 16, Color("#dde6f1"))
			posto.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			posto.custom_minimum_size.x = 18
			r.add_child(posto)
			var nomi: VBoxContainer = VBoxContainer.new()
			nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nomi.add_theme_constant_override("separation", -4)
			for t in [[str(q["name"]), 18, TemaPixel.ACCENT if q["mine"] else TemaPixel.INK], [str(q["team"]), 14, TemaPixel.ACCENT if q["mine"] else Color("#8fb4de")]]:
				var l: Label = TemaPixel.etichetta(t[0], t[1], t[2])
				l.autowrap_mode = TextServer.AUTOWRAP_OFF
				l.clip_text = true
				l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS   # nomi lunghi di squadra: «…» invece del taglio netto
				nomi.add_child(l)
			r.add_child(nomi)
			r.add_child(TemaPixel.etichetta(str(int(q[x[0]])), 18, TemaPixel.INK))
			v.add_child(r)
	return col


## La parte che riguarda solo il tuo girone, sotto la classifica: derby, ultime sette partite e la prossima, storie.
static func _le_tue(sv: StatoCarriera, col: VBoxContainer, storie: bool = true) -> void:
	if derby_txt(sv) != "":
		VisteTorneo.nota(col, derby_txt(sv) + ".")
	var res: Array = sv.d.get("res", [])
	var ultime: Array = res.slice(-7)
	for i in ultime.size():
		var r: Dictionary = ultime[i]
		col.add_child(VisteTorneo.riga_esito("Giornata %d contro %s" % [res.size() - ultime.size() + i + 1, r["opp"]], "%d – %d" % [int(r["su"]), int(r["so"])], VisteTorneo.VINTA if int(r["su"]) > int(r["so"]) else VisteTorneo.PERSA))
	var m: Variant = null if Js.vero(sv.d.get("done")) else GiroStagione.next_match(sv)
	if m != null:
		col.add_child(VisteTorneo.riga_esito("%s %s %s" % [Traduttore.tr_testo(m["label"]), Traduttore.tr_testo("contro"), m["name"]], "Prossima", RiquadriCasa.PICCOLA, true))
	if storie:
		_dal_campionato(sv, col)


## Le notizie sono salvate come testo italiano, anche nelle carriere in altre lingue.
static func _dal_campionato(sv: StatoCarriera, col: VBoxContainer) -> void:
	var dal: Array = sv.d.get("story", [])
	if dal.is_empty():
		return
	VisteTorneo.titolo(col, "Dal campionato")
	var griglia: GridContainer = GridContainer.new()
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 7)
	col.add_child(griglia)
	griglia.resized.connect(func() -> void: griglia.columns = 2 if griglia.size.x >= 620 else 1)
	for x in dal.slice(0, 6):
		griglia.add_child(_notizia(x))


static func _notizia(x: Dictionary) -> Control:
	var testo: String = x["txt"]
	var titolo: String = "Notizie"
	var colore: Color = Color("#84ceff")
	var club: String = ""
	if testo.contains(" è campione d’Italia:"):
		titolo = "Campioni d’Italia"
		club = testo.get_slice(" è campione", 0)
		colore = TemaPixel.ACCENT
	elif testo.contains(" vince la "):
		titolo = "Verdetti"
		club = testo.get_slice(" vince la ", 0)
	elif testo.contains(" è a cinque vittorie"):
		titolo = "5 vittorie di fila"
		club = testo.get_slice(" è a cinque", 0)
		colore = Color("#ffb064")
	elif testo.begins_with("Spareggio promozione") or testo.ends_with("diretta ai Nationals."):
		titolo = "Promozione" if testo.begins_with("Spareggio") else "Nationals"
		club = testo.get_slice(": sale ", 1).trim_suffix(".") if testo.begins_with("Spareggio") else testo.get_slice(" chiude ", 0)
		colore = TemaPixel.GOOD
	elif testo.begins_with("Sorpresa "):
		titolo = "Risultato a sorpresa"
		club = testo.get_slice(": ", 1).get_slice(" batte ", 0)
		colore = Color("#ffb064")
	elif testo.begins_with("Derby "):
		titolo = "Derby"
		club = testo.get_slice(" contro ", 1).get_slice(":", 0)
	elif testo.begins_with("Giro di boa") or testo.begins_with("Ranking:"):
		titolo = "Classifica"
	var pannello: PanelContainer = PanelContainer.new()
	pannello.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#283c59"), colore, 0, Vector2(10, 6))
	stile.border_width_left = 4
	pannello.add_theme_stylebox_override("panel", stile)
	var corpo: VBoxContainer = VBoxContainer.new()
	pannello.add_child(corpo)
	var testa: HBoxContainer = HBoxContainer.new()
	corpo.add_child(testa)
	if club != "":
		testa.add_child(StemmaClub.new(club, 24))
	var categoria: Label = RapportoGiocatore.riga(titolo, colore, 18)
	categoria.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	categoria.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	testa.add_child(categoria)
	testa.add_child(TemaPixel.etichetta("%s%d · %s %d" % [Traduttore.sigla_stagione(), int(x["s"]), Traduttore.sigla("G"), int(x["r"])], 14, TemaPixel.MUTE))
	var nota: Label = RapportoGiocatore.riga(testo, TemaPixel.INK, 17)
	nota.add_theme_constant_override("line_spacing", -3)
	corpo.add_child(nota)
	return pannello


## Le partite delle altre: il colore guarda la prima delle due (PWA: elist, w se vince la squadra di sinistra).
static func _ultima_giornata(sv: StatoCarriera, col: VBoxContainer, partite: Array, titolo: String) -> void:
	if partite.is_empty():
		return
	VisteTorneo.titolo(col, titolo)
	for m in partite:
		col.add_child(VisteTorneo.riga_esito("%s – %s" % [m[0], m[1]], "%d – %d" % [int(m[2]), int(m[3])], VisteTorneo.VINTA if int(m[2]) > int(m[3]) else VisteTorneo.PERSA))


# ---- Italia ----

## PWA: standingsHTML(sr). Il filo verde su chi sale (B e C), rosso su chi scende (A e B).
static func _tabella_italia(sv: StatoCarriera, serie: String, tab: Dictionary) -> Control:
	var nomi: Array = sv.d["mem"][serie]
	var ord: Array = Calendario.ranking(tab, nomi)
	var g: TabellaClassifica = TabellaClassifica.new(["Squadra e forza", Traduttore.sigla_giocate(), Traduttore.sigla("V"), Traduttore.sigla("S"), "Diff", "Pt"])
	for i in ord.size():
		var n: String = ord[i]
		var t: Dictionary = tab[n]
		var barra: Color = Color.TRANSPARENT
		if serie != "A" and i < Campionato.PROMO:
			barra = TemaPixel.GOOD
		elif serie != "C" and i >= ord.size() - Campionato.PROMO:
			barra = TemaPixel.BAD
		g.riga(i + 1, n, int(Js.arrotonda(EconomiaPartita.opp_pow_of(sv, n))), [int(t["w"]) + int(t["l"]), int(t["w"]), int(t["l"]), int(t["pf"]) - int(t["pa"]), int(t["pts"])], barra, n == sv.team)
	return g


## PWA: la parte di renderEvent con la classifica italiana della serie scelta.
static func classifica_italia(sv: StatoCarriera, serie: String) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var L: Variant = (sv.d.get("lg") as Dictionary).get(serie) if serie != sv.sr and sv.d.get("lg") is Dictionary else null
	var zone: String = (", in verde chi sale" if serie != "A" else "") + (((" e in rosso" if serie != "A" else ", in rosso") + " chi scende") if serie != "C" else "")
	VisteTorneo.nota(col, "%s, stagione %d%s%s" % [Campionato.SERIES_NAME[serie], sv.season, zone, (" · giornata %d di %d" % [int(L["round"]), (L["sched"] as Array).size()]) if L is Dictionary else ""])
	var estat: Label = col.get_child(col.get_child_count() - 1) as Label
	if estat != null:
		estat.add_theme_font_size_override("font_size", 17)
		estat.add_theme_color_override("font_color", TemaPixel.INK)
	if serie == sv.sr and playoff_in_vista(sv):   # PWA: il tabellone sta sopra la classifica della tua serie
		col.add_child(playoff_italia(sv))
	var tab: Variant = sv.d.get("tab") if serie == sv.sr else Campionato.lg_tab(sv, serie)
	if tab is Dictionary:
		col.add_child(_tabella_italia(sv, serie, tab))
	if L is Dictionary:
		_ultima_giornata(sv, col, L.get("last", []), "Ultima giornata in %s" % Campionato.SERIES_NAME[serie])
	if serie == sv.sr:
		if derby_txt(sv) != "":
			VisteTorneo.nota(col, derby_txt(sv) + ".")
		_dal_campionato(sv, col)
	return col


## PWA: SV.po.on || SV.next.po. C'e' un tabellone da mostrare?
static func playoff_in_vista(sv: StatoCarriera) -> bool:
	var po: Variant = sv.d.get("po")
	var next: Variant = sv.d.get("next")
	return (po is Dictionary and Js.vero(po.get("on"))) or (Js.vero(sv.d.get("done")) and next is Dictionary and next.get("po") is Dictionary)


## PWA: poBracketHTML(po,res). Semifinali (1ª-4ª e 2ª-3ª), finale e, per lo scudetto, il 3° posto. Con `esito` il tabellone e' quello concluso.
static func playoff_italia(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var po: Variant = sv.d.get("po")
	var next: Variant = sv.d.get("next")
	var vivo: bool = po is Dictionary and Js.vero(po.get("on"))
	var esito: Variant = null if vivo else (next.get("po") if next is Dictionary else null)
	if not vivo and not (esito is Dictionary):
		VisteTorneo.nota(col, "Il tabellone sarà disponibile dopo la stagione regolare.")
		return col
	var fonte: Dictionary = esito if esito is Dictionary else po
	var t: Array = fonte["teams"]
	var semi: Array = [null, null]
	for i in 2:
		var s: Variant = (fonte["semi"] as Array)[i] if i < (fonte["semi"] as Array).size() else null
		if s == null and esito == null:
			s = null if int(po.get("mi", -1)) == i else po.get("other")
		if s is Array and not (s as Array).is_empty():
			semi[i] = s
	var fin: Variant = fonte.get("fin")
	var finale: Array = fin if fin is Array and not (fin as Array).is_empty() else [semi[0][4] if semi[0] != null else "?", semi[1][4] if semi[1] != null else "?", null, null, null]
	var ko: Array = [[semi[0] if semi[0] != null else [t[0], t[3], null, null, null], semi[1] if semi[1] != null else [t[1], t[2], null, null, null]], [finale]]
	if fonte["kind"] == "tit":
		var terzo: Variant = esito.get("third") if esito is Dictionary else null
		if terzo is Array and not (terzo as Array).is_empty():
			(ko[1] as Array).append(terzo)
		elif semi[0] != null and semi[1] != null:
			(ko[1] as Array).append([Playoff.loser(semi[0]), Playoff.loser(semi[1]), null, null, null])
	VisteTorneo.titolo(col, str(Playoff.PO_NAME[fonte["kind"]]))
	VisteTorneo.tabellone(sv, col, {"ko": ko}, "", ["Semifinali", "Finale"], 1)
	return col


# ---- leghe europee ----

## PWA: lnMoveTxt(tr, lk). Chi sale, chi scende e chi va all'EUCF da un livello (per la scelta della squadra).
static func movimenti_txt(lk: String, tr: Dictionary) -> String:
	var d: Dictionary = FormatiLeghe.def(lk)
	var livelli: Array = d["tiers"]
	var i: int = _indice_livello(livelli, tr)
	if i < 0:
		return ""
	var fin: Array = tr["fin"]
	var f: Variant = fin[0] if not fin.is_empty() else null
	var mv: Array = d["mv"]
	var out: Array = []
	if i > 0 and not (f is Dictionary and int(f.get("f", 0)) > 1):
		out.append("Salgono le 2 finaliste." if f is Dictionary and f["m"] == "c4" else "Promosse le prime %d." % int(mv[i - 1]))
	if i < livelli.size() - 1:
		out.append("Retrocedono le ultime %d." % int(mv[i]))
	if i == 0 and Js.vero(d.get("eu")):
		out.append("Prime %d all’EUCF." % int(d["eu"]))
	return " ".join(out.map(func(f_: String) -> String: return Traduttore.tr_testo(f_)))


## PWA: lnFormatTxt(tr). Il formato del livello a parole.
static func formato_txt(lk: String, tr: Dictionary) -> String:
	var partite: Dictionary = PartiteMinime.tier_games(lk, tr)
	var giri: int = int(Js.arrotonda(float(partite["g"]) / float(partite["one"]))) if Js.vero(partite.get("one")) else 1
	var pools: int = int(tr.get("pools", 1))
	# a pezzi, come la PWA (lgTr): la frase intera cambia con la lega e il dizionario non la conosce
	var testo: String = Traduttore.tr_testo(("%d gironi%s" % [pools, " geografici (ovest ed est)" if Js.vero(tr.get("geo")) else ""]) if pools > 1 else "girone unico")
	testo += ", " + Traduttore.tr_testo("andata e ritorno" if giri > 1 else "sola andata") + " " + Traduttore.tr_testo("(%d partite)" % int(partite["g"]))
	var fin: Array = tr["fin"]
	var f: Variant = fin[0] if not fin.is_empty() else null
	var m: Dictionary = {"c4": "playoff promozione fra le prime 2 di ogni girone" if pools > 1 else "playoff fra le prime 4", "b6": "playoff fra le prime 6", "c8": "playoff fra le prime 8",
			"x8": "turno incrociato e finali di piazzamento", "p": "finali di piazzamento a coppie", "rr": "minigirone", "cross": "pool incrociati e playoff",
			"k4": "1ª promossa, 2ª-5ª spareggio per la promozione" if f is Dictionary and int(f.get("f", 0)) > 1 else "playoff fra le prime 4"}
	var voci: Array = []
	for x in fin:
		var v: String = (str(x["tag"]) + (" (andata e ritorno)" if int(x.get("legs", 0)) == 2 else "")) if x["m"] == "rr" and Js.vero(x.get("tag")) else str(m.get(x["m"], ""))
		v = Traduttore.tr_testo(v)
		if not voci.has(v):
			voci.append(v)
	var comps: int = int(tr.get("comps", 1))
	var e: String = str({"en": "and", "fr": "et", "de": "und", "es": "y"}.get(Traduttore.lingua, "e"))
	return (Traduttore.tr_testo("%d competizioni" % comps) + ", " if comps > 1 else "") + testo + (("; " + (" %s " % e).join(voci)) if not fin.is_empty() else "")


## PWA: lnZone(r,tr,n). Il colore del posto `r` (da 1): "up" playoff o promozione, "pi" spareggio, "dn" retrocessione.
static func zona(sv: StatoCarriera, r: int, tr: Dictionary, n: int) -> String:
	var livelli: Array = StagioneLega.tiers(sv)
	var i: int = _indice_livello(livelli, tr)
	var mv: Array = FormatiLeghe.season_def(str(sv.d["lk"]), sv.d["ln"]["T"])["mv"]
	var f: Variant = tr["fin"][0] if not (tr["fin"] as Array).is_empty() else null
	if i < livelli.size() - 1 and n != 0 and r > n - (int(mv[i]) if i >= 0 and i < mv.size() else 0):
		return "dn"
	if f is Dictionary and int(f.get("f", 0)) > 1:
		return "up" if r < int(f["f"]) else ("pi" if r <= int(f["t"]) else "")
	if f is Dictionary:
		return "up" if r >= int(f["f"]) and r <= int(f["t"]) else ""
	return "up" if i > 0 and r <= (int(mv[i - 1]) if i - 1 < mv.size() else 0) else ""


static func _indice_livello(livelli: Array, tr: Dictionary) -> int:
	for i in livelli.size():
		if livelli[i]["id"] == tr["id"]:
			return i
	return -1


## PWA: lnLegend(tr). La legenda dei colori: [zona, etichetta].
static func legenda(sv: StatoCarriera, tr: Dictionary) -> Array:
	var livelli: Array = StagioneLega.tiers(sv)
	var i: int = _indice_livello(livelli, tr)
	var f: Variant = tr["fin"][0] if not (tr["fin"] as Array).is_empty() else null
	var out: Array = []
	if f is Dictionary and int(f.get("f", 0)) > 1:
		out.append(["up", "sale"])
		out.append(["pi", "spareggio promozione"])
	elif f is Dictionary:
		var m: String = f["m"]
		out.append(["up", str(f.get("tag")) if m == "rr" else ("Upper pool" if m == "cross" else ("semifinali promozione" if m == "c4" and int(tr.get("pools", 1)) > 1 else (("tabellone" if m == "c8" else "playoff") if i == 0 else "fase finale")))])
	elif i > 0:
		out.append(["up", "sale"])
	if i < livelli.size() - 1:
		out.append(["dn", "scende"])
	return out


static func _colore_zona(z: String, mia: bool) -> Color:
	return TemaPixel.GOOD if z == "up" else (TemaPixel.ACCENT if z == "pi" or mia else (TemaPixel.BAD if z == "dn" else TemaPixel.INK))


## PWA: lnPoolView(). Il girone scelto con le zone colorate; nel tuo anche le statistiche, le tue partite e le storie.
static func girone_lega(sv: StatoCarriera, i: int) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var comp: Dictionary = StagioneLega.comp(sv)
	var tr: Dictionary = StagioneLega.tier_def(sv)
	var mio: int = int(sv.d["ln"]["pi"])
	var nomi: Array = comp["pools"][i]
	var L: Variant = null
	if i != mio and sv.d.get("lg") != null:
		var lg: Variant = sv.d["lg"]
		L = lg.get(i, lg.get(str(i))) if lg is Dictionary else (lg[i] if lg is Array and i < (lg as Array).size() else null)
	var gruppo: String = "Gruppo %s" % comp.get("id", "") if int(tr.get("comps", 1)) > 1 else ""
	var giornata: String = "giornata %d di %d" % [int(L["round"]), (L["sched"] as Array).size()] if L is Dictionary else ""
	if gruppo != "" or giornata != "":
		VisteTorneo.nota(col, " · ".join([gruppo, giornata].filter(func(x: String) -> bool: return x != "")))
	var colori_zona: Dictionary = {"up": TemaPixel.GOOD, "pi": TemaPixel.ACCENT, "dn": TemaPixel.BAD}
	var fila: HFlowContainer = VisteTorneo.legenda(col, legenda(sv, tr).map(func(x: Array) -> Array: return [colori_zona[x[0]], x[1]]))
	var formato: String = formato_txt(str(sv.d["lk"]), tr)
	VisteTorneo.con_i_in_fila(col, fila, formato.left(1).to_upper() + formato.substr(1) + ". A parità di vittorie contano gli scontri diretti, poi la differenza mete.")
	var tab: Variant = StagioneLega.pool_tab(sv, i)
	if tab is Dictionary:
		var ord: Array = TabelleUsa.ranking(tab, nomi)
		var colori: Array = []
		for k in ord.size():
			var z: String = zona(sv, k + 1, tr, nomi.size()) if (comp["pools"] as Array).size() == 1 else ("up" if not (tr["fin"] as Array).is_empty() and k < int(tr["fin"][0].get("t", 0)) else "")
			colori.append(_colore_zona(z, ord[k] == sv.team))
		col.add_child(VisteTorneo.tabella(sv, ord, tab, colori))
	if L is Dictionary:
		_ultima_giornata(sv, col, L.get("last", []), "Ultima giornata")
	if i == mio:
		_le_tue(sv, col)
	return col


## PWA: lnFinView(). Le fasi finali: ogni livello con la sua classifica, i turni e l'ordine finale.
static func fasi_finali(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var tr: Dictionary = StagioneLega.tier_def(sv)
	var fin: Array = tr["fin"]
	var nome: String = str(Campionato.SERIES_NAME.get(sv.sr, ""))
	var formato: String = formato_txt(str(sv.d["lk"]), tr)
	formato = formato.left(1).to_upper() + formato.substr(1)
	if fin.is_empty():
		VisteTorneo.titolo(col, "Nessuna fase finale")
		VisteTorneo.nota(col, "%s: la classifica finale è quella del girone." % nome)
		return col
	var F: Variant = sv.d["ln"].get("F")
	if not (F is Dictionary):
		if fin.any(func(sp: Dictionary) -> bool: return sp["m"] == "rr" or sp["m"] == "cross"):
			VisteTorneo.titolo(col, "Fase finale")
			VisteTorneo.nota(col, formato + ".")
		else:
			VisteTorneo.titolo(col, "Fasi finali")
			var m0: String = fin[0]["m"]
			VisteTorneo.nota(col, "%s. Il tabellone si forma alla fine %s." % [formato, "del girone: chi perde è eliminato" if m0 == "k4" else ("del girone: nessuno è eliminato, ogni turno decide un piazzamento" if m0 == "c8" else "del girone: c’è anche la finale per il 3° posto")])
		return col
	VisteTorneo.titolo(col, "Fasi finali · %s%s" % [nome, " · concluse" if Js.vero(F.get("done")) else ""])
	for lv in (F.get("pools", []) as Array) + (F["lv"] as Array):
		var base: int = int(lv["base"])
		VisteTorneo.titolo(col, str(lv["tag"]) if Js.vero(lv.get("tab")) and Js.vero(lv.get("tag")) else "Posti %d°-%d°" % [base, base + (lv["T"] as Array).size() - 1])
		if Js.vero(lv.get("tab")):
			col.add_child(VisteTorneo.tabella(sv, TabelleUsa.ranking(lv["tab"], lv["T"]), lv["tab"], []))
		if Js.vero(lv.get("carried")):
			VisteTorneo.nota(col, "Risultati riportati dal primo girone")
			for c in lv["carried"]:
				VisteTorneo.nota(col, "%s – %s    %d – %d" % [c[0], c[1], int(c[2]), int(c[3])])
		for rd in (lv["R"] as Array).size():
			for k in (lv["R"][rd] as Array).size():
				var m: Array = lv["R"][rd][k]
				if m[0] == null and m[1] == null:
					continue
				var etichetta: String = StagioneLega.lv_label(lv, rd, k) + ": "
				if m[0] == null or m[1] == null:
					VisteTorneo.nota(col, "%s%s – %s    passa il turno" % [etichetta, "—" if m[0] == null else m[0], "—" if m[1] == null else m[1]])
				else:
					VisteTorneo.partita(sv, col, m, etichetta)
		if Js.vero(lv.get("order")):
			var posti: Array = []
			for i in (lv["order"] as Array).size():
				posti.append("%s %s" % [Traduttore.posto(base + i), lv["order"][i]])
			VisteTorneo.nota(col, "Classifica: " + " · ".join(posti))
	return col


## PWA: lnTiersView(). Tutti i livelli con la forza dei club e l'albo d'oro.
static func livelli(sv: StatoCarriera) -> Control:
	var col: VBoxContainer = VisteTorneo.colonna()
	var L: Dictionary = sv.d["ln"]
	var D: Dictionary = FormatiLeghe.season_def(str(sv.d["lk"]), L["T"])
	var mv: Array = D.get("mv", [])
	var elenco: Array = D["tiers"]
	VisteTorneo.titolo(col, "%s · %s" % [D.get("cc", ""), "tutti i livelli" if not mv.is_empty() else "club"])
	var scambi: Array = []
	for i in mv.size():
		scambi.append("%s-%s: %d" % [elenco[i]["name"], elenco[i + 1]["name"], int(mv[i])])
	VisteTorneo.info(col, (("Tra i livelli salgono e scendono squadre ogni stagione (%s). " % ", ".join(scambi)) if not mv.is_empty() else "") + "La cifra accanto al nome è la forza della rosa.")
	for tr in elenco:
		VisteTorneo.titolo(col, "%s%s" % [tr["name"], " · il tuo livello" if tr["id"] == L["tier"] else ""])
		for c in L["T"][tr["id"]]:
			if int(tr.get("comps", 1)) > 1:
				VisteTorneo.nota(col, "Gruppo %s" % c.get("id", ""))
			var club: Array = Js.ordina_stabile((c["clubs"] as Array).duplicate(), func(a: String, b: String) -> float: return StagioneLega.lp(sv, b) - StagioneLega.lp(sv, a))
			for n in club:
				VisteTorneo.nota(col, "%s%s  %d" % ["▶ " if n == sv.team else "", n, int(Js.arrotonda(StagioneLega.lp(sv, n)))], TemaPixel.ACCENT if n == sv.team else TemaPixel.INK)
	if not (BachecaCarriera.albo_lega(sv)["entries"] as Array).is_empty():
		col.add_child(BachecaCarriera.albo(sv))
	return col
