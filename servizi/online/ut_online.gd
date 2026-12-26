class_name UtOnline
extends RefCounted
## Real player e Superpoteri online (PWA: 40-modalita/04-ut-online.js, funzioni uo*). Partite a distanza contro le squadre di altri giocatori, senza che siano online insieme: ognuno carica la propria squadra
## (7 in attacco e 7 in difesa e le migliori 7 riserve) su Firebase; «Inizia partita» sceglie la squadra di un giocatore con punti Elo vicini ai tuoi e la fa giocare all'IA. I punti cambiano solo a chi gioca (regole in
## `ClassificaUt`) e finiscono nella classifica online. I Superpoteri giocano come Real player ma con un profilo, una classifica e squadre loro: radice «uh» invece di «ut» nel database.
## Il profilo (id anonimo di Firebase, nome, punti, partite, token di rinnovo) sta in un file; `dirty` = risultato non ancora inviato: e' la coda senza rete, riparte alla prossima occasione.
## Le chiamate di rete si fanno con `await` e ritornano un esito {ok, ...}; un errore porta con se' l'esito di Firebase (`e`), che `messaggio_errore` trasforma in una frase per il giocatore.
## Il badge del mese chiuso passa dal gancio `dai_badge` (Riconoscimenti: arrivano con la carriera completa); senza, la stagione si chiude lo stesso.

## I motivi di una segnalazione (come nelle regole di Firebase) e la forma di un id valido.
const MOTIVI_SEGNALAZIONE: PackedStringArray = ["o", "i", "a"]
static var _ID_VALIDO: RegEx = RegEx.create_from_string("^[a-zA-Z0-9_-]{1,128}$")

const KEY_REAL: String = ArchivioUt.PROFILO
const KEY_EROI: String = ArchivioUt.PROFILO_EROI
const KEY_OBIETTIVI: String = ArchivioUt.OBIETTIVI
const KEY_SERVIZIO: String = "ut_accesso_servizio"
const VERSIONE: int = 1

var fb: Firebase = Firebase.new()
var hm: bool = false
## Il profilo della modalita' (vuoto = non ha ancora scelto il nome).
var p: Dictionary = {}
var msg: String = ""
var opp: Variant = null   # l'avversario della partita in corso: {id, n, p, pw, ...}
var on: bool = false   # una partita online e' in corso
var busy: bool = false
var flush: bool = false
var tried: int = 0
var meta: Variant = null   # la stagione aperta a mano dall'amministratore (ut/meta): {s, p, at}
var meta_t: int = 0
var no_season: bool = false   # database senza le regole delle stagioni: spente per la sessione
var s_key: String = ""
## Gancio: (badge, stagione, nome) -> true se il badge e' nuovo. Lo imposta chi ha i Riconoscimenti.
var dai_badge: Callable = Callable()
var cartella: String = Salvataggi.CARTELLA
var errore_salvataggio: Error = OK
var _obiettivi_finali: Dictionary = {}
var _versione_profilo: int = 0
var _in_corso: bool = false
signal _finita
signal _meta_pronta(esito: Dictionary)
var _legge_meta: bool = false


# ---------------------------------------------------------------- profilo

func modo() -> String:
	return "Superpoteri" if hm else "Sfide online"


func radice() -> String:
	return "uh" if hm else "ut"


func _chiave(per_eroi: bool) -> String:
	return KEY_EROI if per_eroi else KEY_REAL


func _percorso(chiave: String) -> String:
	return cartella + chiave + ".json"


func ora() -> int:
	return int(fb.ora.call())


## PWA: uoReadP(k). Il profilo dal file, controllato: valori nei limiti, stagione valida. Vuoto se manca o e' rovinato.
static func leggi_profilo(o: Variant) -> Dictionary:
	if not (o is Dictionary) or str(o.get("id", "")) == "":
		return {}
	var prev: Variant = o.get("prev")
	var pr: Variant = null
	if prev is Dictionary and ClassificaUt.uto_season_ok(prev.get("s")):
		pr = {"s": prev["s"], "p": int(prev.get("p", 0)), "g": int(prev.get("g", 0)), "w": int(prev.get("w", 0)), "rank": int(prev.get("rank", 0)), "done": Js.vero(prev.get("done"))}
	var p0: int = clampi(int(o.get("p", 0)), 0, ClassificaUt.UTO_MAXP)
	return {"id": str(o["id"]), "name": ClassificaUt.uto_name(o.get("name")), "p": p0, "w": int(o.get("w", 0)), "l": int(o.get("l", 0)), "g": int(o.get("g", 0)), "rt": str(o.get("rt", "")),
			"dirty": Js.vero(o.get("dirty")), "fresh": Js.vero(o.get("fresh")), "last": str(o.get("last", "")), "op": int(o["op"]) if (o.get("op") is int or o.get("op") is float) else null,
			"s": o["s"] if ClassificaUt.uto_season_ok(o.get("s")) else "", "sw": int(o.get("sw", 0)), "sl": int(o.get("sl", 0)), "sg": int(o.get("sg", 0)), "b": maxi(int(o.get("b", 0)), p0),
			"pw": int(o.get("pw", 0)), "prev": pr}


func _leggi(per_eroi: bool) -> Dictionary:
	var r: Dictionary = Salvataggi.leggi(_chiave(per_eroi), _percorso(_chiave(per_eroi)), VERSIONE)
	if not r["ok"]:
		return {}
	var profilo: Dictionary = leggi_profilo(r["contenuto"])
	if not profilo.is_empty() and r["origine"] != "principale":
		# La copia può essere il profilo scritto all'inizio di una partita già finita.
		profilo["op"] = null
		msg = r["avviso"]
	return profilo


