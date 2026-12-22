extends Collaudo
## Le scorciatoie di calcolo (revisione delle prestazioni, dicembre 2026) devono dare lo stesso risultato, bit per bit, della versione scritta per esteso:
## qui si confrontano con la forma lenta ma evidente, su ingressi casuali ma ripetibili e sui casi limite.


func area() -> String:
	return "nucleo"


func livello() -> String:
	return "rapido"


func _statistiche(r: Rng, intere: bool) -> Dictionary:
	var st: Dictionary = {}
	for k in Overall.KEYS:
		var v: float = 30.0 + r.prossimo() * 65.0
		st[k] = int(v) if intere else v
	return st


func test_overall_veloce() -> void:
	var r: Rng = Rng.new(11)
	var diversi: int = 0
	for i in 600:
		var st: Dictionary = _statistiche(r, i % 2 == 0)
		for ruolo: String in Overall.ROLE_W:
			var atteso: float = 0.0
			for k: String in Overall.ROLE_W[ruolo]:
				atteso += Overall.ROLE_W[ruolo][k] * st[k]
			if atteso != Overall.rate(st, ruolo):
				diversi += 1
	uguale("la somma scritta per esteso segue ROLE_W, pesi e ordine", 0, diversi)


func test_sette_migliori() -> void:
	var r: Rng = Rng.new(12)
	var diversi: int = 0
	for giro in 400:
		var lista: Array = []
		for i in 1 + int(r.prossimo() * 26.0):
			lista.append({"i": i, "r": ["H", "C", "D"][int(r.prossimo() * 3.0)], "v": 60.0 + floorf(r.prossimo() * 6.0)})   # molti pari merito: conta l'ordine d'arrivo
		var per_valore: Callable = func(a: Dictionary, b: Dictionary) -> float: return b["v"] - a["v"]
		var attesi: Array = Js.ordina_stabile(lista.filter(func(o: Dictionary) -> bool: return o["r"] == "H"), per_valore).slice(0, 3)
		attesi.append_array(Js.ordina_stabile(lista.filter(func(o: Dictionary) -> bool: return o["r"] == "C"), per_valore).slice(0, 4))
		var resto: Array = Js.ordina_stabile(lista.filter(func(o: Dictionary) -> bool: return not Js.contiene(attesi, o)), per_valore)
		attesi.append_array(resto.slice(0, 7 - attesi.size()))
		var avuti: Array = Potenza.pick_seven(lista, func(o: Dictionary) -> String: return o["r"], func(o: Dictionary) -> float: return o["v"])
		if avuti.map(func(o: Dictionary) -> int: return o["i"]) != attesi.map(func(o: Dictionary) -> int: return o["i"]):
			diversi += 1
	uguale("i sette scelti sono quelli dell'ordinamento stabile, nello stesso ordine", 0, diversi)


func test_numeri_decrescenti() -> void:
	var r: Rng = Rng.new(14)
	var diversi: int = 0
	for giro in 300:
		var v: Array = []
		for i in int(r.prossimo() * 30.0):
			v.append(floorf(r.prossimo() * 12.0) + (0.5 if giro % 2 == 0 else r.prossimo()))
		if Potenza.decrescenti(v) != Js.ordina_stabile(v, func(a: float, b: float) -> float: return b - a):
			diversi += 1
	uguale("i valori in ordine decrescente sono gli stessi dell'ordinamento stabile", 0, diversi)


## Il sorteggio dei gironi confrontato con la prova di tutte le combinazioni, girone per girone.
func test_sorteggio_dei_gironi() -> void:
	var r: Rng = Rng.new(13)
	for caso in 3:
		var forza: Dictionary = {}
		var gruppo: Dictionary = {}
		var nomi: Array = []
		for i in 16:
			var n: String = "S%02d" % i
			nomi.append(n)
			forza[n] = 60.0 + (floorf(r.prossimo() * 8.0) if caso == 0 else r.prossimo() * 25.0)
			gruppo[n] = "g%d" % int(r.prossimo() * [4.0, 3.0, 1.0][caso])
		var n16: Dictionary = Torneo16.begin({"rate": func(t: String) -> float: return forza[t], "grp": func(t: String) -> String: return gruppo[t]}, nomi, "S00")
		uguale("caso %d: stessi gironi della prova completa" % caso, str(_gironi_attesi(n16["seed"], forza, gruppo)), str(n16["pools"]))


