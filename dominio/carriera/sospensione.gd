class_name Sospensione
extends RefCounted
## Sospendi la partita di carriera e riprendila piu' tardi (PWA: 50-schermate/07-sospendi.js: suspSnap, capturePointCheckpoint, suspensionState, suspOk, resumeMatch). La pausa ferma la partita finche' l'app
## resta aperta; «Sospendi» la salva nella carriera (`sv.d["susp"]`) e si torna alla schermata principale: la riprendi quando vuoi, anche dopo aver chiuso il gioco. Si salvano punteggio, meta, energie e statistiche
## dei giocatori, schemi, cio' che l'avversario ha osservato, i cambi dell'avversario e gli infortuni della partita. Se la sospendi a meta' azione si riparte dall'inizio di quella meta (il punto di controllo
## `punto` si fotografa a ogni meta, quando i giocatori sono schierati). Su telefono l'app che va in secondo piano salva da sola (`salva_da_sola`).

## PWA: pointCheckpoint. La fotografia dell'inizio della meta in corso (null se non c'e').
static var punto: Variant = null


static func _copia(o: Variant) -> Variant:
	return (o as Variant).duplicate(true) if (o is Dictionary or o is Array) else o


## PWA: suspSnap(). La fotografia della partita adesso, o null se non si puo' sospendere (finita, non di carriera, a meta' di un momento che non si ricostruisce).
static func fotografia(sv: StatoCarriera, sim: MatchSim) -> Variant:
	var g: StatoPartita = sim.g
	if not g.in_match or g.drill != null or g.recorded or sv == null or sv.team == "":
		return null
	var m: Variant = GiroStagione.next_match(sv)
	if m == null:
		return null
	if maxf(g.score[0], g.score[1]) >= g.target or g.mode == "over":
		return null   # partita gia' finita: si registra normalmente
	var rec: int = 1 - int(g.pull_team)
	var dir: Array = g.dir.duplicate()
	var pno: int = int(g.point_no)
	var half: bool = g.half_done
	var fresh: bool = false
	if g.mode == "banner" and g.banner != null:   # meta appena segnata: si riparte dalla successiva (o dal secondo tempo)
		fresh = true
		dir = [-float(dir[0]), -float(dir[1])]
		pno = int(g.point_no) + 1
		if not half and maxf(g.score[0], g.score[1]) >= float(sim.durata.half_at()):
			half = true
			rec = 1 - int(g.start_rec)
		else:
			rec = 1 - int(g.banner["team"])
	elif g.mode == "half":
		fresh = true
		dir = [-float(dir[0]), -float(dir[1])]
		pno = int(g.point_no) + 1
		rec = int(g.next_rec)
		half = true
	elif not (g.mode == "play" or g.mode == "ready" or g.mode == "cine"):
		return null
	var lista: Array = sim.opp["list"]
	return {"v": 2, "inizio": sim.dati_iniziali, "punti": _copia(g.pt_log), "attacco": _copia(g.sch_r), "difesa": _copia(g.def_r),
			 "linee": _copia(g.lines), "campo": sim.rose.lineup_ids(), "key": "%s|%s" % [m["label"], m["name"]], "tg": g.target, "tmo": (g.tmo if not g.tmo.is_empty() else [0, 0]).duplicate(), "mom": g.mom_pt, "ath": _copia(g.ath if not g.ath.is_empty() else [{}, {}]),
			"score": g.score.duplicate(), "pno": pno, "half": half, "rec": rec, "dir": dir, "fresh": fresh, "startRec": g.start_rec, "st": _copia(g.st), "seen": _copia(g.seen if not g.seen.is_empty() else {"att": {}, "def": {}}),
			"rep": _copia(g.rep if not g.rep.is_empty() else [{"k": "", "n": 0}, {"k": "", "n": 0}]), "adw": _copia(g.adw if not g.adw.is_empty() else {"k": "", "n": 0}), "obs": _copia(g.obs if not g.obs.is_empty() else {"u": 0, "d": 0, "n": 0}),
			"aiRec": _copia(g.ai_rec), "sch": _copia(g.sch), "opp": _copia(g.opp), "dmode": g.dmode.duplicate(),
			"my": sim.sq.map(func(p: GiocatoreSim) -> Dictionary: return {"f": p.full, "forma": p.s.duplicate(), "st": int(Js.arrotonda(p.st)), "m": _copia(p.m), "inj": p.inj if p.inj_new else 0}),
			"op": sim.t[1].map(func(q: GiocatoreSim) -> Dictionary: return {"ro": _indice(lista, q.ro), "st": int(Js.arrotonda(q.st)), "m": _copia(q.m)}),
			"ol": lista.map(func(o: Dictionary) -> int: return 100 if o.get("st") == null else int(Js.arrotonda(float(o["st"]))))}


