extends Collaudo
## Parita' delle scene laterali (salto e tuffo) con la PWA (20-ui/03-stacchi.js): gli omini a pixel (Atleta) pixel per pixel, le posizioni di mano e disco.
## Riferimento: tests/riferimenti/grafica_cartelloni.json, voci «atleti» e «mani» (tools/parita/genera-grafica.js).

var _r: Dictionary = {}

const LOOKS: Array = [
	{"skin": "#f0c9a4", "hair": "#3a2616", "style": 0}, {"skin": "#c68642", "hair": "#e0b040", "style": 3, "bw": 1.1}, {"skin": "#8d5524", "hair": "#161616", "style": 2},
	{"skin": "#f0c9a4", "hair": "#8a3a1a", "style": 4, "bw": 0.9}, {"skin": "#c68642", "hair": "#3a2616", "style": 1}]
const SQUADRA: Array = [0, 1, 0, 1, 0]


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _ref() -> Dictionary:
	if _r.is_empty():
		_r = Riferimenti.carica("grafica_cartelloni")
	return _r


static func _pose(d: Dictionary) -> Variant:
	if d.has("dm"):
		return Atleta.dive_mo(float(d["dm"]["v"]), float(d["dm"]["xs"]), float(d["dm"]["xc"]), float(d["dm"]["tt"]))["pose"]
	return d["p"]


class Chi:
	extends RefCounted
	var t: int = 0
	var look: Dictionary = {}


func test_atleti() -> void:
	var male: Array[String] = []
	var kits: Array = [Stadio.UNI_BASE[0].duplicate(), Stadio.UNI_BASE[1].duplicate()]
	var at: Atleta = Atleta.new()
	var n: int = 0
	for i in _ref()["atleti"].size():
		var c: Dictionary = _ref()["atleti"][i]
		var rec: RegistratorePittore = RegistratorePittore.new()
		var who: Chi = Chi.new()
		who.t = SQUADRA[int(c["w"])]
		who.look = LOOKS[int(c["w"])]
		at.disegna(rec, kits, 300.4, 150.0, float(c["hip"]), int(c["face"]), _pose(c["d"]), float(c["rot"]), float(c["tt"]), float(c["hu"]), c.get("alpha"), c["ghost"], who)
		var righe: PackedStringArray = PackedStringArray()
		for k in rec.chiamate:
			righe.append(rec.canonica(k))
		var res: Array = [rec.chiamate.size(), RegistratorePittore.fnv(";".join(righe))]
		n += 1
		if not Riferimenti.conferma(res, c, "res"):
			male.append("caso %d (%s): %s invece di %s" % [i, str(c["d"]), str(res), str(c["res"])])
			if OS.get_environment("ATLETA_DETTAGLIO") == str(i):
				for k in rec.chiamate:
					print("DETT ", rec.canonica(k))
	ok("%d omini a pixel delle scene (pose, divise, teste, scie) uguali alla PWA" % n, male.is_empty(), "; ".join(male.slice(0, 4)))


func test_mani_e_disco() -> void:
	var male: Array[String] = []
	for c in _ref()["mani"]:
		var pose: Variant = c["pose"]
		if pose == "FLY":
			pose = Atleta.SK_FLY
		elif pose == "FLYD":
			pose = Atleta.sk_fly_d()
		var h: Dictionary = Atleta.hand_pos(float(c["x"]), float(c["gy"]), float(c["hip"]), int(c["face"]), float(c["rot"]), float(c["hu"]), pose)
		var t: Dictionary = Atleta.held_at(float(c["x"]), float(c["gy"]), float(c["hip"]), int(c["face"]), float(c["rot"]), float(c["hu"]), pose)
		var ottenuto: Array = [h["x"], h["y"], t["x"], t["y"], t["hx"], t["hy"], Atleta.dive_at(80.0, float(c["hu"]))]
		var atteso: Array = [c["h"][0], c["h"][1], c["t"][0], c["t"][1], c["t"][2], c["t"][3], c["at"]]
		for k in atteso.size():
			if absf(float(ottenuto[k]) - float(atteso[k])) > 1e-9:
				male.append("%s: %s invece di %s" % [str(c["pose"]), str(ottenuto), str(atteso)])
				break
	ok("%d posizioni di mano e disco preso uguali alla PWA" % _ref()["mani"].size(), male.is_empty(), "; ".join(male.slice(0, 3)))


