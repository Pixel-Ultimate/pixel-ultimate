extends Collaudo
## Cancello G2: la rosa di ogni club di ogni campionato, costruita da Godot con lo stesso seme, deve essere IDENTICA a quella della PWA
## (nomi, eta', ruolo, tratto, velocita' di crescita, talenti e 12 statistiche di ogni giocatore). Riferimenti: tests/riferimenti/rose_<lega>.json (tools/parita/genera-rose.js).

const LEGHE: Dictionary = {"it": "Italia (Serie A, B, C)"}


func area() -> String:
	return "campionati"


func livello() -> String:
	return "pr"


## Confronta due rose e restituisce la descrizione della prima differenza ("" se identiche).
static func prima_differenza(mia: Array, ref: Array) -> String:
	if mia.size() != ref.size():
		return "%d giocatori invece di %d" % [mia.size(), ref.size()]
	for i in mia.size():
		if not Riferimenti.conferma(mia[i], ref, i):
			var chiavi: Array[String] = []
			for k in (ref[i] as Dictionary).keys():
				if not mia[i].has(k) or not Riferimenti.conferma(mia[i][k], ref[i], k):
					chiavi.append("%s: %s invece di %s" % [k, str(mia[i].get(k)).left(40), str(ref[i][k]).left(40)])
			for k in (mia[i] as Dictionary).keys():
				if not ref[i].has(k):
					chiavi.append("campo in piu' %s" % k)
			return "giocatore %d (%s): %s" % [i, ref[i]["full"], "; ".join(chiavi).left(240)]
	return ""


func test_italia() -> void:
	var ref: Dictionary = Riferimenti.carica("rose_it")
	Precocita.azzera()
	var club_ok: int = 0
	var giocatori: int = 0
	var male: Array[String] = []
	for n in ref:
		var d: String = prima_differenza(Italia.rosa_anteprima(n), ref[n])
		giocatori += (ref[n] as Array).size()
		if d.is_empty():
			club_ok += 1
		elif male.size() < 4:
			male.append("%s: %s" % [n, d])
	ok("%s: %d club su %d con la rosa identica (%d giocatori)" % [LEGHE["it"], club_ok, ref.size(), giocatori], club_ok == ref.size(), "; ".join(male))
