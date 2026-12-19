class_name StatisticheAnonime
extends RefCounted
## Statistiche facoltative: contatori aggregati e credenziale Firebase tecnica indipendente dalla rosa.
## L'orario dell'ultimo invio per UID tecnico serve a limitare le scritture.
const ACCESSO := "stat_accesso"
const CHIAVE: String = "statistiche"
const VERSIONE: int = 1
const MODALITA: Array[String] = ["carriera", "veloce", "utteam", "sfide", "poteri", "torneo", "allenam"]
const MASSIMO_PER_SCRITTURA: int = 100

static var istanza: StatisticheAnonime = StatisticheAnonime.new()
static var _re_metrica: RegEx = RegEx.create_from_string("^[a-z]{3,12}$")

var fb: Firebase = Firebase.new()
var cartella: String = Salvataggi.CARTELLA
## Le impostazioni (l'autoload «Impostazioni»); senza una scelta esplicita le statistiche restano spente.
var impostazioni: Node = null
var _no_stat: bool = false
var _ritiro := false
var _occupato: bool = false
var _ultimo_invio: int = 0


func _percorso() -> String:
	return cartella + CHIAVE + ".json"


func _carica() -> Dictionary:
	var r: Dictionary = Salvataggi.leggi(CHIAVE, _percorso(), VERSIONE)
	var o: Dictionary = Js.interi(r["contenuto"]) if (r["ok"] and r["contenuto"] is Dictionary) else {}   # il JSON legge i numeri come decimali
	if not (o.get("c") is Dictionary):
		o["c"] = {}
	return o


func _salva(o: Dictionary) -> void:
	Salvataggi.scrivi(CHIAVE, _percorso(), o, VERSIONE)


func _imp() -> Node:
	if impostazioni != null:
		return impostazioni
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	return albero.root.get_node_or_null("Impostazioni") if albero != null else null


## PWA: uosOn().
func attive() -> bool:
	var i: Node = _imp()
	return i != null and bool(i.ottieni("stat_scelta")) and bool(i.ottieni("statistiche"))


## PWA: uosSet(on). Spegnendo si cancella quello che non e' ancora partito.
func imposta(acceso: bool) -> void:
	var i: Node = _imp()
	if not acceso or avviso_da_mostrare():
		Salvataggi.elimina(_percorso())
	if i != null:
		i.imposta("statistiche", acceso)
		i.imposta("stat_scelta", true)
	if not acceso:
		_ritiro = true
		_ritira_accesso()
	else:
		_no_stat = false


func _ritira_accesso() -> void:
	var file := cartella + ACCESSO + ".json"
	var dati := Salvataggi.leggi(ACCESSO, file, VERSIONE)
	if not dati["ok"] or not dati["contenuto"] is Dictionary:
		_ritiro = _occupato
		return
	var rt := str(dati["contenuto"].get("rt", ""))
	if rt.is_empty():
		return
	_ritiro = true
	_salva_accesso(rt)
	if _occupato:
		return
	_occupato = true
	var t := await fb.token(rt)
	if t.ok:
		if t.rt_nuovo != "":
			rt = t.rt_nuovo
			_salva_accesso(rt)
		var path := "deletionRequests/" + fb.uid
		var esito := await fb.chiama("PUT", path, {".sv": "timestamp"}, "", rt)
		if not esito.ok and Firebase.negato(esito):
			esito = await fb.chiama("GET", path, null, "", rt)
		if esito.ok and esito.dati != null:
			Salvataggi.elimina(file)
			fb.dimentica_accesso()
			_ritiro = false
	_occupato = false


## L'avviso della prima volta: ritorna true se va mostrato adesso.
func avviso_da_mostrare() -> bool:
	var i: Node = _imp()
	return i != null and not bool(i.ottieni("stat_scelta"))


## PWA: uosCount(mode,sim). Una partita giocata (o simulata, `simulata`) in una modalita'. `difesa`: 0 automatica, 1 manuale, 2 saltata; `scene`: scene laterali accese.
func conta(modo: String, simulata: bool = false, difesa: int = 0, scene: bool = true, ora_ms: int = -1) -> void:
	if not attive() or not MODALITA.has(modo):
		return
	var t: int = ora_ms if ora_ms >= 0 else int(fb.ora.call())
	var o: Dictionary = _carica()
	var d: String = ClassificaUt.uto_day(t)
	var k: String = ("x" + modo) if simulata else modo
	if not (o["c"].get(d) is Dictionary):
		o["c"][d] = {}
	o["c"][d][k] = int(o["c"][d].get(k, 0)) + 1
	if not simulata and str(o.get("g", "")) != d:
		o["g"] = d
		for x in [["dauto", "dmanual", "dsalta"][clampi(difesa, 0, 2)], "lato" if scene else "nolato"]:
			o["c"][d][x] = int(o["c"][d].get(x, 0)) + 1
	_salva(o)
	invia()


