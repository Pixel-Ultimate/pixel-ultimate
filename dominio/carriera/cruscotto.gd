class_name Cruscotto
extends RefCounted
## Il cruscotto della carriera: la linea delle giornate (l'ultima partita, quella di adesso, la prossima) e «Questa settimana» (cio' che serve adesso, ogni riga con la sua destinazione).
## PWA: oppAt, shortN, timelineHTML (50-schermate/09-consigli-fumetti.js), usTimelineHTML, usShortLabel, usEv (15-usa-schermate.js), lnTimelineHTML, lnOppAt (19-leghe-schermate.js),
## euTimeline, euRoundNames (18-eucf-schermate.js), todoItems, pendingAlerts (24-guscio-carriera.js). Un nodo della linea e' [tipo, sopra, sotto]: tipo "w" vinta, "l" persa, "n" adesso, "f" dopo.
## Una riga di «Questa settimana» e' [peso, testo, destinazione]: peso "bad" urgente, "warn" da sistemare, "ok" notizia.

const EU_TURNI: Array = ["Prequarti", "Quarti", "Semifinale", "Finale"]


static func _nodo(tipo: String, sopra: String, sotto: String) -> Array:
	return [tipo, sopra, sotto]


## La giornata che si gioca adesso, «G7 di 15» nella PWA. Nell'app «Partita 7 di 15»: col carattere a pixel una «G» piccola si legge come un 6 e «G7» diventa «67».
static func _giornata_di(n: int, tot: int) -> String:
	return "G%d di %d" % [n, tot] if RegolePwa.solo_pwa else "Partita %d di %d" % [n, tot]


## La giornata dopo («G8» nella PWA, «Partita 8» nell'app).
static func _giornata_poi(n: int) -> String:
	return "%s%d" % [Traduttore.sigla("G"), n] if RegolePwa.solo_pwa else "Partita %d" % n


static var _lettera_serie: RegEx = RegEx.create_from_string(" \\([ABC]\\)$")


## PWA: shortN(n). Il nome senza la lettera di serie, accorciato oltre i 14 caratteri.
static func short_n(n: Variant) -> String:
	var s: String = _lettera_serie.sub(str(n), "")
	return s.left(13) + "…" if s.length() > 14 else s


## PWA: oppAt(r) e lnOppAt(r). L'avversaria della giornata r ("" se si riposa o non c'e').
static func opp_at(sv: StatoCarriera, r: int) -> String:
	var nomi: Array = sv.d["mem"][sv.sr]
	var ui: int = nomi.find(sv.team)
	var sched: Array = sv.d.get("sched", [])
	if r < 0 or r >= sched.size():
		return ""
	for m in sched[r]:
		if int(m[0]) == ui or int(m[1]) == ui:
			return str(nomi[int(m[1]) if int(m[0]) == ui else int(m[0])])
	return ""


static func _risultato(vinta: bool, su: Variant, so: Variant, sotto: String) -> Array:
	return _nodo("w" if vinta else "l", "%s %d–%d" % [Traduttore.sigla("V") if vinta else Traduttore.sigla("S"), int(su), int(so)], sotto)


static func _ultima(sv: StatoCarriera) -> Array:
	var res: Array = sv.d.get("res", [])
	if res.is_empty():
		return _nodo("f", "Inizio", "stagione %d" % sv.season)
	var r: Dictionary = res[res.size() - 1]
	# Nell'app «Partita 7 · Solmi»: col carattere a pixel «G7» si legge «67» (come in _giornata_di).
	var quando: String = "%s%d" % [Traduttore.sigla("G"), res.size()] if RegolePwa.solo_pwa else "Partita %d" % res.size()
	return _risultato(int(r["su"]) > int(r["so"]), r["su"], r["so"], "%s · %s" % [quando, short_n(r["opp"])])


static func _fine(sv: StatoCarriera) -> Array:
	var nx: Variant = sv.d.get("next")
	return _nodo("n", "Fine", "posto %d°" % int(nx["rank"] if nx is Dictionary else Campionato.my_rank(sv)))


static func _derby(sv: StatoCarriera, o: String) -> String:
	return " · derby" if o != "" and o == str(sv.d.get("riv", "")) else ""


