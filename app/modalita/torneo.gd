class_name Torneo
extends RefCounted
## Il torneo personalizzato: eliminazione diretta a 4, 8 o 16 squadre vere scelte da te. PWA: 40-modalita/03-torneo.js. Le tue partite le giochi (o le simuli), le altre si simulano con
## PartiteSimulate. Il tabellone si salva con il servizio Salvataggi in user://salvataggi/torneo.json. Le squadre sono quelle di tutti i campionati.
## Il caso del sorteggio e delle partite simulate e' quello dell'interfaccia (un Rng a parte), non quello della simulazione di gioco.

const PERCORSO: String = "user://salvataggi/torneo.json"
const SALVATAGGIO_V: int = 1
const DIMENSIONI: Array = [4, 8, 16]

## Il torneo in corso: {team, size, d, len, rounds: [[club...]], res: [[[a, b]...]], st: play, won o out, champ}; vuoto = nessuno.
static var attuale: Dictionary = {}
static var percorso: String = PERCORSO
## Il messaggio dell'ultima partita registrata (lo mostra il tabellone).
static var messaggio: String = ""
static var errore_salvataggio: Error = OK


static func nome_turno(n: int) -> String:
	return "Ottavi di finale" if n >= 16 else ("Quarti di finale" if n >= 8 else ("Semifinale" if n >= 4 else "Finale"))


## Tutti i club di tutti i campionati (PWA: LEAGUES[].clubs()).
static func club() -> Array:
	var out: Array = []
	for lk in SchermataPartitaVeloce.tutte_leghe():
		out.append_array(SchermataPartitaVeloce.club(lk))
	return out


## PWA: qGrp(n). La serie o il livello di un club.
static func serie_di(nome: String) -> String:
	return SchermataPartitaVeloce.gruppo_di(nome)


## PWA: qPower(n) senza arrotondamento (serve ai conti del torneo).
static func forza(nome: String) -> float:
	return SchermataPartitaVeloce.forza_vera(nome)


## PWA: catalogClubs({division, league, group, search}). I club che passano i filtri della creazione ("" = tutti).
static func catalogo(divisione: String = "", lega: String = "", gruppo: String = "", cerca: String = "") -> Array:
	var cercato: String = IdentitaClub.chiave(cerca)
	var out: Array = []
	for lk in SchermataPartitaVeloce.tutte_leghe():
		if (lega != "" and lk != lega) or (divisione != "" and SchermataPartitaVeloce.divisione(lk) != divisione):
			continue
		for n in SchermataPartitaVeloce.club(lk, gruppo):
			if cercato == "" or IdentitaClub.chiave(n).contains(cercato):
				out.append(n)
	return out


## PWA: tnPools(team, kind). Da dove arrivano le avversarie, in ordine: [[club, etichetta], ...]. kind: «lg» il campionato, «grp» la serie, «all» tutta la divisione.
## Le squadre femminili giocano solo tra loro, e cosi' quelle Mixed.
static func gruppi(team: String, tipo: String) -> Array:
	var lk: String = SchermataPartitaVeloce.lega_di(team)
	var campionato: Array = SchermataPartitaVeloce.club(lk).filter(func(n: String) -> bool: return n != team)
	var divisione: Array = catalogo(SchermataPartitaVeloce.divisione(lk)).filter(func(n: String) -> bool: return n != team)
	if tipo == "all":
		return [[divisione, "della divisione"]]
	var altri: Array = [divisione.filter(func(n: String) -> bool: return not campionato.has(n)), "di altri campionati"]
	if tipo == "lg":
		return [[campionato, "del campionato"], altri]
	var serie: Array = campionato.filter(func(n: String) -> bool: return serie_di(n) == serie_di(team))
	return [[serie, "della serie"], [campionato.filter(func(n: String) -> bool: return not serie.has(n)), "di altre serie"], altri]


static func _mescola(rng: Rng, a: Array) -> Array:
	var v: Array = a.duplicate()
	for i in range(v.size() - 1, 0, -1):
		var j: int = int(rng.prossimo() * (i + 1))
		var t: Variant = v[i]
		v[i] = v[j]
		v[j] = t
	return v


## PWA: tnCreate().
static func crea(rng: Rng, team: String, dimensione: int, tipo: String, d: int, lunghezza: int) -> void:
	var pool: Array = []
	for g in gruppi(team, tipo):
		pool.append_array(_mescola(rng, g[0]))
	var primo: Array = [team] + pool.slice(0, dimensione - 1)
	attuale = {"team": team, "size": dimensione, "d": d, "len": Durata.len_ok(lunghezza), "rounds": [_mescola(rng, primo)], "res": [], "st": "play", "champ": ""}
	salva()


static func turno_corrente() -> Array:
	return attuale["rounds"][attuale["rounds"].size() - 1]


