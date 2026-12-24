class_name Intercetti
extends SistemaSim
## Intercetti lungo il volo: un difensore puo' toccare il disco solo se gli passa davvero a portata di braccio e ad altezza raggiungibile.
## Vicino al lanciatore decide l'handblock, vicino all'arrivo la presa o il duello (landDisc): li' il volo non viene controllato. PWA: 07b-intercetti.js.
## Il volo f e' un Dictionary (g.flight, o il progetto di un lancio di planThrow); f.lnm e' una mappa difensore -> {d, z, t, R, rz, done}.

const LANE_P: float = 0.9      # probabilita' di base
const LANE_ZONE: float = 2.3   # bonus della zona (sa dove passano i lanci)
const LANE_SEE: float = 5.0    # raggio di lettura (m)
const LANE_END: float = 2.2    # zone escluse agli estremi (m)


## PWA: discZ(f,s). Altezza del disco (m) nel punto s del volo: la stessa che disegna l'interfaccia.
func disc_z(f: Dictionary, sv: float) -> float:
	return lerpf(1.1, 0.3, sv) + 4.0 * f["H"] * sv * (1.0 - sv)


## PWA: reachZ(q). Fin dove arriva con la mano, saltando.
func reach_z(q: GiocatoreSim) -> float:
	return 2.15 + 0.8 * s.atl.ath_stat(q, "sal") / 100.0 + (0.2 if q.tratto == "sky" else 0.0) + s.eroi.hero_z(q)


## PWA: laneR(q,zone). Quanto si allunga di lato (la zona copre gli spazi tra i ricevitori).
func lane_r(q: GiocatoreSim, zone: bool) -> float:
	return (0.55 + 0.45 * q.s.agi / 100.0) * (1.8 if zone else 1.0) * s.eroi.hero_lane(q)


## PWA: reactOf(q). Secondi prima di reagire a un lancio (meno se ha gia' visto lo schema).
func react_of(q: GiocatoreSim) -> float:
	return clampf(0.32 - s.atl.ath_stat(q, "dif") * 0.0015 + (0.6 - q.s.vis / 100.0) * 0.4, 0.1, 0.6) * s.punto.aik(q.t)["react"] * (1.0 - IaDifesa.ADAPT_REACT * s.ia_def.adapt_of(1 - q.t)) * (1.0 - IaDifesa.FIT_REACT * s.ia_def.sch_fit(1 - q.t))


## PWA: sToU(f,s). Inverso di flightS: in che momento il disco e' al punto s.
func s_to_u(f: Dictionary, sv: float) -> float:
	return 1.0 - MathJs.pow(1.0 - sv, 1.0 / f["e"]) if f["e"] >= 1.0 else MathJs.pow(sv, f["e"])


## PWA: zoneDef(f). La difesa che affronta il lancio e' a zona?
func zone_def(f: Dictionary) -> bool:
	return (g.opp["def"] if f["team"] == 0 else g.sch["def"]) == "zone"


## PWA: laneRead(f). Al lancio: chi vede passare il disco vicino e fa in tempo ad arrivarci si sposta sulla traiettoria.
func lane_read(f: Dictionary) -> void:
	var zone: bool = zone_def(f)
	for q in t[1 - int(f["team"])]:
		if q.fl != null or (q == g.ctrl and g.cdir != null):
			continue
		var rq: float = react_of(q)
		var rz: float = reach_z(q)
		for i in range(2, 9):
			var sv: float = i / 10.0
			var pt: Dictionary = s.lanci.flight_at(f, sv)
			var tm: float = s_to_u(f, sv) * f["T"]
			if MathJs.hypot(pt["x"] - f["sx"], pt["y"] - f["sy"]) < LANE_END or MathJs.hypot(pt["x"] - f["tx"], pt["y"] - f["ty"]) < LANE_END or disc_z(f, sv) > rz:
				continue
			if MathJs.hypot(pt["x"] - q.x, pt["y"] - q.y) > LANE_SEE * (1.3 if zone else 1.0):
				continue
			if rq + s.mov.ttr(q, pt["x"], pt["y"]) <= tm + 0.05:
				if s.rng.prossimo() < (0.3 + 0.5 * q.s.vis / 100.0) * (1.25 if zone else 1.0):
					q.fl = {"x": pt["x"], "y": pt["y"]}
					q.fl_d = rq
				break


