class_name DisegnoOmini
extends RefCounted
## Gli omini a pixel e il disco. PWA: puppet, puppetDive, diveProg, diveAir, poseOf, drawPlayers, drawDisc, pdiscSprite (20-ui/02-pixel-art.js).
## I dati di animazione vivono in `an` per giocatore, senza modificare il motore (docs/DIFFERENZE-NOTE.md, D-02).
## Gli eroi dei Superpoteri sono in grafica/superpoteri/ (aspetto, teste, effetti). Le scie di chi e' in serie sono in serie_a_terra.gd.

const DEF_LOOK: Dictionary = Aspetto.DEF_LOOK
## Corsa a 6 fotogrammi (mezzo ciclo = 3): [piede d'appoggio, piede in volo, alzata del piede in volo, molleggio del corpo].
const RUN_F: Array = [[2, -3, 1, 1], [0, 0, 3, 0], [-3, 3, 2, -1]]
const PH: int = 20   # altezza dello sprite in pixel: la pixel-art non si scala

var p: Pittore
var cam: CameraPartita
var effetti: Effetti
var pal: Dictionary = {}
var uni: Array = []
## Dati di animazione per giocatore (chiave: GiocatoreSim).
var an: Dictionary = {}
var movimento := MovimentoVisivo.new()
var last_fl: Variant = null
var last_pull: Variant = null
var disc_scr: Vector2 = Vector2(-99, -99)
## Dove stanno i nodi dei giocatori (strati trattenuti): un NodoOmino per giocatore, nell'ordine di disegno.
var contenitore: Node2D
var nodi: Dictionary = {}
var _nomi: Array = []
var _guidato: GiocatoreSim
var _prossimo: GiocatoreSim
var _visibili: Dictionary = {}
var _registro: RegistroDisegno = RegistroDisegno.new()
var _pittore_posa: Pittore = Pittore.new(_registro)
const MAX_REGISTRAZIONI: int = 3   # pose nuove (mai viste) disegnate al massimo per fotogramma
var _registrate: int = 0
var misura_pose: MisuraPose
var _look_corrente: Variant = null
var a_ph_corrente: float = 0.0   # la fase della corsa del giocatore che si sta disegnando (puppet la legge)
var verifica_errori: int = 0
var verifica_controlli: int = 0
var _tick: float = 0.0
var esultanze: Esultanze


func _init(pittore: Pittore, camera: CameraPartita, fx: Effetti) -> void:
	p = pittore
	cam = camera
	effetti = fx
	esultanze = Esultanze.new(self, camera, fx)


static func _ri(x: float) -> int:
	return int(Js.arrotonda(x))


func _a(q: GiocatoreSim) -> Dictionary:
	var d: Variant = an.get(q)
	if d == null:
		d = {"ph": 0.0, "fc": 0, "arm_t": 0.0, "arm_t0": 0.0, "was_brk": false, "pv": 0.0, "lf": null, "turn_t": 0.0, "air": false, "land_t": 0.0, "hx": 0, "hy": 0, "ht": -1.0, "bd": 0}
		an[q] = d
	return d


## Il punto di inizio partita (placeTeams azzera p.ph nel motore): la fase della corsa riparte da zero.
func nuovo_punto() -> void:
	for d in an.values():
		d["ph"] = 0.0


static func look_of(q: GiocatoreSim) -> Dictionary:
	return q.look if (q != null and not q.look.is_empty()) else DEF_LOOK


func _nodo(q: GiocatoreSim) -> NodoOmino:
	var n: Variant = nodi.get(q)
	if n == null:
		n = NodoOmino.new()
		contenitore.add_child(n)
		nodi[q] = n
	return n


## Parametri discreti che determinano i pixel della posa attorno a (x, y).
const POSE_ID: Dictionary = {"run": 0, "hold": 1, "aim": 2, "throw": 3, "mark": 4, "reach": 5, "jump": 6, "one": 7, "clap": 8, "runcatch": 9, "cheer": 10, "sad": 11}
const KIND_ID: Dictionary = {"backhand": 0, "forehand": 1, "hammer": 2, "scoober": 3, "huck": 4}


## Chiave intera dei pixel della posa rispetto ai piedi, senza allocazioni per giocatore e fotogramma.
func _chiave_puppet(x: int, f: int, pose: String, ph: float, run: float, arm: float, view: int, brk: bool, kind: String, ca: float, lungo: bool, pow_v: float, land: bool, lk_style: int) -> int:
	var moving: bool = run > 0.18
	var fast: bool = run > 0.45
	var fr: int = posmod(int(floor(ph / (PI * 2.0) * 6.0)) % 6 + 6, 6) if moving else 0
	var hop: int = 0
	if pose == "cheer":
		hop = 3 if sin(_tick * 12.0 + x * 0.7) > 0.0 else 0
	elif pose == "jump":
		hop = _ri(10.0 * sin(PI * clampf(arm, 0.0, 1.0)))
	var k: int = (1 if f > 0 else 0) | (int(POSE_ID.get(pose, 0)) << 1) | (int(moving) << 5) | (int(fast) << 6) | (view << 7) | (fr << 9) | (hop << 12)
	if pose == "throw":
		var tu: float = 1.0 - clampf(arm, 0.0, 1.0)
		k |= (1 + (0 if tu < 0.25 else (1 if tu < 0.6 else 2))) << 16
		if lungo:
			k |= 1 << 38
		k |= int(KIND_ID.get(kind, 0)) << 35
	elif pose == "aim":
		var pw: float = clampf(pow_v, 0.0, 1.0)
		k |= (_ri(4 * pw) << 18) | (_ri(3 * pw) << 21) | (_ri(2 * pw) << 23) | (_ri(pw) << 25) | (int(pw > 0.35) << 26) | (int(pw > 0.7) << 27) | (int(pw > 0.9 and sin(_tick * 40.0) > 0.0) << 28)
		k |= int(KIND_ID.get(kind, 0)) << 35
	if ca >= 0.0:
		var cb: int = 0
		for soglia in CA_SOGLIE:
			if ca >= soglia:
				cb += 1
		if ca > 0.08:
			cb += 10
		k |= cb << 29
	if brk and moving:
		k |= 1 << 34
	if land:
		k |= 1 << 39
	if not moving and pose != "cheer" and pose != "jump" and sin(_tick * 2.4 + x * 0.37) > 0.55:
		k |= 1 << 40   # respiro
	if pose == "mark" and sin(_tick * 9.0 + x) > 0.0:
		k |= 1 << 41
	if fast and view == 0 and lk_style == 3 and sin(ph) > 0.0:
		k |= 1 << 42   # coda che ondeggia
	return k


const CA_SOGLIE: Array = [0.0, 0.08, 0.1, 0.14, 0.2, 0.22, 0.24, 0.3]


## Gli argomenti di puppet per chi esulta (la posa viene da esultanze.gd): verso, posa, corsa, vista, fase e opzioni (ex.cel porta tutta la posa).
static func argomenti_cel(C: Dictionary) -> Dictionary:
	var view: int = int(C.get("view", 0))
	return {"fp": int(C["f"]), "pp": String(C.get("pose", "")), "run": float(C.get("run", 0.0)), "view": view, "ph": float(C.get("ph", 0.0)), "ex": {"cp": C.get("cp"), "view": view, "ca": -1.0, "cel": C}}


## La chiave della posa di chi esulta (esultanze.gd): corsa e festa semplice come le pose normali; le pose «cel» e il tuffo di festa in una stringa con i valori
## gia' arrotondati come li usa puppet (le posizioni in virgola mobile non si ripetono mai uguali).
func _chiave_cel(C: Dictionary, x: int, an: int, lk_style: int) -> Variant:
	if C.has("dive"):
		return "d%d|%d|%d" % [int(C["dive"]["dir"]), _ri(float(C["dive"]["lift"])), an]
	var pose: String = C["pose"]
	var cp: Variant = C.get("cp")
	if pose != "cel":
		return _chiave_puppet(x, int(C["f"]), pose, float(C.get("ph", 0.0)), float(C.get("run", 0.0)), 0.0, int(C.get("view", 0)), false, "backhand", -1.0, false, 0.0, false, lk_style) | (an << 45)
	var ab: bool = Js.vero(cp.get("ab"))
	var t: String = "c%d|%d|%d|%d|%d|%d|%d|%d" % [int(C["f"]), int(cp.get("view", 0)), int(ab), _ri(float(cp.get("hop", 0))), _ri(float(cp.get("crouch", 0))), _ri(float(cp.get("lean", 0))), int(Js.vero(C.get("bare"))), an]
	if cp.has("h"):
		for q in cp["h"]:
			t += "|h%d,%d" % [_ri(float(q[0])), _ri(float(q[1]))]
	if cp.has("lg"):
		for q in cp["lg"]:
			t += "|l%d,%d" % [_ri(float(q[0])), _ri(float(q[1]))]
	return t


