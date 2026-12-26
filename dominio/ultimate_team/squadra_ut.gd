class_name UltimateTeam
extends RefCounted
## Ultimate Team: la squadra, i pacchetti, il torneo contro il computer, il Negozio e gli obiettivi (la parte di calcolo; le schermate sono nell'app). PWA: UT, utSave/utLoad (parte), utOpps, utAuto, utPower,
## utMakePack, utRecord, utGrowCards, UT_OBJ, UT_SHOP, UT_SELL, UT_POWERS, UT_ROUNDS, UT_TO, UT_DIFF (40-modalita/01-ultimate-team-simulazioni.js, 05-ut-negozio.js).
## Lo stato e' un `Dictionary` come nella PWA (stesse chiavi): col (carte), sel (indici dei 7 titolari), manual, round (0-5, 6 = vinto), tid (torneo), packs (pacchetti in attesa: numeri), st (play, won, out),
## res (testo dell'ultimo esito), coins, stat {w, t, up}, claimed {obiettivo: true}, pity, d (difficolta' 0-3), eq (equipaggiamento), ms/mse (traguardi di punti di Real player), rp (squadra online).
## Il caso e' sempre un `Rng` passato da chi chiama (nella PWA e' Math.random).

const UT_POWERS: Array = [50, 58, 64, 72, 84, 98]
const UT_ROUNDS: Array = ["Trentaduesimi", "Sedicesimi", "Ottavi", "Quarti", "Semifinale", "Finale"]
const UT_TO: Array = ["ai trentaduesimi di finale", "ai sedicesimi di finale", "agli ottavi di finale", "ai quarti di finale", "in semifinale", "in finale"]
const UT_SELL: Dictionary = {"com": 4, "unc": 8, "rar": 20, "epi": 55, "leg": 140}   # gettoni per una carta scartata
const UT_DIFF: Array = [
	{"name": "Facile", "txt": "L’IA avversaria gioca come sempre."},
	{"name": "Medio", "txt": "L’IA avversaria sceglie e reagisce un po’ meglio."},
	{"name": "Difficile", "txt": "L’IA avversaria sceglie e reagisce molto meglio."},
	{"name": "Estrema", "txt": "Ancora più attenta del Difficile, e la traiettoria del lancio si vede solo all’inizio (un breve tratto tratteggiato)."},
]
const UT_SAVE_V: int = 2


## PWA: UT (stato iniziale, come in utLoad).
static func nuovo() -> Dictionary:
	return {"on": false, "d": 0, "manual": false, "col": [], "sel": [], "round": 0, "tid": 0, "packs": [], "st": "play", "res": "", "opp": [], "stage": "closed", "cur": [], "coins": 0,
			"stat": {"w": 0, "t": 0, "up": 0}, "claimed": {}, "mode": "sel", "pity": 0, "rp": false, "hm": false, "ms": 0, "mse": 0, "msh": 0, "hc": {}, "eq": EquipaggiamentoUt.eq_init()}


## PWA: utSave() (parte): il contenuto salvato di una squadra (il solo torneo contro il computer e Real player; i Superpoteri hanno il loro, `ut_eroi`).
static func a_dizionario(ut: Dictionary) -> Dictionary:
	var dati := {"v": UT_SAVE_V, "ms": int(ut.get("ms", 0)), "d": ut["d"], "manual": ut["manual"], "col": ut["col"], "sel": ut["sel"], "round": ut["round"], "tid": ut["tid"], "packs": ut["packs"], "st": ut["st"],
			"res": ut["res"], "coins": ut["coins"], "stat": ut["stat"], "claimed": ut["claimed"], "pity": int(ut.get("pity", 0)), "eq": ut["eq"], "mse": int(ut.get("mse", 0))}
	if ut.has("selD"):
		dati["selD"] = ut.selD
	return dati


static func difesa(ut: Dictionary) -> Array:
	return ut.get("selD", ut.sel)


static func completa(ut: Dictionary) -> bool:
	return ut.sel.size() == 7 and difesa(ut).size() == 7


