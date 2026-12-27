class_name CampoVisibile
extends Timer
## La tastiera del telefono in orizzontale copre piu' della meta' bassa dello schermo e Godot non sposta niente: il nome dell'allenatore e il soprannome si
## scrivevano alla cieca. (Nella PWA ci pensava il browser.) Mentre si scrive, se la tastiera copre il campo tutta la schermata sale quanto basta; quando la
## tastiera si chiude torna al suo posto. Si guarda dieci volte al secondo e solo finche' un campo di testo ha il fuoco: altrimenti nessun lavoro.

const ARIA: float = 8.0   # lo spazio fra il campo e la tastiera, e fra il campo e il bordo in alto

## Per le prove: altezza della tastiera in pixel dello schermo (-1 = quella vera).
var altezza_finta: int = -1


func _ready() -> void:
	wait_time = 0.1
	timeout.connect(aggiorna)
	get_viewport().gui_focus_changed.connect(_fuoco)


func _fuoco(c: Control) -> void:
	if c is LineEdit or c is TextEdit:
		start()


func aggiorna() -> void:
	var radice: Window = get_tree().root
	var campo: Control = radice.gui_get_focus_owner()
	if not (campo is LineEdit or campo is TextEdit):
		_sposta(radice, 0.0)
		stop()
		return
	var vista: float = radice.get_visible_rect().size.y
	var schermo: float = float(radice.size.y)
	var tastiera: int = altezza_finta if altezza_finta >= 0 else DisplayServer.virtual_keyboard_get_height()
	_sposta(radice, spostamento(campo.get_global_rect(), float(tastiera) * vista / schermo if schermo > 0.0 else 0.0, vista))


func _sposta(radice: Window, su: float) -> void:
	if radice.canvas_transform.origin.y != -su:
		radice.canvas_transform = Transform2D(0.0, Vector2(0.0, -su))


## Di quanto deve salire la schermata perche' il campo stia sopra la tastiera, senza mai portarlo fuori in alto. Tutto nelle unita' dell'interfaccia.
static func spostamento(campo: Rect2, tastiera: float, vista: float) -> float:
	if tastiera <= 0.0:
		return 0.0
	return roundf(clampf(campo.end.y + ARIA - (vista - tastiera), 0.0, maxf(0.0, campo.position.y - ARIA)))