static func _indice(lista: Array, o: Variant) -> int:
	for i in lista.size():
		if is_same(lista[i], o):
			return i
	return -1


## PWA: capturePointCheckpoint(). Alla partenza di ogni meta (i giocatori sono schierati) si fotografa lo stato: sospendendo a meta' azione si riparte da qui.
static func controlla_punto(sv: StatoCarriera, sim: MatchSim) -> void:
	var g: StatoPartita = sim.g
	if g.primi == null and g.mode == "ready" and (punto == null or int(punto["pno"]) != int(g.point_no)):
		punto = fotografia(sv, sim)


## PWA: suspensionState(). Quello che si salverebbe adesso, o null.
static func stato(sv: StatoCarriera, sim: MatchSim) -> Variant:
	var g: StatoPartita = sim.g
	if not g.in_match or g.drill != null or g.recorded:
		return null
	if g.primi != null:
		return punto
	if (g.mode == "play" or g.mode == "cine") and punto != null and int(punto["pno"]) == int(g.point_no):
		var s: Dictionary = (punto as Dictionary).duplicate()
		s["mom"] = g.mom_pt
		return s
	return fotografia(sv, sim)


## Anche le fotografie precedenti alla v2 devono avere i dati usati da riprendi.
static func completa(s: Dictionary) -> bool:
	for k in ["st", "seen", "obs", "aiRec", "sch", "opp"]:
		if not s.get(k) is Dictionary:
			return false
	for k in ["score", "dir", "dmode"]:
		if not s.get(k) is Array or s[k].size() != 2 or not s[k].all(_numero):
			return false
	for k in ["pno", "tg", "rec", "startRec"]:
		if not _numero(s.get(k)):
			return false
	if not s.get("half") is bool or not s.get("key") is String or (s["rec"] != 0 and s["rec"] != 1) or (s["startRec"] != 0 and s["startRec"] != 1):
		return false
	if not s.get("ol") is Array or s["ol"].size() < 2 or not s["ol"].all(_numero):
		return false
	for lato in ["my", "op"]:
		if not s.get(lato) is Array or s[lato].size() < 7:
			return false
		for p in s[lato]:
			if not p is Dictionary or not p.get("m") is Dictionary or not _numero(p.get("st")):
				return false
			if lato == "my" and not p.get("f") is String:
				return false
			if lato == "op" and (not _numero(p.get("ro")) or p["ro"] < -1 or p["ro"] >= s["ol"].size()):
				return false
	return true


static func _numero(v: Variant) -> bool:
	return v is int or (v is float and is_finite(v))


## PWA: suspOk(). C'e' una partita sospesa ed e' quella che si gioca adesso?
static func valida(sv: StatoCarriera) -> bool:
	var s: Variant = sv.d.get("susp")
	var m: Variant = GiroStagione.next_match(sv)
	return s is Dictionary and m != null and completa(s) and s.get("key") == "%s|%s" % [m["label"], m["name"]]


## PWA: suspendMatch(). Salva la sospensione nella carriera; false se adesso non si puo'.
static func sospendi(sv: StatoCarriera, sim: MatchSim) -> bool:
	var s: Variant = stato(sv, sim)
	if s == null:
		return false
	sv.d["susp"] = s
	punto = null
	return true


## PWA: autoSusp(). L'app va in secondo piano (o si chiude) durante una partita di carriera: la sospensione si salva da sola. Ritorna true se ha salvato.
static func salva_da_sola(sv: StatoCarriera, sim: MatchSim) -> bool:
	var g: StatoPartita = sim.g
	if g.mode == "banner" and maxf(g.score[0], g.score[1]) >= g.target:
		return false   # partita finita: la registra la fine partita
	var s: Variant = stato(sv, sim)
	if s == null:
		return false
	sv.d["susp"] = s
	return true


