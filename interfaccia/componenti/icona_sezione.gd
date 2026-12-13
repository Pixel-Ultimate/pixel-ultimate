class_name IconaSezione
extends Control
## Le icone delle sei sezioni della carriera, del tasto «Menu» e della schermata del titolo, con gli stessi tratti dei disegni della PWA (20-html/04b-guscio-carriera.html, su una griglia di 32).

const LATO: float = 32.0
## Per ogni icona: le spezzate (coordinate in fila) e i cerchi/archi [x, y, raggio, da, a] in gradi.
const DISEGNI: Dictionary = {
	"scudo": {"s": [[16, 3, 27, 7, 27, 15, 25, 21, 21, 25, 16, 29, 11, 25, 7, 21, 5, 15, 5, 7, 16, 3], [16, 8, 16, 23]], "a": []},
	"occhio": {"s": [[2, 16, 6, 11, 11, 8, 16, 7, 21, 8, 26, 11, 30, 16, 26, 21, 21, 24, 16, 25, 11, 24, 6, 21, 2, 16]], "a": [[16, 16, 4.5, 0, 360]]},
	"sonno": {"s": [[2, 21, 9, 21, 2, 28, 9, 28], [10, 12, 18, 12, 10, 20, 18, 20], [19, 3, 29, 3, 19, 13, 29, 13]], "a": []},
	"home": {"s": [[4, 15, 16, 5, 28, 15], [8, 13, 8, 27, 24, 27, 24, 13], [13, 27, 13, 20, 19, 20, 19, 27]], "a": []},
	"roster": {"s": [], "a": [[11, 11, 4.2, 0, 360], [22, 12, 3.4, 0, 360], [11, 26, 8, 180, 360], [22.8, 25.6, 5.6, 185, 360]]},
	"train": {"s": [[4, 12, 4, 20], [8, 9, 8, 23], [24, 9, 24, 23], [28, 12, 28, 20], [8, 16, 24, 16]], "a": []},
	"market": {"s": [[4, 12, 28, 12], [6, 12, 8, 6, 24, 6, 26, 12], [7, 12, 7, 26, 25, 26, 25, 12], [13, 26, 13, 19, 19, 19, 19, 26]], "a": []},
	"event": {"s": [[9, 5, 23, 5, 23, 12], [9, 12, 9, 5], [9, 8, 4, 8], [23, 8, 28, 8], [16, 19, 16, 24], [11, 27, 21, 27]], "a": [[16, 12, 7, 0, 180], [9, 8, 6, 90, 180], [23, 8, 6, 0, 90]]},
	"club": {"s": [[4, 28, 28, 28], [6, 28, 6, 13], [26, 28, 26, 13], [3, 13, 16, 4, 29, 13, 3, 13], [12, 28, 12, 19, 20, 19, 20, 28]], "a": []},
	"menu": {"s": [[4, 8, 28, 8], [4, 16, 28, 16], [4, 24, 28, 24]], "a": []},
	# la schermata del titolo (02-menu-impostazioni.html): coppa, disco (due ellissi), carte e tabellone del torneo
	"coppa": {"s": [[9, 5, 23, 5, 23, 12], [9, 12, 9, 5], [9, 8, 4, 8], [23, 8, 28, 8], [16, 19, 16, 24], [11, 27, 21, 27]], "a": [[16, 12, 7, 0, 180], [9, 8, 5, 90, 180], [23, 8, 5, 0, 90]]},
	"disco": {"s": [], "a": [], "e": [[16, 16, 13, 6.5], [16, 16, 6, 3]]},
	"carte": {"s": [[5, 9, 19, 9, 19, 28, 5, 28, 5, 9], [13, 9, 13, 4, 27, 4, 27, 23, 19, 23]], "a": []},
	"torneo": {"s": [[4, 6, 12, 6, 12, 14, 4, 14, 4, 6], [4, 18, 12, 18, 12, 26, 4, 26, 4, 18], [12, 10, 18, 10, 18, 22, 12, 22], [18, 16, 28, 16]], "a": []},
	# le modalita' di Ultimate Team (20-html/03b-ultimate-team-real.html): lo schermo del computer e il fulmine dei superpoteri
	"schermo": {"s": [[6, 9, 26, 9, 26, 23, 6, 23, 6, 9], [12, 27, 20, 27], [16, 23, 16, 27]], "a": []},
	# i pulsanti della schermata Partita (20-html/04-carriera.html): avanti veloce, elenco e lampadina
	"avanti": {"s": [[5, 8, 14, 16, 5, 24, 5, 8], [17, 8, 26, 16, 17, 24, 17, 8]], "a": []},
	"elenco": {"s": [[6, 5, 26, 5, 26, 28, 6, 28, 6, 5], [11, 12, 21, 12], [11, 17, 21, 17], [11, 22, 17, 22]], "a": []},
	"lampadina": {"s": [[12, 20, 12, 24, 20, 24, 20, 20], [13, 28, 19, 28]], "a": [[16, 12.5, 8.5, 118, 422]]},
	"maglia": {"s": [[11, 4, 21, 4, 27, 9, 24, 14, 21, 12, 21, 28, 11, 28, 11, 12, 8, 14, 5, 9, 11, 4]], "a": [[16, 4, 3, 0, 180]]},
	"esci": {"s": [[13, 6, 5, 6, 5, 26, 13, 26], [12, 16, 27, 16], [21, 10, 27, 16, 21, 22]], "a": []},
	"fulmine": {"s": [[18, 3, 7, 18, 15, 18, 13, 29, 25, 13, 17, 13, 18, 3]], "a": []},
	# le voci di «Altro» (stessa schermata): guida, guida passo passo, musica e impostazioni
	"aiuto": {"s": [[18.8, 17.2, 16, 19, 16, 21], [16, 25.5, 16, 28]], "a": [[16, 12, 6, 180, 420]]},
	"libro": {"s": [[4, 6, 13, 6, 16, 9, 16, 28, 13, 25, 4, 25, 4, 6], [28, 6, 19, 6, 16, 9], [28, 6, 28, 25, 19, 25, 16, 28]], "a": []},
	"musica": {"s": [[4, 12, 10, 12, 18, 6, 18, 26, 10, 20, 4, 20, 4, 12]], "a": [[18, 16, 7, -45, 45]]},
	"lucchetto": {"s": [[7, 14, 25, 14], [7, 14, 7, 27], [7, 27, 25, 27], [25, 27, 25, 14], [10, 14, 10, 8], [10, 8, 22, 8], [22, 8, 22, 14], [16, 19, 16, 22]]},
	"ingranaggio": {"s": [[16, 3, 16, 7], [16, 25, 16, 29], [3, 16, 7, 16], [25, 16, 29, 16], [6.8, 6.8, 9.6, 9.6], [22.4, 22.4, 25.2, 25.2], [6.8, 25.2, 9.6, 22.4], [22.4, 9.6, 25.2, 6.8]], "a": [[16, 16, 4.8, 0, 360]]},
}

