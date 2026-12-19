class_name PubblicoGpu
extends Node2D
## Il pubblico seduto delle tribune, disegnato dalla GPU. Lo script non disegna mai un tifoso: a inizio partita (o quando cambiano stadio, tempo o divise)
## `imposta` costruisce una MultiMesh con tutti i posti delle tribune, nell'ordine di disegno (dalla fila piu' lontana alla piu' vicina); a ogni fotogramma
## `aggiorna` passa allo shader (tifosi.gdshader) soltanto pochi numeri: scala e CX della camera, il tempo, la squadra che segna e la posizione dell'ola.
## Il disegno e' quello di Pubblico.crowd_row della PWA (stessa posizione, stessi tifosi, stessi pixel); le file lontane e la tribuna vicina restano a trama.
## Il nodo sta dopo lo strato della scenografia (sopra gradini, tetto e corridoi, sotto campo e giocatori) e in coordinate dello schermo.

const STEP: float = 1.55        # metri tra due posti (crowdRow)
const MARGINE: float = 34.0     # metri di tribuna oltre le mete: oltre non arriva nemmeno la camera
## Se falso il pubblico torna al disegno diretto dello script (serve al confronto pixel dei test).
static var attivo: bool = true
## Se vero i tifosi stanno fermi (nessun saltello, ola o esultanza): per il confronto pixel con il disegno diretto.
static var fermi: bool = false

var atlante: AtlanteTifosi
var multimesh: MultiMesh = MultiMesh.new()
var istanza: MultiMeshInstance2D = MultiMeshInstance2D.new()
var materiale: ShaderMaterial = ShaderMaterial.new()
var _aspetto: Array = []
var _righe: Array = []
var _inizi_riga: PackedInt32Array = PackedInt32Array()
const PASSO_BUFFER: int = 12
var _buffer := PackedFloat32Array()
var _param: Dictionary = {}
var costruzioni: int = 0
var costruzione_us: int = 0
var profila_costruzione: bool = false
var celle_e_posti_us: int = 0
var invio_atlante_us: int = 0
var buffer_istanze_us: int = 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mesh: ArrayMesh = ArrayMesh.new()
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	var w: float = AtlanteTifosi.CW
	var h: float = AtlanteTifosi.CH
	a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = 0
	materiale.shader = load("res://grafica/scenario/tifosi.gdshader")
	istanza.multimesh = multimesh
	istanza.material = materiale
	istanza.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(istanza)


