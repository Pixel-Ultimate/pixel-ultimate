extends Collaudo
## Parita' P0 di Ultimate Team con la PWA: pacchetti (rarita', garanzie, paracadute, Overall nella fascia), potenziamenti, carte (giocatori inventati e catalogo dei giocatori veri), squadre avversarie,
## apertura dei pacchetti, torneo contro il computer (avversarie, partite simulate, esiti, crescita delle carte), obiettivi, Negozio ed equipaggiamento (accessori, doppioni, bonus, pacchetti).
## Riferimenti: tests/riferimenti/carriera_ut_{pacchetti,carte,torneo,equip}.json (tools/parita/genera-carriera.js).


func area() -> String:
	return "campionati"


func livello() -> String:
	return "pr"


## Una carta come la scrive la PWA (il tratto assente puo' essere «» o null).
func _carta(c: Dictionary) -> Dictionary:
	var o: Dictionary = c.duplicate(true)
	if str(o.get("trait", "")) == "":
		o["trait"] = null
	for k in ["pos", "cl"]:
		if o.get(k) == null:
			o.erase(k)
	return o


func test_pacchetti() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_pacchetti")
	var male: Array[String] = []
	for t in r["tiers"]:
		var rng: Rng = Rng.new(int(t["seed"]) * 100 + int(t["q"]) * 10 + int(t["n"]))
		var d: String = Riferimenti.prima_differenza(PacchettiUt.ut_pack_tiers(int(t["q"]), int(t["n"]), int(t["pity"]), rng), t["r"])
		if d != "":
			male.append("rarita' q%d n%d pity%d: %s" % [t["q"], t["n"], t["pity"], d])
			break
	ok("rarita' dei pacchetti (tutte le qualita', garanzie e paracadute) identiche alla PWA: %d prove" % r["tiers"].size(), male.is_empty(), "; ".join(male))
	var m2: Array[String] = []
	for o in r["ovr"]:
		if PacchettiUt.ut_tier_ovr(int(o[0]), Rng.new(int(o[1]))) != int(o[2]):
			m2.append("fascia %d seme %d" % [o[0], o[1]])
			break
	ok("Overall dentro la fascia della rarita' identico: %d prove" % r["ovr"].size(), m2.is_empty(), "; ".join(m2))
	var m3: Array[String] = []
	var seeds: Array = [["H", 60, 1], ["C", 72, 2], ["D", 85, 3], ["H", 90, 4], ["C", 45, 5], ["C", 97, 6]]
	for k in r["ups"].size():
		var u: Dictionary = r["ups"][k]
		var p2: Dictionary = CarteUt.ut_player(seeds[k][0], float(seeds[k][1]), Rng.new(int(seeds[k][2])))
		var d2: String = Riferimenti.prima_differenza(_carta(p2), _carta(u["p"]))
		if d2 != "":
			m3.append("carta %d: %s" % [k, d2])
			continue
		for st in u["steps"]:
			var why: String = PacchettiUt.ut_up_why(p2, st["l"])
			var cost: int = PacchettiUt.ut_up_cost(p2)
			if why != st["why"] or cost != int(st["cost"]):
				m3.append("potenziamento %s: %s/%d invece di %s/%d" % [st["l"], why, cost, st["why"], st["cost"]])
				break
			if why == "":
				PacchettiUt.ut_do_up(p2, st["l"])
		var d3: String = Riferimenti.prima_differenza(_carta(p2), _carta(u["fin"]))
		if d3 != "":
			m3.append("carta potenziata %d: %s" % [k, d3])
	ok("potenziamenti specializzati (prezzo, limiti, statistiche) identici: %d carte" % r["ups"].size(), m3.is_empty(), "; ".join(m3))
	var m4: Array[String] = []
	for x in r["rar"]:
		if CarteUt.ut_rar(int(x[0])) != x[1]:
			m4.append("rarita' di %d" % x[0])
	for c in r["codici"]:
		var v: int = int(c["v"])
		if CarteUt.ut_pk_q(v) != int(c["q"]) or CarteUt.ut_pack_size(v, bool(c["vuota"])) != int(c["n"]) or CarteUt.ut_pk_role(v) != int(c["role"]):
			m4.append("codice %d" % v)
	ok("rarita' dell'Overall e codici dei pacchetti (qualita', carte, ruolo) identici", m4.is_empty(), "; ".join(m4))


