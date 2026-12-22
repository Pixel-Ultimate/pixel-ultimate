class_name MovimentoVisivo
extends RefCounted
## Interpola le coordinate del campo prima dell'arrotondamento ai pixel.
## Il motore conserva le posizioni reali per comandi, collisioni e replay.

# Oltre questi spostamenti in un singolo passo si tratta di un riposizionamento.
const SALTO_ATLETA_M2: float = 1.0
const SALTO_DISCO_M2: float = 4.0
const QUOTA_PULL: float = 2.3   # solo app: quanto si alza sullo schermo il pull rispetto alla quota vera (gli altri lanci alti 1,7), per leggerne l'arco
const DURATA_SCIA: float = 11.0 / 60.0

var scia: Array[Dictionary] = []
var _scia_volo: Variant
var _precedenti: Dictionary = {}
var _volo: Variant
var _portatore: Variant
var _punto: int = -1
var _prima: Vector3
var _peso: float = 1.0
var disco_visivo: Vector3


## Stato solo grafico. Anche se vengono recuperati più passi, resta l'ultimo intervallo.
func acquisisci(s: MatchSim) -> void:
	var g: StatoPartita = s.g
	_precedenti.clear()
	if g.mode != "play":
		return
	_punto = int(g.point_no)
	_portatore = g.holder
	_volo = g.flight if g.flight != null else g.pull
	_prima = Vector3(g.disc.x, g.disc.y, g.disc.z)
	for squadra in s.t:
		for q: GiocatoreSim in squadra:
			_precedenti[q] = Vector2(q.x, q.y)


func interpola(g: StatoPartita, resto: float, attiva: bool) -> void:
	_peso = 1.0
	disco_visivo = Vector3(g.disc.x, g.disc.y, g.disc.z)
	var volo: Variant = g.flight if g.flight != null else g.pull
	var fermo: bool = g.mode != "play" or g.paused == true or g.zoom_hold == true or g.scheme_open
	var cambio: bool = _punto != int(g.point_no) or _portatore != g.holder or not is_same(_volo, volo)
	if not attiva or fermo or cambio:
		_precedenti.clear()
		return
	if _precedenti.is_empty():
		return
	_peso = clampf(resto / Punto.SIM_STEP, 0.0, 1.0)
	if volo != null and _prima.distance_squared_to(disco_visivo) < SALTO_DISCO_M2:
		disco_visivo = _prima.lerp(disco_visivo, _peso)


func posizione(q: GiocatoreSim) -> Vector2:
	var ora := Vector2(q.x, q.y)
	if _peso >= 1.0:
		return ora
	var da: Vector2 = _precedenti.get(q, ora)
	return da.lerp(ora, _peso) if da.distance_squared_to(ora) < SALTO_ATLETA_M2 else ora


func disco(g: StatoPartita) -> Vector3:
	return disco_visivo if _peso < 1.0 else Vector3(g.disc.x, g.disc.y, g.disc.z)


func azzera_scia() -> void:
	scia.clear()
	_scia_volo = null


func campiona_scia(volo: Variant, punto: Vector3, tempo: float) -> void:
	if not is_same(volo, _scia_volo):
		scia.clear()
		_scia_volo = volo
	while not scia.is_empty() and tempo - scia[0].t > DURATA_SCIA + 0.00001:
		scia.pop_front()
	if not scia.is_empty() and scia.back().t == tempo:
		scia.pop_back()
	scia.append({"p": punto, "t": tempo})


## Il percorso del pull a terra, curvato dal vento: un punto ogni cinque della traiettoria.
func disegna_percorso(p: Pittore, cam: CameraPartita, pull: Dictionary) -> void:
	var punti: PackedVector3Array = pull["punti"]
	for i in range(1, punti.size(), 5):
		p.px(cam.sxw(pull["sx"] + punti[i].x), cam.syw(pull["sy"] + punti[i].y), 2, 1, "rgba(255,255,255,.55)")


func disegna_scia(p: Pittore, cam: CameraPartita, volo: Variant, punto: Vector3, tempo: float) -> void:
	if volo == null:
		if _scia_volo != null:
			azzera_scia()
		return
	campiona_scia(volo, punto, tempo)
	if scia.size() < 2:
		return
	var a: Vector3 = scia[0].p
	var x := cam.sxw(a.x)
	var y := cam.syw(a.y) - a.z * cam.s * 0.5
	for i in range(1, scia.size()):
		var b: Vector3 = scia[i].p
		var bx := cam.sxw(b.x)
		var by := cam.syw(b.y) - b.z * cam.s * 0.5
		var k: float = float(i) / scia.size()
		var colore := "#ffffff" if k > 0.66 else ("#e6f0dc" if k > 0.33 else "#c6dcb2")
		p.pline(x, y, bx, by, colore, 2 if k > 0.66 else 1)
		x = bx
		y = by
