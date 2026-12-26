class_name Prese
extends SistemaSim
## Atterraggio del disco: presa, intercetto, duello, tuffo, disco fuori, turnover. PWA: 08-prese-duelli.js.
## Gli «eventi a scena» (duello in salto, tuffo a tempo) passano da ganci.cine: se il gancio e' spento (test, partite simulate) si risolvono subito col caso.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const EZ: float = Campo.EZ
const JUMP_STILL: float = 2.5   # oltre questi metri dal punto d'arrivo (JUMP_LOOK secondi prima) e' arrivato correndo
const JUMP_LOOK: float = 0.8
const SOLO_R: float = 2.0       # un giocatore e' «solo» se nessun avversario gli sta entro SOLO_R metri
const DIVE_GOAL_WAIT: float = 0.75   # presa in tuffo in meta: la meta aspetta questi secondi di gioco
const CATCH_MSG: Dictionary = {"salto": "Presa in salto!", "mano": "Presa a una mano!", "contesa": "Presa contesa!", "corsa": "Presa in corsa!", "semplice": "Presa!"}


func _tick() -> float:
	return 0.0 if g.tick == null else float(g.tick)


func _gt() -> float:
	return 0.0 if g.gt == null else float(g.gt)


static func _ha(msg: String, parole: Array) -> bool:
	var m: String = msg.to_lower()
	for w in parole:
		if m.contains(w):
			return true
	return false


## PWA: clearFl(). Nessuno corre piu' verso il disco.
func clear_fl() -> void:
	for p in t[0] + t[1]:
		p.fl = null
		p.boost = 0.0
		p.fl_d = 0.0


## PWA: reachOf(f,p). Portata del giocatore sul volo f.
func reach_of(f: Dictionary, p: GiocatoreSim) -> float:
	var r: float
	if f["high"]:
		r = 1.2 + s.atl.ath_stat(p, "sal") * 0.014 + (0.15 if p.tratto == "sky" else 0.0) + (0.2 if (f.get("sparo", false) and p.tratto == "deep") else 0.0)
	else:
		r = 1.5
	return r + s.eroi.hero_reach(p)   # hero_reach: la giraffa dei superpoteri


## PWA: catchInfo(f,o,def). Quanto e' difficile una ricezione (0 = facile) e di che tipo.
func catch_info(f: Dictionary, o: Dictionary, def: Array) -> Dictionary:
	var p: GiocatoreSim = o["p"]
	var edge: float = clampf(o["d"] / reach_of(f, p), 0.0, 1.0)
	var sp: float = MathJs.hypot(p.vx, p.vy)
	var nd: float = 9.0
	for q in def:
		nd = minf(nd, MathJs.hypot(q.x - p.x, q.y - p.y))
	var diff: float = f["sp"]["cd"] + Vento.WX_CATCH[int(g.wx)] + 0.12 * edge * edge + 0.03 * clampf(sp / 8.0, 0.0, 1.0) + 0.06 * clampf(1.0 - (nd - 1.0) / 2.5, 0.0, 1.0) + 0.035 * clampf((45.0 - p.st) / 45.0, 0.0, 1.0)
	var kind: String = "salto" if (f["high"] and edge > 0.55) else ("mano" if edge > 0.78 else ("contesa" if nd < 1.9 else ("corsa" if sp > 4.5 else "semplice")))
	return {"edge": edge, "sp": sp, "nd": nd, "diff": diff, "kind": kind}


## PWA: dropProb(p,diff). Probabilita' che il disco sfugga di mano.
func drop_prob(p: GiocatoreSim, diff: float) -> float:
	return clampf((0.003 + diff * (1.3 - 1.15 * p.s.pre / 100.0)) * (0.55 if p.tratto == "hands" else 1.0) * s.eroi.hero_drop_k(p), 0.0, 0.6)


## PWA: tryCatch(f,o,def,L).
func try_catch(f: Dictionary, o: Dictionary, def: Array, l: Dictionary) -> void:
	var ci: Dictionary = catch_info(f, o, def)
	var p: GiocatoreSim = o["p"]
	var errore: float = drop_prob(p, ci["diff"]) * (1.0 - Intesa.DUO_DROP * (0.0 if f.get("duo_l") == null else f["duo_l"]))
	if not g.draft_eroi.is_empty() and s.eroi.hero_on(p, "giraffa") and (f.get("high", false) or ci["kind"] == "salto"):
		errore = maxf(0.0, 1.0 - 2.0 * (1.0 - errore))
		s.eroi.fine_bonus(p, "giraffa")
	if s.rng.prossimo() < errore:   # una presa mancata conta come errore di chi riceve
		g.st["drop"][f["team"]] += 1
		s.ganci.emetti("sfx", ["drop"])
		var sp: Dictionary = l if in_field(l) else out_restart(p)   # gli e' sfuggito sopra la zona fuori: l'ultimo a toccarlo in campo e' lui (WFDF 11.8)
		turnover(1 - int(f["team"]), sp["x"], sp["y"], null, "Presa mancata", 1 - int(f["team"]))
		return
	if ci["kind"] != "semplice" and ci["kind"] != "corsa":
		p.m["pre"] += 1
	if ci["kind"] == "salto":
		g.st["jump"][p.t] += 1
		p.m["sal"] += 1
	catch_by(f, p, CATCH_MSG[ci["kind"]], ci["kind"])


