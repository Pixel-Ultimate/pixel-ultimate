class_name RegistroRiconoscimenti
extends RefCounted
## Il registro dei Riconoscimenti sul dispositivo. PWA: ricLoad, ricSave (localStorage «ultimate-riconoscimenti»).

const SALVATAGGIO_V: int = 1
const PERCORSO: String = "user://salvataggi/riconoscimenti.json"

## Le prove e le anteprime lo spostano per non toccare il registro vero.
static var percorso: String = PERCORSO


static func carica() -> Dictionary:
	var letto: Dictionary = Salvataggi.leggi("riconoscimenti", percorso, SALVATAGGIO_V)
	if not letto["ok"] or not (letto["contenuto"] is Dictionary):
		return {}
	var registro: Dictionary = Js.interi(letto["contenuto"])
	Riconoscimenti.completa_podio_e_difficolta(registro)
	return registro


static func salva(registro: Dictionary) -> void:
	Salvataggi.scrivi("riconoscimenti", percorso, registro, SALVATAGGIO_V)
