class_name StatisticheAnonime
extends RefCounted
## Statistiche anonime d'uso (PWA: 04-ut-online.js, uos*): da ogni dispositivo, anche senza profilo online, solo contatori («oggi, carriera, +1»): nessun nome, nessun id, nessun account. Il gioco mostra un
## avviso la prima volta e si spegne da Impostazioni (voce «statistiche»). Le richieste non hanno accesso: le regole di `ut/stats` le permettono con un tetto di +100 per scrittura. I contatori si accumulano in un
## file e partono al massimo una volta al minuto; senza rete restano li' e ripartono alla prossima occasione. Una volta al giorno per dispositivo si conta anche come si gioca: difesa automatica, manuale o
## saltata (`dauto`, `dmanual`, `dsalta`: la somma e' il numero di dispositivi che hanno giocato) e scene laterali accese o spente (`lato`, `nolato`), e un'«apertura» del gioco (`apre`).
## Per l'amministratore: `ut/stats/<giorno>/<modalita'>`. Modalita': carriera, veloce, utteam, sfide, poteri, torneo, allenam; le simulate hanno la x davanti.

const CHIAVE: String = "statistiche"
const VERSIONE: int = 1
const MODALITA: Array[String] = ["carriera", "veloce", "utteam", "sfide", "poteri", "torneo", "allenam"]
const MASSIMO_PER_SCRITTURA: int = 100

static var istanza: StatisticheAnonime = StatisticheAnonime.new()

var fb: Firebase = Firebase.new()
var cartella: String = Salvataggi.CARTELLA
## Le impostazioni (l'autoload «Impostazioni»); senza una scelta esplicita le statistiche restano spente.
var impostazioni: Node = null
var _no_stat: bool = false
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
func invia(forza: bool = false) -> void:
	var o0: Dictionary = _carica()
	if not attive() or _occupato or _no_stat or not fb.configurato() or (o0["c"] as Dictionary).is_empty():
		return
	var ora: int = int(fb.ora.call())
	if not forza and ora - _ultimo_invio < 60000:
		return
	_ultimo_invio = ora
	_occupato = true
	var inviato: Dictionary = {}
	var re: RegEx = RegEx.create_from_string("^[a-z]{3,12}$")
	for d in o0["c"]:
		if ClassificaUt.uto_season_ok(str(d).substr(0, 7)) and str(d).length() == 10:
			var corpo: Dictionary = {}
			inviato[d] = {}
			for m in o0["c"][d]:
				var n: int = mini(MASSIMO_PER_SCRITTURA, int(o0["c"][d][m]))
				if n > 0 and re.search(str(m)) != null:
					corpo[m] = {".sv": {"increment": n}}   # le regole accettano al massimo +100 per volta
					inviato[d][m] = n
			if attive() and not corpo.is_empty():
				var e: Dictionary = await fb.chiama("PATCH", "ut/stats/" + str(d), corpo, "", "", true)
				if not e["ok"]:
					if Firebase.negato(e):
						_no_stat = true   # senza le regole nuove si smette per la sessione
					inviato = {}
					break
	_occupato = false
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
