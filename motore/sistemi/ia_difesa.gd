class_name IaDifesa
extends SistemaSim
## IA della difesa (marcatura a uomo, zona, aiuti, adattamento allo schema), difesa giocabile, separazione dei giocatori e campo di allenamento.
## PWA: 05-ia-difesa.js e 06-campo-allenamento.js.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const MID: float = Campo.MID
const MIN_DEF: float = 7.5
# ADATTAMENTO ALLO SCHEMA: piu' possessi di fila una squadra attacca con lo stesso schema (g.rep), meglio la difesa avversaria lo legge e piu' e' difficile smarcarsi.
const FIT_TIGHT: float = 0.5   # peso dei controgiochi (SCH_FIT) su marcatura, anticipo, intercetti e reazione
const FIT_LEAD: float = 0.8
const FIT_LANE: float = 1.5
const FIT_REACT: float = 0.4
const ADAPT_STEP: float = 1.0 / 3.0
const ADAPT_MY: float = 0.7
const ADAPT_TIGHT: float = 0.65
const ADAPT_LEAD: float = 1.3
const ADAPT_CUT: float = 0.6
const ADAPT_REACT: float = 0.5
const ADAPT_LANE: float = 2.2
# contro il taglio lungo: da quale velocita' verso la meta (m/s) il difensore lo tratta come uno scatto in profondita', quanto si tiene dalla parte della meta (m) e quanto e' rapido il filtro
const DEEP_RUN: float = 4.0
const DEEP_CUSH: float = 1.6
const DEEP_FILT: float = 9.0
const HELP_GS: float = 1.0   # metri dalla parte della meta che tiene chi aiuta


const ANTICIPO_PASSO: float = 0.30
const ANTICIPO_RECUPERO: float = 0.60
const ANTICIPO_VELOCITA := 2.3
const ANTICIPO_COSTO := 15.0

const TENUTA_POSIZIONE: float = 0.8
const MEMORIA_DIREZIONE: float = 0.35
var _ultima_direzione: Vector2 = Vector2.ZERO
var _piazzato: GiocatoreSim
var _portatore: GiocatoreSim
var _tenuta: float = 0.0
var _anticipo: GiocatoreSim
var _direzione_anticipo: Vector2
var _tempo_anticipo: float = 0.0
const PERFETTO_RECUPERO := 0.35
const PERFETTO_COSTO := 10.0
var _recupero_passo := ANTICIPO_RECUPERO
var _perfetto := false


## PWA: zoneAssign(). Assegna a ogni difensore (tranne il marcatore) un posto della zona, a coppie in ordine di distanza.
func zone_assign() -> void:
	var pp: int = g.poss
	var d_t: Array = t[1 - pp]
	var d: float = dir_of(pp)
	var pairs: Array = []
	var k: int = 0
	for sl in SchemiDati.ZSLOTS:
		var sx: float = g.ref["x"] + d * sl[0]
		var sy: float = g.ref["y"] + sl[1]
		for q in d_t:
			if q != g.marker:
				pairs.append([MathJs.hypot(q.x - sx, q.y - sy), q, k])
		k += 1
	pairs = Js.ordina_stabile(pairs, func(u: Array, v: Array) -> float: return u[0] - v[0])
	var uq: Dictionary = {}
	var uk: Dictionary = {}
	for e in pairs:
		if uq.has(e[1]) or uk.has(e[2]):
			continue
		uq[e[1]] = true
		uk[e[2]] = true
		e[1].zs = float(e[2])


## Solo il difensore scelto a mano contro un ricevitore, prima del lancio.
func _difesa_umana() -> bool:
	return g.poss == 1 or g.opt.get("due_umani", false)


func avversario_duello() -> GiocatoreSim:
	if not _difesa_umana() or (g.ctrl_by != true and not (g.opt.get("difesa_eventi", false) and copre_linea(g.ctrl))) or g.ctrl == null or g.holder == null or g.flight != null:
		return null
	if not _anticipo_disponibile() or (g.sch if g.poss == 1 else g.opp)["def"] == "zone" or g.ctrl == g.marker:
		return null
	var uomo: GiocatoreSim = g.ctrl.mark
	return uomo if uomo != g.holder else null


## La corsa del cutter aiuta solo di traverso. Lo stick decide il verso
## anche quando si lascia l'uomo per coprire un'altra linea.
func _guida_duello(q: GiocatoreSim, uomo: GiocatoreSim, asse: Vector2) -> Vector2:
	var distanza: float = MathJs.hypot(uomo.x - q.x, uomo.y - q.y)
	var peso: float = clampf((4.0 - distanza) / 2.0, 0.0, 1.0)
	var lato: Vector2 = asse.normalized().orthogonal()
	var corsa: float = Vector2(uomo.vx, uomo.vy).dot(lato)
	return asse + lato * asse.length() * peso * clampf(corsa / 20.0, -0.3, 0.3)


func _accompagna(q: GiocatoreSim, uomo: GiocatoreSim, dt: float) -> void:
	# Conserva il lato scelto. Oltre 1,4 m prova a ricucire, senza scattare.
	var scarto: Vector2 = Vector2(uomo.x - q.x, uomo.y - q.y)
	var meta: Vector2 = Vector2(q.x, q.y) + scarto - scarto.limit_length(1.4)
	meta += Vector2(uomo.vx, uomo.vy) * 0.16
	s.mov.move_to(q, clampf(meta.x, 0.5, FIELD_L - 0.5), clampf(meta.y, 0.5, FIELD_W - 0.5), dt, 0.85, 0.75)


