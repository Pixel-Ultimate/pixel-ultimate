extends Collaudo
## La tastiera del telefono non deve coprire il campo in cui si scrive (servizi/accessibilita/campo_visibile.gd).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func test_spostamento() -> void:
	uguale("senza tastiera non si muove niente", 0.0, CampoVisibile.spostamento(Rect2(0, 300, 100, 40), 0.0, 390.0))
	uguale("un campo gia' visibile non si muove", 0.0, CampoVisibile.spostamento(Rect2(0, 60, 100, 40), 210.0, 390.0))
	uguale("un campo coperto sale appena sopra la tastiera", 168.0, CampoVisibile.spostamento(Rect2(0, 300, 100, 40), 210.0, 390.0))
	uguale("con una tastiera enorme il campo resta comunque nello schermo", 292.0, CampoVisibile.spostamento(Rect2(0, 300, 100, 40), 380.0, 390.0))


## Il campo vero: si scrive, la schermata sale, i tocchi seguono; chiusa la tastiera (o la schermata) torna tutto al suo posto.
func test_campo_del_soprannome() -> void:
	primi_passi_gia_fatti()
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	var rosa: SchermataCarrieraRosa = (load("res://app/schermate/carriera_rosa.tscn") as PackedScene).instantiate()
	albero.root.add_child(rosa)
	await albero.process_frame
	rosa._soprannome(CarrieraApp.sv, 0)
	await albero.process_frame
	await albero.process_frame
	var campo: LineEdit = rosa.find_child("campo_soprannome", true, false)
	var guardia: CampoVisibile = albero.root.get_node("Scorrimento").find_children("*", "Timer", true, false)[0]
	campo.grab_focus()
	ok("si controlla solo mentre si scrive", not guardia.is_stopped())
	var vista: float = albero.root.get_visible_rect().size.y
	var sotto: float = vista - campo.get_global_rect().position.y   # una tastiera che arriva fino al bordo alto del campo
	guardia.altezza_finta = ceili(sotto * float(albero.root.size.y) / vista)
	guardia.aggiorna()
	var su: float = -albero.root.canvas_transform.origin.y
	ok("la schermata sale quanto basta per vedere il campo", su >= campo.size.y and su < campo.size.y + 40.0, str(su))
	var m := InputEventMouseMotion.new()
	m.position = campo.get_global_rect().get_center() - Vector2(0.0, su)
	m.global_position = m.position
	albero.root.push_input(m, true)
	ok("i tocchi seguono la schermata spostata", albero.root.gui_get_hovered_control() == campo, str(albero.root.gui_get_hovered_control()))
	guardia.altezza_finta = 0
	guardia.aggiorna()
	uguale("chiusa la tastiera torna al suo posto", Vector2.ZERO, albero.root.canvas_transform.origin)
	guardia.altezza_finta = roundi(float(albero.root.size.y) * 0.6)
	guardia.aggiorna()
	rosa.queue_free()
	await albero.process_frame
	guardia.aggiorna()
	ok("cambiata schermata torna al suo posto e il controllo si ferma", albero.root.canvas_transform.origin == Vector2.ZERO and guardia.is_stopped())
	guardia.altezza_finta = -1
	CarrieraApp.chiudi()