static func da_dizionario(o: Variant) -> Dictionary:
	var ut: Dictionary = nuovo()
	if not (o is Dictionary) or not (o.get("col") is Array):
		return ut
	ut["col"] = SostituzioniAtleti.collezione(Identita.aggiorna(o["col"]))   # le carte prese prima della sostituzione dei nomi (dati/identita.gd)
	var sel: Array = []
	for i in (o.get("sel", []) as Array):
		if sel.size() < 7 and not sel.has(int(i)) and int(i) >= 0 and int(i) < ut["col"].size():
			sel.append(int(i))
	ut["sel"] = sel
	if o.get("selD") is Array:
		ut.selD = []
		for i in o.selD:
			if (i is int or i is float) and int(i) >= 0 and int(i) < ut.col.size() and ut.selD.size() < 7 and not ut.selD.has(int(i)):
				ut.selD.append(int(i))
	ut["manual"] = Js.vero(o.get("manual"))
	ut["eq"] = EquipaggiamentoUt.eq_init(o.get("eq"))
	for c in ut["col"]:
		c.erase("hk")
		c["ovr"] = Overall.ovr(c)   # salvataggi precedenti: il valore delle carte diventa l'Overall nel ruolo
		if not c.has("trait"):
			c["trait"] = Tratti.trait_for(str(c.get("full", c.get("n"))), c["s"], c["r"])
		c["up"] = int(c.get("up", 0))
	ut["coins"] = int(o.get("coins", 0))
	var stat: Dictionary = {"w": 0, "t": 0, "up": 0}
	if o.get("stat") is Dictionary:
		stat.merge(o["stat"], true)
	ut["stat"] = stat
	var d: int = int(o.get("d", 0))
	ut["d"] = d if (d >= 0 and d < 4) else 0
	ut["round"] = int(o.get("round", 0))
	ut["tid"] = int(o.get("tid", 0))
	ut["packs"] = o.get("packs", [])
	ut["st"] = str(o.get("st", "play")) if o.get("st") else "play"
	ut["res"] = str(o.get("res", "")) if o.get("res") else ""
	ut["claimed"] = o.get("claimed", {}) if o.get("claimed") is Dictionary else {}
	ut["pity"] = int(o.get("pity", 0))
	ut["ms"] = int(o.get("ms", 0))
	ut["mse"] = int(o.get("mse", 0))
	if int(ut["tid"]) != 0:
		ut_opps(ut)
	return ut


## PWA: utOpps(). Le 6 avversarie del torneo: squadre vere scelte con un seme.
static func ut_opps(ut: Dictionary) -> void:
	var names: Array = (Dati.italia()["team"] as Dictionary).keys()
	var rng: Rng = Rng.new(Js.hash_str("utopp|%d" % int(ut["tid"])))
	var pick: Array = []
	while pick.size() < 6:
		var n: String = names[int(floorf(rng.prossimo() * names.size()))]
		if not pick.has(n):
			pick.append(n)
	var opp: Array = []
	for i in pick.size():
		opp.append({"name": pick[i], "power": UT_POWERS[i]})
	ut["opp"] = opp


## PWA: utEnter() (parte). La prima volta: il primo pacchetto e il primo torneo.
static func enter(ut: Dictionary) -> void:
	if (ut["col"] as Array).is_empty() and (ut["packs"] as Array).is_empty():
		ut["tid"] = 1
		ut["round"] = 0
		ut["st"] = "play"
		ut["packs"] = [0]
		ut["res"] = ""
		ut_opps(ut)


## PWA: utPower(). La forza della squadra: media degli Overall dei 7 titolari, con l'equipaggiamento indossato.
static func power(ut: Dictionary) -> int:
	var sel: Array = ut.sel + difesa(ut) if ut.has("selD") else ut.sel
	if sel.is_empty():
		return 0
	var t: float = 0.0
	for i in sel:
		t += Overall.ovr_x(EquipaggiamentoUt.eq_apply(ut["col"][i], ut["eq"]))
	return int(Js.arrotonda(t / float(sel.size())))