## PWA: timelineHTML(). I tre nodi della competizione in corso. `ctx` serve solo all'EUCF (come euEnsure).
static func linea(sv: StatoCarriera, ctx: ContestoCarriera) -> Array:
	if sv.event == "eu":
		return _linea_eu(sv, ctx)
	if Mondo.is_us(sv):
		return _linea_usa(sv)
	if Mondo.is_ln(sv):
		return _linea_lega(sv)
	return _linea_italia(sv)


static func _in_playoff(sv: StatoCarriera) -> bool:
	var po: Variant = sv.d.get("po")
	return po is Dictionary and Js.vero(po.get("on"))


static func _ultima_po(sv: StatoCarriera) -> Variant:
	var po: Variant = sv.d.get("po")
	return po.get("last") if po is Dictionary and po.get("last") is Dictionary else null


static func _linea_italia(sv: StatoCarriera) -> Array:
	var res: Array = sv.d.get("res", [])
	if _in_playoff(sv):
		var po: Dictionary = sv.d["po"]
		var l: Variant = _ultima_po(sv)
		var prima: Array
		if l is Dictionary:
			prima = _risultato(Js.vero(l["win"]), l["su"], l["so"], "%s · %s" % [l["label"], short_n(l["opp"])])
		else:
			prima = _ultima(sv) if not res.is_empty() else _nodo("f", "Giornate", "finite")
		var turno: int = int(po["round"])
		var ora: Array = _nodo("n", "3° posto" if turno == 2 else Playoff.PO_RD[turno], short_n(po["opp"]))
		var dopo: Array = _nodo("f", "Fine", "stagione")
		if turno == 0:
			dopo = _nodo("f", "Finale", "promozione" if po.get("kind") != "tit" else "scudetto o 3° posto")
		return [prima, ora, dopo]
	var giornate: int = (sv.d["sched"] as Array).size()
	if Js.vero(sv.d.get("done")):
		return [_ultima(sv), _fine(sv), _nodo("f", "Nuova", "stagione")]
	var o: String = opp_at(sv, sv.round)
	var adesso: Array = _nodo("n", _giornata_di(sv.round + 1, giornate), short_n(o) + _derby(sv, o))
	var poi: Array = _nodo("f", _giornata_poi(sv.round + 2), short_n(opp_at(sv, sv.round + 1))) if sv.round + 1 < giornate else _nodo("f", "Ultima", "giornata")
	return [_ultima(sv), adesso, poi]


## PWA: usShortLabel(). L'etichetta breve della partita di Play-in o Nationals.
static func _turno_usa(sv: StatoCarriera) -> String:
	if not _in_playoff(sv):
		return ""
	if sv.d["po"].get("kind") == "pin":
		return "Play-in"
	var rd: int = int(sv.d["us"]["nat"]["rd"])
	if rd < 3:
		return "Girone %s · %d/3" % [StagioneUsa.US_POOL[Torneo16.pool_of(sv.d["us"]["nat"], sv.team)], rd + 1]
	return EU_TURNI[rd - 3]


## PWA: usEv(i). La partita i-esima del calendario di dodici: [titolo, sotto], [] oltre la fine.
static func _evento_usa(sv: StatoCarriera, i: int) -> Array:
	if i >= StagioneUsa.US_CAL.size():
		return []
	var nc: int = 0
	var nx: int = 0
	for k in i:
		if StagioneUsa.US_CAL[k] == "c":
			nc += 1
		else:
			nx += 1
	if StagioneUsa.US_CAL[i] == "c":
		var o: String = opp_at(sv, nc)
		return [_giornata_di(nc + 1, (sv.d["sched"] as Array).size()), short_n(o) + _derby(sv, o)]
	return ["Interreg. %d/7" % (nx + 1), short_n(StagioneUsa.cross_opp(sv, nx))]


