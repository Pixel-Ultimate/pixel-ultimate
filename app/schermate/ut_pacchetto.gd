class_name UtPacchetto
extends GuscioSchermata
## Dopo il disco, i giocatori appaiono uno alla volta e poi tutti insieme.
## Mostra tutto e la modalità a movimento ridotto passano direttamente al riepilogo.

## La scena a cui si torna quando i pacchetti sono finiti.
static var indietro: String = "res://app/schermate/ut_computer.tscn"

const CARICA: Array = [0.9, 1.0, 1.1, 1.2, 1.4, 1.6, 2.0]

var _stato: String = "closed"
var _catalogo_pronto: bool = false
var _v: int = 0
var _vivo: bool = true
var _salta: bool = false
var _id_apertura: int = 0
var _carte: Array = []
var _zona: VBoxContainer
var _bottone: Button
var _palco: Control = null   # il disco che si sta aprendo, con i raggi dietro


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("Pacchetto", "")
	_zona = VBoxContainer.new()
	_zona.add_theme_constant_override("separation", 4)
	corpo.add_child(_zona)
	_bottone = TemaPixel.pulsante("Apri", "go")
	_bottone.pressed.connect(_avanti)
	_bottone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER   # .pkbar: il pulsante sta al centro, sotto il disco
	_bottone.custom_minimum_size = Vector2(70, 40)
	corpo.add_child(_bottone)
	_chiuso()


func _exit_tree() -> void:
	Navigazione.lavori.annulla(get_instance_id())
	_vivo = false
	_id_apertura += 1


func _svuota_zona() -> void:
	for c in _zona.get_children():
		c.queue_free()


func _centro(c: Control) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(c)
	_zona.add_child(r)


## Il disco chiuso del primo pacchetto in attesa.
func _chiuso() -> void:
	_stato = "closed"
	_id_apertura += 1
	_zona.size_flags_vertical = Control.SIZE_FILL
	_svuota_zona()
	var ut: Dictionary = UtApp.ut
	if (ut["packs"] as Array).is_empty():
		Navigazione.apri.call_deferred(indietro)
		return
	_v = int((ut["packs"] as Array)[0])
	var ruolo_pacchetto: int = CarteUt.ut_pk_role(_v)
	_catalogo_pronto = ruolo_pacchetto == EquipaggiamentoUt.EQ_PK or ruolo_pacchetto == EroiUt.HERO_PK or CarteUt.pronto()
	if not _catalogo_pronto:
		UtApp.avvia_catalogo()
		Navigazione.lavori.accoda(get_instance_id(), _prepara_catalogo)
	_bottone.disabled = false
	var q: int = CarteUt.ut_pk_q(_v)
	var ruolo: int = CarteUt.ut_pk_role(_v)
	var n: int = CarteUt.ut_pack_size(_v, (ut["col"] as Array).is_empty())
	imposta_titolo(_nome(_v))
	if q >= 6:
		var big: Label = TemaPixel.etichetta("Super pacchetto!", 26, TemaPixel.ACCENT)
		big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_zona.add_child(big)
	var disco: Button = Button.new()
	disco.flat = true
	disco.name = "disco"
	disco.custom_minimum_size = Vector2(150, 115)
	var d: DiscoUt = DiscoUt.new(q, str(n), _distintivo(ruolo))
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	disco.add_child(d)
	disco.pressed.connect(_apri)
	_centro(disco)
	var t: Label = TemaPixel.etichetta("%d %s" % [n, "accessori" if ruolo == EquipaggiamentoUt.EQ_PK else ("eroi" if ruolo == EroiUt.HERO_PK else "giocatori")], 22, TemaPixel.INK)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zona.add_child(t)
	var sug: Label = TemaPixel.etichetta(_suggerimento(_v), 15, TemaPixel.MUTE)
	sug.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zona.add_child(sug)
	var tocca: Label = TemaPixel.etichetta("Tocca il disco per aprirlo", 15, TemaPixel.ACCENT)
	tocca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zona.add_child(tocca)
	if not Animazioni.ridotto():   # la scritta lampeggia (.pktap)
		var lampo: Tween = tocca.create_tween().set_loops()
		lampo.tween_property(tocca, "modulate:a", 0.45, 0.0).set_delay(0.5)
		lampo.tween_property(tocca, "modulate:a", 1.0, 0.0).set_delay(0.5)
	_bottone.text = "Apri"
	_bottone.visible = true