## Il dizionario di opzioni che puppet si aspetta (si costruisce solo quando una posa va davvero disegnata).
static func _ex(brk: bool, view: int, kind: String, ca: float, lungo: bool, pow_v: float, land: bool) -> Dictionary:
	return {"brk": brk, "view": view, "kind": kind, "ca": ca, "long": lungo, "pow": pow_v, "land": land}


var VERIFICA_POSE: bool = OS.has_environment("VERIFICA_POSE")   # prova: a ogni posa riusata ridisegna e confronta (cerca componenti mancanti nella chiave)


## Disegna una posa dei piedi in (x, y) in un registro e la salva come texture del nodo (le coordinate registrate sono quelle dello schermo).
func _registra(nodo: NodoOmino, q: GiocatoreSim, k: Variant, x: int, y: int, dvp: float, ddir: int, ghost: bool, an: int, en: int, air: float, fp: int, pp: String, run: float, arm: float, ex: Dictionary, dva: bool, g: StatoPartita) -> void:
	var inizio: int = Time.get_ticks_usec() if misura_pose != null else 0
	var reg: RegistroDisegno = _disegna_posa(q, x, y, dvp, ddir, ghost, an, en, air, fp, pp, run, arm, ex, dva, g, nodo)
	var raster: int = Time.get_ticks_usec() if misura_pose != null else 0
	var espulsa: bool = misura_pose != null and not reg.rett.is_empty() and k != null and nodo.pose.size() >= NodoOmino.MAX_POSE
	nodo.salva_posa(k, reg, x, y, nodo.mano)
	if misura_pose != null:
		misura_pose.registra(inizio, raster, not reg.rett.is_empty(), espulsa)


func _disegna_posa(q: GiocatoreSim, x: int, y: int, dvp: float, ddir: int, ghost: bool, an: int, en: int, air: float, fp: int, pp: String, run: float, arm: float, ex: Dictionary, dva: bool, g: StatoPartita, nodo: NodoOmino) -> RegistroDisegno:
	var reg: RegistroDisegno = _registro
	reg.svuota()
	var vero: Pittore = p
	p = _pittore_posa
	var cel: Variant = ex.get("cel")   # chi esulta (esultanze.gd): ombra e omino dalla posa data da fuori
	if cel != null and cel.has("dive"):
		p.pell(x + int(cel["dive"]["dir"]) * 5 + 1, y, 10, 1, "rgba(10,30,10,.28)")
	else:
		p.pell(x + (ddir * 5 * dvp if dva else 0.0) + 1, y, 5 + _ri(5 * dvp), 1, "rgba(10,30,10,.12)" if ghost else "rgba(10,30,10,.28)")   # ombra
	if ex.has("serie"):
		SerieATerra.disegna(p, ex["serie"], x, y, q, a_ph_corrente)
	var tipo_anello: int = an & 7
	if tipo_anello == 1 or tipo_anello == 2:
		var pu: int = tipo_anello - 1
		p.pring(x, y, 9 + pu, 3, Pittore.OUT, 3)
		p.pring(x, y, 9 + pu, 3, pal["gold"], 1)
	elif tipo_anello == 3 or tipo_anello == 4:
		p.pring(x, y, 9, 3, "#ff8a5c" if tipo_anello == 4 else "#ffffff", 1, 2)   # arancione: marca in anticipo
	if (an & 8) != 0:   # il difensore che stai guidando
		var pc: int = 1 if (an & 16) != 0 else 0
		p.pring(x, y, 10 + pc, 4, Pittore.OUT, 3)
		p.pring(x, y, 10 + pc, 4, pal["sky"], 1)
		p.parrow(x, y - PH - 16 - pc, 1, Pittore.OUT, 5)
		p.parrow(x, y - PH - 15 - pc, 1, pal["sky"], 4)
	var un: Dictionary = uni[q.t]
	var lk: Dictionary = EroiAspetto.aspetto(g, q, look_of(q))
	if cel != null and Js.vero(cel.get("bare")):   # senza maglia (esultanza dell'universe)
		un = un.duplicate()
		un["shirt"] = lk["skin"]
		un["shirtB"] = ""
		un["pat"] = ""
	var prima: int = reg.rett.size()
	if g.hero_on:
		ex = ex.duplicate()
		ex["hero"] = EroiAspetto.testa(g, q) if (ghost or EroiAspetto.visibile(g, q)) else null
		ex["sc"] = EroiAspetto.scala(g, q)
	if cel != null and cel.has("dive"):
		puppet_dive(x, y, un, lk, int(cel["dive"]["dir"]), float(cel["dive"]["lift"]))
		nodo.mano = Vector2i.ZERO
	elif dvp > 0.45:
		nodo.mano = puppet_dive(x + ddir * 6 * dvp, y, un, lk, ddir, 2.0 + 7.0 * air) - Vector2i(x, y)
	else:
		nodo.mano = puppet(x, y, un, lk, fp, pp, a_ph_corrente, run, arm, ex) - Vector2i(x, y)
	if g.hero_on:
		if ghost:   # la copia del tuo clone la vedi con un velo azzurro (trasparente la rende il nodo)
			for i in range(prima, reg.colori.size()):
				var c: Color = reg.colori[i]
				reg.colori[i] = Color(c.lerp(Color(160 / 255.0, 230 / 255.0, 1.0), 0.5), c.a)
		EroiEffetti.brina(p, q, x, y)
	if (en & 3) == 1:   # barretta sotto i tuoi quando calano; goccia di sudore sugli avversari sfiniti
		p.px(x - 5, y + 3, 11, 3, Pittore.OUT)
		p.px(x - 4, y + 4, (en >> 2) & 15, 1, [pal["red"], "#ff9a3a", pal["gold"]][(en >> 6) & 3])
	elif (en & 3) == 2:
		p.px(x + 4, y - PH + 1, 1, 1, pal["sky"])
		p.px(x + 4, y - PH + 2, 2, 2, pal["sky"])
	p = vero
	return reg


## Prova: la posa riusata e' uguale a quella che si disegnerebbe adesso?
func _verifica(nodo: NodoOmino, q: GiocatoreSim, k: Variant, x: int, y: int, dvp: float, ddir: int, ghost: bool, an: int, en: int, air: float, fp: int, pp: String, run: float, arm: float, ex: Dictionary, dva: bool, g: StatoPartita) -> void:
	var m0: Vector2i = nodo.mano
	var reg: RegistroDisegno = _disegna_posa(q, x, y, dvp, ddir, ghost, an, en, air, fp, pp, run, arm, ex, dva, g, nodo)
	var tmp: NodoOmino = NodoOmino.new()
	tmp.salva_posa(null, reg, x, y, nodo.mano)
	var a: Image = nodo.texture.get_image() if nodo.texture != null else null
	var b: Image = tmp.texture.get_image() if tmp.texture != null else null
	var uguali: bool = (a == null and b == null) or (a != null and b != null and a.get_size() == b.get_size() and a.get_data() == b.get_data() and nodo.offset == tmp.offset and m0 == tmp.mano)
	if not uguali:
		verifica_errori += 1
		printerr("POSA DIVERSA ", k)
	verifica_controlli += 1
	tmp.free()


# ---------------------------------------------------------------- replay

## PWA: la parte di rpRecord che prepara un fotogramma (posizione, aspetto, posa, tuffo di tutti e 14 i giocatori e il disco). Lo chiama ReplayMeta.registra.
func cattura(s: MatchSim) -> Dictionary:
	var g: StatoPartita = s.g
	var tutti: Array = s.t[0] + s.t[1]
	var lista: Array = []
	var holder: int = -1
	for i in tutti.size():
		var q: GiocatoreSim = tutti[i]
		if q == g.holder and g.flight == null and (g.walk == null or Js.vero(g.walk.get("stage"))):
			holder = i
		var a: Dictionary = _a(q)
		lista.append({"team": q.t, "look": EroiAspetto.aspetto(g, q, look_of(q)), "hero": EroiAspetto.testa(g, q) if EroiAspetto.visibile(g, q) else null, "scale": EroiAspetto.scala(g, q), "x": q.x, "y": q.y, "face": a["fc"] if a["fc"] != 0 else int(g.dir[q.t]), "speed": Vector2(q.vx, q.vy).length(),
			"phase": a["ph"], "pose": pose_of(g, q, {}), "dive": dive_prog(g, q), "dir": int(q.dv["dir"]) if q.dv != null else 1, "air": dive_air(g, q) if q.dv != null else 0.0})
	var d: Dictionary = g.disc
	return {"p": lista, "d": [d["x"], d["y"], d["z"]], "h": holder, "kind": g.flight["kind"] if g.flight != null else null}


