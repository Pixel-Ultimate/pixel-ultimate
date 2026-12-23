class_name CarteUt
extends RefCounted
## Le carte di Ultimate Team. PWA: utPlayer, utRar, utOppRoster, utPkQ, utPackSize, utPkRole, UT_PK_ROLES, UT_FIRST_ROLES (40-modalita/01-ultimate-team-simulazioni.js); utCatalog, utRealPick, utCardFor
## (40-modalita/06-ut-carte-reali.js).
## Le carte dei pacchetti sono giocatori veri dei campionati (Italia, USA, Belgio, Francia, Germania, Regno Unito, solo maschili): il catalogo si costruisce una volta sola dalle rose di tutti i club, con lo
## stesso seme di `Mondo.foreign_roster` («utcat»), scartando i giocatori inventati. Ogni pacchetto sceglie, per ruolo e rarita', un giocatore vero con l'Overall piu' vicino a quello estratto.

const UT_LETTERS: String = "ABCDEFGHILMNOPRSTVZ"
const UT_PK_ROLES: Array = ["H", "C", "H", "C", "D", "H", "C", "C", "D"]
## Le carte dei pacchetti non scendono sotto questo Overall: i giocatori veri piu' bassi vengono alzati (dopo la migrazione a Godot, decisione del proprietario).
const OVR_MINIMO: int = 42
const VICINI: int = 5   # quante carte vere si tengono in lizza per ogni estrazione (real_pick)
const UT_FIRST_N: int = 14   # il primo pacchetto in assoluto: due linee intere
const UT_FIRST_ROLES: Array = ["H", "H", "H", "H", "H", "C", "C", "C", "C", "C", "C", "D", "D", "D"]

static var _catalogo: Array = []
static var _catalogo_solo_pwa: bool = false   # con quali regole e' stato costruito: se cambiano (le prove di parita' le spengono) si ricostruisce
static var _club: Array = []   # i club ancora da leggere durante la preparazione a passi
static var _fatti: int = 0
static var _visti: Dictionary = {}
static var _in_corso: Array = []
static var _marca: RegEx = null


## PWA: utPlayer(role,ovr,rng). Una carta inventata (se il catalogo dei giocatori veri non basta e per le squadre avversarie).
static func ut_player(role: String, ovr: float, rng: Rng) -> Dictionary:
	var nomi: Array = Dati.generazione()["nomi"]
	var nm: String = "%s %s." % [nomi[int(floorf(rng.prossimo() * nomi.size()))], UT_LETTERS[int(floorf(rng.prossimo() * UT_LETTERS.length()))]]
	var st: Dictionary = StatisticheDaOverall.ut_stats(role, ovr, rng)
	var r: String = "H" if role == "H" else "C"   # carte specializzate: Handler, Cutter e Defender (un cutter costruito per difendere)
	var age: int = 18 + int(floorf(rng.prossimo() * 14.0))
	var carta: Dictionary = {"n": nm, "full": nm, "label": nm, "gen": true, "r": r, "age": age, "tl": 99, "tf": 99, "tv": 99, "s": st, "trait": Tratti.trait_for(nm, st, r), "up": 0}
	if role == "D" and not RegolePwa.solo_pwa:
		carta["pos"] = "D"
	carta["ovr"] = Overall.ovr(carta)
	return carta


## PWA: utRar(o). La rarita' di una carta secondo l'Overall: [nome, chiave].
static func ut_rar(o: int) -> Array:
	if o >= 90:
		return ["Leggenda", "leg"]
	if o >= 80:
		return ["Epico", "epi"]
	if o >= 65:
		return ["Raro", "rar"]
	if o >= 50:
		return ["Non comune", "unc"]
	return ["Comune", "com"]


## PWA: utPkQ(v). La qualita' (0-6) di un pacchetto in attesa (un numero: qualita' + 10 x carte + 100 x ruolo).
static func ut_pk_q(v: int) -> int:
	return clampi(v % 10, 0, 6)


## PWA: utPackSize(v). Le carte di un pacchetto: 14 il primo in assoluto, poi 5 (a meno che il numero dica altro).
static func ut_pack_size(v: int, collezione_vuota: bool) -> int:
	var n: int = (v % 100) / 10
	return n if n != 0 else (UT_FIRST_N if collezione_vuota else 5)


## PWA: utPkRole(v). 0 misto, 1 solo Handler, 2 solo Cutter, 3 accessori, 4 eroi.
static func ut_pk_role(v: int) -> int:
	return (v / 100) % 10