## Costruisce i posti. `righe`: le file raccolte da Pubblico.crowd_row durante il disegno della tribuna, [{yb, row, o}] dalla piu' lontana alla piu' vicina.
## Se non e' cambiato niente (stesse file, stesso stadio, stesse divise) non fa nulla.
func imposta(sc: Scena, pub: Pubblico, righe: Array) -> void:
	if righe.is_empty():
		if atlante != null:
			multimesh.instance_count = 0
			materiale.set_shader_parameter("atlante", null)
			atlante = null
			_aspetto.clear()
			_righe.clear()
			_inizi_riga.clear()
			_buffer.clear()
		return
	var aspetto: Array = [sc.lv, sc.wx, sc.uni[0]["shirt"], sc.uni[1]["shirt"],
		sc.uni[0].get("shorts"), sc.uni[1].get("shorts"), sc.side(), sc.land, sc.v.get("fill"),
		sc.v.get("my"), sc.v.get("v"), sc.v.get("big"), StadioOro.attivo(sc.v)]
	if aspetto == _aspetto:
		if righe == _righe:
			return
		if _stessi_posti(righe):
			# Lo zoom cambia solo l'altezza in pixel delle file. Teniamo
			# l'atlante e i dati dello shader e spostiamo le istanze interessate.
			var spostati := false
			for i in righe.size():
				var y: float = righe[i]["yb"]
				if y != float(_righe[i]["yb"]):
					for j in range(_inizi_riga[i], _inizi_riga[i + 1]):
						_buffer[j * PASSO_BUFFER + 7] = y
					spostati = true
			if spostati:
				multimesh.buffer = _buffer
			_righe = righe.duplicate(true)
			return
	_aspetto = aspetto
	_righe = righe.duplicate(true)
	_inizi_riga.clear()
	var t0: int = Time.get_ticks_usec()
	var prima_volta: bool = atlante == null
	if prima_volta:
		atlante = AtlanteTifosi.new()
	else:
		atlante.svuota()
	var istanze: Array = []   # [yb, cella, wx, fase, tipo]
	var vip: bool = StadioOro.attivo(sc.v)
	var seat_w: String = "#e5b53a" if vip else sc.shade("#e9edf3", -0.15)
	var seat_base: String = "#4a2f95" if vip else sc.shade(sc.uni[sc.side()]["shirt"], -0.3)
	for r in righe:
		_inizi_riga.append(istanze.size())
		var yb: int = r["yb"]
		var row: int = r["row"]
		var o: Dictionary = r["o"]
		var lo: float = o["a"] if o.has("a") else -MARGINE
		var hi: float = o["b"] if o.has("b") else Campo.FIELD_L + MARGINE
		var fill: float = float(sc.v["fill"]) * (1.0 - 0.05 * minf(row, 6))
		var dark: float = float(o.get("dark", 0.0))
		var corridoi: int = 32 if o.get("aisle", false) else 0
		var seggiolini: bool = o.get("seat", false)
		var indietro: bool = o.get("back", false)
		var mosaico: bool = o.get("mosaic", false)
		var chiaro: String = sc.shade(seat_w, dark) if dark != 0.0 else seat_w
		var base: String = sc.shade(seat_base, dark) if dark != 0.0 else seat_base
		for k in range(int(floor(lo / STEP)), int(ceil(hi / STEP)) + 1):
			var h: int = sc.ihash(k, row * 131 + 7)
			var wxm: float = k * STEP + (STEP / 2.0 if (row & 1) == 1 else 0.0) + ((h >> 3) % 5) * 0.1
			if wxm < lo or wxm > hi:
				continue
			if (h % 1000) / 1000.0 >= fill:   # posto vuoto: il seggiolino (a mosaico nel grande stadio)
				if seggiolini:
					var c: String = chiaro if (mosaico and ((k >> 2) + row) % 3 == 0) else base
					var cella: int = atlante.cella_seggiolino(c)
					if cella >= 0:
						istanze.append([yb, cella, wxm, 0.0, 16 + corridoi])
				continue
			var t: int = pub.fan_team(wxm, h)
			var cella_t: int = atlante.cella_tifoso(pub, h, t, indietro, row >= 2, dark)
			if cella_t >= 0:
				var fase: float = fposmod(float(h), TAU)
				var tipo: int = (t + 1) + (4 if h % 4 == 0 else 0) + corridoi
				istanze.append([yb, cella_t, wxm, fase, tipo])
				if pub.ha_bandiera(h, t):   # la bandiera sventola sopra la testa: subito dopo il tifoso, come in fanFigure
					var cb: int = atlante.cella_bandiera(pub, t, h % 2 == 1 and t == sc.side())
					if cb >= 0:
						istanze.append([yb, cb, wxm, fase, tipo + 64])
				if vip:   # le torce dei telefoni alle mete
					var torcia: int = atlante.cella_torcia(posmod(h, StadioOro.ORO_NEON.size()))
					if torcia >= 0:
						istanze.append([yb, torcia, wxm, fase, tipo + 256])
				if sc.lv >= 4:   # il flash delle macchine fotografiche alla meta
					var cl: int = atlante.cella_lampo()
					if cl >= 0:
						istanze.append([yb, cl, wxm, fase, tipo + 128])
	_inizi_riga.append(istanze.size())
	var t_atlante: int = Time.get_ticks_usec() if profila_costruzione else 0
	atlante.aggiorna()
	var t_istanze: int = Time.get_ticks_usec() if profila_costruzione else 0
	if prima_volta:
		materiale.set_shader_parameter("atlante", atlante.texture)
	multimesh.instance_count = 0
	multimesh.instance_count = istanze.size()
	# Otto float per la trasformazione 2D e quattro per i dati dello shader.
	# Un solo invio evita due chiamate al renderer per ogni posto.
	var buffer: PackedFloat32Array = PackedFloat32Array()
	buffer.resize(istanze.size() * PASSO_BUFFER)
	for i in istanze.size():
		var d: Array = istanze[i]
		var offset: int = i * PASSO_BUFFER
		buffer[offset] = 1.0
		buffer[offset + 3] = d[2]
		buffer[offset + 5] = 1.0
		buffer[offset + 7] = d[0]
		var cella: int = d[1]
		buffer[offset + 8] = cella % AtlanteTifosi.COLONNE
		buffer[offset + 9] = cella / AtlanteTifosi.COLONNE
		buffer[offset + 10] = d[3]
		buffer[offset + 11] = d[4]
	_buffer = buffer
	multimesh.buffer = buffer
	costruzioni += 1
	var fine: int = Time.get_ticks_usec()
	costruzione_us += fine - t0
	if profila_costruzione:
		celle_e_posti_us += t_atlante - t0
		invio_atlante_us += t_istanze - t_atlante
		buffer_istanze_us += fine - t_istanze


func _stessi_posti(righe: Array) -> bool:
	if righe.size() != _righe.size():
		return false
	for i in righe.size():
		if righe[i]["row"] != _righe[i]["row"] or righe[i]["o"] != _righe[i]["o"]:
			return false
	return true


## Dal ciclo dell'app, a ogni fotogramma: la camera e lo stato della partita (pochi numeri, nessun disegno).
func aggiorna(cam: CameraPartita, g: StatoPartita, lv: int, grande: bool) -> void:
	var bt: float = -9.0
	if g.mode == "banner" and g.banner != null:
		bt = float(g.banner["team"])
	var ola: float = -999.0
	if lv >= 3 and g.mode == "ready" and not grande:
		ola = fmod(float(g.tick) * 15.0, Campo.FIELD_L + 70.0) - 35.0   # la ola tra un punto e l'altro
	_imposta("zoom", cam.s)
	_imposta("cx", float(cam.cx))
	_imposta("tick", float(g.tick))
	_imposta("banner_team", bt)
	_imposta("ola", ola)
	_imposta("corridoio", float(maxi(2, Scena.ri(Tribune.AISLE_W * cam.s / 2.0)) + 3))
	_imposta("anima", 0.0 if fermi else 1.0)
	_imposta("origine_x", global_position.x)
	position = Vector2(0, cam.oyi - int(StratoScenario.ALTEZZA_SOPRA))


func _imposta(nome: String, valore: float) -> void:
	if _param.get(nome) != valore:
		_param[nome] = valore
		materiale.set_shader_parameter(nome, valore)
