class_name SchermataUtEroi
extends GuscioSchermata
## Guida al draft. La consultazione non modifica gli eroi scelti in partita.

const BASE := {
	"lupo": "Scatto e velocità per i tagli profondi.",
	"giraffa": "Raggiungi dischi più lontani e hai +6 nei duelli.",
	"polpo": "Intercetti più ampi e handblock più efficaci.",
	"tele": "Regia e precisione nei passaggi.",
	"clone": "Agilità e velocità nello smarcamento.",
	"ghiaccio": "Visione di gioco e marcatura.",
	"mietitore": "Resistenza e pressione difensiva.",
	"vento": "Specialista dei lanci lunghi.",
	"tempo": "Visione di gioco e costruzione dell’azione."
}
const EFFETTO := {
	"lupo": "Corri più veloce, scatti più forte e salti più in alto.",
	"giraffa": "Puoi prendere dischi ancora più lontani. Il bonus nei duelli sale a +18.",
	"polpo": "Potenzi il prossimo handblock o tuffo. La portata laterale passa da ×1,4 a ×2,4.",
	"tele": "Il disco rallenta del 18%. Guidalo col dito durante il volo.",
	"clone": "Una copia corre in campo per attirare la marcatura. Non può ricevere il disco.",
	"ghiaccio": "Rallenti gli avversari entro 12 m. Il gelo svanisce in 4 s.",
	"mietitore": "Il Marchio toglie subito 15 punti di stamina a ogni avversario in campo.",
	"vento": "Il vento favorisce i lanci della tua squadra e ostacola quelli avversari.",
	"tempo": "Blocchi un avversario casuale per 2,5 s a ogni livello."
}
const COMBO := {
	"lupo+polpo": "Entrambi diventano Chimere fino alla meta. Guadagnano scatto, salto e portata negli intercetti.",
	"giraffa+tempo": "Il disco della tua squadra rallenta del 35%. La Giraffa ha più tempo per raggiungerlo.",
	"ghiaccio+tempo": "L’onda raggiunge 18 m e il gelo dura 8 s.",
	"polpo+tempo": "Il Polpo si allunga di più e i cerchi di handblock e tuffo rallentano.",
	"giraffa+tele": "Il disco curva verso la Giraffa, che arriva più in alto e sbaglia meno prese.",
	"polpo+tele": "Il Polpo attira il disco avversario entro 5 m e può rilanciarlo subito dopo l’intercetto.",
	"tele+vento": "Il disco guidato può curvare più rapidamente e volare fino a 15 m più lontano."
}
var _combo := false
var _primo := ""
var _tasto := TemaPixel.pulsante("Combo", "sec")
var _info := TemaPixel.etichetta("", 17)
var _carte := {}


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("hm")):
		_tasto.free()
		_info.free()
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	costruisci("I tuoi eroi", "res://app/schermate/ut_real.tscn")
	_tasto.name = "combo"
	_tasto.custom_minimum_size.x = 120
	_tasto.pressed.connect(_modalita)
	in_testata(_tasto)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(_info)
	var scorri := ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var griglia := GridContainer.new()
	griglia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	griglia.size_flags_vertical = Control.SIZE_EXPAND_FILL
	griglia.add_theme_constant_override("h_separation", 8)
	griglia.add_theme_constant_override("v_separation", 7)
	scorri.add_child(griglia)
	scorri.resized.connect(func(): griglia.columns = clampi(int(scorri.size.x / 218), 1, 3))
	for k in Superpoteri.HERO_K:
		var riga := HBoxContainer.new()
		var carta := SchedaScelta.new(riga, "", Vector2(9, 5), 78)
		carta.name = "eroe_" + k
		carta.size_flags_vertical = Control.SIZE_EXPAND_FILL
		carta.pressed.connect(_tocca.bind(k))
		griglia.add_child(carta)
		_carte[k] = carta
		riga.add_child(IconaEroe.new(k, Vector2(40, 32)))
		var testi := VBoxContainer.new()
		testi.alignment = BoxContainer.ALIGNMENT_CENTER
		testi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		testi.add_theme_constant_override("separation", 1)
		riga.add_child(testi)
		testi.add_child(_testo(_nome(k), 17, TemaPixel.ACCENT))
		testi.add_child(_testo(BASE[k], 16, TemaPixel.INK))
		for c in riga.find_children("*", "Control", true, false):
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aggiorna()


func _testo(t: String, dim: int, colore: Color) -> Label:
	var l := TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_constant_override("line_spacing", -3)
	return l


func _nome(k: String) -> String:
	return Traduttore.tr_testo(Superpoteri.HERO[k].n)


func _modalita() -> void:
	_combo = not _combo
	_primo = ""
	_aggiorna()


