class_name Allenamento
extends RefCounted
## Il campo di allenamento: sette lezioni sul campo, allenamento libero e quattro sfide di abilita'. PWA: 40-modalita/02-campo-allenamento.js. Gira sul motore vero (g.drill): il motore
## sa solo ricominciare l'azione e avvisare di prese, mete e turnover (ganci.drill); qui si decide che cosa vale una lezione o una sfida e quando finisce. I progressi (lezioni superate,
## record delle sfide) si salvano con il servizio Salvataggi in user://salvataggi/progressi.json. La carriera non si tocca.

const PERCORSO: String = "user://salvataggi/progressi.json"
const SALVATAGGIO_V: int = 1
const LEZIONI: Array = [
	{"id": "thr", "def": "off", "x0": 14, "n": 3, "t": "1 · Il lancio", "x": "Tocca lo schermo, trascina il dito ALL’INDIETRO come una fionda e rilascia: il disco parte nella direzione opposta. Più trascini, più va lontano.", "g": "Completa 3 passaggi"},
	{"id": "call", "def": "off", "x0": 14, "n": 2, "t": "2 · Chiama il taglio", "x": "Tocca un compagno: gli chiedi di smarcarsi (VIENI o LUNGO). Lancia verso dove sta correndo, non dove si trova.", "g": "Completa 2 passaggi a un compagno che hai chiamato"},
	{"id": "style", "def": "off", "x0": 14, "n": 1, "t": "3 · Tipi di lancio", "x": "Un tocco = lancio PIATTO (teso e veloce). Doppio tocco o due dita = lancio ALTO (scavalca i difensori): tocca due volte in un punto libero del campo, tieni giù il secondo tocco per mirare e rilascia.", "g": "Completa 1 lancio ALTO"},
	{"id": "stall", "def": "mark", "x0": 14, "n": 3, "t": "4 · Marcatore e stall", "x": "Ora un difensore ti marca e conta fino a 10: se arriva in fondo perdi il disco. Lancia sul lato che lascia libero, lontano dalle sue braccia.", "g": "Completa 3 passaggi prima dello stall"},
	{"id": "goal", "def": "on", "x0": 34, "n": 1, "t": "5 · La meta", "x": "Ora c’è tutta la difesa. Si segna ricevendo il disco nella zona di meta avversaria (a destra). Avanza con passaggi sicuri o prova il lancio lungo.", "g": "Segna una meta"},
	{"id": "def", "side": "def", "def": "on", "x0": 22, "n": 1, "t": "6 · La difesa", "x": "Qui provi la difesa manuale: trascina per muovere il difensore con l’anello azzurro e resta tra il tuo uomo e il disco. Quando compare il cerchio che si stringe, premi la mano (handblock) o TUFFO mentre arriva sull’anello interno.", "g": "Recupera il disco"},
	{"id": "pull", "pull": true, "n": 1, "t": "7 · Il pull", "x": "Ogni meta comincia col pull, in due tocchi. Primo tocco: ferma la POTENZA nel verde. Secondo tocco: ferma la DIREZIONE al centro. Sul campo vedi dove cadrà il disco e che pull sarebbe: cerca il GRAN PULL, ben in fondo alla meta.", "g": "Tira un pull che resta in campo"},
]
const SFIDE: Dictionary = {
	"prec": {"name": "Precisione", "def": "off", "x0": 10, "tries": 10, "unit": "Lanci", "medal": [80, 115, 140], "txt": "10 lanci senza difesa: 10 punti a presa, +5 se guadagni almeno 15 metri, 20 se è una meta."},
	"brk": {"name": "Break", "def": "mark", "x0": 16, "tries": 8, "unit": "Lanci", "medal": [45, 75, 100], "txt": "8 lanci col marcatore addosso: 15 punti per ogni passaggio riuscito sul lato che lui chiude, 3 sul lato aperto."},
	"huck": {"name": "Huck e duelli", "def": "on", "x0": 20, "tries": 8, "unit": "Lanci", "medal": [60, 110, 160], "txt": "8 lanci lunghi contro la difesa: contano solo le prese con almeno 25 metri guadagnati (tanti punti quanti i metri, +15 in meta)."},
	"dif": {"name": "Difesa e tuffi", "side": "def", "def": "on", "x0": 22, "tries": 6, "unit": "Azioni", "medal": [60, 100, 140], "txt": "6 azioni avversarie da fermare: 30 punti se il disco lo recupera il difensore che stai guidando, 10 se lo recupera un compagno, 0 se segnano."},
}
const MEDAGLIE: Array = ["Nessuna medaglia", "Bronzo", "Argento", "Oro"]