## PWA: uoSaveP().
func salva_profilo() -> Error:
	if p.is_empty():
		return ERR_UNCONFIGURED
	errore_salvataggio = Salvataggi.scrivi(_chiave(hm), _percorso(_chiave(hm)), p, VERSIONE)
	return errore_salvataggio


## PWA: uoNewP(id,name,rt).
func nuovo_profilo(id: String, nome: String, rt: String) -> Dictionary:
	return {"id": id, "name": nome, "p": ClassificaUt.UTO_START, "w": 0, "l": 0, "g": 0, "rt": rt, "dirty": false, "fresh": true, "last": "", "op": null, "s": "" if hm else ClassificaUt.uto_season(ora()),
			"sw": 0, "sl": 0, "sg": 0, "b": ClassificaUt.UTO_START, "pw": 0, "prev": null}


## PWA: uoUseP(). Il profilo della modalita' (dopo `UtApp.usa`). Il nome e l'accesso anonimo sono gli stessi nelle due: chi ha gia' scelto il nome in una lo ritrova nell'altra, con i punti che ripartono da quelli iniziali.
func usa_profilo(per_eroi: bool) -> Error:
	if errore_salvataggio != OK and not p.is_empty() and salva_profilo() != OK:
		return errore_salvataggio
	var e: Error = ArchivioUt.recupera_risultato(cartella)
	if e != OK:
		return e
	var nuovo: Dictionary = _leggi(per_eroi)
	if nuovo.is_empty() and Salvataggi.esiste(_percorso(_chiave(per_eroi))):
		return ERR_FILE_CANT_READ
	var altro: Dictionary = {}
	if nuovo.is_empty():
		altro = _leggi(not per_eroi)
		if altro.is_empty() and Salvataggi.esiste(_percorso(_chiave(not per_eroi))):
			return ERR_FILE_CANT_READ
	hm = per_eroi
	_versione_profilo += 1
	fb.dimentica_accesso()
	p = nuovo
	errore_salvataggio = OK
	if not altro.is_empty():
		p = nuovo_profilo(altro["id"], altro["name"], altro["rt"])
		return salva_profilo()
	return OK


## Solo app: l'accesso online di questo dispositivo non vale piu' (vedi `Firebase.accesso_perso`) e il giocatore sceglie di scollegare il profilo. Si cancellano i file del profilo online
## (di Sfide online e dei Superpoteri: condividono lo stesso accesso, e uno rigenererebbe l'altro con lo stesso token morto); la collezione di carte e la Carriera non si toccano.
## Ritorna OK o l'errore del primo file che non si e' potuto togliere.
func scollega_profilo() -> Error:
	_versione_profilo += 1
	fb.dimentica_accesso()
	var esito: Error = OK
	for eroi: bool in [true, false]:
		var f: String = _percorso(_chiave(eroi))
		if Salvataggi.esiste(f):
			var e: Error = Salvataggi.elimina(f)
			if e != OK:
				esito = e
	p = {}
	opp = null
	s_key = ""
	msg = ""
	errore_salvataggio = OK
	return esito


## PWA: premiProfile(). Il profilo che riceve i premi: quello di Sfide online o, se manca, quello dei Superpoteri ({} = nessuno).
func profilo_per_premi() -> Dictionary:
	var primo: Dictionary = _leggi(false)
	return primo if not primo.is_empty() else _leggi(true)


## PWA: premiSync(), la lettura di `ut/gifts/<id>` (la legge solo il giocatore a cui sono dati: serve il suo accesso). {ok, dati}
func leggi_premi(profilo: Dictionary) -> Dictionary:
	var e: Dictionary = await fb.chiama("GET", "ut/gifts/" + str(profilo["id"]).uri_encode(), null, "", str(profilo.get("rt", "")))
	if e.get("rt_nuovo", "") != "" and p.get("id") == profilo["id"]:
		p["rt"] = e["rt_nuovo"]
		salva_profilo()
	return e


## Le stagioni sono solo di Sfide online.
func stagioni_attive() -> bool:
	return not hm and not no_season


func senza_rete() -> bool:
	return not fb.trasporto.in_linea()


func configurato() -> bool:
	return fb.configurato()


## PWA: uoNode(pw). Il nodo del giocatore nel database.
func nodo(pw: int) -> Dictionary:
	var n: Dictionary = {"n": p["name"], "p": p["p"], "w": p["w"], "l": p["l"], "g": p["g"], "pw": pw, "u": ora()}
	if stagioni_attive() and str(p["s"]) != "":
		n["s"] = p["s"]
	return n


## PWA: uoRow(id,v). Una riga della classifica o un candidato: il dato arriva da internet, quindi si controlla.
static func riga(id: String, v: Variant) -> Variant:
	if not (v is Dictionary):
		return null
	var pp: Variant = ClassificaUt._numero(v.get("p"))
	var pw: Variant = ClassificaUt._numero(v.get("pw"))
	if pp == null or pw == null or float(pw) <= 0.0:
		return null
	var n: String = ClassificaUt.uto_name(v.get("n"))
	return {"id": id, "n": n if n != "" else "Giocatore", "p": clampi(int(Js.arrotonda(pp)), 0, ClassificaUt.UTO_MAXP), "pw": int(Js.arrotonda(pw)), "w": int(v.get("w", 0)), "l": int(v.get("l", 0)), "g": int(v.get("g", 0))}


## PWA: uoRows(j).
static func righe(j: Variant) -> Array:
	var out: Array = []
	if j is Dictionary:
		for id in j:
			var r: Variant = riga(str(id), j[id])
			if r != null:
				out.append(r)
	return out