## PWA: landDisc(). Il disco arriva: presa, intercetto, duello o tuffo.
func land_disc() -> void:
	var f: Dictionary = g.flight
	var l: Dictionary = {"x": f["tx"], "y": f["ty"]}
	g.hold = false
	g.sprint = null
	g.ai_sprint = []
	g.disc["x"] = l["x"]
	g.disc["y"] = l["y"]
	g.disc["z"] = 0.0
	clear_fl()
	var atk: Array = []
	for p in t[f["team"]]:
		if p != f["thrower"]:
			atk.append(p)
	var def: Array = t[1 - int(f["team"])]
	if f.has("anticipo"):
		def = def.filter(func(q: GiocatoreSim) -> bool: return not s.ia_def.impegnato(q) and q != f.get("tuffo_mancato"))
	var reach: Callable = func(p: GiocatoreSim) -> float: return reach_of(f, p)
	var in_r: Callable = func(arr: Array) -> Array:
		var r: Array = []
		for p in arr:
			var d: float = MathJs.hypot(p.x - l["x"], p.y - l["y"])
			if d <= reach.call(p):
				r.append({"p": p, "d": d})
		return Js.ordina_stabile(r, func(a: Dictionary, b: Dictionary) -> float: return a["d"] - b["d"])
	var a_l: Array = in_r.call(atk)
	var d_l: Array = in_r.call(def)
	g.flight = null
	g.dive_win = null
	var dv: Variant = g.dive
	var out: bool = not in_field(l)   # out: il disco cade fuori dal campo
	g.dive = null
	if dv != null and dv["p"].dv != null:
		dv["p"].dv["end"] = _tick()
		g.slow_tail = Punto.SLOW_TAIL   # il tuffo e' finito (preso o a vuoto): il rallentatore continua un po' mentre si rialza
	g.no_cine = dv != null or f.has("anticipo")   # dopo un tuffo a tempo la vista resta quella di gioco: niente scene laterali per questo disco
	if dv != null and out and dv["p"].t == 1 - int(f["team"]):
		d_l = d_l.filter(func(o: Dictionary) -> bool: return o["p"] != dv["p"])   # tuffo verso un disco che esce: atterra fuori, non conta
	elif dv != null and dv["p"].t == 1 - int(f["team"]):   # il tuo difensore ha tentato il tuffo a tempo
		var p: GiocatoreSim = dv["p"]
		var d: float = MathJs.hypot(p.x - l["x"], p.y - l["y"])
		var base: float = clampf(0.3 + 0.6 * s.atl.ath_stat(p, "tuf") / 100.0 - s.punto.tuffo_calo() * maxf(0.0, d - reach.call(p)), 0.08, 0.95)
		var pr: float = clampf(base + Punto.DIVE_BONUS[dv["color"]], 0.03, 0.95)
		if not a_l.is_empty():
			pr *= 0.65   # contro un ricevitore gia' a portata e' piu' difficile
		var caught: bool = (dv["color"] == "green") if g.primi == "defDive" else (s.rng.prossimo() < pr)
		if caught:
			g.st["dive"][p.t] += 1
			p.m["tuf"] += 1
			finish_turn(f, p, "Intercetto in tuffo!", l, "tuf")
			return
		s.ganci.emetti("toast", ["Tuffo mancato", f["team"]])
		d_l = d_l.filter(func(o: Dictionary) -> bool: return o["p"] != p)   # il difensore e' fuori posizione
	if not a_l.is_empty() and d_l.is_empty():
		if not g.no_cine and not out and _contesta_in_tuffo(f, l, a_l[0], def, reach):
			return
		try_catch(f, a_l[0], def, l)
		return
	if not d_l.is_empty() and a_l.is_empty():
		finish_turn(f, d_l[0]["p"], "Intercetto!", l)
		return
	if not a_l.is_empty() and not d_l.is_empty():
		duel(f, a_l[0], d_l[0], reach)
		return
	if out:
		if s.greatest.prova(f, l, atk):
			return   # Greatest: un attaccante vicino prova a prendere il disco che esce e a rilanciarlo (novita' dell'app)
		out_turn(f)   # nessuno lo prende restando in campo: e' fuori (i tuffi oltre la linea non valgono)
		return
	dive_chain(f, l, atk, def, reach)


## La barra restituisce 0 sul nero, [0.5, 1) sul giallo e 1 sul verde.
static func probabilita_tuffo(bonus: float) -> float:
	if bonus >= 1.0:
		return 0.90
	if bonus < 0.5:
		return 0.0
	return lerpf(0.40, 0.80, (bonus - 0.5) * 2.0)


func _verde_tuffo(f: Dictionary, p: GiocatoreSim) -> float:
	if RegolePwa.solo_pwa:
		return 1.0
	var distanza := Vector2(p.x - f["tx"], p.y - f["ty"]).length()
	var extra := clampf((distanza - reach_of(f, p)) / s.punto.dr_of(p), 0.0, 1.0)
	return lerpf(1.25, 0.75, extra)


## Il duello in salto mantiene la sua regola originale.
func _verde(f: Dictionary, p: GiocatoreSim) -> float:
	if not g.opt.get("difesa_torneo", false) or (f["team"] != 1 and not g.opt.get("due_umani", false)) or p != g.ctrl or g.auto or g.skip == true:
		return 1.0
	var distanza: float = MathJs.hypot(p.x - f["tx"], p.y - f["ty"])
	var r: float = reach_of(f, p)
	if distanza <= r:
		return lerpf(1.25, 0.85, distanza / r)
	return lerpf(1.25, 0.75, clampf((distanza - r) / s.punto.dr_of(p), 0.0, 1.0))


