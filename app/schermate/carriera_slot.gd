class_name SchermataCarrieraSlot
extends GuscioSchermata
## I tre slot della carriera (PWA: schermata «slots», renderCareers e 33-elimina-carriera.js): continui una carriera, ne inizi una nuova in uno slot vuoto o elimini uno slot (con conferma).
## Le schede sono come nella PWA: in alto, alte quanto la piu' piena, con «Slot N · in uso», stemma e club, posizione, data dell'ultimo salvataggio e i tasti in fila.

## PWA: toLocaleDateString(lgLoc(),{day:'numeric',month:'short'}). I mesi brevi di ogni lingua.
const MESI: Dictionary = {
	"it": ["gen", "feb", "mar", "apr", "mag", "giu", "lug", "ago", "set", "ott", "nov", "dic"],
	"en": ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"],
	"fr": ["janv.", "févr.", "mars", "avr.", "mai", "juin", "juil.", "août", "sept.", "oct.", "nov.", "déc."],
	"de": ["Jan.", "Feb.", "März", "Apr.", "Mai", "Juni", "Juli", "Aug.", "Sept.", "Okt.", "Nov.", "Dez."],
	"es": ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sept", "oct", "nov", "dic"],
}

var _nota: Label


func _ready() -> void:
	costruisci("Carriera")
	_mostra()


func _mostra() -> void:
	svuota()
	var scorri: ScrollContainer = ScrollContainer.new()   # con le righe a capo (altre lingue) le schede possono superare lo schermo
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scorri.add_child(col)
	var intro: Label = TemaPixel.etichetta("Tre carriere separate sullo stesso dispositivo. Continua quella che vuoi o iniziane una nuova in uno slot: le altre restano come sono. Si salvano da sole.", 18, TemaPixel.MUTE)
	intro.add_theme_constant_override("line_spacing", -4)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(intro)
	_nota = TemaPixel.etichetta("", 17, TemaPixel.BAD)
	_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nota.visible = false
	col.add_child(_nota)
	var tre: GridContainer = GridContainer.new()   # PWA: .csgrid. Le schede di una riga hanno la stessa altezza, quella della piu' piena
	tre.columns = clampi(int(get_viewport_rect().size.x / 260.0), 1, 3)
	tre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tre.add_theme_constant_override("h_separation", 10)
	tre.add_theme_constant_override("v_separation", 10)
	col.add_child(tre)
	var elenco: Array = ArchivioCarriera.elenco()
	var in_uso: int = CarrieraApp.slot if CarrieraApp.attiva() else 0
	for i in ArchivioCarriera.SLOT:
		tre.add_child(_scheda(i + 1, elenco[i], i + 1 == in_uso))


## PWA: renderCareers(). Una scheda per slot (.ccard.csl).
func _scheda(n: int, info: Dictionary, in_uso: bool) -> Control:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#304564"), TemaPixel.BORDO, 3, Vector2(11, 8)))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var testata: Label = TemaPixel.etichetta(("Slot %d · in uso" if in_uso else "Slot %d") % n, 16, TemaPixel.INTESTAZIONE, true)   # PWA: «Slot 1 · in uso»
	testata.uppercase = true
	testata.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(testata)
	var tasti: HFlowContainer = HFlowContainer.new()   # PWA: .schrow, i tasti in fila che vanno a capo
	tasti.add_theme_constant_override("h_separation", 8)
	tasti.add_theme_constant_override("v_separation", 8)
	if info.is_empty():
		col.add_child(TemaPixel.etichetta("Vuoto", 20, TemaPixel.MUTE))
		var libero: Label = TemaPixel.etichetta("Qui puoi allenare un'altra squadra, senza toccare le altre carriere.", 16, TemaPixel.MUTE)   # solo app: lo slot vuoto spiega a che serve
		libero.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(libero)
		var nuova: Button = _tasto("Nuova carriera", "sec")
		nuova.name = "nuova_%d" % n
		nuova.pressed.connect(func() -> void: _nuova(n))
		tasti.add_child(nuova)
	elif info.has("errore"):
		col.add_child(TemaPixel.etichetta("Salvataggio non leggibile", 20, TemaPixel.BAD))
		var e: Label = TemaPixel.etichetta(str(info["errore"]), 16, TemaPixel.MUTE)
		e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(e)
		tasti.add_child(_elimina(n, "questa squadra"))
	else:
		var testi: VBoxContainer = VBoxContainer.new()
		testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testi.add_theme_constant_override("separation", 0)
		var nome: Label = TemaPixel.etichetta(str(info["team"]), 22)
		nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		testi.add_child(nome)
		var stato: HFlowContainer = HFlowContainer.new()
		stato.add_theme_constant_override("h_separation", 5)
		for pezzo in _stato(info):
			stato.add_child(TemaPixel.etichetta(pezzo, 15, TemaPixel.MUTE))
		testi.add_child(stato)
		var cst: HBoxContainer = StemmaClub.accanto(str(info["team"]), 30, testi)   # PWA: .cst
		cst.add_theme_constant_override("separation", 8)
		col.add_child(cst)
		if int(info.get("savedAt", 0)) > 0:
			var s: Label = TemaPixel.etichetta("Ultimo salvataggio: %s" % data_breve(int(info["savedAt"])), 17, TemaPixel.INK)
			s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(s)
		var cont: Button = _tasto("Continua", "go")
		cont.name = "continua_%d" % n
		cont.pressed.connect(func() -> void: _apri(n))
		tasti.add_child(cont)
		var altra: Button = _tasto("Nuova carriera", "sec")
		altra.name = "sostituisci_%d" % n
		altra.pressed.connect(func() -> void:   # PWA: la carriera di prima resta finche' la nuova non e' iniziata e salvata
			conferma("Sostituire la carriera nello slot %d?" % n, "La sostituzione avviene quando inizi e salvi la nuova carriera.", "Scegli la nuova squadra", true, func() -> void: _nuova(n)))
		tasti.add_child(altra)
		tasti.add_child(_elimina(n, str(info["team"])))
	col.add_child(tasti)
	return p


