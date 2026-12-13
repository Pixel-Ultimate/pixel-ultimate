class_name PrestazioniMobile
extends Timer
## Il limite riguarda la presentazione. Il passo della simulazione resta quello del motore.
## A carico persistente si alleggerisce prima il meteo, poi si riduce la frequenza per la partita.

var _meteo: Meteo
var _menu: int
var _lenti: int = 0
var _scelta: int
var _limite_campo: int = 0


static func limite(scelta: int, hz: float) -> int:
	var massimo: int = clampi(roundi(hz), 1, 120) if hz > 0.0 and is_finite(hz) else 60
	return mini(massimo, 30 if scelta == 0 else (120 if scelta == 2 else 60))


func _init(meteo: Meteo, imp: Node) -> void:
	_meteo = meteo
	_menu = Engine.max_fps
	_meteo.dettaglio = clampi(int(imp.ottieni("dettaglio_meteo")), 0, 2)
	_scelta = int(imp.ottieni("frequenza"))
	Engine.max_fps = limite(_scelta, DisplayServer.screen_get_refresh_rate())
	if Engine.max_fps <= 30:
		_meteo.dettaglio = 0
	wait_time = 3.0
	timeout.connect(_adatta)
	autostart = true


## Il campo si ferma durante la presa. Se era sceso a 30 FPS, ritenta fino a 60
## per la barra. Mantiene sia la scelta esplicita di 30 sia i limiti più alti.
func scena_laterale(attiva: bool) -> void:
	if attiva == (_limite_campo > 0):
		return
	var massimo: int = limite(_scelta, DisplayServer.screen_get_refresh_rate())
	if attiva:
		_limite_campo = Engine.max_fps
		Engine.max_fps = mini(massimo, maxi(60, _limite_campo))
	else:
		Engine.max_fps = mini(massimo, _limite_campo)
		_limite_campo = 0


func _adatta() -> void:
	if _limite_campo > 0:
		return
	var massimo: int = limite(2, DisplayServer.screen_get_refresh_rate())
	if massimo < Engine.max_fps:
		Engine.max_fps = massimo
	if Engine.get_frames_per_second() >= float(Engine.max_fps) * 0.83:
		_lenti = 0
		return
	_lenti += 1
	if _lenti < 3:
		return
	_lenti = 0
	if _meteo.dettaglio > 0:
		_meteo.dettaglio -= 1
	elif Engine.max_fps > 60:
		Engine.max_fps = 60
	elif Engine.max_fps > 30:
		Engine.max_fps = 30


func _exit_tree() -> void:
	Engine.max_fps = _menu
