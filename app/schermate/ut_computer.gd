class_name SchermataUtComputer
extends GuscioSchermata
## Ultimate Team contro il computer (PWA: schermata «ut», renderUT): la rosa e la forza, gli obiettivi, i sei turni del torneo, «Gioca» e «Simula», la squadra, l'equipaggiamento, il Negozio e la difficolta'.
## Un pacchetto in attesa si apre subito (come nella PWA, dove non c'e' il pulsante «Apri»). Pulita come un menu di gioco: in alto forza, gettoni, gemme e la difficolta',
## i sei turni, «Gioca» in grande e quattro tasti (squadra, equipaggiamento, Negozio, obiettivi). Obiettivi e difficolta' si aprono in una finestra.


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	if not (UtApp.ut["packs"] as Array).is_empty():
		UtPacchetto.indietro = "res://app/schermate/ut_computer.tscn"
		Navigazione.apri.call_deferred("res://app/schermate/ut_pacchetto.tscn")
		return
	costruisci("Ultimate Team", "res://app/schermate/ut_modalita.tscn")
	_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	var ha: bool = not (ut["col"] as Array).is_empty()
	var scorri: ScrollContainer = ScrollContainer.new()   # sugli schermi bassi
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	scorri.add_child(col)
	col.add_child(_striscia(ut, ha))
	_turni(col, ut)
	_menu_ut(col, ut, ha)
	var msg: String = str(ut["res"]) if str(ut["res"]) != "" else ("Schiera 7 titolari per giocare il turno." if (ut["st"] == "play" and ha and (ut["sel"] as Array).size() != 7) else "")
	if msg != "":
		var m: Label = TemaPixel.etichetta(msg, 17, TemaPixel.ACCENT)
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(m)


## In alto: forza, gettoni e gemme in targhette e, a destra, la difficolta' (un tasto del suo colore che apre la scelta).
func _striscia(ut: Dictionary, ha: bool) -> Control:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.name = "striscia"
	riga.add_theme_constant_override("separation", 6)
	if ha:
		for v in [["Forza", str(UltimateTeam.power(ut)), TemaPixel.ACCENT], ["Gettoni", str(int(ut["coins"])), TemaPixel.ACCENT], ["Gemme", "◆ %d" % int(ut["eq"]["gemme"]), Color("#7fd8ff")]]:
			var p: PanelContainer = PanelContainer.new()
			p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.BORDO, TemaPixel.BORDO, 0, Vector2(10, 4)))
			var h: HBoxContainer = HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			p.add_child(h)
			var t: Label = TemaPixel.etichetta(v[0], 15, TemaPixel.MUTE)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			h.add_child(t)
			h.add_child(TemaPixel.etichetta(v[1], 16, v[2], true))
			riga.add_child(p)
	else:
		var stato: Label = TemaPixel.etichetta("Apri il tuo primo pacchetto per iniziare.", 17, TemaPixel.INK)
		stato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		riga.add_child(stato)
	var d: int = clampi(int(ut["d"]), 0, 3)
	var colore: Color = SceltaATasti.COLORI_DIFFICOLTA[d]
	var b: Button = TemaPixel.pulsante("%s ›" % UltimateTeam.UT_DIFF[d]["name"], "sec")
	b.name = "difficolta"
	b.add_theme_font_size_override("font_size", 16)
	var m: Vector2 = Vector2(10, 2)
	b.add_theme_stylebox_override("normal", TemaPixel.blocco(colore, TemaPixel.BORDO, m, 3, 0.0, 0.3))
	b.add_theme_stylebox_override("hover", TemaPixel.blocco(colore.lightened(0.08), TemaPixel.BORDO, m, 3, 0.0, 0.3))
	b.add_theme_stylebox_override("pressed", TemaPixel.blocco(colore.darkened(0.12), TemaPixel.BORDO, m, 1, 0.0, 0.0, 0.0, 2))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, TemaPixel.ACCENT_INK)
	b.pressed.connect(_apri_difficolta)
	riga.add_child(b)
	return riga


