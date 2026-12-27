class_name OminoInTuffo
extends RefCounted
## L'omino disteso in tuffo (fuori da disegno_omini.gd per non farlo crescere troppo).

## PWA: puppetDive(x,y,un,lk,d,lift). Omino in tuffo: disteso in orizzontale, braccia tese in avanti.
static func disegna(p: Pittore, xf: float, yf: float, un: Dictionary, lk: Dictionary, d: int, lift: float) -> Vector2i:
	var x: int = _ri(xf)
	var y: int = _ri(yf) - _ri(lift)
	var ops: Array = []
	var rr: Callable = func(a: int, w: int, b: int, h: int, c: String) -> void: ops.append([x + a if d > 0 else x - a - w, y + b, w, h, c])
	var costume: String = un.get("skin", "")
	var skin: String = AspettoSkin.tinta(costume, lk["skin"])
	var shirt: String = skin if costume == EquipaggiamentoUt.SKIN_TIFOSO and not un.get("personalizzata", false) else un["shirt"]
	if costume == "drago":
		rr.call(-12, 4, -7, 2, "#a52626")
		rr.call(-10, 5, -6, 2, "#df382e")
		rr.call(-13, 2, -9, 3, "#df382e")
	elif costume == "astronauta":
		rr.call(-4, 6, -8, 3, "#aabbd0")
		rr.call(-4, 4, -8, 1, "#f2f7ff")
	rr.call(-11, 5, -4, 2, skin)
	rr.call(-13, 3, -4, 2, un["shoe"])
	rr.call(-10, 4, -2, 2, skin)
	rr.call(-12, 3, -2, 2, un["shoe"])
	rr.call(-6, 4, -6, 4, un["shorts"])
	rr.call(-2, 7, -6, 4, shirt)
	if Js.vero(un.get("pat")):   # a motivi: il busto e' disteso
		for j in 4:
			for i in 7:
				if EquipaggiamentoUt.eq_pat_hit(un["pat"], (j + 0.5) / 4.0, (6.5 - i) / 7.0):
					rr.call(-2 + i, 1, -6 + j, 1, un["shirtB"])
	rr.call(-2, 7, -3, 1, Pittore.shade(shirt, -0.22))
	var testa: Callable = func(a: int, b: int, w: int, h: int, c: String) -> void: rr.call(a, w, b, h, c)
	if not AspettoSkin.testa(costume, testa, 3, -8, 1, 0, skin):
		rr.call(5, 5, -7, 5, skin)
		rr.call(5, 5, -8, 2, Pittore.shade(skin, -0.16) if int(lk.get("style", 0)) == 4 else lk["hair"])
		rr.call(9, 1, -5, 1, Pittore.OUT)
	if Js.vero(un.get("man")):
		rr.call(8, 1, -8, 4, un["man"])
	rr.call(7, 6, -3, 2, skin)
	rr.call(8, 5, -5, 2, skin)
	var out: Color = Pittore.colore(Pittore.OUT)
	for o in ops:
		p.rett(o[0] - 1, o[1] - 1, o[2] + 2, o[3] + 2, out)
	for o in ops:
		p.rett(o[0], o[1], o[2], o[3], Pittore.colore(o[4]))
	# Ultimo pixel della mano tesa sulla stessa griglia del disegno.
	return Vector2i(x + (12 if d > 0 else -13), y - 5)


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))