## Il difensore piazzato resta sulla linea scelta anche se al lancio cambia il controllo.
func copre_linea(q: GiocatoreSim) -> bool:
	return q != null and q == _piazzato and _tenuta > 0.0 and _difesa_umana() and not g.auto and g.skip != true and s.defman() and g.opt.get("difesa_torneo", false)


func _lascia_linea() -> void:
	_piazzato = null
	_portatore = null
	_tenuta = 0.0


func _aggiorna_posizione(dt: float) -> void:
	if _piazzato == null:
		return
	_tenuta -= dt
	if not copre_linea(_piazzato) or g.pull != null or g.walk != null or (g.flight == null and g.holder != _portatore):
		_lascia_linea()


func _anticipo_disponibile() -> bool:
	return g.opt.get("difesa_torneo", false) and s.defman() and not g.auto and g.skip != true and g.mode == "play" and _difesa_umana() and g.pull == null and g.walk == null and not g.scheme_open and g.paused != true and g.freeze <= 0.0 and g.ctrl != null and _in_piedi(g.ctrl)


func _in_piedi(q: GiocatoreSim) -> bool:
	if q.dv == null:
		return true
	# La posa finisce dopo 0,45 s a terra e 0,6 s di risalita. Il dizionario può restare sul giocatore.
	return q.dv.get("end") != null and g.tick != null and float(g.tick) - float(q.dv["end"]) >= 1.05


func direzione_anticipo() -> Vector2:
	if g.cdir != null:
		return Vector2(g.cdir["x"], g.cdir["y"])
	if copre_linea(g.ctrl) and _tenuta >= TENUTA_POSIZIONE - MEMORIA_DIREZIONE and (g.flight != null or g.holder == _portatore):
		return _ultima_direzione
	return Vector2.ZERO


func anticipo_pronto() -> bool:
	if not _anticipo_disponibile() or _tempo_anticipo > 0.0 or direzione_anticipo().length_squared() <= 0.01:
		return false
	return g.ctrl.st >= ANTICIPO_COSTO or (g.ctrl.st >= PERFETTO_COSTO and _occasione_perfetta())


func _occasione_perfetta() -> bool:
	if not g.opt.get("difesa_eventi", false) or g.flight == null or g.flight["team"] != g.poss:
		return false
	var q: GiocatoreSim = g.ctrl
	var asse := direzione_anticipo().normalized()
	return s.intercetti.anticipo_perfetto(g.flight, q, asse, s.mov.vmax_of(q) * ANTICIPO_VELOCITA, _durata_passo())


func passo_perfetto(q: GiocatoreSim) -> bool:
	return _perfetto and impegnato(q)


func _durata_passo() -> float:
	return 0.35 if g.opt.get("difesa_eventi", false) else ANTICIPO_PASSO


func residuo_scatto() -> float:
	return maxf(0.0, _tempo_anticipo - _recupero_passo)


func velocita_scatto(q: GiocatoreSim) -> Vector2:
	return _direzione_anticipo * s.mov.vmax_of(q) * ANTICIPO_VELOCITA


## Suggerimento visivo. Usa solo il movimento visibile, senza vincolare il comando.
func occasione_anticipo() -> bool:
	if not anticipo_pronto():
		return false
	var q: GiocatoreSim = g.ctrl
	var asse: Vector2 = direzione_anticipo().normalized()
	var origine: Vector2 = Vector2(q.x, q.y)
	var vmax: float = s.mov.vmax_of(q) * ANTICIPO_VELOCITA
	if g.flight == null:
		var uomo: GiocatoreSim = avversario_duello()
		if uomo == null:
			return false
		var corsa: Vector2 = Vector2(uomo.vx, uomo.vy)
		if corsa.length_squared() < 4.0:
			return false
		var futuro: Vector2 = Vector2(uomo.x, uomo.y) + corsa * _durata_passo()
		var verso_disco: Vector2 = Vector2(g.holder.x, g.holder.y) - futuro
		if verso_disco.length() < Intercetti.LANE_END + 1.0:
			return false
		var spazio: Vector2 = futuro + verso_disco.normalized() - origine
		var delta: Vector2 = spazio - asse * clampf(spazio.dot(asse), 0.0, vmax * _durata_passo())
		return spazio.dot(asse) > 0.9 and MathJs.hypot(delta.x, delta.y) <= 0.85

	var fase: float = s.lanci.flight_s(g.flight, g.flight["t"] / g.flight["T"])
	if s.intercetti.disc_z(g.flight, fase) > Intercetti.ALTEZZA_ANTICIPO:
		return false
	return not s.intercetti.prevedi_anticipo(g.flight, q, asse * vmax, _durata_passo()).is_empty()


static func limite_assistenza(difesa: float, scatto: float) -> float:
	return deg_to_rad(clampf((0.6 * difesa + 0.4 * scatto - 20.0) * 0.15, 3.0, 12.0))


func avvia_anticipo() -> void:
	if not anticipo_pronto():
		return
	_perfetto = _occasione_perfetta()
	_recupero_passo = PERFETTO_RECUPERO if _perfetto else ANTICIPO_RECUPERO
	_anticipo = g.ctrl
	_direzione_anticipo = direzione_anticipo().normalized()
	if g.flight != null and g.flight["team"] == g.poss:
		var limite := limite_assistenza(s.atl.ath_stat(_anticipo, "dif"), s.atl.ath_stat(_anticipo, "sca"))
		_direzione_anticipo = s.intercetti.assisti_scatto(g.flight, _anticipo, _direzione_anticipo,
			s.mov.vmax_of(_anticipo) * ANTICIPO_VELOCITA, _durata_passo(), limite)
	_lascia_linea()
	_anticipo.st -= PERFETTO_COSTO if _perfetto else ANTICIPO_COSTO
	_tempo_anticipo = _durata_passo() + _recupero_passo
	s.ganci.emetti("vibe", [24 if _perfetto else 12])