## La parità della scena intera usa il registro. Qui confrontiamo anche
## la fila composta per lo schermo con i singoli rettangoli di quel registro.
class ProvaTribuna extends Node2D:
	var diverse: Array = []
	var verifiche: int = 0

	func _draw() -> void:
		var sc: Scena = Scena.new()
		sc.uni = Stadio.UNI_BASE
		sc.cam = CameraPartita.new()
		sc.cam.vw = 422
		sc.v = {"v": "N", "my": 0.5, "big": true, "fill": 0.9}
		sc.land = "US"
		for meteo in 3:
			sc.wx = meteo
			var tr: TribuneStacco = TribuneStacco.new(sc, Pubblico.new(sc), null, null)
			# Una fila preparata prima del disegno deve produrre gli stessi pixel del registro.
			sc.lv = 5
			for i in 10:
				tr.prepara_posti()
			if tr._figure_per_fila.get(0, {}).is_empty():
				diverse.append([meteo, "nessuna figura preparata"])
			for passo: float in [0.0, 0.25, 0.5, 0.75, 1.25, 13.5, 45.75, 46.25, 46.5, 46.75]:
				sc.tick += 0.07
				var opzioni: Dictionary = {"seated": true, "aisle": 137, "mosaic": true, "cheer": passo == 46.25, "t": sc.tick}
				var reg: RegistroDisegno = RegistroDisegno.new()
				sc.p = Pittore.new(reg)
				tr.tifosi(5, 410, 20, 0, passo, opzioni)
				var attesa: Image = Image.create_empty(422, 21, false, Image.FORMAT_RGBA8)
				for j in reg.rett.size():
					attesa.fill_rect(Rect2i(reg.rett[j]), reg.colori[j])
				sc.p = Pittore.new(self)
				tr.tifosi(5, 410, 20, 0, passo, opzioni)
				var origine: int = Scena.ri(-passo)
				var fila: TribuneStacco.Fila = tr._file[1 + int(signf(origine + passo))]
				var vista: Image = Image.create_empty(422, 21, false, Image.FORMAT_RGBA8)
				var x: int = fila._x - fila._origine + origine - 3
				vista.blit_rect(fila._immagine, Rect2i(0, 0, 422 - x, 21), Vector2i(x, 0))
				if attesa.get_data() != vista.get_data():
					diverse.append([meteo, passo])
				verifiche += 1


func test_scorrimento_tribuna() -> void:
	var prova: ProvaTribuna = ProvaTribuna.new()
	albero.root.add_child(prova)
	await albero.process_frame
	await albero.process_frame
	ok("tribuna, corridoi e bandiere coincidono durante la corsa e l'esultanza", prova.verifiche >= 30 and prova.diverse.is_empty(), str(prova.diverse))
	prova.free()


func _giocatore(t: int, i: int, nome: String) -> GiocatoreSim:
	var q: GiocatoreSim = GiocatoreSim.new()
	q.t = t
	q.i = i
	var n: int = i + t * 3
	q.look = {"skin": ["#f0c9a4", "#c68642", "#8d5524"][n % 3], "hair": ["#3a2616", "#e0b040", "#161616", "#8a3a1a"][n % 4], "style": n % 5}
	q.name = nome
	return q


