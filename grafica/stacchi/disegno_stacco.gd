class_name DisegnoStacco
extends RefCounted
## La scena laterale di salto e tuffo disegnata: sfondo (tribune e cartelloni che scorrono), prato, omini a pixel, disco, polvere, impatto, barra del tempismo, titolo, nomi
## e risultato. PWA: drawCine, drawMeter, dust, outlined, slowT, bez (20-ui/03-stacchi.js). Lo stato della scena (tempi, barra, esito) lo tiene Stacco (motore/comandi/stacco.gd):
## qui si legge soltanto, a parte `benefit_ora` (che la PWA teneva in una variabile dell'interfaccia: la tribuna esulta se l'ultimo fotogramma era un esito a favore).
## Gli omini li disegna Atleta; se c'e' un `fornitore` (AtletiInParallelo) l'immagine di ogni omino arriva dalla memoria, calcolata in parallelo prima del disegno.

var p: Pittore
var sc: Scena
var tribune: TribuneStacco
var atleta: Atleta = Atleta.new()
var kits: Array = []
var pal: Dictionary = {}
var g: StatoPartita
var cam: CameraPartita
var fx: Effetti
var _semi_prato: PackedInt64Array = PackedInt64Array()
var benefit_ora: bool = false
var fornitore: AtletiInParallelo
var _comandi_atleti: Array = []  # pose e linee di velocità, nell'ordine in cui si sovrappongono
var _richieste_atleti: Array = []
## Se valido, lo sfondo lo disegna un altro strato: riceve i dati dello sfondo e la scossa al posto del disegno diretto.
var sfondo_a_parte: Callable
## Ridisegna il prato solo quando cambia la sua posizione in pixel o la palette.
var prato_a_parte: Callable


func _init(pittore: Pittore, scena: Scena, trib: TribuneStacco, camera: CameraPartita, effetti: Effetti) -> void:
	p = pittore
	sc = scena
	tribune = trib
	cam = camera
	fx = effetti
	for i in 70:
		_semi_prato.append(Js.hash_str("d" + str(i)))


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


static func ease_out(t: float) -> float:
	return 1.0 - MathJs.pow(1.0 - t, 3.0)


