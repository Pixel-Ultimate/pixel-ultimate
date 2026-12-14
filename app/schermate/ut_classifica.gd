class_name SchermataUtClassifica
extends GuscioSchermata
## La classifica online (PWA: schermata «utBoard», renderUtBoard). Sfide online: la classifica del mese (o quella finale del mese scorso): prima chi ha almeno 10 partite, col badge che riceverebbe a fine mese,
## poi gli altri senza posizione. Superpoteri, o un database senza le stagioni: la classifica dei punti di sempre.

static var scheda: String = "cur"
var _lista: VBoxContainer
var _nota: Label
var _stagione: Label
var _schede: HBoxContainer
var _versione: int = 0


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("rp")):
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("Classifica online", "res://app/schermate/ut_real.tscn")
	var agg: Button = TemaPixel.pulsante("Aggiorna", "sec")
	agg.pressed.connect(_carica)
	agg.add_theme_font_size_override("font_size", 17)
	_testata.add_child(agg)
	_schede = HBoxContainer.new()
	_schede.add_theme_constant_override("separation", 6)
	corpo.add_child(_schede)
	_nota = TemaPixel.etichetta("", 16, TemaPixel.MUTE)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(_nota)
	_stagione = TemaPixel.etichetta("", 15, TemaPixel.MUTE)
	corpo.add_child(_stagione)
	_stagione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stagione.add_theme_stylebox_override("normal", TemaPixel.riquadro(TemaPixel.BORDO, TemaPixel.LINE, 1, Vector2(8, 4)))
	_stagione.hide()
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 4)
	scorri.add_child(_lista)
	_carica()


func _exit_tree() -> void:
	_versione += 1


## PWA: ubRow. Posizione (col badge per chi lo riceverebbe), nome, vittorie e forza, punti.
func _riga(r: Dictionary, pos: int, testo: String) -> void:
	var io: bool = not UtApp.online.p.is_empty() and r["id"] == UtApp.online.p["id"]
	var fondo: PanelContainer = PanelContainer.new()
	var top: bool = pos > 0 and pos <= 10
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#31596a") if top else Color("#344c69"), TemaPixel.ACCENT if io else Color("#5d8799"), 2 if io else 0, Vector2(8, 5))
	if top and not io:
		stile.border_width_left = 4
	fondo.add_theme_stylebox_override("panel", stile)
	var h: HBoxContainer = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	fondo.add_child(h)
	var posto: HBoxContainer = HBoxContainer.new()
	posto.add_theme_constant_override("separation", 2)
	posto.custom_minimum_size = Vector2(48, 28)
	h.add_child(posto)
	var badge: int = ClassificaUt.uto_season_badge(pos) if pos > 0 else 0
	if badge > 0:
		posto.add_child(_badge(badge, 26))
	posto.add_child(TemaPixel.etichetta(str(pos) if pos > 0 else "–", 18, TemaPixel.ACCENT))
	var n: Label = TemaPixel.etichetta(str(r["n"]), 18, TemaPixel.INK)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	h.add_child(n)
	h.add_child(TemaPixel.etichetta(testo, 15, TemaPixel.MUTE))
	h.add_child(TemaPixel.etichetta(str(r["p"]), 19, TemaPixel.ACCENT))
	if pos == 0:
		fondo.modulate.a = 1.0 if io else 0.9
	_lista.add_child(fondo)


## Le due schede delle stagioni, affiancate.
func _disegna_schede(visibili: bool) -> void:
	for c in _schede.get_children():
		_schede.remove_child(c)
		c.queue_free()
	if not visibili:
		return
	for s in [["cur", "Questa stagione"], ["prev", "Stagione scorsa"]]:
		var b: Button = TemaPixel.pulsante(s[1], "acceso" if scheda == s[0] else "sec")
		b.add_theme_font_size_override("font_size", 17)
		b.custom_minimum_size = Vector2(120, 36)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			scheda = s[0]
			_carica())
		_schede.add_child(b)


## PWA: renderUtBoard().
func _carica() -> void:
	var onl: UtOnline = UtApp.online
	_versione += 1
	var v: int = _versione
	for c in _lista.get_children():
		c.queue_free()
	_lista.add_child(TemaPixel.etichetta("Carico la classifica…", 15, TemaPixel.MUTE))
	_disegna_schede(onl.stagioni_attive())
	_stagione.hide()
	var r: Dictionary = await onl.classifica(scheda)
	if v != _versione:
		return
	for c in _lista.get_children():
		c.queue_free()
	if not r["ok"]:
		_nota.text = ""
		_lista.add_child(TemaPixel.etichetta(Firebase.messaggio_errore(r["e"], onl.modo()), 15, TemaPixel.ACCENT))
		return
	_disegna_schede(r["tipo"] == "stagione")   # se il database non ha le stagioni le schede spariscono
	if r["tipo"] == "stagione":
		_nota.text = ("Classifica finale: %s." % ClassificaUt.uto_season_name(r["id"])) if scheda == "prev" and r["id"] != "" else ("%s: la classifica riparte ogni mese. Badge ai primi 10 con almeno %d partite." % [ClassificaUt.uto_season_name(r["id"]), ClassificaUt.UTO_SEASON_G])
		if scheda == "cur":
			_mostra_stagione(onl.p)
		var fatti: Array = r["fatti"]
		var attesa: Array = r["attesa"]
		if fatti.is_empty() and attesa.is_empty():
			_lista.add_child(TemaPixel.etichetta("Nessuno ha giocato in quella stagione." if scheda == "prev" else "Nessuno ha ancora giocato in questa stagione: sii il primo!", 15, TemaPixel.MUTE))
			return
		_classificati(fatti)
		if not attesa.is_empty():
			_lista.add_child(TemaPixel.etichetta("Meno di %d partite" % ClassificaUt.UTO_SEASON_G, 15, TemaPixel.ACCENT))
			_classificati(attesa, true)
			for a in attesa.slice(3):
				_riga(a, 0, "%d partite · forza %d" % [int(a["g"]), int(a["pw"])])
	else:
		_nota.text = ""
		if (r["fatti"] as Array).is_empty():
			_lista.add_child(TemaPixel.etichetta("Nessun giocatore in classifica: sii il primo!", 15, TemaPixel.MUTE))
		_classificati(r["fatti"])