## PWA: uosStart(). Un'«apertura» al giorno per dispositivo (anche per chi poi non gioca).
func apertura(ora_ms: int = -1) -> void:
	if avviso_da_mostrare():
		return
	var dati := Salvataggi.leggi(ACCESSO, cartella + ACCESSO + ".json", VERSIONE)
	if dati.ok and dati.contenuto is Dictionary and (not attive() or dati.contenuto.get("ritira", false)):
		await _ritira_accesso()
	if not attive():
		return
	var t: int = ora_ms if ora_ms >= 0 else int(fb.ora.call())
	var d: String = ClassificaUt.uto_day(t)
	var o: Dictionary = _carica()
	if str(o.get("a", "")) != d:
		o["a"] = d
		if not (o["c"].get(d) is Dictionary):
			o["c"][d] = {}
		o["c"][d]["apre"] = int(o["c"][d].get("apre", 0)) + 1
		_salva(o)
	invia()


## PWA: uosFlush(). Manda i contatori (al massimo +100 per volta, una volta al minuto); si toglie solo quello inviato: le partite giocate nel frattempo restano.
func _salva_accesso(rt: String) -> bool:
	return Salvataggi.scrivi(ACCESSO, cartella + ACCESSO + ".json", {"rt": rt, "ritira": _ritiro}, VERSIONE) == OK


func _accesso() -> String:
	var dati := Salvataggi.leggi(ACCESSO, cartella + ACCESSO + ".json", VERSIONE)
	var rt: String = str(dati["contenuto"].get("rt", "")) if dati["ok"] and dati["contenuto"] is Dictionary else ""
	if rt == "":
		var a := await fb.sign_up()
		if not a["ok"] or not _salva_accesso(a["rt"]):
			return ""
		return a["rt"]
	var t := await fb.token(rt)
	if not t["ok"]:
		return ""
	if t["rt_nuovo"] != "":
		rt = t["rt_nuovo"]
		if not _salva_accesso(rt):
			return ""
	return rt


func invia(forza: bool = false) -> void:
	var o0: Dictionary = _carica()
	if _ritiro or not attive() or _occupato or _no_stat or not fb.configurato() or (o0["c"] as Dictionary).is_empty():
		return
	var ora: int = int(fb.ora.call())
	if not forza and ora - _ultimo_invio < 60000:
		return
	_ultimo_invio = ora
	_occupato = true
	var rt := await _accesso()
	if rt == "" or not attive() or _ritiro:
		_occupato = false
		if _ritiro:
			_ritira_accesso()
		return
	var patch := {}
	var inviato: Dictionary = {}
	for d in o0["c"]:
		if ClassificaUt.uto_season_ok(str(d).substr(0, 7)) and str(d).length() == 10:
			var corpo: Dictionary = {}
			inviato[d] = {}
			for m in o0["c"][d]:
				var n: int = mini(MASSIMO_PER_SCRITTURA, int(o0["c"][d][m]))
				if n > 0 and _re_metrica.search(str(m)) != null:
					corpo[m] = {".sv": {"increment": n}}   # le regole accettano al massimo +100 per volta
					inviato[d][m] = n
			if not corpo.is_empty():
				for metrica in corpo:
					patch["stats/" + str(d) + "/" + metrica] = corpo[metrica]
	if not patch.is_empty() and attive():
		patch["statRate/" + fb.uid] = {".sv": "timestamp"}
		var e := await fb.chiama("PATCH", "ut", patch, "", rt)
		if e.get("rt_nuovo", "") != "":
			_salva_accesso(e["rt_nuovo"])
		if not e["ok"]:
			if Firebase.negato(e):
				_no_stat = true
			inviato = {}
	_occupato = false
	if _ritiro:
		_ritira_accesso()
		return
	if not attive():
		return
	var o: Dictionary = _carica()
	for d in inviato:
		for m in inviato[d]:
			if o["c"].has(d) and o["c"][d].has(m):
				o["c"][d][m] = int(o["c"][d][m]) - int(inviato[d][m])
				if int(o["c"][d][m]) <= 0:
					o["c"][d].erase(m)
		if o["c"].has(d) and (o["c"][d] as Dictionary).is_empty():
			o["c"].erase(d)
	_salva(o)


## Quello che aspetta di partire (per le prove): {giorno: {modalita': n}}.
func in_attesa() -> Dictionary:
	return _carica()["c"]