func recupero_anticipo() -> bool:
	return _tempo_anticipo > 0.0


func impegnato(q: GiocatoreSim) -> bool:
	return _anticipo == q and recupero_anticipo()


func in_anticipo(q: GiocatoreSim) -> bool:
	return _anticipo == q and _tempo_anticipo > _recupero_passo + 0.000001


var _ordine: Array = []
var _conferma := 0.0


func _rischio(q: GiocatoreSim, h: GiocatoreSim) -> float:
	var u: GiocatoreSim = q.mark
	if q == g.marker or u == null or u == h:
		return -1.0
	var origine := Vector2(h.x, h.y)
	var meta := Vector2(u.x, u.y)
	var spazio := meta - Vector2(q.x, q.y)
	var linea := 3.0
	for altro in t[1 - g.poss]:
		if altro == g.marker:
			continue
		var pos := Vector2(altro.x, altro.y)
		var vicino := Geometry2D.get_closest_point_to_segment(pos, origine, meta)
		linea = minf(linea, MathJs.hypot(pos.x - vicino.x, pos.y - vicino.y))
	var metri := FIELD_L - EZ - u.x if dir_of(g.poss) > 0 else u.x - EZ
	var apertura := Vector2(u.vx - q.vx, u.vy - q.vy).dot(spazio.normalized())
	var base := 35.0 * minf(spazio.length() / 6.0, 1.0) + 25.0 * linea / 3.0
	var profondita := clampf(1.0 - metri / 30.0, 0.0, 1.0)
	var separazione := clampf(apertura / 6.0, 0.0, 1.0)
	if g.opt.get("difesa_eventi", false):
		return base + 35.0 * profondita + 5.0 * separazione
	return base + 20.0 * profondita + 15.0 * separazione + 5.0 * maxf(0.0, 1.0 - MathJs.hypot(origine.x - meta.x, origine.y - meta.y) / 40.0)


var _ultimo_portatore: GiocatoreSim


func _ordina_difesa() -> void:
	# A parità di portatore, per entrare nella coppia servono 4 punti in più.
	var prima: GiocatoreSim = _ordine[0] if _ordine.size() > 0 else null
	var seconda: GiocatoreSim = _ordine[1] if _ordine.size() > 1 else null
	_ordine.clear()
	var stabile: bool = g.opt.get("difesa_eventi", false) and g.flight == null and g.holder != null and g.holder == _ultimo_portatore
	_ultimo_portatore = g.holder if g.flight == null else null
	var primo := -INF
	var secondo := -INF
	for q in t[1 - g.poss]:
		var valore := 0.0
		if g.flight != null:
			valore = -s.mov.ttr(q, g.flight["tx"], g.flight["ty"])
		elif g.holder != null:
			valore = _rischio(q, g.holder)
			if stabile and valore >= 0.0 and (q == prima or q == seconda):
				valore += 4.0
		if valore > primo:
			secondo = primo
			primo = valore
			_ordine.push_front(q)
			if _ordine.size() > 2:
				_ordine.pop_back()
		elif valore > secondo:
			secondo = valore
			if _ordine.size() == 2:
				_ordine.pop_back()
			_ordine.append(q)


func prossimo_difensore() -> GiocatoreSim:
	for q in _ordine:
		if q != g.ctrl:
			return q
	return null


func seleziona_torneo(q: GiocatoreSim) -> void:
	g.ctrl = q
	g.ctrl_by = true
	_conferma = 0.85


func cambio_recente() -> bool:
	return _conferma > 0.0


## PWA: autoCtrl(). Sceglie il difensore che guidi (difesa manuale).
func auto_ctrl() -> void:
	if g.auto or not _difesa_umana() or not s.defman():
		g.ctrl = null
		return
	var f: Variant = g.flight
	if g.opt.get("difesa_torneo", false):
		_ordina_difesa()
		if (g.ctrl_by == true or g.cdir != null or impegnato(g.ctrl)) and t[1 - g.poss].has(g.ctrl):
			return
		if not _ordine.is_empty():
			g.ctrl = _ordine[0]
		return
	if f != null:
		if g.sprint != null and g.sprint["p"].t == 0:
			g.ctrl = g.sprint["p"]
		else:
			var piu_vicino: GiocatoreSim = t[1 - g.poss][0]
			for i in range(1, t[1 - g.poss].size()):
				var candidato: GiocatoreSim = t[1 - g.poss][i]
				if candidato._t < piu_vicino._t:
					piu_vicino = candidato
			g.ctrl = piu_vicino
		return
	var h: GiocatoreSim = g.holder
	if h == null:
		return
	var b: GiocatoreSim = null
	var bd: float = 1e9
	for q in t[1 - g.poss]:
		if q == g.marker:
			continue
		var dd: float = MathJs.hypot(q.x - h.x, q.y - h.y)
		if dd < bd:
			bd = dd
			b = q
	g.ctrl = b


## PWA: cycleCtrl(). Passa al difensore successivo, dal piu' vicino al disco (o al punto d'arrivo) in poi.
func cycle_ctrl(bersaglio: int = -1) -> void:
	if not _difesa_umana() or g.auto or not s.defman():
		return
	if g.opt.get("difesa_torneo", false):
		if bersaglio < 0 or bersaglio >= t[1 - g.poss].size():
			_ordina_difesa()
		var scelto: GiocatoreSim = t[1 - g.poss][bersaglio] if bersaglio >= 0 and bersaglio < t[1 - g.poss].size() else prossimo_difensore()
		if scelto != null:
			seleziona_torneo(scelto)
		return
	var f: Variant = g.flight
	var o: Variant = {"x": f["tx"], "y": f["ty"]} if f != null else (g.holder if g.holder != null else g.ref)
	var lst: Array = Js.ordina_stabile(t[1 - g.poss], func(a: GiocatoreSim, b: GiocatoreSim) -> float: return MathJs.hypot(a.x - o.x, a.y - o.y) - MathJs.hypot(b.x - o.x, b.y - o.y))
	g.ctrl = lst[(lst.find(g.ctrl) + 1) % lst.size()]
	g.ctrl_by = true


