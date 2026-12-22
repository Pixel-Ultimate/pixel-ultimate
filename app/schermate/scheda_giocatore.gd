class_name SchedaGiocatore
extends RefCounted
## I pezzi della rosa a carte: la carta di un giocatore della carriera e il contenuto della sua scheda. PWA: cardHTML, cardPanel, detailHTML (50-schermate/01-cruscotto-rosa.js).
## La scheda ha tre parti come nella PWA: Attributi (che cosa sa fare, con il confronto), Prestazioni (che cosa ha fatto) e Sviluppo (dove puo' arrivare). Le azioni sono della schermata.

const LINGUETTE: Array = [["att", "Attributi"], ["pre", "Prestazioni"], ["svi", "Sviluppo"]]

## La parte aperta e il compagno scelto per il confronto, giocatore per giocatore (PWA: detTab, cmpWith).
static var linguetta: Dictionary = {}
static var confronta_con: Dictionary = {}


static func carta(sv: StatoCarriera, p: Dictionary) -> CartaGiocatore:
	var avviso: String = ""
	var grave: bool = true
	var inj: int = int(p.get("inj", 0))
	if inj > 0:
		avviso = "%s %d" % ["IND" if Js.vero(p.get("abs")) else "INF", inj]
	elif Js.vero(p.get("hang")):
		avviso = "−%d%%" % int(Js.arrotonda(float(p["hang"]) * 100.0))
	elif Contratti.ultima_stagione(p):
		avviso = "ULT"
		grave = false
	var overall: int = Overall.ovr(p)
	return CartaGiocatore.new({"eta": int(p.get("age", 0)), "ruolo": Overall.pos_of(p), "ovr": overall, "nome": str(p.get("nick")) if Js.vero(p.get("nick")) else str(p["name"]), "scadenza": Contratti.in_scadenza(p),
		"cond": float(p.get("cond", 100)), "umore": Tifosi.mood_key(sv, p), "attacco": (sv.d["lineO"] as Array).has(p["full"]), "difesa": (sv.d["lineD"] as Array).has(p["full"]), "avviso": avviso, "grave": grave},
		Ritratti.controllo(p, 55, sv.team))


## PWA: .pcph: volto, nome col tratto, «ruolo · eta' · umore», stelle, Overall e potenziale (la testata e' nel colore del ruolo).
static func testata(sv: StatoCarriera, p: Dictionary, provenienza: String = "") -> Array:
	var cornice: PanelContainer = PanelContainer.new()
	cornice.add_theme_stylebox_override("panel", _riquadro(Color(0, 0, 0, 0.25), 3, Vector2(0, 0)))
	cornice.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cornice.add_child(Ritratti.controllo(p, 54, sv.team))
	var dati: VBoxContainer = VBoxContainer.new()
	dati.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dati.add_theme_constant_override("separation", 1)
	var nome: HFlowContainer = HFlowContainer.new()
	nome.add_theme_constant_override("h_separation", 8)
	var n: Label = TemaPixel.etichetta(str(p.get("label", p["name"])), 24, Color.WHITE)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.add_child(n)
	if Js.vero(p.get("nick")):
		var soprannome: Label = TemaPixel.etichetta("«%s»" % str(p["nick"]), 18, Color("#ffe9a8"))
		soprannome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nome.add_child(soprannome)
	var tratto: String = str(p.get("trait", "")) if Js.vero(p.get("trait")) else ""
	if Tratti.TRAITS.has(tratto):
		var targa: PanelContainer = PanelContainer.new()
		targa.add_theme_stylebox_override("panel", _riquadro(Color("#5b2a86"), 2, Vector2(5, 1)))
		targa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		targa.add_child(TemaPixel.etichetta(str(Tratti.TRAITS[tratto][0]), 15, Color.WHITE))
		nome.add_child(targa)
	dati.add_child(nome)
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	var eta: String = Traduttore.tr_testo("%d anni" % int(p["age"]))
	var ruolo: String = Traduttore.tr_testo(Overall.POS_NAME[Overall.pos_of(p)])
	var descrizione: Label = TemaPixel.etichetta(("%s · %s ·" % [ruolo, eta]) if provenienza == "" else "%s · %s · %s" % [ruolo, eta, provenienza], 18, Color.WHITE)
	descrizione.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	riga.add_child(descrizione)
	if provenienza == "":
		var umore: String = Tifosi.mood_key(sv, p)
		riga.add_child(SegniGiocatore.umore(umore))
		riga.add_child(TemaPixel.etichetta(SegniGiocatore.TESTO_UMORE[umore], 18, Color.WHITE))
	else:
		descrizione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		descrizione.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dati.add_child(riga)
	var voto: HBoxContainer = HBoxContainer.new()
	voto.add_theme_constant_override("separation", 8)
	voto.add_child(CartaGiocatore.bollo_ovr(Overall.ovr(p), 14))
	if provenienza == "" and not RegolePwa.solo_pwa:
		var freccia: SegniGiocatore = SegniGiocatore.tendenza(Tendenza.verso(p), Tendenza.nome(p))
		freccia.name = "tendenza"
		voto.add_child(freccia)
	var pot: Array = Progressione.pot_range(p)
	voto.add_child(TemaPixel.etichetta("pot. %s" % (str(int(pot[0])) if pot[0] == pot[1] else "%d–%d" % [int(pot[0]), int(pot[1])]), 18, Color("#ffe9a8")))
	dati.add_child(voto)
	return [cornice, dati]


