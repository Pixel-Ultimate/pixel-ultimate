class_name TriangoliDifesa
extends RefCounted
## Puntatore sopra il nome. Le righe centrali del triangolo bianco lasciano visibile il campo.
static func disegna(d: DisegnoOmini, g: StatoPartita, q: GiocatoreSim, attivo: bool, appena_cambiato: bool) -> void:
	if q == null or not d._visibili.has(q):
		return
	var p: Pittore = d.p
	var pos: Vector2 = d.movimento.posizione(q)
	var x: int = d.cam.sxw(pos.x)
	var costume: int = AspettoSkin.altezza(d.uni[q.t].get("skin", "")) if not d.uni.is_empty() else 0
	var punta: int = d.cam.syw(pos.y) - d._ri(DisegnoOmini.PH * EroiAspetto.scala(g, q)) - costume - EroiAspetto.sopra(g, q) - (4 if d.dv_attivo(g, q) else 0) - 12
	var r: int = 9 if appena_cambiato else (7 if attivo else 8)
	var y: int = maxi(1, punta - r)
	var colore: String = "#ffe338" if attivo else "#ffffff"
	for i in range(r + 1):
		var w := r - i
		if not attivo and i >= 3 and w >= 3:
			p.px(x - w, y + i, 3, 1, Pittore.OUT)
			p.px(x + w - 2, y + i, 3, 1, Pittore.OUT)
		else:
			p.px(x - w, y + i, 2 * w + 1, 1, Pittore.OUT)
		if i > 0 and w >= 2:
			if attivo or i == 1:
				p.px(x - w + 1, y + i, 2 * w - 1, 1, colore)
			else:
				p.px(x - w + 1, y + i, 1, 1, colore)
				p.px(x + w - 1, y + i, 1, 1, colore)
