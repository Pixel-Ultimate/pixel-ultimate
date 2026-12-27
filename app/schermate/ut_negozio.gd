class_name SchermataUtNegozio
extends GuscioSchermata
## Il Negozio di Ultimate Team (PWA: schermata «utShop», 05-ut-negozio.js): i pacchetti si comprano con i gettoni (nel torneo contro il computer e in Real player i prezzi sono diversi: le due squadre hanno gettoni
## separati). Un pacchetto comprato si apre subito.


const RITRATTI_SKIN: Dictionary = {
	"alieno": preload("res://assets/immagini/skin_ut/alieno.png"),
	"drago": preload("res://assets/immagini/skin_ut/drago.png"),
	"robot": preload("res://assets/immagini/skin_ut/robot.png"),
	"scheletro": preload("res://assets/immagini/skin_ut/scheletro.png"),
	"pirata": preload("res://assets/immagini/skin_ut/pirata.png"),
	"astronauta": preload("res://assets/immagini/skin_ut/astronauta.png"),
}


const EQUIPAGGIAMENTO: String = "res://app/schermate/ut_equipaggiamento.tscn"

var _skin: bool = false
var _illimitato: bool = false


func _ready() -> void:
	if not UtApp.caricata():
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	_skin = UltimateTeam.shop_list(UtApp.ut).is_empty()
	costruisci("Negozio", UtApp.casa())
	_carica()


func _carica() -> void:
	if ArchivioUt.aggiorna_cosmetici(UtApp.ut) != OK:
		errore_archivio(_carica, true, func() -> void: Navigazione.apri(UtApp.casa()))
		return
	_mostra()
	_verifica_amministratore()


func _verifica_amministratore() -> void:
	if not UtAmministrazione.disponibile():
		return
	_illimitato = await UtAmministrazione.new(UtApp.online).verifica_negozio()
	if _illimitato and is_inside_tree() and not is_queued_for_deletion():
		_mostra()


func _mostra() -> void:
	svuota()
	var ut: Dictionary = UtApp.ut
	var e: Dictionary = ut["eq"]
	var menu := HBoxContainer.new()
	corpo.add_child(menu)
	var pacchetti: Array = UltimateTeam.shop_list(ut)
	for titolo in (["Skin"] if pacchetti.is_empty() else ["Pacchetti", "Skin"]):
		var scheda_skin: bool = titolo == "Skin"
		var tasto: Button = TemaPixel.pulsante(titolo, "acceso" if scheda_skin == _skin else "sec")
		tasto.pressed.connect(func() -> void:
			_skin = scheda_skin
			_mostra())
		tasto.custom_minimum_size.x = 125
		menu.add_child(tasto)
	var saldo := TemaPixel.etichetta("%s %s   ◆ %s" % [TraduzioneGioco.MONETA, "∞" if _illimitato else str(int(ut["coins"])), "∞" if _illimitato else str(int(e["gemme"]))], 20, TemaPixel.ACCENT)
	saldo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saldo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	menu.add_child(saldo)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scorri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(scorri)
	if _skin:
		_mostra_skin(scorri, e)
		return
	var catalogo := VBoxContainer.new()
	catalogo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalogo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.add_child(catalogo)
	for gruppo in [pacchetti.slice(0, 2), pacchetti.slice(2)]:
		var fila := HBoxContainer.new()
		fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fila.add_theme_constant_override("separation", 8)
		catalogo.add_child(fila)
		for it in gruppo:
			fila.add_child(_pacchetto(ut, it))


const VETRINA := {
	"std": ["Standard", "5 giocatori di tutti i ruoli", "#aaceff"],
	"oro": ["Oro", "5 giocatori · Almeno un Raro", "#ffd23f"],
	"han": ["Handler", "3 Handler", "#42d3bf"],
	"cut": ["Cutter", "3 Cutter", "#ffaf42"],
	"eq": ["Equipaggiamento", "2 accessori diversi", "#ca9bff"]
}