## PWA: utAuto(). I 3 migliori handler e i 4 migliori cutter.
static func auto(ut: Dictionary) -> void:
	var col: Array = ut["col"]
	var idx: Array = []
	for i in col.size():
		idx.append(i)
	idx = Js.ordina_stabile(idx, func(a: int, b: int) -> float: return float(col[b]["ovr"] - col[a]["ovr"]))
	var H: Array = idx.filter(func(i: int) -> bool: return col[i]["r"] == "H")
	var C: Array = idx.filter(func(i: int) -> bool: return col[i]["r"] == "C")
	var sel: Array = H.slice(0, 3) + C.slice(0, 4)
	if sel.size() < 7:
		sel = sel + idx.filter(func(i: int) -> bool: return not sel.has(i)).slice(0, 7 - sel.size())
	ut["sel"] = sel
	if not RegolePwa.solo_pwa:
		var punteggi := {}
		for i in idx:
			punteggi[i] = Overall.rate(col[i].s, "D") - (6 if sel.has(i) else 0)
		var ordine := Js.ordina_stabile(idx, func(a: int, b: int) -> float: return punteggi[b] - punteggi[a])
		var dif := ordine.filter(func(i: int) -> bool: return col[i].r == "H").slice(0, 2)
		ut.selD = dif + ordine.filter(func(i: int) -> bool: return not dif.has(i)).slice(0, 7 - dif.size())


## PWA: utMakePack(v). Le carte di un pacchetto di giocatori: rarita' (con le garanzie e il paracadute), poi giocatori veri dei campionati. Aggiorna il paracadute.
static func make_pack(ut: Dictionary, v: int, rng: Rng) -> Array:
	var col_vuota: bool = (ut["col"] as Array).is_empty()
	var q: int = CarteUt.ut_pk_q(v)
	var n: int = CarteUt.ut_pack_size(v, col_vuota)
	var pr: int = CarteUt.ut_pk_role(v)
	var roles: Array
	if pr != 0:
		roles = []
		for i in n:
			roles.append("H" if pr == 1 else "C")
	elif n == CarteUt.UT_FIRST_N:
		roles = CarteUt.UT_FIRST_ROLES
	else:
		roles = CarteUt.UT_PK_ROLES.slice(0, n)
	var pk: Dictionary = PacchettiUt.ut_pack_tiers(q, roles.size(), int(ut.get("pity", 0)), rng)
	ut["pity"] = pk["pity"]
	var tiers: Array = Js.ordina_v8(pk["tiers"], func(_a: int, _b: int) -> float: return rng.prossimo() - 0.5)   # la rarita' non dipende dal ruolo
	var taken: Dictionary = {}
	for c in ut["col"]:
		taken[c["full"]] = true   # giocatori veri dei campionati: non si ripete chi hai gia'
	var out: Array = []
	for i in roles.size():
		out.append(CarteUt.card_for(roles[i], float(PacchettiUt.ut_tier_ovr(tiers[i], rng)), rng, taken))
	return Js.ordina_stabile(out, func(a: Dictionary, b: Dictionary) -> float: return float(a["ovr"] - b["ovr"]))


## PWA: pkOpen() (parte dei dati). Apre il primo pacchetto in attesa: le carte entrano subito nella collezione. Ritorna le carte (o gli accessori) da mostrare.
static func open_pack(ut: Dictionary, rng: Rng) -> Array:
	var v: int = int((ut["packs"] as Array).pop_front())
	ut["eqMsg"] = ""
	ut["pkQ"] = v
	if CarteUt.ut_pk_role(v) == EquipaggiamentoUt.EQ_PK:
		ut["cur"] = EquipaggiamentoUt.ut_eq_open(ut, v, rng)   # accessori
	elif CarteUt.ut_pk_role(v) == EroiUt.HERO_PK:
		ut["cur"] = EroiUt.ut_hero_open(ut, v, rng)   # carte eroe dei Superpoteri
	else:
		ut["cur"] = make_pack(ut, v, rng)
		for p in ut["cur"]:
			p["isNew"] = true
			ut["col"].append(p)
		if not ut["manual"] or (ut.col.size() <= 7 and not completa(ut)):
			auto(ut)   # finche' non scegli tu i titolari, restano i migliori 7
	return ut["cur"]


