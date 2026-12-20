class_name SchermataCrediti
extends GuscioSchermata
## «Autori e licenze»: chi ha fatto cosa e con quali licenze entrano nel gioco il motore, i caratteri e lo stemma Tsunami. Si apre da Impostazioni › Privacy.
## Non e' la schermata dei Riconoscimenti (i premi di chi gioca). Le licenze che chiedono di essere mostrate (SIL OFL dei caratteri, CC BY-SA dello stemma,
## MIT e componenti di Godot) si leggono anche senza internet: i testi sono nel pacchetto (include_filter dell'esportazione) o nel motore.
## L'inventario completo dei diritti, con cio' che resta da autorizzare, e' in docs/LICENZE-E-ATTRIBUZIONI.md.

## Dove porta «Chiudi».
static var torna_a: String = "res://app/schermate/impostazioni.tscn"

const CARATTERI: Array = [
	["Press Start 2P", "res://assets/fonti/OFL-press_start_2p.txt"],
	["Jersey 10", "res://assets/fonti/OFL-jersey10.txt"],
	["Tiny5", "res://assets/fonti/OFL-tiny5.txt"],
]
const URL_TSUNAMI: String = "https://commons.wikimedia.org/wiki/File:Logo_tsunami.png"
const URL_CC_BY_SA: String = "https://creativecommons.org/licenses/by-sa/4.0/"

const SEZIONI: Array = [
	["Pixel Ultimate", [
		"Gioco di Ultimate Frisbee a pixel. Grafica a pixel, musiche ed effetti sono prodotti con gli strumenti del progetto.",
		"Nomi, squadre e marchi reali appartengono ai rispettivi titolari. Gli stemmi sono reinterpretazioni semplificate fatte per il gioco.",
	]],
	["Stemma Tsunami", [
		"Adattamento da «Logo_tsunami.png» di Régis Brouard, da Wikimedia Commons, con licenza CC BY-SA 4.0.",
		"Modifiche: tolti il testo e gli anelli, semplificati l'onda e il giocatore, ridisegnato a pixel. L'adattamento ha la stessa licenza; gli altri stemmi non la condividono.",
	]],
	["Motore", [
		"Godot Engine, © 2014-oggi i collaboratori di Godot Engine, © 2007-2014 Juan Linietsky e Ariel Manzur, con licenza MIT.",
	]],
	["Caratteri", [
		"Press Start 2P, © The Press Start 2P Project Authors. Jersey 10, © The Soft Type Project Authors. Tiny5, © The Tiny5 Project Authors.",
		"Tutti con licenza SIL Open Font License 1.1.",
	]],
]


func _ready() -> void:
	var testi: VBoxContainer = costruisci_finestra("Autori e licenze", torna_a)
	testi.add_child(TemaPixel.etichetta("Chi c'è dietro il gioco e con quali licenze.", 17, TemaPixel.MUTE))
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
	_pulsanti(colonna)


func _pulsanti(colonna: VBoxContainer) -> void:
	var riga: HFlowContainer = HFlowContainer.new()
	riga.add_theme_constant_override("h_separation", 8)
	riga.add_theme_constant_override("v_separation", 8)
	var voci: Array = [
		["licenza_tsunami", "Licenza CC BY-SA 4.0", _apri.bind(URL_CC_BY_SA)],
		["fonte_tsunami", "Stemma originale", _apri.bind(URL_TSUNAMI)],
		["licenza_caratteri", "Licenza dei caratteri", _mostra.bind("Licenza dei caratteri", testo_licenza_caratteri())],
		["licenza_motore", "Licenza di Godot", _mostra.bind("Licenza di Godot", testo_licenza_motore())],
	]
	for v: Array in voci:
		var b: Button = TemaPixel.pulsante(str(v[1]), "sec")
		b.name = str(v[0])
		b.pressed.connect(v[2])
		riga.add_child(b)
	colonna.add_child(riga)


## I testi OFL dei tre caratteri, uno dopo l'altro (sono nel pacchetto: assets/fonti/OFL-*.txt).
static func testo_licenza_caratteri() -> String:
	var out: Array[String] = []
	for c: Array in CARATTERI:
		var testo: String = FileAccess.get_file_as_string(str(c[1]))
		out.append("%s\n\n%s" % [c[0], testo if testo != "" else "(testo della licenza non disponibile)"])
	return "\n\n----------------------------------------\n\n".join(out)


## La licenza di Godot e i componenti di terze parti, come li fornisce il motore (Godot chiede di renderli consultabili nelle build distribuite).
static func testo_licenza_motore() -> String:
	var out: Array[String] = [Engine.get_license_text()]
	var info: Dictionary = Engine.get_license_info()
	if not info.is_empty():
		out.append("Licenze dei componenti di terze parti: %s" % ", ".join(info.keys()))
	for parte: Dictionary in Engine.get_copyright_info():
		var nomi: Array[String] = []
		for p: Dictionary in parte.get("parts", []):
			nomi.append("%s — %s" % [", ".join(PackedStringArray(p.get("copyright", []))), p.get("license", "")])
		out.append("%s\n%s" % [parte.get("name", ""), "\n".join(nomi)])
	for nome in info:
		out.append("%s\n\n%s" % [nome, info[nome]])
	return "\n\n----------------------------------------\n\n".join(out)


## Il testo lungo (licenze) in una finestra con la propria barra di scorrimento.
func _mostra(titolo: String, testo: String) -> void:
	var col: VBoxContainer = finestra(titolo, "", 760.0)
	var rt: RichTextLabel = RichTextLabel.new()
	rt.name = "testo_licenza"
	rt.bbcode_enabled = false
	rt.text = testo
	rt.scroll_active = true
	rt.custom_minimum_size = Vector2(0, 220)
	rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rt.add_theme_font_size_override("normal_font_size", 14)
	rt.add_theme_color_override("default_color", Color("#c4d0e2"))
	col.add_child(rt)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
	chiudi.name = "chiudi_licenza"
	chiudi.pressed.connect(chiudi_finestra)
	col.add_child(chiudi)


func _apri(url: String) -> void:
	if not Legale.apri(url):
		var col: VBoxContainer = finestra("Non riesco ad aprire la pagina", "Il telefono non ha aperto il browser. Riprova più tardi: il testo di questa schermata è quello che vale.")
		var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
		chiudi.pressed.connect(chiudi_finestra)
		col.add_child(chiudi)


## Il titolo di una sezione: la stessa fascia scura con la barra dorata della schermata «Privacy e regole».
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
	var l: Label = TemaPixel.etichetta(testo, 20, TemaPixel.ACCENT, true)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return p