## Nel Torneo il difensore guidato può allungarsi anche se il ricevitore è già a portata.
func _contesta_in_tuffo(f: Dictionary, l: Dictionary, ricevitore: Dictionary, def: Array, reach: Callable) -> bool:
	var p: GiocatoreSim = g.ctrl
	if not g.opt.get("difesa_torneo", false) or (f["team"] != 1 and not g.opt.get("due_umani", false)) or p == null or not def.has(p) or g.auto or g.skip == true:
		return false
	var d: float = MathJs.hypot(p.x - l["x"], p.y - l["y"])
	if d > reach.call(p) + s.punto.dr_of(p) or not g.opt.get("cine", false) or not s.ganci.acceso("cine"):
		return false
	var base: float = _dive_p_of({"p": p, "d": d}, reach) * 0.65
	var automatico: bool = s.rng.prossimo() < base
	var apply: Callable = func(preso: bool) -> void:
		if preso:
			g.st["dive"][p.t] += 1
			p.m["tuf"] += 1
			finish_turn(f, p, "Blocco in tuffo!", l, "tuf")
		else:
			var att: GiocatoreSim = ricevitore["p"]
			var distanza: float = MathJs.hypot(att.x - l["x"], att.y - l["y"])
			if distanza <= reach.call(att):
				try_catch(f, {"p": att, "d": distanza}, def, l)
			else:
				_disco_a_terra(f, l)
	if automatico:
		field_dive(p, l, true)
		apply.call(true)
		return true
	var tiro: float = s.rng.prossimo()
	var resolve: Callable = func(bonus: float) -> bool:
		return tiro < probabilita_tuffo(bonus)
	s.ganci.emetti("cine", [{"kind": "dive", "diver": p, "att": false, "p": base, "timing": true, "verde": _verde_tuffo(f, p), "resolve": resolve, "apply": apply}])
	return true

## PWA: catchBy(f,p,msg,ck). Il ricevitore ha preso il disco: nuovo portatore, statistiche, meta se e' nella meta che attacca.
func catch_by(f: Dictionary, p: GiocatoreSim, msg: String, ck: String = "") -> void:
	s.lanci.register_throw(f["thrower"], true, f["cat"])
	if f["sparo"]:
		p.m["vel"] += 1
	else:
		p.m["sca"] += 1
	var catch_kind: String = ck
	if catch_kind == "":
		catch_kind = "tuffo" if _ha(msg, ["tuffo"]) else ("salto" if _ha(msg, ["salto"]) else "")
	DraftEroi.azione(g, f["thrower"], "passaggio")
	DraftEroi.azione(g, p, "presa")
	if f.get("high", false) or catch_kind == "salto":
		s.eroi.fine_bonus(p, "giraffa")
		DraftEroi.azione(g, p, "alta")
	if catch_kind == "tuffo":
		DraftEroi.azione(g, p, "tuffo")
		s.atl.ath_success(p, "tuf")
	if catch_kind == "salto":
		s.atl.ath_success(p, "sal")
	g.walk = null
	s.playbook.play_on_catch(f["team"], p)
	g.holder = p
	g.poss = f["team"]
	p.vx = 0.0
	p.vy = 0.0
	g.stall_t = 0.0
	g.hold_t = 0.0
	g.hb_att = null
	g.zone_h = null
	g.hb_ok = null
	g.think = s.punto.think_for(p.t, 0.8, 1.6, p)
	if g.open:
		g.open = false
		s.playbook.start_play(f["team"])   # il passaggio d'apertura dopo il pull e' arrivato: adesso parte lo schema, da dove si trova il portatore
	g.st["cmp"][f["team"]] += 1
	if f["team"] == 0 and not g.auto and g.obs.has("n"):
		var gn: float = (p.x - f["sx"]) * dir_of(0)
		g.obs["n"] += 1
		if gn >= 22.0:
			g.obs["d"] += 1
		elif gn >= 3.0 and gn < 18.0:
			g.obs["u"] += 1   # cio' che l'avversario osserva del tuo gioco
	for q in t[f["team"]]:
		if q != p and q.cs == "cut" and q.cmd == null and s.ia_att.clear_out(q, p, false):
			continue
		q.cs = "set"
		q.cut_t = s.rng.intervallo(0.4, 1.6)   # chi tagliava per un passaggio andato a un altro, se e' nella corsia del nuovo portatore, esce di lato
	if s.punto.ai_team(p.t) and s.punto.aik(p.t)["smart"] >= 0.7 and not Campo.in_ez(p, dir_of(f["team"])):
		var pk: Dictionary = s.ia_lanc.ai_pick(p)
		if pk["open"] > 6.0 and (pk["best"].x - p.x) * dir_of(p.t) > 5.0:
			g.think *= 0.62   # continuazione
	g.disc["x"] = p.x
	g.disc["y"] = p.y
	var nd: float = 9.0
	for q in t[1 - int(f["team"])]:
		nd = minf(nd, MathJs.hypot(q.x - p.x, q.y - p.y))
	if nd >= 3.0:
		p.m["cut"] += 1
		f["thrower"].m["dec"] += 1   # taglio efficace: ha ricevuto libero (e chi ha lanciato ha scelto bene)
	if f["stall"] >= 5.0:
		p.m["rst"] += 1
		f["thrower"].m["rst"] += 1   # reset riuscito con lo stall alto
	var mk0: GiocatoreSim = null
	for q in t[1 - int(f["team"])]:
		if q.mark == p:
			mk0 = q
			break
	if mk0 != null and nd < 2.0:
		mk0.m["mk"] += 0.3   # il marcatore era comunque addosso
	s.ia_def.drill_evt("catch", f["team"], p, f)
	g.last_play = {"gain": (p.x - f["sx"]) * dir_of(f["team"]), "duel": f.get("_duel") == true, "ck": catch_kind, "team": f["team"], "pt": g.point_no}   # per il replay dell'interfaccia
	if Campo.in_ez(p, dir_of(f["team"])):
		p.m["vis"] += 1
		f["thrower"].m["vis"] += 1
		p.m["g"] += 1
		f["thrower"].m["a"] += 1
		var dg: Variant = g.dive_goal
		g.dive_goal = null
		if dg != null and dg["p"] == p and dg["gt"] == _gt():
			g.goal_wait = {"team": f["team"], "p": p, "t": DIVE_GOAL_WAIT}
			g.think = 9.0
			return   # prima si vede il tuffo, poi la meta
		s.punto.score_goal(f["team"], p)
		return
	g.dive_goal = null
	s.playbook.ez_check(f["team"], p)   # vicino alla meta: parte l'attacco in meta
	var testo: String = msg if msg != "" else "Presa!"
	s.ganci.emetti("toast", [testo, f["team"], {"gain": (p.x - f["sx"]) * dir_of(f["team"]), "p": p, "ck": catch_kind}])
	s.ganci.emetti("sfx", ["catch", 1.0 if _ha(msg, ["salto", "tuffo", "contesa", "mano"]) else 0.65, g.last_play["ck"]])
	if _ha(msg, ["tuffo", "salto"]):
		s.ganci.emetti("shake", [4])
		g.freeze = maxf(g.freeze, 0.05)