## PWA: utGrowCards(). Crescita lenta delle carte che giocano: ogni 4 partite da titolare +1 alla statistica migliore ancora sotto il massimo (fino a +4 in tutto). Ritorna i nomi di chi e' cresciuto.
static func grow_cards(ut: Dictionary) -> Array:
	var out: Array = []
	var impiegati: Array = ut.sel.duplicate()
	for j in difesa(ut):
		if not impiegati.has(j):
			impiegati.append(j)
	for i in impiegati:
		var p: Variant = ut["col"][i] if i < ut["col"].size() else null
		if p == null:
			continue
		p["gm"] = int(p.get("gm", 0)) + 1
		if p["gm"] % 4 == 0 and int(p.get("gu", 0)) < 4:
			var ks: Array = Overall.KEYS.filter(func(k: String) -> bool: return p["s"][k] < 90)
			ks = Js.ordina_stabile(ks, func(a: String, b: String) -> float: return float(p["s"][b] - p["s"][a]))
			if not ks.is_empty():
				p["s"][ks[0]] += 1
				p["gu"] = int(p.get("gu", 0)) + 1
				p["ovr"] = Overall.ovr(p)
				out.append(p["n"])
	return out


## PWA: utRecord(win). Dopo una partita del torneo: gettoni, avanzamento, pacchetti premio. Ritorna il testo dell'esito.
static func record(ut: Dictionary, win: bool) -> String:
	var r: int = int(ut["round"])
	var gain: int = 40 + 15 * r if win else 15
	ut["coins"] = int(ut["coins"]) + gain
	EquipaggiamentoUt.gemme_partita(ut["eq"], win)
	if win:
		ut["stat"]["w"] = int(ut["stat"]["w"]) + 1
		if r >= 5:
			ut["stat"]["t"] = int(ut["stat"]["t"]) + 1
	var grown: Array = grow_cards(ut)
	var res: String
	if win:
		if r >= 5:
			ut["st"] = "won"
			ut["round"] = 6
			ut["packs"].append(6)
			ut["packs"].append(EquipaggiamentoUt.eq_code(4, 2))
			res = "Campioni! Hai vinto il torneo e ottieni il Super pacchetto e un pacchetto equipaggiamento."
		else:
			ut["round"] = r + 1
			ut["packs"].append(r + 1)
			res = "Passi %s: hai ottenuto un nuovo pacchetto." % UT_TO[r + 1]
	else:
		ut["st"] = "out"
		res = "Eliminati %s. Puoi iniziare un nuovo torneo e tenere i tuoi giocatori." % UT_TO[r]
	res += " +%d gettoni." % gain
	if not grown.is_empty():
		res += " %s giocando." % ((str(grown[0]) + " è cresciuto") if grown.size() == 1 else "%d carte sono cresciute" % grown.size())
	ut["res"] = res
	return res


## PWA: uNew. Un nuovo torneo (si tengono i giocatori): un pacchetto base e nuove avversarie.
static func nuovo_torneo(ut: Dictionary) -> void:
	ut["tid"] = int(ut["tid"]) + 1
	ut["round"] = 0
	ut["st"] = "play"
	ut["res"] = ""
	ut["packs"].append(0)
	ut_opps(ut)


## PWA: simUTMatch(). La partita simulata del turno: ritorna {win, a, b, msg, opp} oppure {} se non si puo' giocare.
static func sim_match(ut: Dictionary, rng: Rng) -> Dictionary:
	if not completa(ut) or ut["st"] != "play" or not (ut["packs"] as Array).is_empty():
		return {}
	var o: Dictionary = ut["opp"][int(ut["round"])]
	var t: float = 0.0
	for i in ut.sel + difesa(ut):
		t += Potenza.mean9(EquipaggiamentoUt.eq_apply(ut["col"][i], ut["eq"]))
	var my: float = t / 14.0
	var plus: float = float(Punto.DIFF_PLUS[clampi(int(ut["d"]), 0, 3)])
	var r: Dictionary = PartiteSimulate.sim_match(rng, my, float(o["power"]) + plus, int(ut["d"]))
	var win: bool = r["a"] > r["b"]
	return {"win": win, "a": r["a"], "b": r["b"], "opp": o, "msg": record(ut, win)}