func _pacchetto(ut: Dictionary, it: Dictionary) -> Control:
	var dati: Array = VETRINA[it.k]
	var tinta := Color(dati[2])
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color("#223853"), tinta, 2, Vector2(7, 5)))
	var v := VBoxContainer.new()
	p.add_child(v)
	var top := HBoxContainer.new()
	top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(top)
	var disco := DiscoUt.new(int(it.q), str(it.cards), str(it.role))
	disco.custom_minimum_size = Vector2(106 if it.k in ["std", "oro"] else 72, 54)
	disco.tooltip_text = it.d
	top.add_child(disco)
	var info := VBoxContainer.new()
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	for j in 2:
		var l := TemaPixel.etichetta(dati[j], 18 if j == 0 else 13, tinta if j == 0 else RiquadriCasa.PICCOLA)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_constant_override("line_spacing", -4)
		info.add_child(l)
	var c: int = UltimateTeam.prezzo_pacchetto(ut, it)
	var b: Button = TemaPixel.pulsante("Compra · %s %s" % ["∞" if _illimitato else str(c), TraduzioneGioco.MONETA], "go")
	b.name = "compra_%s" % it["k"]
	b.add_theme_font_size_override("font_size", 16)
	b.disabled = not _illimitato and int(ut["coins"]) < c
	var acquista: Callable = func() -> void:
		if Navigazione.sta_aprendo("res://app/schermate/ut_pacchetto.tscn"):
			return
		if UltimateTeam.compra(ut, it["k"], _illimitato):
			salva_e_continua(UtApp.salva, func() -> void:
				UtPacchetto.indietro = "res://app/schermate/ut_negozio.tscn"
				Navigazione.apri("res://app/schermate/ut_pacchetto.tscn"))
	b.pressed.connect(func() -> void:
		if not _illimitato and c > 0 and c * 2 >= int(ut["coins"]):
			conferma("Conferma", b.text, "Conferma", false, acquista)
		else:
			acquista.call())
	v.add_child(b)
	return p


func _mostra_skin(scorri: ScrollContainer, e: Dictionary) -> void:
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(col)
	var carte: HFlowContainer = HFlowContainer.new()
	carte.add_theme_constant_override("h_separation", 8)
	carte.add_theme_constant_override("v_separation", 8)
	col.add_child(carte)
	if Js.vero(PremiApp.stato().get("tifoso")) and not e["skin_own"].has(EquipaggiamentoUt.SKIN_TIFOSO):
		e["skin_own"].append(EquipaggiamentoUt.SKIN_TIFOSO)
	for id in EquipaggiamentoUt.SKIN:
		if id == EquipaggiamentoUt.SKIN_TIFOSO and not e["skin_own"].has(id):
			continue
		var voce: Array = EquipaggiamentoUt.SKIN[id]
		var posseduta: bool = id == "blu" or e["skin_own"].has(id)
		var indossata: bool = id == e["skin"]
		var prezzo: String = "◆ ∞" if _illimitato else "◆ %d" % int(voce[1])
		var testo: String = ("Personalizza" if id == "colori" else ("Indossata" if indossata else "Indossa")) if posseduta else prezzo
		var carta: PanelContainer = PanelContainer.new()
		carta.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, TemaPixel.BORDO, 2, Vector2(8, 6)))
		var interno: VBoxContainer = VBoxContainer.new()
		carta.add_child(interno)
		carte.add_child(carta)
		var nome: Label = TemaPixel.etichetta(str(voce[0]), 17, TemaPixel.INK)
		nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		interno.add_child(nome)
		var stato: Dictionary = {"skin": id, "kit": e["kit"]}
		interno.add_child(_anteprima(stato, false, Vector2(86, 90)))
		var bottone: Button = TemaPixel.pulsante(testo, "acceso" if indossata else "sec")
		bottone.name = "skin_%s" % id
		bottone.disabled = indossata and id != "colori"
		bottone.pressed.connect(func() -> void:
			var scegli: Callable = func() -> void:
				if EquipaggiamentoUt.scegli_skin(e, id, _illimitato):
					salva_e_continua(UtApp.salva, Navigazione.apri.bind(EQUIPAGGIAMENTO) if id == "colori" else _mostra)
			if posseduta:
				scegli.call()
			else:
				_mostra_anteprima(stato, str(voce[0]), prezzo, _illimitato or int(e["gemme"]) >= int(voce[1]), scegli))
		interno.add_child(bottone)


func _anteprima(stato: Dictionary, tuffo: bool, misura: Vector2) -> ManichinoUt:
	var modello: ManichinoUt = ManichinoUt.new()
	modello.custom_minimum_size = misura
	modello.divisa_campo = Stadio.divisa_ut(stato)
	modello.sul_campo = true
	modello.in_tuffo = tuffo
	if not tuffo:
		modello.ritratto_skin = RITRATTI_SKIN.get(stato["skin"])
	return modello


func _mostra_anteprima(stato: Dictionary, titolo: String, prezzo: String, acquistabile: bool, scegli: Callable) -> void:
	var pose: HBoxContainer = HBoxContainer.new()
	pose.name = "anteprima_campo"
	pose.add_theme_constant_override("separation", 8)
	for tuffo: bool in [false, true]:
		var col: VBoxContainer = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pose.add_child(col)
		col.add_child(TemaPixel.etichetta("In tuffo" if tuffo else "In piedi", 15, TemaPixel.MUTE))
		col.add_child(_anteprima(stato, tuffo, Vector2(120, 110)))
	if acquistabile:
		conferma(titolo, prezzo, "Conferma", false, scegli, [pose])
	else:
		var col: VBoxContainer = finestra(titolo, prezzo)
		col.add_child(pose)
		col.add_child(TemaPixel.etichetta("Gemme insufficienti.", 16, TemaPixel.MUTE))
		var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
		chiudi.pressed.connect(chiudi_finestra)
		col.add_child(chiudi)