## I progressi: lezioni superate (tut = tutte, lv = quante) e il miglior punteggio di ogni sfida.
static var progressi: Dictionary = {"tut": false, "lv": 0, "best": {}}
static var percorso: String = PERCORSO
## Le scelte dell'allenamento libero (side: att o def; def: off, mark o on).
static var libero: Dictionary = {"side": "att", "def": "off"}

# stato dell'allenamento in corso (DR della PWA)
var sim: MatchSim
var kind: String = ""        # tut, free o ch
var step: int = 0
var cnt: int = 0
var score: int = 0
var tries: int = 0
var ch: String = ""          # la sfida (chiave di SFIDE) o vuoto
var ultima: String = ""
var ultima_t: float = 0.0
var pull_fatto: bool = false
## Chi ascolta la fine (la partita mostra il riquadro): {titolo, sotto, messaggio, ripeti}.
var fine: Variant = null


static func carica() -> void:
	progressi = {"tut": false, "lv": 0, "best": {}}
	var letto: Dictionary = Salvataggi.leggi("progressi", percorso, SALVATAGGIO_V)
	if not letto["ok"] or not (letto["contenuto"] is Dictionary):
		return
	var d: Dictionary = letto["contenuto"]
	progressi["tut"] = bool(d.get("tut", false))
	progressi["lv"] = int(d.get("lv", 0))
	if d.get("best") is Dictionary:
		for k in (d["best"] as Dictionary):
			progressi["best"][k] = int((d["best"] as Dictionary)[k])


static func salva() -> void:
	Salvataggi.scrivi("progressi", percorso, progressi, SALVATAGGIO_V)


static func medaglia(c: Dictionary, v: int) -> int:
	return 3 if v >= c["medal"][2] else (2 if v >= c["medal"][1] else (1 if v >= c["medal"][0] else 0))


## Quante lezioni sono state superate (tutte se il tutorial e' completo).
static func fatte() -> int:
	return LEZIONI.size() if progressi["tut"] else mini(LEZIONI.size(), int(progressi["lv"]))