var nome: String
var colore: Color


func _init(quale: String, lato: float, tinta: Color) -> void:
	nome = quale
	colore = tinta
	custom_minimum_size = Vector2(lato, lato)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Mette l'icona a sinistra della scritta di un pulsante (.ibtn della PWA); restituisce l'icona, per ricolorarla.
static func su_pulsante(b: Button, quale: String) -> IconaSezione:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for stato in ["normal", "hover", "pressed", "focus", "disabled"]:
		if b.has_theme_stylebox_override(stato):
			TemaPixel.riquadro_personale(b, stato).content_margin_left = 40.0
	var icona: IconaSezione = IconaSezione.new(quale, 20.0, TemaPixel.INK)
	icona.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	icona.offset_left = 12
	icona.offset_right = 32
	icona.offset_top = -10
	icona.offset_bottom = 10
	b.add_child(icona)
	return icona


func _draw() -> void:
	var k: float = minf(size.x, size.y) / LATO
	draw_set_transform((size - Vector2(LATO, LATO) * k) / 2.0, 0.0, Vector2(k, k))
	var d: Dictionary = DISEGNI[nome]
	for s in d["s"]:
		var punti: PackedVector2Array = PackedVector2Array()
		for i in range(0, s.size(), 2):
			punti.append(Vector2(s[i], s[i + 1]))
		draw_polyline(punti, colore, 2.4)
	for a in d.get("a", []):
		draw_arc(Vector2(a[0], a[1]), a[2], deg_to_rad(a[3]), deg_to_rad(a[4]), 20, colore, 2.4)
	for e in d.get("e", []):   # ellissi: [x, y, raggio orizzontale, raggio verticale]
		var giro: PackedVector2Array = PackedVector2Array()
		for i in 33:
			giro.append(Vector2(e[0] + cos(TAU * i / 32.0) * e[2], e[1] + sin(TAU * i / 32.0) * e[3]))
		draw_polyline(giro, colore, 2.4)
