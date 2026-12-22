extends Collaudo
## L'impaginazione di ogni schermata dell'app su cinque risoluzioni a schermo largo (telefono piccolo, telefono 16:9, telefono lungo, tablet 4:3, computer): ogni scena in `app/schermate/` e il titolo si disegnano in
## una finestra di quella misura e la loro misura minima ci sta (niente contenuti tagliati fuori dallo schermo; le liste lunghe stanno in aree che scorrono). Con i margini sicuri di un telefono con notch
## (`Layout`) lo spazio utile cala: la prova ripete le misure col notch. Sullo schermo piu' piccolo si ripete anche nelle altre lingue (tedesco, francese e spagnolo hanno le scritte piu' lunghe); in italiano si provano anche le misure di telefoni e tablet veri (`RISOLUZIONI_DISPOSITIVI`). Le schermate nuove entrano da sole: il test cerca tutte le scene della cartella, quindi non c'e' un elenco da aggiornare.


## Misure di telefoni e tablet veri (in punti, orizzontale), in piu' a `Layout.RISOLUZIONI`: iPhone SE, iPhone 12/13 mini e 14/15, Pixel, iPhone Pro Max, iPad Air e Pro, schermo Full HD. Solo in italiano.
const RISOLUZIONI_DISPOSITIVI: Array = [Vector2i(740, 360), Vector2i(812, 375), Vector2i(852, 393), Vector2i(896, 414), Vector2i(915, 412), Vector2i(932, 430), Vector2i(1180, 820), Vector2i(1366, 1024), Vector2i(1920, 1080)]


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


## Un pulsante che va a capo una lettera per riga (era successo a «Privacy e regole»: sta in un'area che scorre, quindi la misura minima della schermata non se ne accorge).
func _pulsanti_a_colonna(radice: Control) -> Array[String]:
	var out: Array[String] = []
	for n: Node in radice.find_children("*", "Button", true, false):
		var b: Button = n as Button
		if b.is_visible_in_tree() and b.text.length() > 12 and b.size.y > 3.0 * b.size.x:
			out.append("«%s» %dx%d" % [b.text.left(30), int(b.size.x), int(b.size.y)])
	return out


## Le scene da provare: tutte quelle di app/schermate e il titolo.
func _scene() -> Array[String]:
	var out: Array[String] = ["res://app/main.tscn"]
	var d: DirAccess = DirAccess.open("res://app/schermate")
	var nomi: Array[String] = []
	for f in d.get_files():
		if f.ends_with(".tscn"):
			nomi.append(f)
	nomi.sort()
	for f in nomi:
		out.append("res://app/schermate/" + f)
	return out


func _squadra_ut(hm: bool) -> Dictionary:
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	ut["hm"] = hm
	var rng: Rng = Rng.new(31)
	for pk in [0, 1, 54, 6]:
		for c in UltimateTeam.make_pack(ut, int(pk), rng):
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	(ut["hc"] as Dictionary)["lupo"] = 2
	return ut


