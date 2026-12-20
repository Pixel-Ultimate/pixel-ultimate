class_name SchermataInformativa
extends GuscioSchermata
## «Privacy e regole»: che dati usa il gioco, le regole per il nome della squadra online, come si cancellano i dati. Si apre da Impostazioni › Privacy.
## Serve a Google Play (informativa raggiungibile anche dentro l'app) e vale anche senza internet: il testo e' qui, la pagina sul sito (Legale.URL_PRIVACY) e' la versione completa.
## Il testo di partenza della pagina web e' in docs/google-play/informativa-privacy.md: se cambia uno, cambia anche l'altro.

## Dove porta «Chiudi».
static var torna_a: String = "res://app/schermate/impostazioni.tscn"

const SEZIONI: Array = [
	["I tuoi dati", [
		"Carriera, partite e collezioni restano sul tuo dispositivo e funzionano anche senza internet.",
		"Non servono account, email o password. Il gioco non chiede e non raccoglie nome vero, email, telefono, posizione, contatti, foto o dati di pagamento.",
		"Solo se giochi online: il nome della squadra che scegli, la rosa, i punti e le partite vinte e perse, insieme a un identificativo anonimo creato da Firebase (un servizio di Google).",
		"Le statistiche facoltative sono spente. Se le accendi in Impostazioni › Privacy, il gioco invia conteggi giornalieri senza nomi, con un codice tecnico separato dal profilo; spegnendole si cancella quello che non è ancora partito.",
	]],
	["Cosa non c'è", [
		"Nessuna pubblicità e nessun acquisto con denaro vero. Monete, gettoni e pacchetti si ottengono solo giocando.",
		"I dati non si vendono e non si cedono a nessuno. Sono conservati in un database in Europa; Google, che fornisce il servizio, tratta anche i dati tecnici di connessione come l'indirizzo IP.",
	]],
	["Regole per il nome online", [
		"Il nome della squadra lo vedono tutti i giocatori nella classifica e nelle sfide: scegline uno rispettoso.",
		"Non sono ammessi nomi offensivi, volgari o discriminatori, né nomi di persone reali usati per prenderle in giro, né indirizzi web, email o numeri di telefono.",
		"Non si può usare il nome del gioco o di chi lo gestisce, né fingersi qualcun altro.",
		"In Classifica tocca un giocatore per segnalarne il nome a chi gestisce il gioco, o per nasconderlo: un giocatore nascosto sparisce dalla classifica e non sarà più il tuo avversario.",
		"Chi gestisce il gioco può togliere una squadra dalla classifica e bloccarne l'accesso quando le regole non sono rispettate.",
	]],
	["Cancellare i dati", [
		"In Impostazioni › Privacy, «Elimina profilo online» chiede due conferme, scollega subito il profilo e blocca l'accesso.",
		"La cancellazione definitiva dal server (profilo, rose online, classifiche e premi) si completa entro 30 giorni. Carriera e collezioni locali restano sul dispositivo: si tolgono disinstallando il gioco.",
		"Senza aprire il gioco puoi chiedere la cancellazione anche dalla pagina web qui sotto.",
	]],
]


func _ready() -> void:
	var testi: VBoxContainer = costruisci_finestra("Privacy e regole", torna_a)
	testi.add_child(TemaPixel.etichetta("Come usa i tuoi dati Pixel Ultimate.", 17, TemaPixel.MUTE))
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
	_pagine(colonna)


## Gli indirizzi del sito: l'informativa completa, la richiesta di cancellazione e l'assistenza. Se il telefono non riesce ad aprirli il testo qui sopra resta quello che vale.
func _pagine(colonna: VBoxContainer) -> void:
	var riga: HFlowContainer = HFlowContainer.new()
	riga.add_theme_constant_override("h_separation", 8)
	riga.add_theme_constant_override("v_separation", 8)
	var informativa: Button = TemaPixel.pulsante("Informativa completa sul sito", "sec")
	informativa.name = "apri_informativa"
	informativa.pressed.connect(_apri.bind(Legale.URL_PRIVACY))
	riga.add_child(informativa)
	var cancellazione: Button = TemaPixel.pulsante("Chiedi la cancellazione sul sito", "sec")
	cancellazione.name = "apri_cancellazione"
	cancellazione.pressed.connect(_apri.bind(Legale.URL_CANCELLAZIONE))
	riga.add_child(cancellazione)
	var assistenza: Button = TemaPixel.pulsante("Assistenza sul sito", "sec")   # la pagina di supporto chiesta dagli store: domande, problemi, contatto
	assistenza.name = "apri_assistenza"
	assistenza.pressed.connect(_apri.bind(Legale.URL_SUPPORTO))
	riga.add_child(assistenza)
	colonna.add_child(riga)


func _apri(url: String) -> void:
	if not Legale.apri(url):
		var col: VBoxContainer = finestra("Non riesco ad aprire la pagina", "Il telefono non ha aperto il browser. Riprova più tardi: il testo di questa schermata è quello che vale.")
		var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
		chiudi.pressed.connect(chiudi_finestra)
		col.add_child(chiudi)


## Il titolo di una sezione: la stessa fascia scura con la barra dorata della pagina «Morale e affiatamento».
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
	var l: Label = TemaPixel.etichetta(testo, 20, TemaPixel.ACCENT, true)   # piu' piccolo che nella Guida: «Regole per il nome online» deve stare anche a 667 px, in tedesco compreso
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p