## PWA: aimThreat(th,pl). Per la mira: il difensore che farebbe in tempo a mettersi sulla traiettoria di questo lancio, e dove. Non decide nulla.
func aim_threat(th: GiocatoreSim, pl: Dictionary) -> Variant:
	var f: Dictionary = {"sx": pl["sx"], "sy": pl["sy"], "tx": pl["tx"], "ty": pl["ty"], "cx": pl["cx"], "cy": pl["cy"], "e": pl["e"], "T": pl["T"], "H": pl["H"], "team": th.t}
	var zone: bool = zone_def(f)
	var best: Variant = null
	var bm: float = -1.0
	for q in t[1 - th.t]:
		if q == g.marker:
			continue
		var rq: float = react_of(q)
		var rz: float = reach_z(q)
		for i in range(2, 9):
			var sv: float = i / 10.0
			var pt: Dictionary = s.lanci.flight_at(f, sv)
			var tm: float = s_to_u(f, sv) * f["T"]
			if MathJs.hypot(pt["x"] - f["sx"], pt["y"] - f["sy"]) < LANE_END or MathJs.hypot(pt["x"] - f["tx"], pt["y"] - f["ty"]) < LANE_END or disc_z(f, sv) > rz:
				continue
			if MathJs.hypot(pt["x"] - q.x, pt["y"] - q.y) > LANE_SEE * (1.3 if zone else 1.0):
				continue
			var mg: float = tm + 0.05 - rq - s.mov.ttr(q, pt["x"], pt["y"])
			if mg >= 0.0 and mg > bm:
				bm = mg
				best = {"q": q, "x": pt["x"], "y": pt["y"]}
	return best


func tratto_utile(f: Dictionary, pt: Dictionary, tempo: float) -> bool:
	return tempo >= 0.12 and MathJs.hypot(pt["x"] - f["sx"], pt["y"] - f["sy"]) >= LANE_END and MathJs.hypot(pt["x"] - f["tx"], pt["y"] - f["ty"]) >= LANE_END


const EXTRA_TUFFO := 1.25
const ALTEZZA_ANTICIPO := 2.05
const CODA_TUFFO := 0.10
const MIN_TUFFO := 0.055


func portata_scatto(q: GiocatoreSim) -> float:
	return (lane_r(q, false) + 0.40) * (1.15 if s.ia_def.passo_perfetto(q) else 1.0)


# La qualifica usa il comando originale, prima dell'assistenza e del bonus.
# Valuta il punto di minima distanza relativa durante lo scatto, in secondi di simulazione.
func anticipo_perfetto(f: Dictionary, q: GiocatoreSim, asse: Vector2, velocita: float, durata: float) -> bool:
	var ritmo: float = s.eroi.velocita_disco(f)
	var finestra := minf(durata, (f["T"] - f["t"]) / ritmo)
	if finestra <= 0.0 or asse.length_squared() < 0.99:
		return false
	var origine := Vector2(q.x, q.y)
	var minimo := INF
	var momento := -1.0
	var direzione_ok := false
	for i in range(71):
		var dt := finestra * i / 70.0
		var tempo: float = minf(f["T"], f["t"] + dt * ritmo)
		var fase := s.lanci.flight_s(f, tempo / f["T"])
		if disc_z(f, fase) > ALTEZZA_ANTICIPO:
			continue
		var pt := s.lanci.flight_at(f, fase)
		if not _oltre_lanciatore(f, pt, tempo):
			continue
		var delta := Vector2(pt["x"], pt["y"]) - origine
		var posizione := (origine + asse * velocita * dt).clamp(Vector2(0.5, 0.5), Vector2(Campo.FIELD_L - 0.5, Campo.FIELD_W - 0.5))
		var distanza := (origine + delta - posizione).length()
		if distanza < minimo:
			minimo = distanza
			momento = dt
			direzione_ok = delta.dot(asse) > 0.0 and absf(MathJs.atan2(asse.cross(delta), asse.dot(delta))) <= deg_to_rad(12.0)
	return momento >= 0.10 - 0.00001 and momento <= 0.30 + 0.00001 and direzione_ok and minimo <= lane_r(q, false) + 0.40