func disegna_replay(frame: Dictionary, look: Dictionary) -> void:
	pal = look["pal"]
	uni = look["uni"]
	DisegnoReplay.disegna(self, frame, _tick)


# ---------------------------------------------------------------- tuffo

## PWA: diveProg(p). Avanzamento del tuffo (0 in piedi, 1 disteso). Finito il tuffo la PWA azzerava p.dv: qui si considera finito.
func dive_prog(g: StatoPartita, q: GiocatoreSim) -> float:
	var dv: Variant = q.dv
	if dv == null:
		return 0.0
	var tk: float = float(g.tick)
	if dv.get("end") != null and tk >= float(dv["end"]):
		var r: float = (tk - float(dv["end"]) - 0.45) / 0.6
		if r >= 1.0:
			return 0.0
		return _ease(clampf(1.0 - maxf(0.0, r), 0.0, 1.0))
	return _ease(clampf((tk - float(dv["t0"])) / 0.3, 0.0, 1.0))


static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


## Il tuffo e' ancora in corso (nella PWA: p.dv non ancora azzerato dal disegno).
func dv_attivo(g: StatoPartita, q: GiocatoreSim) -> bool:
	var dv: Variant = q.dv
	if dv == null:
		return false
	return dv.get("end") == null or (float(g.tick) - float(dv["end"]) - 0.45) / 0.6 < 1.0


## PWA: diveAir(p). Altezza del tuffo; all'atterraggio un po' di polvere (con il caso della grafica).
func dive_air(g: StatoPartita, q: GiocatoreSim) -> float:
	var dv: Variant = q.dv
	if dv == null:
		return 0.0
	var u: float = clampf((float(g.tick) - float(dv["t0"])) / 0.55, 0.0, 1.0)
	var a: Dictionary = _a(q)
	if u >= 1.0 and a.get("atterrato") != dv:
		a["atterrato"] = dv
		if not dv.get("landed_fx", false):
			for k in 7:
				effetti.add_fx({"t": "dust", "x": q.x, "y": q.y, "vx": (effetti.rng.prossimo() - 0.5) * 3.0 + float(dv["dir"]) * 2.0, "vy": (effetti.rng.prossimo() - 0.5) * 1.6, "z": 0.1, "vz": 0.5, "life": 0.7, "max": 0.7, "r": 0.2})
	return sin(PI * u)


## PWA: poseOf(p). ing: {mira: bool} dall'interfaccia (si sta mirando con il disco in mano).
func pose_of(g: StatoPartita, q: GiocatoreSim, ing: Dictionary) -> String:
	if g.mode == "banner" and g.banner != null:
		return "cheer" if q.t == int(g.banner["team"]) else "sad"
	if q.cfx != null and float(g.tick) < float(q.cfx["until"]):
		var k: String = q.cfx["k"]
		return "jump" if k == "salto" else ("one" if k == "mano" else ("clap" if k == "semplice" else ("runcatch" if k == "corsa" else "reach")))
	if _a(q)["arm_t"] > 0.0:
		return "throw"
	if q == g.holder and q.t == 0 and ing.get("mira", false) and g.flight == null:
		return "aim"   # stai mirando: il braccio si carica
	if q == g.holder or q == g.puller:
		return "hold"
	if q == g.marker and g.holder != null and Vector2(q.x - g.holder.x, q.y - g.holder.y).length() < 4.0:
		return "mark"
	var f: Variant = g.flight if g.flight != null else (g.pull if (g.pull != null and not g.pull["landed"]) else null)
	if f != null and q.fl != null and f["T"] - f["t"] < 0.4 and Vector2(q.x - q.fl["x"], q.y - q.fl["y"]).length() < 3.2:
		return "reach"
	return "run"


# ---------------------------------------------------------------- omino

