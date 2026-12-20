extends Collaudo
## Il tocco vero attraverso la finestra (non la sola funzione `_has_point`): su ogni schermata provata,
##  1) un punto dentro il disegno di un pulsante lo raggiunge sempre (nessun pulsante vicino, con la sua area allargata, glielo ruba);
##  2) un punto qualunque dello schermo non finisce mai su un pulsante diverso da quello che lo contiene, se ne contiene uno.
## Segnalazione di revisione: il test unitario delle aree di tocco chiama `_has_point` a mano e non vede come Godot sceglie fra controlli sovrapposti.
## Il titolo dipende dalle impostazioni (al primo avvio ci mette sopra la scelta della lingua): lo stato si fissa qui, cosi' il risultato
## e' lo stesso su ogni macchina, e si provano due casi: il titolo libero e la scelta della lingua (dove contano solo i pulsanti della finestra).


func area() -> String:
	return "app"


const TITOLO: String = "res://app/main.tscn"
## [scena, finestra in cima da provare ("" = la scena intera), lingua da chiedere al primo avvio]
const CASI: Array = [[TITOLO, "", false], [TITOLO, "scelta_lingua", true], ["res://app/schermate/partita_veloce.tscn", "", false],
	["res://app/schermate/impostazioni.tscn", "", false], ["res://app/schermate/torneo.tscn", "", false]]
const DIMENSIONI: Array[Vector2i] = [Vector2i(844, 390), Vector2i(667, 375), Vector2i(1194, 834)]


func _pulsanti(radice: Node) -> Array[BaseButton]:
	var r: Array[BaseButton] = []
	for n in radice.find_children("*", "BaseButton", true, false):
		var b: BaseButton = n
		if b.is_visible_in_tree() and not b.disabled and b.mouse_filter != Control.MOUSE_FILTER_IGNORE and b.get_global_rect().size.x > 2.0 and b.get_global_rect().size.y > 2.0:
			r.append(b)
	return r


func _si_vede(b: Control, p: Vector2, vp: SubViewport) -> bool:
	if not Rect2(Vector2.ZERO, Vector2(vp.size)).has_point(p):
		return false
	var n: Node = b.get_parent()
	while n != null and n != vp:
		if n is ScrollContainer and not (n as ScrollContainer).get_global_rect().has_point(p):
			return false
		n = n.get_parent()
	return true


func _sotto(vp: SubViewport, p: Vector2) -> Control:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	vp.push_input(m)
	return vp.gui_get_hovered_control()


func test_il_tocco_arriva_al_pulsante_giusto() -> void:
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = imp.valori.duplicate(true)
	var avvio: bool = imp.primo_avvio
	var percorso_imp: String = imp.percorso
	imp.percorso = "user://prova_tocco_vero.json"   # niente scritture sulle impostazioni vere
	imp.primo_avvio = false
	for caso in CASI:
		var percorso: String = caso[0]
		var strato: String = caso[1]
		imp.valori.merge({"lingua_chiedi": caso[2], "avviso_simulazione": false, "stat_scelta": true}, true)
		for dim in DIMENSIONI:
			var vp := SubViewport.new()   # come nella prova di impaginazione: una finestra virtuale della misura voluta, senza il ridimensionamento della finestra vera
			vp.size = dim
			albero.root.add_child(vp)
			var sc: Node = (load(percorso) as PackedScene).instantiate()
			vp.add_child(sc)
			for i in 6:
				await albero.process_frame
			var cima: Node = sc.get_node_or_null(strato) if strato != "" else sc
			var nome: String = "%s%s %dx%d" % [percorso.get_file(), (" (" + strato + ")") if strato != "" else "", dim.x, dim.y]
			if strato != "":
				ok("%s: la finestra c'e'" % nome, cima != null)
			if cima == null:
				vp.queue_free()
				await albero.process_frame
				continue
			var pulsanti: Array[BaseButton] = _pulsanti(cima)
			ok("%s: ci sono pulsanti da provare" % nome, pulsanti.size() >= 1, str(pulsanti.size()))
			var rubati: Array[String] = []
			var dentro_sbagliato: Array[String] = []
			for b in pulsanti:
				var r: Rect2 = b.get_global_rect()
				for f in [Vector2(0.5, 0.5), Vector2(0.15, 0.2), Vector2(0.85, 0.2), Vector2(0.15, 0.8), Vector2(0.85, 0.8)]:
					var p: Vector2 = r.position + r.size * f
					if not _si_vede(b, p, vp):
						continue   # la parte del pulsante fuori schermo o sotto il bordo di un'area scorrevole non si tocca (si scorre)
					# il punto deve stare nel disegno solo di questo pulsante (i pulsanti sovrapposti di proposito, come un pannello sopra un altro, non contano)
					var altri: int = 0
					for c in pulsanti:
						if c != b and c.get_global_rect().has_point(p):
							altri += 1
					if altri > 0:
						continue
					var sotto: Control = _sotto(vp, p)
					if sotto != b and not (sotto != null and b.is_ancestor_of(sotto)):
						rubati.append("%s (%s) -> %s" % [b.name, b.text, sotto.name if sotto != null else "niente"])
			ok("%s: i punti dentro un pulsante lo raggiungono" % nome, rubati.is_empty(), "; ".join(rubati.slice(0, 5)))
			# punti qualunque: se il punto cade nel disegno di un pulsante, il pulsante colpito e' quello
			var y: float = 0.0
			while y < dim.y:
				var x: float = 0.0
				while x < dim.x:
					var p := Vector2(x + 0.5, y + 0.5)
					var sotto: Control = _sotto(vp, p)
					if sotto is BaseButton and not (sotto as BaseButton).get_global_rect().has_point(p):
						# il pulsante e' stato scelto per la sua area allargata: non deve esserci un altro pulsante visibile che contiene davvero il punto
						for c in pulsanti:
							if c != sotto and c.get_global_rect().has_point(p) and not c.is_ancestor_of(sotto):
								dentro_sbagliato.append("%s: %s (%s) preso al posto di %s" % [p, sotto.name, (sotto as BaseButton).text if sotto is Button else "", c.name])
					x += 6.0
				y += 6.0
			ok("%s: il margine allargato non toglie un punto a un altro pulsante" % nome, dentro_sbagliato.is_empty(), "; ".join(dentro_sbagliato.slice(0, 5)))
			vp.queue_free()
			await albero.process_frame
	Salvataggi.elimina(imp.percorso)
	imp.valori = prima
	imp.primo_avvio = avvio
	imp.percorso = percorso_imp
