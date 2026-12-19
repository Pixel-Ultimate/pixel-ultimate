class_name PrestazioniMobile
extends Timer
## Il limite riguarda la presentazione. Il passo della simulazione e il dettaglio scelto restano invariati.

var _menu: int
var _campioni: int = 0
var _ritardi: int = 0
var _lenti: int = 0
var _stabili: int = 0
var _scelta: int
var _disponibile: int
var _limite_campo: int = 0
var _suggerimento: int = 0


static func limite(scelta: int, hz: float) -> int:
	var massimo: int = clampi(roundi(hz), 1, 120) if hz > 0.0 and is_finite(hz) else 60
	return mini(massimo, 30 if scelta == 0 else (120 if scelta == 2 else 60))


func _init(meteo: Meteo, imp: Node) -> void:
	_menu = Engine.max_fps
	meteo.dettaglio = clampi(int(imp.ottieni("dettaglio_meteo")), 0, 2)
	_scelta = int(imp.ottieni("frequenza"))
	_disponibile = _massimo()
	_applica(_disponibile)
	wait_time = 3.0
	timeout.connect(_adatta)
	autostart = true


func _massimo() -> int:
	return limite(_scelta, FrequenzaAndroid.disponibile() if _scelta == 2 else DisplayServer.screen_get_refresh_rate())


func _applica(fps: int) -> void:
	if Engine.max_fps != fps:
		Engine.max_fps = fps
	var richiesta: int = fps if fps > 60 else 0
	if _suggerimento != richiesta:
		_suggerimento = richiesta
		FrequenzaAndroid.suggerisci(richiesta)


## Il campo si ferma durante la presa. Se era sceso a 30 FPS, ritenta fino a 60
## per la barra. Mantiene sia la scelta esplicita di 30 sia i limiti più alti.
func scena_laterale(attiva: bool) -> void:
	if attiva == (_limite_campo > 0):
		return
	if attiva:
		_limite_campo = Engine.max_fps
		_applica(mini(_disponibile, maxi(60, _limite_campo)))
	else:
		_applica(mini(_disponibile, _limite_campo))
		_limite_campo = 0


func campiona(dt: float) -> void:
	if _limite_campo == 0 and Engine.max_fps > 60:
		_campioni += 1
		if dt > 1.0 / 40.0:
			_ritardi += 1


func _adatta() -> void:
	# Gli FPS medi possono nascondere molti intervalli sopra i 25 ms.
	var irregolare := _campioni >= 90 and _ritardi * 20 >= _campioni
	_campioni = 0
	_ritardi = 0
	_disponibile = _massimo()
	if _limite_campo == 0:
		_applica(_prossimo(Engine.max_fps, _disponibile, Engine.get_frames_per_second(), irregolare))
	elif _disponibile < Engine.max_fps:
		_applica(_disponibile)


## Non bloccare a 60 un telefono che sta comunque disegnando 80-100 FPS.
## Tre campioni lenti prima di scendere, cinque stabili per riprovare il livello superiore.
func _prossimo(attuale: int, massimo: int, misurati: float, irregolare: bool = false) -> int:
	if massimo < attuale:
		_lenti = 0
		_stabili = 0
		return massimo
	var soglia: float = 56.0 if attuale > 60 else attuale * 0.83
	_lenti = _lenti + 1 if misurati < soglia or irregolare else 0
	_stabili = _stabili + 1 if attuale < massimo and misurati >= attuale * 0.93 else 0
	if _lenti >= 3:
		_lenti = 0
		return 60 if attuale > 60 else mini(attuale, 30)
	if _stabili >= 5:
		_stabili = 0
		return mini(massimo, 60) if attuale < 60 else massimo
	return attuale


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		# La superficie Android può essere stata ricreata durante la sospensione.
		_lenti = 0
		_stabili = 0
		_disponibile = _massimo()
		_campioni = 0
		_ritardi = 0
		_suggerimento = -1
		_applica(mini(Engine.max_fps, _disponibile))


func _exit_tree() -> void:
	if _suggerimento > 0:
		FrequenzaAndroid.suggerisci(0)
	Engine.max_fps = _menu
