extends Collaudo
## Tastiera e controller in partita (PWA: 20-ui/07-tastiera-controller.js) e la carica a pressione con le sue due regolazioni (05-input-impostazioni.js).


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## PWA: chargeDist, timeTo. I tempi del predefinito, gli stessi che da' la formula della PWA: 30 m in 1,4 s, 40 m in 1,9 s, 55 m in 2,7 s.
func test_distanza_della_carica() -> void:
	ok("fino a 20 m alla velocita' iniziale", is_equal_approx(GestiPartita.distanza_carica(0.5, 2, 1), 11.5) and GestiPartita.distanza_carica(-1.0, 2, 1) == 0.0)
	ok("poi rallenta e si ferma a 55 m", GestiPartita.distanza_carica(2.0, 2, 1) < 20.0 + 23.0 * (2.0 - 20.0 / 23.0) and GestiPartita.distanza_carica(9.0, 2, 1) == 55.0)
	var testo: String = SchermataImpostazioni.anteprima_carica(2, 1)
	ok("l'anteprima del predefinito", testo == "20 m in 0,9 s · 30 m in 1,4 s · 40 m in 1,9 s · 55 m in 2,7 s", testo)
	ok("la velocita' scelta conta", GestiPartita.tempo_carica(40.0, 0, 1) > GestiPartita.tempo_carica(40.0, 3, 1))