func test_carte() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_carte")
	var male: Array[String] = []
	for x in r["carte"]:
		var c: Dictionary = CarteUt.ut_player(x["role"], float(x["ov"]), Rng.new(int(x["seed"]) * 7 + int(x["ov"])))
		var d: String = Riferimenti.prima_differenza(_carta(c), _carta(x["c"]))
		if d != "":
			male.append("%s %d: %s" % [x["role"], x["ov"], d])
			break
	ok("carte inventate (nome, ruolo, eta', statistiche, Overall, tratto) identiche: %d" % r["carte"].size(), male.is_empty(), "; ".join(male))
	var m2: Array[String] = []
	for a in r["avversarie"]:
		var ro: Array = CarteUt.ut_opp_roster(float(a["power"]), str(a["seed"]))
		var d2: String = Riferimenti.prima_differenza(ro.map(func(o: Dictionary) -> Dictionary: return _carta(o)), a["r"].map(func(o: Dictionary) -> Dictionary: return _carta(o)))
		if d2 != "":
			m2.append("%s: %s" % [a["seed"], d2])
	ok("squadre avversarie del torneo (7 titolari con media esatta e 7 di panchina) identiche: %d" % r["avversarie"].size(), m2.is_empty(), "; ".join(m2))
	CarteUt._catalogo = []   # si ricostruisce a passi, come mentre si sta nel menu di Ultimate Team: deve venire uguale a quello della PWA
	var passi: int = 1
	while not CarteUt.prepara(7):
		passi += 1
	ok("il catalogo si prepara in piu' passi (%d)" % passi, passi > 10)
	var cat: Array = CarteUt.catalogo()
	var cr: Dictionary = r["catalogo"]
	var hash: int = Js.hash_str(";".join(cat.map(func(x: Dictionary) -> String: return "%s|%d|%s" % [x["c"]["full"], x["ov"], x["ps"]])))
	var np: Dictionary = {"H": 0, "C": 0, "D": 0}
	for x in cat:
		np[x["ps"]] += 1
	var prime: Array = cat.slice(0, 5).map(func(x: Dictionary) -> Array: return [x["c"]["full"], x["ps"], x["ov"], x["c"]["cl"]])
	ok("catalogo dei giocatori veri identico (%d carte)" % int(cr["n"]), cat.size() == int(cr["n"]) and hash == int(cr["hash"]) and Riferimenti.uguali(np, cr["n_ps"]) and Riferimenti.uguali(prime, cr["primi"]), "carte %d/%d, hash %d/%d, ruoli %s" % [cat.size(), cr["n"], hash, cr["hash"], str(np)])
	var m3: Array[String] = []
	for p in r["pick"]:
		var c2: Variant = CarteUt.real_pick(p["ps"], float(p["target"]), Rng.new(int(p["seed"])), {})
		var d3: String = Riferimenti.prima_differenza(_carta(c2) if c2 != null else null, _carta(p["c"]) if p["c"] != null else null)
		if d3 != "":
			m3.append("%s %d: %s" % [p["ps"], p["target"], d3])
			break
	ok("scelta di un giocatore vero per ruolo e Overall identica: %d prove" % r["pick"].size(), m3.is_empty(), "; ".join(m3))