func _distintivo(ruolo: int) -> String:
	return "S" if ruolo == EroiUt.HERO_PK else ("E" if ruolo == EquipaggiamentoUt.EQ_PK else ("H" if ruolo == 1 else ("C" if ruolo == 2 else "")))


## PWA: utPackName(v).
func _nome(v: int) -> String:
	var q: int = CarteUt.ut_pk_q(v)
	var ruolo: int = CarteUt.ut_pk_role(v)
	if ruolo == EroiUt.HERO_PK:
		return EroiUt.ut_hero_pack_name(v)
	if ruolo == EquipaggiamentoUt.EQ_PK:
		return "Super pacchetto equipaggiamento" if q >= 6 else (("Pacchetto equipaggiamento " + str(PacchettiUt.UT_PQN[q]).split(" ")[1]) if q >= 2 else "Pacchetto equipaggiamento")
	if ruolo != 0:
		return "Pacchetto Handler" if ruolo == 1 else "Pacchetto Cutter"
	if q == 0 and (UtApp.ut["col"] as Array).is_empty():
		return "Pacchetto iniziale"
	return str(PacchettiUt.UT_PQN[q])


## PWA: utPackTip(v).
func _suggerimento(v: int) -> String:
	var q: int = CarteUt.ut_pk_q(v)
	var ruolo: int = CarteUt.ut_pk_role(v)
	if ruolo == EroiUt.HERO_PK:
		return EroiUt.ut_hero_pack_tip(v)
	if ruolo == EquipaggiamentoUt.EQ_PK:
		return "almeno un Epico garantito" if q >= 6 else ("almeno un Raro garantito" if q >= 3 else "accessori per tutta la squadra")
	if ruolo != 0:
		return "solo carte Handler" if ruolo == 1 else "solo carte Cutter"
	if q >= 6:
		return "almeno un Epico garantito"
	if q >= 2:
		return "almeno un Raro garantito"
	return "questo contiene di sicuro un Epico" if int(UtApp.ut.get("pity", 0)) + 1 >= PacchettiUt.UT_PITY else "più sono forti, più sono rari"


func _grado(rc: String) -> int:
	return maxi(0, ["com", "unc", "rar", "epi", "leg"].find(rc))


func _rarita_di(p: Dictionary) -> String:
	if Js.vero(p.get("eq")):
		return EquipaggiamentoUt.EQ_RAR[clampi(int(p["r"]), 0, 2)][1]
	if p.has("hk"):
		return "leg" if Js.vero(p.get("nw")) else "epi"
	return CarteUt.ut_rar(int(p["ovr"]))[1]


func _prepara_catalogo() -> int:
	if UtApp.attende_catalogo() or (not CarteUt.pronto() and not Precocita.pronta() and Navigazione.precocita_in_corso()):
		return LavoriInterfaccia.Esito.ATTESA
	_catalogo_pronto = UtApp.prepara_catalogo(1)
	if not _catalogo_pronto:
		return LavoriInterfaccia.Esito.AVANZATO
	if _stato == "prepara":
		_apri_pronto()
	return LavoriInterfaccia.Esito.FINITO

func _apri() -> void:
	if _stato != "closed":
		return
	if not _catalogo_pronto:
		_stato = "prepara"
		_bottone.disabled = true
		_bottone.text = "Preparazione delle carte…"
		return
	_apri_pronto()


