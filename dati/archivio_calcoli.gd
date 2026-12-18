class_name ArchivioCalcoli
extends RefCounted
## Lettura dei dati preparati insieme all’app. Non dipende dai sistemi che li generano.

const FORMATO: int = 2
const CARTELLA: String = "res://dati/calcolati/"
const GIOVANI: String = "precocita.bin"
const TABELLE: Array[String] = ["italia", "leghe", "usa", "mixed", "ovr", "stemmi", "lingua_de", "lingua_en", "lingua_fr"]
## Il commit di Build quando manca build_info.json: in sviluppo e nel collaudo non si usa mai un file preparato.
const SENZA_BUILD: String = "locale"
## Lo stesso file che legge l'autoload Build (app/build.gd), scritto dalla pipeline prima dell'esportazione. Si legge qui perché le
## schermate e gli strumenti da riga di comando compilano queste classi anche prima che gli autoload esistano.
const INFO_BUILD: String = "res://build_info.json"

static var _commit_build: String = ""


## Il commit della build in esecuzione, oppure SENZA_BUILD.
static func commit_build() -> String:
	if _commit_build.is_empty():
		_commit_build = SENZA_BUILD
		if FileAccess.file_exists(INFO_BUILD):
			var json: JSON = JSON.new()
			if json.parse(FileAccess.get_file_as_string(INFO_BUILD)) == OK and json.data is Dictionary:
				var commit: Variant = (json.data as Dictionary).get("commit")
				if commit is String and not (commit as String).is_empty():
					_commit_build = commit
	return _commit_build


static func leggi(percorso: String, commit: String = "") -> Variant:
	if commit.is_empty():
		commit = commit_build()
	if commit == SENZA_BUILD or not FileAccess.file_exists(percorso):
		return null
	var f: FileAccess = FileAccess.open_compressed(percorso, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return null
	var letto: Variant = f.get_var()
	f.close()
	if not letto is Dictionary:
		return null
	var d: Dictionary = letto
	if d.get("formato") != FORMATO or d.get("commit") != commit or d.get("solo_pwa") != RegolePwa.solo_pwa:
		return null
	return d.get("valore")


static func giovani(commit: String = "", cartella: String = CARTELLA) -> Dictionary:
	var valore: Variant = leggi(cartella + GIOVANI, commit)
	return valore if valore is Dictionary else {}


static func tabella(nome: String, commit: String = "", cartella: String = CARTELLA) -> Dictionary:
	if nome not in TABELLE:
		return {}
	var valore: Variant = leggi(cartella + nome + ".bin", commit)
	return valore if valore is Dictionary else {}