## Una scena intera (sfondo, prato, omini, disco, barra, testi): gli stessi stati della PWA, chiamata per chiamata (somme di controllo ogni 25).
func test_scene_intere() -> void:
	var male: Array[String] = []
	var paralleli: AtletiInParallelo = AtletiInParallelo.new()
	var chiamate: int = 0
	var nomi: Array = ["Cesare", "Davide", "Elio", "Fabio"]
	var tot: int = _ref()["scene"].size()
	for idx in tot:
		var c: Dictionary = _ref()["scene"][idx]
		var rec: RegistratorePittore = RegistratorePittore.new()
		var cam: CameraPartita = CameraPartita.new()
		cam.s = 4.6
		cam.cx = 100
		cam.oyi = 40
		cam.vw = 422
		cam.vh = 205
		cam.bar = 12
		var sc: Scena = Scena.new()
		sc.cam = cam
		sc.p = rec
		var g: StatoPartita = StatoPartita.new()
		g.wx = float(c["wx"])
		g.in_match = true
		g.drill = null
		g.mode = "cine"
		g.vn = c["vn"]
		sc.g = g
		sc.pal = c["pal"]
		sc.uni = Stadio.UNI_BASE
		sc.v = c["vn"]
		sc.lv = Stadio.vn_lv(sc.v)
		sc.wx = int(c["wx"])
		sc.land = str(c["land"])
		sc.tick = 0.0
		sc.fx = Effetti.new()
		var pub: Pubblico = Pubblico.new(sc)
		pub.diretto = true
		var trib: Tribune = Tribune.new(sc, pub)
		var cart: Cartelloni = Cartelloni.new(sc)
		var fx: Effetti = Effetti.new()
		fx.rng = Rng.new(900 + idx)
		var ds: DisegnoStacco = DisegnoStacco.new(rec, sc, TribuneStacco.new(sc, pub, trib, cart), cam, fx)
		ds.g = g
		ds.pal = c["pal"]
		ds.kits = [Stadio.UNI_BASE[0].duplicate(), Stadio.UNI_BASE[1].duplicate()]
		ds.benefit_ora = c["benefit"]
		var a: GiocatoreSim = _giocatore(0, 1, nomi[(1 + 0) % 4])
		var d: GiocatoreSim = _giocatore(1, 2, nomi[(2 + 1) % 4])
		var spec: Dictionary = {"kind": c["kind"], "a": a, "d": d, "diver": a, "att": c["att"], "run_a": c["runA"], "run_d": c["runD"], "chase": c["chase"], "timing": true}
		var out: Variant = null if (c["out"] is String and c["out"] == "none") else c["out"]
		var cine: Dictionary = {"yw": 0.09, "spec": spec, "t": float(c["t"]), "rt": float(c["rt"]), "phase": c["phase"], "timing": true, "locked": c["locked"], "pos": 0.37, "bonus": float(c["bonus"]),
			"quality": ("Perfetto!" if float(c["bonus"]) >= 1.0 else "Buono") if c["locked"] else "", "out": out, "aim_end": 2.4, "hw": 0.06, "sp": 1.5}
		if c["locked"]:
			cine["lock_t"] = float(c["t"]) - 0.2
		if c["phase"] == "res":
			cine["res_t0"] = float(c["t"])
		# Lo stesso percorso della partita, con le pose preparate in parallelo.
		ds.fornitore = paralleli
		ds.disegna(cine)
		chiamate += rec.chiamate.size()
		var nome: String = "scena %d (%s lv%d %s t=%s rt=%s)" % [idx, c["kind"], c["lv"], c["phase"], str(c["t"]), str(c["rt"])]
		if OS.get_environment("SCENA_DETTAGLIO") == str(idx):
			for k in rec.chiamate.size():
				print("DETT ", rec.canonica(rec.chiamate[k]))
		if rec.chiamate.size() != int(c["n"]):
			male.append("%s: %d chiamate invece di %d" % [nome, rec.chiamate.size(), c["n"]])
			continue
		var somme: Array = rec.somme()
		for k in (c["somme"] as Array).size():
			if int(somme[k]) != int(c["somme"][k]):
				male.append("%s: diverso nelle chiamate %d-%d" % [nome, k * 25, k * 25 + 24])
				break
	ok("%d scene intere (salto, tuffo a due, tuffo; 6 livelli di stadio), %d chiamate di disegno, uguali alla PWA" % [tot, chiamate], male.is_empty(), "; ".join(male.slice(0, 5)))