## PWA: #uMenu: «Gioca» e «Simula» (a torneo finito «Nuovo torneo») in grande, poi squadra, equipaggiamento, Negozio e obiettivi.
func _menu_ut(dove: VBoxContainer, ut: Dictionary, ha: bool) -> void:
	var gioca_ok: bool = ut["st"] == "play" and ha and (ut["sel"] as Array).size() == 7
	if ut["st"] == "play" and ha:
		var r: int = mini(int(ut["round"]), 5)
		var o: Variant = ut["opp"][r] if r < (ut["opp"] as Array).size() else null
		var contro: String = "" if o == null else (("Contro %s · forza %d (tu %d)" % [o["name"], int(o["power"]), UltimateTeam.power(ut)]) if (ut["sel"] as Array).size() == 7 else "Scegli 7 titolari nella tua squadra")
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		dove.add_child(riga)
		var g: SchedaScelta = RiquadriCasa.tasto("gioca", "disco", "Gioca: %s" % UltimateTeam.UT_ROUNDS[r], contro, true, false, 72.0)
		g.disabled = not gioca_ok
		g.size_flags_stretch_ratio = 1.8
		g.pressed.connect(_gioca)
		riga.add_child(g)
		var s: SchedaScelta = RiquadriCasa.tasto("simula", "avanti", "Simula", "partita", false, false, 72.0)
		s.disabled = not gioca_ok
		s.pressed.connect(func() -> void:
			if r >= 4:
				conferma("Simulare la partita?", "Se perdi, il torneo finisce qui.", "Simula", true, _simula)
			else:
				_simula())
		riga.add_child(s)
	if ut["st"] != "play":
		var nuovo: SchedaScelta = RiquadriCasa.tasto("nuovo_torneo", "coppa", "Nuovo torneo", "Tieni i tuoi giocatori e apri un nuovo pacchetto", true, false, 72.0)
		nuovo.pressed.connect(func() -> void:
			UltimateTeam.nuovo_torneo(ut)
			salva_e_continua(UtApp.salva, _mostra))
		dove.add_child(nuovo)
	if ha:
		var accessori: int = (ut["eq"]["on"] as Dictionary).size()
		var tasti: HBoxContainer = HBoxContainer.new()
		tasti.add_theme_constant_override("separation", 8)
		dove.add_child(tasti)
		var da_riscuotere: int = UltimateTeam.UT_OBJ.filter(func(o: Dictionary) -> bool: return not ut["claimed"].get(o["id"]) and UltimateTeam.obj_ok(ut, o["id"])).size()
		for v in [["squadra", "roster", "La tua squadra", "%d giocatori" % (ut["col"] as Array).size(), "res://app/schermate/ut_squadra.tscn"],
				["equipaggiamento", "maglia", "Equipaggiamento", ("%d/6 accessori" % accessori) if accessori > 0 else "Accessori e divisa", "res://app/schermate/ut_equipaggiamento.tscn"],
				["negozio", "market", "Negozio", "Pacchetti e skin", "res://app/schermate/ut_negozio.tscn"],
				["obiettivi", "coppa", "Obiettivi", ("%d da riscuotere" % da_riscuotere) if da_riscuotere > 0 else "Premi in gettoni", ""]]:
			var b: SchedaScelta = RiquadriCasa.tasto(v[0], v[1], v[2], v[3], v[0] == "obiettivi" and da_riscuotere > 0, true, 64.0)
			var scena: String = v[4]
			if scena == "":
				b.pressed.connect(_apri_obiettivi)
			else:
				b.pressed.connect(func() -> void: Navigazione.apri(scena))
			tasti.add_child(b)


func _gioca() -> void:
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		PartitaApp.ut_attivo = true
		PartitaApp.veloce = {}
		PartitaApp.allenamento_cfg = {}
		PartitaApp.torneo_attivo = false
		PartitaApp.carriera_attiva = false
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1)


