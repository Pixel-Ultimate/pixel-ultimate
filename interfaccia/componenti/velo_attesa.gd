class_name VeloAttesa
extends CanvasLayer
## Il velo che copre lo schermo e blocca i tocchi mentre un calcolo lungo gira in un thread: un pannello con il testo e tre puntini che si muovono, perche' si veda
## che l'app non e' ferma (senza, Android propone di chiudere un'app che non risponde). Si aggiorna solo quando cambia un puntino, quattro volte al secondo.

const PASSO: float = 0.35

var _etichetta: Label
var _base: String
var _tempo: float = 0.0
var _punti: int = 0


## Apre il velo sopra tutto; `testo` e' la frase senza puntini («Prepariamo la nuova stagione»).
static func apri(albero: SceneTree, testo: String) -> VeloAttesa:
	var v: VeloAttesa = VeloAttesa.new()
	v.layer = 120
	v.name = "velo_attesa"
	v._base = Traduttore.tr_testo(testo)
	albero.root.add_child(v)
	return v


func _ready() -> void:
	var fondo: ColorRect = TemaPixel.velo()
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_STOP   # nessun tocco passa alla schermata sotto
	add_child(fondo)
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fondo.add_child(centro)
	var pannello: PanelContainer = TemaPixel.pannello()
	centro.add_child(pannello)
	_etichetta = TemaPixel.etichetta(_base, 20, TemaPixel.ACCENT)
	_etichetta.custom_minimum_size.x = 340.0   # larghezza fissa: i puntini non fanno ballare il pannello
	_etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pannello.add_child(_etichetta)
	_aggiorna()


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo >= PASSO:
		_tempo -= PASSO
		_punti = (_punti + 1) % 4
		_aggiorna()


func _aggiorna() -> void:
	_etichetta.text = _base + ".".repeat(_punti)


func chiudi() -> void:
	queue_free()