## PWA: utOppRoster(power,seed). La squadra avversaria del turno: 7 titolari con media esatta = forza del turno, 7 di panchina piu' deboli.
static func ut_opp_roster(power: float, seed_str: String) -> Array:
	var rng: Rng = Rng.new(Js.hash_str(seed_str))
	var v: Array = []
	var roles: Array = ["H", "H", "H", "C", "C", "C", "C"]
	var tot: float = 0.0
	for i in 7:
		var a: float = rng.prossimo()
		var b: float = rng.prossimo()
		var c: float = rng.prossimo()
		var x: float = (a + b + c - 1.5) * 3.0
		v.append(x)
		tot += x
	var out: Array = []
	for i in 7:
		out.append(ut_player(roles[i], clampf(power + v[i] - tot / 7.0, 30.0, 99.0), rng))
	for i in 7:
		out.append(ut_player("H" if i < 3 else "C", clampf(power - 12.0 + (rng.prossimo() - 0.5) * 10.0, 30.0, 99.0), rng))
	return out


## PWA: utCatalog(). I giocatori veri dei campionati: [{c (la carta), ps (ruolo H/C/D), ov (Overall)}], costruito una volta. Le rose non dipendono dalla carriera aperta.
## Se la preparazione a passi (`prepara`) non e' finita la completa qui: il risultato e' lo stesso.
static func catalogo() -> Array:
	while not prepara(1000):
		pass
	return _catalogo


## Un catalogo già costruito con le regole attuali (le build lo preparano: CalcoliPronti). Sostituisce la costruzione a passi,
## che darebbe lo stesso risultato; un catalogo vuoto non cambia niente.
static func usa_catalogo(pronto_da_build: Array) -> void:
	if pronto() or pronto_da_build.is_empty():
		return
	if SostituzioniAtleti.attive():
		return
	_catalogo = pronto_da_build
	_catalogo_solo_pwa = RegolePwa.solo_pwa
	_club = []
	_visti = {}
	_in_corso = []


static func pronto() -> bool:
	return not _catalogo.is_empty() and _catalogo_solo_pwa == RegolePwa.solo_pwa


## Costruisce il catalogo un po' alla volta (`quanti` passi a chiamata), per non fermare il telefono per secondi: chi apre Ultimate Team la chiama a ogni fotogramma. Vero quando e' pronto.
static func prepara(quanti: int) -> bool:
	if not _catalogo.is_empty():
		if _catalogo_solo_pwa == RegolePwa.solo_pwa:
			return true
		_catalogo = []   # costruito con altre regole (alzato al minimo o no): si rifa'
		_club = []
	if _club.is_empty():
		_catalogo_solo_pwa = RegolePwa.solo_pwa
		_club = Mondo.all_clubs(StatoCarriera.new())
		_fatti = 0
		_visti = {}
		_in_corso = []
	for i in quanti:
		if _fatti == _club.size():
			break
		# Le rose italiane usano la mappa completa: la sua preparazione consuma un passo.
		if not Precocita.pronta() and Dati.italia()["real"].has(_club[_fatti]) and not Precocita.prepara_passo():
			continue
		_aggiungi_club(_club[_fatti])
		_fatti += 1
	if _fatti < _club.size():
		return false
	_catalogo = _in_corso
	_club = []
	_visti = {}
	_in_corso = []
	return true


static func _aggiungi_club(n: Variant) -> void:
	var ro: Array = Mondo.foreign_roster(n, "utcat", 1)
	for o in ro:
		if o == null or Js.vero(o.get("gen")) or o.get("s") == null:
			continue
		var full: String = str(o["full"]) if Js.vero(o.get("full")) else (str(o["label"]) if Js.vero(o.get("label")) else str(o["n"]))
		if _ha_marca_generato(full) or _visti.has(full):   # chi sta in due leghe compare una volta sola
			continue
		var r: String = "H" if o.get("r") == "H" else "C"
		var age: int = int(o.get("age", 0)) if int(o.get("age", 0)) != 0 else 24
		var c: Dictionary = {"n": o["n"], "full": full, "label": o["label"] if Js.vero(o.get("label")) else o["n"], "sur": o.get("sur"), "gen": false, "r": r, "age": age, "tl": 99, "tf": 99, "tv": 99,
				"s": (o["s"] as Dictionary).duplicate(), "trait": o.get("trait"), "pos": o.get("pos"), "up": 0, "cl": n, "f": Js.vero(o.get("f"))}
		if not RegolePwa.solo_pwa and n == Italia.FOTTA_DEFENSE and full == Italia.CRISAFULLI:
			c["s"] = StatisticheDaOverall.ut_stats("D", 98, Rng.da_testo("utcat|" + Identita.seme(full)))
			c["trait"] = Tratti.trait_for(full, c["s"], r)
		c["ovr"] = Overall.ovr(c)
		if not RegolePwa.solo_pwa:   # differenza voluta (docs/DIFFERENZE-NOTE.md); le prove di parita' la spengono
			_alza_al_minimo(c)
		_visti[full] = true
		_in_corso.append({"c": c, "ps": Overall.pos_of(c), "ov": c["ovr"]})