## PWA: puppet(x,y,un,lk,f,pose,ph,run,arm,ex). Restituisce la posizione della mano vicina (il disco la segue).
func puppet(xf: float, yf: float, un: Dictionary, lk: Dictionary, f: int, pose: String, ph: float, run: float, arm: float, ex: Dictionary) -> Vector2i:
	var x: int = _ri(xf)
	var y: int = _ri(yf)
	var ops: Array = []
	var rr: Callable = func(a: int, b: int, w: int, h: int, c: String) -> void: ops.append([a, b, w, h, c])
	var lm: Callable = func(ax: int, ay: int, bx: int, by2: int, c: String, c2: String, cut: float) -> void:
		var n: int = maxi(absi(bx - ax), absi(by2 - ay))
		if n == 0:
			n = 1
		for i in n + 1:
			var u: float = float(i) / n
			ops.append([_ri(ax + (bx - ax) * u), _ri(ay + (by2 - ay) * u), 2, 2, c2 if (c2 != "" and u >= cut) else c])
	var costume: String = str(un.get("skin", ""))
	var skin: String = AspettoSkin.tinta(costume, str(lk["skin"]))
	var skin2: String = Pittore.shade(skin, -0.16)
	var hair: String = lk["hair"]
	var shirt: String = skin if costume == EquipaggiamentoUt.SKIN_TIFOSO else un["shirt"]
	var shirt2: String = Pittore.shade(shirt, -0.22)
	var sock2: String = Pittore.shade(un["socks"], -0.22)
	var shoe2: String = Pittore.shade(un["shoe"], 0.12)
	var cp: Variant = (ex.get("cp") if ex.get("cp") != null else {}) if pose == "cel" else null   # posa delle esultanze (esultanze.gd): mani, gambe, salto, accovacciata e vista date da fuori
	var moving: bool = cp == null and run > 0.18
	var fast: bool = run > 0.45
	var view: int = int(ex.get("view", 0)) if moving else (int(cp.get("view", 0)) if cp != null else (2 if ex.get("view") == 2 else 0))
	var cheer: bool = pose == "cheer"
	var mark: bool = pose == "mark"
	var fr: int = posmod(int(floor(ph / (PI * 2.0) * 6.0)) % 6 + 6, 6) if moving else 0
	var half: int = 1 if fr >= 3 else 0
	var rf: Array = RUN_F[fr % 3]
	var k: float = 1.0 if fast else 0.6
	var hop: int = 0
	if cheer:
		hop = 3 if sin(_tick * 12.0 + x * 0.7) > 0.0 else 0
	elif pose == "jump":
		hop = _ri(10.0 * sin(PI * clampf(arm, 0.0, 1.0)))
	elif cp != null:
		hop = _ri(float(cp.get("hop", 0)))
	var tu: float = 1.0 - clampf(arm, 0.0, 1.0) if pose == "throw" else 0.0
	var lg: bool = ex.get("long", false)
	var pw: float = clampf(float(ex.get("pow", 0.0)), 0.0, 1.0) if pose == "aim" else 0.0
	var cka: float = float(ex["ca"]) if float(ex.get("ca", -1.0)) >= 0.0 else -1.0
	var kind: String = ex.get("kind", "backhand")
	var crouch: int = (2 if ex.get("land", false) else 0) + ((2 if pw > 0.7 else (1 if pw > 0.35 else 0)) if pose == "aim" else 0) + (((2 if lg else 1)) if (pose == "throw" and tu < 0.25) else 0) \
		+ (1 if (pose == "throw" and (kind == "hammer" or kind == "scoober") and tu >= 0.25 and tu < 0.6) else 0) + (2 if (pose == "one" and cka < 0.2) else 0) + (1 if (pose == "clap" and cka >= 0.1 and cka < 0.24) else 0)
	var breathe: int = 1 if (not moving and not cheer and cp == null and pose != "jump" and sin(_tick * 2.4 + x * 0.37) > 0.55) else 0
	var dyb: int = (_ri(rf[3] * k) if moving else (1 if mark else (_ri(float(cp.get("crouch", 0))) if cp != null else 0))) + (0 if cp != null else crouch)
	var gy: int = y - hop
	var by: int = gy + dyb
	var sy: int = by - 14 + breathe
	var t_top: int = by - 20 + breathe + (1 if pose == "sad" else 0)
	var caught: bool = cka >= 0.0 and cka < 0.3
	var recoil: int = -f if (caught and cka > 0.08 and cka < 0.22) else 0
	var lean: int = f if fast else 0
	if ex.get("brk", false) and moving:
		lean = -f
	if pose == "aim":
		lean = -f
	if (pose == "throw" and tu < 0.6) or pose == "one" or pose == "runcatch":
		lean = f
	if cp != null:
		lean = _ri(float(cp.get("lean", 0))) * f
	lean += recoil
	AspettoSkin.dietro(costume, rr, x, by, f, fr, view)
	# GAMBE: quella lontana (dietro) e' piu' scura
	for i in [-1, 1]:
		var far: bool = i < 0
		var hx: int = x - 1 + (1 if i > 0 else -1)
		var sk: String = skin2 if far else skin
		var so: String = sock2 if far else un["socks"]
		var sh: String = shoe2 if far else un["shoe"]
		var dx: int = 0
		var lift: int = 0
		if cp != null and cp.has("lg"):   # cp.ab: x sullo schermo (vista di fronte), altrimenti in avanti
			var gam: Array = cp["lg"][0 if i < 0 else 1]
			dx = _ri(float(gam[0])) * (1 if Js.vero(cp.get("ab")) else f)
			lift = _ri(float(gam[1]))
		elif moving and view == 0:
			var planted: bool = (i < 0) == (half == 0)
			dx = _ri((rf[0] if planted else rf[1]) * k) * f
			lift = 0 if planted else _ri(rf[2] * (1.0 if fast else 0.67))
		elif moving:
			var planted2: bool = (i < 0) == (half == 0)
			lift = 0 if planted2 else (3 if fr % 3 == 1 else 1)
		elif pose == "throw":
			dx = ((5 + (1 if lg else 0) if tu < 0.25 else (4 if tu < 0.6 else 2)) if i > 0 else -(4 + (1 if lg else 0) if tu < 0.25 else (3 if tu < 0.6 else 1))) * f
		elif pose == "aim":
			dx = (2 + _ri(3 * pw) if i > 0 else -(2 + _ri(2 * pw))) * f
		elif pose == "one":
			dx = ((5 if cka < 0.2 else 3) if i > 0 else -(4 if cka < 0.2 else 2)) * f
		elif pose == "jump":
			dx = f if i > 0 else -f
			lift = 3
		elif mark:
			dx = i * 2
		else:
			dx = 2 if i > 0 else -1
		var fx: int = hx + dx
		var fy: int = gy - 2 - lift
		if lift >= 2:   # ginocchio piegato
			var kx: int = hx + _ri(dx / 2.0) + f * (1 if view == 0 else 0)
			var ky: int = by - 3 - (1 if lift > 2 else 0)
			lm.call(hx, by - 6, kx, ky, sk, "", 1.0)
			lm.call(kx, ky, fx, fy, sk, so, 0.25)
		else:
			lm.call(hx, by - 6, fx, fy, sk, so, 0.62)
		var sx0: int = fx if view != 0 else (fx if f > 0 else fx - 1)
		var sw: int = 2 if view != 0 else 3
		rr.call(sx0, fy, sw, 2, sh)
		rr.call(sx0 if view != 0 else (sx0 if f > 0 else sx0 + 1), fy, sw - 1, 1, Pittore.shade(sh, 0.2))
	var shx: int = x - 1 + lean
	var hand: Callable = func(i: int) -> Vector2i:
		if cp != null and cp.has("h"):
			var q: Array = cp["h"][0 if i > 0 else 1]
			return Vector2i(shx + _ri(float(q[0])) * (1 if Js.vero(cp.get("ab")) else f), sy + _ri(float(q[1])))
		return _mano(i, pose, kind, view, half, rf, k, fast, moving, mark, cheer, shx, sy, x, f, pw, tu, lg, ex)
	var h: Vector2i = hand.call(-1)
	lm.call(shx, sy + 1, h.x, h.y, Pittore.shade(un["man"], -0.28) if Js.vero(un.get("man")) else shirt2, skin2, 0.45)
	# pantaloncini e busto
	rr.call(x - 3, by - 8, 6, 2, un["shorts"])
	if Js.vero(un.get("trim")):
		rr.call(x - 3, by - 8, 1, 2, un["trim"])
		rr.call(x + 2, by - 8, 1, 2, un["trim"])
	rr.call(x - 3 + lean, sy, 6, 6, shirt)
	if view == 0:
		rr.call(x - 3 + lean if f > 0 else x + 2 + lean, sy, 1, 6, shirt2)
	else:
		rr.call(x - 3 + lean, sy, 1, 6, shirt2)
	rr.call(x - 3 + lean, sy + 5, 6, 1, shirt2)
	if Js.vero(un.get("pat")):   # maglia a motivi (Equipaggiamento, divisa Oro Nero), con le stesse ombre della tinta unita
		var tinta: String = un["shirtB"]
		var tinta2: String = Pittore.shade(tinta, -0.22)
		for j in 6:
			for i in 6:
				if EquipaggiamentoUt.eq_pat_hit(un["pat"], ((5 - i if (view == 0 and f < 0) else i) + 0.5) / 6.0, (j + 0.5) / 6.0):
					var bordo: bool = j == 5 or ((i == 0 if f > 0 else i == 5) if view == 0 else i == 0)
					rr.call(x - 3 + lean + i, sy + j, 1, 1, tinta2 if bordo else tinta)
	var lampo: float = -1.0
	if Js.vero(un.get("oro")) and not Js.vero(ex.get("fermo")):   # divisa Oro Nero: il riflesso che passa
		lampo = oro_lampo(_tick, sfasa_oro(lk))
	if lampo >= 0.0:
		var banda: int = int(Js.arrotonda(lampo * 10.0))
		for j in 6:
			for i in 6:
				var d: int = i + j - banda
				if d == 0 or d == 1:
					rr.call(x - 3 + lean + i, sy + j, 1, 1, "#ffe27a" if d != 0 else "#fffbe6")
	AspettoSkin.busto(costume, rr, x + lean, sy, f, view)
	# TESTA: di lato (capelli dietro, occhio davanti), di schiena (solo capelli) o di fronte (due occhi)
	var hx0: int = x - 3 + lean + (f if view == 0 else 0)
	var bk: int = hx0 if f > 0 else hx0 + 4
	var style: int = int(lk.get("style", 0))
	var bald: bool = style == 4
	var eroe: String = str(ex["hero"]) if Js.vero(ex.get("hero")) else ""   # superpoteri: testa, collo, coda o tentacoli dell'animale
	var testa_speciale: bool = AspettoSkin.testa(costume, rr, hx0, t_top, f, view, skin) if eroe.is_empty() else TesteEroi.disegna(eroe, rr, {"x": x, "by": by, "sy": sy, "T": t_top, "hx0": hx0, "f": f, "view": view, "lean": lean, "skin": skin, "skin2": skin2, "t": _tick})
	if not testa_speciale:
		rr.call(hx0 + 1, t_top, 4, 1, skin)
		rr.call(hx0, t_top + 1, 6, 4, skin)
		rr.call(hx0 + 1, t_top + 5, 4, 1, skin)
		if view == 1:
			if bald:
				rr.call(hx0 + 1, t_top, 4, 1, skin2)
				rr.call(hx0, t_top + 1, 6, 3, skin2)
			else:
				rr.call(hx0 + 1, t_top, 4, 1, hair)
				rr.call(hx0, t_top + 1, 6, 4, hair)
				if style == 2:
					rr.call(hx0, t_top + 5, 6, 1, hair)
				if style == 3:
					rr.call(hx0 + 2, t_top + 5, 2, 3, hair)
			if Js.vero(lk.get("band")):
				rr.call(hx0, t_top + 2, 6, 1, lk["band"])
		else:
			if bald:
				rr.call(hx0 + 1, t_top, 4, 1, skin2)
				if view == 0:
					rr.call(bk, t_top + 1, 2, 1, skin2)
			else:
				rr.call(hx0 + 1, t_top, 4, 1, hair)
				rr.call(hx0, t_top + 1, 6, 1, hair)
				if view == 0:
					rr.call(bk, t_top + 2, 2, 1 if style == 0 else (3 if style == 1 else (6 if style == 2 else 2)), hair)
					if style == 3:
						rr.call(hx0 - 2 if f > 0 else hx0 + 6, t_top + 2 + (1 if (fast and sin(ph) > 0.0) else 0), 2, 3, hair)
				elif style >= 1:
					rr.call(hx0, t_top + 2, 1, 4 if style == 2 else 2, hair)
					rr.call(hx0 + 5, t_top + 2, 1, 4 if style == 2 else 2, hair)
			if Js.vero(lk.get("band")):
				rr.call(hx0, t_top + 1, 6, 1, lk["band"])
			if Js.vero(lk.get("beard")):
				var bc: String = Pittore.shade(hair, -0.15)
				rr.call(hx0 + 1, t_top + 5, 4, 1, bc)
				rr.call((hx0 + 3 if f > 0 else hx0) if view == 0 else hx0 + 1, t_top + 4, 3 if view == 0 else 4, 1, bc)
			if view == 0:
				rr.call(hx0 + 4 if f > 0 else hx0 + 1, t_top + 3, 1, 1, Pittore.OUT)
			else:
				rr.call(hx0 + 1, t_top + 3, 1, 1, Pittore.OUT)
				rr.call(hx0 + 4, t_top + 3, 1, 1, Pittore.OUT)
	# braccio vicino (davanti al busto): dove passa sulla maglia ha una linea scura dietro e un tono piu' scuro davanti
	h = hand.call(1)
	var tx0: int = x - 3 + lean
	var tx1: int = x + 2 + lean
	var ax: int = shx
	var ay: int = sy + 1
	var nn: int = maxi(absi(h.x - ax), absi(h.y - ay))
	if nn == 0:
		nn = 1
	for i in nn + 1:
		var u: float = float(i) / nn
		if u < 0.45:
			continue
		var qx: int = _ri(ax + (h.x - ax) * u)
		var qy: int = _ri(ay + (h.y - ay) * u)
		for ec in [[qx - 1 if f > 0 else qx + 2, Pittore.OUT], [qx + 2 if f > 0 else qx - 1, shirt2]]:
			for ey in [qy, qy + 1]:
				if ec[0] >= tx0 and ec[0] <= tx1 and ey >= sy and ey <= sy + 5:
					rr.call(ec[0], ey, 1, 1, ec[1])
	lm.call(shx, sy + 1, h.x, h.y, un["man"] if Js.vero(un.get("man")) else Pittore.shade(shirt, 0.14), skin, 0.45)   # manica un tono piu' chiara della maglia
	var k_sc: float = float(ex.get("sc", 1.0))
	if k_sc != 1.0:   # eroi piu' grandi: i rettangoli si allargano attorno ai piedi, i pixel restano netti
		for o in ops:
			var ax2: int = _ri(x + (o[0] - x) * k_sc)
			var ay2: int = _ri(y + (o[1] - y) * k_sc)
			var bx2: int = _ri(x + (o[0] + o[2] - x) * k_sc)
			var by3: int = _ri(y + (o[1] + o[3] - y) * k_sc)
			o[0] = ax2
			o[1] = ay2
			o[2] = maxi(1, bx2 - ax2)
			o[3] = maxi(1, by3 - ay2)
		h = Vector2i(_ri(x + (h.x - x) * k_sc), _ri(y + (h.y - y) * k_sc))
	if Js.vero(un.get("man")) and not Js.vero(ex.get("hero")):
		rr.call(hx0, t_top + 1, 6, 1, un["man"])   # divisa Oro Nero: la fascia dorata in testa
	# contorno scuro attorno a tutta la sagoma, poi i colori
	var out: Color = Pittore.colore(Pittore.OUT)
	for o in ops:
		p.rett(o[0] - 1, o[1] - 1, o[2] + 2, o[3] + 2, out)
	for o in ops:
		p.rett(o[0], o[1], o[2], o[3], Pittore.colore(o[4]))
	if lampo > 0.55:   # la scintilla quando il riflesso arriva in fondo
		var sx: int = x + (6 if f > 0 else -7)
		var sy2: int = sy - 3
		p.rett(sx, sy2 - 1, 1, 3, Pittore.colore("#fff6c4"))
		p.rett(sx - 1, sy2, 3, 1, Pittore.colore("#fff6c4"))
	return h