func _credenziale() -> String:
	for profilo: Dictionary in [p, _leggi(hm), _leggi(not hm)]:
		if profilo.get("rt", "") != "":
			return profilo["rt"]
	return _rt_servizio()


func _db(metodo: String, percorso: String, corpo: Variant = null, q: String = "") -> Dictionary:
	var rt: String = str(p.get("rt", ""))
	if rt == "":
		rt = _credenziale()
	var versione := _versione_profilo
	var e: Dictionary = await fb.chiama(metodo, percorso, corpo, q, rt)
	if e.get("rt_nuovo", "") != "" and versione == _versione_profilo:
		_aggiorna_token(rt, e["rt_nuovo"])
	return e


func _aggiorna_token(rt: String, nuovo: String) -> void:
	if rt == _rt_servizio():
		_salva_rt_servizio(nuovo)
	for eroi: bool in [false, true]:
		var attivo := eroi == hm and not p.is_empty()
		var profilo := p if attivo else _leggi(eroi)
		if profilo.get("rt") == rt:
			profilo["rt"] = nuovo
			if attivo:
				salva_profilo()
			else:
				Salvataggi.scrivi(_chiave(eroi), _percorso(_chiave(eroi)), profilo, VERSIONE)


func sessione_admin(codice: String) -> Dictionary:
	var rt := _credenziale()
	var t := await fb.token(rt)
	if not t["ok"]:
		return t
	if t["rt_nuovo"] != "":
		_aggiorna_token(rt, t["rt_nuovo"])
	var valore: Variant = {"k": codice, "at": {".sv": "timestamp"}} if codice != "" else null
	return await scrivi_db("PATCH", "ut", {"sessions/" + fb.uid: valore})


## Il token di rinnovo dell'accesso di servizio di questo dispositivo ("" = non c'e'). Serve solo all'amministratore quando non ha scelto un nome in Sfide online.
func _rt_servizio() -> String:
	var r: Dictionary = Salvataggi.leggi(KEY_SERVIZIO, _percorso(KEY_SERVIZIO), VERSIONE)
	return str(r["contenuto"].get("rt", "")) if (r["ok"] and r["contenuto"] is Dictionary) else ""


func _salva_rt_servizio(rt: String) -> void:
	Salvataggi.scrivi(KEY_SERVIZIO, _percorso(KEY_SERVIZIO), {"rt": rt}, VERSIONE)


## Fa in modo che le scritture dell'amministratore abbiano un accesso anche senza profilo online: se non c'e' un accesso (del profilo o di servizio) ne crea uno anonimo, una volta sola per dispositivo. {ok, e?}
func assicura_accesso() -> Dictionary:
	if (not p.is_empty() and str(p.get("rt", "")) != "") or str(_leggi(false).get("rt", "")) != "" or str(_leggi(true).get("rt", "")) != "" or _rt_servizio() != "":
		return {"ok": true}
	var a: Dictionary = await fb.sign_up()
	if not a["ok"]:
		return a
	_salva_rt_servizio(str(a["rt"]))
	return {"ok": true}


## PWA: uoWrite(task). Le scritture una alla volta, nell'ordine in cui arrivano.
func _scrivi(compito: Callable) -> Variant:
	while _in_corso:
		await _finita
	_in_corso = true
	var r: Variant = await compito.call()
	_in_corso = false
	_finita.emit()
	return r


# ---------------------------------------------------------------- squadra e avversario

## PWA: uoSync(). Carica la tua squadra e i tuoi punti (se un risultato non e' ancora partito, parte adesso). {ok, pk} (pk = null se non c'e' il profilo o i 7 in attacco e 7 in difesa).
func sincronizza(ut: Dictionary) -> Dictionary:
	if errore_salvataggio != OK:
		return {"ok": false, "e": {"locale": true}}
	if p.is_empty() or not UltimateTeam.completa(ut):
		return {"ok": true, "pk": null}
	if hm:
		EroiUt.ut_hero_fix(ut)
	var profilo: Dictionary = p
	var v: int = _versione_profilo
	var col: Array = SostituzioniAtleti.collezione(ut["col"]).map(func(c: Dictionary) -> Dictionary: return EquipaggiamentoUt.eq_apply(c, ut["eq"]))   # online la squadra va con l'equipaggiamento che indossi: e' quella che gli altri affrontano
	var pk: Dictionary = ClassificaUt.uto_pack(col, ut["sel"], ut["hc"] if hm else null, UltimateTeam.difesa(ut))
	var radice_: String = radice()
	return await _scrivi(func() -> Dictionary:
		if v != _versione_profilo:
			return {"ok": true, "pk": null}
		var g: int = int(profilo["g"])
		var e: Dictionary
		if profilo["fresh"]:
			var n: Dictionary = nodo(int(pk["pw"]))
			e = await _db("PUT", "%s/players/%s" % [radice_, profilo["id"]], n)
			if not e["ok"]:
				if not Firebase.negato(e) or not n.has("s"):
					return {"ok": false, "e": e}
				no_season = true   # database senza le regole delle stagioni: si entra nel mese piu' avanti
				profilo["s"] = ""
				e = await _db("PUT", "%s/players/%s" % [radice_, profilo["id"]], nodo(int(pk["pw"])))
				if not e["ok"]:
					return {"ok": false, "e": e}
			profilo["fresh"] = false
		else:
			var patch: Dictionary = {"n": profilo["name"], "pw": pk["pw"], "u": ora()}
			if profilo["dirty"]:
				patch["p"] = profilo["p"]
				patch["w"] = profilo["w"]
				patch["l"] = profilo["l"]
				patch["g"] = g
			e = await _db("PATCH", "%s/players/%s" % [radice_, profilo["id"]], patch)
			if not e["ok"]:
				return {"ok": false, "e": e}
		if int(profilo["g"]) == g:
			profilo["dirty"] = false
		profilo["pw"] = pk["pw"]
		if v == _versione_profilo:
			if salva_profilo() != OK:
				return {"ok": false, "e": {"locale": true}}
			var s: Dictionary = await _stagione_sync(profilo)
			if not s["ok"]:
				return s
		if v == _versione_profilo:
			e = await _db("PUT", "%s/teams/%s" % [radice_, profilo["id"]], {"m": pk["m"]})
			if not e["ok"] and Firebase.negato(e):
				# Compatibilità con i server precedenti alle due linee.
				var vecchia: Array = pk.m.duplicate(true)
				for carta in vecchia:
					carta.erase("dif")
				e = await _db("PUT", "%s/teams/%s" % [radice_, profilo["id"]], {"m": vecchia})
			if not e["ok"]:
				return {"ok": false, "e": e}
		return {"ok": true, "pk": pk})


