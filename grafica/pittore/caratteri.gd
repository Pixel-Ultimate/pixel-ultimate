class_name Caratteri
extends RefCounted
## I tre caratteri a pixel del gioco, pronti da usare: senza sfumature ai bordi e con le loro riserve. Li prendono da qui il campo (Pittore) e i menu (TemaPixel).
##
## Le riserve servono perche' ai caratteri della PWA mancano i segni (★ ▲ ✓ ◦ …) e le lettere accentate dell'Europa dell'est (Zając, Švecová). Senza, li cercava il
## telefono fra i suoi: ogni modello li disegnava a modo suo e su iPhone il «◦» della Guida diventava un quadratino con il codice 25E6.

const TESTO: String = "res://assets/fonti/jersey10.woff2"
const NUMERI: String = "res://assets/fonti/press_start_2p.woff2"
const CAMPO: String = "res://assets/fonti/tiny5.woff2"
## Il carattere a colori della moneta, al posto di «crediti» (TraduzioneGioco.MONETA): lo genera tools/grafica/genera-moneta.py dai pixel della PWA.
const MONETA: String = "res://assets/fonti/moneta.ttf"
## Il lucchetto disegnato in simboli.ttf: quello vero e' un'emoji, e le emoji Godot le prende sempre dal telefono.
const LUCCHETTO: String = "\uE001"

## In ordine: la moneta, i segni (tools/grafica/genera-simboli.py, sulla griglia di pixel del carattere) e la parte «latin-ext» dello stesso carattere.
const RISERVE: Dictionary = {
	TESTO: [MONETA, "res://assets/fonti/simboli.ttf", "res://assets/fonti/jersey10_ext.woff2"],
	NUMERI: [MONETA, "res://assets/fonti/simboli_numeri.ttf", "res://assets/fonti/press_start_2p_ext.woff2"],
	CAMPO: [MONETA, "res://assets/fonti/tiny5_ext.woff2"],   # sul campo nessuna scritta usa segni: solo nomi e parole
}

static var _pronti: Dictionary = {}


static func carica(file: String) -> FontFile:
	if not _pronti.has(file):
		var f: FontFile = load(file)
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		f.generate_mipmaps = false
		var riserve: Array[Font] = []
		for riserva: String in RISERVE.get(file, []):
			riserve.append(carica(riserva))
		f.fallbacks = riserve
		_pronti[file] = f
	return _pronti[file]


## Lascia andare i caratteri alla chiusura dell'app (TemaPixel.chiudi).
static func chiudi() -> void:
	_pronti.clear()