## Le mani di puppet (hand e runHand della PWA): i = 1 braccio vicino, -1 braccio lontano.
func _mano(i: int, pose: String, kind: String, view: int, half: int, rf: Array, k: float, fast: bool, moving: bool, mark: bool, cheer: bool, shx: int, sy: int, x: int, f: int, pw: float, tu: float, lg: bool, ex: Dictionary) -> Vector2i:
	if pose == "aim":   # caricamento: il braccio va indietro, piu' indietro quanto piu' forte tiri
		var bk: int = _ri(4 * pw)
		var tr: int = 1 if (pw > 0.9 and sin(_tick * 40.0) > 0.0) else 0
		if kind == "hammer" or kind == "scoober":
			return Vector2i(shx - f * (1 + _ri(2 * pw)), sy - 7 - _ri(2 * pw) - tr) if i > 0 else Vector2i(shx + f * (3 + _ri(2 * pw)), sy + 4)
		if kind == "forehand":
			return Vector2i(shx - f * (4 + bk) - tr * f, sy + 7) if i > 0 else Vector2i(shx + f * (3 + _ri(2 * pw)), sy + 4)
		return Vector2i(shx - f * (5 + bk) - tr * f, sy + 3 - _ri(pw)) if i > 0 else Vector2i(shx + f * (3 + _ri(2 * pw)), sy + 4)
	if pose == "throw":
		var l: int = 1 if lg else 0
		if tu < 0.25:   # rilascio: braccio teso verso il bersaglio, l'altro indietro
			if kind == "hammer" or kind == "scoober":
				return Vector2i(shx + f * (4 + l), sy - 9) if i > 0 else Vector2i(shx - f * 4, sy + 4)
			if kind == "forehand":
				return Vector2i(shx + f * (8 + l), sy + 5) if i > 0 else Vector2i(shx - f * 4, sy + 4)
			return Vector2i(shx + f * (8 + l), sy + 2) if i > 0 else Vector2i(shx - f * 5, sy + 3)
		if tu < 0.6:   # accompagnamento ampio
			if kind == "hammer" or kind == "scoober":
				return Vector2i(shx + f * 6, sy + 9) if i > 0 else Vector2i(shx - f * 3, sy + 4)
			if kind == "forehand":
				return Vector2i(shx - f * 3, sy + 7) if i > 0 else Vector2i(shx - f * 4, sy + 2)
			return Vector2i(shx + f * 5, sy - 8) if i > 0 else Vector2i(shx - f * 4, sy + 5)
		return Vector2i(shx + f * 3, sy + 6) if i > 0 else Vector2i(shx - f * 1, sy + 6)   # recupero
	if pose == "hold":
		return Vector2i(shx + f * 4, sy + 5) if i > 0 else Vector2i(shx - f * 1, sy + 6)
	if mark:
		var w: int = 1 if sin(_tick * 9.0 + x) > 0.0 else 0
		return Vector2i(shx + f * 5, sy - 2 - w) if i > 0 else Vector2i(shx + f * 4, sy + 6 + w)
	var ca: float = float(ex.get("ca", -1.0))
	var cpo: bool = pose == "reach" or pose == "jump" or pose == "one" or pose == "clap" or pose == "runcatch"
	var soglia: float = 0.3 if pose == "jump" else (0.2 if pose == "one" else (0.24 if pose == "clap" else 0.14))
	if cpo and ca >= soglia:
		return Vector2i(shx + f * 3, sy + 3) if i > 0 else Vector2i(shx + f * 2, sy + 4)
	if pose == "clap":
		if ca < 0.1:
			return Vector2i(shx + f * 6, sy - 2) if i > 0 else Vector2i(shx + f * 6, sy + 9)
		return Vector2i(shx + f * 5, sy + 3) if i > 0 else Vector2i(shx + f * 5, sy + 4)
	if pose == "runcatch":
		return Vector2i(shx + f * 8, sy + 1) if i > 0 else Vector2i(shx + f * 7, sy + 4)
	if pose == "jump":
		return Vector2i(shx + f * 2, sy - 10) if i > 0 else Vector2i(shx, sy - 10)
	if pose == "one":
		return Vector2i(shx + f * 8, sy - 6) if i > 0 else Vector2i(shx - f * 5, sy + 2)
	if pose == "reach":
		return Vector2i(shx + f * 3, sy - 6) if i > 0 else Vector2i(shx + f * 1, sy - 5)
	if cheer:
		return Vector2i(shx + 3, sy - 6) if i > 0 else Vector2i(shx - 3, sy - 6)
	if pose == "sad":
		return Vector2i(shx + f, sy + 7) if i > 0 else Vector2i(shx - f, sy + 7)
	if moving:   # runHand: di corsa le braccia vanno in opposizione alle gambe
		if view != 0:
			var up: int = 1 if ((i < 0) == (half == 0)) else 0
			return Vector2i(x - 1 + i * 4, sy + 5 - up)
		var planted: bool = (i < 0) == (half == 0)
		var ldx: int = _ri((rf[0] if planted else rf[1]) * k)
		return Vector2i(shx + _ri(-ldx * 0.8) * f + (f if (fast and i > 0) else 0), sy + 5 - (1 if (fast and absi(ldx) > 1) else 0))
	return Vector2i(shx + (f if i > 0 else -f), sy + 6)


