class_name FrequenzaAndroid
extends RefCounted
## Su Android il valore esposto a Godot può essere quello del menu a 60 Hz.
## Chiediamo solo frequenze disponibili alla risoluzione corrente. Decide sempre il sistema.


static func _attivita() -> Variant:
	if not Engine.has_singleton("AndroidRuntime"):
		return null
	return Engine.get_singleton("AndroidRuntime").call("getActivity")


static func massimo(attuale: float, frequenze: PackedFloat32Array, risparmio: bool) -> float:
	var hz: float = attuale if is_finite(attuale) else -1.0
	for valore: float in frequenze:
		if is_finite(valore) and valore > hz:
			hz = valore
	return minf(60.0, hz) if risparmio else hz


static func disponibile() -> float:
	var attuale: float = DisplayServer.screen_get_refresh_rate()
	var attivita: Variant = _attivita()
	if attivita == null:
		return attuale
	var energia: Variant = attivita.getSystemService("power")
	var risparmio: bool = energia != null and energia.isPowerSaveMode()
	var finestre: Variant = attivita.getWindowManager()
	var schermo: Variant = finestre.getDefaultDisplay() if finestre != null else null
	var frequenze: Variant = schermo.getSupportedRefreshRates() if schermo != null else null
	return massimo(attuale, frequenze if frequenze is PackedFloat32Array else PackedFloat32Array(), risparmio)


## Surface.setFrameRate (Android 11+). Zero ritira il suggerimento quando si torna al menu.
static func suggerisci(hz: int) -> void:
	var attivita: Variant = _attivita()
	if attivita == null or not attivita.has_method("has_java_method") or not attivita.has_java_method("getGodot"):
		return
	var gioco: Variant = attivita.getGodot()
	if gioco == null or not gioco.has_java_method("getRenderView"):
		return
	var vista: Variant = gioco.getRenderView()
	if vista == null or not vista.has_java_method("getView"):
		return
	var controllo: Variant = vista.getView()
	if controllo == null or not controllo.has_java_method("getHolder"):
		return
	var supporto: Variant = controllo.getHolder()
	var superficie: Variant = supporto.getSurface() if supporto != null else null
	if superficie != null and superficie.has_java_method("setFrameRate") and superficie.isValid():
		superficie.setFrameRate(float(hz), 0)   # FRAME_RATE_COMPATIBILITY_DEFAULT, contenuto interattivo
