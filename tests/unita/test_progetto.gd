extends Collaudo
## Le scelte di fondo di project.godot sono contratti (docs/CONTRATTI.md): se qualcuno le cambia per sbaglio, questo test lo dice.
## Dove possibile si controlla l'EFFETTO sulla finestra e non solo il testo del file: una chiave scritta male verrebbe ignorata in silenzio.


func area() -> String:
	return "progetto"


func test_versione_di_godot_coerente() -> void:
	var fissata: String = FileAccess.get_file_as_string("res://.godot-version").strip_edges()
	var info: Dictionary = Engine.get_version_info()
	uguale("la versione in esecuzione è quella di .godot-version", fissata, "%d.%d.%d-%s" % [info["major"], info["minor"], info["patch"], info["status"]], "tools/godot-scarica.js scarica esattamente questa")
	var feature: PackedStringArray = ProjectSettings.get_setting("application/config/features")
	ok("project.godot dichiara la serie %d.%d" % [info["major"], info["minor"]], feature.has("%d.%d" % [info["major"], info["minor"]]), str(feature))


func test_renderer_compatibility() -> void:
	uguale("desktop", "gl_compatibility", ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	uguale("mobile", "gl_compatibility", ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"), "docs/ARCHITETTURA.md: solo 2D, massima copertura di dispositivi")


func test_effetto_sulla_finestra() -> void:
	var w: Window = albero.root
	uguale("scala dei contenuti: canvas_items", Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, w.content_scale_mode)
	uguale("proporzioni: expand", Window.CONTENT_SCALE_ASPECT_EXPAND, w.content_scale_aspect)
	uguale("dimensione di riferimento 844x390", Vector2i(844, 390), w.content_scale_size, "il telefono orizzontale di riferimento")


func test_orizzontale_con_sensore() -> void:
	# 4 = «Sensor Landscape»: entrambi gli orientamenti orizzontali, mai verticale (l'app non ruota in verticale)
	uguale("orientamento", 4, ProjectSettings.get_setting("display/window/handheld/orientation"))


func test_compressione_per_i_telefoni() -> void:
	# senza ETC2/ASTC Godot rifiuta l'esportazione Android e iOS (scoperto con il primo APK vero, tappa M3)
	ok("texture ETC2/ASTC importate (obbligatorie per Android e iOS)", ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc") == true)


func test_dati_inclusi_nell_app() -> void:
	# i JSON non sono risorse di Godot: senza il filtro di inclusione l'app esportata non avrebbe i dati (rose, nomi, aspetti)
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	for sez in ["preset.0", "preset.1"]:
		ok("il preset %s include dati/json/*.json e build_info.json" % cfg.get_value(sez, "name"), str(cfg.get_value(sez, "include_filter")).contains("dati/json/*.json") and str(cfg.get_value(sez, "include_filter")).contains("build_info.json"), str(cfg.get_value(sez, "include_filter")))


func test_grafica_a_pixel() -> void:
	uguale("filtro delle texture: più vicino (niente sfocatura)", 0, ProjectSettings.get_setting("rendering/textures/canvas_textures/default_texture_filter"))
	ok("posizioni agganciate al pixel", ProjectSettings.get_setting("rendering/2d/snap/snap_2d_transforms_to_pixel") == true and ProjectSettings.get_setting("rendering/2d/snap/snap_2d_vertices_to_pixel") == true)


func test_tasto_indietro_non_chiude_il_gioco() -> void:
	ok("Indietro di Android non chiude l'app: lo gestisce Navigazione", ProjectSettings.get_setting("application/config/quit_on_go_back") == false, "senza questa riga Godot esce da qualsiasi schermata")


func test_salvataggi_in_cartella_stabile() -> void:
	uguale("cartella dati dell'utente con nome fisso", "PixelUltimate", ProjectSettings.get_setting("application/config/custom_user_dir_name"), "i salvataggi non devono cambiare posto se si rinomina il progetto")
	ok("nome del progetto", str(ProjectSettings.get_setting("application/config/name")) == "Pixel Ultimate")


func test_avvio_e_autoload() -> void:
	var principale: String = ProjectSettings.get_setting("application/run/main_scene")
	ok("la scena di avvio esiste", ResourceLoader.exists(principale), principale)
	ok("l'icona dell'app esiste", ResourceLoader.exists(ProjectSettings.get_setting("application/config/icon")))
	ok("l'autoload Build è nell'albero", albero.root.has_node("Build"))
	ok("versione di gioco nel formato MAGGIORE.MINORE.CORREZIONE", RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+$").search(str(ProjectSettings.get_setting("application/config/version"))) != null, str(ProjectSettings.get_setting("application/config/version")))


func test_schermata_di_avvio() -> void:
	# Al posto del logo di Godot lo stadio del titolo con l'insegna (docs/DIFFERENZE-NOTE.md, D-06). Una chiave scritta male verrebbe ignorata
	# e tornerebbe il logo: per questo si controllano anche i valori (4 = Cover nel boot splash, 3 = «Scale to Fill» nella schermata di lancio di iOS).
	var percorso: String = ProjectSettings.get_setting("application/boot_splash/image")
	ok("il boot splash mostra un'immagine", ProjectSettings.get_setting("application/boot_splash/show_image") == true)
	ok("l'immagine di avvio esiste", FileAccess.file_exists(percorso), percorso)
	uguale("l'immagine riempie lo schermo (Cover)", 4, ProjectSettings.get_setting("application/boot_splash/stretch_mode"))
	var immagine: Texture2D = load(percorso) as Texture2D
	ok("l'immagine di avvio si legge", immagine != null)
	if immagine != null:
		uguale("proporzioni della finestra del gioco (3 x 844 x 390)", Vector2i(2532, 1170), Vector2i(immagine.get_size()), "si rigenera con tools/grafica/genera-avvio.gd")
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	uguale("iOS: schermata di lancio «Scale to Fill»", 3, cfg.get_value("preset.1.options", "storyboard/image_scale_mode"))
	for chiave in ["storyboard/custom_image@2x", "storyboard/custom_image@3x"]:
		uguale("iOS: %s è l'immagine di avvio" % chiave, percorso, cfg.get_value("preset.1.options", chiave))