static func _riquadro(fondo: Color, spessore: int, margine: Vector2) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = fondo
	st.border_color = Color.BLACK
	st.set_border_width_all(spessore)
	st.content_margin_left = margine.x + spessore
	st.content_margin_right = margine.x + spessore
	st.content_margin_top = margine.y + spessore
	st.content_margin_bottom = margine.y + spessore
	return st


static func scelta(p: Dictionary) -> String:
	return str(linguetta.get(p["full"], "att"))


## PWA: l'attributi di detailHTML: quanto rende nei tre ruoli, il tratto, le categorie con le barre (il segno bianco e' il limite) e il confronto.
## `cambiato` si chiama quando si sceglie un altro compagno.
static func attributi(sv: StatoCarriera, p: Dictionary, cambiato: Callable) -> Array:
	var out: Array = gruppi_attributi(p, int(p.get("sk", 0)) >= 3, true)
	out.append_array(_confronto(sv, p, cambiato))
	return out


## Le valutazioni e le barre della scheda, usate anche in Ultimate Team.
static func gruppi_attributi(p: Dictionary, sicuro: bool = false, compatto: bool = false) -> Array:
	var out: Array = []
	var ruoli: HFlowContainer = HFlowContainer.new()
	ruoli.add_theme_constant_override("h_separation", 6)
	for r in ["H", "C", "D"]:
		var casella: PanelContainer = PanelContainer.new()
		casella.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#263953"), Color("#405775"), 1, Vector2(8, 3)))
		var stima: Label = TemaPixel.etichetta("%s %d" % [Overall.POS_NAME[r], int(Js.arrotonda(Overall.rate(p["s"], r)))], 17, TemaPixel.INK)
		stima.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stima.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		casella.add_child(stima)
		ruoli.add_child(casella)
	out.append(ruoli)
	var tr: String = RapportoGiocatore._tratto(p)
	if tr != "":
		out.append(RapportoGiocatore.riga(tr, Color("#e0b3ff")))
	var colonne: GridContainer = GridContainer.new()
	colonne.columns = 2
	colonne.add_theme_constant_override("h_separation", 10 if compatto else 18)
	colonne.add_theme_constant_override("v_separation", 6)
	if compatto:
		colonne.resized.connect(func() -> void: colonne.columns = 4 if colonne.size.x >= 665 else 2)
	for c in Allenamenti.CATS:
		var v: VBoxContainer = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		var titolo: HBoxContainer = HBoxContainer.new()
		titolo.add_theme_constant_override("separation", 8)
		titolo.add_child(TemaPixel.etichetta(c["name"], 18, TemaPixel.ACCENT))
		titolo.add_child(TemaPixel.etichetta(str(int(Js.arrotonda(Allenamenti.cat_level(p, c)))), 18, Color.WHITE))
		v.add_child(titolo)
		for k in c["keys"]:
			v.add_child(_attributo(p, k, Progressione.cap_x(p, k) if sicuro else 0.0))
		colonne.add_child(v)
	out.append(colonne)
	return out