## PWA: startDrill(kind, step). La parte che cambia lo stato di gioco: le due squadre (un club di Serie A con un avversario della stessa serie), l'avvio della lezione.
## genere: «tut», «free» o la chiave di una sfida.
func avvia(partita: MatchSim, genere: String, lezione: int = 0) -> void:
	sim = partita
	var g: StatoPartita = sim.g
	var it: Dictionary = Dati.italia()
	var tutti: Array = it["serie"]["A"] + it["serie"]["B"] + it["serie"]["C"]
	var a: String = "Grem"
	var serie_a: String = str(it["team"][a]["series"])
	var b: String = ""
	for n in tutti:
		if n != a and str(it["team"][n]["series"]) == serie_a and it["real"].has(n):
			b = n
			break
	if b == "":
		for n in tutti:
			if n != a:
				b = n
				break
	kind = genere if (genere == "tut" or genere == "free") else "ch"
	ch = genere if SFIDE.has(genere) else ""
	step = clampi(lezione, 0, LEZIONI.size() - 1) if genere == "tut" else 0
	cnt = 0
	score = 0
	tries = 0
	ultima = ""
	pull_fatto = false
	fine = null
	var prep: Preparazione = sim.prep
	prep.init_avversari()
	prep.set_squad(SchermataPartitaVeloce.rosa(a, 9))
	prep.apply_roster(SchermataPartitaVeloce.rosa(b, 7))
	for p in sim.sq:
		p.inj_new = false
		p.inj = 0.0
		p.cond = 100.0
	g.form_b = 0.0
	g.lines = null
	g.inj_k = 0.0
	g.opp_name = b
	g.my_name = a
	prep.new_game()
	g.lvl = [0.0, 1.0]
	g.opp_plus = 0.0
	g.idn = [null, Punto.team_identity(b, sim.t[1])]
	g.xtr = false
	g.hint = true
	g.routes = true
	g.in_match = true
	g.recorded = true
	g.auto = false
	g.opp = {"att": "vert", "def": "man_out"}
	var c: Dictionary
	if genere == "tut":
		c = LEZIONI[step]
	elif genere == "free":
		c = {"side": libero["side"], "def": "on" if libero["side"] == "def" else libero["def"], "x0": 22 if libero["side"] == "def" else 16}
	else:
		c = SFIDE[genere]
	g.drill = {"side": c.get("side", "att"), "def": c.get("def", "on"), "x0": c.get("x0", 14), "pull": bool(c.get("pull", false)), "wait": 0.0, "live": false, "done": false}
	sim.ia_def.drill_start()


## Il tempo di gioco (g.tick): prima del primo fotogramma puo' non esserci ancora.
func _ora() -> float:
	return 0.0 if sim.g.tick == null else float(sim.g.tick)


func _dice(txt: String) -> void:
	ultima = txt
	ultima_t = _ora()


func _prossimo(ritardo: float, finito: bool = false) -> void:
	var d: Variant = sim.g.drill
	if d == null:
		return
	d["live"] = false
	d["wait"] = ritardo
	d["done"] = finito


## PWA: tutNext(). Lezione superata: resta segnata anche se esci a meta' tutorial.
func _lezione_superata() -> void:
	step += 1
	cnt = 0
	pull_fatto = false
	progressi["lv"] = maxi(int(progressi["lv"]), step)
	salva()
	if step >= LEZIONI.size():
		progressi["tut"] = true
		salva()
		_dice("Tutorial completato!")
		_prossimo(1.6, true)
		return
	var c: Dictionary = LEZIONI[step]
	var d: Dictionary = sim.g.drill
	d["side"] = c.get("side", "att")
	d["def"] = c.get("def", "on")
	d["x0"] = c.get("x0", 14)
	d["pull"] = bool(c.get("pull", false))
	_dice("Ottimo! Prossima lezione")
	sim.ganci.emetti("sfx", ["ui"])
	_prossimo(1.7)


## PWA: HOOKS.drill(k, team, p, f). k: «catch», «goal», «to» (turnover) o «end»; team 0 la tua; p il giocatore; f il lancio (o il punto d'arrivo).
func gancio(k: String, team: Variant = null, p: Variant = null, f: Variant = null) -> void:
	var g: StatoPartita = sim.g
	if g.drill == null:
		return
	if k == "end":
		_fine_allenamento()
		return
	if kind == "free":
		if k == "goal" or k == "to":
			_prossimo(1.4)
		return
	if kind == "tut":
		var st: Dictionary = LEZIONI[step]
		var ok: bool = false
		var mia: bool = team != null and int(team) == 0
		var id: String = st["id"]
		if id == "thr" or id == "stall":
			ok = k == "catch" and mia
		elif id == "call":
			ok = k == "catch" and mia and p != null and p.called_t != null and _ora() - float(p.called_t) < 7.0
			if k == "catch" and mia and not ok:
				_dice("Presa! Ma prima tocca il compagno per chiamarlo")
		elif id == "style":
			ok = k == "catch" and mia and f is Dictionary and Js.vero(f.get("high"))
			if k == "catch" and mia and not ok:
				_dice("Presa! Ora prova un lancio alto con due dita.")
		elif id == "goal":
			ok = k == "goal" and mia
		elif id == "def":
			ok = k == "to" and mia
		if ok:
			cnt += 1
			if cnt < int(st["n"]):
				_dice("Bene!")
		if cnt >= int(st["n"]):
			_lezione_superata()
			return
		if k == "goal" or k == "to":
			if k == "to" and team != null and int(team) == 1 and id != "def":
				_dice("Disco perso: lancia prima che lo stall arrivi a 10" if id == "stall" else "Disco perso: riprova")
			if id == "def" and k == "goal":
				_dice("Hanno segnato: riprova")
			_prossimo(1.5)
		return
	_sfida(k, team, p, f)


