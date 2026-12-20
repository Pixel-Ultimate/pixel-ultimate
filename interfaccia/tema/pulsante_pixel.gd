class_name PulsantePixel
extends Button
## Il pulsante del gioco (nasce solo da `TemaPixel.pulsante`): aspetto e dimensioni non cambiano, ma l'area che risponde al dito e' piu' larga di quella disegnata.
## Le linee guida di Apple (Human Interface Guidelines) chiedono almeno 44x44 punti per ogni comando toccabile; molti pulsanti del gioco, disegnati in modo compatto (stile Retro Bowl), sono piu' bassi (Pausa 26, ATT/DIF 24, «Indietro» 30).
## Invece di ingrandirli (cambierebbe la grafica) si allarga solo l'area sensibile, in modo invisibile e senza rubare il tocco ai pulsanti vicini: nella striscia di margine risponde solo se il punto non e' sopra un altro pulsante.
## Il margine di ogni lato e' al piu' MASSIMO_LATO unita' (sui telefoni piccoli, dove una unita' vale meno di un punto, puo' non bastare del tutto: meglio qualcosa che coprire il campo).

## Lato minimo consigliato per un comando toccabile, in punti (Apple HIG).
const MINIMO_PUNTI: float = 44.0
## Quanto si puo' allargare ogni lato, in unita' dell'interfaccia.
const MASSIMO_LATO: float = 16.0

## Per le prove: quanti punti vale una unita' dell'interfaccia (0 = si misura dallo schermo vero).
static var punti_per_unita_prova: float = 0.0


## Quanti punti dello schermo vale una unita' dell'interfaccia (844x390 logiche): ~1 su un iPhone 14, ~0,8 su un iPhone SE, ~1,5 su un iPad.
static func punti_per_unita() -> float:
	if punti_per_unita_prova > 0.0:
		return punti_per_unita_prova
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	if albero == null:
		return 1.0
	var pixel_per_unita: float = albero.root.get_final_transform().get_scale().x
	var scala_schermo: float = DisplayServer.screen_get_scale()
	if pixel_per_unita <= 0.0 or scala_schermo <= 0.0:
		return 1.0
	return pixel_per_unita / scala_schermo


## Di quanto si allarga ogni lato per arrivare a MINIMO_PUNTI nelle due direzioni (zero se il pulsante e' gia' abbastanza grande).
func margine_tocco() -> Vector2:
	var minimo: float = MINIMO_PUNTI / punti_per_unita()
	return Vector2(clampf((minimo - size.x) * 0.5, 0.0, MASSIMO_LATO), clampf((minimo - size.y) * 0.5, 0.0, MASSIMO_LATO))


func _has_point(punto: Vector2) -> bool:
	if Rect2(Vector2.ZERO, size).has_point(punto):
		return true
	var margine: Vector2 = margine_tocco()
	if margine == Vector2.ZERO or not Rect2(-margine, size + margine * 2.0).has_point(punto):
		return false
	return not _e_di_un_vicino(get_global_transform() * punto)


## Fin dove si cercano i pulsanti vicini: i genitori fino a questo livello (i vicini stanno quasi sempre nello stesso pannello, ma a volte in un'altra riga o colonna).
const LIVELLI_VICINI: int = 4


## Se il punto (in coordinate globali) cade sul disegno di un altro pulsante, il tocco e' suo. Si guarda anche nei contenitori vicini, non solo tra i fratelli.
## Il controllo scatta solo per un tocco nella striscia invisibile (mai per fotogramma) e visita al massimo il sottoalbero del genitore a LIVELLI_VICINI livelli di distanza.
func _e_di_un_vicino(punto_globale: Vector2) -> bool:
	var radice: Node = get_parent()
	if radice == null:
		return false
	for _i in LIVELLI_VICINI - 1:
		var sopra: Node = radice.get_parent()
		if sopra == null or sopra is Window:
			break
		radice = sopra
	for f in radice.find_children("*", "BaseButton", true, false):
		var c: Control = f as Control
		if c != self and c.is_visible_in_tree() and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_global_rect().has_point(punto_globale):
			return true
	return false
