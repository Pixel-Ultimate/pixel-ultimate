class_name Condivisione
extends RefCounted
## Passare un file fuori dall'app e riceverne uno (decisione D7: il menu «Condividi» del telefono).
## PWA: navigator.share e <input type="file"> (sgSave in 20-ui/29-segnala.js, exportSave in 50-schermate/04-club.js).
## Su Android si chiama il sistema direttamente (AndroidRuntime), con il FileProvider che c'e' gia' nel modello di Godot: nessun componente nativo da aggiungere.
## Il file da condividere sta in user://condivisi/. Su iPhone la copia negli appunti richiede un gesto esplicito.

const CARTELLA: String = "user://condivisi/"

static var cartella: String = CARTELLA   # le prove la cambiano
## Le prove mettono qui un sostituto: (percorso, tipo_mime, titolo) -> String (l'errore, "" se riuscito).
static var prova_condividi: Callable = Callable()
## Le prove mettono qui un sostituto: (al_file: Callable) -> bool.
static var prova_scegli: Callable = Callable()


## Il percorso di un file nuovo da condividere: quelli di prima si tolgono, cosi' non si accumulano.
static func copia_testo(percorso: String) -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return "Copia non riuscita."
	var testo: String = FileAccess.get_file_as_string(percorso)
	if testo.is_empty():
		return "Copia non riuscita."
	DisplayServer.clipboard_set(testo)
	return "Testo copiato negli appunti."


static func prepara(nome: String) -> String:
	var destinazione: String = cartella + ("backup/" if nome == "pixel-ultimate-backup.json" else "segnalazioni/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destinazione))
	for f in DirAccess.get_files_at(destinazione):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(destinazione + f))
	return destinazione + nome.get_file()


## Apre «Condividi» per il file. Ritorna {condiviso, percorso, errore}: `condiviso` falso e `errore` vuoto = su questo dispositivo il menu non c'e'.
static func condividi(percorso: String, titolo: String, tipo_mime: String = "application/json") -> Dictionary:
	var r: Dictionary = {"condiviso": false, "percorso": ProjectSettings.globalize_path(percorso), "errore": ""}
	if prova_condividi.is_valid():
		r["errore"] = str(prova_condividi.call(percorso, tipo_mime, titolo))
		r["condiviso"] = r["errore"] == ""
		return r
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return r
	r["errore"] = _condividi_android(r["percorso"], titolo, tipo_mime)
	r["condiviso"] = r["errore"] == ""
	return r


static func _condividi_android(assoluto: String, titolo: String, tipo_mime: String) -> String:
	var attivita: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	var File: Variant = JavaClassWrapper.wrap("java.io.File")
	var Fornitore: Variant = JavaClassWrapper.wrap("androidx.core.content.FileProvider")
	var Intent: Variant = JavaClassWrapper.wrap("android.content.Intent")
	var ClipData: Variant = JavaClassWrapper.wrap("android.content.ClipData")
	var uri: Variant = Fornitore.getUriForFile(attivita, str(attivita.getPackageName()) + ".fileprovider", File.File(assoluto))
	if JavaClassWrapper.get_exception() != null or uri == null:
		return "il file non si può condividere"
	var invio: Variant = Intent.Intent()
	invio.setAction("android.intent.action.SEND")
	invio.setType(tipo_mime)
	invio.putExtra("android.intent.extra.STREAM", uri)
	invio.addFlags(1)   # FLAG_GRANT_READ_URI_PERMISSION: chi riceve puo' leggere solo questo file
	invio.setClipData(ClipData.newRawUri("", uri))
	attivita.startActivity(Intent.createChooser(invio, titolo))
	if JavaClassWrapper.get_exception() != null:
		return "il menu Condividi non si è aperto"
	return ""


## Fa scegliere un file e chiama `al_file(percorso)` (su Android un indirizzo content://, che FileAccess sa leggere). Falso se qui non c'e' un selettore.
static func scegli_file(al_file: Callable) -> bool:
	if prova_scegli.is_valid():
		return bool(prova_scegli.call(al_file))
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		return false
	var scelto: Callable = func(ok: bool, percorsi: PackedStringArray, _filtro: int) -> void:
		if ok and not percorsi.is_empty():
			al_file.call_deferred(percorsi[0])
	return DisplayServer.file_dialog_show("Importa da file", "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE,
		PackedStringArray(["*.json;JSON;application/json,text/plain,application/octet-stream"]), scelto) == OK
