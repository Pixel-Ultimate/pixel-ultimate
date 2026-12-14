class_name ReteApp
extends RefCounted
## Il collegamento a internet dell'app: i servizi online (Real player e Superpoteri, statistiche anonime) parlano col database attraverso un `Trasporto`; per le prove da riga di comando restano senza rete
## (rispondono «nessuna connessione») e si sostituiscono con un database finto. L'app lo collega una volta, quando si apre il titolo.

static var collegata: bool = false
## Il tubo dell'app dopo `collega()`. Ultimate Team lo prende quando nasce il suo servizio online (UtApp.online).
static var trasporto: Trasporto = null

## UtApp porta con sé tutto Ultimate Team: lo si raggiunge per percorso e solo se è già caricato, così il titolo non lo compila all'avvio.
const UT_APP: String = "res://app/modalita/ultimate_team.gd"


static func collega() -> void:
	if collegata:
		return
	collegata = true
	if OS.get_name() == "Android" and ProjectSettings.get_setting("pixel_ultimate/app_check_android", false):
		Firebase.app_check = _token_android
	var t: TrasportoHttp = TrasportoHttp.new()
	trasporto = t
	if ResourceLoader.has_cached(UT_APP):
		(load(UT_APP) as GDScript).get("online").fb.trasporto = t
	StatisticheAnonime.istanza.fb.trasporto = t


# Solo per export Android con Firebase configurato e SDK Play Integrity incluso.
static var _provider: Variant = null


static func _token_android() -> String:
	if _provider == null:
		var wrapper: Variant = Engine.get_singleton("JavaClassWrapper")
		if wrapper == null:
			return ""
		var sdk: Variant = wrapper.wrap("com.google.firebase.appcheck.FirebaseAppCheck")
		var factory: Variant = wrapper.wrap("com.google.firebase.appcheck.playintegrity.PlayIntegrityAppCheckProviderFactory")
		if sdk == null or factory == null:
			return ""
		_provider = sdk.getInstance()
		if _provider == null:
			return ""
		_provider.installAppCheckProviderFactory(factory.getInstance())
	var task: Variant = _provider.getAppCheckToken(false)
	var limite := Time.get_ticks_msec() + 10000
	while task != null and not task.isComplete() and Time.get_ticks_msec() < limite:
		await Engine.get_main_loop().process_frame
	if task == null or not task.isComplete() or not task.isSuccessful():
		return ""
	return str(task.getResult().getToken())