## PWA: adaptOf(P). Quanto la difesa che marca l'attacco della squadra P ha preso le misure dello schema (0..1).
func adapt_of(pp: int) -> float:
	if g.rep.size() <= pp:
		return 0.0
	var r: Dictionary = g.rep[pp]
	if r["n"] < 2:
		return 0.0
	return minf(1.0, (r["n"] - 1.0) * ADAPT_STEP) * (s.punto.aik(1)["adapt"] if pp == 0 else ADAPT_MY)


## PWA: schFit(P). Quanto la difesa che marca l'attacco della squadra P e' favorita dallo schema d'attacco contro il suo (SCH_FIT, da -1 a +1).
func sch_fit(pp: int) -> float:
	var a: String = g.sch["att"] if pp == 0 else g.opp["att"]
	var d: String = g.opp["def"] if pp == 0 else g.sch["def"]
	return SchemiApp.fit(a, d)


## PWA: playRead(dTeam). A ogni ripresa, con probabilita' pari all'adattamento, i marcatori dei ricevitori previsti si mettono sulla fine del loro taglio:
## ritorna la mappa attaccante -> punto da coprire, o null.
func play_read(d_team: int) -> Variant:
	var pp: int = 1 - d_team
	var pb: Variant = g.pb[pp] if g.pb.size() > pp else null
	if pb == null or not pb["active"]:
		return null
	var ak: float = adapt_of(pp)
	if ak <= 0.0:
		return null
	if pb.get("read") == null:
		pb["read"] = s.rng.prossimo() < ak
	if not pb["read"]:
		return null
	var ph: Dictionary = SchemiDati.PLAYBOOK[pb["id"]]["phases"][int(pb["phase"])]
	var m: Dictionary = {}
	for r in ph.get("pass", []):
		var a: Variant = pb["rp"].get(r)
		var way: Variant = ph["go"].get(r)
		if a == null or way == null:
			continue
		var w: Array = way[way.size() - 1]
		m[a] = s.playbook.pb_pos_p(pb, pp, w)
	return m if not m.is_empty() else null


## PWA: markTgt(q,x,y,dt,fast). Filtro sul punto da raggiungere di un marcatore: un salto grande lo porta subito, i piccoli spostamenti lo fanno scorrere.
func mark_tgt(q: GiocatoreSim, x: float, y: float, dt: float, fast: bool) -> Dictionary:
	if q.mx == null or MathJs.hypot(q.mx - x, q.my - y) > 9.0 or q.mk_a != q.mark:
		q.mx = x
		q.my = y
		q.mk_a = q.mark
	else:
		var k: float = 1.0 - MathJs.exp(-dt * (DEEP_FILT if fast else 2.6))
		q.mx += (x - q.mx) * k
		q.my += (y - q.my) * k
	return {"x": q.mx, "y": q.my}