# Correzione unica alla pressione. Conserva una presa già in linea e ignora dischi irraggiungibili.
func assisti_scatto(f: Dictionary, q: GiocatoreSim, asse: Vector2, velocita: float, durata: float, limite: float) -> Vector2:
	var ritmo: float = s.eroi.velocita_disco(f)
	var finestra := minf(durata + CODA_TUFFO, (f["T"] - f["t"]) / ritmo)
	var origine := Vector2(q.x, q.y)
	var r := portata_scatto(q)
	var migliore := r + EXTRA_TUFFO
	var risultato := asse
	for i in range(1, 56):
		var dt := minf(durata, finestra) if i == 55 else finestra * i / 54.0
		var tempo: float = minf(f["T"], f["t"] + dt * ritmo)
		var fase := s.lanci.flight_s(f, tempo / f["T"])
		if disc_z(f, fase) > ALTEZZA_ANTICIPO:
			continue
		var pt := s.lanci.flight_at(f, fase)
		if not _oltre_lanciatore(f, pt, tempo):
			continue
		var delta := Vector2(pt["x"], pt["y"]) - origine
		var corsa := velocita * minf(dt, durata)
		var errore := (delta - asse * corsa).length()
		if dt <= durata and errore <= r:
			return asse
		var angolo := MathJs.atan2(asse.cross(delta), asse.dot(delta))
		if absf(angolo) > 2.0 * limite:
			continue
		var correzione := clampf(angolo, -limite, limite)
		var direzione := asse * MathJs.cos(correzione) + Vector2(-asse.y, asse.x) * MathJs.sin(correzione)
		var distanza := (delta - direzione * corsa).length()
		if distanza < migliore and distanza < errore:
			migliore = distanza
			risultato = direzione
	return risultato


# Il disco e il difensore devono passare nello stesso punto nello stesso istante.
# La previsione non modifica la mira e lascia sempre priorità alla presa diretta.
func prevedi_anticipo(f: Dictionary, q: GiocatoreSim, velocita: Vector2, durata: float) -> Dictionary:
	var r := portata_scatto(q)
	var minimo := r + EXTRA_TUFFO
	var esito := {}
	var origine := Vector2(q.x, q.y)
	var ritmo: float = s.eroi.velocita_disco(f)
	var finestra := minf(durata + CODA_TUFFO, (f["T"] - f["t"]) / ritmo)
	if finestra <= 0.0:
		return esito
	for i in range(0, 56):
		# Nella coda il corpo è fermo: soltanto il tuffo può ancora raggiungere il disco.
		var dt := minf(durata, finestra) if i == 55 else finestra * i / 54.0
		var tempo: float = minf(f["T"], f["t"] + dt * ritmo)
		var sv := s.lanci.flight_s(f, tempo / f["T"])
		if disc_z(f, sv) > ALTEZZA_ANTICIPO:
			continue
		var pt := s.lanci.flight_at(f, sv)
		if not _oltre_lanciatore(f, pt, tempo):
			continue
		var bersaglio := Vector2(pt["x"], pt["y"])
		var corsa := velocita * minf(dt, durata)
		var delta := bersaglio - origine - corsa
		var distanza := delta.length()
		if dt <= durata and distanza <= r:
			return {"diretto": true}
		if dt < MIN_TUFFO or distanza >= minimo:
			continue
		if delta.length_squared() >= (bersaglio - origine).length_squared():
			continue
		minimo = distanza
		esito = {"diretto": false, "dt": dt, "tempo": tempo, "precisione": clampf(1.0 - (distanza - r) / EXTRA_TUFFO, 0.0, 1.0)}
	return esito


func _oltre_lanciatore(f: Dictionary, pt: Dictionary, tempo: float) -> bool:
	return tempo >= 0.045 and MathJs.hypot(pt["x"] - f["sx"], pt["y"] - f["sy"]) >= 1.1