func _sfida(k: String, team: Variant, p: Variant, f: Variant) -> void:
	var g: StatoPartita = sim.g
	var c: Dictionary = SFIDE[ch]
	var pts: int = 0
	var usata: bool = false
	var ripristina: bool = false
	var mia: bool = team != null and int(team) == 0
	var loro: bool = team != null and int(team) == 1
	var ez: bool = p != null and p.x >= Campo.FIELD_L - Campo.EZ
	if ch == "prec":
		if k == "catch" and mia:
			usata = true
			var gn: float = p.x - float(f["sx"])
			pts = 20 if ez else 10 + (5 if gn >= 15.0 else 0)
			_dice("Meta! +20" if ez else "Presa +%d" % pts)
		elif k == "to" and loro:
			usata = true
			ripristina = true
			_dice("Lancio perso")
		elif k == "goal":
			ripristina = true
	elif ch == "brk":
		if k == "catch" and mia:
			usata = true
			var rotto: bool = f is Dictionary and Js.vero(f.get("brk"))
			pts = 15 if rotto else 3
			_dice("Break! +15" if rotto else "Lato aperto +3")
			if p.x >= Campo.FIELD_L - Campo.EZ - 12.0:
				ripristina = true
		elif k == "to" and loro:
			usata = true
			ripristina = true
			_dice("Disco perso")
		elif k == "goal":
			ripristina = true
	elif ch == "huck":
		if k == "catch" and mia:
			usata = true
			ripristina = true
			var gn2: int = int(Js.arrotonda(p.x - float(f["sx"])))
			if gn2 >= 25:
				pts = gn2 + (15 if p.x >= Campo.FIELD_L - Campo.EZ else 0)
				_dice("Huck di %d m! +%d" % [gn2, pts])
			else:
				_dice("Troppo corto: %d m" % gn2)
		elif k == "to" and loro:
			usata = true
			ripristina = true
			_dice("Lancio perso")
		elif k == "goal":
			ripristina = true
	elif ch == "dif":
		if k == "to" and mia:
			usata = true
			ripristina = true
			pts = 30 if (p != null and p == g.ctrl) else 10
			_dice("Recupero tuo! +30" if pts == 30 else "Recupero di un compagno +10")
		elif k == "goal" and loro:
			usata = true
			ripristina = true
			_dice("Hanno segnato")
		elif k == "goal":
			ripristina = true
	if usata:
		tries += 1
		score += pts
	if tries >= int(c["tries"]):
		_prossimo(1.5, true)
		return
	if ripristina:
		_prossimo(1.3)