## I pezzi della riga sotto il club. PWA: `${SERIES_NAME[d.sr]} · stagione ${d.season} · ${pos}`, piu' i trofei e la partita sospesa.
## Un indice scritto prima della posizione (senza `rank`) mostra la giornata come prima, finche' la carriera non si salva di nuovo.
static func _stato(info: Dictionary) -> Array:
	var pezzi: Array = [str(Campionato.SERIES_NAME.get(info.get("sr", ""), "")), "·", "stagione %d" % int(info.get("season", 1)), "·"]
	if not info.has("rank"):
		pezzi.append("conclusa" if bool(info.get("done", false)) else "giornata %d" % (int(info.get("round", 0)) + 1))
	elif int(info["rank"]) <= 0:
		pezzi.append("inizio stagione")
	else:
		pezzi.append(("%d° a fine stagione" if bool(info.get("rankEnd", false)) else "%d° in classifica") % int(info["rank"]))
	var coppe: int = int(info.get("cups", 0))
	if coppe > 0:
		pezzi.append_array(["·", "%d trofei" % coppe if coppe > 1 else "1 trofeo"])
	if bool(info.get("susp", false)):
		pezzi.append_array(["·", "partita sospesa"])
	if str(pezzi[0]) == "":
		pezzi = pezzi.slice(2)
	return pezzi


## Il giorno e il mese brevi nella lingua del gioco (PWA: «25 nov»).
static func data_breve(ms: int) -> String:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(ms / 1000)
	var lingua: String = Traduttore.lingua if MESI.has(Traduttore.lingua) else "it"
	var mese: String = str(MESI[lingua][int(d["month"]) - 1])
	match lingua:
		"en":
			return "%s %d" % [mese, int(d["day"])]
		"de":
			return "%d. %s" % [int(d["day"]), mese]
	return "%d %s" % [int(d["day"]), mese]


func _tasto(testo: String, tipo: String) -> Button:
	var b: Button = TemaPixel.pulsante(testo, tipo)
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size.y = 40   # PWA: .csl .schrow .go, .sec {min-height:38px}
	return b


func _nuova(n: int) -> void:
	Navigazione.apri("res://app/schermate/carriera_squadra.tscn", func() -> void:
		CarrieraApp.slot = n
		SchermataCarrieraSquadra.ripresa = {})


## PWA: deleteCareerSlot(k) e la sua conferma (33-elimina-carriera.js).
func _elimina(n: int, squadra: String) -> Button:
	var b: Button = _tasto("Elimina carriera", "pericolo")
	b.name = "elimina_%d" % n
	b.pressed.connect(func() -> void:
		conferma("Eliminare la carriera nello slot %d?" % n, "La carriera di %s e la sua copia precedente verranno eliminate definitivamente." % squadra, "Elimina carriera", true, func() -> void:
			var esito: Error = ArchivioCarriera.elimina(n)
			if CarrieraApp.slot == n:
				CarrieraApp.chiudi()   # la carriera in memoria non deve tornare al prossimo salvataggio
			_mostra()
			if esito == OK:
				_mostra_nota("Carriera eliminata.", TemaPixel.ACCENT)
			else:
				_mostra_nota("Non sono riuscito a eliminare la carriera: libera spazio sul telefono e riprova.", TemaPixel.AVVISO)))
	return b


func _mostra_nota(testo: String, colore: Color) -> void:
	_nota.add_theme_color_override("font_color", colore)
	_nota.text = testo
	_nota.visible = testo != ""


func _apri(n: int) -> void:
	var r: Dictionary = CarrieraApp.apri(n)
	if not r["ok"]:
		_mostra_nota(str(r["errore"]), TemaPixel.BAD)
		return
	if str(r["avviso"]) != "":
		CarrieraApp.messaggio = str(r["avviso"])
	Navigazione.apri("res://app/schermate/carriera_home.tscn")
