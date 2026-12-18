class_name Precocita
extends RefCounted
## Precocita' dei giovani veri: per chi ha fino a PREC_AGE anni la fascia del margine di crescita dipende soprattutto da quanto e' avanti rispetto ai coetanei
## (livello di oggi meno livello della sua serie); una parte resta a caso (PREC_W). Le proporzioni delle fasce non cambiano.
## PWA: PREC_AGE, PREC_W, precMap, realPrec, precMix (30-carriera/32-precocita.js).
## Livello «dominio»: costruisce la mappa chiamando RoseVere (motore), che a sua volta riceve questa funzione come parametro.

const PREC_AGE: int = 23
const PREC_W: float = MescolaPrecocita.PREC_W

static var _mappa: Variant = null
static var _lavoro: CalcoloPrecocita
static var revisione: int = 0


class CalcoloPrecocita:
	var it: Dictionary
	var nomi: Array
	var club: Array
	var tutti: Array[Dictionary] = []
	var per_eta: Dictionary = {}
	var risultati: Dictionary = {}
	var prossimo_club: int = 0
	var prossimo_giocatore: int = 0

	func _init(dati: Dictionary, nomi_generati: Array) -> void:
		it = dati
		nomi = nomi_generati
		club = it["serie"]["A"] + it["serie"]["B"] + it["serie"]["C"]

	func passo() -> bool:
		if prossimo_club < club.size():
			var nome: String = club[prossimo_club]
			prossimo_club += 1
			if it["real"].has(nome):
				_raccogli(nome)
			if prossimo_club == club.size():
				for eta: int in per_eta:
					per_eta[eta] = Js.ordina_stabile(per_eta[eta], func(a: float, b: float) -> float: return a - b)
			return false
		if prossimo_giocatore < tutti.size():
			_calcola(tutti[prossimo_giocatore])
			prossimo_giocatore += 1
		return prossimo_giocatore == tutti.size()

	func _raccogli(nome: String) -> void:
		# Le rose di prova precedono la mappa: ricevono null come durante la costruzione originale.
		var opt: Dictionary = Italia.opzioni_rosa(nome, 7, it["team"])
		opt["nomi"] = nomi
		var r: Array = RoseVere.real_roster(it["real"][nome], "prec|" + nome, opt)
		var lv: float = Potenza.roster_level(r)
		for o in r:
			if not o["gen"] and o["age"] <= PREC_AGE:
				var eta: int = maxi(o["age"], 15)
				var z: float = Overall.ovr_x(o) - lv
				tutti.append({"k": "%s|%d" % [o["full"], o["age"]], "age": eta, "z": z})
				if not per_eta.has(eta):
					per_eta[eta] = []
				per_eta[eta].append(z)

	func _calcola(x: Dictionary) -> void:
		var n: int = 0
		var lo: int = 0
		var eq: int = 0
		for eta in range(x["age"] - 1, x["age"] + 2):
			var coetanei: Array = per_eta.get(eta, [])
			n += coetanei.size()
			var minore: int = coetanei.bsearch(x["z"], true)
			lo += minore
			eq += coetanei.bsearch(x["z"], false) - minore
		risultati[x["k"]] = (lo + eq / 2.0) / n


static func azzera() -> void:
	revisione += 1
	_mappa = null
	_lavoro = null


static func pronta() -> bool:
	return _mappa != null


## Prima di avviare un lavoro usa, se disponibile, la stessa mappa calcolata in fase di esportazione.
static func usa_preparata() -> bool:
	if not pronta() and revisione == 0 and _lavoro == null:
		var precalcolata: Dictionary = ArchivioCalcoli.giovani()
		if not precalcolata.is_empty():
			pubblica(precalcolata, revisione)
	return pronta()


## Un club di prova o una posizione tra i coetanei. Si pubblica solo la mappa completa.
static func prepara_passo() -> bool:
	if not usa_preparata():
		if _lavoro == null:
			_lavoro = CalcoloPrecocita.new(Dati.italia(), Dati.generazione()["nomi"])
		if _lavoro.passo():
			_mappa = _lavoro.risultati
			_lavoro = null
	return pronta()


## Usa solo la copia dei dati ricevuta dal chiamante. Il risultato si pubblica sul thread principale.
static func calcola(dati: Dictionary, nomi: Array) -> Dictionary:
	var lavoro: CalcoloPrecocita = CalcoloPrecocita.new(dati, nomi)
	while not lavoro.passo():
		pass
	return lavoro.risultati


static func pubblica(mappa: Dictionary, versione: int) -> void:
	if versione == revisione and not pronta():
		_mappa = mappa
		_lavoro = null


## PWA: realPrec(full, age). Posizione tra i coetanei (0-1) oppure null.
static func valore(full: String, age: int) -> Variant:
	if age > PREC_AGE:
		return null
	while not prepara_passo():
		pass
	return (_mappa as Dictionary).get("%s|%d" % [full, age])


## PWA: precMix(p, h): la formula sta nel motore (MescolaPrecocita), perche' la generazione delle rose vere la usa.
static func mescola(p: float, h: float) -> float:
	return MescolaPrecocita.mescola(p, h)