## PWA: updateDefenders(dt). Muove i difensori: marcatore sul portatore, uomo (con anticipo, aiuti, lettura dello schema) o zona.
func update_defenders(dt: float) -> void:
	var pp: int = g.poss
	_aggiorna_posizione(dt)
	if _anticipo != null and (not g.opt.get("difesa_torneo", false) or not _difesa_umana() or g.skip == true or g.auto or not s.defman() or not t[1 - pp].has(_anticipo)):
		_anticipo = null
		_tempo_anticipo = 0.0
	var d_t: Array = t[1 - pp]
	var a_t: Array = t[pp]
	var d: float = dir_of(pp)
	var hh: GiocatoreSim = g.holder
	var sch: String = g.opp["def"] if pp == 0 else g.sch["def"]
	if hh != null:
		g.ref["x"] = hh.x
		g.ref["y"] = hh.y
	var ref: Dictionary = g.ref
	var mk: GiocatoreSim = null
	if hh != null:
		if sch == "zone":
			mk = s.mov.nearest_to(d_t, hh.x, hh.y)
		else:
			for q in d_t:
				if q.mark == hh:
					mk = q
					break
			if mk == null:
				mk = s.mov.nearest_to(d_t, hh.x, hh.y)
	# A zona il vecchio marcatore eredita il posto lasciato da quello nuovo.
	if not RegolePwa.solo_pwa and sch == "zone" and mk != null and g.marker != null and g.marker != mk and g.zone_h == hh:
		g.marker.zs = mk.zs
	g.marker = mk
	if g.opt.get("due_umani", false):
		if not d_t.has(g.ctrl):
			g.cdir = null
			g.ctrl_by = false
			_conferma = 0.0
			_ordina_difesa()
			g.ctrl = _ordine[0] if not _ordine.is_empty() else d_t[0]
		else:
			_conferma = maxf(0.0, _conferma - dt)
			_ordina_difesa()
			if hh != null and g.ctrl_h != hh and not impegnato(g.ctrl) and not cambio_recente() and g.cdir == null:
				g.ctrl_by = false
				auto_ctrl()
		g.ctrl_h = hh
	elif pp == 1 and not g.auto and s.defman():   # scelta automatica del difensore che guidi: cambia a ogni nuovo portatore e a ogni lancio
		if g.opt.get("difesa_torneo", false):
			_conferma = maxf(0.0, _conferma - dt)
			_ordina_difesa()
		if g.flight != null:
			if not is_same(g.ctrl_f, g.flight):
				g.ctrl_f = g.flight
				auto_ctrl()
		elif hh != null and not impegnato(g.ctrl) and (g.ctrl_h != hh or g.ctrl == null or not d_t.has(g.ctrl)):
			g.ctrl_h = hh
			g.ctrl_by = g.opt.get("difesa_torneo", false) and cambio_recente() and d_t.has(g.ctrl)
			auto_ctrl()
	else:
		_ultimo_portatore = null
		_conferma = 0.0
		g.ctrl = null
		g.cdir = null
	var hd: GiocatoreSim = hh   # i difensori (tranne il marcatore) restano a distanza dal portatore; verso il punto d'arrivo possono andare a contendere il disco
	var cs: float = 1.0 if ref["y"] < MID else -1.0
	if sch == "man_in":
		cs = -cs
	g.closed_side = cs
	g.zone_t -= dt
	if sch == "zone" and (g.zone_t <= 0.0 or g.zone_h != hh):
		zone_assign()
		if not RegolePwa.solo_pwa:
			g.minacce_zona = LetturaGioco.minacce(s) if hh != null else null
		g.zone_t = 1.2 if RegolePwa.solo_pwa or hh == null else 0.95 - 0.2 * s.punto.aik(1 - pp).smart
		g.zone_h = hh
	var d_team: int = 1 - pp
	var ai: bool = s.punto.ai_team(d_team) and not g.opt.get("due_umani", false)
	var lv_d: Dictionary = s.punto.aik(d_team)
	var idn: Dictionary = s.punto.id_of(d_team)
	var ak: float = adapt_of(pp)   # ak: quanto la difesa ha preso le misure dello schema
	var ft: float = sch_fit(pp)   # ft: quanto il suo schema contrasta quello d'attacco
	# vicino alla propria meta non c'e' piu' profondo da proteggere: l'IA marca davanti all'uomo
	var near_goal: bool = ((FIELD_L - EZ - hh.x if d > 0.0 else hh.x - EZ) < 16.0) if hh != null else false
	var front: bool = g.dmode[d_team] == 1 or (ai and near_goal) or (ai and hh != null and lv_d["smart"] >= 0.6 and s.gittata.throw_max(hh) < 40.0)   # contro chi non ha il braccio per il lungo l'IA esperta marca davanti
	# aiuti lontano dal disco: sempre con lo schema «uomo con aiuti», altrimenti quanto vuole l'identita' della squadra e il livello dell'IA
	var pf: float = 1.0 if sch == "man_poach" else (0.45 * idn["poach"] * lv_d["poach"] if ai else 0.0)
	var rd: Variant = play_read(d_team) if sch != "zone" else null
	var th_r: float = s.gittata.throw_max(hh) if hh != null else 99.0   # chi non ha il braccio per arrivarci non e' una minaccia
	var deep_a: GiocatoreSim = null
	if hh != null:
		var bf: float = -1e9
		for a in a_t:
			if a == hh:
				continue
			var fw: float = (a.x - hh.x) * d
			if fw > bf:
				bf = fw
				deep_a = a
	# CAMBI DI MARCATURA: se due difensori sono messi meglio scambiandosi l'uomo, se lo scambiano
	g.sw_t = (0.0 if g.sw_t == null else g.sw_t) - dt
	if sch != "zone" and g.sw_t <= 0.0 and hh != null:
		g.sw_t = 0.45
		var scambiati := {}
		for i in d_t.size():
			for j in range(i + 1, d_t.size()):
				var a: GiocatoreSim = d_t[i]
				var b: GiocatoreSim = d_t[j]
				if not RegolePwa.solo_pwa and (scambiati.has(a) or scambiati.has(b)):
					continue
				if g.opt.get("difesa_torneo", false) and (a == g.ctrl or b == g.ctrl):
					continue
				if a == mk or b == mk or a.mark == null or b.mark == null or a.fl != null or b.fl != null or (a == g.ctrl and g.cdir != null) or (b == g.ctrl and g.cdir != null):
					continue
				var now: float = MathJs.hypot(a.x - a.mark.x, a.y - a.mark.y) + MathJs.hypot(b.x - b.mark.x, b.y - b.mark.y)
				var sw: float = MathJs.hypot(a.x - b.mark.x, a.y - b.mark.y) + MathJs.hypot(b.x - a.mark.x, b.y - a.mark.y)
				var margine := 3.0
				if not RegolePwa.solo_pwa:
					margine = 4.5 - 2.5 * minf(LetturaGioco.lettura(s, a), LetturaGioco.lettura(s, b))
				if sw + margine < now and s.rng.prossimo() < lv_d["sw"]:
					scambiati[a] = true
					scambiati[b] = true
					var tm: GiocatoreSim = a.mark
					a.mark = b.mark
					b.mark = tm
	var duello: GiocatoreSim = avversario_duello()
	for q in d_t:
		if impegnato(q):
			# Integra soltanto la frazione di frame ancora in scatto.
			var velocita: float = s.mov.vmax_of(q) * ANTICIPO_VELOCITA * (minf(dt, residuo_scatto()) / dt if dt > 0.0 else 0.0)
			q.vx = _direzione_anticipo.x * velocita
			q.vy = _direzione_anticipo.y * velocita
			q.x = clampf(q.x + q.vx * dt, 0.5, FIELD_L - 0.5)
			q.y = clampf(q.y + q.vy * dt, 0.5, FIELD_W - 0.5)
			continue
		if not g.draft_eroi.is_empty() and (s.eroi.hero_on(q, "lupo") or s.eroi.chimera(q)) and (q != g.ctrl or g.cdir == null) and g.flight != null:
			var f: Dictionary = g.flight
			var dx: float = float(f["tx"]) - float(f["sx"])
			var dy: float = float(f["ty"]) - float(f["sy"])
			if MathJs.hypot(dx, dy) >= 24.0 and MathJs.hypot(q.x - float(f["tx"]), q.y - float(f["ty"])) <= 14.0:
				s.mov.move_to(q, f["tx"], f["ty"], dt, 1.18, 1.12)
				continue
		q.n_t -= dt
		if q.n_t <= 0.0:
			var am: float = clampf(1.0 + (0.6 - q.s.vis / 100.0) * 5.0, 0.2, 3.0) * s.punto.aik(q.t)["mark"] * (0.5 if q.tratto == "lock" else 1.0) * (1.0 - ADAPT_TIGHT * ak) * (1.0 - FIT_TIGHT * ft)
			q.nx = s.rng.intervallo(-am, am)
			q.ny = s.rng.intervallo(-am, am)
			q.n_t = s.rng.intervallo(0.6, 1.4)
		if q == g.ctrl and g.opt.get("due_umani", false) and g.pull == null and g.walk == null:
			# La leva ha autorità anche a riposo e per entrambe le squadre.
			var asse := Vector2.ZERO if g.cdir == null else Vector2(g.cdir.x, g.cdir.y)
			if g.cdir != null:
				_ultima_direzione = asse
				_piazzato = q
				_portatore = hh
				_tenuta = TENUTA_POSIZIONE
				if duello != null:
					asse = _guida_duello(q, duello, asse)
			elif duello != null and copre_linea(q) and _tenuta < TENUTA_POSIZIONE - 0.12:
				_accompagna(q, duello, dt)
				continue
			var obiettivo := Vector2(q.x, q.y) + asse * 8.0
			s.mov.move_to(q, clampf(obiettivo.x, 0.5, FIELD_L - 0.5), clampf(obiettivo.y, 0.5, FIELD_W - 0.5), dt, 1.12, asse.length())
			q.fl_d = 0.0
			continue
		if q == g.ctrl and g.cdir != null:   # lo guidi tu
			var sp: bool = s.mov.sprinting(q)
			# Conserva la precisione del comando originale fuori dai duelli assistiti.
			var guida_x: float = g.cdir["x"]
			var guida_y: float = g.cdir["y"]
			if g.opt.get("difesa_torneo", false) and pp == 1 and g.pull == null and g.walk == null and g.skip != true:
				_ultima_direzione = Vector2(guida_x, guida_y)
				_piazzato = q
				_portatore = hh
				_tenuta = TENUTA_POSIZIONE
			if duello != null and not sp:
				var guida: Vector2 = _guida_duello(q, duello, _ultima_direzione)
				guida_x = guida.x
				guida_y = guida.y
			var x0: float = q.x
			var y0: float = q.y
			s.mov.move_to(q, clampf(x0 + guida_x * 8.0, 0.5, FIELD_L - 0.5), clampf(y0 + guida_y * 8.0, 0.5, FIELD_W - 0.5), dt, Movimento.SPRINT_AM if sp else 1.12, Movimento.SPRINT_VM if sp else 1.0)
			if g.primi == "def":
				g.primi_moved += MathJs.hypot(q.x - x0, q.y - y0)
			q.fl_d = 0.0
			continue
		if q == g.ctrl and duello != null:
			# Lascia 120 ms per fermarsi, poi accompagna senza cancellare la direzione di Anticipa.
			if g.opt.get("difesa_eventi", false) and copre_linea(q) and _tenuta < TENUTA_POSIZIONE - 0.12:
				_accompagna(q, duello, dt)
				continue
			# Breve arresto per consentire il tocco di Anticipa dopo il rilascio.
			if not copre_linea(q) or _tenuta < TENUTA_POSIZIONE - MEMORIA_DIREZIONE:
				if q == _piazzato:
					_lascia_linea()
				_accompagna(q, duello, dt)
				continue
		if copre_linea(q) and (g.flight == null or q != g.ctrl or s.lanci.path_dist(q, g.flight) <= s.intercetti.lane_r(q, false)):
			q.vx = 0.0
			q.vy = 0.0
			continue
		if q.fl != null:
			if q.fl_d > 0.0:
				q.fl_d -= dt
			else:
				var sp2: bool = s.mov.sprinting(q)
				s.mov.move_to(q, q.fl["x"], q.fl["y"], dt, (1.15 if q.boost != 0.0 else 1.0) * (Movimento.SPRINT_AM if sp2 else 1.0), (1.08 if q.boost != 0.0 else 1.0) * (Movimento.SPRINT_VM if sp2 else 1.0))
				continue
		if hh != null and q == mk:
			s.mov.move_to(q, clampf(hh.x + d * 0.55, 0.0, FIELD_L), clampf(hh.y + cs * 1.0, 0.0, FIELD_W), dt, 0.85 + s.atl.ath_stat(q, "dif") / 180.0)
			continue
		if sch == "zone":
			var sl: Array = SchemiDati.ZSLOTS[int(q.zs)] if int(q.zs) < SchemiDati.ZSLOTS.size() else SchemiDati.ZSLOTS[0]
			var sx: float = clampf(ref["x"] + d * sl[0], 1.0, FIELD_L - 1.0)
			var sy: float = clampf(ref["y"] + sl[1], 3.0, FIELD_W - 3.0)
			var near: GiocatoreSim = null
			if g.minacce_zona != null and hh != null:
				near = g.minacce_zona[int(q.zs)]
				if near != null:
					var lettura := LetturaGioco.lettura(s, q)
					var peso := 0.62 + 0.22 * lettura
					if Campo.in_ez(near, d) or near_goal:
						peso = minf(0.96, peso + 0.12)
					sx = lerpf(sx, near.x + near.vx * 0.22 * lettura + d * 0.65, peso)
					sy = lerpf(sy, near.y + near.vy * 0.22 * lettura, peso)
			else:
				var nd: float = 22.0
				for a in a_t:
					if a == hh:
						continue
					var dd: float = MathJs.hypot(a.x - sx, a.y - sy)
					if dd < nd:
						nd = dd
						near = a
				if near != null:
					sx = lerpf(sx, near.x + d * 0.8, 0.95)
					sy = lerpf(sy, near.y, 0.95)
			var z0: Dictionary = s.ia_att.spread_from(q, sx + q.nx, sy + q.ny, d_t, IaAttacco.SPREAD_DR, IaAttacco.SPREAD_DK)
			var zt: Dictionary = s.ia_att.away_from(hd, z0["x"], z0["y"], MIN_DEF) if hd != null else z0
			s.mov.move_to(q, zt["x"], zt["y"], dt, 1.7 if (hd != null and MathJs.hypot(q.x - hd.x, q.y - hd.y) < MIN_DEF) else 1.0)
		else:
			var a2: GiocatoreSim = s.eroi.hero_mark_of(q)   # superpoteri: chi marca il clone a volte segue la sua copia
			if a2 == null:
				continue
			var react: float = clampf(0.42 - s.atl.ath_stat(q, "dif") * 0.0034 + 0.06 + (0.6 - q.s.vis / 100.0) * 0.4, 0.08, 0.55) * (0.7 if q.tratto == "lock" else 1.0) * (1.0 + ADAPT_LEAD * ak) * (1.0 + FIT_LEAD * ft)   # piu' anticipo sul taglio
			if not RegolePwa.solo_pwa and a2.cs == "finta":
				# Chi legge bene la finta si sbilancia meno sul primo passo.
				react *= 1.4 - LetturaGioco.lettura(s, q)
			var px: float = a2.x + a2.vx * react + d * 0.9 + q.nx
			var py: float = a2.y + a2.vy * react + q.ny
			var protegge: bool = not RegolePwa.solo_pwa and ai and hd != null and near_goal and a2.vx * d > DEEP_RUN and (a2.x - hd.x) * d > 3.0 and LetturaGioco.lettura(s, q) >= 0.55
			if front and hd != null and not protegge:
				var ax: float = hd.x - a2.x
				var ay: float = hd.y - a2.y
				var al: float = MathJs.hypot(ax, ay)
				if al > 6.0:
					px = a2.x + a2.vx * react + ax / al * 1.25 + q.nx
					py = a2.y + a2.vy * react + ay / al * 1.25 + q.ny   # anticipo: tra l'uomo e il disco
			elif a2 == deep_a and hd != null and (a2.x - hd.x) * d < th_r + 3.0:
				px += d * 1.6   # contenimento: chi marca l'attaccante piu' avanzato tiene un passo in piu' verso la meta (copre il profondo)
			if pf > 0.0 and hd != null and a2.cs != "cut" and a2.cmd == null and a2.fl == null:   # AIUTO: se il suo uomo e' lontano dal disco e fermo, scala verso la linea di passaggio
				var far: float = MathJs.hypot(a2.x - hd.x, a2.y - hd.y)
				if far > 20.0:
					var kk: float = minf(1.0, clampf((far - 20.0) / 18.0, 0.0, 1.0) * 0.42 * pf * (1.6 if far > th_r + 4.0 else 1.0))
					px = lerpf(px, hd.x + (a2.x - hd.x) * 0.6, kk)
					py = lerpf(py, hd.y + (a2.y - hd.y) * 0.6, kk)
					if (a2.x - hd.x) * d < th_r + 4.0 and (a2.x - px) * d > -HELP_GS:
						px = a2.x + d * HELP_GS   # se il lanciatore puo' servirlo lungo, l'aiuto si sposta di lato ma resta dalla parte della meta
			var in_rd: bool = rd != null and rd.has(a2)
			if ak > 0.0 and hd != null and a2.cs == "cut" and not in_rd:
				px = lerpf(px, a2.tx, ADAPT_CUT * ak)
				py = lerpf(py, a2.ty, ADAPT_CUT * ak)   # conosce lo schema: si sposta gia' verso dove l'attaccante sta tagliando
			if in_rd and hd != null:
				var e: Dictionary = rd[a2]
				var w: float = 0.45 + 0.3 * ak
				px = lerpf(px, e["x"], w)
				py = lerpf(py, e["y"], w)   # ha riconosciuto lo schema: si mette sulla traiettoria del taglio previsto
			var run: bool = hd != null and (not front or protegge) and a2.vx * d > DEEP_RUN and (a2.x - hd.x) * d > 4.0   # scatta verso la meta davanti al disco: il difensore gli resta dalla parte della meta
			if run:
				px += d * DEEP_CUSH * (0.6 + 0.4 * q.s.vis / 100.0)
			var close: bool = MathJs.hypot(q.x - a2.x, q.y - a2.y) < 8.0
			var mt0: Dictionary = s.ia_att.away_from(hd, px, py, MIN_DEF) if hd != null else {"x": px, "y": py}
			var mt: Dictionary = mark_tgt(q, mt0["x"], mt0["y"], dt, run)   # il punto del marcatore scorre piano (filtro), cosi' non scatta a ogni cambio dell'attaccante
			s.mov.move_to(q, mt["x"], mt["y"], dt, 1.7 if (hd != null and MathJs.hypot(q.x - hd.x, q.y - hd.y) < MIN_DEF) else (0.85 + s.atl.ath_stat(q, "dif") / 180.0 if close else 1.0))
	drill_park(pp, d_t)
	if _tempo_anticipo > 0.0:
		_tempo_anticipo = maxf(0.0, _tempo_anticipo - dt)
		if is_zero_approx(_tempo_anticipo):
			_tempo_anticipo = 0.0
			_anticipo = null
			# Solo un lancio in corso richiede il cambio rinviato. A disco fermo
			# il cambio avviene al nuovo portatore, come di consueto.
			if g.flight != null:
				auto_ctrl()