## La difficolta' in una finestra: quattro tasti a colori e la spiegazione; si salva al tocco, la pagina si aggiorna alla chiusura.
func _apri_difficolta() -> void:
	var ut: Dictionary = UtApp.ut
	var col: VBoxContainer = finestra("Difficoltà", "", 560.0)
	var voci: Array = []
	for i in UltimateTeam.UT_DIFF.size():
		voci.append([i, str(UltimateTeam.UT_DIFF[i]["name"]), "", SceltaATasti.COLORI_DIFFICOLTA[i]])
	var s: SceltaATasti = SceltaATasti.new("difficolta", "", voci, int(ut["d"]))
	col.add_child(s)
	var nd: Label = TemaPixel.etichetta("", 16, TemaPixel.MUTE)
	nd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nd)
	var spiega: Callable = func(d: int) -> void:
		var piu: int = int(Punto.DIFF_PLUS[clampi(d, 0, 3)])
		nd.text = "%s Le avversarie hanno la forza del turno%s" % [UltimateTeam.UT_DIFF[d]["txt"], (", con +%d a tutte le statistiche." % piu) if piu != 0 else "."]
	spiega.call(int(ut["d"]))
	s.scelta.connect(func(v: Variant) -> void:
		ut["d"] = int(v)
		if UtApp.salva() == OK:
			spiega.call(int(v))
		else:
			errore_archivio(salva_e_continua.bind(UtApp.salva, _mostra)))
	col.add_child(_chiudi_e_aggiorna())


func _chiudi_e_aggiorna() -> Button:
	var b: Button = TemaPixel.pulsante("Chiudi", "go")
	b.name = "chiudi"
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	return b


## Gli obiettivi in una finestra: uno per riquadro, con la barra di avanzamento, il premio e «Riscuoti».
func _apri_obiettivi() -> void:
	var col: VBoxContainer = finestra("Obiettivi", "", 600.0)
	_obiettivi(col, UtApp.ut)
	col.add_child(_chiudi_e_aggiorna())


## I tre obiettivi da riscuotere (PWA: #uObj, .chal), nella finestra: ognuno in un riquadro con titolo, barra di avanzamento, premio e il tasto «Riscuoti» a destra.
func _obiettivi(dove: VBoxContainer, ut: Dictionary) -> void:
	var n: int = 0
	for o in UltimateTeam.UT_OBJ:
		if ut["claimed"].get(o["id"]):
			continue
		n += 1
		if n > 3:
			break
		var ok: bool = UltimateTeam.obj_ok(ut, o["id"])
		var p: PanelContainer = PanelContainer.new()
		p.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.PANEL, TemaPixel.GOOD if ok else TemaPixel.LINE, 2, Vector2(8, 4)))
		dove.add_child(p)
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		p.add_child(riga)
		var testi: VBoxContainer = VBoxContainer.new()
		testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testi.add_theme_constant_override("separation", 2)
		riga.add_child(testi)
		var t: Label = TemaPixel.etichetta(str(o["txt"]), 17, TemaPixel.INK)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		testi.add_child(t)
		testi.add_child(_barra(UltimateTeam.obj_pr(ut, o["id"]), ok))
		var pr: Label = TemaPixel.etichetta("%s · premio %d gettoni" % [UltimateTeam.obj_pr(ut, o["id"]), int(o["rw"])], 14, TemaPixel.MUTE)
		pr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		testi.add_child(pr)
		var b: Button = TemaPixel.pulsante("Riscuoti" if ok else "In corso", "go" if ok else "sec")
		b.add_theme_font_size_override("font_size", 15)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not ok
		b.pressed.connect(func() -> void:
			UltimateTeam.riscuoti(ut, o["id"])
			salva_e_continua(UtApp.salva, func() -> void:
				_mostra()
				_apri_obiettivi()))
		riga.add_child(b)
	if n == 0:
		dove.add_child(TemaPixel.etichetta("Hai riscosso tutti gli obiettivi.", 17, TemaPixel.GOOD))