static func _linea_usa(sv: StatoCarriera) -> Array:
	var U: Dictionary = sv.d["us"]
	var xl: Variant = U.get("xl")
	var l: Variant = _ultima_po(sv)
	var prima: Array
	if l is Dictionary:
		var et: String = str(l.get("label", ""))
		prima = _risultato(Js.vero(l["win"]), l["su"], l["so"], "%s · %s" % [et.replace("Nationals · ", "") if et != "" else "Play-in", short_n(l["opp"])])
	elif U.get("lp") == "x" and xl is Array and not xl.is_empty():
		var x: Dictionary = xl[xl.size() - 1]
		prima = _risultato(int(x["su"]) > int(x["so"]), x["su"], x["so"], "Interreg. · " + short_n(x["opp"]))
	else:
		prima = _ultima(sv)
	var ora: Array
	var dopo: Array
	if Js.vero(sv.d.get("done")):
		ora = _fine(sv)
		dopo = _nodo("f", "Nuova", "stagione")
	elif _in_playoff(sv):
		ora = _nodo("n", _turno_usa(sv), short_n(sv.d["po"]["opp"]))
		var rd: int = int(U["nat"]["rd"]) if U.get("ph") == "nat" else -1
		if rd < 0:
			dopo = _nodo("f", "Nationals", "se vincete")
		elif rd == 6:
			dopo = _nodo("f", "Fine", "stagione")
		else:
			dopo = _nodo("f", "Girone %d/3" % (rd + 2) if rd < 2 else ["Quarti", "Quarti", "Semifinale", "Finale"][rd - 2], "se avanzate")
	else:
		var e: Array = _evento_usa(sv, int(U.get("ci", 0)))
		var e2: Array = _evento_usa(sv, int(U.get("ci", 0)) + 1)
		ora = _nodo("n", e[0], e[1]) if not e.is_empty() else _nodo("f", "Fine", "stagione regolare")
		dopo = _nodo("f", e2[0], e2[1]) if not e2.is_empty() else _nodo("f", "Play-in", "o Nationals")
	return [prima, ora, dopo]


static func _linea_lega(sv: StatoCarriera) -> Array:
	var L: Dictionary = sv.d["ln"]
	var l: Variant = _ultima_po(sv)
	var prima: Array
	if l is Dictionary:
		var et: String = str(l.get("label", ""))
		prima = _risultato(Js.vero(l["win"]), l["su"], l["so"], "%s · %s" % [et if et != "" else "Fase finale", short_n(l["opp"])])
	else:
		prima = _ultima(sv)
	if Js.vero(sv.d.get("done")):
		return [prima, _fine(sv), _nodo("f", "Nuova", "stagione")]
	if _in_playoff(sv):
		var F: Variant = L.get("F")
		var ancora: bool = false
		if F is Dictionary:
			var primo: Variant = F["lv"][0] if not (F["lv"] as Array).is_empty() else null
			ancora = int(F["rd"]) + 1 < int(F["rounds"]) or (primo is Dictionary and primo.get("m") == "cross")
		return [prima, _nodo("n", StagioneLega.label(sv), short_n(sv.d["po"]["opp"])), _nodo("f", "Turno dopo" if ancora else "Fine", "stagione")]
	var giornate: int = (sv.d["sched"] as Array).size()
	var o: String = opp_at(sv, sv.round)
	var adesso: Array = _nodo("n", _giornata_di(sv.round + 1, giornate), short_n(o) + _derby(sv, o))
	var poi: Array
	if sv.round + 1 < giornate:
		var s: String = short_n(opp_at(sv, sv.round + 1))
		poi = _nodo("f", _giornata_poi(sv.round + 2), s if s != "" else "riposo")
	else:
		poi = _nodo("f", "Fase finale" if not (StagioneLega.tier_def(sv)["fin"] as Array).is_empty() else "Fine", "stagione")
	return [prima, adesso, poi]