func _tasto(p: PartitaApp, codice: Key, premuto: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = codice
	e.pressed = premuto
	p._input(e)


## Una partita con il disco in mano a un tuo giocatore, ferma (la muove la prova).
func _partita() -> PartitaApp:
	var p: PartitaApp = (load("res://app/partita/partita.tscn") as PackedScene).instantiate()
	albero.root.add_child(p)
	await albero.process_frame
	p.set_process(false)
	if p.primi != null:   # i Primi passi fermerebbero la partita per spiegare
		p.primi.ferma()
		p.primi = null
	if p.consigli != null:   # e anche i consigli in partita
		p.consigli.attuale = null
		p.consigli = null
	p.sim.g.paused = false
	p.sim.g.primi = null
	var g: StatoPartita = p.sim.g
	g.auto = true
	for i in 3600:
		if g.mode == "play" and g.holder != null and g.holder.t == 0 and g.flight == null and g.freeze <= 0:
			break
		p.sim.punto.update(1.0 / 60.0)
	g.auto = false
	g.zoom_hold = false
	g.walk = null
	return p


func test_tasti_in_partita() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	var h: GiocatoreSim = g.holder
	ok("il disco e' tuo", g.mode == "play" and h != null and h.t == 0)
	# direzione senza compagni nel cono: resta quella premuta; con un compagno vicino si aggancia a lui
	var compagni: Array = p.sim.t[0].filter(func(q: GiocatoreSim) -> bool: return q != h)
	for q in compagni:
		q.x = h.x - 20.0
		q.y = h.y
	var q0: GiocatoreSim = compagni[0]
	q0.x = h.x + 20.0
	q0.y = h.y + 4.0
	_tasto(p, KEY_RIGHT, true)
	ok("la freccia si aggancia al compagno", is_equal_approx(float(p.fisici.angolo_agganciato()), atan2(4.0, 20.0)), str(p.fisici.angolo_agganciato()))
	_tasto(p, KEY_SPACE, true)
	ok("Spazio comincia la carica", p.gesti.drag != null and not p.gesti.drag["sl"] and p.gesti.drag["dir_ok"])
	g.tick += 1.4
	p.gesti.sync_aim_point()
	ok("dopo 1,4 s sono circa 30 m", p.gesti.drag != null and absf(float(p.gesti.drag["d"]) - 30.0) < 1.0, str(p.gesti.drag["d"]) if p.gesti.drag != null else "")
	_tasto(p, KEY_ESCAPE, true)
	ok("Esc annulla il lancio senza mettere la pausa", p.gesti.drag == null and g.flight == null and not p.pannelli.aperto())
	_tasto(p, KEY_SPACE, false)
	_tasto(p, KEY_SPACE, true)
	g.tick += 0.6
	_tasto(p, KEY_SPACE, false)
	ok("rilasciando il disco parte", g.flight != null and int(g.flight["team"]) == 0)
	_tasto(p, KEY_RIGHT, false)
	_tasto(p, KEY_P, true)
	ok("P mette la pausa", p.pannelli.in_pausa() and g.paused == true)
	_tasto(p, KEY_ESCAPE, true)
	ok("Esc la toglie", not p.pannelli.aperto() and g.paused != true)
	p.queue_free()
	await albero.process_frame


func test_lancio_alto_multitouch() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	p.gesti.giu(1, Vector2(400, 180))
	p.gesti.muovi(1, Vector2(343, 186))
	p.gesti.giu(2, Vector2(450, 160))
	p.gesti.annulla(2)
	ok("il secondo dito annullato lascia la mira alta", p.gesti.aim_pid == 1 and p.gesti.drag != null and p.gesti.drag["dir_ok"] and Js.vero(g.high) and p.gesti.occupato())
	p.gesti.giu(3, Vector2(450, 160))
	p.gesti.su(3, Vector2(450, 160))
	ok("il rilascio del secondo dito non lancia", p.gesti.drag != null and Js.vero(g.high) and g.flight == null)
	p.gesti.su(1, Vector2(343, 186))
	ok("il dito iniziale conclude il lancio", g.flight != null and p.gesti.drag == null)
	p.queue_free()
	await albero.process_frame


func test_lancio_fuori_campo() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	var h: GiocatoreSim = g.holder
	if h == null:
		ok("c’è un lanciatore per la prova", false)
		p.queue_free()
		return
	h.y = 3.0
	for q in p.sim.t[0] + p.sim.t[1]:
		if q != h:
			q.y = Campo.MID
	g.marker = null
	p.gesti.giu(100, Vector2(400.0, 100.0))
	p.gesti.muovi(100, Vector2(400.0, 220.0))
	p.gesti.sync_aim_point()
	ok("la mira attraversa la linea laterale", p.gesti.drag != null and float(p.gesti.drag.get("wy", 0.0)) < 0.0)
	p.gesti.su(100, Vector2(400.0, 220.0))
	ok("il disco parte verso il fuori senza agganciare un compagno", g.flight != null and float(g.flight["ty"]) < 0.0 and g.flight["intended"] == null)
	for i in 200:
		if g.flight == null:
			break
		p.sim.punto.update(1.0 / 60.0)
	ok("il disco fuori cambia il possesso", g.flight == null and g.poss == 1)
	p.queue_free()
	await albero.process_frame


func test_controller_in_partita() -> void:
	var p: PartitaApp = await _partita()
	var g: StatoPartita = p.sim.g
	p.fisici.controller({"stick": Vector2(1, 0), "lancio": false, "alto": true})
	ok("X o B caricano l'Hammer nella direzione dello stick", p.gesti.drag != null and p.gesti.drag["btn"] == "hammer" and p.gesti.drag["dir_ok"] and g.high == true)
	g.tick += 0.6
	p.fisici.controller({"stick": Vector2(1, 0), "alto": true})   # il fotogramma prima del rilascio
	p.fisici.controller({"stick": Vector2.ZERO, "lancio": false, "alto": false})
	ok("stick e tasto lasciati insieme: il lancio parte lo stesso", g.flight != null)
	p.fisici.controller({"stick": Vector2(0.2, 0.2), "lancio": false})
	ok("lo stick appena mosso non vale", p.fisici.angolo() == null)
	p.queue_free()
	await albero.process_frame


## La scheda «Comandi»: le due regolazioni della carica si salvano e la prova si riempie.
func test_scheda_tastiera() -> void:
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = (imp.valori as Dictionary).duplicate(true)
	var dove: String = imp.percorso
	imp.percorso = "user://prova_tastiera.json"
	SchermataImpostazioni.scheda = "ctl"
	SchermataImpostazioni.prova_fisici = 0
	var s: Control = (load("res://app/schermate/impostazioni.tscn") as PackedScene).instantiate()
	albero.root.add_child(s)
	await albero.process_frame
	ok("col solo tocco la scheda non propone comandi fisici", s.find_child("carica_velocita_3", true, false) == null and s.find_child("prova_carica", true, false) == null)
	SchermataImpostazioni.prova_fisici = 1
	s._mostra()
	for scelta in ["carica_velocita_3", "carica_rallentamento_0"]:
		(s.find_child(scelta, true, false) as Button).pressed.emit()
		await albero.process_frame
	ok("con tastiera o controller le due scelte ci sono e restano salvate", int(imp.ottieni("carica_velocita")) == 3 and int(imp.ottieni("carica_rallentamento")) == 0)
	var prova: ProvaCarica = s.find_child("prova_carica", true, false) as ProvaCarica
	prova.avvia()
	await albero.create_timer(0.2).timeout
	ok("tenendo premuto il cerchio la distanza cresce", prova.premuta() and prova._d > 1.0 and prova._metri.text.ends_with(" m"), prova._metri.text)
	prova.ferma()
	ok("rilasciando si ferma", not prova.premuta())
	s.queue_free()
	await albero.process_frame
	SchermataImpostazioni.scheda = "game"
	SchermataImpostazioni.prova_fisici = -1
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_tastiera.json"))
	imp.percorso = dove
	imp.valori = prima
