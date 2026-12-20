class_name SchermataUtAdmin
extends GuscioSchermata
## L'amministratore (PWA: finestra «uAdm», 04-ut-online.js): il codice (una volta per dispositivo), i numeri d'uso e «Nuova stagione». Il codice non e' mai nel gioco: lo scrive chi gestisce il database a mano
## nella console di Firebase. Due schede: «Premi ai giocatori» (PWA: 35-premi.js) e «Stagione e numeri». Provvisoria (tappa M6).

var _adm: UtAmministrazione
var _msg: String = ""
var _stat: Dictionary = {}
var _codice: LineEdit
var _scheda: String = "S"   # PWA: ADM.tab
var _tutti: Variant = null   # null = elenco non ancora caricato
var _premi: Dictionary = {}
var _mostrati: Array = []
var _filtro: String = "all"
var _massimo: int = Premi.ADM_PAGE
var _carico: bool = false
var _nota: String = ""
var _cercato: String = ""
var _lista: VBoxContainer
var _esito: Label


func _ready() -> void:
	if not UtAmministrazione.disponibile():   # l'interruttore unico (docs/SICUREZZA.md): senza Amministrazione la scena si richiude
		Navigazione.apri.call_deferred("res://app/main.tscn")
		return
	_adm = UtAmministrazione.new(UtApp.online)
	costruisci("Amministratore", "res://app/main.tscn")
	_mostra()
	if _adm.codice() != "":
		_carica_numeri()


func _mostra() -> void:
	svuota()
	if _adm.codice() == "":
		var info: Label = TemaPixel.etichetta("Inserisci il codice amministratore (una volta per dispositivo).", 17, TemaPixel.INK)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.add_child(info)
		var r: HBoxContainer = HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		_codice = LineEdit.new()
		_codice.secret = true
		_codice.placeholder_text = "Codice"
		_codice.custom_minimum_size = Vector2(0, 44)
		_codice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(_codice)
		var b: Button = TemaPixel.pulsante("Entra", "go")
		b.pressed.connect(_entra)
		r.add_child(b)
		corpo.add_child(r)
	else:
		var alto: HFlowContainer = HFlowContainer.new()
		alto.add_theme_constant_override("h_separation", 6)
		for t in [["P", "Premi ai giocatori", "scheda_premi"], ["S", "Stagione e numeri", "scheda_numeri"]]:
			var k: String = t[0]
			var bt: Button = _piccolo(t[1], "acceso" if k == _scheda else "sec", func() -> void: _apri_scheda(k))
			bt.name = t[2]
			alto.add_child(bt)
		alto.add_child(_piccolo("Esci da amministratore", "sec", func() -> void:
			_adm.imposta_codice("")
			UtApp.online.sessione_admin("")
			_msg = ""
			_mostra()))
		corpo.add_child(alto)
		if _scheda == "P":
			_mostra_premi()
		else:
			_mostra_stagione()
	_esito = TemaPixel.etichetta(_msg, 16, TemaPixel.ACCENT)
	_esito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_esito.visible = _msg != ""
	corpo.add_child(_esito)


func _piccolo(testo: String, stile: String, azione: Callable) -> Button:
	var b: Button = TemaPixel.pulsante(testo, stile)
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(azione)
	return b


func _scorrimento() -> VBoxContainer:
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scorri.add_child(col)
	return col


## PWA: admTab(t).
func _apri_scheda(k: String) -> void:
	_scheda = k
	_msg = ""
	_mostra()
	if k == "P":
		_carica_giocatori()
	else:
		_carica_numeri()


func _mostra_stagione() -> void:
	var col: VBoxContainer = _scorrimento()
	_numeri(col)
	var cur: String = UtApp.online.stagione_corrente()
	var chiudi: Button = TemaPixel.pulsante("Nuova stagione", "pericolo")
	chiudi.pressed.connect(func() -> void: conferma("Chiudere la stagione?", "Si chiude «%s» per tutti: la classifica finale resta in «Stagione scorsa», i primi %d con almeno %d partite ricevono il badge e ognuno, al prossimo accesso, riparte con %d punti in meno (mai sotto i %d). Il primo del mese si torna comunque alla stagione del mese." % [ClassificaUt.uto_season_name(cur), ClassificaUt.UTO_SEASON_TOP, ClassificaUt.UTO_SEASON_G, ClassificaUt.UTO_SEASON_DROP, ClassificaUt.UTO_START], "Nuova stagione", true, _chiudi_stagione))
	col.add_child(chiudi)


# ---------------------------------------------------------------- premi ai giocatori (PWA: 35-premi.js)