## PWA: tnOpp(). L'avversario del tuo prossimo turno.
static func avversario() -> String:
	var t: Array = turno_corrente()
	var i: int = t.find(attuale["team"])
	return "" if i < 0 else str(t[i ^ 1])


## PWA: tnSimRound(t, su, so). Il risultato di un turno: la tua partita e' quella giocata (su/so < 0: simulata), le altre si simulano. Ritorna chi passa.
static func _simula_turno(rng: Rng, t: Array, su: int = -1, so: int = -1) -> Array:
	var res: Array = []
	var prossimi: Array = []
	for i in range(0, t.size(), 2):
		var a: String = t[i]
		var b: String = t[i + 1]
		var sa: int
		var sb: int
		if su >= 0 and a == attuale["team"]:
			sa = su
			sb = so
		elif su >= 0 and b == attuale["team"]:
			sa = so
			sb = su
		else:
			var r: Dictionary = PartiteSimulate.sim_match(rng, forza(a), forza(b), 0, int(attuale["len"]))
			sa = r["a"]
			sb = r["b"]
		res.append([sa, sb])
		prossimi.append(a if sa > sb else b)
	attuale["res"].append(res)
	return prossimi


## PWA: tnRecord(win, su, so). Registra la tua partita (giocata o simulata) e fa avanzare il torneo; ritorna il messaggio.
static func registra(rng: Rng, vinta: bool, su: int, so: int, salva_subito: bool = true) -> String:
	var t: Array = turno_corrente()
	var prossimi: Array = _simula_turno(rng, t, su, so)
	var msg: String
	if not vinta:
		attuale["st"] = "out"
		msg = "Eliminati: %s persa." % nome_turno(t.size()).to_lower()
		while prossimi.size() > 1:
			attuale["rounds"].append(prossimi)
			prossimi = _simula_turno(rng, prossimi)
		attuale["champ"] = prossimi[0]
		msg += " Il torneo va a %s." % attuale["champ"]
	elif prossimi.size() == 1:
		attuale["st"] = "won"
		attuale["champ"] = attuale["team"]
		msg = "Avete vinto il torneo!"
	else:
		attuale["rounds"].append(prossimi)
		msg = "Si avanza: %s contro %s." % [nome_turno(prossimi.size()).to_lower(), avversario()]
	messaggio = msg
	if salva_subito:
		salva()
	return msg


## PWA: startTourn(true). Simula la tua partita invece di giocarla; ritorna {vinta, su, so, messaggio}.
static func simula_la_tua(rng: Rng) -> Dictionary:
	var a: String = attuale["team"]
	var b: String = avversario()
	var d: int = clampi(int(attuale["d"]), 0, 3)
	var r: Dictionary = PartiteSimulate.sim_match(rng, forza(a), forza(b) + float(Punto.DIFF_PLUS[d]), d, int(attuale["len"]))
	var vinta: bool = r["a"] > r["b"]
	return {"vinta": vinta, "su": r["a"], "so": r["b"], "messaggio": registra(rng, vinta, r["a"], r["b"]), "contro": b}


static func salva() -> Error:
	if attuale.is_empty():
		return nuovo()
	errore_salvataggio = Salvataggi.scrivi("torneo", percorso, attuale, SALVATAGGIO_V)
	return errore_salvataggio


## Rilegge il torneo; un file con club che non esistono piu' si scarta (come tnOk).
static func carica() -> Error:
	if errore_salvataggio != OK:
		return errore_salvataggio
	var letto: Dictionary = Salvataggi.leggi("torneo", percorso, SALVATAGGIO_V)
	if not letto["ok"] or not (letto["contenuto"] is Dictionary):
		if Salvataggi.esiste(percorso):
			return ERR_FILE_CANT_READ
		attuale = {}
		return OK
	var d: Dictionary = Salvataggi.interi(letto["contenuto"])
	var noti: Array = club()
	attuale = {}
	if not (d.get("rounds") is Array) or not noti.has(str(d.get("team", ""))):
		return ERR_INVALID_DATA
	for r in d["rounds"]:
		for n in r:
			if not noti.has(str(n)):
				return ERR_INVALID_DATA
	d["size"] = int(d.get("size", 8))
	d["d"] = int(d.get("d", 0))
	d["len"] = Durata.len_salvata(int(d.get("len", Campo.MATCH_TARGET)))
	var res: Array = []
	for r in d.get("res", []):
		var rr: Array = []
		for x in r:
			rr.append([int(x[0]), int(x[1])])
		res.append(rr)
	d["res"] = res
	attuale = d
	if letto["avviso"] != "":
		messaggio = letto["avviso"]
	return OK


static func nuovo() -> Error:
	var e: Error = Salvataggi.elimina(percorso)
	if e == OK:
		attuale = {}
		errore_salvataggio = OK
	return e