## PWA: finishTurn(f,p,msg,spot,athKind). Un difensore prende o devia il disco: turnover (o Callahan nella meta che attacca).
func finish_turn(f: Dictionary, p: GiocatoreSim, msg: String, spot: Variant, ath_kind: String = "dif", deviazione: bool = false) -> void:
	DraftEroi.azione(g, p, "tuffo" if ath_kind == "tuf" else "difesa")
	s.atl.ath_success(p, ath_kind)
	s.lanci.register_throw(f["thrower"], false, f["cat"])
	p.m["dif"] += 1
	g.st["blk"][p.t] += 1
	if f["intended"] != null:
		for q in t[1 - int(f["team"])]:
			if q.mark == f["intended"]:
				q.m["mk"] += 1   # buona marcatura: il lancio verso il suo uomo non e' arrivato
				break
	var sp: Dictionary = spot if (spot != null and in_field(spot)) else {"x": p.x, "y": p.y}   # dove il difensore prende il disco; se lo prende sopra la zona fuori conta dove sta lui
	if deviazione:
		s.ganci.emetti("sfx", ["block", null, ""])
		turnover(p.t, sp["x"], sp["y"], null, msg, p.t)
		return
	if Campo.in_ez(sp, dir_of(p.t)):   # CALLAHAN: intercetto o blocco nella meta che il difensore attacca (la meta avversaria) = punto per il difensore
		var in_tuffo: bool = ath_kind == "tuf" and p.dv != null and p.dv.has("scivola")
		if not in_tuffo:
			p.x = clampf(sp["x"], 1.0, FIELD_L - 1.0)
			p.y = clampf(sp["y"], 1.0, FIELD_W - 1.0)
		p.vx = 0.0
		p.vy = 0.0
		g.st["to"][f["team"]] += 1
		g.poss = p.t
		g.holder = p
		g.flight = null
		g.marker = null
		g.stall_t = 0.0
		g.hold_t = 0.0
		g.hb_att = null
		g.zone_h = null
		g.zone_t = 0.0
		g.call = null
		g.disc["x"] = p.x
		g.disc["y"] = p.y
		g.disc["z"] = 1.0
		for q in t[0] + t[1]:
			q.fl = null
			q.boost = 0.0
			q.fl_d = 0.0
			q.cmd = null
		p.m["vis"] += 1
		p.m["g"] += 1
		s.ganci.emetti("shake", [9])
		if in_tuffo:
			g.goal_wait = {"team": p.t, "p": p, "kind": "callahan", "t": DIVE_GOAL_WAIT}
			g.think = 9.0
			return
		s.punto.score_goal(p.t, p, "callahan")
		return
	var tuf_o_salto: String = "tuffo" if _ha(msg, ["tuffo"]) else ("salto" if _ha(msg, ["salto"]) else "")
	s.ganci.emetti("sfx", ["block", null, tuf_o_salto])
	s.ganci.emetti("shake", [5 if _ha(msg, ["tuffo", "salto"]) else 3])
	g.freeze = maxf(g.freeze, 0.07)
	turnover(p.t, p.x, p.y, p, msg, p.t)


## PWA: turnover(newTeam,x,y,picker,msg,benefit). Cambio di possesso: chi raccoglie corre al disco (g.walk) e da li' si riparte.
func turnover(new_team: int, x: float, y: float, picker: Variant, msg: String, benefit: Variant = null) -> void:
	var spot: Dictionary = {"x": clampf(x, 1.0, FIELD_L - 1.0), "y": clampf(y, 1.0, FIELD_W - 1.0)}
	var pk: GiocatoreSim = picker if picker != null else s.mov.nearest_to(t[new_team], spot["x"], spot["y"])
	# nessun teletrasporto: chi raccoglie corre fino al disco (G.walk, fase 0) e da li' si riparte. Se si riparte da dentro una meta non si gioca li':
	# dopo averlo raccolto cammina fino al punto piu' vicino della linea di quella meta (fase 1), come dice il regolamento
	var ez: bool = spot["x"] < EZ or spot["x"] > FIELD_L - EZ
	if ez:
		var lx: float = EZ + 0.6 if spot["x"] < EZ else FIELD_L - EZ - 0.6
		g.walk = {"pick": {"x": spot["x"], "y": spot["y"]}, "line": {"x": lx, "y": clampf(spot["y"], 2.5, FIELD_W - 2.5)}, "stage": 0}
		pk.vx = 0.0
		pk.vy = 0.0
	elif MathJs.hypot(pk.x - spot["x"], pk.y - spot["y"]) > 0.8:
		g.walk = {"pick": {"x": spot["x"], "y": spot["y"]}, "line": null, "stage": 0}
		pk.vx = 0.0
		pk.vy = 0.0
	else:
		pk.x = spot["x"]
		pk.y = spot["y"]
		pk.vx = 0.0
		pk.vy = 0.0
		g.walk = null
	g.open = false
	g.st["to"][1 - new_team] += 1
	if 1 - new_team == 1:
		var k: String = g.opp["att"]
		if not g.ai_rec.has(k):
			g.ai_rec[k] = [0, 0]
		g.ai_rec[k][1] += 1   # l'IA tiene il conto dei dischi persi con ogni schema
	g.poss = new_team
	g.holder = pk
	g.flight = null
	g.marker = null
	g.stall_t = 0.0
	g.hold_t = 0.0
	g.hb_att = null
	g.zone_h = null
	g.zone_t = 0.0
	g.call = null
	s.ganci.emetti("sfx", ["turn", new_team])
	if g.walk != null:
		g.disc["x"] = spot["x"]
		g.disc["y"] = spot["y"]
		g.disc["z"] = 0.0
	else:
		g.disc["x"] = pk.x
		g.disc["y"] = pk.y
		g.disc["z"] = 1.0
	for p in t[0] + t[1]:
		p.fl = null
		p.boost = 0.0
		p.fl_d = 0.0
		p.cs = "set"
		p.cut_t = s.rng.intervallo(0.6, 1.6)
		p.cmd = null
	s.schier.assign_marks()
	g.pb = [null, null]
	s.playbook.start_play(new_team)
	g.hb_ok = null
	g.think = s.punto.think_for(new_team, 0.9, 1.7)
	if msg != "":
		s.ganci.emetti("toast", [msg, new_team if benefit == null else benefit])
	s.ia_def.drill_evt("to", new_team, pk, msg)


