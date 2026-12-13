extends SceneTree
## Genera l'immagine della schermata di avvio (assets/immagini/avvio.png): lo stadio del titolo (SfondoStadio, con il suo velo) e al centro l'insegna
## «PIXEL ULTIMATE» con il disco fermo (InsegnaTitolo). La disegnano gli stessi pezzi del titolo, cosi' dall'icona al menu non c'e' stacco.
## La usano il boot splash di Godot (project.godot, application/boot_splash/*) e la schermata di lancio di iOS (export_presets.cfg, storyboard/*).
## Non si ritocca a mano: se cambiano stadio o insegna si rigenera. Serve uno schermo (anche virtuale) con OpenGL, quindi non fa parte di `npm test`.
## La risoluzione e' 3 volte la finestra del gioco (844 x 390), cioe' i punti reali di un iPhone in orizzontale:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 2532x1170 --script res://tools/grafica/genera-avvio.gd
## Con SALVA=percorso/file.png scrive altrove (per un'anteprima senza toccare il file del repository).

const DESTINAZIONE: String = "res://assets/immagini/avvio.png"
const GIRO_DISCO: float = 4.5   # InsegnaTitolo.GIRO: a un quarto del giro il disco sta al centro, dritto
const ATTESA: int = 40          # fotogrammi per far disegnare stadio e velo


func _initialize() -> void:
	_genera.call_deferred()


func _genera() -> void:
	ReteApp.collegata = true   # come le anteprime: nessun collegamento vero
	var base: Control = Control.new()
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(base)
	base.add_child(SfondoStadio.new())
	var centro: CenterContainer = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.add_child(centro)
	var insegna: InsegnaTitolo = InsegnaTitolo.new(root.get_visible_rect().size)
	centro.add_child(insegna)
	await process_frame
	# l'immagine e' statica: il disco resta fermo nel punto di partenza
	insegna.set_process(false)
	insegna.set("_t", GIRO_DISCO * 0.25)
	insegna.queue_redraw()
	for i in ATTESA:
		await process_frame
	var dove: String = OS.get_environment("SALVA")
	if dove == "":
		dove = ProjectSettings.globalize_path(DESTINAZIONE)
	var immagine: Image = root.get_texture().get_image()
	immagine.convert(Image.FORMAT_RGB8)   # senza trasparenza: e' uno sfondo pieno
	var errore: Error = immagine.save_png(dove)
	if errore != OK:
		push_error("Impossibile salvare %s (errore %d)" % [dove, errore])
		quit(1)
		return
	print("Immagine di avvio: %s (%d x %d)" % [dove, immagine.get_width(), immagine.get_height()])
	quit(0)
