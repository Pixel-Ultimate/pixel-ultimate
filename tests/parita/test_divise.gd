extends Collaudo
## Parita' delle divise a motivi (Equipaggiamento) e Oro Nero (premi): omini in partita e in tuffo, e omini delle scene ravvicinate, pixel per pixel.
## Riferimento: tests/riferimenti/divise.json (tools/parita/genera-divise.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


class Chi:
	extends RefCounted
	var t: int = 0
	var look: Dictionary = {}


func _atteso(b64: String) -> PackedByteArray:
	var img: Image = Image.new()
	img.load_png_from_buffer(Marshalls.base64_to_raw(b64))
	img.convert(Image.FORMAT_RGB8)
	return img.get_data()


func _omini(tela: TelaImmagine) -> DisegnoOmini:
	tela.draw_rect(Rect2(0, 0, 64, 64), Color("#3a7d3a"))
	var pit: Pittore = Pittore.new(null)
	pit.tela = tela
	var d: DisegnoOmini = DisegnoOmini.new(pit, CameraPartita.new(), Effetti.new())
	d.pal = Stadio.PAL_BASE
	return d


func test_omini_in_partita() -> void:
	var r: Dictionary = Riferimenti.carica("divise")
	var male: Array[String] = []
	for c in r["omini"]:
		var tela: TelaImmagine = TelaImmagine.new(64, 64)
		var d: DisegnoOmini = _omini(tela)
		d._tick = float(c["tick"])
		d.puppet(32, 50, r["kit"][int(c["k"])], r["look"][int(c["l"])], int(c["f"]), str(c["p"]), float(c["ph"]), float(c["run"]), float(c["arm"]), {"view": int(c["view"]), "ca": -1.0, "hero": null, "sc": 1})
		var n: int = tela.diversi(_atteso(c["png"]), 2)
		if n > 0:
			male.append("kit %d %s tick %s: %d pixel" % [int(c["k"]), c["p"], str(c["tick"]), n])
	ok("%d omini con motivi e divisa Oro Nero uguali alla PWA" % (r["omini"] as Array).size(), male.is_empty(), "; ".join(male.slice(0, 6)))
	male.clear()
	for c in r["tuffi"]:
		var tela2: TelaImmagine = TelaImmagine.new(64, 64)
		_omini(tela2).puppet_dive(32, 50, r["kit"][int(c["k"])], r["look"][int(c["k"]) % 4], int(c["d"]), 6)
		var n2: int = tela2.diversi(_atteso(c["png"]), 2)
		if n2 > 0:
			male.append("kit %d verso %d: %d pixel" % [int(c["k"]), int(c["d"]), n2])
	ok("%d tuffi con motivi uguali alla PWA" % (r["tuffi"] as Array).size(), male.is_empty(), "; ".join(male.slice(0, 6)))


func test_scene_ravvicinate() -> void:
	var r: Dictionary = Riferimenti.carica("divise")
	var at: Atleta = Atleta.new()
	var male: Array[String] = []
	for c in r["atleti"]:
		var side: int = int(c["side"])
		var kit: Dictionary = (r["kit"][int(c["k"])] as Dictionary).duplicate()
		if Js.vero(kit.get("oro")):
			kit["lp"] = DisegnoOmini.oro_lampo(float(c["tick"]) * 0.8, side * 0.9)
		var chi: Chi = Chi.new()
		chi.t = side
		chi.look = r["look"][int(c["l"])]
		var res: Dictionary = at.rasterizza([kit, kit], int(c["face"]), str(c["pose"]), float(c["rot"]), float(c["tt"]), float(c["hu"]), false, chi)
		var suo: PackedByteArray = Marshalls.base64_to_raw(c["px"])
		var mio: PackedByteArray = res["data"]
		var n: int = 0
		if mio.size() != suo.size():
			n = -1
		else:
			for i in range(0, suo.size(), 4):
				if suo[i + 3] != mio[i + 3] or (suo[i + 3] != 0 and (suo[i] != mio[i] or suo[i + 1] != mio[i + 1] or suo[i + 2] != mio[i + 2])):
					n += 1
		if n != 0:
			male.append("kit %d %s tick %s: %d pixel" % [int(c["k"]), c["pose"], str(c["tick"]), n])
	ok("%d omini delle scene con motivi e riflesso uguali alla PWA" % (r["atleti"] as Array).size(), male.is_empty(), "; ".join(male.slice(0, 6)))


func test_divisa_oro_in_partita() -> void:
	var s: MatchSim = MatchSim.new()
	var prima: Dictionary = Stadio.kit_premi
	Stadio.kit_premi = Stadio.KIT_ORO
	s.g.in_match = true
	s.g.my_name = "Alfa"
	s.g.opp_name = "Beta"
	var con: Dictionary = Stadio.match_look(s.g)
	Stadio.kit_premi = {}
	var senza: Dictionary = Stadio.match_look(s.g)
	Stadio.kit_premi = prima
	ok("chi ha il premio gioca in Oro Nero, l'avversaria no", con["uni"][0]["shirt"] == "#282331" and Js.vero(con["uni"][0]["oro"]) and not Js.vero(con["uni"][1].get("oro")) and not Js.vero(senza["uni"][0].get("oro")), str(con["uni"][0]))
	s.chiudi()