## Solo app (docs/GOOGLE-PLAY.md): segnala a chi gestisce il gioco il nome di un altro giocatore. `motivo`: «o» offensivo, «i» finge di essere altri o il gioco, «a» altro.
## Una sola segnalazione per giocatore: la seconda il server la rifiuta e qui diventa {ok: true, gia: true}. Si legge solo da chi gestisce (regole di Firebase: `ut/reports`).
func segnala(id: String, nome: String, motivo: String) -> Dictionary:
	if p.is_empty() or id == "" or id == str(p["id"]) or not MOTIVI_SEGNALAZIONE.has(motivo) or not _ID_VALIDO.search(id):
		return {"ok": false, "e": {"locale": true}}
	var nome_ripulito: String = ClassificaUt.uto_name(nome, 20)
	var e: Dictionary = await _db("PUT", "ut/reports/%s/%s" % [str(p["id"]).uri_encode(), id.uri_encode()], {"n": nome_ripulito if nome_ripulito != "" else "?", "r": motivo, "at": {".sv": "timestamp"}})
	if not e["ok"] and Firebase.negato(e) and not Firebase.accesso_perso(e):
		return {"ok": true, "gia": true}
	return {"ok": e["ok"], "gia": false, "e": e}


## PWA: uoFindOpp(current). Cerca l'avversario: prima chi ha punti vicini, poi la finestra si allarga; infine il piu' vicino tra gli ultimi arrivati. `corrente`: false se la ricerca e' stata annullata. {ok, opp} (opp = null: nessuno).
func trova_avversario(corrente: Callable, rng: Rng) -> Dictionary:
	var root: String = radice()
	var visti: Dictionary = {}
	var profilo: Dictionary = p
	for w in ClassificaUt.UTO_WIN:
		var e: Dictionary = await _db("GET", root + "/players", null, "orderBy=%%22p%%22&startAt=%d&endAt=%d&limitToFirst=40" % [maxi(0, int(profilo["p"]) - int(w)), int(profilo["p"]) + int(w)])
		if not e["ok"]:
			return {"ok": false, "e": e}
		for r in righe(e["dati"]):
			visti[r["id"]] = r
		if not corrente.call():
			return {"ok": true, "opp": null}
		var o: Variant = ClassificaUt.uto_pick_opp(GiocatoriNascosti.senza(visti.values()), profilo["id"], int(profilo["p"]), str(profilo["last"]), rng, str(profilo["name"]))
		if o != null:
			return {"ok": true, "opp": o}
	var e2: Dictionary = await _db("GET", root + "/players", null, "orderBy=%22p%22&limitToLast=40")   # nessuno vicino: il piu' vicino tra gli ultimi arrivati in classifica
	if not e2["ok"]:
		return {"ok": false, "e": e2}
	for r in righe(e2["dati"]):
		visti[r["id"]] = r
	if not corrente.call():
		return {"ok": true, "opp": null}
	return {"ok": true, "opp": ClassificaUt.uto_pick_opp(GiocatoriNascosti.senza(visti.values()), profilo["id"], int(profilo["p"]), str(profilo["last"]), rng, str(profilo["name"]))}


## PWA: la parte di uoStart che scarica la squadra dell'avversario. {ok, ros} (ros = null: squadra non valida).
func scarica_squadra(o: Dictionary) -> Dictionary:
	var e: Dictionary = await _db("GET", "%s/teams/%s" % [radice(), o["id"]])
	if not e["ok"]:
		return {"ok": false, "e": e}
	var tm: Variant = e["dati"]
	return {"ok": true, "ros": SostituzioniAtleti.ospiti(ClassificaUt.uto_unpack(tm.get("m"), o["id"]), radice(), str(o["id"])) if tm is Dictionary else null}


## PWA: uoPush(). Invio del risultato in sospeso (in secondo piano: se fallisce resta da inviare e riparte alla prossima occasione).
func invia_in_sospeso() -> void:
	if errore_salvataggio != OK or p.is_empty() or not p["dirty"] or p["fresh"] or flush or senza_rete() or not configurato():
		return
	flush = true
	tried = ora()
	var profilo: Dictionary = p
	var v: int = _versione_profilo
	var root: String = radice()
	await _scrivi(func() -> Variant:
		if v != _versione_profilo or not profilo["dirty"]:
			return null
		var g: int = int(profilo["g"])
		var e: Dictionary = await _db("PATCH", "%s/players/%s" % [root, profilo["id"]], {"p": profilo["p"], "w": profilo["w"], "l": profilo["l"], "g": g, "u": ora()})
		if not e["ok"]:
			return null
		if int(profilo["g"]) == g:
			profilo["dirty"] = false
		if v == _versione_profilo:
			if salva_profilo() != OK:
				profilo["dirty"] = true
			elif not profilo["dirty"]:
				await _stagione_sync(profilo)
		return null)
	flush = false