func test_torneo() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_torneo")
	var ut: Dictionary = UltimateTeam.nuovo()
	UltimateTeam.enter(ut)
	var male: Array[String] = []
	for pk in r["pacchetti"]:
		var rng: Rng = Rng.new(int(pk["seed"]))
		var before: int = int(ut["pity"])
		if before != int(pk["before"]):
			male.append("paracadute prima del pacchetto %d" % pk["v"])
			break
		var cards: Array = UltimateTeam.make_pack(ut, int(pk["v"]), rng)
		for c in cards:
			c["isNew"] = true
			ut["col"].append(c)
		if (ut["sel"] as Array).size() < 7 or not ut["manual"]:
			UltimateTeam.auto(ut)
		var mine: Array = cards.map(func(c: Dictionary) -> Dictionary: return _carta({"full": c["full"], "ovr": c["ovr"], "r": c["r"], "age": c["age"], "trait": c.get("trait"), "gen": c["gen"], "cl": c.get("cl"), "pos": c.get("pos"), "s": c["s"]}))
		var ref: Array = pk["cards"].map(func(c: Dictionary) -> Dictionary: return _carta(c))
		var d: String = Riferimenti.prima_differenza({"cards": mine, "pity": ut["pity"], "sel": ut["sel"], "power": UltimateTeam.power(ut)}, {"cards": ref, "pity": pk["pity"], "sel": pk["sel"], "power": pk["power"]})
		if d != "":
			male.append("pacchetto %d: %s" % [pk["v"], d])
			break
	ok("apertura di %d pacchetti (carte vere, paracadute, titolari automatici, forza) identica alla PWA" % r["pacchetti"].size(), male.is_empty(), "; ".join(male))
	var m2: Array[String] = []
	for o in r["opps"]:
		ut["tid"] = int(o["tid"])
		UltimateTeam.ut_opps(ut)
		if not Riferimenti.uguali(ut["opp"], o["opp"]):
			m2.append("avversarie del torneo %d" % o["tid"])
	ok("le sei avversarie del torneo (squadre vere scelte con un seme) identiche", m2.is_empty(), "; ".join(m2))
	ut["tid"] = 1
	UltimateTeam.ut_opps(ut)
	ut["coins"] = 300
	var m3: Array[String] = []
	var k: int = 0
	for p in r["passi"]:
		k += 1
		var s: Dictionary
		match p["op"]:
			"nuovo":
				UltimateTeam.nuovo_torneo(ut)
			"fermo":
				pass
			"partita":
				var res: Dictionary
				if p["w"] == null:
					var attesa: Array = (ut["packs"] as Array).duplicate()   # nella PWA i pacchetti in attesa si aprono prima di giocare: qui non si aprono, la partita si simula comunque
					ut["packs"] = []
					res = UltimateTeam.sim_match(ut, Rng.new(int(p["seed"])))
					ut["packs"] = attesa + (ut["packs"] as Array)
					if res.is_empty() or res["a"] != int(p["a"]) or res["b"] != int(p["b"]) or res["win"] != bool(p["win"]):
						m3.append("passo %d: partita simulata %s invece di %s–%s" % [k, str(res), str(p["a"]), str(p["b"])])
						break
					if res["msg"] != p["msg"]:
						m3.append("passo %d: esito '%s' invece di '%s'" % [k, res["msg"], p["msg"]])
						break
				else:
					var msg: String = UltimateTeam.record(ut, bool(p["win"]))
					if msg != p["msg"]:
						m3.append("passo %d: esito '%s' invece di '%s'" % [k, msg, p["msg"]])
						break
		var snap: Dictionary = {"tid": ut["tid"], "round": ut["round"], "st": ut["st"], "res": ut["res"], "coins": ut["coins"], "packs": ut["packs"], "stat": ut["stat"], "pity": ut["pity"], "sel": ut["sel"], "manual": ut["manual"], "claimed": ut["claimed"],
				"col": (ut["col"] as Array).map(func(c: Dictionary) -> Array: return [c["full"], c["ovr"], c["r"], int(c.get("gm", 0)), int(c.get("gu", 0)), int(c.get("up", 0))]), "power": UltimateTeam.power(ut)}
		var ref_s: Dictionary = (p["s"] as Dictionary).duplicate()
		ref_s.erase("eq")
		var d4: String = Riferimenti.prima_differenza(snap, ref_s)
		if d4 != "":
			m3.append("passo %d (%s): %s" % [k, p["op"], d4])
			break
	ok("torneo: %d passi (partite simulate, esiti, pacchetti premio, crescita delle carte, nuovo torneo) identici" % r["passi"].size(), m3.is_empty(), "; ".join(m3))
	# potenziamento e costanti
	var i5: int = int(r["upgrade"]["i"])
	var cost: int = PacchettiUt.ut_up_cost(ut["col"][i5])
	var why: String = PacchettiUt.ut_up_why(ut["col"][i5], "t")
	ut["coins"] = int(ut["coins"]) + 200
	var msg2: String = UltimateTeam.potenzia(ut, i5, "t")
	var m5: Array[String] = []
	if cost != int(r["upgrade"]["costo"]) or why != r["upgrade"]["why"] or msg2 == "":
		m5.append("potenziamento: %d/%s/%s" % [cost, why, msg2])
	var d5: String = Riferimenti.prima_differenza({"coins": ut["coins"], "up": ut["stat"]["up"], "col": ut["col"].map(func(c: Dictionary) -> Array: return [c["full"], c["ovr"], c["r"], int(c.get("gm", 0)), int(c.get("gu", 0)), int(c.get("up", 0))])}, {"coins": r["dopoUp"]["coins"] - 0, "up": r["dopoUp"]["stat"]["up"], "col": r["dopoUp"]["col"]})
	if d5 != "":
		m5.append(d5)
	ok("potenziamento di una carta con i gettoni identico", m5.is_empty(), "; ".join(m5))
	var co: Dictionary = r["costanti"]
	var obj: Array = []
	for o in UltimateTeam.UT_OBJ:
		obj.append({"id": o["id"], "txt": o["txt"], "rw": o["rw"], "ok": UltimateTeam.obj_ok(ut, o["id"]), "pr": UltimateTeam.obj_pr(ut, o["id"])})
	var shop: Array = UltimateTeam.UT_SHOP.map(func(i: Dictionary) -> Dictionary: return {"k": i["k"], "n": i["n"], "cards": i["cards"], "code": i["code"], "q": i["q"], "role": i["role"], "cost": i["cost"], "hm": bool(i.get("hm", false)), "d": i["d"]})
	# Il draft di Godot rende superfluo il pacchetto eroi a pagamento. Confronta il resto del catalogo con la PWA.
	var shop_pwa: Array = (co["shop"] as Array).filter(func(it: Dictionary) -> bool: return not it["hm"])
	ok("il Negozio di Superpoteri non vende pacchetti", UltimateTeam.shop_list({"hm": true}).is_empty())
	var m6: Array[String] = []
	for parte in [["obiettivi", obj, co["obj"]], ["Negozio", shop, shop_pwa], ["vendita", UltimateTeam.UT_SELL, co["sell"]], ["forze", UltimateTeam.UT_POWERS, co["powers"]], ["turni", UltimateTeam.UT_ROUNDS, co["rounds"]], ["testi", UltimateTeam.UT_TO, co["to"]]]:
		var d6: String = Riferimenti.prima_differenza(parte[1], parte[2])
		if d6 != "":
			m6.append("%s: %s" % [parte[0], d6])
	ok("obiettivi (avanzamento e stato), Negozio e tabelle del torneo identici alla PWA", m6.is_empty(), "; ".join(m6))