# ---------------------------------------------------------------- campo di allenamento (tutorial, allenamento libero, sfide)

## PWA: drillEvt(kind,team,p,x). Gli eventi dell'allenamento vanno all'interfaccia (HOOKS.drill).
func drill_evt(kind: String, team: Variant, p: Variant, x: Variant) -> void:
	var dr: Variant = g.drill
	if dr != null and dr.get("live", false):
		s.ganci.emetti("drill", [kind, team, p, x])


## PWA: drillPark(P,dT). Senza difesa (o con il solo marcatore) gli altri difensori aspettano a bordo campo.
func drill_park(pp: int, d_t: Array) -> void:
	var dr: Variant = g.drill
	if dr == null or pp != 0 or dr["def"] == "on":
		return
	var k: int = 0
	for q in d_t:
		if dr["def"] == "mark" and q == g.marker:
			continue
		q.x = FIELD_L / 2.0 + (k - 3) * 3.0
		q.y = FIELD_W + 6.0
		q.vx = 0.0
		q.vy = 0.0
		k += 1
	if dr["def"] == "off":
		g.marker = null


## PWA: drillStart(). Comincia (o ricomincia) la lezione dell'allenamento.
func drill_start() -> void:
	var dr: Variant = g.drill
	if dr == null:
		return
	g.dir = [1.0, -1.0]
	dr["wait"] = 0.0
	dr["live"] = true
	dr["done"] = false
	for p in s.sq + t[1]:
		p.st = 100.0
		p.hot = false
		p.cold = false
		p.run = 0.0
		p.miss = 0.0
	if dr.get("pull", false):
		s.schier.place_teams(1)
		g.ready_t = 3.0
		return   # lezione sul pull: lo tiri tu
	var team: int = 1 if dr["side"] == "def" else 0
	var d: float = dir_of(team)
	var own: float = EZ if d > 0.0 else FIELD_L - EZ
	var hx: float = own + d * (dr["x0"] if dr.get("x0") != null else 12.0)
	s.schier.place_teams(team)
	var atk: Array = t[team]
	var def: Array = t[1 - team]
	var h: GiocatoreSim = atk[0]
	for i in atk.size():
		var p: GiocatoreSim = atk[i]
		p.x = hx + (d * (3.0 + i * 2.2) if i != 0 else 0.0)
		p.y = clampf(MID + (i - 3.5) * 5.2, 3.0, FIELD_W - 3.0) if i != 0 else MID
	for i in def.size():
		var q: GiocatoreSim = def[i]
		q.x = hx + d * (4.0 + i * 2.2 if i != 0 else 1.7)
		q.y = clampf(MID + (i - 3.5) * 5.2 + 0.8, 3.0, FIELD_W - 3.0) if i != 0 else MID + 0.4
	g.mode = "play"
	g.puller = null
	g.pull = null
	g.walk = null
	g.brick = false
	g.open = false
	g.poss = team
	g.holder = h
	g.flight = null
	g.marker = null
	g.stall_t = 0.0
	g.hold_t = 0.0
	g.hb_att = null
	g.hb_ok = null
	g.zone_h = null
	g.zone_t = 0.0
	g.call = null
	g.disc["x"] = h.x
	g.disc["y"] = h.y
	g.disc["z"] = 1.0
	s.schier.assign_marks()
	g.pb = [null, null]
	s.playbook.start_play(team)
	g.think = s.punto.think_for(team, 1.2, 2.0)