## Un'unita' in piu' a tutte le statistiche (fino a 99) finche' l'Overall non arriva al minimo delle carte dei pacchetti.
static func _alza_al_minimo(c: Dictionary) -> void:
	# I pesi sommano a uno. Finché nessuna statistica supera 99,
	# si possono accorpare gli incrementi lasciando l'ultimo arrotondamento
	# al calcolo esatto. Con valori frazionari resta il percorso ordinario.
	var giri: int = 0
	if int(c["ovr"]) < OVR_MINIMO - 2:
		var salto: int = mini(59, OVR_MINIMO - int(c["ovr"]) - 1)
		for k in Overall.KEYS:
			var v: Variant = c["s"][k]
			if not v is int:
				salto = 0
				break
			salto = mini(salto, 99 - int(v))
		if salto > 0:
			for k in Overall.KEYS:
				c["s"][k] += salto
			c["ovr"] = Overall.ovr(c)
			giri = salto
	while int(c["ovr"]) < OVR_MINIMO and giri < 60:
		for k in Overall.KEYS:
			c["s"][k] = mini(99, int(c["s"][k]) + 1)
		c["ovr"] = Overall.ovr(c)
		giri += 1


## /\\(g\\d+\\)/.test(full): i giocatori «generati» dei dati hanno un marcatore (g1), (g2)... nel nome.
static func _ha_marca_generato(full: String) -> bool:
	if _marca == null:
		_marca = RegEx.create_from_string("\\(g\\d+\\)")
	return _marca.search(full) != null


## PWA: utRealPick(ps,target,rng,taken). Un giocatore vero di ruolo ps con l'Overall vicino a target: uno a caso tra i 5 piu' vicini che non hai gia'. Null se non ce n'e'.
static func real_pick(ps: String, target: float, rng: Rng, taken: Dictionary) -> Variant:
	# Una sola passata che tiene i piu' vicini, invece di mettere in ordine tutto il catalogo (migliaia di carte) a ogni carta estratta. A parita' di distanza vale il nome.
	var cand: Array = []
	var distanze: PackedFloat64Array = []
	for x: Dictionary in catalogo():
		if x["ps"] != ps:
			continue
		var d: float = absf(float(x["ov"]) - target)
		var i: int = cand.size()
		if i == VICINI and d > distanze[i - 1]:
			continue
		var nome: String = x["c"]["full"]
		if taken.has(nome):
			continue
		while i > 0 and (d < distanze[i - 1] or (d == distanze[i - 1] and nome < str(cand[i - 1]["c"]["full"]))):
			i -= 1
		if i == VICINI:
			continue
		cand.insert(i, x)
		distanze.insert(i, d)
		if cand.size() > VICINI:
			cand.pop_back()
			distanze.resize(VICINI)
	if cand.is_empty():
		return null
	var x: Dictionary = cand[int(floorf(rng.prossimo() * float(cand.size())))]
	var out: Dictionary = (x["c"] as Dictionary).duplicate()
	out["s"] = (x["c"]["s"] as Dictionary).duplicate()
	return out


## PWA: utCardFor(role,ovr0,rng,taken). La carta di un pacchetto: giocatore vero; se il catalogo non basta (tutti gia' posseduti) resta quella inventata.
static func card_for(role: String, ovr0: float, rng: Rng, taken: Dictionary) -> Dictionary:
	var c: Variant = real_pick("H" if role == "H" else ("D" if role == "D" else "C"), ovr0, rng, taken)
	if c == null:
		c = ut_player(role, ovr0 if RegolePwa.solo_pwa else maxf(ovr0, float(OVR_MINIMO)), rng)
	taken[c["full"]] = true
	return c
