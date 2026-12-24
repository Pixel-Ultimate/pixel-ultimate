extends Collaudo
## La scheda «Comandi» delle Impostazioni (PWA: 05-input-impostazioni.js, 06-diagnostica-mira.js): sensibilita' del lancio, dimensione e posizione
## dei pulsanti di gioco si scelgono, restano salvate e la partita le usa.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## PWA: tbPx, defCenter, btnCenter. I posti predefiniti e quelli scelti, sempre dentro lo schermo.
func test_posto_e_dimensione_dei_pulsanti() -> void:
	var vista: Vector2 = Vector2(844, 390)
	var tb: float = PulsanteGioco.lato(vista.y)
	ok("«medi» e' la misura di prima, le altre sono in scala", tb == 54.0 and PulsanteGioco.lato(vista.y, 0) == 46.0 and PulsanteGioco.lato(vista.y, 4) == 62.0, str(tb))
	var scatto: Vector2 = PulsanteGioco.centro("sprint", vista, tb, {})
	var blocco: Vector2 = PulsanteGioco.centro("throw", vista, tb, {})
	var personalizzati: Dictionary = PulsanteGioco.disposizione(Vector2(844, 390), 62, {"hammer": [0.18, 0.88]}, {"bottom": 20}, false)
	ok("il tuffo lascia libera la marcatura", personalizzati["hammer"].y + 31 < 390 - 20 - 44)
	var tuffo: Vector2 = PulsanteGioco.centro("hammer", vista, tb, {})
	ok("scatto nell'angolo, poi handblock e tuffo a sinistra", scatto == Vector2(793, 351) and blocco == Vector2(727, 351) and tuffo == Vector2(663, 351), "%s %s %s" % [scatto, blocco, tuffo])
	ok("un posto scelto vale in frazioni dello schermo", PulsanteGioco.centro("sprint", vista, tb, {"sprint": [0.5, 0.5]}) == Vector2(422, 195))
	ok("e non esce mai dallo schermo", PulsanteGioco.centro("sprint", vista, tb, {"sprint": [1, 0]}) == Vector2(815, 29))


func test_scheda_comandi() -> void:
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = (imp.valori as Dictionary).duplicate(true)
	var dove: String = imp.percorso
	imp.percorso = "user://prova_comandi.json"
	SchermataImpostazioni.scheda = "ctl"
	var s: Control = (load("res://app/schermate/impostazioni.tscn") as PackedScene).instantiate()
	albero.root.add_child(s)
	await albero.process_frame
	(s.find_child("sensibilita_3", true, false) as Button).pressed.emit()
	await albero.process_frame
	(s.find_child("pulsanti_4", true, false) as Button).pressed.emit()
	await albero.process_frame
	ok("la scelta resta salvata", int(imp.ottieni("sensibilita")) == 3 and int(imp.ottieni("pulsanti")) == 4)
	(s.find_child("sposta_pulsanti", true, false) as Button).pressed.emit()
	await albero.process_frame
	var editor: EditorPulsanti = s.find_child("editor_pulsanti", true, false) as EditorPulsanti
	ok("«Sposta i pulsanti» apre l'editor con i tre pulsanti", editor != null and editor.find_child("posto_hammer", true, false) != null
			and editor.find_child("posto_throw", true, false) != null and editor.find_child("posto_sprint", true, false) != null)
	if editor != null:
		editor.sposta("sprint", editor.size * Vector2(0.25, 0.5))
		ok("il pulsante spostato si salva in frazioni", (imp.ottieni("posizioni") as Dictionary).get("sprint") == [0.25, 0.5], str(imp.ottieni("posizioni")))
		var mano: Control = editor.find_child("posto_throw", true, false)
		editor.sposta("sprint", mano.position + mano.size / 2)
		ok("trascinare sopra un altro comando conserva il posto precedente", imp.ottieni("posizioni")["sprint"] == [0.25, 0.5])
		editor.sposta("leva", editor.size * Vector2(0.5, 0.5))
		editor.ridimensiona(20)
		editor.sposta("cambio", editor.size * Vector2(0.75, 0.5))
		editor._selezione = "cambio"
		editor.ridimensiona(10)
		var riletto: ServizioImpostazioni = ServizioImpostazioni.new()
		riletto.percorso = imp.percorso
		riletto.carica()
		ok("e si rilegge dal file", PulsanteGioco.centro("sprint", Vector2(800, 400), 54.0, riletto.ottieni("posizioni")) == Vector2(200, 200), str(riletto.ottieni("posizioni")))
		var layout := PulsanteGioco.comandi(Vector2(800, 400), 54, riletto.ottieni("posizioni"), {})
		ok("leva salvata", layout["leva"].get_center().is_equal_approx(Vector2(400,200)) and is_equal_approx(layout["leva"].size.x, 100.8))
		ok("cambio indipendente", layout["cambio"].get_center().is_equal_approx(Vector2(600,200)) and is_equal_approx(layout["cambio"].size.x, 61.6))
		riletto.free()
		(editor.find_child("ripristina", true, false) as Button).pressed.emit()
		ok("«Ripristina» torna al posto predefinito", (imp.ottieni("posizioni") as Dictionary).is_empty())
		(editor.find_child("fatto", true, false) as Button).pressed.emit()
		await albero.process_frame
		ok("«Fatto» chiude l'editor", s.find_child("editor_pulsanti", true, false) == null)
	s.queue_free()
	await albero.process_frame
	SchermataImpostazioni.scheda = "game"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_comandi.json"))
	imp.percorso = dove
	imp.valori = prima