# ---------------------------------------------------------------- disco fuori (WFDF 11.8 e 13.8)

## PWA: inField(P).
func in_field(pt: Variant) -> bool:
	return pt.x >= 0.0 and pt.x <= FIELD_L and pt.y >= 0.0 and pt.y <= FIELD_W


## PWA: inEZx(x).
func in_ez_x(x: float) -> bool:
	return x < EZ or x > FIELD_L - EZ


## PWA: outRestart(P). Il punto della zona centrale piu' vicino: sulla linea di meta come gli altri turnover in meta.
func out_restart(pt: Variant) -> Dictionary:
	var e: bool = in_ez_x(pt.x)
	var m: float = 2.5 if e else 1.0
	return {"x": clampf(pt.x, EZ + 0.6, FIELD_L - EZ - 0.6), "y": clampf(pt.y, m, FIELD_W - m)}


## PWA: oobSpot(f). L'ultimo punto del volo ancora sopra il campo, lungo la traiettoria vera.
func oob_spot(f: Dictionary) -> Dictionary:
	var sv: float = 1.0
	while sv >= 0.0:
		if in_field(s.lanci.flight_at(f, sv)):
			var lo: float = sv
			var hi: float = minf(1.0, sv + 0.02)   # lo sopra il campo, hi gia' fuori: si affina
			for i in 12:
				var m: float = (lo + hi) / 2.0
				if in_field(s.lanci.flight_at(f, m)):
					lo = m
				else:
					hi = m
			return s.lanci.flight_at(f, lo)
		sv -= 0.02
	return {"x": f["sx"], "y": f["sy"]}


## PWA: outTurn(f). Il disco e' uscito: turnover dal punto d'uscita.
func out_turn(f: Dictionary) -> void:
	var sp: Dictionary = out_restart(oob_spot(f))
	s.lanci.register_throw(f["thrower"], false, f["cat"])
	s.ganci.emetti("sfx", ["drop"])
	turnover(1 - int(f["team"]), sp["x"], sp["y"], null, "Fuori!", 1 - int(f["team"]))


# ---------------------------------------------------------------- duello

## Posizione, abilità e precisione sono normalizzate fra zero e uno.
static func punti_duello(posizione: float, abilita: float, precisione: float) -> float:
	return 35.0 * posizione + 35.0 * abilita + 30.0 * precisione


static func vincitore_duello(att: Vector3, dif: Vector3) -> String:
	if att.z <= 0.0:
		return "nessuno" if dif.z <= 0.0 else "def"
	if dif.z <= 0.0:
		return "att"
	var pa := punti_duello(att.x, att.y, att.z)
	var pd := punti_duello(dif.x, dif.y, dif.z)
	if absf(pa - pd) > 0.00001:
		return "att" if pa > pd else "def"
	if att.z != dif.z:
		return "att" if att.z > dif.z else "def"
	if att.x != dif.x:
		return "att" if att.x > dif.x else "def"
	return "nessuno"


func _valori_duello(o: Dictionary, reach: Callable, salto: bool) -> Vector3:
	var p: GiocatoreSim = o["p"]
	var r: float = reach.call(p)
	var distanza: float = o["d"] / r if salto else (o["d"] - r) / s.punto.dr_of(p)
	var stat: float = s.atl.ath_stat(p, "sal" if salto else "tuf")
	return Vector3(1.0 - clampf(distanza, 0.0, 1.0), clampf(stat / 100.0, 0.0, 1.0), 0.0)


func _risolutore_duello(a: Dictionary, d: Dictionary, reach: Callable, salto: bool) -> Callable:
	var att := _valori_duello(a, reach, salto)
	var dif := _valori_duello(d, reach, salto)
	var mio_att: bool = a["p"].t == 0
	if g.opt.get("difesa_torneo", false) and g.opt.get("duello_locale", false):
		return func(primo: float, secondo: float) -> String:
			return vincitore_duello(Vector3(att.x, att.y, primo if mio_att else secondo), Vector3(dif.x, dif.y, secondo if mio_att else primo))
	var livello: float = g.lvl_dyn if g.lvl_dyn >= 0.0 else float(g.lvl[1] if g.lvl.size() > 1 and g.lvl[1] != null else 0)
	# Un solo tocco avversario per scena. L'errore massimo si riduce con la difficoltà.
	var errore := lerpf(1.60, 1.05, clampf(livello / 3.0, 0.0, 1.0))
	var ia := Stacco.precisione_duello(s.rng.prossimo() * errore, 0.35, 0.65)
	return func(tocco: float) -> String:
		var va := Vector3(att.x, att.y, tocco if mio_att else ia)
		var vd := Vector3(dif.x, dif.y, ia if mio_att else tocco)
		return vincitore_duello(va, vd)