## PWA: oroLampo(t,sfasa). Il riflesso passa sulla maglia per mezzo secondo ogni 2,4: a che punto e' (0-1) o -1.
static func oro_lampo(t: float, sfasa: float) -> float:
	var u: float = fmod(t + sfasa, 2.4)
	return u / 0.5 if u < 0.5 else -1.0


## Ogni giocatore brilla in un momento un po' diverso (PWA: lo sfasamento in puppet).
static func sfasa_oro(lk: Dictionary) -> float:
	return int(lk.get("style", 0)) * 0.37 + (0.9 if Js.vero(lk.get("beard")) else 0.0)


## La parte del riflesso nella chiave delle pose gia' disegnate: 0 = nessuno, altrimenti il passo (1-11).
func _passo_oro(q: GiocatoreSim) -> int:
	if not Js.vero((uni[q.t] as Dictionary).get("oro")):
		return 0
	var u: float = oro_lampo(_tick, sfasa_oro(look_of(q)))
	return 0 if u < 0.0 else int(Js.arrotonda(u * 10.0)) + 1


## PWA: puppetDive: il disegno sta in omino_in_tuffo.gd.
func puppet_dive(xf: float, yf: float, un: Dictionary, lk: Dictionary, d: int, lift: float) -> Vector2i:
	return OminoInTuffo.disegna(p, xf, yf, un, lk, d, lift)


# ---------------------------------------------------------------- giocatori in campo