func _apri_pronto() -> void:
	_id_apertura += 1
	var id_locale: int = _id_apertura
	var ut: Dictionary = UtApp.ut
	var q: int = CarteUt.ut_pk_q(_v)
	var nome: String = _nome(_v)
	_stato = "opening"
	imposta_titolo(nome)
	_bottone.visible = false
	_svuota_zona()
	var d: DiscoUt = DiscoUt.new(q, "", _distintivo(CarteUt.ut_pk_role(_v)))
	var palco: Control = Control.new()   # i raggi dietro, il disco sopra: il disco trema, i raggi no
	palco.custom_minimum_size = Vector2(170, 130)
	d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_centro(palco)
	var fermo: bool = Animazioni.ridotto()   # PWA: pkStill, niente carica del disco
	_carte = UltimateTeam.open_pack(ut, UtApp.rng())
	var grado := 0
	for p in _carte:
		grado = maxi(grado, _grado(_rarita_di(p)))
	var durata: float = 0.0 if fermo else float(CARICA[q]) + 0.13 * grado
	_palco = palco
	if not fermo:
		var raggi: RaggiUt = RaggiUt.new(colore_pacchetto(q), 150.0 + 12.0 * float(q))
		raggi.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		palco.add_child(raggi)
		var luce: Tween = create_tween().set_parallel()
		luce.tween_property(raggi, "forza", 1.0, durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		luce.tween_property(raggi, "angolo", PI * (0.5 + 0.1 * float(q)), durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	palco.add_child(d)
	d.custom_minimum_size = palco.custom_minimum_size
	if not fermo:
		# il disco trema sempre di piu' e si gonfia: l'attesa si sente
		d.pivot_offset = d.custom_minimum_size / 2.0
		var tw: Tween = create_tween()
		var passi := 10 + 2 * grado
		for i in passi:
			var forza: float = 0.035 + (0.08 + 0.035 * grado) * float(i) / passi
			tw.tween_property(d, "rotation", -forza if i % 2 == 0 else forza, durata / (passi + 1))
		tw.tween_property(d, "rotation", 0.0, durata / (passi + 1))
		create_tween().tween_property(d, "scale", Vector2(1.3, 1.3), durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var inizio: int = Time.get_ticks_msec()
	if UtApp.salva() != OK:
		errore_archivio(salva_e_continua.bind(UtApp.salva, _scopri))
		return
	var resto: float = durata - float(Time.get_ticks_msec() - inizio) / 1000.0
	if resto > 0.0:
		await get_tree().create_timer(resto).timeout
	if _vivo and _id_apertura == id_locale and _stato == "opening":
		await _lampo(q)
		if _vivo and _id_apertura == id_locale and _stato == "opening":
			_scopri()


## Il lampo bianco dell'apertura (piu' forte nei pacchetti migliori) e, dal quarto in su, la scossa dello schermo.
func _lampo(q: int) -> void:
	if Animazioni.ridotto():
		return
	var l: ColorRect = ColorRect.new()
	l.color = Color(1, 1, 1, 0.9)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	if is_instance_valid(_palco):   # la pioggia di quadratini parte dal disco (sulla schermata: resta anche quando il disco sparisce)
		var s: ScoppioUt = ScoppioUt.new()
		s.position = _palco.get_global_rect().get_center() - get_global_rect().position
		add_child(s)
		s.avvia(colore_pacchetto(q), 18 + 6 * q, 170.0 + 20.0 * float(q))
	var tw: Tween = create_tween()
	tw.tween_property(l, "color:a", 0.0, 0.3 + 0.04 * float(q))
	tw.tween_callback(l.queue_free)
	if q >= 4:
		var sc: Tween = create_tween()
		for i in 6:
			sc.tween_property(self, "position", Vector2(6.0 if i % 2 == 0 else -6.0, 0.0), 0.04)
		sc.tween_property(self, "position", Vector2.ZERO, 0.04)
	await get_tree().create_timer(0.12).timeout


## Il pacchetto è già stato assegnato e salvato. Qui si mostra solo il risultato.
func _presenta(id_locale: int) -> void:
	_stato = "presentazione"
	_bottone.text = "Mostra tutto"
	_bottone.disabled = false
	_bottone.show()
	for i in _carte.size():
		if not _vivo or id_locale != _id_apertura or _stato != "presentazione":
			return
		_svuota_zona()
		imposta_titolo("Giocatore %d di %d" % [i + 1, _carte.size()])
		var centro := CenterContainer.new()
		centro.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_zona.add_child(centro)
		var carta := CartaUt.giocatore(_carte[i], true)
		carta.faccia_giu(CarteUt.ut_pk_q(_v))
		centro.add_child(carta)
		await get_tree().process_frame
		await get_tree().process_frame
		if not _vivo or id_locale != _id_apertura or _stato != "presentazione":
			return
		var rc := carta.rarita
		var grado := _grado(rc)
		carta.pivot_offset = carta.size * 0.5
		for j in [0, 2, 5, 11, 18][grado]:
			if carta.girata:
				break
			carta.rotation = (1 if j % 2 else -1) * (0.009 * grado + 0.003 * j)
			await get_tree().create_timer(0.055).timeout
			if not _vivo or id_locale != _id_apertura or _stato != "presentazione":
				return
		carta.rotation = 0
		carta.gira()
		if rc in ["epi", "leg"]:
			_raggi_carta(carta, rc)
		await get_tree().create_timer(2.15 if rc == "leg" else (1.8 if rc == "epi" else 1.15)).timeout
	if _vivo and id_locale == _id_apertura and _stato == "presentazione":
		_riepilogo()


func _riepilogo() -> void:
	_stato = "open"
	_svuota_zona()
	for r in get_children():
		if r is RaggiUt:
			r.queue_free()
	imposta_titolo("Ecco i tuoi giocatori")
	var scorri := ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_zona.add_child(scorri)
	var fila := GridContainer.new()
	fila.columns = 5
	fila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_theme_constant_override("h_separation", 7)
	fila.add_theme_constant_override("v_separation", 7)
	scorri.add_child(fila)
	for p in _carte:
		var c := CartaUt.giocatore(p)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fila.add_child(c)
	_bottone.show()
	_bottone.disabled = false
	_bottone.text = "Continua" if UtApp.ut.packs.is_empty() else "Prossimo pacchetto (%d)" % UtApp.ut.packs.size()



func _scopri() -> void:
	var id_locale: int = _id_apertura
	_stato = "open"
	_salta = Animazioni.ridotto()   # PWA: reveal-all, le carte si vedono tutte subito
	_zona.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_svuota_zona()
	var primo: Dictionary = _carte[0] if not _carte.is_empty() else {}
	if not primo.is_empty() and not Js.vero(primo.get("eq")) and not primo.has("hk"):
		if _salta:
			_riepilogo()
		else:
			_presenta(id_locale)
		return
	imposta_titolo("Ecco i tuoi accessori" if Js.vero(primo.get("eq")) else ("Ecco i tuoi eroi" if primo.has("hk") else "Ecco i tuoi giocatori"))
	# .ucards: cinque per riga; con tanti giocatori si scorre (il pulsante in fondo resta in vista)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_zona.add_child(scorri)
	var flusso: GridContainer = GridContainer.new()
	flusso.columns = 5
	flusso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flusso.add_theme_constant_override("h_separation", 7)
	flusso.add_theme_constant_override("v_separation", 7)
	scorri.add_child(flusso)
	var q: int = CarteUt.ut_pk_q(_v)
	var carte_ui: Array = []
	for p in _carte:
		var c: CartaUt
		if Js.vero(p.get("eq")):
			c = CartaUt.accessorio(p)
		elif p.has("hk"):
			c = CartaUt.eroe(p)
		else:
			c = CartaUt.giocatore(p)
		c.faccia_giu(q)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flusso.add_child(c)
		carte_ui.append(c)
	var annuncio: Label = TemaPixel.etichetta("", 20, TemaPixel.ACCENT)
	annuncio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	annuncio.visible = false
	_zona.add_child(annuncio)
	var msg: String = str(UtApp.ut.get("eqMsg", ""))
	if msg != "":
		var m: Label = TemaPixel.etichetta(msg, 16, TemaPixel.MUTE)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_zona.add_child(m)
	_bottone.text = "Mostra tutto"
	_bottone.disabled = false
	_bottone.visible = true
	for i in carte_ui.size():
		var rc: String = _rarita_di(_carte[i])
		var grande: bool = rc == "epi" or rc == "leg"
		var ultima: bool = i == carte_ui.size() - 1
		if (carte_ui[i] as CartaUt).girata:
			continue   # l'hai gia' girata toccandola
		if not _salta:
			# prima di una carta grande, e della migliore in fondo, la carta trema: suspense
			await get_tree().create_timer(0.32 if not grande else 0.2).timeout
			if not _vivo or _id_apertura != id_locale or _stato != "open":
				return
			if (grande or ultima) and not _salta and not (carte_ui[i] as CartaUt).girata:
				await _suspense(carte_ui[i], 1.0 if rc == "leg" else (0.6 if grande else 0.35))
		if not _vivo or _id_apertura != id_locale or _stato != "open":
			return
		if (carte_ui[i] as CartaUt).girata:
			continue
		carte_ui[i].gira()
		if grande:
			_raggi_carta(carte_ui[i], rc)
			annuncio.visible = true
			annuncio.text = "Leggenda!" if rc == "leg" else ("Nuovo eroe!" if (_carte[i].has("hk") and Js.vero(_carte[i].get("nw"))) else "Epico!")
			annuncio.pivot_offset = annuncio.size / 2.0
			annuncio.scale = Vector2(0.4, 0.4)
			create_tween().tween_property(annuncio, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _vivo and _id_apertura == id_locale and _stato == "open":
		_bottone.text = ("Prossimo pacchetto (%d)" % (UtApp.ut["packs"] as Array).size()) if not (UtApp.ut["packs"] as Array).is_empty() else "Continua"


## Il colore della luce di un pacchetto: quello del fianco del suo disco (il super pacchetto, bianco e viola, usa il viola).
static func colore_pacchetto(q: int) -> Color:
	return Color(str(DiscoUt.COLORI[clampi(q, 0, 6)][1]))


## Dietro una carta Epica o Leggendaria appena girata i raggi del suo colore si accendono, girano un poco e si spengono (poi si tolgono da soli).
## Sono un figlio della schermata in un punto fisso: se nel frattempo si scorre la lista, restano dove la carta era (durano un secondo e mezzo).
func _raggi_carta(c: CartaUt, rc: String) -> void:
	if Animazioni.ridotto():
		return
	var r: RaggiUt = RaggiUt.new(CartaUt.COLORI_RARITA[rc], 235.0 if rc == "epi" else 310.0)
	r.name = "raggi"
	# sulla schermata, subito sopra lo sfondo e sotto le carte: dentro la lista che scorre sarebbero tagliati al bordo
	r.position = c.get_global_rect().get_center() - get_global_rect().position
	add_child(r)
	move_child(r, 1)
	var tw: Tween = r.create_tween()
	tw.tween_interval(0.28)   # dopo il giro della carta
	tw.tween_property(r, "forza", 1.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "angolo", PI * 0.65, 1.65)
	tw.parallel().tween_property(r, "forza", 0.0, 0.4).set_delay(1.25 if rc == "leg" else 0.95)
	tw.tween_callback(r.queue_free)


## La carta coperta trema per `secondi` prima di girarsi.
func _suspense(c: CartaUt, secondi: float) -> void:
	if Animazioni.ridotto():
		return
	c.pivot_offset = c.size / 2.0
	var tw: Tween = create_tween()
	var giri: int = maxi(2, int(secondi / 0.06))
	for i in giri:
		tw.tween_property(c, "rotation", 0.07 if i % 2 == 0 else -0.07, 0.06)
	tw.tween_property(c, "rotation", 0.0, 0.05)
	await tw.finished


func _avanti() -> void:
	match _stato:
		"presentazione":
			_riepilogo()
		"closed":
			_apri()
		"open":
			if _bottone.text == "Mostra tutto":
				_salta = true
				for c in _zona.find_children("*", "PanelContainer", true, false):
					if c is CartaUt:
						(c as CartaUt).gira()
				_bottone.text = ("Prossimo pacchetto (%d)" % (UtApp.ut["packs"] as Array).size()) if not (UtApp.ut["packs"] as Array).is_empty() else "Continua"
			elif not (UtApp.ut["packs"] as Array).is_empty():
				_chiuso()
			else:
				Navigazione.apri(indietro)
