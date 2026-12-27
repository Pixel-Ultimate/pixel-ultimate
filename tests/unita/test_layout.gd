extends Collaudo
## I margini sicuri vanno nelle unita' dell'interfaccia, non nei pixel del telefono (altrimenti le pagine risultano spostate).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_margini_in_unita() -> void:
	# telefono 2400x1080 con il foro della fotocamera a sinistra (110 pixel), finestra logica 866x390
	var m: Dictionary = Layout.in_unita(Rect2i(110, 0, 2290, 1080), Rect2i(0, 0, 2400, 1080), Vector2(866, 390), Vector2(2400, 1080))
	uguale("a sinistra 110 pixel sono 40 unita'", 40, m["left"])
	uguale("gli altri lati restano a zero", [0, 0, 0], [m["top"], m["right"], m["bottom"]])


## Android: il ritaglio sta da una parte sola e girando il telefono di 180 gradi passa dall'altra senza che la finestra cambi misura.
func test_margini_uguali_nei_due_versi() -> void:
	var schermo := Rect2i(0, 0, 2400, 1080)
	var logica := Vector2(866, 390)
	var sinistra: Dictionary = Layout.sui_due_lati(Layout.in_unita(Rect2i(110, 0, 2290, 1080), schermo, logica, Vector2(2400, 1080)))
	var destra: Dictionary = Layout.sui_due_lati(Layout.in_unita(Rect2i(0, 0, 2290, 1080), schermo, logica, Vector2(2400, 1080)))
	uguale("il ritaglio a sinistra vale su entrambi i lati", {"left": 40, "top": 0, "right": 40, "bottom": 0}, sinistra)
	uguale("girando il telefono i margini restano giusti", sinistra, destra)