# ---------------------------------------------------------------- stagioni mensili (solo Sfide online)

## PWA: uoSeasonMeta(force). La stagione aperta a mano dall'amministratore (ut/meta), riletta al massimo ogni 30 secondi; null se non c'e' o non si legge. {ok, meta}.
func stagione_meta(forza: bool = false) -> Dictionary:
	if not forza and ora() - meta_t < 30000:
		return {"ok": true, "meta": meta}
	# Le richieste ordinarie simultanee condividono la risposta. Una
	# lettura forzata dopo una scrittura deve invece vedere il nuovo stato.
	while _legge_meta:
		var esito: Dictionary = await _meta_pronta
		if not forza:
			return esito
	_legge_meta = true
	var risultato: Dictionary = await _leggi_meta()
	_legge_meta = false
	_meta_pronta.emit(risultato)
	return risultato


func _leggi_meta() -> Dictionary:
	var e: Dictionary = await _db("GET", "ut/meta")
	if e["ok"]:
		var m: Variant = e["dati"]
		var at: Variant = ClassificaUt._numero(m.get("at")) if m is Dictionary else null
		meta = {"s": m["s"], "p": m["p"] if ClassificaUt.uto_season_ok(m.get("p")) else "", "at": int(at) if at != null else 0} if (m is Dictionary and ClassificaUt.uto_season_ok(m.get("s"))) else null
	elif Firebase.negato(e):
		meta = null
	else:
		return {"ok": false, "e": e}
	meta_t = ora()
	return {"ok": true, "meta": meta}


## PWA: uoSeasonCur(). La stagione in corso.
func stagione_corrente() -> String:
	return ClassificaUt.uto_season_now(ora(), meta["s"] if meta != null else null)


## Solo nei percorsi RTDB. Il valore della stagione resta invariato nei profili e nei salvataggi.
static func _chiave_stagione(sid: String) -> String:
	return sid.replace(".", "_")


## PWA: uoSeasonSync(p). Cambio di mese: prima i punti ripartono (le regole controllano il conto), poi la riga della classifica del mese, poi il badge del mese chiuso. Si chiama dentro `_scrivi`.
func _stagione_sync(profilo: Dictionary) -> Dictionary:
	if not stagioni_attive() or profilo["fresh"] or profilo["dirty"] or not is_same(p, profilo):
		return {"ok": true}
	var root: String = radice()
	var m: Dictionary = await stagione_meta()
	if not m["ok"]:
		return _stagioni_errore(m)
	var cur: String = stagione_corrente()
	if not is_same(p, profilo) or profilo["dirty"]:
		return {"ok": true}
	if profilo["s"] != cur:
		var np: int = ClassificaUt.uto_season_start(int(profilo["p"])) if str(profilo["s"]) != "" else int(profilo["p"])   # senza stagione (profili di prima): si entra nel mese con i punti che si hanno
		var patch: Dictionary = {"s": cur, "p": np, "u": ora()} if str(profilo["s"]) != "" else {"s": cur, "u": ora()}
		var e: Dictionary = await _db("PATCH", "%s/players/%s" % [root, profilo["id"]], patch)
		if not e["ok"]:
			return _stagioni_errore(e)
		if str(profilo["s"]) != "":
			profilo["prev"] = {"s": profilo["s"], "p": profilo["p"], "g": int(profilo["sg"]), "w": int(profilo["sw"]), "rank": 0, "done": false}
			msg = "È iniziata la nuova stagione (%s): ripartite da %d punti (prima %d)." % [ClassificaUt.uto_season_name(cur), np, int(profilo["p"])]
		profilo["s"] = cur
		profilo["p"] = np
		profilo["sw"] = 0
		profilo["sl"] = 0
		profilo["sg"] = 0
		salva_profilo()
	if int(profilo["pw"]) >= 25:
		var riga_s: Dictionary = {"n": profilo["name"], "p": profilo["p"], "w": int(profilo["sw"]), "l": int(profilo["sl"]), "g": int(profilo["sg"]), "pw": profilo["pw"]}
		var chiave: String = "%s|%s|%s" % [profilo["id"], profilo["s"], JSON.stringify(riga_s)]   # si riscrive solo se e' cambiata
		if s_key != chiave:
			var corpo: Dictionary = riga_s.duplicate()
			corpo["u"] = ora()
			var stagione_db: String = _chiave_stagione(str(profilo["s"]))
			var lotto: Dictionary = {}
			lotto["seasons/%s/%s" % [stagione_db, profilo["id"]]] = corpo
			lotto["seasonIndex/%s/%s" % [profilo["id"], stagione_db]] = true
			var e2: Dictionary = await _db("PATCH", root, lotto)
			if not e2["ok"]:
				if not Firebase.negato(e2):
					return {"ok": false, "e": e2}
				var e3: Dictionary = await _db("PATCH", "%s/players/%s" % [root, profilo["id"]], {"s": profilo["s"], "u": ora()})   # il profilo online non aveva ancora la stagione
				if not e3["ok"]:
					return _stagioni_errore(e3)
				corpo["u"] = ora()
				e2 = await _db("PATCH", root, lotto)
				if not e2["ok"]:
					return _stagioni_errore(e2)
			s_key = chiave
	return await _stagione_premio(profilo)


