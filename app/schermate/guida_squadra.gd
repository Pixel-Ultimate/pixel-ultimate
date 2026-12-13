class_name SchermataGuidaSquadra
extends GuscioSchermata
## La pagina «Morale e affiatamento», con il tasto «?» sotto la barra dell'affiatamento: solo cio' che serve per decidere (scelte dell'app, docs/DIFFERENZE-NOTE.md).
## I casi particolari (scuse, litigi, foto finte) li spiegano gli avvisi quando capitano. I numeri rimasti sono quelli del codice (Litigi, MoralePartita): se cambiano, si cambiano qui.

const SEZIONI: Array = [
	["Morale", [
		"Sale con le vittorie e le scelte giuste negli eventi; scende con le sconfitte e le scelte sbagliate.",
		"Cambia anche durante la partita: ogni punto lo sposta, un break pesa il doppio.",
		"Alto: allenamenti più efficaci e meno richieste di aumento. Basso: la squadra rende meno in campo.",
	]],
	["Affiatamento", [
		"Sale con l’allenamento di squadra «Tattica» e un poco a ogni partita; scende quando arrivano o partono giocatori.",
		"In partita aiuta la forma della squadra, insieme al morale.",
		"Sotto 50 due giocatori possono litigare: più è basso, più il litigio pesa e costa.",
		"Nei litigi seri puoi intervenire dalla Posta: un colloquio con i due, o la mediazione del club se il litigio è gravissimo, rende più probabile la pace, mai sicura.",
		"Più alta è la difficoltà, più l’affiatamento sale piano e scende in fretta.",
	]],
]


func _ready() -> void:
	var testi: VBoxContainer = costruisci_finestra("Morale e affiatamento", "res://app/schermate/carriera_home.tscn")
	var introduzione: Label = TemaPixel.etichetta("Come funzionano nella carriera.", 17, TemaPixel.MUTE)
	testi.add_child(introduzione)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.add_theme_constant_override("separation", 3)
	scorri.add_child(colonna)
	for sezione: Array in SEZIONI:
		colonna.add_child(_titolo_sezione(str(sezione[0])))
		for riga: String in sezione[1]:
			var rientro: MarginContainer = MarginContainer.new()
			rientro.add_theme_constant_override("margin_left", 14)
			var l: Label = TemaPixel.etichetta("• " + Traduttore.tr_testo(riga), 17, Color("#c4d0e2"))
			l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rientro.add_child(l)
			colonna.add_child(rientro)
		var spazio: Control = Control.new()
		spazio.custom_minimum_size = Vector2(0, 8)
		colonna.add_child(spazio)


## Il titolo di una sezione: una fascia scura con la barra dorata a sinistra, cosi' si distingue dal testo sotto.
func _titolo_sezione(testo: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var stile: StyleBoxFlat = StyleBoxFlat.new()
	stile.bg_color = Color("#1a2640")
	stile.border_color = TemaPixel.ACCENT
	stile.border_width_left = 6
	stile.content_margin_left = 12
	stile.content_margin_right = 10
	stile.content_margin_top = 3
	stile.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", stile)
	var l: Label = TemaPixel.etichetta(testo, 25, TemaPixel.ACCENT, true)
	p.add_child(l)
	return p