## PWA: drillEnd(). Il riquadro finale: il tutorial completato o il punteggio della sfida con la medaglia e il record.
func _fine_allenamento() -> void:
	var g: StatoPartita = sim.g
	if kind == "tut":
		fine = {"titolo": "Tutorial completato", "sotto": "Ora conosci i comandi fondamentali.", "messaggio": "Prova le sfide di abilità o inizia una carriera.", "ripeti": false}
	else:
		var c: Dictionary = SFIDE.get(ch, {})
		if c.is_empty():
			fine = {"titolo": "Allenamento finito", "sotto": "", "messaggio": "", "ripeti": false}
		else:
			var vecchio: Variant = progressi["best"].get(ch)
			var md: int = medaglia(c, score)
			var record: bool = vecchio == null or score > int(vecchio)
			if record:
				progressi["best"][ch] = score
				salva()
			var sotto: String = MEDAGLIE[md]
			if md < 3:
				sotto += " · per %s servono %d punti" % [String(MEDAGLIE[md + 1]).to_lower(), int(c["medal"][md])]
			var msg: String = ("Primo risultato registrato." if vecchio == null else "Nuovo record! Prima era %d." % int(vecchio)) if record else "Il tuo record resta %d." % int(vecchio)
			fine = {"titolo": "%s: %d punti" % [c["name"], score], "sotto": sotto, "messaggio": msg, "ripeti": true}
			if md >= 2:
				sim.ganci.emetti("sfx", ["goal", 0])
	g.scheme_open = true


## Riprova una sfida (PWA: deAgain).
func riprova() -> void:
	fine = null
	sim.g.scheme_open = false
	if ch != "":
		score = 0
		tries = 0
		ultima = ""
		sim.ia_def.drill_start()


## PWA: la parte «che guarda» di drillTick(): la lezione sul pull riuscita o fallita, a ogni fotogramma.
func fotogramma() -> void:
	var g: StatoPartita = sim.g
	if g.drill == null or kind != "tut" or not (g.mode == "play" or g.mode == "ready"):
		return
	var st: Dictionary = LEZIONI[mini(step, LEZIONI.size() - 1)]
	if st.get("pull", false) and g.drill["live"]:
		if g.pull != null:
			pull_fatto = true
		elif pull_fatto and g.mode == "play" and g.holder != null:
			pull_fatto = false
			if not g.brick:
				cnt += 1
				_lezione_superata()
			else:
				_dice("Fuori dal campo: potenza nel verde, direzione al centro")
				_prossimo(1.6)


## Il riquadro dell'allenatore (in alto al centro): {titolo, testo, nota}; vuoto se non c'e' da mostrare.
func riquadro() -> Dictionary:
	var g: StatoPartita = sim.g
	if g.drill == null or not (g.mode == "play" or g.mode == "ready"):
		return {}
	var fresca: bool = ultima != "" and _ora() - ultima_t < 2.2
	if kind == "tut":
		var st: Dictionary = LEZIONI[mini(step, LEZIONI.size() - 1)]
		var obiettivo: String = String(st["g"]) + (" · %d/%d" % [cnt, int(st["n"])] if int(st["n"]) > 1 else "")
		return {"titolo": st["t"], "testo": st["x"], "nota": ultima if fresca else obiettivo}
	if kind == "free":
		var testo: String = "Difendi: trascina per muovere il difensore azzurro" if g.drill["side"] == "def" else "Attacca verso destra: trascina all’indietro e rilascia per lanciare"
		return {"titolo": "Allenamento libero", "testo": testo, "nota": ultima if fresca else ""}
	var c: Dictionary = SFIDE[ch]
	return {"titolo": c["name"], "testo": "", "nota": ultima if fresca else "Prova %d di %d" % [mini(int(c["tries"]), tries + 1), int(c["tries"])]}


## La barra in alto durante l'allenamento (PWA: drHud e matchLabel): [a sinistra, nome blu, numero, numero, nome rosso].
func barra() -> Array:
	if kind == "ch":
		var c: Dictionary = SFIDE[ch]
		return ["Sfida · %s" % str(c["name"]), "Punti", str(score), str(maxi(0, int(c["tries"]) - tries)), "%s rimasti" % str(c["unit"])]
	if kind == "tut":
		return ["Tutorial", "Tutorial", "", "", ""]
	return ["Allenamento libero", "Allenamento", "", "", ""]