## PWA: utUpLock(). In Real player i potenziamenti si sbloccano al primo traguardo (1100 punti).
static func up_lock(ut: Dictionary) -> bool:
	return Js.vero(ut.get("rp")) and int(ut.get("ms", 0)) < 1


## Potenzia una carta con un potenziamento di linea (PWA: gestore di #tmUp). Ritorna il testo, o "" se non si puo'.
static func potenzia(ut: Dictionary, i: int, l: String) -> String:
	if i < 0 or i >= (ut["col"] as Array).size():
		return ""
	var p: Dictionary = ut["col"][i]
	var c: int = PacchettiUt.ut_up_cost(p)
	if up_lock(ut) or PacchettiUt.ut_up_why(p, l) != "" or int(ut["coins"]) < c:
		return ""
	ut["coins"] = int(ut["coins"]) - c
	PacchettiUt.ut_do_up(p, l)
	ut["stat"]["up"] = int(ut["stat"]["up"]) + 1
	return "%s potenziato (%s): ora vale %d." % [p["n"], PacchettiUt.UT_LINES[l]["n"], p["ovr"]]


## Scarta una riserva e recupera gettoni (PWA: gestore di #tmList in modalita' «del»). Ritorna il testo.
static func scarta(ut: Dictionary, i: int) -> String:
	var col: Array = ut["col"]
	if i < 0 or i >= col.size():
		return ""
	var p: Dictionary = col[i]
	if ut.sel.has(i) or difesa(ut).has(i):
		return "i titolari non si scartano: toglilo prima dai titolari."
	if col.size() <= 7:
		return "servono almeno 7 giocatori."
	var g: int = int(UT_SELL[CarteUt.ut_rar(int(p["ovr"]))[1]])
	ut["coins"] = int(ut["coins"]) + g
	col.remove_at(i)
	if ut.has("selD"):
		ut.selD = ut.selD.map(func(x: int) -> int: return x - 1 if x > i else x)
	ut["sel"] = (ut["sel"] as Array).map(func(x: int) -> int: return x - 1 if x > i else x)
	return "%s scartato: +%d gettoni." % [p["n"], g]


## Mette o toglie un giocatore dai titolari (PWA: gestore di #tmList in modalita' «sel»). Ritorna il testo (vuoto se tutto bene).
static func titolare(ut: Dictionary, i: int, linea: String = "sel") -> String:
	if i < 0 or i >= ut.col.size() or linea not in ["sel", "selD"]:
		return "Selezione non valida"
	if not ut.has("selD") and not RegolePwa.solo_pwa:
		ut.selD = ut.sel.duplicate()
	var sel: Array = ut[linea]
	var k: int = sel.find(i)
	ut["manual"] = true
	if k >= 0:
		sel.remove_at(k)
	elif sel.size() < 7:
		sel.append(i)
	else:
		return "hai già 7 titolari: togline uno prima di aggiungerne un altro."
	return ""


# ---- obiettivi ----

## PWA: UT_OBJ. Gli obiettivi: {id, txt, rw}; si riscuotono con `riscuoti`.
const UT_OBJ: Array = [
	{"id": "w3", "txt": "Vinci 3 partite", "rw": 60},
	{"id": "w10", "txt": "Vinci 10 partite", "rw": 150},
	{"id": "rare7", "txt": "Schiera 7 titolari Rari o migliori", "rw": 80},
	{"id": "col25", "txt": "Colleziona 25 giocatori", "rw": 50},
	{"id": "up5", "txt": "Potenzia le tue carte 5 volte", "rw": 60},
	{"id": "cup", "txt": "Vinci un torneo", "rw": 200},
]


## PWA: UT_OBJ[].ok().
static func obj_ok(ut: Dictionary, id: String) -> bool:
	var col: Array = ut["col"]
	var sel: Array = ut["sel"]
	match id:
		"w3":
			return int(ut["stat"]["w"]) >= 3
		"w10":
			return int(ut["stat"]["w"]) >= 10
		"rare7":
			return sel.size() == 7 and sel.all(func(i: int) -> bool: return i < col.size() and col[i]["ovr"] >= 65)
		"col25":
			return col.size() >= 25
		"up5":
			return int(ut["stat"]["up"]) >= 5
		"cup":
			return int(ut["stat"]["t"]) >= 1
	return false