## PWA: drawPlayers(dt). ing: {mira: bool, ang: float, kind: String, pow: float, tgt: GiocatoreSim o null} dall'interfaccia.
func disegna_giocatori(s: MatchSim, dt: float, look: Dictionary, ing: Dictionary, in_difesa: bool, in_replay: bool = false) -> void:
	var g: StatoPartita = s.g
	pal = look["pal"]
	uni = look["uni"]
	if not is_same(look, _look_corrente):   # divise o tavolozza cambiate: le pose gia' disegnate non valgono piu'
		_look_corrente = look
		for n in nodi.values():
			(n as NodoOmino).pose.clear()
			(n as NodoOmino).chiave = null
	_tick = float(g.tick)
	if in_replay:
		# Il disco registrato continua a ruotare. Le pose in campo sono nascoste.
		movimento.azzera_scia()
		return
	_registrate = 0
	var tutti: Array = s.t[0] + s.t[1]
	if g.dec != null:
		for c in g.dec:
			if c != null:
				tutti.append(c)
	var cel: Variant = esultanze.fotogramma(s)   # esultanze dopo la meta (esultanze.gd): posizione e posa disegnate
	if cel == null:
		NodoOmino.ordina_in_campo(tutti)
	else:
		tutti = Js.ordina_stabile(tutti, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return (cel[a]["wy"] if (cel != null and cel.has(a)) else a.y) - (cel[b]["wy"] if (cel != null and cel.has(b)) else b.y))
	if g.flight != null and not is_same(g.flight, last_fl):   # lancio in tre tempi
		last_fl = g.flight
		var at: Dictionary = _a(g.flight["thrower"])
		at["arm_t"] = 0.42
		at["arm_t0"] = 0.42
	if g.pull != null and not is_same(g.pull, last_pull):
		last_pull = g.pull
		if g.pull.get("thrower") != null:
			var ap: Dictionary = _a(g.pull["thrower"])
			ap["arm_t"] = 0.5
			ap["arm_t0"] = 0.5
	_nomi.clear()
	_visibili.clear()
	_guidato = g.ctrl if in_difesa and g.opt.get("difesa_torneo", false) and not in_replay else null
	_prossimo = s.ia_def.prossimo_difensore() if _guidato != null and not s.ia_def.recupero_anticipo() else null
	var profondita: int = 0
	for q in tutti:
		var a: Dictionary = _a(q)
		var C: Variant = cel[q] if (cel != null and cel.has(q)) else null
		var pos: Vector2 = movimento.posizione(q)
		var x: int = int(C["x"]) if C != null else cam.sxw(pos.x)
		var y: int = int(C["y"]) if C != null else cam.syw(pos.y)
		if x < -30 or x > cam.vw + 30:
			continue
		var ghost: bool = q.fake == true and q.t == 0 and g.draft_eroi.is_empty()
		var sp: float = Vector2(q.vx, q.vy).length()
		a["ph"] += sp * dt * 1.9
		if absf(q.vx) > 0.6:
			a["fc"] = 1 if q.vx > 0.0 else -1
		a["arm_t"] = maxf(0.0, a["arm_t"] - dt)
		var brk: bool = Js.vero(q._brk)
		if g.mode == "play" and sp > 6.2 and effetti.rng.prossimo() < dt * 7.0:
			effetti.add_fx({"t": "dust", "x": q.x - (a["fc"] if a["fc"] != 0 else 1) * 0.4, "y": q.y, "vx": 0.0, "vy": 0.0, "z": 0.1, "vz": 0.5, "life": 0.4, "max": 0.4, "r": 0.16})
		if g.mode == "play":   # frenata secca: polvere davanti ai piedi; ripartenza: sbuffo dietro
			if brk and sp > 3.0 and effetti.rng.prossimo() < dt * 26.0:
				effetti.add_fx({"t": "dust", "x": q.x + q.vx / sp * 0.55, "y": q.y + q.vy / sp * 0.3, "vx": q.vx * 0.25, "vy": q.vy * 0.25, "z": 0.08, "vz": 0.35, "life": 0.28, "max": 0.28, "r": 0.15})
			if (a["was_brk"] and not brk) or (a["pv"] < 1.0 and sp >= 1.0 and sp < 4.0):
				var dd: float = 1.0 / sp if sp > 0.2 else 0.0
				for kk in 2:
					effetti.add_fx({"t": "dust", "x": q.x - q.vx * dd * 0.5, "y": q.y - q.vy * dd * 0.3 + (0.2 if kk else -0.2), "vx": -q.vx * dd * 1.3, "vy": -q.vy * dd * 1.3, "z": 0.1, "vz": 0.7, "life": 0.34, "max": 0.34, "r": 0.18})
		a["was_brk"] = brk
		a["pv"] = sp
		var dva: bool = dv_attivo(g, q)
		var face: int = a["fc"] if a["fc"] != 0 else int(g.dir[q.t])
		var pose: String = String(C.get("pose", "")) if C != null else pose_of(g, q, ing)
		if C == null and pose == "run" and sp < 0.6 and not dva:   # fermo: guarda il disco
			var dx: float = (g.disc["x"] if g.flight != null else (g.holder.x if g.holder != null else g.disc["x"])) - q.x
			if absf(dx) > 0.8:
				face = 1 if dx > 0.0 else -1
			a["fc"] = face
		if a["lf"] != null and face != a["lf"] and not dva:
			a["turn_t"] = 0.09   # girata: un attimo di fronte
		a["lf"] = face
		a["turn_t"] = maxf(0.0, a["turn_t"] - dt)
		if a["air"] and pose != "jump":
			a["land_t"] = 0.12   # atterraggio: piega le gambe
		a["air"] = pose == "jump"
		a["land_t"] = maxf(0.0, a["land_t"] - dt)
		if pose == "mark" or pose == "hold":
			if pose == "mark":
				face = 1 if g.holder.x >= q.x else -1
			elif ing.get("mira", false) and q == g.holder:
				face = 1 if cos(float(ing.get("ang", 0.0))) >= 0.0 else -1
			elif sp < 0.6:
				face = int(g.dir[q.t])
			a["fc"] = face
		var dvp: float = dive_prog(g, q)
		var air: float = dive_air(g, q) if dva else 0.0
		var ddir: int = int(q.dv["dir"]) if q.dv != null else 1
		var view: int = 0
		if sp > 1.2 and absf(q.vy) > absf(q.vx) * 1.3:
			view = 1 if q.vy < 0.0 else 2
		elif a["turn_t"] > 0.0 and (pose == "run" or pose == "mark"):
			view = 2
		var kind: String = ing.get("kind", "backhand") if pose == "aim" else (last_fl["kind"] if (last_fl != null and last_fl["thrower"] == q) else "backhand")
		var ca: float = _tick - (float(q.cfx["until"]) - 0.42) if q.cfx != null else -1.0
		var arm: float = 1.0 - (float(q.cfx["until"]) - _tick) / 0.42 if pose == "jump" else clampf(a["arm_t"] / (a["arm_t0"] if a["arm_t0"] > 0.0 else 0.42), 0.0, 1.0)
		var lungo: bool = last_fl != null and last_fl["thrower"] == q and Vector2(last_fl["tx"] - last_fl["sx"], last_fl["ty"] - last_fl["sy"]).length() > 28.0
		var pow_v: float = float(ing.get("pow", 0.0))
		var land: bool = a["land_t"] > 0.0
		var fp: int = ddir if dvp > 0.0 else face
		var pp: String = "reach" if dvp > 0.0 else pose
		var run: float = minf(1.0, sp / 6.0)
		# anello (possesso, marcatore, difensore guidato) ed energia, in due interi piccoli
		var an: int = 0
		if q == g.holder or q == g.puller:
			an = 1 + (1 if sin(_tick * 6.0) > 0.0 else 0)
		elif q == g.marker and g.holder != null:
			an = 3 + int(g.dmode[q.t])
		if q == _guidato or q == _prossimo:
			an = 0   # I triangoli sono disegnati sopra i nomi, fuori dalla cache delle pose.
		elif q == g.ctrl and in_difesa and not g.opt.get("difesa_torneo", false):
			an |= 8 | (16 if sin(_tick * 8.0) > 0.0 else 0)
		var en: int = 0
		if g.mode == "play" and g.in_match and not dva and not ghost:
			if q.t == 0 and q.st < 62.0:
				en = 1 | (int(maxf(1.0, Js.arrotonda(9.0 * q.st / 100.0))) << 2) | ((0 if q.st < 30.0 else (1 if q.st < 46.0 else 2)) << 6)
			elif q.t == 1 and q.st < 38.0 and sin(_tick * 5.0 + q.i) > 0.0:
				en = 2
		var chiave: Variant = -1
		var exv: Variant = null
		if C != null:   # chi esulta: niente cerchio del possesso o del marcatore (resta quello del difensore guidato)
			an &= ~7
			var ac: Dictionary = argomenti_cel(C)
			fp = ac["fp"]
			pp = ac["pp"]
			run = ac["run"]
			arm = 0.0
			view = ac["view"]
			dva = false
			dvp = 0.0
			a_ph_corrente = ac["ph"]
			exv = ac["ex"]
			chiave = _chiave_cel(C, x, an, int(look_of(q).get("style", 0)))
			if _passo_oro(q) != 0:
				chiave = "%s|oro%d" % [str(chiave), _passo_oro(q)]
		elif not dva:
			chiave = _chiave_puppet(x, fp, pp, a["ph"], run, arm, view, brk, kind, ca, lungo, pow_v, land, int(look_of(q).get("style", 0))) | (int(ghost) << 43) | (q.t << 44) | (an << 45) | (en << 50) | (_passo_oro(q) << 58)
		var vivo_eroe: bool = EroiAspetto.animato(g, q)
		var in_serie: Variant = SerieATerra.stato(s, q) if (C == null and not ghost) else null
		if in_serie != null:
			chiave = "serie"
		var nodo: NodoOmino = _nodo(q)
		if C == null:
			a_ph_corrente = a["ph"]
		if dva or in_serie != null or vivo_eroe or typeof(chiave) != typeof(nodo.chiave) or chiave != nodo.chiave:   # (testo e intero non si confrontano: la chiave di chi esulta e' un testo)
			var vive: bool = dva or in_serie != null or vivo_eroe   # pose che cambiano a ogni fotogramma: si ridisegnano sempre
			var in_cache: bool = not vive and nodo.mostra_posa(chiave)
			if misura_pose != null and not vive:
				misura_pose.ricerca(in_cache)
			# La posa già sul nodo o nella cache non richiede opzioni di disegno.
			var registra: bool = not in_cache and (vive or _registrate < MAX_REGISTRAZIONI or nodo.texture == null)
			if C == null and (registra or (in_cache and VERIFICA_POSE)):
				exv = _ex(brk, view, kind, ca, lungo, pow_v, land)
				if in_serie != null:
					exv["serie"] = in_serie
			if in_cache:
				nodo.chiave = chiave
				if VERIFICA_POSE:
					_verifica(nodo, q, chiave, x, y, dvp, ddir, ghost, an, en, air, fp, pp, run, arm, exv, dva, g)
			elif registra:
				_registrate += 1
				nodo.chiave = chiave
				_registra(nodo, q, chiave if not vive else null, x, y, dvp, ddir, ghost, an, en, air, fp, pp, run, arm, exv, dva, g)
			# altrimenti la posa nuova aspetta il fotogramma dopo: per non fare in uno solo il lavoro di tante pose (picchi), al massimo
			# MAX_REGISTRAZIONI pose nuove a fotogramma; chi aspetta tiene la posa di un fotogramma prima per 1/60 di secondo
		if vivo_eroe:
			nodo.chiave = null   # finito il potere la posa di sempre va rimessa
		var posizione: Vector2 = Vector2(x, y)
		if nodo.position != posizione:
			nodo.position = posizione
		if not nodo.visible:
			nodo.visible = true
		if ghost and g.hero_on:
			nodo.self_modulate.a = 0.5 + 0.12 * sin(_tick * 9.0)
		elif nodo.self_modulate.a != 1.0:
			nodo.self_modulate.a = 1.0
		_visibili[q] = true
		# Lo stesso ordine dei visibili, lasciando in fondo gli omini fuori campo.
		if nodo.get_index() != profondita:
			contenitore.move_child(nodo, profondita)
		profondita += 1
		if not (C != null and C.has("dive")):
			a["hx"] = nodo.mano.x + x
			a["hy"] = nodo.mano.y + y
			a["ht"] = _tick   # il disco in mano segue la mano (drawDisc)
		if brk and a["bd"] == 0 and g.mode == "play":   # frenata netta: due sbuffi di polvere ai piedi
			a["bd"] = 1
			for kk in 2:
				effetti.add_fx({"t": "dust", "x": q.x, "y": q.y, "vx": -q.vx * 0.12 + effetti.rnd(-0.6, 0.6), "vy": -q.vy * 0.08 + effetti.rnd(-0.3, 0.3), "z": 0.2, "vz": effetti.rnd(0.3, 0.9), "life": 0.45, "max": 0.45, "r": effetti.rnd(0.2, 0.4)})
		elif not brk:
			a["bd"] = 0
		if C == null and _name_key(g, q, ing):
			_nomi.append(q)
	for q in nodi.keys():   # copia delle chiavi: i cloni finiti si tolgono mentre si scorre
		if not _visibili.has(q):
			(nodi[q] as NodoOmino).visible = false
			if Js.vero(q.fake): (nodi[q] as NodoOmino).queue_free(); nodi.erase(q); an.erase(q)


## Puntatore sopra il nome. Le righe centrali del triangolo bianco lasciano visibile il campo.
func _triangolo_difesa(g: StatoPartita, q: GiocatoreSim, attivo: bool, appena_cambiato: bool) -> void:
	if q == null or not _visibili.has(q):
		return
	var pos: Vector2 = movimento.posizione(q)
	var x: int = cam.sxw(pos.x)
	var costume: int = AspettoSkin.altezza(uni[q.t].get("skin", "")) if not uni.is_empty() else 0
	var punta: int = cam.syw(pos.y) - _ri(PH * EroiAspetto.scala(g, q)) - costume - EroiAspetto.sopra(g, q) - (4 if dv_attivo(g, q) else 0) - 12
	var r: int = 9 if appena_cambiato else (7 if attivo else 8)
	var y: int = maxi(1, punta - r)
	var colore: String = "#ffe338" if attivo else "#ffffff"
	for i in range(r + 1):
		var w := r - i
		if not attivo and i >= 3 and w >= 3:
			p.px(x - w, y + i, 3, 1, Pittore.OUT)
			p.px(x + w - 2, y + i, 3, 1, Pittore.OUT)
		else:
			p.px(x - w, y + i, 2 * w + 1, 1, Pittore.OUT)
		if i > 0 and w >= 2:
			if attivo or i == 1:
				p.px(x - w + 1, y + i, 2 * w - 1, 1, colore)
			else:
				p.px(x - w + 1, y + i, 1, 1, colore)
				p.px(x + w - 1, y + i, 1, 1, colore)