static func _attributo(p: Dictionary, k: String, limite: float) -> Control:
	var a: HBoxContainer = HBoxContainer.new()
	var n: Label = TemaPixel.etichetta(Overall.LBL[k], 18, Color.WHITE)
	n.custom_minimum_size = Vector2(80, 0)
	a.add_child(n)
	var b: SegniGiocatore = SegniGiocatore.barra(float(p["s"][k]))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.limite = limite
	a.add_child(b)
	var v: Label = TemaPixel.etichetta(str(int(p["s"][k])), 18, TemaPixel.MUTE)
	v.custom_minimum_size = Vector2(26, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	a.add_child(v)
	return a


## PWA: rosterCmp(p). Il confronto con un compagno: di base quello dello stesso ruolo con l'Overall piu' vicino.
static func _confronto(sv: StatoCarriera, p: Dictionary, cambiato: Callable) -> Array:
	var pos: String = Overall.pos_of(p)
	var altri: Array = Js.ordina_stabile(sv.squad.filter(func(q: Dictionary) -> bool: return not is_same(q, p)), func(a: Dictionary, b: Dictionary) -> float:
		var d: float = (1.0 if Overall.pos_of(b) == pos else 0.0) - (1.0 if Overall.pos_of(a) == pos else 0.0)
		return d if d != 0.0 else absf(Overall.ovr_x(a) - Overall.ovr_x(p)) - absf(Overall.ovr_x(b) - Overall.ovr_x(p)))
	if altri.is_empty():
		return []
	# solo app: il confronto parte vuoto («Nessuno») e si riempie quando si sceglie un compagno: la scheda non si apre gia' piena di numeri.
	# Nella PWA (e nei test di parita') parte dal compagno piu' vicino
	var vuoto: bool = not RegolePwa.solo_pwa
	var scelto: int = -1 if vuoto else 0
	for i in altri.size():
		if altri[i]["full"] == confronta_con.get(p["full"], ""):
			scelto = i
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	r.add_child(TemaPixel.intestazione("Confronta con", 16))
	var menu: OptionButton = OptionButton.new()
	menu.name = "confronta"
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.fit_to_longest_item = false
	menu.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	TemaPixel.stile_pulsante(menu, "sec")
	var primo: int = 1 if vuoto else 0   # con la voce «Nessuno» in cima i compagni partono dalla seconda
	if vuoto:
		menu.add_item(Traduttore.tr_testo("Nessuno"))
	for q in altri:
		menu.add_item("%s · %s %d" % [Notizie.pname(q), Overall.POS_NAME[Overall.pos_of(q)], Overall.ovr(q)])
	menu.select(scelto + primo)
	menu.item_selected.connect(func(i: int) -> void:
		if i < primo:
			confronta_con.erase(p["full"])
		else:
			confronta_con[p["full"]] = altri[i - primo]["full"]
		cambiato.call())
	r.add_child(menu)
	if scelto < 0:
		return [r]
	return [r, RapportoGiocatore.confronto(p, altri[scelto], Notizie.pname(p), Notizie.pname(altri[scelto]))]


## PWA: le prestazioni di detailHTML. I tre periodi affiancati usano le stesse righe per confrontare i valori.
static func prestazioni(sv: StatoCarriera, p: Dictionary) -> Array:
	var car: Variant = p.get("car")
	var ultima: Variant = p.get("lm")
	if ultima is Dictionary:
		ultima = {"mp": 1, "g": ultima.get("g", 0), "a": ultima.get("a", 0), "b": ultima.get("b", 0)}
	var periodi: HBoxContainer = HBoxContainer.new()
	periodi.add_theme_constant_override("separation", 8)
	for voce in [["Ultima partita", ultima], ["Stagione", car.get("ss") if car is Dictionary else null], ["Carriera", car]]:
		var v: VBoxContainer = _pannello(periodi, voce[0])
		v.add_theme_constant_override("separation", 2)
		var dati: Variant = voce[1]
		if dati is Dictionary and int(dati.get("mp", 0)) > 0:
			for campo in [["Partite", "mp"], ["Mete", "g"], ["Assist", "a"], ["Difese", "b"]]:
				v.add_child(_dato(campo[0], str(int(dati.get(campo[1], 0)))))
			var punti: float = float(dati.get("g", 0)) * 2.0 + float(dati.get("a", 0)) * 2.0 + float(dati.get("b", 0)) * 3.0
			v.add_child(_dato("Voto", "%.1f" % (punti / int(dati["mp"]))))
		else:
			v.add_child(RapportoGiocatore.riga("nessuna partita", TemaPixel.MUTE))
	var sotto: HBoxContainer = HBoxContainer.new()
	sotto.add_theme_constant_override("separation", 8)
	var stato: VBoxContainer = _pannello(sotto, "Condizione e contratto")
	_aggiungi(stato, _stato(sv, p))
	var traguardi: Array = _obiettivi_e_intesa(sv, p)
	if not traguardi.is_empty():
		_aggiungi(_pannello(sotto, "Obiettivi e intesa"), traguardi)
	var premi: VBoxContainer = _pannello(sotto, "Premi")
	_aggiungi(premi, _premi(p))
	return [periodi, sotto]


static func _pannello(genitore: Container, titolo: String) -> VBoxContainer:
	var corpo: VBoxContainer = PezziClub.scheda(titolo)
	genitore.add_child(corpo.get_parent())
	return corpo


static func _aggiungi(genitore: Container, elementi: Array) -> void:
	for nodo in elementi:
		genitore.add_child(nodo)


static func _dato(titolo: String, valore: String) -> HBoxContainer:
	var riga: HBoxContainer = HBoxContainer.new()
	var nome: Label = RapportoGiocatore.riga(titolo, TemaPixel.MUTE)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(nome)
	var cifra: Label = TemaPixel.etichetta(valore, 17, TemaPixel.INK)
	cifra.custom_minimum_size.x = 34
	cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cifra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	riga.add_child(cifra)
	return riga


static func _t(s: String) -> String:
	return Traduttore.tr_testo(s)


## La riga dell'umore, della condizione e dello stipendio, poi gli avvisi in rosso.
static func _stato(sv: StatoCarriera, p: Dictionary) -> Array:
	var umore: String = "sereno"
	if int(p.get("mood", 0)) == 2:
		umore = "chiede la cessione"
	elif int(p.get("mood", 0)) == 1:
		umore = "scontent" + Notizie.oa(p)
	elif int(p.get("idle", 0)) >= 4:
		umore = "gioca poco (%d partite fuori)" % int(p["idle"])
	var cond: float = float(p.get("cond", 100))
	var idx: int = sv.squad.find(p)
	var stipendio: String = "%s %d %s" % [_t("stipendio"), int(Js.arrotonda(Economia.wage_of(p))), _t("a stagione")]
	if Economia.wage_res(sv, idx):
		stipendio += " " + _t("(riserva: ne paghi un quarto)" if Economia.wage_part(sv, idx) < 0.5 else "(riserva: ne paghi metà)")
	var out: Array = [_dato("Condizione", "%d / 100" % int(Js.arrotonda(cond))), _dato("Umore", _t(umore)), RapportoGiocatore.riga(stipendio)]
	if not RegolePwa.solo_pwa:
		var anni: int = Contratti.anni(p)
		out.append(RapportoGiocatore.riga(_t("contratto in scadenza a fine stagione: rinnova o se ne andrà a parametro zero") if anni <= 1
			else _t("contratto: ancora %d stagioni" % anni), TemaPixel.BAD_TESTO if anni <= 1 else TemaPixel.INK))
	if int(p.get("injC", 0)) > 0:
		out.append(_dato("Infortuni seri", str(int(p["injC"]))))
	if cond < 45.0:
		out.append(RapportoGiocatore.riga(_t("Condizione bassa: rende meno, più prese mancate e rischio di infortunio."), TemaPixel.BAD_TESTO))
	if Js.vero(p.get("hang")):
		out.append(RapportoGiocatore.riga(_t("serata storta: −%d%% nella prossima partita" % int(Js.arrotonda(float(p["hang"]) * 100.0))), TemaPixel.BAD_TESTO))
	if (sv.d["lineO"] as Array).has(p["full"]) and (sv.d["lineD"] as Array).has(p["full"]):
		out.append(RapportoGiocatore.riga(_t("in entrambe le linee: rende %d in meno e si stanca il doppio" % int(RoseSim.DBL_PEN)), TemaPixel.BAD_TESTO))
	var inj: int = int(p.get("inj", 0))
	if inj > 0:
		out.append(RapportoGiocatore.riga("%s, %d %s" % [_t("indisponibile" if Js.vero(p.get("abs")) else "infortunat" + Notizie.oa(p)), inj, _t("partite" if inj > 1 else "partita")], TemaPixel.BAD_TESTO))
	return out


static func _obiettivi_e_intesa(sv: StatoCarriera, p: Dictionary) -> Array:
	var out: Array = []
	var goal: Variant = p.get("goal")
	if goal is Dictionary and int(goal.get("s", -1)) == sv.season:
		var testo: String = "%s: %s (%d/%d)" % [_t("Obiettivo"), _t(ProgressioneClub.goal_txt(goal)), int(Js.arrotonda(ProgressioneClub.goal_cur(p, goal["id"]))), int(goal["tgt"])]
		if int(p.get("sad", 0)) > 0:
			testo += " · " + _t("deluso %d volte" % int(p["sad"]))
		out.append(RapportoGiocatore.riga(testo, RapportoGiocatore.OSSERVA_AZZURRO))
	var intesa: Array = ProgressioneClub.duo_list(sv, p)
	if not intesa.is_empty():
		var nomi: Array = intesa.map(func(x: Dictionary) -> String: return "%s (%d/%d %s)" % [Notizie.pname(sv.squad[x["q"]]), mini(int(Intesa.DUO_FULL), int(x["n"])), int(Intesa.DUO_FULL), _t("partite")])
		out.append(RapportoGiocatore.riga("%s: %s" % [_t("Intesa"), ", ".join(nomi)], RapportoGiocatore.OSSERVA_AZZURRO))

	return out


## PWA: lo sviluppo di detailHTML: potenziale, crescita, ritiro, storico, limiti, indirizzo, rapporto dell'osservatore e ultime notizie.
## `indirizzo` si chiama con l'indirizzo di sviluppo scelto.
static func sviluppo(sv: StatoCarriera, p: Dictionary, indirizzo: Callable) -> Array:
	var sk: int = int(p.get("sk", 0))
	var sicuro: bool = sk >= 3
	var pagina: VBoxContainer = VBoxContainer.new()
	pagina.add_theme_constant_override("separation", 8)
	var alto: HBoxContainer = HBoxContainer.new()
	alto.add_theme_constant_override("separation", 8)
	pagina.add_child(alto)
	var profilo: VBoxContainer = _pannello(alto, "Crescita e potenziale")
	profilo.add_child(_dato("Potenziale", RapportoGiocatore.pot_txt(p) + (" (%s)" % _t("certo") if sicuro else "")))
	profilo.add_child(_dato("Crescita", _t(Progressione.dev_label(float(p.get("dev", 1.0))) if sk >= 2 else "da osservare")))
	var ritiro: String = ""
	if int(p.get("ret", 0)) == 1:
		ritiro = "si ritira a fine stagione"
	elif VitaGiocatori.ret_score(sv, p) > -1.5:
		ritiro = "pensa al ritiro"
	elif int(p["age"]) >= 30:
		ritiro = "ritiro lontano"
	if ritiro != "":
		profilo.add_child(RapportoGiocatore.riga(ritiro, TemaPixel.MUTE))
	if int(p.get("ext", 0)) > 0:
		profilo.add_child(RapportoGiocatore.riga(_t("ha superato il proprio limite (%d su %d)" % [int(p["ext"]), Maturita.EXT_MAX])))
	profilo.add_child(RapportoGiocatore.riga(RapportoGiocatore.limiti(p, sicuro)))
	_aggiungi(_pannello(alto, "Indirizzo di sviluppo"), _indirizzo(sv, p, indirizzo))
	var storico: VBoxContainer = _pannello(pagina, "Storico")
	_aggiungi(storico, _storico(p))
	var rapporto: VBoxContainer = _pannello(pagina, "Rapporto dell’osservatore")
	for r in RapportoGiocatore.righe_osservatore(sv, p):
		rapporto.add_child(RapportoGiocatore.riga(r))
	var notizie: Array = (sv.d.get("alerts", []) as Array).filter(func(a: Dictionary) -> bool: return Js.vero(a.get("full")) and a["full"] == p["full"]).slice(0, 4)
	if not notizie.is_empty():
		var avvisi: VBoxContainer = _pannello(pagina, "Ultime notizie")
		for a in notizie:
			avvisi.add_child(RapportoGiocatore.riga("%s %s" % [Traduttore.stagione_e_giornata(int(a.get("s", 0)), int(a.get("r", 0))), _t(Posta.al_short(a))], TemaPixel.MUTE))
	return [pagina]


## PWA: specHTML(p).
static func _indirizzo(sv: StatoCarriera, p: Dictionary, scegli: Callable) -> Array:
	var attuale: String = str(p.get("spec", "")) if Js.vero(p.get("spec")) else ""
	var costo: int = Staff.spec_cost(p)
	var ora: String = _t("nessuno")
	if Progressione.SPECS.has(attuale):
		ora = "%s (%s) · %s %d%%" % [_t(Progressione.SPECS[attuale]["n"]), _t(str(Progressione.SPECS[attuale]["d"]).split(":")[0]), _t("margine"), int(Js.arrotonda(Progressione.spec_room(p) * 100.0))]
	var out: Array = [RapportoGiocatore.riga(ora),
		RapportoGiocatore.riga("Gli attributi scelti crescono più in fretta. Le sedute mirate consumano più condizione.", TemaPixel.MUTE)]
	var scelte: HFlowContainer = HFlowContainer.new()
	scelte.add_theme_constant_override("h_separation", 6)
	scelte.add_theme_constant_override("v_separation", 6)
	for id in Progressione.SPECS:
		var b: Button = TemaPixel.pulsante(Progressione.SPECS[id]["n"], "acceso" if attuale == id else "sec")
		b.name = "spec_%s" % id
		b.tooltip_text = _t(Progressione.SPECS[id]["d"])
		b.add_theme_font_size_override("font_size", 16)
		b.disabled = attuale == id or sv.cash < costo
		b.pressed.connect(func() -> void: scegli.call(id))
		scelte.add_child(b)
	out.append(scelte)
	out.append(RapportoGiocatore.riga((_t("Cambiarlo costa di più.") + " " if attuale != "" else "") + _t("Costo: %d crediti." % costo), TemaPixel.MUTE))
	return out


## PWA: .medals e la riga «Premi» di detailHTML.
static func _premi(p: Dictionary) -> Array:
	var out: Array = []
	var medaglie: Array = AzioniGiocatore.medals_of(p)
	if not medaglie.is_empty():
		var r: HFlowContainer = HFlowContainer.new()
		r.add_theme_constant_override("h_separation", 12)
		for m in medaglie:
			r.add_child(TemaPixel.etichetta("%s ×%d" % [_t(m["lab"]), int(m["n"])], 16, Color(str(m["c"]))))
		out.append(r)
	var premi: Array = p.get("aw", []) if p.get("aw") is Array else []
	if not premi.is_empty():
		out.append(RapportoGiocatore.riga("%s: %s" % [_t("Premi"), ", ".join(premi.map(func(a: Dictionary) -> String: return "%s (%s%d)" % [_t(str(a.get("k", ""))), Traduttore.sigla_stagione(), int(a.get("s", 0))]))], TemaPixel.ACCENT))
	if out.is_empty():
		out.append(TemaPixel.etichetta("Ancora nessun premio o titolo.", 16, TemaPixel.MUTE))
	return out


## PWA: histHTML(p): l'Overall a fine di ogni stagione passata con te, e quello di adesso.
static func _storico(p: Dictionary) -> Array:
	var ora: int = Overall.ovr(p)
	var h: Array = p.get("hist", []) if p.get("hist") is Array else []
	var out: Array = []
	if h.is_empty():
		out.append(TemaPixel.etichetta("prima stagione con te (Overall %d)." % ora, 16, TemaPixel.MUTE))
		return out
	var r: HFlowContainer = HFlowContainer.new()
	r.add_theme_constant_override("h_separation", 12)
	var prima: int = int(h[0][1])
	var massimo: int = ora
	for x in h:
		var v: int = int(x[1])
		r.add_child(TemaPixel.etichetta("%s%d %d" % [Traduttore.sigla_stagione(), int(x[0]), v], 16, TemaPixel.GOOD if v > prima else (TemaPixel.BAD_TESTO if v < prima else TemaPixel.INK)))
		massimo = maxi(massimo, v)
		prima = v
	r.add_child(TemaPixel.etichetta("ora %d" % ora, 16, TemaPixel.GOOD if ora > prima else (TemaPixel.BAD_TESTO if ora < prima else TemaPixel.ACCENT)))
	if massimo > ora:
		r.add_child(TemaPixel.etichetta("massimo toccato %d" % massimo, 16, TemaPixel.MUTE))
	out.append(r)
	return out