func _mostra_premi() -> void:
	var cima: HBoxContainer = HBoxContainer.new()
	cima.add_theme_constant_override("separation", 6)
	var q: LineEdit = LineEdit.new()
	q.name = "cerca"
	q.placeholder_text = "Nome o codice (anche più di uno)"
	q.max_length = 600
	q.text = _cercato
	q.custom_minimum_size = Vector2(0, 40)
	q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q.text_changed.connect(func(t: String) -> void:
		_cercato = t
		_massimo = Premi.ADM_PAGE
		_msg = ""
		_esito.visible = false
		_elenco())
	cima.add_child(q)
	var aggiorna: Button = _piccolo("Aggiorna", "sec", _carica_giocatori)
	cima.add_child(aggiorna)
	corpo.add_child(cima)
	_lista = _scorrimento()
	_elenco()


## PWA: admRender().
func _elenco() -> void:
	for n in _lista.get_children():
		_lista.remove_child(n)
		n.queue_free()
	if _tutti == null:
		_lista.add_child(_scritta(_nota if _nota != "" else "Carico i giocatori…"))
		return
	var trovati: Array = Premi.cerca(_tutti, _cercato.strip_edges())
	var con: Array = trovati.filter(func(p: Dictionary) -> bool: return Premi.premiato(_premi, p["id"]))
	_mostrati = con if _filtro == "won" else trovati
	var filtri: HFlowContainer = HFlowContainer.new()
	filtri.add_theme_constant_override("h_separation", 6)
	for f in [["all", "Tutti (%d)" % trovati.size(), "filtro_tutti"], ["won", "Con premi (%d)" % con.size(), "filtro_premi"]]:
		var k: String = f[0]
		var b: Button = _piccolo(f[1], "acceso" if k == _filtro else "sec", func() -> void:
			_filtro = k
			_massimo = Premi.ADM_PAGE
			_elenco())
		b.name = f[2]
		filtri.add_child(b)
	_lista.add_child(filtri)
	if _cercato.strip_edges() != "" and _mostrati.size() > 1:   # un premio a tutti quelli mostrati: solo dopo una ricerca, mai a tutto l'elenco
		var tutti: HFlowContainer = HFlowContainer.new()
		tutti.add_theme_constant_override("h_separation", 6)
		tutti.add_child(TemaPixel.etichetta("A tutti i %d mostrati:" % _mostrati.size(), 14, TemaPixel.MUTE))
		for pr in Premi.ADM_PR:
			var k: String = pr[0]
			var b: Button = _piccolo("+ %s" % pr[1], "sec", func() -> void: _a_tutti(k))
			b.name = "tutti_" + k
			tutti.add_child(b)
		_lista.add_child(tutti)
	if _mostrati.is_empty():
		_lista.add_child(_scritta("Nessun giocatore trovato. Compare solo chi ha completato la squadra di Sfide online."))
		return
	for i in mini(_mostrati.size(), _massimo):
		var p: Dictionary = _mostrati[i]
		var g: Dictionary = _premi.get(p["id"], {})
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 6)
		var nome: Label = TemaPixel.etichetta(str(p["n"]), 16, TemaPixel.INK)
		nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nome.clip_text = true
		riga.add_child(nome)
		riga.add_child(TemaPixel.etichetta(Premi.codice(p["id"]), 15, TemaPixel.ACCENT))
		riga.add_child(TemaPixel.etichetta("%d pt" % int(p["p"]) if Js.vero(p.get("p")) else "", 13, TemaPixel.MUTE))
		for pr in Premi.ADM_PR:
			var k: String = pr[0]
			var si: bool = Js.vero(g.get(k))
			var b: Button = _piccolo(pr[1], "acceso" if si else "sec", func() -> void: _salva_premi([p], func(x: Dictionary) -> void: x[k] = not Js.vero(x.get(k))))
			b.name = "premio_%s_%d" % [k, i]
			riga.add_child(b)
		_lista.add_child(riga)
	if _mostrati.size() > _massimo:
		_lista.add_child(_piccolo("Mostra altri (%d)" % (_mostrati.size() - _massimo), "sec", func() -> void:
			_massimo += Premi.ADM_PAGE
			_elenco()))


func _scritta(testo: String) -> Label:
	var t: Label = TemaPixel.etichetta(testo, 16, TemaPixel.MUTE)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return t


## PWA: admLoad(). Carica una volta tutti i profili; poi ricerca e filtri lavorano qui.
func _carica_giocatori() -> void:
	if _carico:
		return
	_carico = true
	_tutti = null
	_nota = ""
	_massimo = Premi.ADM_PAGE
	if _scheda == "P":
		_elenco()
	var r: Dictionary = await _adm.giocatori()
	_carico = false
	if r["ok"]:
		_tutti = r["giocatori"]
		_premi = r["premi"]
	else:
		_nota = r["msg"]
	if is_inside_tree() and _scheda == "P" and _adm.codice() != "":
		_elenco()


func _di(testo: String) -> void:
	_msg = testo
	if is_inside_tree() and _esito != null and is_instance_valid(_esito):
		_esito.text = testo
		_esito.visible = testo != ""