## PWA: separate(). Nessuno si sovrappone: chi e' troppo vicino viene allontanato (meno vicino al portatore).
func separate() -> void:
	var all: Array = t[0] + t[1]
	var n: int = all.size()
	# le posizioni si leggono una volta: le coppie sono 91 e quasi tutte lontane
	var xs: PackedFloat64Array = PackedFloat64Array()
	var ys: PackedFloat64Array = PackedFloat64Array()
	xs.resize(n)
	ys.resize(n)
	for i in n:
		var p: GiocatoreSim = all[i]
		xs[i] = p.x
		ys[i] = p.y
	for i in n:
		for j in range(i + 1, n):
			var dx: float = xs[j] - xs[i]
			if absf(dx) >= 0.95:
				continue   # la distanza non e' mai minore di uno dei due scarti: chi e' lontano si salta senza calcolarla
			var dy: float = ys[j] - ys[i]
			if absf(dy) >= 0.95:
				continue
			var d: float = MathJs.hypot(dx, dy)
			var a: GiocatoreSim = all[i]
			var b: GiocatoreSim = all[j]
			var mn: float = 0.55 if (a == g.holder or b == g.holder) else 0.95
			if d < mn and d > 0.001:
				var k: float = (mn - d) * 0.5 / d
				a.x -= dx * k
				a.y -= dy * k
				b.x += dx * k
				b.y += dy * k
				xs[i] = a.x
				ys[i] = a.y
				xs[j] = b.x
				ys[j] = b.y