func _gironi_attesi(teste: Array, forza: Dictionary, gruppo: Dictionary) -> Array:
	var ordini: Array = Torneo16.perms(4)
	var migliore: float = INF
	var out: Array = []
	for a: Array in ordini:
		for b: Array in ordini:
			for c: Array in ordini:
				var gironi: Array = [[teste[0]], [teste[1]], [teste[2]], [teste[3]]]
				for i in 4:
					gironi[a[i]].append(teste[4 + i])
				for i in 4:
					gironi[b[i]].append(teste[8 + i])
				for i in 4:
					gironi[c[i]].append(teste[12 + i])
				var doppi: int = 0
				var somme: Array[float] = []
				for g: Array in gironi:
					var visti: Dictionary = {}
					var s: float = 0.0
					for t: String in g:
						visti[gruppo[t]] = true
						s += forza[t]
					doppi += 4 - visti.size()
					somme.append(s)
				var media: float = (somme[0] + somme[1] + somme[2] + somme[3]) / 4.0
				var voto: float = 0.0
				for s: float in somme:
					voto += (s - media) * (s - media)
				voto = float(doppi) * 1.0e9 + voto
				if voto < migliore:
					migliore = voto
					out = gironi
	return out


func test_numeri_interi_e_codifica() -> void:
	var tipizzato: Array[float] = [1.0, 2.5]
	var con_tipi: Dictionary[String, float] = {"a": 3.0, "b": 0.5}
	var dati: Dictionary = {"i": 4.0, "d": 1.0 / 3.0, "zero": -0.0, "inf": INF, "grande": 9007199254740992.0, "l": [1.0, [2.0, {"x": 7.0}]], "t": tipizzato, "m": con_tipi, "s": "§d:0000", "n": null, 5: true}
	var prima: PackedByteArray = var_to_bytes(dati)
	var interi: Dictionary = Js.interi(dati)
	ok("i valori interi diventano int, gli altri restano", interi["i"] is int and interi["d"] is float and interi["inf"] is float and interi["grande"] is float and interi["l"][1][1]["x"] is int)
	ok("anche dentro liste e dizionari con il tipo dichiarato", interi["t"][0] is int and interi["t"][1] == 2.5 and interi["m"]["a"] is int)
	Salvataggi.prepara("prova", dati, 1, "", true)
	Salvataggi.prepara("prova", dati, 1)
	ok("preparare un salvataggio non tocca lo stato del gioco", var_to_bytes(dati) == prima)
	var copia: Dictionary = dati.duplicate(true)
	ok("in sede da' lo stesso risultato della copia", var_to_bytes(Js.interi(interi.duplicate(true), true)) == var_to_bytes(interi) and Js.interi(copia, true)["l"][0] is int)
	dati.erase("t")   # nel file i tipi dichiarati non ci sono: tornano liste e dizionari semplici
	dati.erase("m")
	uguale("codifica e decodifica tornano ai dati di partenza", var_to_str(dati), var_to_str(Salvataggi.decodifica(Salvataggi.codifica(dati))))


func test_accenti() -> void:
	uguale("nomi con gli accenti", "Unicode Strasse aeoe O'Neil", Js.senza_accenti("Ünïcodé Straße æœ O'Neil"))
	uguale("un nome senza accenti resta com'e'", "Mario Rossi-Bianchi", Js.senza_accenti("Mario Rossi-Bianchi"))
	uguale("l'ordine alfabetico ignora gli accenti finche' puo'", ["Angelo", "Ángelo", "Anna"], ["Anna", "Ángelo", "Angelo"].reduce(func(a: Array, n: String) -> Array:
		a.append(n)
		a.sort_custom(func(x: String, y: String) -> bool: return Js.confronta_locale(x, y) < 0)
		return a, []))


## La carta di un pacchetto: la passata unica sul catalogo sceglie la stessa del metodo semplice (catalogo intero in ordine di distanza e poi di nome).
func test_carta_del_pacchetto() -> void:
	var rng: Rng = Rng.new(77)
	var catalogo: Array = CarteUt.catalogo()
	var prese: Dictionary = {}
	var diverse: int = 0
	for giro in 60:
		var ruolo: String = ["H", "C", "D"][giro % 3]
		var bersaglio: float = 40.0 + floorf(rng.prossimo() * 60.0)
		var ordinate: Array = catalogo.filter(func(x: Dictionary) -> bool: return x["ps"] == ruolo and not prese.has(x["c"]["full"]))
		ordinate = Js.ordina_stabile(ordinate, func(a: Dictionary, b: Dictionary) -> float:
			var d: float = absf(float(a["ov"]) - bersaglio) - absf(float(b["ov"]) - bersaglio)
			return d if d != 0.0 else (-1.0 if str(a["c"]["full"]) < str(b["c"]["full"]) else 1.0))
		var seme: int = int(rng.prossimo() * 100000.0)
		var atteso: String = ordinate[int(floorf(Rng.new(seme).prossimo() * float(mini(5, ordinate.size()))))]["c"]["full"]
		var carta: Dictionary = CarteUt.real_pick(ruolo, bersaglio, Rng.new(seme), prese)
		if carta["full"] != atteso:
			diverse += 1
		prese[atteso] = true
	uguale("60 carte estratte: le stesse del metodo semplice", 0, diverse)
	var tutte: Dictionary = {}
	for x: Dictionary in catalogo:
		tutte[x["c"]["full"]] = true
	ok("se le hai già tutte non c'è nessuna carta vera", CarteUt.real_pick("H", 70.0, Rng.new(1), tutte) == null)