func _aggiorna() -> void:
	_tasto.text = "Esci da Combo" if _combo else "Combo"
	_info.text = "Tocca un eroe per vedere carica, abilità e livelli del draft."
	if _combo:
		_info.text = "Scegli il primo eroe." if _primo == "" else "%s + …   Scegli un secondo eroe. In verde le combo disponibili." % _nome(_primo)
	for k in _carte:
		var valido := _primo != "" and Superpoteri.combo_draft(Superpoteri.chiave_coppia(_primo, k))
		var bordo := TemaPixel.ACCENT if k == _primo else (TemaPixel.GOOD if valido else TemaPixel.LINE)
		for stato in ["normal", "hover", "pressed"]:
			_carte[k].add_theme_stylebox_override(stato, TemaPixel.riquadro(TemaPixel.CHIP if k == _primo or stato != "normal" else TemaPixel.PANEL, bordo, 2))


func _tocca(k: String) -> void:
	if not _combo:
		_dettaglio(k)
	elif _primo == "" or _primo == k:
		_primo = "" if _primo == k else k
		_aggiorna()
	else:
		var ck := Superpoteri.chiave_coppia(_primo, k)
		var valida := Superpoteri.combo_draft(ck)
		var titolo := "Nessuna combo"
		if valida:
			titolo = "Chimere" if ck == "lupo+polpo" else str(Superpoteri.HERO_COMBO[ck].n)
		var col := finestra(titolo, "", 480)
		var coppia := HBoxContainer.new()
		coppia.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_child(coppia)
		for id in [_primo, k]:
			if id == k:
				coppia.add_child(TemaPixel.etichetta(" + ", 24, TemaPixel.ACCENT))
			coppia.add_child(IconaEroe.new(id, Vector2(50, 40)))
		col.add_child(_testo(_nome(_primo) + " + " + _nome(k), 19, TemaPixel.INK))
		if valida:
			_blocco(col, "Come attivarla", "Carica entrambi, poi tocca il pulsante di uno dei due in partita.", TemaPixel.ACCENT)
			var effetto: String = COMBO.get(ck, Superpoteri.HERO_COMBO[ck].txt)
			_blocco(col, "Effetto", effetto.left(1).to_upper() + effetto.substr(1), TemaPixel.GOOD)
		else:
			col.add_child(_testo("Questi due eroi non hanno un effetto combinato nel draft.", 17, TemaPixel.MUTE))
		_chiudi(col, "Cambia il secondo eroe")


func _blocco(col: VBoxContainer, voce: String, testo: String, colore: Color) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	col.add_child(box)
	box.add_child(_testo(voce, 16, colore))
	box.add_child(_testo(testo, 17, TemaPixel.INK))


func _dettaglio(k: String) -> void:
	var col := finestra(_nome(k), "", 530)
	_blocco(col, "Base", BASE[k], TemaPixel.INTESTAZIONE)
	var azione: String = DraftEroi.ABILITA[k].get_slice(".", 0) + "."
	_blocco(col, "Per caricare", azione, TemaPixel.ACCENT)
	_blocco(col, "Abilità attivabile", EFFETTO[k], TemaPixel.GOOD)
	col.add_theme_constant_override("separation", 4)
	var livelli := GridContainer.new()
	livelli.columns = 4
	livelli.add_theme_constant_override("v_separation", 0)
	var guida := "All’attivazione ottieni questi bonus per la durata indicata."
	if k == "giraffa":
		guida = "Salto e presa aumentano subito, fino alla prossima presa alta o in salto."
	elif k == "polpo":
		guida = "Difesa e tuffo aumentano subito, fino al prossimo handblock o tuffo."
	elif k == "tempo":
		guida = "Visione e lancio aumentano subito e restano potenziati anche dopo il blocco."
	col.add_child(_testo(guida, 16, TemaPixel.INTESTAZIONE))
	col.add_child(livelli)
	var celle := ["Statistiche"]
	for lv in range(1, DraftEroi.LV_MAX + 1):
		celle.append("Lv. %d" % lv)
	for sk in Superpoteri.BONUS_DRAFT[k]:
		celle.append(Overall.LBL[sk])
		for lv in range(1, DraftEroi.LV_MAX + 1):
			celle.append("+%d" % Superpoteri.bonus_draft(k, lv)[sk])
	celle.append("Durata bonus")
	for lv in range(1, DraftEroi.LV_MAX + 1):
		celle.append("1 uso" if k in ["polpo", "giraffa"] else str(Superpoteri.durata_livello(k, lv)).replace(".", ",") + " s")
	for i in celle.size():
		var l := TemaPixel.etichetta(celle[i], 16, TemaPixel.ACCENT if i < 4 else TemaPixel.INK)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if i % 4 == 0 else HORIZONTAL_ALIGNMENT_CENTER
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		livelli.add_child(l)
	_chiudi(col, "Chiudi")


func _chiudi(col: VBoxContainer, etichetta: String) -> void:
	var b := TemaPixel.pulsante(etichetta, "sec")
	b.pressed.connect(chiudi_finestra)
	col.add_child(b)
