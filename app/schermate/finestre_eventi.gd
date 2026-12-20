class_name FinestreEventi
extends RefCounted
## I pezzi delle finestre che interrompono la carriera: imprevisti, sponsor, esonero e conferenza stampa (PWA: #evt, #fired, #press).
## Qui si disegna soltanto: che cosa succede a una scelta lo decidono le schermate.

const OCCHIELLO: Color = Color("#ffb347")
const LARGA: float = 560.0   # PWA: .panel style="max-width:560px"


## Il riquadro con l'occhiello arancione, il titolo a pixel e il testo; torna la colonna dove mettere le scelte (PWA: #evt, #fired).
static func apri(guscio: GuscioSchermata, occhiello: String, titolo: String, testo: String) -> VBoxContainer:
	var col: VBoxContainer = guscio.finestra("", "", minf(LARGA - 28.0, guscio.get_viewport_rect().size.x - 60.0))
	var testa: VBoxContainer = VBoxContainer.new()
	testa.add_theme_constant_override("separation", 4)
	col.add_child(testa)
	var o: Label = TemaPixel.etichetta(occhiello, 15, OCCHIELLO)
	o.uppercase = true
	testa.add_child(o)
	var t: Label = TemaPixel.titolo(titolo, 17)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testa.add_child(t)
	var p: Label = TemaPixel.etichetta(testo, 17, TemaPixel.MUTE)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	testa.add_child(p)
	return col


## Una scelta (.pcol .go / .sec): la prima e' quella gialla.
static func scelta(testo: String, prima: bool) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "go" if prima else "sec")
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size.y = 42.0
	b.add_theme_font_size_override("font_size", 23 if prima else 20)
	return b


## La scelta dello sponsor: il suo cartellone sopra le condizioni del contratto (PWA: o[3] di EVT.spons).
static func scelta_sponsor(offerta: Dictionary, prima: bool) -> SchedaScelta:
	var dentro: VBoxContainer = VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 2)
	var b: SchedaScelta = SchedaScelta.new(dentro, "", Vector2(8, 4))
	b.name = "sponsor_%s" % offerta["k"]
	if prima:
		TemaPixel.stile_pulsante(b, "go")
	var striscia: Control = PezziClub.striscia_sponsor(str(offerta["name"]))
	striscia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dentro.add_child(striscia)
	var riga: HFlowContainer = HFlowContainer.new()   # a pezzi, come i nodi di testo della web: cosi' ogni parte trova la sua traduzione
	riga.alignment = FlowContainer.ALIGNMENT_CENTER
	riga.add_theme_constant_override("h_separation", 5)
	riga.add_theme_constant_override("v_separation", -2)
	dentro.add_child(riga)
	var colore: Color = TemaPixel.ACCENT_INK if prima else TemaPixel.INK
	var obiettivo: Dictionary = offerta["obj"]
	var pezzi: Array = [str(Sponsor.SP_KIND[offerta["k"]]["n"]), "· %d a partita, bonus %d crediti" % [int(offerta["fix"]), int(obiettivo["reward"])], "per %s" % Sponsor.lc1(obiettivo["txt"])]
	if obiettivo.get("titleReward"):
		pezzi.append("e %d crediti per il titolo" % int(obiettivo["titleReward"]))
	for i in pezzi.size():
		var pezzo: Label = TemaPixel.etichetta(pezzi[i], 21 if i == 0 else 18, colore)
		pezzo.autowrap_mode = TextServer.AUTOWRAP_OFF
		pezzo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(pezzo)
	_lascia_passare(dentro)
	return b


## Il club offerto dopo l'esonero: stemma, nome e, sotto, lega e forza (PWA: .tn e .tcity in openFired).
static func scelta_club(club: String, sotto: String) -> SchedaScelta:
	var dentro: HBoxContainer = HBoxContainer.new()
	dentro.alignment = BoxContainer.ALIGNMENT_CENTER
	dentro.add_theme_constant_override("separation", 8)
	var b: SchedaScelta = SchedaScelta.new(dentro, "", Vector2(8, 6), 48.0)
	dentro.add_child(StemmaClub.new(club, 22))
	var testi: VBoxContainer = VBoxContainer.new()
	testi.add_theme_constant_override("separation", -2)
	dentro.add_child(testi)
	var nome: Label = TemaPixel.etichetta(club, 20)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	nome.autowrap_mode = TextServer.AUTOWRAP_OFF
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testi.add_child(nome)
	var s: Label = TemaPixel.etichetta(sotto, 14, TemaPixel.MUTE)
	s.autowrap_mode = TextServer.AUTOWRAP_OFF
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	testi.add_child(s)
	_lascia_passare(dentro)
	return b


## Una risposta alla conferenza stampa: l'etichetta piccola sopra la frase (PWA: .pro).
static func risposta(etichetta: String, frase: String) -> SchedaScelta:
	var dentro: VBoxContainer = VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 1)
	var b: SchedaScelta = SchedaScelta.new(dentro, "", Vector2(10, 5), 40.0)
	var piccola: Label = TemaPixel.etichetta(etichetta, 6, TemaPixel.ACCENT, true)
	piccola.uppercase = true
	dentro.add_child(piccola)
	b.riga(frase, 18)
	_lascia_passare(dentro)
	return b


## L'esito di un imprevisto, nel riquadro dal bordo verde (PWA: .res).
static func esito(testo: String) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(0, 0, 0, 0), Color("#4fe58f"), 2, Vector2(8, 6)))
	var l: Label = TemaPixel.etichetta(testo, 18, Color("#eafff2"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p


## Il contenuto di un pulsante non deve prendersi il tocco al posto suo.
static func _lascia_passare(nodo: Node) -> void:
	if nodo is Control:
		(nodo as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for figlio in nodo.get_children():
		_lascia_passare(figlio)


## La stessa intestazione identifica tutte le fasi in Posta e nella finestra.
static func fase_lite(fase: String, numero: int) -> String:
	return Traduttore.tr_testo(fase) + ("  #%d" % numero if numero > 0 else "")


static func riepilogo_lite(d: Dictionary) -> VBoxContainer:
	var col: VBoxContainer = VBoxContainer.new()
	var vendita: bool = d["motivo"] == "Cessione forzata"
	var titolo: String = Traduttore.tr_testo(d["motivo"])
	if d["via"] != "":
		titolo += " · " + str(d["via"])
	col.add_child(RapportoGiocatore.riga(titolo, TemaPixel.BAD_TESTO if vendita else TemaPixel.GOOD, 20))
	if vendita:
		col.add_child(RapportoGiocatore.riga("Incasso a metà valore: +%d crediti" % int(d["incasso"]), TemaPixel.GOOD, 17))
	if vendita or d["motivo"] == "Incontro organizzato dal club":
		col.add_child(RapportoGiocatore.riga("Intervento automatico gratuito", TemaPixel.GOOD, 17))
	var costo: int = int(d["spesa"])
	var spesa: String = "Nessuna spesa per interventi" if costo == 0 else "Interventi pagati: −%d crediti" % costo
	if d["parziale"]:
		spesa = "Spese registrate: %d crediti. Totale precedente non disponibile." % costo
	if costo > 0 or d["parziale"] or (not vendita and d["motivo"] != "Incontro organizzato dal club"):
		col.add_child(RapportoGiocatore.riga(spesa, TemaPixel.INK, 17))
	col.add_child(RapportoGiocatore.riga("Penalità in campo terminata.", TemaPixel.MUTE, 16))
	return col