func _classificati(fatti: Array, provvisori: bool = false) -> void:
	if fatti.is_empty():
		return
	var podio: HFlowContainer = HFlowContainer.new()
	podio.add_theme_constant_override("h_separation", 8)
	podio.add_theme_constant_override("v_separation", 8)
	_lista.add_child(podio)
	var colori: Array[Color] = [Color("#ffcf53"), Color("#cbdceb"), Color("#edac78")]
	for i in mini(3, fatti.size()):
		var x: Dictionary = fatti[i]
		if provvisori:
			colori[i] = TemaPixel.ACCENT if x["id"] == UtApp.online.p.get("id") else TemaPixel.INTESTAZIONE
		var carta: PanelContainer = PanelContainer.new()
		carta.custom_minimum_size.x = 150
		carta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		carta.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#21374e"), colori[i], 3, Vector2(12, 8)))
		podio.add_child(carta)
		var col: VBoxContainer = VBoxContainer.new()
		carta.add_child(col)
		var testata: HBoxContainer = HBoxContainer.new()
		col.add_child(testata)
		if provvisori:
			testata.add_child(TemaPixel.etichetta("%d / %d" % [int(x["g"]), ClassificaUt.UTO_SEASON_G], 13, colori[i], true))
		else:
			testata.add_child(_badge(ClassificaUt.uto_season_badge(i + 1), 31))
			testata.add_child(TemaPixel.etichetta("#%d" % (i + 1), 18, colori[i], true))
		var nome: Label = TemaPixel.etichetta(str(x["n"]), 19, TemaPixel.INK)
		nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nome.clip_text = true
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(nome)
		col.add_child(TemaPixel.etichetta("★ %d" % int(x["p"]), 23, colori[i]))
		var dettaglio: String = "%d partite · forza %d" % [int(x["g"]), int(x["pw"])] if provvisori else _record(x)
		col.add_child(TemaPixel.etichetta(dettaglio, 14, TemaPixel.MUTE))
	if provvisori:
		return
	for i in range(3, fatti.size()):
		if i == 3:
			_lista.add_child(TemaPixel.intestazione("Top 10", 16))
		elif i == 10:
			_lista.add_child(TemaPixel.intestazione("Altri classificati", 16))
		_riga(fatti[i], i + 1, _record(fatti[i]))


func _badge(id: int, lato: int) -> TextureRect:
	var img: TextureRect = TextureRect.new()
	img.texture = ImageTexture.create_from_image(DisegnoBadge.immagine("UT%d" % id, "", false))
	img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.custom_minimum_size = Vector2(lato, lato)
	return img


func _record(x: Dictionary) -> String:
	return "%dV %dS · forza %d" % [int(x["w"]), int(x["l"]), int(x["pw"])]


func _mostra_stagione(p: Dictionary) -> void:
	var resta: int = _giorni_alla_fine()
	var pezzi: Array[String] = ["Finisce oggi" if resta <= 1 else "Finisce tra %d giorni" % resta]
	if not p.is_empty() and str(p.get("s", "")) != "":
		var sg: int = int(p["sg"])
		pezzi.append("Partite della stagione: %d" % sg)
		if sg < ClassificaUt.UTO_SEASON_G:
			pezzi.append("Partite per entrare in classifica: %d" % (ClassificaUt.UTO_SEASON_G - sg))
		pezzi.append("Record: ★ %d" % maxi(int(p["b"]), int(p["p"])))
	_stagione.text = " · ".join(pezzi.map(Traduttore.tr_testo))
	_stagione.show()


## Giorni alla fine del mese (ora italiana, come nella PWA: «finisce tra N giorni»).
func _giorni_alla_fine() -> int:
	var d: PackedStringArray = ClassificaUt.uto_day(UtApp.online.ora()).split("-")
	var y: int = int(d[0])
	var m: int = int(d[1])
	var giorni_mese: int = [31, 29 if (y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)) else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][m - 1]
	return maxi(1, giorni_mese - int(d[2]) + 1)