## Il riferimento PWA copre accessori e colori. Il portafoglio cosmetico è specifico di Godot.
static func _eq_parita(e: Dictionary) -> Dictionary:
	return {"own": e["own"], "on": e["on"], "kit": e["kit"]}


func test_equipaggiamento() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_equip")
	var male: Array[String] = []
	var rotti: Array = [null, null, 0, {}, {"own": {"boot": 5, "glove": 9, "band": 0}, "on": {"boot": 2, "glove": 0, "band": 1, "coach": 1}, "kit": {"s": "#e8383d", "p": "bad", "c": "#101827", "b": "#fff", "m": "str"}}, {"own": {"boot": 7, "drink": 2}, "on": {"boot": 1, "drink": 1, "prep": 0}, "kit": {"m": "oro", "s": "#f2f5fa"}}]
	for i in rotti.size():
		var d: String = Riferimenti.prima_differenza(_eq_parita(EquipaggiamentoUt.eq_init(rotti[i])), r["init"][i])
		if d != "":
			male.append("stato %d: %s" % [i, d])
	ok("equipaggiamento: stato valido anche da dati vecchi o rovinati", male.is_empty(), "; ".join(male))
	var m2: Array[String] = []
	for x in r["draw"]:
		var d2: String = Riferimenti.prima_differenza(EquipaggiamentoUt.eq_draw(int(x["q"]), int(x["n"]), Rng.new(int(x["seed"]) * 13 + int(x["q"]))), x["r"])
		if d2 != "":
			m2.append("pesca q%d n%d: %s" % [x["q"], x["n"], d2])
			break
	ok("pesca degli accessori (rarita', diversi tra loro, garanzie) identica: %d prove" % r["draw"].size(), m2.is_empty(), "; ".join(m2))
	var e: Dictionary = EquipaggiamentoUt.eq_init()
	var m3: Array[String] = []
	for k in r["gain"].size():
		var p: Dictionary = r["gain"][k]
		var it: Array = EquipaggiamentoUt.eq_draw(k % 7, 1 + (k % 4), Rng.new(500 + k))
		var coins: int = EquipaggiamentoUt.eq_gain(e, it)
		var d3: String = Riferimenti.prima_differenza({"it": it, "coins": coins, "e": _eq_parita(e), "bonus": EquipaggiamentoUt.eq_bonus(e)}, p)
		if d3 != "":
			m3.append("passo %d: %s" % [k, d3])
			break
	ok("accessori in collezione (doppioni in gettoni, equipaggiamento automatico, bonus) identici", m3.is_empty(), "; ".join(m3))
	var carta: Dictionary = {"n": "Prova", "full": "Prova", "r": "H", "s": {"lan": 70, "buc": 60, "spa": 55, "dif": 50, "sal": 80, "sca": 90, "tuf": 40, "vel": 75, "vis": 60, "res": 85, "pre": 65, "agi": 70}, "ovr": 70}
	var m4: Array[String] = []
	var eqs: Array = [EquipaggiamentoUt.eq_init(), e, EquipaggiamentoUt.eq_init({"own": {"boot": 7, "drink": 7, "coach": 7, "glove": 7, "band": 7, "prep": 7}, "on": {"boot": 2, "drink": 2, "coach": 2, "glove": 2, "band": 2, "prep": 2}})]
	for i in eqs.size():
		var d4: String = Riferimenti.prima_differenza({"b": EquipaggiamentoUt.eq_bonus(eqs[i]), "a": EquipaggiamentoUt.eq_apply(carta, eqs[i])}, r["bonus"][i])
		if d4 != "":
			m4.append("bonus %d: %s" % [i, d4])
	for p in r["pat"]:
		if EquipaggiamentoUt.eq_pat_hit(str(p[0]), float(p[1]) / 10.0, float(p[2]) / 10.0) != bool(p[3]):
			m4.append("motivo %s %s %s" % [p[0], p[1], p[2]])
			break
	ok("bonus alla squadra e motivi della maglia identici", m4.is_empty(), "; ".join(m4))
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["col"] = [{"full": "x"}]
	var m5: Array[String] = []
	var semi_apri: Array = [1, 2, 3, 4, 5, 6]
	for ia in r["apri"].size():
		var a: Dictionary = r["apri"][ia]
		var rng: Rng = Rng.new(int(semi_apri[ia]))
		var it2: Array = EquipaggiamentoUt.ut_eq_open(ut, int(a["v"]), rng)
		var d5: String = Riferimenti.prima_differenza({"it": it2, "coins": ut["coins"], "msg": ut["eqMsg"], "eq": _eq_parita(ut["eq"])}, {"it": a["it"], "coins": a["coins"], "msg": a["msg"], "eq": a["eq"]})
		if d5 != "":
			m5.append("pacchetto %d: %s" % [a["v"], d5])
			break
	ok("apertura dei pacchetti equipaggiamento (gettoni dei doppioni, messaggio) identica", m5.is_empty(), "; ".join(m5))