## PWA: UZ_STEP. La grandezza dell'interfaccia: quattro scelte, senza far uscire le schermate dallo schermo.
func test_dimensione_dell_interfaccia() -> void:
	var tablet: Vector2 = Vector2(1100, 600)
	var telefono: Vector2 = Vector2(866, 390)
	ok("piu' piccola e automatica ovunque", ServizioImpostazioni.ingrandimento(0, telefono) == 0.75 and ServizioImpostazioni.ingrandimento(1, telefono) == 1.0)
	ok("su uno schermo grande si ingrandisce quanto scelto", ServizioImpostazioni.ingrandimento(2, tablet) == 1.25 and ServizioImpostazioni.ingrandimento(3, tablet) == 1.5)
	var molto: float = ServizioImpostazioni.ingrandimento(3, telefono)
	ok("sul telefono «molto piu' grande» si ferma dove le schermate stanno ancora", molto > 1.25 and molto < 1.3 and telefono.y / molto >= 304.9, str(molto))
	var piu: float = ServizioImpostazioni.ingrandimento(2, telefono)
	ok("sul telefono «piu' grande» e' a meta' strada, non quasi uguale a «molto piu' grande»", piu > 1.1 and piu < 1.17 and molto - piu > 0.1, "%s %s" % [piu, molto])
	ok("i quattro livelli del telefono sono tutti diversi e crescono", ServizioImpostazioni.ingrandimento(0, telefono) < 1.0 and 1.0 < piu and piu < molto)
	ok("a 844x390 (iPhone 14 in orizzontale) i livelli sono 75%, 100%, 112%, 125%", absf(ServizioImpostazioni.ingrandimento(2, Vector2(844, 390)) - 1.125) < 0.01 and absf(ServizioImpostazioni.ingrandimento(3, Vector2(844, 390)) - 1.25) < 0.01)
	ok("tutti i livelli restano dove le schermate stanno ancora", ServizioImpostazioni.ingrandimento(3, Vector2(844, 390)) * ServizioImpostazioni.SPAZIO_MINIMO.y <= 390.01 and ServizioImpostazioni.ingrandimento(3, Vector2(844, 390)) * ServizioImpostazioni.SPAZIO_MINIMO.x <= 844.01)
	ok("uno schermo gia' stretto non si rimpicciolisce", ServizioImpostazioni.ingrandimento(2, Vector2(600, 300)) == 1.0)
	var imp: Node = albero.root.get_node("Impostazioni")
	var prima: Dictionary = (imp.valori as Dictionary).duplicate(true)
	var dove: String = imp.percorso
	imp.percorso = "user://prova_comandi.json"
	imp.imposta("interfaccia", 0)
	ok("la scelta si applica subito", is_equal_approx(albero.root.content_scale_factor, 0.75), str(albero.root.content_scale_factor))
	imp.imposta("interfaccia", 1)
	ok("e si torna indietro", is_equal_approx(albero.root.content_scale_factor, 1.0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_comandi.json"))
	imp.percorso = dove
	imp.valori = prima


func test_frequenza_durante_la_presa() -> void:
	var menu: int = Engine.max_fps
	var imp: ServizioImpostazioni = ServizioImpostazioni.new()
	var meteo: Meteo = Meteo.new(Pittore.new(RegistroDisegno.new()), CameraPartita.new())
	for scelta: int in [0, 1, 2]:
		imp.valori["frequenza"] = scelta
		var adattatore: PrestazioniMobile = PrestazioniMobile.new(meteo, imp)
		albero.root.add_child(adattatore)
		var massimo: int = Engine.max_fps
		var campo: int = mini(massimo, 30)
		Engine.max_fps = campo
		adattatore.scena_laterale(true)
		adattatore.scena_laterale(true)
		adattatore._adatta()
		uguale("la barra ritenta fino a 60 rispettando la scelta %d" % scelta, mini(massimo, 60), Engine.max_fps)
		adattatore.scena_laterale(false)
		uguale("al rientro si mantiene il limite adattato", campo, Engine.max_fps)
		Engine.max_fps = massimo
		adattatore.scena_laterale(true)
		uguale("la barra mantiene anche le frequenze superiori", massimo, Engine.max_fps)
		adattatore.free()
		uguale("uscendo dalla scena si ripristina il menu", menu, Engine.max_fps)
	imp.free()


func test_limiti_dispositivo() -> void:
	for hz in [30, 60, 90, 120, 144]:
		uguale("frequenza massima %d" % hz, mini(hz, 120), PrestazioniMobile.limite(2, hz))
	uguale("display sconosciuto", 60, PrestazioniMobile.limite(2, -1))
	uguale("risparmio", 30, PrestazioniMobile.limite(0, 120))
	for vista: Vector2 in [Vector2(640, 320), Vector2(844, 390), Vector2(1024, 768)]:
		var lato: float = PulsanteGioco.lato(vista.y, 4)
		var zona: Rect2 = Rect2(60, 54, vista.x - 100, vista.y - 69).grow(-lato / 2)
		var punti: Dictionary = PulsanteGioco.disposizione(vista, lato, {}, {"left": 60, "right": 40, "bottom": 15})
		for k in punti:
			ok("il pulsante evita il notch", zona.has_point(punti[k]))
			for altro in punti:
				if altro != k:
					ok("nessuna sovrapposizione", punti[k].distance_to(punti[altro]) >= lato)


func test_lingue_mobile() -> void:
	var guida: String = JSON.stringify([TestiManuale.schede_guida(), TestiManuale.capitoli()]).to_lower()
	for termine in ["tastiera", "mouse", "controller", "wasd", "maiusc"]:
		ok("la guida mobile non richiede " + termine, not guida.contains(termine))
	var app: Dictionary = ServizioLingua._testi_app()
	for tipo in ["testi", "ricchi"]:
		var mancanti: Array = []
		for k in app[tipo]:
			var v: Array = app[tipo][k]
			if v.size() != ServizioLingua.COLONNE.size() or v.any(func(t: String) -> bool: return t.strip_edges().is_empty()):
				mancanti.append(k)
		ok("traduzioni complete " + tipo, mancanti.is_empty(), str(mancanti))
	for lingua in ServizioLingua.COLONNE:
		ServizioLingua.applica(lingua)
		for frase in ["Vai al campo", "Non inviare", "Riduci movimento"]:
			ok("testo tradotto " + lingua + " " + frase, Traduttore.tr_testo(frase) != frase)
		for frase in TestiManuale.PARAGRAFI_NUOVI.values():
			ok("guida tradotta " + lingua, ServizioLingua.ricco(frase) != "" or (not frase.contains("<") and Traduttore.tr_testo(frase) != frase), frase)
	ServizioLingua.applica("it")


func test_posti_riservati_alla_difesa() -> void:
	var vecchi := {"throw": [0.42, 0.4], "hammer": [0.42, 0.4], "sprint": [0.75, 0.45]}
	var recuperati: Dictionary = PulsanteGioco.disposizione(Vector2(844, 390), 54, vecchi, {})
	ok("si recupera il tasto in conflitto senza perdere gli altri due", vecchi.size() == 3 and recuperati["throw"] != recuperati["hammer"]
		and recuperati["sprint"].is_equal_approx(Vector2(844, 390) * Vector2(0.75, 0.45)))
	for vista: Vector2 in [Vector2(675, 305), Vector2(844, 390), Vector2(1024, 768)]:
		for sicuri: Dictionary in [{}, {"left": 48, "right": 33, "bottom": 20}]:
			var liberi := true
			for taglia in 5:
				var lato: float = PulsanteGioco.lato(vista.y, taglia)
				for area in PulsanteGioco.difesa(vista, sicuri):
					var frazione: Vector2 = area.get_center() / vista
					for chiave in ["hammer", "throw", "sprint"]:
						var posti: Dictionary = {chiave: [frazione.x, frazione.y]}
						var centri: Dictionary = PulsanteGioco.disposizione(vista, lato, posti, sicuri, false)
						if centri.is_empty() or area.intersects(Rect2(centri[chiave] - Vector2.ONE * lato / 2, Vector2.ONE * lato)):
							liberi = false
			ok("leva e cambio restano liberi su %s con %s" % [vista, sicuri], liberi)


func test_interruttori_su_telefono_piccolo() -> void:
	var vecchi: Dictionary = Layout.forzati
	var lingua: String = Traduttore.lingua
	var scheda: String = SchermataImpostazioni.scheda
	Layout.forzati = {"left": 48, "right": 48, "top": 0, "bottom": 20}
	for codice in ["it", "de", "es"]:
		ServizioLingua.applica(codice)
		for caso in [["gen", "statistiche"], ["game", "stacchi"]]:
			var vp := SubViewport.new()
			vp.size = Vector2i(675, 305)
			albero.root.add_child(vp)
			SchermataImpostazioni.scheda = caso[0]
			var pagina: Node = load("res://app/schermate/impostazioni.tscn").instantiate()
			vp.add_child(pagina)
			for i in 12:
				await albero.process_frame
			var riga: Interruttore = pagina.find_child("interruttore_" + caso[1], true, false)
			ok("levetta di %s tutta nel pulsante (%s)" % [caso[1], codice], riga != null and riga.get_global_rect().encloses(riga._leva.get_global_rect()))
			vp.queue_free()
			await albero.process_frame
	SchermataImpostazioni.scheda = scheda
	Layout.forzati = vecchi
	ServizioLingua.applica(lingua)


func test_frequenza_adattiva() -> void:
	var menu: int = Engine.max_fps
	var imp: ServizioImpostazioni = ServizioImpostazioni.new()
	uguale("Auto è disponibile al primo avvio", 2, imp.ottieni("frequenza"))
	var meteo: Meteo = Meteo.new(Pittore.new(RegistroDisegno.new()), CameraPartita.new())
	imp.valori["dettaglio_meteo"] = 2
	var adattatore: PrestazioniMobile = PrestazioniMobile.new(meteo, imp)
	albero.root.add_child(adattatore)
	var frequenze: PackedFloat32Array = PackedFloat32Array([60, 90, 119.98])
	uguale("Android può partire a 60 Hz nel menu e arrivare a 120 in campo", 120, PrestazioniMobile.limite(2, FrequenzaAndroid.massimo(60.0, frequenze, false)))
	uguale("il risparmio limita Auto", 60, PrestazioniMobile.limite(2, FrequenzaAndroid.massimo(60.0, frequenze, true)))
	uguale("un display a 90 Hz mantiene il suo limite", 90, PrestazioniMobile.limite(2, FrequenzaAndroid.massimo(90.0, PackedFloat32Array(), false)))
	var fps: int = 120
	for i in 6:
		fps = adattatore._prossimo(fps, 120, 84.0)
	uguale("oltre 60 FPS non si blocca il telefono a 60", 120, fps)
	for i in 2:
		fps = adattatore._prossimo(fps, 120, 42.0)
	uguale("due rallentamenti non abbassano il limite", 120, fps)
	fps = adattatore._prossimo(fps, 120, 42.0)
	uguale("a carico persistente si passa a 60", 60, fps)
	for i in 3:
		fps = adattatore._prossimo(fps, 120, 28.0)
	uguale("il carico può richiedere 30 FPS", 30, fps)
	for i in 5:
		fps = adattatore._prossimo(fps, 120, 30.0)
	uguale("recupero a 60 FPS", 60, fps)
	for i in 5:
		fps = adattatore._prossimo(fps, 120, 59.0)
	uguale("recupero a 120 FPS", 120, fps)
	uguale("rispetta subito il nuovo limite del sistema", 60, adattatore._prossimo(fps, 60, 100.0))
	for i in 3:
		fps = adattatore._prossimo(fps, 120, 85.0, true)
	uguale("scatti persistenti anche con media alta", 60, fps)
	uguale("il dettaglio della neve non cambia", 2, meteo.dettaglio)
	adattatore.free()
	imp.free()
	uguale("il menu recupera il limite di partenza", menu, Engine.max_fps)


## Con tastiera o controller la scheda ha un riquadro in piu': deve stare nello schermo anche nelle lingue con le parole lunghe.
func test_tastiera_su_schermi_stretti() -> void:
	var lingua: String = Traduttore.lingua
	var scheda: String = SchermataImpostazioni.scheda
	SchermataImpostazioni.scheda = "ctl"
	SchermataImpostazioni.prova_fisici = 1
	for codice in ["it", "fr", "de", "es"]:
		ServizioLingua.applica(codice)
		for misura in [Vector2i(667, 375), Vector2i(844, 390)]:
			var vp := SubViewport.new()
			vp.size = misura
			albero.root.add_child(vp)
			var pagina: Control = load("res://app/schermate/impostazioni.tscn").instantiate()
			vp.add_child(pagina)
			for i in 4:
				await albero.process_frame
			var prova: Control = pagina.find_child("prova_carica", true, false)
			var serve: float = 0.0
			for c in pagina.get_children():
				if c is Control:
					serve = maxf(serve, (c as Control).get_combined_minimum_size().x)
			ok("Comandi con tastiera a %dx%d (%s)" % [misura.x, misura.y, codice], prova != null and serve <= misura.x, "serve %d" % serve)
			vp.queue_free()
			await albero.process_frame
	SchermataImpostazioni.prova_fisici = -1
	SchermataImpostazioni.scheda = scheda
	ServizioLingua.applica(lingua)