## La barra di un obiettivo, dall'avanzamento «2/3» (verde quando e' fatto).
func _barra(avanzamento: String, fatto: bool) -> Control:
	var parti: PackedStringArray = avanzamento.split("/")
	var quota: float = 1.0 if fatto else 0.0
	if parti.size() == 2 and parti[1].to_float() > 0.0:
		quota = clampf(parti[0].to_float() / parti[1].to_float(), 0.0, 1.0)
	var barra: ProgressBar = ProgressBar.new()
	barra.show_percentage = false
	barra.max_value = 1.0
	barra.step = 0.0
	barra.value = quota
	barra.custom_minimum_size = Vector2(0, 10)
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_theme_stylebox_override("background", TemaPixel.riquadro(TemaPixel.BORDO, TemaPixel.BORDO, 0, Vector2.ZERO))
	barra.add_theme_stylebox_override("fill", TemaPixel.riquadro(TemaPixel.GOOD if fatto else TemaPixel.ACCENT, TemaPixel.BORDO, 0, Vector2.ZERO))
	return barra


## I sei turni (PWA: #uRounds, .uchip): quello in corso pieno di giallo, quelli passati in verde, quello perso in rosso.
func _turni(dove: VBoxContainer, ut: Dictionary) -> void:
	var riga: HBoxContainer = HBoxContainer.new()
	riga.add_theme_constant_override("separation", 6)
	for i in 6:
		var fatto: bool = ut["st"] == "won" or i < int(ut["round"])
		var ora: bool = not fatto and i == int(ut["round"])
		var perso: bool = ora and ut["st"] == "out"
		var fondo: Color = TemaPixel.ACCENT if ora and not perso else Color("#3f5a80")
		var tinta: Color = TemaPixel.BAD if perso else (TemaPixel.GOOD if fatto else (TemaPixel.ACCENT_INK if ora else TemaPixel.INK))
		var p: PanelContainer = PanelContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_stylebox_override("panel", TemaPixel.riquadro(fondo, Color.BLACK, 3, Vector2(2, 6)))
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		var a: Label = TemaPixel.etichetta(str(UltimateTeam.UT_ROUNDS[i]), 11, tinta)
		var b: Label = TemaPixel.etichetta(str(UltimateTeam.UT_POWERS[i]), 14, tinta, true)
		for l in [a, b]:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.clip_text = true
			v.add_child(l)
		p.add_child(v)
		riga.add_child(p)
	dove.add_child(riga)


## PWA: simUTMatch + showSim. La partita si gioca da sola con la forza di oggi; poi il risultato.
func _simula() -> void:
	if Navigazione.sta_aprendo(Navigazione.PARTITA):
		return
	StatisticheAnonime.istanza.conta("utteam", true)
	var r: Dictionary = UltimateTeam.sim_match(UtApp.ut, UtApp.rng())
	if r.is_empty():
		return
	salva_e_continua(ArchivioUt.salva.bind(UtApp.ut, true), _fine_simulazione.bind(r))


func _fine_simulazione(r: Dictionary) -> void:
	var col: VBoxContainer = finestra("Vittoria!" if r["win"] else "Sconfitta", "Ultimate Team %d – %d %s\n%s" % [r["a"], r["b"], r["opp"]["name"], r["msg"]], 560.0)
	var ok: Button = TemaPixel.pulsante("Ok", "go")
	ok.pressed.connect(func() -> void:
		if (UtApp.ut["packs"] as Array).is_empty():
			chiudi_finestra()
			_mostra()
		else:
			Navigazione.apri("res://app/schermate/ut_pacchetto.tscn", func() -> void: UtPacchetto.indietro = UtApp.casa()))
	col.add_child(ok)