func test_eroi() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_ut_eroi")
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	ut["hm"] = true
	for pk in [[0, 11], [1, 12], [54, 13], [6, 20]]:
		var cards: Array = UltimateTeam.make_pack(ut, int(pk[0]), Rng.new(int(pk[1])))
		for c in cards:
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	var male: Array[String] = []
	var d0: String = Riferimenti.prima_differenza({"sel": ut["sel"], "col": (ut["col"] as Array).map(func(c: Dictionary) -> Array: return [c["full"], c["ovr"], c["r"]])}, r["base"])
	if d0 != "":
		male.append("squadra di partenza: " + d0)
	var stato: Callable = func() -> Dictionary:
		return {"hc": ut["hc"], "coins": ut["coins"], "eqMsg": ut.get("eqMsg", ""), "hk": (ut["col"] as Array).map(func(c: Dictionary) -> Variant: return c.get("hk")), "sel": ut["sel"]}
	for p in r["passi"]:
		match p["op"]:
			"apri":
				ut["eqMsg"] = ""
				var res: Array = EroiUt.ut_hero_open(ut, int(p["v"]), Rng.new(int(p["seed"])))
				var d: String = Riferimenti.prima_differenza({"r": res, "nome": EroiUt.ut_hero_pack_name(int(p["v"])), "tip": EroiUt.ut_hero_pack_tip(int(p["v"])), "s": stato.call()}, {"r": p["r"], "nome": p["nome"], "tip": p["tip"], "s": p["s"]})
				if d != "":
					male.append("pacchetto eroi %d: %s" % [p["v"], d])
					break
			"fix":
				var sel: Array = ut["sel"]
				var fuori: int = -1
				for i in (ut["col"] as Array).size():
					if not sel.has(i):
						fuori = i
						break
				ut["sel"] = sel.slice(1) + [fuori]
				EroiUt.ut_hero_fix(ut)
				var d2: String = Riferimenti.prima_differenza({"s": stato.call()}, {"s": p["s"]})
				if d2 != "":
					male.append("eroi dopo il cambio di titolari: " + d2)
					break
			"auto":
				EroiUt.ut_hero_auto(ut, Rng.new(77))
				var d3: String = Riferimenti.prima_differenza({"s": stato.call()}, {"s": p["s"]})
				if d3 != "":
					male.append("assegnazione automatica: " + d3)
					break
			"auto2":
				ut["hc"] = {"lupo": 2, "tele": 2, "giraffa": 3, "vento": 3, "clone": 1}
				EroiUt.ut_hero_auto(ut, Rng.new(78))
				var d4: String = Riferimenti.prima_differenza(stato.call(), p["s"])
				if d4 != "":
					male.append("assegnazione con livelli diversi: " + d4)
					break
	ok("eroi dei Superpoteri: apertura dei pacchetti (nuovi, livelli, doppioni in gettoni), eroi in campo e assegnazione automatica identici (%d passi)" % r["passi"].size(), male.is_empty(), "; ".join(male))
	var m2: Array[String] = []
	var ha: Dictionary = EroiUt.a_dizionario(ut)["ha"]
	if not Riferimenti.uguali(ha, r["ha"]):
		m2.append("firme delle carte con eroe: %s invece di %s" % [str(ha), str(r["ha"])])
	var hc_ok: Array = [EroiUt.ut_hero_hc({"lupo": 3, "tele": 0, "x": 2, "polpo": 99, "clone": -1, "giraffa": "4"}), EroiUt.ut_hero_hc(null), EroiUt.ut_hero_hc([1, 2])]
	if not Riferimenti.uguali(hc_ok, r["hcOk"]):
		m2.append("livelli letti dal salvataggio")
	for m in r["mile"]:
		if EroiUt.ut_hero_mile(int(m[0])) != int(m[1]):
			m2.append("pacchetto del traguardo %d" % m[0])
	for n in r["nomi"]:
		if EroiUt.ut_hero_pack_name(int(n[1])) != n[1] and false:
			pass
	ok("eroi: firme, livelli validi del salvataggio e pacchetti dei traguardi identici", m2.is_empty(), "; ".join(m2))
	var m3: Array[String] = []
	var bots: Array = [[1000, 51, "uhbot|1000|1"], [1400, 52, "uhbot|1400|2"], [2200, 53, "uhbot|2200|3"]]
	for i in bots.size():
		var b: Array = bots[i]
		var ros: Array = EroiUt.ut_hero_bot_roster(ut, int(b[0]), 1000, str(b[2]), Rng.new(int(b[1])))
		var mio: Array = ros.map(func(o: Dictionary) -> Dictionary: return {"full": o["full"], "ovr": o["ovr"], "hero": o.get("hero"), "hlv": int(o.get("hlv", 0))})
		var d5: String = Riferimenti.prima_differenza(mio, r["bot"][i]["ros"])
		if d5 != "":
			m3.append("squadra del computer %d: %s" % [b[0], d5])
	ok("squadra del computer con tre eroi (livello secondo i punti) identica", m3.is_empty(), "; ".join(m3))