func test_impaginazione() -> void:
	# lo stato che le schermate si aspettano: una carriera in corso con qualche partita giocata, Ultimate Team caricato (anche i Superpoteri), un profilo online finto
	ArchivioCarriera.cartella = "user://prova_impaginazione/"
	ArchivioUt.cartella = "user://prova_impaginazione_ut/"
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	CarrieraApp.chiudi()
	CarrieraApp.slot = 1
	CarrieraApp.nuova("BFD La Fotta Offence", 1)
	Sponsor.sp_choose(CarrieraApp.sv, 1)
	for i in 3:
		PartitaCarriera.simula(CarrieraApp.sv, CarrieraApp.ctx)
	var db: DbFinto = DbFinto.new()
	var s_on: UtOnline = UtOnline.new()
	s_on.fb.trasporto = db
	s_on.cartella = "user://prova_impaginazione_on/"
	s_on.usa_profilo(true)
	UtApp.online = s_on
	UtApp.ut = _squadra_ut(true)
	await s_on.scegli_nome("Prova", UtApp.ut)
	SchermataCarrieraAllenatore.apri_nuova("BFD La Fotta Offence", false)
	var male: Array[String] = []
	var provate: int = 0
	# in italiano tutte le misure; nelle altre lingue (tedesco, francese e spagnolo hanno le scritte piu' lunghe) quelle dello schermo piu' piccolo e del piu' grande
	for lingua in ["it", "en", "de", "fr", "es"]:
		ServizioLingua.applica(lingua)
		for notch in [false, true]:
			Layout.forzati = {"left": 48, "top": 0, "right": 48, "bottom": 20} if notch else {}
			for ris in (Layout.RISOLUZIONI + RISOLUZIONI_DISPOSITIVI) if lingua == "it" else [Layout.RISOLUZIONI[0], Layout.RISOLUZIONI[-1]]:
				for percorso in _scene():
					SchermataCarrieraAllenatore.apri_nuova("BFD La Fotta Offence", false)
					var vp: SubViewport = SubViewport.new()
					vp.size = ris
					albero.root.add_child(vp)
					var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
					vp.add_child(radice)
					await albero.process_frame
					await albero.process_frame
					if not is_instance_valid(radice) or radice.get_child_count() == 0:
						male.append("%s a %dx%d (%s): la scena e' vuota o si e' chiusa da sola" % [percorso.get_file(), ris.x, ris.y, lingua])
					else:
						var minimo: Vector2 = radice.get_combined_minimum_size()
						for c in radice.get_children():   # le schermate sono ancorate a tutto lo schermo: la misura che conta e' quella dei figli (il contenitore dei margini)
							if c is Control:
								minimo = minimo.max((c as Control).get_combined_minimum_size())
						if OS.get_environment("DBG_LAYOUT") != "" and ris == Vector2i(667, 375) and not notch:
							print("MIN ", percorso.get_file(), " ", minimo)
						var utile: Vector2 = Vector2(float(ris.x - (96 if notch else 0)), float(ris.y - (20 if notch else 0)))
						# la misura minima comprende gia' i margini del notch: in italiano si tiene il vecchio margine di sicurezza, nelle altre lingue conta lo sforamento vero
						# le misure dei dispositivi veri (RISOLUZIONI_DISPOSITIVI) si giudicano sul vero: il minimo comprende gia' i margini del notch, quindi basta che stia nello schermo intero
						# (il margine di sicurezza in piu' resta per le misure storiche, dove lo si teneva da prima)
						var storica: bool = not RISOLUZIONI_DISPOSITIVI.has(ris)
						var largo: float = utile.x if lingua == "it" and ris.x >= 800 and storica else float(ris.x)
						var alto: float = utile.y if lingua == "it" and ris.x >= 800 and storica else float(ris.y)
						if minimo.x > largo or minimo.y > alto:
							male.append("%s a %dx%d%s (%s): serve almeno %dx%d" % [percorso.get_file(), ris.x, ris.y, " col notch" if notch else "", lingua, int(minimo.x), int(minimo.y)])
						for colonna in _pulsanti_a_colonna(radice):
							male.append("%s a %dx%d (%s): pulsante a una lettera per riga: %s" % [percorso.get_file(), ris.x, ris.y, lingua, colonna])
					provate += 1
					vp.queue_free()
					await albero.process_frame
	ServizioLingua.applica("it")
	Layout.forzati = {}
	ok("%d impaginazioni (scena x risoluzione x notch, anche in inglese, tedesco, francese e spagnolo, e sulle misure dei dispositivi veri): ogni schermata ci sta" % provate, male.is_empty(), "; ".join(male.slice(0, 8)) + (" … (%d in tutto)" % male.size() if male.size() > 8 else ""))
	CarrieraApp.chiudi()
	for s in range(1, ArchivioCarriera.SLOT + 1):
		ArchivioCarriera.elimina(s)
	for f in ["ut_profilo", "ut_profilo_eroi", "ut_obiettivi"]:
		Salvataggi.elimina("user://prova_impaginazione_on/" + f + ".json")
	UtApp.online = UtOnline.new()
	UtApp.chiudi()
	SchermataCarrieraAllenatore.bozza = {}
	ArchivioCarriera.cartella = ArchivioCarriera.CARTELLA
	ArchivioUt.cartella = Salvataggi.CARTELLA