## Un rifiuto del server (401/403) spegne le stagioni per la sessione; ogni altro errore si propaga.
func _stagioni_errore(e: Dictionary) -> Dictionary:
	var vero: Dictionary = e["e"] if e.has("e") else e
	if Firebase.negato(vero):
		no_season = true
		return {"ok": true}
	return {"ok": false, "e": vero}


## PWA: uoSeasonAward(p). Il badge del mese chiuso: si guarda la classifica finale un'ora dopo la mezzanotte, cosi' arrivano anche i risultati delle ultime partite.
func _stagione_premio(profilo: Dictionary) -> Dictionary:
	var v: Variant = profilo["prev"]
	if v == null or v["done"]:
		return {"ok": true}
	if int(v["g"]) < ClassificaUt.UTO_SEASON_G:
		v["done"] = true
		salva_profilo()
		return {"ok": true}
	var m: Variant = meta
	var da_admin: bool = m != null and String(m["s"]) > String(v["s"]) and String(m["s"]).substr(0, 7) == String(v["s"]).substr(0, 7)   # chiusa a mano: si aspettano 2 minuti; a fine mese un'ora
	if da_admin:
		if ora() < int(m["at"]) + 120000:
			return {"ok": true}
	elif ClassificaUt.uto_season(ora() - 3600000) == String(v["s"]).substr(0, 7):
		return {"ok": true}
	var e: Dictionary = await _db("GET", "%s/seasons/%s" % [radice(), _chiave_stagione(str(v["s"]))], null, "orderBy=%22p%22&limitToLast=60")
	if not e["ok"]:
		return _stagioni_errore(e)
	var rk: Dictionary = ClassificaUt.uto_season_rank(righe(e["dati"]))
	var pos: int = 0
	for i in (rk["ok"] as Array).size():
		if rk["ok"][i]["id"] == profilo["id"]:
			pos = i + 1
			break
	v["rank"] = pos
	v["done"] = true
	salva_profilo()
	var b: int = ClassificaUt.uto_season_badge(pos)
	if b != 0 and dai_badge.is_valid() and Js.vero(dai_badge.call(b, v["s"], profilo["name"])):
		msg = "Stagione di %s chiusa al %d° posto: nuovo badge nei Riconoscimenti!" % [ClassificaUt.uto_season_name(v["s"]), pos]
	return {"ok": true}


## PWA: la parte di uoSeasonKick che riallinea la stagione entrando in Sfide online (cambio di mese e badge senza aspettare la prossima partita).
func riallinea_stagione() -> void:
	if p.is_empty() or p["fresh"] or p["dirty"] or not stagioni_attive() or busy or senza_rete() or not configurato():
		return
	var profilo: Dictionary = p
	await _scrivi(func() -> Variant:
		await _stagione_sync(profilo)
		return null)


# ---------------------------------------------------------------- risultati

## PWA: uoMiles(). Traguardi di punti non ancora premiati: un pacchetto per ognuno. Contano una volta sola (`ms` sale e basta): se scendi e risali non si ripetono. Ritorna quanti ne ha dati.
func traguardi(ut: Dictionary) -> int:
	if p.is_empty() or not Js.vero(ut.get("rp")):
		return 0
	if not hm:
		return ClassificaUt.assegna_premi_real(ut, int(p["p"]))
	var n: int = 0
	var tot: int = ClassificaUt.uto_miles(int(p["p"]))
	while int(ut.get("ms", 0)) < tot:   # Superpoteri: la rosa arriva da Real Player, qui si guadagnano soltanto eroi.
		ut["ms"] = int(ut.get("ms", 0)) + 1
		ut["msh"] = ut["ms"]
		(ut["packs"] as Array).append(EroiUt.ut_hero_mile(int(ut["ms"])))
		n += 1
	return n


## PWA: uoEnter(hm). Ingresso in Real player: la sua squadra (quella del torneo resta salvata com'e') e, la prima volta, arriva il pacchetto iniziale.
func entra(ut: Dictionary) -> Error:
	if hm:
		if (ut["hc"] as Dictionary).is_empty() and (ut["packs"] as Array).is_empty() and int(ut.get("ms", 0)) == 0:
			ut["packs"] = [EroiUt.HERO_START_PK]   # Superpoteri: la squadra e' quella di Real player, all'inizio arrivano tre eroi diversi
	elif (ut["col"] as Array).is_empty() and (ut["packs"] as Array).is_empty():
		ut["packs"] = [0]
	traguardi(ut)
	return ArchivioUt.salva(ut)


## PWA: uoSeasonCount(win). Le partite del mese.
func _conta_stagione(win: bool) -> void:
	p["b"] = maxi(int(p["b"]), int(p["p"]))
	if str(p["s"]) == "":
		return
	p["sg"] = int(p["sg"]) + 1
	if win:
		p["sw"] = int(p["sw"]) + 1
	else:
		p["sl"] = int(p["sl"]) + 1


func perdita_abbandono() -> int:
	var d: int = ClassificaUt.uto_delta(float(p["p"]), float(p["op"]), false)
	return int(p["p"]) - clampi(int(p["p"]) + d, 0, ClassificaUt.UTO_MAXP)


## Stessa regola alla conferma e dopo una chiusura senza risultato.
func regola_partita_lasciata(confermata: bool = false) -> Error:
	if p.is_empty() or p.get("op") == null or (on and not confermata):
		return errore_salvataggio
	on = false
	var np: int = int(p["p"]) - perdita_abbandono()
	msg = "La partita lasciata a metà conta come sconfitta. Punti in classifica %d → %d." % [int(p["p"]), np]
	p["p"] = np
	p["g"] = int(p["g"]) + 1
	p["l"] = int(p["l"]) + 1
	p["dirty"] = true
	p["op"] = null
	_conta_stagione(false)
	return salva_profilo()


