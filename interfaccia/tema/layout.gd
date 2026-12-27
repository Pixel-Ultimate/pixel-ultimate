class_name Layout
extends RefCounted
## L'impaginazione sicura: i margini dello schermo che il telefono si riserva (notch, angoli arrotondati, indicatore Home) non si usano per i controlli. Vengono dall'area sicura del sistema
## (DisplayServer.get_display_safe_area): su computer e' tutto lo schermo e i margini sono zero. Ogni schermata prende i suoi margini da qui, mai da numeri scritti a mano (CLAUDE.md, «Interfaccia»).
## Le risoluzioni su cui si prova l'impaginazione (tests/integrazione/test_impaginazione.gd) sono in `RISOLUZIONI`.

## Il margine minimo dei contenuti dal bordo dello schermo (in alto e in basso).
const MARGINE: int = 12
## La distanza minima dai bordi di destra e sinistra, dove stanno i tasti in alto («Indietro», «Menu», la pausa): piu' del margine dei contenuti,
## perche' sul bordo del telefono il pollice li prende male (la cover e la curva dello schermo coprono gli ultimi pixel).
const DISTANZA_TASTI: int = 20
## Le risoluzioni di prova (orizzontale: il gioco e' solo a schermo largo): telefono piccolo (iPhone 8), telefono 16:9, telefono lungo (20:9), tablet 4:3, computer, telefono con l'interfaccia ingrandita.
const RISOLUZIONI: Array = [Vector2i(667, 375), Vector2i(844, 390), Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(675, 305)]

## Quanto del margine sicuro di iOS in orizzontale va oltre il ritaglio: iOS riserva circa 59 punti, ma la Dynamic Island finisce a circa 49 dal bordo
## (11 di distacco piu' 37 di spessore) e il notch dei modelli precedenti ancora prima. Lo usano solo gli elementi alti e stretti lungo il lato,
## come la colonna della carriera, per non lasciare una striscia vuota troppo larga senza finire sotto l'isola.
const OLTRE_RITAGLIO: int = 9

## Per le prove: margini finti al posto di quelli del sistema (vuoto = quelli veri).
static var forzati: Dictionary = {}


## I margini sicuri nelle unita' dell'interfaccia (quelle della finestra logica, non i pixel del telefono): {left, top, right, bottom}.
static func sicuri() -> Dictionary:
	if not forzati.is_empty():
		return forzati
	var out: Dictionary = {"left": 0, "top": 0, "right": 0, "bottom": 0}
	var area: Rect2i = DisplayServer.get_display_safe_area()
	var schermo: Rect2i = DisplayServer.screen_get_usable_rect()
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	if area.size.x <= 0 or schermo.size.x <= 0 or albero == null:
		return out
	return sui_due_lati(in_unita(area, schermo, albero.root.get_visible_rect().size, Vector2(DisplayServer.window_get_size())))


## Android riserva solo il lato del ritaglio. Girando il telefono di 180 gradi il ritaglio passa dall'altra parte, ma la finestra resta della stessa misura:
## Godot non avvisa e le schermate gia' aperte terrebbero il margine sul lato sbagliato, con i tasti sotto la fotocamera. Si riserva lo stesso spazio
## sui due lati, come fa gia' iOS: cosi' va bene in entrambi i versi e non c'e' niente da ricalcolare.
static func sui_due_lati(m: Dictionary) -> Dictionary:
	var lato: int = maxi(int(m["left"]), int(m["right"]))
	return {"left": lato, "top": m["top"], "right": lato, "bottom": m["bottom"]}


## Il calcolo, separato dal sistema per poterlo provare: l'area sicura e lo schermo sono in pixel fisici, la finestra logica e' ingrandita («canvas_items»),
## quindi ogni margine va riportato nelle sue unita' (senza, su un telefono 2400x1080 risultava quasi tre volte piu' largo).
static func in_unita(area: Rect2i, schermo: Rect2i, logica: Vector2, finestra: Vector2) -> Dictionary:
	var scala: float = logica.x / finestra.x if finestra.x > 0.0 and logica.x > 0.0 else 1.0
	return {"left": ceili(maxi(0, area.position.x - schermo.position.x) * scala), "top": ceili(maxi(0, area.position.y - schermo.position.y) * scala),
		"right": ceili(maxi(0, schermo.end.x - area.end.x) * scala), "bottom": ceili(maxi(0, schermo.end.y - area.end.y) * scala)}


## Il margine di un lato di una schermata: quello minimo (piu' largo a destra e a sinistra) o, se e' piu' grande, la parte che il telefono si riserva.
static func margine(lato: String) -> int:
	return dal_bordo(lato, DISTANZA_TASTI if lato == "left" or lato == "right" else MARGINE)


## La distanza dal bordo di un lato: almeno `minimo`, oppure il margine sicuro del telefono se e' piu' grande. Non si sommano: il margine sicuro tiene
## gia' lontano dal bordo, e sommarli sprecava molto schermo (su iPhone in orizzontale iOS riserva circa 59 punti su entrambi i lati, anche dove
## non c'e' l'isola: il sistema non dice da quale lato sta).
static func dal_bordo(lato: String, minimo: int) -> int:
	return maxi(minimo, int(sicuri().get(lato, 0)))


## Come dal_bordo, ma senza la parte del margine sicuro che va oltre il ritaglio (OLTRE_RITAGLIO): per la colonna della carriera.
## iOS non dice da quale lato sta l'isola (riserva lo stesso spazio a destra e a sinistra), quindi la colonna resta comunque fuori dall'isola.
static func accanto_al_ritaglio(lato: String, minimo: int) -> int:
	var sicuro: int = int(sicuri().get(lato, 0))
	return maxi(minimo, sicuro - OLTRE_RITAGLIO if sicuro > OLTRE_RITAGLIO else sicuro)


## Applica i margini sicuri a un MarginContainer.
static func applica(m: MarginContainer) -> void:
	for lato in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + lato, margine(lato))


## La larghezza massima del contenuto di una finestra centrata (velo scuro e riquadro): quella voluta, ma senza entrare nella parte che il telefono
## si riserva ai lati (isola, notch). Prima le finestre larghe quasi quanto lo schermo (Schemi, Pausa, cambi) finivano sotto la Dynamic Island.
## `cornice`: lo spazio che il riquadro aggiunge intorno al contenuto (bordo e margini interni). Su computer e telefoni senza ritaglio resta 8 per lato.
static func larghezza_finestra(voluta: float, larghezza_vista: float, cornice: float) -> float:
	return minf(voluta, larghezza_vista - float(dal_bordo("left", 8) + dal_bordo("right", 8)) - cornice)