## PWA: admSave(list,change).
func _salva_premi(elenco: Array, cambia: Callable) -> void:
	_di("Salvo…")
	var r: Dictionary = await _adm.salva_premi(elenco, _premi, cambia)
	if r.has("mio"):
		PremiApp.applica(r["mio"])
	_di(r["msg"])
	if r["ok"] and is_inside_tree() and _scheda == "P":
		_elenco()


## PWA: admBulk(k).
func _a_tutti(k: String) -> void:
	var elenco: Array = _mostrati.filter(func(p: Dictionary) -> bool: return not Js.vero((_premi.get(p["id"], {}) as Dictionary).get(k)))
	var titolo: String = str(Premi.ADM_PR.filter(func(x: Array) -> bool: return x[0] == k)[0][1])
	if elenco.is_empty():
		_di("Tutti quelli mostrati hanno già questo premio.")
		return
	var nomi: String = ", ".join(elenco.slice(0, 30).map(func(p: Dictionary) -> String: return str(p["n"]))) + (", …" if elenco.size() > 30 else "")
	conferma("Assegnare il premio?", "%s\nGiocatori: %d\n%s" % [titolo, elenco.size(), nomi], "Assegna", false,
			func() -> void: _salva_premi(elenco, func(x: Dictionary) -> void: x[k] = true))


func _numeri(col: VBoxContainer) -> void:
	if _stat.is_empty():
		col.add_child(TemaPixel.etichetta("Carico i numeri…", 16, TemaPixel.MUTE))
		return
	if not _stat["ok"]:
		col.add_child(TemaPixel.etichetta(Firebase.messaggio_errore(_stat["e"], "Sfide online"), 16, TemaPixel.ACCENT))
		return
	var t: Label = TemaPixel.etichetta("Giocatori con un profilo online: %d · attivi nelle ultime 24 ore: %d · in questo momento (ultimi 15 minuti): %d" % [int(_stat["totale"]), int(_stat["giorno"]), int(_stat["ora"])], 16, TemaPixel.INK)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(t)
	col.add_child(TemaPixel.etichetta("Partite degli ultimi 7 giorni (giocate / simulate)", 17, TemaPixel.ACCENT))
	var tot_g: int = 0
	var tot_s: int = 0
	for m in UtAmministrazione.MODALITA:
		var v: Array = _stat["per_modalita"][m[0]]
		tot_g += int(v[0])
		tot_s += int(v[1])
		col.add_child(TemaPixel.etichetta("%s: %d / %d" % [m[1], int(v[0]), int(v[1])], 15, TemaPixel.INK))
	col.add_child(TemaPixel.etichetta("Tutte: %d / %d" % [tot_g, tot_s], 15, TemaPixel.GOOD))
	var d: Array = _stat["difesa"]
	var dt: int = int(d[0]) + int(d[1]) + int(d[2])
	col.add_child(TemaPixel.etichetta("Difesa: automatica %s · manuale %s · saltata %s" % [_perc(d[0], dt), _perc(d[1], dt), _perc(d[2], dt)], 15, TemaPixel.MUTE))
	col.add_child(TemaPixel.etichetta("Dispositivi per giorno (hanno giocato / aperture)", 17, TemaPixel.ACCENT))
	var giorni: Array = (_stat["dispositivi"] as Dictionary).keys()
	giorni.sort_custom(func(a: String, b: String) -> bool: return a > b)
	for g in giorni:
		col.add_child(TemaPixel.etichetta("%s: %d / %d" % [String(g).substr(5), int(_stat["dispositivi"][g][0]), int(_stat["dispositivi"][g][1])], 15, TemaPixel.INK))


func _perc(a: int, tot: int) -> String:
	return ("%d%%" % int(Js.arrotonda(float(a) / float(tot) * 100.0))) if tot > 0 else "–"


func _carica_numeri() -> void:
	_stat = await _adm.statistiche()
	if is_inside_tree() and _scheda == "S":
		_mostra()


func _entra() -> void:
	var c: String = _codice.text.strip_edges() if _codice != null else ""
	if c == "":
		return
	_msg = "Controllo…"
	_mostra()
	var r: Dictionary = await _adm.entra(c)
	if not is_inside_tree():
		return
	if r["ok"]:
		_apri_scheda(_scheda)
	else:
		_msg = "Codice non valido (o regole non ancora pubblicate)." if r["rifiutato"] else Firebase.messaggio_errore(r["e"], "Sfide online")
		_mostra()


func _chiudi_stagione() -> void:
	var r: Dictionary = await _adm.chiudi_stagione()
	if r["ok"]:
		_msg = "Fatto: è iniziata «%s»." % ClassificaUt.uto_season_name(r["nuova"])
	else:
		_msg = "Non autorizzato: controlla il codice (esci e rientra)." if r["rifiutato"] else Firebase.messaggio_errore(r["e"], "Sfide online")
	if is_inside_tree():
		_mostra()