## La fine di drawPlayers: i nomi di chi conta e l'etichetta dello stall sopra chi ha il disco (sopra tutti i giocatori).
func disegna_nomi(s: MatchSim, _ing: Dictionary) -> void:
	var g: StatoPartita = s.g
	var nomi: Array = _nomi
	# i giocatori simbolo (stelle e chi ha vinto premi) hanno il nome dorato
	for q in nomi:
		var oro: bool = Js.vero(q.star) or (q.aw is Array and not (q.aw as Array).is_empty()) or (q.ro is Dictionary and Js.vero(q.ro.get("star")))
		var sopra_costume: int = AspettoSkin.altezza(uni[q.t].get("skin", "")) if not uni.is_empty() else 0
		var pos: Vector2 = movimento.posizione(q)
		p.ptext(q.name, cam.sxw(pos.x), cam.syw(pos.y) - _ri(PH * EroiAspetto.scala(g, q)) - sopra_costume - 10 - (4 if dv_attivo(g, q) else 0) - EroiAspetto.sopra(g, q), {"letterale": true, "f": "t", "c": pal["gold"] if oro else ("#ffffff" if q.t == 0 else "#ffd9d9")})
	if _guidato != null:
		_triangolo_difesa(g, _prossimo, false, false)
		_triangolo_difesa(g, _guidato, true, s.ia_def.cambio_recente())
	# etichetta della situazione sopra chi ha il disco (stall da 6 e ultimo lancio)
	var hh: GiocatoreSim = g.holder
	if hh != null and g.flight == null and g.mode == "play":
		var n: float = 0.0
		if g.marker != null and Vector2(g.marker.x - hh.x, g.marker.y - hh.y).length() < 3.8:
			n = minf(10.0, floorf(g.stall_t) + 1.0)
		var lb: Variant = s.tmo.situation_label(hh, n)
		if lb != null and (not lb["hot"] or sin(_tick * 18.0) > -0.4):
			var tw: int = Pittore.ptw(lb["txt"], "p") + 8
			var portatore := movimento.posizione(hh)
			var bx: int = clampi(cam.sxw(portatore.x) - _ri(tw / 2.0), 2, cam.vw - tw - 2)
			var by: int = cam.syw(portatore.y) - PH - 34
			p.pbox(bx, by, tw, 12, "#000000", pal["red"] if lb["hot"] else "#ffffff")
			p.ptext(lb["txt"], bx + 4, by + 2, {"f": "p", "a": "l", "c": pal["red"] if lb["hot"] else "#ffffff", "o": false})


## PWA: nameKey(p). Nomi solo per chi conta in quel momento.
func _name_key(g: StatoPartita, q: GiocatoreSim, ing: Dictionary) -> bool:
	if q == g.holder or q == g.puller or q == g.ctrl or q == ing.get("tgt"):
		return true
	if g.call != null and g.call["q"] == q:
		return true
	var f: Variant = g.flight
	if f != null and f["intended"] == q and int(f["team"]) == 0:
		return true
	return q.cfx != null and _tick < float(q.cfx["until"]) + 0.6


# ---------------------------------------------------------------- disco

## PWA: pdiscSprite: il disegno sta in disco_pixel.gd.
func pdisc_sprite(xf: float, yf: float, spin: float, sz: int, tl: int, inv: bool) -> void:
	DiscoPixel.disegna(p, xf, yf, spin, sz, tl, inv)


static func _disco_sulla_mano(mano: Vector2i, verso: int) -> Vector2i:
	return mano + Vector2i(1 + 2 * verso, 1)


## PWA: drawDisc(). Disco in mano (segue la mano), in volo (traiettoria, punto d'arrivo, scia, ombra e altezza) o a terra.
func disegna_disco(s: MatchSim) -> void:
	if esultanze.disco(s):   # durante un'esultanza il disco lo disegna esultanze.gd (in mano, schiacciato a terra, lanciato in alto)
		return
	var g: StatoPartita = s.g
	var disco := movimento.disco(g)
	var f: Variant = g.flight if g.flight != null else (g.pull if (g.pull != null and not g.pull["landed"]) else null)
	var hi_f: bool = f != null and (Js.vero(f.get("high")) or is_same(f, g.pull))
	var quota: float = disco.z * ((MovimentoVisivo.QUOTA_PULL if f.has("punti") else 1.7) if hi_f else 1.0) if f != null else 0.0
	if f != null:
		var tx: int = cam.sxw(f["tx"])
		var ty: int = cam.syw(f["ty"])
		var c: String = pal["gold"] if hi_f else "#ffffff"
		var pu: int = 1 if sin(_tick * 10.0) > 0.0 else 0
		if f.get("cx") != null:   # la traiettoria segue la curva del lancio
			for i in range(1, 24, 2):
				var pp: Dictionary = s.lanci.flight_at(f, i / 24.0)
				p.px(cam.sxw(pp["x"]), cam.syw(pp["y"]), 2, 1, "rgba(255,255,255,.55)")
		elif f.has("punti"):   # il pull nell'app: a terra, il percorso vero spostato dal vento
			movimento.disegna_percorso(p, cam, f)
		else:
			p.pline(cam.sxw(f["sx"]), cam.syw(f["sy"]), tx, ty, "rgba(255,255,255,.55)", 1, 3)
		p.pring(tx, ty, 7 + pu, 4, Pittore.OUT, 3)
		p.pring(tx, ty, 7 + pu, 4, c, 1)
		p.px(tx - 1, ty, 3, 1, c)
		p.px(tx, ty - 1, 1, 3, c)
	movimento.disegna_scia(p, cam, f, Vector3(disco.x, disco.y, quota), _tick)
	var car: GiocatoreSim = g.holder if g.holder != null else (g.puller if g.mode == "ready" else null)
	var x: float = cam.sxw(disco.x)
	var y: float = cam.syw(disco.y)
	if f == null and car != null:
		var ac: Dictionary = _a(car)
		var fc: int = ac["fc"] if ac["fc"] != 0 else int(g.dir[car.t])
		var pos := movimento.posizione(car)
		x = cam.sxw(pos.x) + fc * 6
		y = cam.syw(pos.y) - 8
		if ac["ht"] == _tick:
			var verso: int = int(car.dv["dir"]) if dive_prog(g, car) > 0.0 else fc
			var centro: Vector2i = _disco_sulla_mano(Vector2i(ac["hx"], ac["hy"]), verso)
			x = centro.x
			y = centro.y
		if g.walk != null and not Js.vero(g.walk.get("stage")):
			x = cam.sxw(g.disc.x)
			y = cam.syw(g.disc.y)
		disc_scr = Vector2(x, y)
		pdisc_sprite(x, y, _tick * 3.0, 0, 0, false)
		return
	var gy: int = int(y)
	var lift: int = _ri(quota * cam.s * 0.5)
	disc_scr = Vector2(x, gy - 2 - lift)
	# l'ombra resta a terra e si stringe e schiarisce man mano che il disco sale; sopra i 3 metri una fila di puntini la collega al disco
	var hk: float = clampf(lift / 40.0, 0.0, 1.0)
	p.pell(x, gy + 1, _ri(lerpf(4.0, 2.0, hk)), 1, "rgba(10,30,10,%s)" % Js.to_fixed(0.42 - 0.2 * hk, 2))
	if lift > 12:
		var yy: int = gy - 3
		while yy > gy - lift:
			p.px(x, yy, 1, 1, "rgba(255,255,255,.38)")
			yy -= 4
	var sz: int = 0 if f == null else (2 if lift >= 10 else 1)
	var tl: int = 0
	if f != null and not is_same(f, g.pull) and f.get("cx") != null and absf(float(f["cx"])) > 0.4:
		tl = int(signf(float(f["cx"])))
	pdisc_sprite(x, gy - 2 - lift, _tick * 22.0, sz, 0 if (f != null and f.get("kind") == "scoober") else tl, f != null and (f.get("kind") == "hammer" or f.get("kind") == "scoober"))