## PWA: duelScore(f,a,d,reach). Punteggi del duello (senza il caso).
func duel_score(f: Dictionary, a: Dictionary, d: Dictionary, reach: Callable) -> Dictionary:
	var hi: bool = f["high"]
	var base: Callable = func(o: Dictionary, is_a: bool) -> float:
		var p: GiocatoreSim = o["p"]
		var near: float = (reach.call(p) - o["d"]) * 8.0   # la posizione conta: chi e' piu' dentro alla portata parte avvantaggiato
		if hi:
			return (s.atl.ath_stat(p, "sal") if is_a else s.atl.ath_stat(p, "sal") * 0.7 + s.atl.ath_stat(p, "dif") * 0.3) + near   # disco alto: conta il Salto (in difesa anche la Difesa)
		return (p.s.sca * 0.5 + p.s.vel * 0.2 + p.s.agi * 0.3 if is_a else s.atl.ath_stat(p, "dif") * 0.5 + p.s.sca * 0.3 + p.s.agi * 0.2) + near   # disco basso: non si salta
	# duello: decidono qualita' fisiche, posizione, tempismo (chi e' arrivato prima sul punto) e le mani di chi riceve; il caso pesa meno di prima
	var early: float = clampf((d["p"]._t - a["p"]._t) * 7.0, -9.0, 9.0)
	# QUALITA' DEL LANCIO: un disco preciso arriva dove il compagno lo aspetta, uno sbagliato di 3 m diventa una palla contesa
	var qual: float = clampf(3.0 - f["err"] * 1.7, -6.0, 3.0)
	# RINCORSA: sul disco alto chi arriva correndo stacca piu' in alto di chi salta da fermo
	var run: Callable = func(o: Dictionary) -> float: return clampf(MathJs.hypot(o["p"].vx, o["p"].vy) - 3.0, 0.0, 4.0) * 0.9 if hi else 0.0
	var sa: float = base.call(a, true) + (4.0 if f["intended"] == a["p"] else 0.0) + (a["p"].s.pre - 60.0) * 0.22 + early + qual + run.call(a) - f["sp"]["cd"] * 40.0 + (7.0 if (hi and a["p"].tratto == "sky") else 0.0) + s.eroi.hero_duel(a["p"])
	var sd: float = base.call(d, false) + run.call(d) + (5.0 if d["p"].tratto == "lock" else 0.0) + (7.0 if (hi and d["p"].tratto == "sky") else 0.0) + s.eroi.hero_duel(d["p"])   # hero_duel: la giraffa vince i duelli in aria
	return {"sa": sa, "sd": sd}


## PWA: oppNear(p,r).
func opp_near(p: GiocatoreSim, r: float) -> bool:
	for q in t[1 - p.t]:
		if MathJs.hypot(q.x - p.x, q.y - p.y) <= r:
			return true
	return false


## PWA: jumpRun(p,f). Salto da fermo o in corsa.
func jump_run(p: GiocatoreSim, f: Dictionary) -> bool:
	return MathJs.hypot(p.x - p.vx * JUMP_LOOK - f["tx"], p.y - p.vy * JUMP_LOOK - f["ty"]) > JUMP_STILL


## PWA: duel(f,a,d,reach). Un attaccante e un difensore a portata del disco: decide il punteggio piu' il caso (e, per chi gioca, il tempismo).
func duel(f: Dictionary, a: Dictionary, d: Dictionary, reach: Callable) -> void:
	var hi: bool = f["high"]
	var sc: Dictionary = duel_score(f, a, d, reach)
	var sa: float = sc["sa"]
	var sd: float = sc["sd"]
	var r_a: float = s.rng.intervallo(0.0, 16.0)   # il caso pesa meno: decidono di piu' statistiche, posizione e tempismo
	var r_d: float = s.rng.intervallo(0.0, 16.0)
	var resolve: Callable = func(b: float) -> String:
		return "att" if (sa + r_a + (b * 22.0 if a["p"].t == 0 else 0.0)) >= (sd + r_d + (b * 22.0 if d["p"].t == 0 else 0.0)) else "def"
	var apply: Callable = func(out: String) -> void:
		if out == "nessuno":
			_disco_a_terra(f, {"x": f["tx"], "y": f["ty"]})
			return
		if out == "att" and g.opt.get("difesa_torneo", false) and (f["team"] == 1 or g.opt.get("due_umani", false)):
			var att: GiocatoreSim = a["p"]
			if MathJs.hypot(att.x - f["tx"], att.y - f["ty"]) > reach.call(att):
				_disco_a_terra(f, {"x": f["tx"], "y": f["ty"]})
				return
		if hi:
			var w: GiocatoreSim = a["p"] if out == "att" else d["p"]
			g.st["jump"][w.t] += 1
			w.m["sal"] += 1
		if out == "att":
			f["_duel"] = true   # f._duel della PWA (anche il nome nello stato)
			catch_by(f, a["p"], "Presa in salto!" if hi else "Presa contesa!")
		else:
			finish_turn(f, d["p"], "Bloccato in salto!" if hi else "Intercetto!", {"x": f["tx"], "y": f["ty"]})
	# nella scena laterale chi era gia' vicino al punto della presa salta da fermo, chi arrivava da lontano entra di corsa (jumpRun).
	# Niente scena se l'avversario non e' addosso (presa da solo) o se il tuo giocatore vince anche senza tempismo (defEvt per ultimo: conta le scene)
	var mine: String = "att" if a["p"].t == 0 else "def"
	var free: bool = MathJs.hypot(a["p"].x - d["p"].x, a["p"].y - d["p"].y) > SOLO_R
	var won: bool = resolve.call(0.0) == mine
	var difesa_torneo: bool = g.opt.get("difesa_torneo", false) and (f["team"] == 1 or g.opt.get("due_umani", false))
	var con_tempismo: bool = (d["p"] == g.ctrl and not g.auto and g.skip != true) if difesa_torneo else not won
	if hi and not won and not free and con_tempismo and g.opt.get("cine", false) and not g.no_cine and s.ganci.acceso("cine") and s.punto.def_evt(f):
		s.ganci.emetti("cine", [{"kind": "jump", "duello": not RegolePwa.solo_pwa, "verde": _verde(f, d["p"]), "a": a["p"], "d": d["p"], "run_a": jump_run(a["p"], f), "run_d": jump_run(d["p"], f), "resolve": resolve if RegolePwa.solo_pwa else _risolutore_duello(a, d, reach, true), "apply": apply}])
	else:
		apply.call(resolve.call(0.0))


