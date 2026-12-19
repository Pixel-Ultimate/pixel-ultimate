class_name StemmaClub
extends Control
## Lo stemma a pixel di un club accanto al suo nome nelle schermate (il disegno e' `IdentitaClub`, lo stesso del campo). PWA: crest, clubCrest (20-ui/02b-identita-club.js).

var club: String = ""
var _pittore: Pittore = Pittore.new(self)


func _init(nome: String = "", lato: int = 22) -> void:
	club = nome
	custom_minimum_size = Vector2(lato, lato)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Cambia il club disegnato (una scelta che cambia senza ricostruire la schermata).
func imposta(nome: String) -> void:
	if nome != club:
		club = nome
		queue_redraw()


func _draw() -> void:
	var lato: float = minf(size.x, size.y)
	IdentitaClub.disegna(_pittore, size.x / 2.0, size.y / 2.0, lato, club)


## Lo stemma a sinistra di un nodo (etichetta o pulsante) del club: la riga prende il posto che aveva il nodo.
static func accanto(nome: String, lato: int, nodo: Control) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	r.size_flags_horizontal = nodo.size_flags_horizontal
	r.add_child(StemmaClub.new(nome, lato))
	r.add_child(nodo)
	return r