static func _linea_eu(sv: StatoCarriera, ctx: ContestoCarriera) -> Array:
	var E: Dictionary = sv.d["eu"]
	Eucf.eu_ensure(sv, ctx)
	E = sv.d["eu"]
	var l: Variant = E.get("lastRes")
	var prima: Array = _risultato(Js.vero(l["win"]), l["su"], l["so"], short_n(l["opp"])) if l is Dictionary else _nodo("f", "Inizio", "EUCF")
	var in_corso: bool = E.get("state") == "on"
	var ora: Array
	if in_corso and E.get("cur") is Dictionary:
		var et: String = str(E["cur"]["label"])
		ora = _nodo("n", et.replace(" · partita ", " · ").replace(" di 3", "/3"), short_n(E["cur"]["opp"]))
	else:
		ora = _nodo("n", Eucf.champions(sv) if E.get("state") == "champ" else "Fuori", "EUCF")
	var dopo: Array = _nodo("f", "Fine", "torneo")
	if in_corso and int(E["nat"]["rd"]) < 6:
		var rd: int = int(E["nat"]["rd"])
		dopo = _nodo("f", "Girone %d/3" % (rd + 2) if rd < 2 else EU_TURNI[mini(3, maxi(0, rd - 2))], "se avanzate")
	return [prima, ora, dopo]


## PWA: todoItems(). «Questa settimana»: ciò che serve adesso, dal più urgente.
static func da_fare(sv: StatoCarriera) -> Array:
	var L: Array = []
	var allenati: int = sv.squad.filter(func(p: Dictionary) -> bool: return Js.vero(p.get("tr"))).size()
	var restano: int = 3 - allenati
	var fermi: Array = sv.squad.filter(func(p: Dictionary) -> bool: return int(p.get("inj", 0)) != 0)
	var scarichi: Array = sv.squad.filter(func(p: Dictionary) -> bool: return float(p["cond"]) < 50.0 and int(p.get("inj", 0)) == 0)
	var lo: Array = sv.d.get("lineO", [])
	var ld: Array = sv.d.get("lineD", [])
	var rotta: bool = lo.size() < 7 or ld.size() < 7 or fermi.any(func(p: Dictionary) -> bool: return lo.has(p["full"]) or ld.has(p["full"]))
	var avvisi: Array = sv.d.get("alerts", [])
	var decisioni: int = avvisi.filter(func(a: Dictionary) -> bool: return Posta.al_open(sv, a)).size()
	var posta: int = avvisi.filter(func(a: Dictionary) -> bool: return not a.get("seen") and Posta.al_posta(a) and not Posta.al_open(sv, a)).size()
	var notizie: String = Posta.news_summary(sv)
	if sv.cash < 0:
		L.append(["bad", "Conti in rosso: niente acquisti", "club"])
	var sp: Variant = sv.d.get("sp")
	if sp is Dictionary and sp.get("off") is Array:
		L.append(["warn", "Scegli lo sponsor per la nuova stagione", "sponsor"])
	if decisioni > 0:
		L.append(["bad", "%d %s" % [decisioni, "decisioni da prendere" if decisioni > 1 else "decisione da prendere"], "alerts"])
	if rotta:
		L.append(["bad", "Sistema le linee: ce n’è una incompleta o con un infortunato", "roster"])
	if not fermi.is_empty():
		var nomi: Array = fermi.slice(0, 2).map(func(p: Dictionary) -> String: return Notizie.pname(p))
		L.append(["warn", "Infortunati: %d (%s%s)" % [fermi.size(), ", ".join(nomi), "…" if fermi.size() > 2 else ""], "roster"])
	if scarichi.size() >= 2:
		L.append(["warn", "%d giocatori scarichi: un recupero li rimette in forma" % scarichi.size(), "train"])
	if AllenamentiCarriera.train_open(sv) and (not Js.vero(sv.d.get("tTeam")) or restano > 0):
		L.append(["warn", "Allenamento della settimana da fare" if not Js.vero(sv.d.get("tTeam")) else ("Resta 1 lavoro individuale" if restano == 1 and not RegolePwa.solo_pwa else "Restano %d lavori individuali" % restano), "train"])
	if Consigli.mercato_nuovo(sv):
		L.append(["ok", "Il mercato si è rinnovato", "market"])
	if posta > 0:
		L.append(["warn", "%d %s nella Posta" % [posta, "avvisi" if posta > 1 else "avviso"], "alerts"])
	if notizie != "":
		L.append(["ok", "Notizie: " + notizie, "news"])
	var sfida: Variant = sv.d.get("chal")
	if sfida is Dictionary and not Js.vero(sfida.get("done")):
		L.append(["ok", "Sfida della dirigenza in corso", "club"])
	return L