## PWA: UT_OBJ[].pr(). L'avanzamento («2/3»).
static func obj_pr(ut: Dictionary, id: String) -> String:
	var col: Array = ut["col"]
	var sel: Array = ut["sel"]
	match id:
		"w3":
			return "%d/3" % mini(3, int(ut["stat"]["w"]))
		"w10":
			return "%d/10" % mini(10, int(ut["stat"]["w"]))
		"rare7":
			return "%d/7" % sel.filter(func(i: int) -> bool: return i < col.size() and col[i]["ovr"] >= 65).size()
		"col25":
			return "%d/25" % mini(25, col.size())
		"up5":
			return "%d/5" % mini(5, int(ut["stat"]["up"]))
		"cup":
			return "%d/1" % mini(1, int(ut["stat"]["t"]))
	return ""


## Riscuote un obiettivo raggiunto (PWA: gestore di #uObj). Ritorna il testo, o "" se non si puo'.
static func riscuoti(ut: Dictionary, id: String) -> String:
	for o in UT_OBJ:
		if o["id"] == id:
			if ut["claimed"].get(id) or not obj_ok(ut, id):
				return ""
			ut["claimed"][id] = true
			ut["coins"] = int(ut["coins"]) + int(o["rw"])
			ut["res"] = "Obiettivo raggiunto: +%d gettoni." % int(o["rw"])
			return ut["res"]
	return ""


# ---- Negozio ----

## PWA: UT_SHOP. I pacchetti in vendita: prezzo [torneo contro il computer, Real player].
const UT_SHOP: Array = [
	{"k": "std", "n": "Pacchetto", "cards": 5, "code": 1, "q": 1, "role": "", "cost": [90, 130], "d": "5 carte: handler, cutter e defender. Più sono forti, più sono rare."},
	{"k": "oro", "n": "Pacchetto oro", "cards": 5, "code": 54, "q": 4, "role": "", "cost": [220, 320], "d": "5 carte con molte più probabilità di Rari, Epici e Leggende. Almeno un Raro garantito."},
	{"k": "han", "n": "Pacchetto Handler", "cards": 3, "code": 131, "q": 1, "role": "H", "cost": [65, 90], "d": "3 carte, tutte Handler: per costruire il tuo gioco al disco."},
	{"k": "cut", "n": "Pacchetto Cutter", "cards": 3, "code": 231, "q": 1, "role": "C", "cost": [65, 90], "d": "3 carte, tutte Cutter: per tagliare e correre in campo."},
	{"k": "eq", "n": "Pacchetto equipaggiamento", "cards": 2, "code": 321, "q": 1, "role": "E", "cost": [120, 160], "d": "2 accessori diversi che potenziano tutta la squadra. I doppioni diventano gettoni."},
]


const PREZZI_REAL: Dictionary = {"std": 300, "oro": 700, "han": 225, "cut": 225, "eq": 470}


## Il listino storico serve alla parità con la PWA. L’app usa quello ribilanciato per Real Player.
static func prezzo_pacchetto(ut: Dictionary, pacchetto: Dictionary) -> int:
	if not Js.vero(ut.get("rp")):
		return int(pacchetto["cost"][0])
	return int(pacchetto["cost"][1]) if RegolePwa.solo_pwa else int(PREZZI_REAL[pacchetto["k"]])


## PWA: utShopList(). In Superpoteri il Negozio vende solo skin.
static func shop_list(ut: Dictionary) -> Array:
	return [] if Js.vero(ut.get("hm")) else UT_SHOP


## PWA: gestore di #shList. Compra un pacchetto: i gettoni diventano un pacchetto in attesa. Ritorna false se non si puo'.
static func compra(ut: Dictionary, k: String, gratuito: bool = false) -> bool:
	for it in shop_list(ut):
		if it["k"] == k:
			var c: int = prezzo_pacchetto(ut, it)
			if not gratuito:
				if int(ut["coins"]) < c:
					return false
				ut["coins"] = int(ut["coins"]) - c
			ut["packs"].append(int(it["code"]))
			return true
	return false