## PWA: uoLaunch (la parte che segna l'inizio): se il gioco si chiude prima della fine, alla prossima apertura conta come sconfitta (come abbandonare).
func segna_inizio(o: Dictionary) -> Error:
	opp = o
	if not hm:
		var dati: Variant = _leggi_obiettivi()
		if dati == null:
			return ERR_FILE_CANT_READ
		_obiettivi_finali = dati
	p["op"] = int(o["p"])
	var e: Error = salva_profilo()
	on = e == OK
	if not on:
		p["op"] = null   # la sfida non è cominciata, nessun abbandono
		errore_salvataggio = OK
	return e


## PWA: uoRecord(win). I premi spettano alla partita conclusa sul campo, non all'abbandono.
func registra(ut: Dictionary, win: bool, mete: int) -> String:
	if not on or p.get("op") == null:
		return msg
	on = false
	var d: int = ClassificaUt.uto_delta(float(p["p"]), float(opp["p"]), win)
	var np: int = clampi(int(p["p"]) + d, 0, ClassificaUt.UTO_MAXP)
	var reale: int = np - int(p["p"])
	var c: Dictionary = ClassificaUt.uto_coins(int(p["p"]), int(opp["p"]), win)   # il bonus guarda i punti di prima della partita
	var dv0: int = int(ClassificaUt.uto_div(int(p["p"]))["n"])
	p["p"] = np
	p["g"] = int(p["g"]) + 1
	if win:
		p["w"] = int(p["w"]) + 1
	else:
		p["l"] = int(p["l"]) + 1
	p["dirty"] = true
	p["op"] = null
	_conta_stagione(win)
	ut["coins"] = int(ut["coins"]) + int(c["base"]) + int(c["bonus"])
	if win:
		ut["stat"]["w"] = int(ut["stat"]["w"]) + 1
	var ob: Dictionary = {"coins": 0, "done": []}
	if not hm:
		ob = ClassificaUt.uto_obj_add(_obiettivi_finali, ora(), {"g": 1, "w": 1 if win else 0, "m": maxi(0, mete)})
	var dv1: int = int(ClassificaUt.uto_div(np)["n"])
	ut["coins"] = int(ut["coins"]) + int(ob["coins"])
	var gemme: int = EquipaggiamentoUt.gemme_partita(ut["eq"], win)
	var grown: Array = UltimateTeam.grow_cards(ut)
	var pk: int = traguardi(ut)
	salva_risultato(ut)
	var m: String = "%s · %s contro %s (%d punti): %s%d punti, ora ne hai %d. +%d gettoni%s." % [modo(), "vittoria" if win else "sconfitta", opp["n"], int(opp["p"]), "+" if reale >= 0 else "", reale, np, int(c["base"]) + int(c["bonus"]),
			(" (%d in più perché l’avversario aveva più punti di te)" % int(c["bonus"])) if int(c["bonus"]) != 0 else ""]
	m += " +%d ◆" % gemme
	if pk != 0:
		var punti_premio: int = ClassificaUt.uto_mile_pts(int(ut["ms"]))
		var premio: String
		if hm:
			premio = ("%d pacchetti eroi" % pk if pk > 1 else "un pacchetto eroi") + " da aprire"
		else:
			var raggiunti: int = ClassificaUt.premi_real(np)
			punti_premio = ClassificaUt.REAL_TRAGUARDI[raggiunti - 1]
			premio = ("%d serie di pacchetti premio (giocatori e accessori)" % pk if pk > 1 else "un pacchetto di giocatori e uno di accessori") + " da aprire"
			if raggiunti == pk:
				premio += ", e da ora puoi potenziare le carte"
		m += " Traguardo dei %d punti raggiunto: %s." % [punti_premio, premio]
	if dv1 < dv0:
		m += " Promosso in %s!" % ClassificaUt.uto_div_name(dv1)
	elif dv1 > dv0:
		m += " Retrocesso in %s." % ClassificaUt.uto_div_name(dv1)
	if not (ob["done"] as Array).is_empty():
		m += " Obiettivo completato: %s (+%d gettoni)." % [", ".join((ob["done"] as Array).map(Traduttore.tr_testo)), int(ob["coins"])]
	if not grown.is_empty():
		m += " %s giocando." % ((str(grown[0]) + " è cresciuto") if grown.size() == 1 else "%d carte sono cresciute" % grown.size())
	msg = m
	return m


func salva_risultato(ut: Dictionary) -> Error:
	var dati: Dictionary = {_chiave(hm): p}
	if not hm:
		dati[KEY_OBIETTIVI] = _obiettivi_finali
	errore_salvataggio = ArchivioUt.salva(ut, true, dati, cartella)
	if errore_salvataggio == OK:
		_obiettivi_finali = {}
	return errore_salvataggio


# ---------------------------------------------------------------- obiettivi (sul dispositivo, solo Sfide online)

func _leggi_obiettivi() -> Variant:
	var r: Dictionary = Salvataggi.leggi(KEY_OBIETTIVI, _percorso(KEY_OBIETTIVI), VERSIONE)
	if r["ok"] and r["contenuto"] is Dictionary:
		return r["contenuto"]
	return null if Salvataggi.esiste(_percorso(KEY_OBIETTIVI)) else {}


func obiettivi() -> Dictionary:
	var st: Variant = _leggi_obiettivi()
	return st if st is Dictionary else {}