static func bez(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	var a: float = 1.0 - t
	return Vector2(a * a * p0.x + 2.0 * a * t * p1.x + t * t * p2.x, a * a * p0.y + 2.0 * a * t * p1.y + t * t * p2.y)


## PWA: slowT(rt,ct). Il rallentatore all'impatto: da 0,12 s prima a 0,15 s dopo il contatto il tempo scorre a meta' velocita'.
static func slow_t(rt: float, ct: float) -> float:
	var a: float = ct - 0.12
	var b: float = ct + 0.15
	return rt if rt < a else (a + (rt - a) * 0.5 if rt < b else rt - (b - a) * 0.5)


## Usa la stessa posa per preparare l'immagine in parallelo e disegnarla.
func disegna_atleta(x: float, gy: float, hip: float, face: int, pose: Variant, rot: float, tt: float, hu: float, alpha: Variant, ghost: bool, who: Variant) -> void:
	var richiesta: Array = [face, pose, rot, tt, hu, ghost, who]
	_richieste_atleti.append(richiesta)
	_comandi_atleti.append([richiesta, x, gy, hip, alpha])


func _disegna_atleti() -> void:
	if fornitore != null:
		fornitore.prepara(_richieste_atleti, kits)
	for comando in _comandi_atleti:
		if comando is Vector3i:
			p.px(comando.x, comando.y, comando.z, 1, "rgba(255,255,255,.55)")
			continue
		var r: Array = comando[0]
		if fornitore != null:
			fornitore.disegna(atleta, p, kits, comando[1], comando[2], comando[3], r[0], r[1], r[2], r[3], r[4], comando[4], r[5], r[6])
		else:
			atleta.disegna(p, kits, comando[1], comando[2], comando[3], r[0], r[1], r[2], r[3], r[4], comando[4], r[5], r[6])
	_richieste_atleti.clear()
	_comandi_atleti.clear()


## PWA: outlined(txt,x,y,size,fill,sc,al). Testo a pixel col contorno, centrato in (x, y).
func _testo(txt: String, x: float, y: float, size: float, fill: String, al: float) -> void:
	var f: String = "B" if size >= 26.0 else ("P" if size >= 12.0 else "p")
	var hh: int = 32 if f == "B" else (16 if f == "P" else 8)
	var vero: float = p.alfa_globale
	p.alfa_globale = al
	p.ptext(txt, x, y - hh / 2.0, {"f": f, "c": fill})
	p.alfa_globale = vero


## PWA: dust(c,vt,pts,u). Polvere del tuffo: quadratini color sabbia che si allargano e svaniscono.
func _polvere(vt: float, pts: Array, u: float) -> void:
	var a: float = clampf(1.0 - (vt - 0.4) / 0.9, 0.0, 1.0)
	if a <= 0.05:
		return
	for q in pts:
		for k in 9:
			var s: int = maxi(2, _ri(u * 0.055 * (1 + k % 2) * (1.0 + (vt - 0.4))))
			var x: int = _ri(q.x + (k - 4) * 0.22 * u + (vt - 0.4) * u * (0.5 + (k % 3) * 0.4))
			var y: int = _ri(q.y - 0.1 * u - (k % 3) * 0.14 * u)
			if a > 0.4 or k % 2 != 0:
				p.px(x, y, s, s, "#e8dfb4" if a > 0.6 else "#d4c89a")


## PWA: drawMeter(c,w,h). La barra del tempismo: traccia scura, zone piatte, cursore bianco con contorno; sopra, istruzione o esito in una linguetta.
func _barra(c: Dictionary, w: float, h: float) -> void:
	var bw: int = _ri(w * 0.46)
	var bh: int = maxi(10, _ri(h * 0.05))
	var bx: int = _ri(w / 2.0 - bw / 2.0)
	var by: int = _ri(h * 0.865)
	var al: float = clampf(1.0 - (c["rt"] - 0.5) / 0.3, 0.0, 1.0) if c["phase"] == "res" else 1.0
	if al <= 0.0:
		return
	p.alfa_globale = al
	p.pbox(bx - 5, by - bh / 2.0 - 5, bw + 10, bh + 10, Pittore.OUT)
	p.px(bx, by - bh / 2.0, bw, bh, "#2b3157")
	var yh: float = c["hw"] + c["yw"]
	var yx: int = _ri(bx + bw * (0.5 - yh))
	var yw: int = _ri(bw * yh * 2.0)
	p.px(yx, by - bh / 2.0, yw, bh, "#ffd23f")
	var in_g: bool = absf(c["pos"] - 0.5) <= c["hw"]
	var gx: int = _ri(bx + bw * (0.5 - c["hw"]))
	var gw: int = _ri(bw * c["hw"] * 2.0)
	p.px(gx, by - bh / 2.0, gw, bh, "#a8ffd0" if (in_g and not c["locked"]) else "#4fe58f")
	p.px(bx, by - bh / 2.0, bw, 1, "rgba(255,255,255,.25)")
	var nx: int = _ri(bx + bw * c["pos"])
	p.px(nx - 2, by - bh / 2.0 - 5, 5, bh + 10, Pittore.OUT)
	p.px(nx - 1, by - bh / 2.0 - 4, 3, bh + 8, "#ffd23f" if c["locked"] else "#ffffff")
	p.alfa_globale = 1.0
	# istruzione ed esito in una linguetta attaccata alla cornice della barra; l'esito entra come un timbro
	var top: float = by - bh / 2.0 - 5
	p.alfa_globale = al
	if c["locked"] and c["spec"]["kind"] == "greatest":
		pass   # nel Greatest niente linguetta dell'esito (Perfetto, Buono...): la scena si vede meglio
	elif c["locked"]:
		var age: float = c["t"] - (c["lock_t"] if c.has("lock_t") else c["t"])
		var bonus: float = c["bonus"]
		var qc: String = "#6dff9e" if bonus >= 1.0 else ("#ffe27a" if bonus >= 0.5 else "#ff8a8a")
		var big: bool = age < 0.09
		var f: String = "P" if (big or bonus >= 1.0) else "p"
		var fh: int = 16 if f == "P" else 8
		var q: String = String(c["quality"]).to_upper()
		var tw: int = Pittore.ptw(q, f) + (18 if big else 12)
		var th: int = fh + (10 if big else 7)
		var tx: int = _ri(w / 2.0 - tw / 2.0)
		var ty: float = top - th + (-2.0 if big else 1.0)
		p.pbox(tx - 1, ty - 1, tw + 2, th + 2, Pittore.OUT)
		p.pbox(tx, ty, tw, th, "#0c1330", "#ffffff" if big else qc)
		p.ptext(q, w / 2.0, ty + _ri((th - fh) / 2.0) + (1 if f == "P" else 0), {"f": f, "c": qc, "o": false})
	else:
		var txt: String = "TOCCA NEL VERDE"
		if c["spec"]["kind"] == "greatest":
			txt = "PRENDI IL DISCO!" if c["stage"] == 1 else "LANCIA AL COMPAGNO!"
		var tw2: int = Pittore.ptw(txt, "p") + 12
		var tx2: int = _ri(w / 2.0 - tw2 / 2.0)
		var ty2: float = top - 14.0
		p.pbox(tx2 - 1, ty2 - 1, tw2 + 2, 16, Pittore.OUT)
		p.pbox(tx2, ty2, tw2, 15, "#0c1330", "#4fe58f")
		p.ptext(txt, w / 2.0, ty2 + 4, {"f": "p", "c": "#ffffff", "o": false})
	p.alfa_globale = 1.0


func _scia(P0: Vector2, P1: Vector2, E: Vector2, pd: float) -> void:
	var i: int = 1
	while i <= 9:
		var a: Vector2 = bez(P0, P1, E, maxf(0.0, pd - 0.03 * i))
		var s: int = 3 - (1 if i > 5 else 0)
		p.px(_ri(a.x) - 1, _ri(a.y) - 1, s, s, "#ffffff" if i < 4 else "rgba(255,255,255,.6)")
		i += 2


func disegna_prato(pit: Pittore, w: float, h: float, u: float, gt: int, sw: int, off: int, scorrimento: int, strisce: bool, colori: Dictionary) -> void:
	pit.px(-4, gt, w + 8, h - gt + 4, colori["grass"])
	if strisce:
		var xs: int = -sw * 2 - off
		while xs < w + sw:
			pit.px(xs, gt, sw, h - gt, colori["grass2"])
			xs += sw * 2
	var bordo: int = gt + _ri(1.65 * u)
	pit.px(-4, bordo, w + 8, h, colori["apron"])
	pit.px(-4, bordo, w + 8, 1, colori["line"])
	for hh in _semi_prato:
		var dx: float = fposmod((hh % 997) / 997.0 * w + scorrimento, w)
		var dy: float = gt + 3 + ((hh >> 10) % 97) / 97.0 * (h - gt - 4)
		pit.px(_ri(dx), _ri(dy), 1, 1, colori["dot"])
	pit.px(-4, gt, w + 8, 1, Pittore.OUT)


## PWA: drawCine(). c = la scena (Stacco.cine). Disegna tutto sullo schermo del gioco (VW x VH).
func disegna(c: Dictionary) -> void:
	var sp: Dictionary = c["spec"]
	var w: float = cam.vw
	var h: float = cam.vh
	var Z: float = 1.5
	var u0: float = h * 0.115
	var gy0: float = h * 0.74
	var fy0: float = gy0 - 0.3 * u0
	var cx: int = _ri(w / 2.0)
	var u: float = u0 * Z   # lo zoom del vecchio stacco (1,5) e' gia' dentro le misure: si disegna tutto direttamente a pixel
	var gy: int = _ri(fy0 + (gy0 - fy0) * Z)
	var W: float = w * Z
	var greatest: bool = sp["kind"] == "greatest"
	var jump: bool = sp["kind"] == "jump" or (greatest and bool(sp["jump"]))
	var ct: float = 0.36 if jump else 0.45
	var cs: Dictionary = DisegnoGreatest.vista(c) if greatest else c   # nel Greatest la presa e' la scena normale del tuffo o del salto: la si disegna dalla sua vista
	var aim: bool = cs["phase"] == "aim"
	var vtn: float = 0.0 if aim else slow_t(cs["rt"], ct)   # il tempo dello stacco, come nelle scene normali
	var vt: float = DisegnoGreatest.tempo_posa(c, vtn, ct) if greatest else vtn   # nel Greatest, dopo la presa il giocatore resta in aria
	var tieni: bool = greatest and vt != vtn   # sospeso in aria: niente scie ne' polvere
	var run_a: bool = Js.vero(sp.get("run_a"))
	var run_d: bool = Js.vero(sp.get("run_d"))
	var SD: float = 0.0 if (jump and not (run_a and run_d)) else (cs["t"] if aim else float(cs.get("res_t0", 0.0)) + (vt - vt * vt if vt <= 0.5 else 0.25))   # lo sfondo scorre nel tuffo e nel salto in cui corrono tutti e due
	var shx: int = 0
	var shy: int = 0
	var cv: float = -1.0 if aim else vtn   # tempo dello stacco (per scossa e lampo)
	var aim_r: bool = c["phase"] == "aim"   # la fase vera della scena (nel Greatest la presa e' gia' in «risultato» mentre la seconda barra e' ancora in «mira»)
	var vfx: float = (ct + float(c["rt"])) if (greatest and not aim_r and int(c["stage"]) == 2) else vt   # per la folla e per il testo dell'esito
	if cv >= ct and cv < ct + 0.3:
		var a: float = (1.0 - (cv - ct) / 0.3) * u * 0.1
		shx = _ri((fx.rng.prossimo() - 0.5) * a)
		shy = _ri((fx.rng.prossimo() - 0.5) * a)
	var tela: Object = p.tela
	if tela is CanvasItem and (shx != 0 or shy != 0):
		(tela as CanvasItem).draw_set_transform(Vector2(shx, shy))
	var b_h: int = _ri(0.75 * u)
	var b_y: int = gy - _ri(0.3 * u) - b_h   # cartelloni: il loro bordo basso e' l'inizio del prato
	var gt: int = b_y + b_h
	if sfondo_a_parte.is_valid():
		sfondo_a_parte.call([w, b_y, b_h, u, SD, not aim and vfx >= ct and benefit_ora, vfx], Vector2(shx, shy))
	else:
		tribune.disegna(w, b_y, b_h, u, SD, not aim and vfx >= ct and benefit_ora, vfx)
	var sw: int = _ri(2.6 * u)
	var off: int = _ri(fposmod(SD * u * 1.4, sw * 2.0))
	var scorrimento: int = _ri(SD * u * 1.4)
	var strisce: bool = Stadio.field_kind(g, Stadio.venue_now(g)) > 0
	if prato_a_parte.is_valid():
		prato_a_parte.call([w, h, u, gt, sw, off, scorrimento, strisce, pal], Vector2(shx, shy))
	else:
		disegna_prato(p, w, h, u, gt, sw, off, scorrimento, strisce, pal)
	if greatest:
		DisegnoGreatest.fuori_campo(self, u, gt, cx, w, h, jump, SD)
	var benefit: bool = false
	var result: String = ""
	var plates: Array = []
	var impact: Variant = null
	if jump:
		var win_a: bool = cs["out"] is String and cs["out"] == "att"
		var A: GiocatoreSim = sp["a"]
		var Dd: GiocatoreSim = sp["d"]
		var ax: int = _ri(cx - 0.8 * u)
		var dxp: int = _ri(cx + 0.8 * u)
		var lean: float = 0.3
		var hi: float = 1.16 if win_a else 0.93
		var lo: float = 0.46 if win_a else 0.66   # presa: chi prende sale molto piu' dell'altro; disco respinto: differenza piccola come prima
		var lifts: Callable = func(j: float) -> Dictionary:
			var pk: float = MathJs.pow(sin(PI * j), 0.7)
			return {"a": pk * (hi if win_a else lo), "d": pk * (lo if win_a else hi)}
		var run: Dictionary = {"a": run_a, "d": run_d}
		var both: bool = run_a and run_d
		var bob: float = sin(cs["t"] * 7.0) * 0.04
		var TK: float = 0.16
		var t0: float = cs.get("res_t0", cs["t"])
		var spot: Dictionary = {"a": _ri(cx - 0.7 * u) if both else ax, "d": _ri(cx + (0.25 if both else -0.05) * u) if run_d else dxp}
		var gyk: Dictionary = {"a": gy, "d": gy + _ri(0.45 * u) if (run_d and both) else gy}
		var huk: Dictionary = {"a": u, "d": u * 1.06 if (run_d and both) else u}
		var far: Callable = func(tm: float) -> float: return 1.5 if both else ((3.0 - 2.0 * clampf(tm / 1.6, 0.0, 1.0)) if greatest else 3.4 - 1.4 * clampf(tm / 2.4, 0.0, 1.0))   # distanza dal punto di stacco mentre corre (in u)
		var jst: Callable = func(k: String, v: float) -> Dictionary:   # posizione, anca, posa e inclinazione del giocatore k al tempo v dello stacco (v<0: attesa)
			var x0: float = spot[k]
			var amp: float = hi if ((k == "a") == win_a) else lo
			if not run[k]:
				var fc: int = 1 if k == "a" else -1
				if v < 0.0:
					return {"x": x0, "hip": 0.9 + (bob if k == "a" else -bob), "pose": "ready", "rot": 0.0, "fc": fc, "tt": c["t"]}
				return {"x": x0, "hip": 0.9 + lifts.call(clampf(v / 0.72, 0.0, 1.0))[k], "pose": "up", "rot": lean, "fc": fc, "tt": c["t"]}
			var rt: float = (SD * 11.0 + (0.0 if k == "a" else 1.3)) if both else c["t"] * 11.0
			if v < 0.0:
				return {"x": x0 - far.call(c["t"]) * u, "hip": 0.9, "pose": "run", "rot": 0.0, "fc": 1, "tt": rt}
			var x: float = lerpf(x0 - far.call(t0) * u, x0, clampf(v / ct, 0.0, 1.0)) + 0.3 * u * maxf(0.0, v - ct)
			if v < TK:
				return {"x": x, "hip": 0.9, "pose": "run", "rot": 0.12, "fc": 1, "tt": rt}   # ultimi passi di corsa
			var jr: float = clampf((v - TK) / (2.0 * (ct - TK)), 0.0, 1.0)   # stacco in corsa: il punto piu' alto e' nell'istante del contatto
			return {"x": x, "hip": 0.9 + MathJs.pow(sin(PI * jr), 0.7) * amp, "pose": "up", "rot": lean + 0.12, "fc": 1, "tt": c["t"]}
		var wk: String = "a" if win_a else "d"
		var v: float = -1.0 if aim else vt
		var za: Dictionary = jst.call("a", v)
		var zd: Dictionary = jst.call("d", v)
		if greatest:
			za = DisegnoGreatest.ritocca(za, c, true, vtn, ct, u)   # dopo la presa: carica e bracciata del lancio
		var solo: bool = Js.vero(sp.get("solo"))   # nel Greatest chi salta e' solo (nessun difensore)
		if not aim and not tieni:
			for gk in [3, 2, 1]:
				var vg: float = vt - gk * 0.045
				if vg <= 0.0:
					continue
				var al: float = 0.1 + (3 - gk) * 0.07
				for par in ([["a", A]] if solo else [["a", A], ["d", Dd]]):
					var z: Dictionary = jst.call(par[0], vg)
					disegna_atleta(z["x"], gyk[par[0]], z["hip"], z["fc"], z["pose"], z["rot"], z["tt"], huk[par[0]], al, true, par[1])
		for par2 in ([["a", za, A]] if solo else [["a", za, A], ["d", zd, Dd]]):
			var z2: Dictionary = par2[1]
			disegna_atleta(z2["x"], gyk[par2[0]], z2["hip"], z2["fc"], z2["pose"], z2["rot"], z2["tt"], huk[par2[0]], null, false, par2[2])
		_disegna_atleti()
		var wz: Dictionary = jst.call(wk, ct)
		var C: Dictionary = Atleta.held_at(wz["x"], gyk[wk], wz["hip"], wz["fc"], wz["rot"], huk[wk], "up")   # il disco arriva nella mano di chi lo tocca, nell'istante del contatto
		var wcur: Dictionary = za if win_a else zd
		var P0: Vector2 = Vector2(cx - W * 0.38, gy - 5.4 * u)
		var P1: Vector2 = Vector2(cx - W * 0.14, gy - 6.4 * u)
		var dp: Dictionary
		var pd: Variant = null
		if aim:
			pd = clampf(c["t"] / 2.7, 0.0, 0.88)
			var b0: Vector2 = bez(P0, P1, Vector2(C["x"], C["y"]), pd)
			dp = {"x": b0.x, "y": b0.y}
		elif vt < ct:
			pd = 0.88 + 0.12 * (vt / ct)
			var b1: Vector2 = bez(P0, P1, Vector2(C["x"], C["y"]), pd)
			dp = {"x": b1.x, "y": b1.y}
		elif win_a and greatest and DisegnoGreatest.lanciato(c):
			dp = {"volo": Atleta.held_at_arm(wcur["x"], gyk["a"], wcur["hip"], wcur["fc"], wcur["rot"], huk["a"], wcur["pose"])}   # rilanciato: parte dalla mano
		elif win_a:
			dp = {"held": [wcur["x"], gyk["a"], wcur["hip"], wcur["fc"], wcur["rot"], huk["a"], wcur["pose"], A]}
		else:
			var t2: float = vt - ct
			dp = {"x": C["x"] + u * 5.5 * t2, "y": minf(gy - 0.2 * u, C["y"] - u * 3.2 * t2 + 0.5 * u * 16.0 * t2 * t2)}
		if pd != null:
			_scia(P0, P1, Vector2(C["x"], C["y"]), pd)
		if dp.has("volo"):
			DisegnoGreatest.volo(self, c, Vector2((dp["volo"] as Dictionary)["x"], (dp["volo"] as Dictionary)["y"]), gy, u)
		elif dp.has("held"):
			var hd: Array = dp["held"]
			Atleta.held_disc(p, hd[0], hd[1], hd[2], hd[3], hd[4], hd[5], hd[6], hd[7], c["t"] * 9.0, greatest and int(c["stage"]) == 2)
		else:
			Atleta.disc_sprite(p, dp["x"], dp["y"], 0.17 * u, c["t"] * 9.0)
		plates = [{"x": cx - 2.7 * u, "p": A, "col": kits[A.t].get("man", kits[A.t]["shirt"])}, {"x": cx + 2.7 * u, "p": Dd, "col": kits[Dd.t].get("man", kits[Dd.t]["shirt"])}]
		if greatest:
			plates = [plates[0]]   # chi salta e' solo
		impact = C
		if not aim:
			benefit = (A.t if win_a else Dd.t) == 0
			result = "Presa in salto!" if win_a else "Bloccato in salto!"
	elif sp["kind"] == "dive2":
		var Aa: GiocatoreSim = sp["a"]
		var Dd2: GiocatoreSim = sp["d"]
		var out: Variant = c["out"] if c["out"] is String else ""
		var win: Variant = Aa if out == "att" else (Dd2 if out == "def" else null)
		var Tt: Vector2 = Vector2(cx + 0.9 * u, gy - 0.88 * u)
		var P0b: Vector2 = Vector2(cx - W * 0.42, gy - 3.6 * u)
		var P1b: Vector2 = Vector2(cx - W * 0.1, gy - 3.4 * u)
		var gy_of: Callable = func(who: GiocatoreSim) -> int: return gy if who == Aa else gy + _ri(0.5 * u)
		var hu_of: Callable = func(who: GiocatoreSim) -> float: return u if who == Aa else u * 1.06
		var arrivo_a: float = Atleta.dive_at(Tt.x, u)
		var arrivo_d: float = Atleta.dive_at(Tt.x, u * 1.06)
		var dpose: Callable = func(who: GiocatoreSim, vv: float) -> Dictionary:   # chi arriva tardi resta piu' indietro
			var xs: float = cx - (2.5 if who == Aa else 2.8) * u
			var end: float = ((0.0 if who == win else 0.9) if win != null else 0.54) * u
			return Atleta.dive_mo(vv, xs, (arrivo_a if who == Aa else arrivo_d) - end, SD * 11.0 + (0.0 if who == Aa else 1.3))
		var vq: float = -1.0 if aim else vt
		var dps: Dictionary = {"a": dpose.call(Aa, vq), "d": dpose.call(Dd2, vq)}
		for who in [Aa, Dd2]:   # prima tutte le scie, poi i corpi: le scie di uno non coprono l'altro
			var dz: Dictionary = dps["a"] if who == Aa else dps["d"]
			var hu: float = hu_of.call(who)
			var gyw: int = gy_of.call(who)
			if not aim and vt < 0.75:
				for gk in [3, 2, 1]:
					var qq: Dictionary = dpose.call(who, vt - gk * 0.04)
					if vt - gk * 0.04 <= 0.0:
						continue
					disegna_atleta(qq["dx"], gyw, qq["hip"], 1, qq["pose"], qq["rot"], c["t"], hu, 0.1 + (3 - gk) * 0.07, true, who)
				for k in 5:
					var yy: int = _ri(gyw - (0.2 + k * 0.2) * u)
					var xx: int = _ri(dz["dx"] - u * (0.6 + ((k * 37) % 7) / 7.0 * 1.2))
					var ln: int = _ri(u * (0.8 + ((k * 53) % 5) / 5.0))
					_comandi_atleti.append(Vector3i(xx - ln, yy, ln))
		for who2 in [Aa, Dd2]:
			var dz2: Dictionary = dps["a"] if who2 == Aa else dps["d"]
			disegna_atleta(dz2["dx"], gy_of.call(who2), dz2["hip"], 1, dz2["pose"], dz2["rot"], (SD * 11.0 + (0.0 if who2 == Aa else 1.3)) if dz2["pose"] is String and dz2["pose"] == "run" else c["t"], hu_of.call(who2), null, false, who2)
		_disegna_atleti()
		var Ce: Vector2
		if win != null:
			var zz: Dictionary = dpose.call(win, Atleta.DV_CT)
			var ha: Dictionary = Atleta.held_at(zz["dx"], gy_of.call(win), zz["hip"], 1, zz["rot"], hu_of.call(win), zz["pose"])
			Ce = Vector2(ha["x"], ha["y"])   # punto della presa: la mano di chi arriva prima
		else:
			Ce = Tt
		var dp2: Dictionary
		var pd2: Variant = null
		if aim:
			pd2 = clampf(c["t"] / 2.7, 0.0, 0.85)
			var q0: Vector2 = bez(P0b, P1b, Ce, pd2)
			dp2 = {"x": q0.x, "y": q0.y}
		elif vt < ct:
			pd2 = 0.85 + 0.15 * (vt / ct)
			var q1: Vector2 = bez(P0b, P1b, Ce, pd2)
			dp2 = {"x": q1.x, "y": q1.y}
		elif win != null:
			var zw: Dictionary = dps["a"] if win == Aa else dps["d"]
			dp2 = {"held": [zw["dx"], gy_of.call(win), zw["hip"], 1, zw["rot"], hu_of.call(win), zw["pose"], win]}
		else:
			var t3: float = vt - ct
			dp2 = {"x": Tt.x + u * 3.0 * t3, "y": minf(gy - 0.15 * u, Tt.y + u * 5.0 * t3 * t3)}
		if pd2 != null:
			_scia(P0b, P1b, Ce, pd2)
		if dp2.has("held"):
			var hd2: Array = dp2["held"]
			Atleta.held_disc(p, hd2[0], hd2[1], hd2[2], hd2[3], hd2[4], hd2[5], hd2[6], hd2[7], c["t"] * 9.0)
		else:
			Atleta.disc_sprite(p, dp2["x"], dp2["y"], 0.17 * u, c["t"] * 9.0)
		if not aim and vt > 0.4:
			_polvere(vt, [Vector2((dps["a"])["dx"], gy_of.call(Aa)), Vector2((dps["d"])["dx"], gy_of.call(Dd2))], u)
		plates = [{"x": cx - 2.2 * u, "p": Aa, "col": kits[Aa.t].get("man", kits[Aa.t]["shirt"])}, {"x": cx + 2.2 * u, "p": Dd2, "col": kits[Dd2.t].get("man", kits[Dd2.t]["shirt"])}]
		impact = Ce if win != null else null
		if not aim:
			benefit = (win.t == 0) if win != null else Dd2.t == 0
			result = "Presa in tuffo!" if out == "att" else ("Blocco in tuffo!" if out == "def" else "Tuffi mancati")
	else:
		var dv: GiocatoreSim = sp["diver"]
		var ok: bool = cs["out"] is bool and cs["out"]
		var xs2: float = cx - 2.6 * u
		var Tt2: Vector2 = Vector2(cx + 0.9 * u, gy - 0.88 * u)
		var E: Vector2 = Tt2 if ok else Vector2(Tt2.x + 1.5 * u, Tt2.y + 0.25 * u)
		var P0c: Vector2 = Vector2(cx - W * 0.42, gy - 3.6 * u)
		var P1c: Vector2 = Vector2(cx - W * 0.1, gy - 3.4 * u)
		var arrivo: float = Atleta.dive_at(Tt2.x, u)
		var dpose2: Callable = func(vv: float) -> Dictionary: return Atleta.dive_mo(vv, xs2, arrivo, SD * 11.0)
		var dpz: Dictionary = dpose2.call(-1.0 if aim else vt)
		if greatest:
			dpz = DisegnoGreatest.ritocca(dpz, c, false, vtn, ct, u)   # dopo la presa: carica e bracciata del lancio
		if not aim and vt < 0.75 and not tieni:
			for gk in [3, 2, 1]:
				var qq2: Dictionary = dpose2.call(vt - gk * 0.04)
				if vt - gk * 0.04 <= 0.0:
					continue
				disegna_atleta(qq2["dx"], gy, qq2["hip"], 1, qq2["pose"], qq2["rot"], c["t"], u, 0.1 + (3 - gk) * 0.07, true, dv)
			for i in 7:
				var yy2: int = _ri(gy - (0.2 + i * 0.17) * u)
				var l: int = _ri(u * (0.8 + ((i * 53) % 5) / 5.0 * 1.2))
				var xx2: int = _ri(dpz["dx"] - u * (0.6 + ((i * 37) % 7) / 7.0 * 1.2))
				_comandi_atleti.append(Vector3i(xx2 - l, yy2, l))
		disegna_atleta(dpz["dx"], gy, dpz["hip"], 1, dpz["pose"], dpz["rot"], (SD * 11.0) if (dpz["pose"] is String and dpz["pose"] == "run") else c["t"], u, null, false, dv)
		var rs: float = 1.0 if aim else clampf(1.0 - vt / 0.7, 0.0, 1.0)
		if sp.has("ricevitore"):
			disegna_atleta(Tt2.x + 0.6 * u, gy, 0.9, -1, "ready", 0.0, c["t"], u, null, false, sp["ricevitore"])
		elif Js.vero(sp.get("chase")):   # l'avversario che insegue c'e' solo se era vicino in campo
			var chi: ChiStacco = ChiStacco.new()
			chi.t = 1 - dv.t
			chi.look = Aspetto.make_look("comp" + str(dv.t) + dv.name, false)
			disegna_atleta(xs2 - 1.2 * u + (0.0 if aim else vt * u * 2.2), gy + _ri(0.55 * u), 0.9, 1, "run" if rs > 0.15 else "ready", 0.0, (SD * 11.0 + 1.3) if rs > 0.15 else c["t"], u * 1.07, null, false, chi)
		_disegna_atleti()
		if ok:
			var z3: Dictionary = dpose2.call(Atleta.DV_CT)
			var ha3: Dictionary = Atleta.held_at(z3["dx"], gy, z3["hip"], 1, z3["rot"], u, z3["pose"])
			E = Vector2(ha3["x"], ha3["y"])   # presa: il disco arriva nella mano
		var dp3: Dictionary
		var pd3: Variant = null
		if aim:
			pd3 = clampf(c["t"] / 2.7, 0.0, 0.85)
			var r0: Vector2 = bez(P0c, P1c, E, pd3)
			dp3 = {"x": r0.x, "y": r0.y}
		elif vt < ct:
			pd3 = 0.85 + 0.15 * (vt / ct)
			var r1: Vector2 = bez(P0c, P1c, E, pd3)
			dp3 = {"x": r1.x, "y": r1.y}
		elif ok and greatest and DisegnoGreatest.lanciato(c):
			dp3 = {"volo": Atleta.held_at_arm(dpz["dx"], gy, dpz["hip"], 1, dpz["rot"], u, dpz["pose"])}   # rilanciato: parte dalla mano
		elif ok:
			dp3 = {"held": [dpz["dx"], gy, dpz["hip"], 1, dpz["rot"], u, dpz["pose"], dv]}
		else:
			var t4: float = vt - ct
			dp3 = {"x": E.x + u * 3.0 * t4, "y": minf(gy - 0.15 * u, E.y + u * 5.0 * t4 * t4)}
		if pd3 != null:
			_scia(P0c, P1c, E, pd3)
		if dp3.has("volo"):
			DisegnoGreatest.volo(self, c, Vector2((dp3["volo"] as Dictionary)["x"], (dp3["volo"] as Dictionary)["y"]), gy, u)
		elif dp3.has("held"):
			var hd3: Array = dp3["held"]
			Atleta.held_disc(p, hd3[0], hd3[1], hd3[2], hd3[3], hd3[4], hd3[5], hd3[6], hd3[7], c["t"] * 9.0, greatest and int(c["stage"]) == 2)
		else:
			Atleta.disc_sprite(p, dp3["x"], dp3["y"], 0.17 * u, c["t"] * 9.0)
		if not aim and vt > 0.4 and not tieni:
			_polvere(vt, [Vector2(dpz["dx"], gy)], u)
		plates = [{"x": cx - 1.6 * u, "p": dv, "col": kits[dv.t].get("man", kits[dv.t]["shirt"])}]
		impact = Vector2(E.x, E.y) if ok else Vector2(Tt2.x, Tt2.y)
		if not aim:
			benefit = (dv.t if ok else 1 - dv.t) == 0
			result = ("Presa in tuffo!" if Js.vero(sp.get("att")) else "Blocco in tuffo!") if ok else "Tuffo mancato"
	if greatest:
		var es: Dictionary = DisegnoGreatest.esito(c)   # l'esito del Greatest dipende da tutte e due le barre
		benefit = es["benefit"]
		result = es["result"]
	benefit_ora = benefit
	# impatto: anello e raggi a pixel
	if impact != null and not aim and vtn >= ct and vtn - ct < 0.4:
		var kk: float = (vtn - ct) / 0.4
		var imp: Vector2 = Vector2(impact["x"], impact["y"]) if impact is Dictionary else (impact as Vector2)
		var ix: int = _ri(imp.x)
		var iy: int = _ri(imp.y)
		var r: int = _ri(u * (0.3 + kk * 1.4))
		p.pring(ix, iy, r, _ri(r * 0.8), "#ffffff" if kk < 0.5 else "#fff3b0", 2 if kk < 0.6 else 1)
		for i in 10:
			var an: float = i * 0.6283 + 0.2
			var r0b: float = u * (0.45 + kk * 0.8)
			var r1b: float = u * (0.75 + kk * 1.7)
			p.pline(ix + cos(an) * r0b, iy + sin(an) * r0b, ix + cos(an) * r1b, iy + sin(an) * r1b, "#ffe27a", 2)
	if tela is CanvasItem:
		(tela as CanvasItem).draw_set_transform(Vector2.ZERO)
	# lampo all'impatto e bande nere
	if cv >= ct and cv < ct + 0.12:
		p.px(0, 0, w, h, "rgba(255,255,255,%s)" % Js.to_fixed(0.3 * (1.0 - (cv - ct) / 0.12), 3))
	var bar: int = _ri(h * 0.07 * ease_out(clampf(c["t"] / 0.35, 0.0, 1.0)) * (clampf(1.0 - (c["rt"] - 1.15) / 0.25, 0.0, 1.0) if c["phase"] == "res" else 1.0))
	p.px(0, 0, w, bar, "#000")
	p.px(0, h - bar, w, bar, "#000")
	# titolo e nomi
	var ta: float = clampf(1.0 - (c["t"] - 0.9) / 0.5, 0.0, 1.0) * ease_out(clampf(c["t"] / 0.3, 0.0, 1.0))
	if greatest:
		DisegnoGreatest.titolo(self, c, cx, h)
	elif ta > 0.0 and c["phase"] == "aim":
		_testo("Salto" if jump else "Tuffo", cx, h * 0.27, _ri(h * 0.085), "#fff", ta)
	for pl in plates:
		var nome: String = pl["p"].name
		var tw: int = Pittore.ptw(nome, "p")
		var pw2: int = tw + 22
		var ph: int = 14
		var x0: int = _ri(pl["x"] - pw2 / 2.0)
		if greatest:
			x0 = _ri(w * 0.02)   # il nome sta in alto a sinistra: la scritta GREATEST sale e non copre chi salta
		var y0: int = _ri(h * 0.085)
		p.pbox(x0, y0, pw2, ph, Pittore.OUT)
		p.pbox(x0 + 1, y0 + 1, pw2 - 2, ph - 2, "#232b4a")
		p.px(x0 + 4, y0 + 4, 6, 6, Pittore.OUT)
		p.px(x0 + 5, y0 + 5, 4, 4, pl["col"])
		p.ptext(nome, x0 + 13, y0 + 3, {"f": "p", "a": "l", "c": "#fff", "o": false})
	if not aim_r and vfx >= ct and (not greatest or ((int(c["stage"]) == 2 or vtn >= ct) and not benefit)):   # nel Greatest riuscito niente scritta verde
		var age: float = vfx - ct
		var dy: float = h * 0.13 if greatest else 0.0   # nel Greatest la scritta in alto resta e l'esito scende
		p.px(0, _ri(h * 0.17 + dy), w, _ri(h * 0.13), "rgba(22,26,43,%s)" % Js.to_fixed(0.55 * minf(1.0, age * 5.0), 3))
		_testo(result, cx, h * 0.235 + dy, _ri(h * 0.1), "#6dff9e" if benefit else "#ff8a8a", 1.0)
	if c["timing"] and (aim_r or c["locked"]):
		_barra(c, w, h)


## Un giocatore che non e' in campo (l'avversario che insegue nel tuffo): solo squadra e aspetto.
class ChiStacco:
	extends RefCounted
	var t: int = 0
	var look: Dictionary = {}