## PWA: fieldDive(p,L). Il giocatore si butta sul campo (lo disegna l'interfaccia); se e' una presa in meta, la meta aspetta DIVE_GOAL_WAIT secondi.
func field_dive(p: GiocatoreSim, l: Dictionary, preso: bool = true) -> void:
	p.dv = {"t0": _tick(), "dir": 1 if l["x"] >= p.x else -1, "end": _tick() + 0.3}
	if preso or RegolePwa.solo_pwa:
		g.dive_goal = {"p": p, "gt": _gt()}   # solo la presa di questo istante può ritardare la meta
	if not RegolePwa.solo_pwa:
		_prepara_scivolata(p, l, preso)


const TUFFO_T: float = 0.3      # secondi di gioco della scivolata
const TUFFO_MANI: float = 2.2   # portata delle braccia tese davanti al corpo
const TUFFO_CORTO: float = 1.5  # chi manca il disco si ferma prima del punto di presa


func _prepara_scivolata(p: GiocatoreSim, l: Dictionary, preso: bool) -> void:
	# Sui dischi quasi di traverso il corpo non deve arretrare per compensare le braccia.
	var dx: float = float(l["x"]) - p.x
	var tx: float = p.x + signf(dx) * maxf(0.0, absf(dx) - TUFFO_MANI)
	var ty: float = float(l["y"])
	if not preso:
		var distanza: float = MathJs.hypot(tx - p.x, ty - p.y)
		var quota: float = maxf(0.0, distanza - TUFFO_CORTO) / distanza if distanza > 0.0 else 0.0
		tx = lerpf(p.x, tx, quota)
		ty = lerpf(p.y, ty, quota)
	p.dv["scivola"] = {"sx": p.x, "sy": p.y, "tx": clampf(tx, 0.0, FIELD_L), "ty": clampf(ty, 0.0, FIELD_W), "gt0": _gt()}


## La scivolata in corso (vedi _prepara_scivolata). Dopo il movimento di tutti: nessun altro sistema sposta il tuffatore.
func scivola_tuffi() -> void:
	for team in t:
		for p in team:
			if p.dv == null or not p.dv.has("scivola"):
				continue
			var sc: Dictionary = p.dv["scivola"]
			var u: float = clampf((_gt() - float(sc["gt0"])) / TUFFO_T, 0.0, 1.0)
			var e: float = u * u * (3.0 - 2.0 * u)
			p.x = lerpf(sc["sx"], sc["tx"], e)
			p.y = lerpf(sc["sy"], sc["ty"], e)
			p.vx = 0.0
			p.vy = 0.0
			if g.holder == p and g.flight == null:
				g.disc["x"] = p.x
				g.disc["y"] = p.y
			if u >= 1.0 and g.goal_wait == null:   # in meta restano a terra fino alla fine della presa
				p.dv.erase("scivola")


## PWA: diveChain(f,L,atk,def,reach). Nessuno e' a portata: chi e' appena oltre prova il tuffo, uno alla volta dal piu' vicino.
func dive_chain(f: Dictionary, l: Dictionary, atk: Array, def: Array, reach: Callable) -> void:
	var lst: Array = []
	for p in atk:
		lst.append({"p": p, "att": true, "d": MathJs.hypot(p.x - l["x"], p.y - l["y"])})
	for p in def:
		lst.append({"p": p, "att": false, "d": MathJs.hypot(p.x - l["x"], p.y - l["y"])})
	lst = lst.filter(func(o: Dictionary) -> bool: return o["d"] > reach.call(o["p"]) and o["d"] <= reach.call(o["p"]) + s.punto.dr_of(o["p"]))
	lst = Js.ordina_stabile(lst, func(a: Dictionary, b: Dictionary) -> float: return a["d"] - b["d"])
	_dive_step({"f": f, "l": l, "lst": lst, "used": {}, "reach": reach}, 0)


func _dive_p_of(o: Dictionary, reach: Callable) -> float:
	var p: GiocatoreSim = o["p"]
	var potenziato: bool = not g.draft_eroi.is_empty() and s.eroi.hero_on(p, "polpo")
	if potenziato:
		s.eroi.fine_bonus(p, "polpo")
	return minf(1.0, (2.0 if potenziato else 1.0) * clampf(0.3 + 0.6 * s.atl.ath_stat(o["p"], "tuf") / 100.0 - s.punto.tuffo_calo() * (o["d"] - reach.call(o["p"])), 0.08, 0.95))


func _disco_a_terra(f: Dictionary, l: Dictionary) -> void:
	s.lanci.register_throw(f["thrower"], false, f["cat"])
	s.ganci.emetti("sfx", ["drop"])
	turnover(1 - int(f["team"]), l["x"], l["y"], null, "Disco a terra", 1 - int(f["team"]))