# Anche negli ultimi metri il comando manuale precede la normale contesa all'arrivo.
func verifica_anticipo(f: Dictionary, pt: Dictionary, z: float) -> bool:
	var q: GiocatoreSim = f.get("anticipo")
	if q == null or not s.ia_def.impegnato(q):
		return false
	var w: Variant = g.dive_win
	# Minima distanza relativa nel passo, anche se il disco ha già superato il corpo.
	var ora := Vector3(q.x, q.y, f["t"])
	var prima: Vector3 = f.get("campione_scatto", ora)
	f["campione_scatto"] = ora
	var portata := portata_scatto(q)
	var limite := minf(f["fine_scatto"], f["T"])
	if prima.z <= limite and ora.z > prima.z:
		var fine := minf(ora.z, limite)
		var ultimo := s.lanci.flight_at(f, s.lanci.flight_s(f, fine / f["T"]))
		var inizio := s.lanci.flight_at(f, s.lanci.flight_s(f, prima.z / f["T"]))
		var da := Vector2(inizio["x"] - prima.x, inizio["y"] - prima.y)
		var passo := Vector2(ultimo["x"] - q.x, ultimo["y"] - q.y) - da
		var minimo := clampf(-da.dot(passo) / maxf(0.000001, passo.length_squared()), 0.0, 1.0)
		for u in [0.0, minimo, 1.0]:
			var tempo := lerpf(prima.z, fine, u)
			var fase := s.lanci.flight_s(f, tempo / f["T"])
			var disco := s.lanci.flight_at(f, fase)
			var quota := disc_z(f, fase)
			if quota > ALTEZZA_ANTICIPO or not _oltre_lanciatore(f, disco, tempo):
				continue
			if MathJs.hypot(disco["x"] - lerpf(prima.x, q.x, u), disco["y"] - lerpf(prima.y, q.y, u)) <= portata:
				_intercetta(f, disco, quota, q)
				return true
	elif ora.z <= limite and z <= ALTEZZA_ANTICIPO and _oltre_lanciatore(f, pt, ora.z) and MathJs.hypot(pt["x"] - q.x, pt["y"] - q.y) <= portata:
		_intercetta(f, pt, z, q)
		return true
	if w == null or not w.get("anticipo", false):
		return false
	w["t"] = f["t"] - w["inizio"]
	if f["t"] < w["contatto"] and f["t"] < f["T"]:
		return false
	g.dive_win = null
	if not w["done"]:
		return false
	# Ricostruisci l'istante del contatto, non il primo frame successivo.
	var sv := s.lanci.flight_s(f, w["contatto"] / f["T"])
	var punto := s.lanci.flight_at(f, sv)
	var ritardo: float = maxf(0.0, minf(f["t"], f["fine_scatto"]) - w["contatto"]) / s.eroi.velocita_disco(f)
	var velocita := s.ia_def.velocita_scatto(q)
	var delta := Vector2(punto["x"] - q.x, punto["y"] - q.y) + velocita * ritardo
	var preso: bool = w["color"] == "green" and disc_z(f, sv) <= ALTEZZA_ANTICIPO and delta.length() <= portata + EXTRA_TUFFO
	s.prese.field_dive(q, punto, preso)
	if not preso:
		f["tuffo_mancato"] = q
		s.ganci.emetti("toast", ["Tuffo mancato", 1])
		return false
	g.st["dive"][q.t] += 1
	q.m["tuf"] += 1
	_intercetta(f, punto, disc_z(f, sv), q, true)
	return true


## PWA: laneCheck(f,P,z). Durante il volo: ogni difensore ha una sola occasione, nel punto in cui il disco gli passa piu' vicino.
func lane_check(f: Dictionary, pt: Dictionary, z: float) -> bool:
	if not tratto_utile(f, pt, f["t"]):
		return false
	var zone: bool = zone_def(f)
	if f.get("lnm") == null:
		f["lnm"] = {}
	var m: Dictionary = f["lnm"]
	for q in t[1 - int(f["team"])]:
		var dh: float = MathJs.hypot(q.x - pt["x"], q.y - pt["y"])
		if s.ia_def.impegnato(q) or q == f.get("tuffo_mancato"):
			m.erase(q)
			continue
		if s.ia_def.copre_linea(q) and z <= 1.8 and dh <= 0.55 * lane_r(q, false):
			_intercetta(f, pt, z, q)
			return true
		var e: Variant = m.get(q)
		if e != null and e.get("done", false):
			continue
		var r: float = lane_r(q, zone)
		var rz: float = reach_z(q)
		var inside: bool = dh <= r and z <= rz
		if inside and (e == null or dh < e["d"]):
			m[q] = {"d": dh, "z": z, "t": f["t"], "R": r, "rz": rz}
			continue   # si sta ancora avvicinando
		if e == null:
			continue
		e["done"] = true   # il disco si allontana: e' il momento di provarci
		var fd: float = 0.55 + 0.5 * clampf((s.atl.ath_stat(q, "dif") - 40.0) / 60.0, 0.0, 1.0)
		var close: float = 1.0 - 0.6 * e["d"] / e["R"]
		var high: float = 0.55 if e["z"] > e["rz"] - 0.45 else 1.0
		var fast: float = clampf(1.3 - f["sp"]["v"] / 40.0, 0.55, 1.0)
		var late: float = 0.5 if e["t"] < react_of(q) else 1.0
		if s.rng.prossimo() < LANE_P * fd * close * high * fast * late * (LANE_ZONE if zone else 1.0) * maxf(0.2, 1.0 + IaDifesa.ADAPT_LANE * s.ia_def.adapt_of(1 - q.t) + IaDifesa.FIT_LANE * s.ia_def.sch_fit(1 - q.t)):
			_intercetta(f, pt, e["z"], q)
			return true
	return false


func _intercetta(f: Dictionary, pt: Dictionary, z: float, q: GiocatoreSim, tuffo: bool = false) -> void:
	g.st["lane"][q.t] += 1
	s.punto.end_dive()
	g.hold = false
	g.sprint = null
	g.ai_sprint = []
	if tuffo:
		s.prese.finish_turn(f, q, "Intercetto in tuffo!", pt, "tuf")
		return
	s.prese.finish_turn(f, q, "Intercetto in salto!" if z > 2.3 else "Intercetto!", {"x": pt["x"], "y": pt["y"]})