## PWA: resumeMatch(). Dopo `PartitaCarriera.avvia(..., true)` si rimette lo stato salvato. false se la sospensione non vale piu' (e la toglie).
static func riprendi(sv: StatoCarriera, sim: MatchSim) -> bool:
	if not valida(sv):
		sv.d["susp"] = null
		return false
	var s: Dictionary = sv.d["susp"]
	var g: StatoPartita = sim.g
	g.tmo = (s["tmo"] as Array).duplicate() if s.get("tmo") is Array else [0, 0]   # il timeout gia' usato resta usato
	g.mom_pt = float(s.get("mom", 0))
	g.ath = _copia(s["ath"]) if s.get("ath") != null else [{}, {}]
	g.target = float(Durata.len_salvata(int(s["tg"])))   # la partita sospesa finisce al punteggio con cui era cominciata, anche se nel frattempo hai cambiato la durata
	g.score = (s["score"] as Array).duplicate()
	g.point_no = float(s["pno"])
	g.half_done = bool(s["half"])
	g.start_rec = float(s["startRec"])
	g.next_rec = float(s["rec"])
	g.dir = (s["dir"] as Array).duplicate()
	g.st = _copia(s["st"])
	g.seen = _copia(s["seen"])
	g.rep = _copia(s["rep"]) if s.get("rep") != null else [{"k": "", "n": 0}, {"k": "", "n": 0}]
	g.adw = _copia(s["adw"]) if s.get("adw") != null else {"k": "", "n": 0}
	g.obs = _copia(s["obs"])
	g.ai_rec = _copia(s["aiRec"])
	g.sch = _copia(s["sch"])
	g.pt_log = _copia(s.get("punti", []))
	g.sch_r = _copia(s.get("attacco", {}))
	g.def_r = _copia(s.get("difesa", {}))
	if s.get("linee") is Dictionary:
		g.lines = _copia(s["linee"])
	for k in (s["opp"] as Dictionary):
		g.opp[k] = (s["opp"] as Dictionary)[k]
	g.dmode = (s["dmode"] as Array).duplicate()
	for i in s["my"].size():
		var x: Dictionary = s["my"][i]
		var p: GiocatoreSim = sim.sq[i] if i < sim.sq.size() and sim.sq[i].full == x["f"] else _per_nome(sim, str(x["f"]))
		if p == null:
			continue
		if x.get("forma") is Dictionary:
			p.s = x["forma"].duplicate()
		p.st = float(x["st"])
		p.m = _copia(x["m"])
		if Js.vero(x.get("inj")) and not Js.vero(p.inj):
			p.inj = float(x["inj"])
		if Js.vero(x.get("inj")):
			p.inj_new = true
	var lista: Array = sim.opp["list"]
	var ol: Array = s["ol"]
	for i in ol.size():
		if i < lista.size():
			lista[i]["st"] = float(ol[i])
	var op: Array = s["op"]
	for i in op.size():
		if i >= sim.t[1].size():
			continue
		var q: GiocatoreSim = sim.t[1][i]
		var ix: int = int(op[i]["ro"])
		var o: Variant = lista[ix] if (ix >= 0 and ix < lista.size()) else null
		if o != null and not is_same(q.ro, o):
			sim.rose.load_opp(q, o, true)
		q.st = float(op[i]["st"])
		q.m = _copia(op[i]["m"])
	g.injured = []
	if Js.vero(s.get("fresh")):   # meta nuova: riposo tra le mete, come sempre (gli schemi dell'avversario restano quelli salvati)
		var o2: Dictionary = g.opp.duplicate()
		sim.schier.start_point(int(s["rec"]))
		for k in o2:
			g.opp[k] = o2[k]
	else:   # meta interrotta: si rigioca da capo, senza recupero
		sim.schier.use_lines(int(s["rec"]))
		if s.get("campo") is Array and s["campo"].size() == 7:
			sim.rose.set_lineup(Js.interi(s["campo"]))
		sim.schier.place_teams(int(s["rec"]))
	punto = fotografia(sv, sim)
	sv.d["susp"] = null
	return true


static func _per_nome(sim: MatchSim, nome: String) -> GiocatoreSim:
	for p in sim.sq:
		if p.full == nome:
			return p
	return null