func _dive_step(c: Dictionary, i: int) -> void:
	var f: Dictionary = c["f"]
	var l: Dictionary = c["l"]
	var lst: Array = c["lst"]
	var used: Dictionary = c["used"]
	var reach: Callable = c["reach"]
	while i < lst.size() and used.has(i):
		i += 1
	if i >= lst.size():
		if not in_field(l):
			out_turn(f)   # landDisc non ci manda i dischi caduti fuori: per sicurezza
			return
		_disco_a_terra(f, l)
		return
	var o: Dictionary = lst[i]
	used[i] = true
	# un attaccante e un difensore che si tuffano insieme: un'unica azione, vince chi arriva (a parita' il piu' vicino)
	var show: bool = (g.opt.get("cine", false) or g.primi == "catchDive") and not g.no_cine and s.ganci.acceso("cine") and (f["team"] == 0 or s.defman())   # in difesa automatica i tuffi oltre la portata si risolvono da soli
	var difesa_torneo: bool = g.opt.get("difesa_torneo", false) and (f["team"] == 1 or g.opt.get("due_umani", false))
	var j: int = -1
	if show:
		for k in range(i + 1, lst.size()):
			var altro: Dictionary = lst[k]
			if used.has(k) or altro["att"] == o["att"]:
				continue
			if not difesa_torneo or (g.ctrl == (altro["p"] if o["att"] else o["p"]) and not g.auto and g.skip != true):
				j = k
				break
	if j >= 0:
		used[j] = true
		var q: Dictionary = lst[j]
		var a_o: Dictionary = o if o["att"] else q
		var d_o: Dictionary = q if o["att"] else o
		var p_a: float = _dive_p_of(a_o, reach)
		var p_d: float = _dive_p_of(d_o, reach)
		var mine2: Dictionary = a_o if a_o["p"].t == 0 else d_o
		var r_a: float = s.rng.prossimo()   # il caso si estrae una volta: cosi' si sa prima se il tuo tuffo riesce anche senza tempismo
		var r_d: float = s.rng.prossimo()
		var ok_a: bool = r_a < clampf(p_a, 0.0, 0.97)
		var ok_d: bool = r_d < clampf(p_d, 0.0, 0.97)
		var esito: Variant = null
		if ok_a or ok_d:
			esito = "att" if ok_a and (not ok_d or a_o["d"] <= d_o["d"]) else "def"
		var mio: String = "att" if mine2["att"] else "def"
		var apply2: Callable = func(out: Variant) -> void:
			if out == "att":
				g.st["dive"][a_o["p"].t] += 1
				a_o["p"].m["tuf"] += 1
				catch_by(f, a_o["p"], "Presa in tuffo!")
			elif out == "def":
				g.st["dive"][d_o["p"].t] += 1
				d_o["p"].m["tuf"] += 1
				finish_turn(f, d_o["p"], "Blocco in tuffo!", l, "tuf")
			else:
				s.ganci.emetti("toast", ["Tuffi mancati", 1 - int(f["team"])])
				_dive_step(c, i + 1)
		if esito == mio:
			field_dive(d_o["p"], l, esito == "def")
			field_dive(a_o["p"], l, esito == "att")
			if esito == "def":
				g.dive_goal = null
			apply2.call(esito)
			return
		var resolve2: Callable
		if RegolePwa.solo_pwa:
			resolve2 = func(b: float) -> Variant:
				var att_ok := r_a < clampf(p_a + (b * 0.18 if mio == "att" else 0.0), 0.0, 0.97)
				var dif_ok := r_d < clampf(p_d + (b * 0.18 if mio == "def" else 0.0), 0.0, 0.97)
				if att_ok and dif_ok:
					return "att" if a_o["d"] <= d_o["d"] else "def"
				return "att" if att_ok else ("def" if dif_ok else null)
		else:
			resolve2 = _risolutore_duello(a_o, d_o, reach, false)
		s.ganci.emetti("cine", [{"kind": "dive2", "duello": not RegolePwa.solo_pwa, "verde": _verde_tuffo(f, mine2["p"]), "verde2": _verde_tuffo(f, d_o["p"] if mine2["att"] else a_o["p"]), "a": a_o["p"], "d": d_o["p"], "diver": mine2["p"], "att": mine2["att"], "timing": true, "resolve": resolve2, "apply": apply2}])
		return
	var p0: float = _dive_p_of(o, reach)
	var mine: bool = o["p"].t == 0
	var r: float = s.rng.prossimo()
	var preso: bool = g.primi != "catchDive" and r < clampf(p0, 0.0, 0.97)
	var apply: Callable = func(ok: bool) -> void:
		if ok:
			g.st["dive"][o["p"].t] += 1
			o["p"].m["tuf"] += 1
			if o["att"]:
				catch_by(f, o["p"], "Presa in tuffo!")
			else:
				finish_turn(f, o["p"], "Blocco in tuffo!", l, "tuf")
		else:
			s.ganci.emetti("toast", ["Tuffo mancato", 1 - o["p"].t])
			_dive_step(c, i + 1)
	# la scena si apre solo per un tuo tuffo non gia' riuscito; quelli degli avversari da soli si vedono sul campo.
	# chase: un avversario era vicino al tuffatore e lo insegue anche nella scena; da solo resta solo
	var tempismo: bool = o["p"] == g.ctrl and not g.auto and g.skip != true if difesa_torneo else not preso
	if show and mine and tempismo and not preso:
		var tiro: float = r if RegolePwa.solo_pwa else s.rng.prossimo()
		var resolve: Callable = func(b: float) -> bool:
			if RegolePwa.solo_pwa:
				return tiro < clampf(p0 + b * 0.18, 0.0, 0.97)
			return tiro < probabilita_tuffo(b)
		s.ganci.emetti("cine", [{"kind": "dive", "verde": _verde_tuffo(f, o["p"]), "diver": o["p"], "att": o["att"], "p": p0, "timing": true, "chase": opp_near(o["p"], SOLO_R), "resolve": resolve, "apply": apply}])
		return
	field_dive(o["p"], l, preso)
	apply.call(preso)
