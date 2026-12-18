class_name SchermataUtModalita
extends GuscioSchermata
## Ultimate Team: la scelta della modalita' (PWA: schermata «utMode», 03b-ultimate-team-real.html): il torneo contro il computer, le Sfide online con la tua squadra
## (nel codice «Real player») e Superpoteri (le stesse sfide, con gli eroi). Le due modalita' online passano da `UtOnline` (servizio online).


var _prima_preparazione: int


## Il catalogo delle carte si prepara dopo il primo disegno, mentre si sceglie come giocare.
func _prepara_catalogo() -> int:
	if Engine.get_process_frames() < _prima_preparazione or UtApp.attende_catalogo() or (not CarteUt.pronto() and not Precocita.pronta() and Navigazione.precocita_in_corso()):
		return LavoriInterfaccia.Esito.ATTESA
	return LavoriInterfaccia.Esito.FINITO if UtApp.prepara_catalogo(1) else LavoriInterfaccia.Esito.AVANZATO


func _exit_tree() -> void:
	Navigazione.lavori.annulla(get_instance_id())

func _ready() -> void:
	UtApp.avvia_catalogo()
	_prima_preparazione = Engine.get_process_frames() + 2
	Navigazione.lavori.accoda(get_instance_id(), _prepara_catalogo)
	costruisci("Ultimate Team", "res://app/main.tscn")
	al_indietro = func() -> void:
		UtApp.chiudi()
		Navigazione.apri("res://app/main.tscn")
	var larga: bool = get_viewport_rect().size.x >= 640.0
	var scatola: BoxContainer = HBoxContainer.new() if larga else VBoxContainer.new()   # tre schede affiancate; su uno schermo stretto una sotto l'altra
	scatola.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scatola.add_theme_constant_override("separation", 10)
	if larga:
		corpo.add_child(scatola)
	else:
		var scorrimento: ScrollContainer = ScrollContainer.new()
		scorrimento.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scorrimento.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		corpo.add_child(scorrimento)
		scatola.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scorrimento.add_child(scatola)
	for scheda in [
		_voce("mod_computer", "coppa", Color("#2c64b4"), "Torneo contro l’IA", "Apri pacchetti e vinci la coppa", "Contro il computer", _entra.bind(false, false)),
		_voce("mod_online", "roster", Color("#22805a"), "Sfide online", "Sfida le squadre degli altri giocatori", "Online · classifica", _entra.bind(true, false)),
		_voce("mod_eroi", "fulmine", Color("#6b3cb0"), "Superpoteri", "Scegli gli eroi durante la partita con il draft", "Online · con gli eroi", _entra.bind(true, true)),
	]:
		scheda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scatola.add_child(scheda)


func _entra(online: bool, eroi: bool) -> void:
	var e: Error
	if online:
		UtApp.online.msg = ""
		e = UtApp.entra_online(eroi)
	else:
		e = UtApp.usa(false, false)
		if e == OK:
			e = UtApp.entra()
	if e != OK:
		errore_archivio(_entra.bind(online, eroi), e == ERR_FILE_CANT_READ, chiudi_finestra)
		return
	var percorso: String = UtApp.casa()
	if (UtApp.ut["packs"] as Array).is_empty():
		Navigazione.apri(percorso)
	else:
		UtPacchetto.indietro = percorso
		Navigazione.apri("res://app/schermate/ut_pacchetto.tscn")


## Una scheda della scelta: una carta del colore della modalita' (blu il torneo, verde le sfide online, viola i Superpoteri) con l'icona grande in un tondo
## piu' chiaro, il titolo, una riga di spiegazione e una targhetta che dice dove si gioca. La modalita' si sceglie toccandola.
func _voce(nome: String, icona: String, colore: Color, titolo: String, sotto: String, etichetta: String, azione: Callable) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	var piccolo: bool = get_viewport_rect().size.y < 340.0   # schermi bassi (e testi lunghi in tedesco/francese): scritte e icona piu' piccole
	var b: SchedaScelta = SchedaScelta.new(v, "", Vector2(10, 6) if piccolo else Vector2(14, 12), 0.0 if piccolo else 150.0)
	b.name = nome
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var m: Vector2 = Vector2(10, 6) if piccolo else Vector2(14, 12)
	var fondo: Color = colore.darkened(0.12)
	b.add_theme_stylebox_override("normal", TemaPixel.blocco(fondo, TemaPixel.BORDO, m, 4, 0.12, 0.22))
	b.add_theme_stylebox_override("hover", TemaPixel.blocco(fondo.lightened(0.08), TemaPixel.BORDO, m, 4, 0.12, 0.22))
	b.add_theme_stylebox_override("pressed", TemaPixel.blocco(fondo.darkened(0.12), TemaPixel.BORDO, m, 1, 0.0, 0.0, 0.0, 3))
	var tondo: PanelContainer = PanelContainer.new()   # l'icona in un tondo piu' chiaro: la modalita' si riconosce da lontano
	var st: StyleBoxFlat = TemaPixel.riquadro(colore.lightened(0.25), TemaPixel.BORDO, 3, Vector2(8, 8))
	st.set_corner_radius_all(40)
	tondo.add_theme_stylebox_override("panel", st)
	tondo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var simbolo: IconaSezione = IconaSezione.new(icona, 30.0 if piccolo else 48.0, TemaPixel.ACCENT)
	simbolo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tondo.add_child(simbolo)
	v.add_child(tondo)
	for r in [[titolo, 24 if piccolo else 30, TemaPixel.INK], [sotto, 15 if piccolo else 18, Color("#e8eef7")]]:
		var l: Label = b.riga(r[0], r[1], r[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_theme_color_override("font_shadow_color", TemaPixel.BORDO)
		l.add_theme_constant_override("shadow_offset_y", 2)
	var targa: PanelContainer = PanelContainer.new()
	targa.add_theme_stylebox_override("panel", TemaPixel.riquadro(TemaPixel.BORDO, TemaPixel.BORDO, 0, Vector2(8, 1)))
	targa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	targa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Label = TemaPixel.etichetta(etichetta, 14 if piccolo else 16, TemaPixel.ACCENT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	targa.add_child(t)
	v.add_child(targa)
	b.pressed.connect(azione)
	return b