## Per la schermata: gli obiettivi con i periodi scaduti azzerati.
func obiettivi_aggiornati() -> Dictionary:
	var st: Variant = _leggi_obiettivi()
	if st == null:
		return {}
	ClassificaUt.uto_obj_add(st, ora(), {})
	return st


# ---------------------------------------------------------------- nome

## PWA: il gestore di «urNameOk». Il nome si sceglie una volta sola: accesso anonimo, profilo nuovo e primo caricamento. {ok, e?}
func scegli_nome(nome: String, ut: Dictionary) -> Dictionary:
	if not p.is_empty():
		if errore_salvataggio != OK:
			if salva_profilo() != OK:
				return {"ok": false, "e": {"locale": true}}
			return await sincronizza(ut)
		return {"ok": true}
	var a: Dictionary = await fb.sign_up()
	if not a["ok"]:
		return a
	p = nuovo_profilo(str(a["id"]), nome, str(a["rt"]))
	_versione_profilo += 1
	if salva_profilo() != OK:
		return {"ok": false, "e": {"locale": true}}
	return await sincronizza(ut)


# ---------------------------------------------------------------- per l'amministratore (UtAmministrazione)

## Una scrittura nella coda delle scritture.
func scrivi_db(metodo: String, percorso: String, corpo: Variant) -> Dictionary:
	return await _scrivi(func() -> Dictionary: return await _db(metodo, percorso, corpo))


## Una lettura autenticata.
func leggi_db(percorso: String, q: String = "") -> Dictionary:
	return await _db("GET", percorso, null, q)


## Riallinea la stagione dopo che l'amministratore ne ha aperta una (PWA: uoSeasonSync(UOP) dopo uoSeasonMeta(true)).
func riallinea_dopo_chiusura() -> void:
	if p.is_empty():
		return
	var profilo: Dictionary = p
	await _scrivi(func() -> Variant:
		await _stagione_sync(profilo)
		return null)


# ---------------------------------------------------------------- classifica

## La classifica online (PWA: renderUtBoard). Sfide online: la classifica del mese (o di quello scorso, finale) da `ut/seasons`: prima chi ha almeno UTO_SEASON_G partite, poi gli altri senza posizione.
## Superpoteri o database senza stagioni: i punti di sempre. `quale` = «cur» o «prev». {ok, tipo: «stagione»|«punti», id, ok_righe, attesa, righe}.
func classifica(quale: String) -> Dictionary:
	if stagioni_attive():
		var m: Dictionary = await stagione_meta(true)
		if not m["ok"]:
			return m
		var cur: String = stagione_corrente()
		var sid: Variant = cur if quale != "prev" else ClassificaUt.uto_season_before(cur, meta["s"] if meta != null else null, meta["p"] if meta != null else null)
		if sid != null:
			var e: Dictionary = await _db("GET", "ut/seasons/%s" % _chiave_stagione(str(sid)), null, "orderBy=%22p%22&limitToLast=60")
			if e["ok"]:
				var rk: Dictionary = ClassificaUt.uto_season_rank(righe(e["dati"]))
				return {"ok": true, "tipo": "stagione", "id": sid, "fatti": rk["ok"].slice(0, 50), "attesa": rk["wait"].slice(0, 20)}
			if not Firebase.negato(e):
				return {"ok": false, "e": e}
			no_season = true   # database senza le stagioni
		else:
			return {"ok": true, "tipo": "stagione", "id": "", "fatti": [], "attesa": []}
	var e2: Dictionary = await _db("GET", radice() + "/players", null, "orderBy=%22p%22&limitToLast=50")
	if not e2["ok"]:
		return {"ok": false, "e": e2}
	var rows: Array = Js.ordina_stabile(righe(e2["dati"]), func(a: Dictionary, b: Dictionary) -> float:
		var d: float = float(b["p"] - a["p"])
		return d if d != 0.0 else float(b["w"] - a["w"]))
	return {"ok": true, "tipo": "punti", "id": "", "fatti": rows, "attesa": []}


## Il server registra solo l'UID autenticato e l'ora. Il gestore completa la
## cancellazione, incluse le vecchie stagioni, con firebase/processa.mjs.
func richiedi_cancellazione(id_confermato: String) -> String:
	if on or busy or flush or _in_corso or id_confermato == "":
		return "errore"
	return await _scrivi(func() -> String:
		if ArchivioUt.recupera_risultato(cartella) != OK:
			return "errore"
		var profilo := profilo_per_premi()
		if profilo.get("id") != id_confermato:
			return "errore"
		var rt: String = profilo.get("rt", "")
		var versione := _versione_profilo
		var richiesta := await fb.chiama("PUT", "deletionRequests/" + id_confermato.uri_encode(), {".sv": "timestamp"}, "", rt)
		if richiesta.get("rt_nuovo", "") != "":
			_aggiorna_token(rt, richiesta["rt_nuovo"])
			rt = richiesta["rt_nuovo"]
		if not richiesta["ok"]:
			# Una risposta può andare persa dopo il salvataggio sul server.
			var stato := await fb.chiama("GET", "deletionRequests/" + id_confermato.uri_encode(), null, "", rt)
			if not stato["ok"] or not (stato["dati"] is float or stato["dati"] is int):
				return "errore"
		if versione != _versione_profilo:
			return "locale"
		_versione_profilo += 1
		fb.dimentica_accesso()
		if p.get("id") == id_confermato:
			p = {}
			opp = null
			s_key = ""
			msg = ""
			errore_salvataggio = OK
		var esito := "richiesta"
		for eroi: bool in [true, false]:
			if _leggi(eroi).get("id") == id_confermato:
				if Salvataggi.elimina(_percorso(_chiave(eroi))) != OK:
					esito = "locale"
		return esito)
