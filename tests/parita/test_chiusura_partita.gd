extends Collaudo
## Parita' P0 della fine di una partita di carriera con la PWA (recordFinishedMatch): forma del giorno tolta, crescita in partita, statistiche dei giocatori, risultato (tabella, soldi, fatica, infortuni,
## umore, traguardi) e titolo. Le partite non si giocano: si avviano come in `test_partita_carriera.gd` e si mettono contatori e punteggio uguali a quelli della PWA, poi si chiude.
## Riferimento: tests/riferimenti/carriera_chiusura.json (tools/parita/genera-carriera.js).

const IGNORA: Array[String] = ["blasone", "squad", "lineup", "v"]


func area() -> String:
	return "carriera"


func _scheda(o: Dictionary) -> Dictionary:
	var p: Dictionary = o.duplicate(true)
	p["name"] = o.get("n")
	p["role"] = o.get("r")
	p["nick"] = o.get("nk", "")
	p["ext"] = o.get("ex", 0)
	p["hist"] = o.get("hi", [])
	return p


func test_chiusura_partita_di_carriera() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_chiusura")
	var male: Array[String] = []
	for c in r["casi"]:
		var q: String = "%s: " % c["nome"]
		var ctx: ContestoCarriera = ContestoCarriera.new(int(c["seme"]))
		var sv: StatoCarriera = AvvioCarriera.avvia(c["nome"], ctx, {"coach": null})
		var set: Dictionary = c["set"]
		for k in ["diff", "len", "help", "autoSub", "scheme", "staff", "fac", "chem", "mor"]:
			if set.has(k):
				sv.d[k] = set[k].duplicate(true) if (set[k] is Dictionary or set[k] is Array) else set[k]
		if set.has("round"):
			sv.d["round"] = int(set["round"])
		for par in set.get("inj", []):
			sv.squad[int(par[0])]["inj"] = int(par[1])
		var sim: MatchSim = MatchSim.new()
		sim.rng = Rng.new(int(c["seme2"]))
		PartitaCarriera.avvia(sv, ctx, sim)
		for i in sim.sq.size():
			sim.sq[i].m = (c["conta"][i] as Dictionary).duplicate(true)
			sim.sq[i].inj_new = bool(c["inj"][i])
		sim.g.score = [float(c["score"][0]), float(c["score"][1])]
		sim.rng = Rng.new(int(c["seme"]) + 900)
		ctx.rng = sim.rng   # nella PWA il caso e' uno solo (Math.random): crescita in partita e risultato pescano dalla stessa serie
		var fin: Dictionary = PartitaCarriera.chiudi(sv, ctx, sim)
		var mio: Dictionary = {"msg": fin["msg"], "grow": fin["grow"], "mny": fin["mny"], "hurt": fin["hurt"], "title": fin["title"]}
		var d: String = Riferimenti.prima_differenza(mio, c["fin"], [], "/fin")
		if d == "":
			var mia: Dictionary = sv.d.duplicate(true)
			for club in mia["rost"]:
				for o in mia["rost"][club]:
					if o.get("trait") == "":
						o["trait"] = null   # nessun tratto: la PWA scrive null, Godot il testo vuoto
			d = Riferimenti.prima_differenza(mia, c["dump"], IGNORA)
		if d == "":
			var rif_sq: Array = c["dump"]["squad"]
			for j in rif_sq.size():
				var x: Dictionary = _scheda(rif_sq[j])
				var p: Dictionary = sv.squad[j]
				for k in x:
					var rv: Variant = x[k]
					var mv: Variant = p.get(k)
					if k == "n" or k == "r" or k == "nk" or k == "ex" or k == "hi":
						continue
					if rv == null and not Js.vero(mv):
						continue
					if k == "cond":
						mv = Js.arrotonda(float(mv))   # squadData arrotonda la condizione
					if k == "trait":
						rv = "" if rv == null else rv
						mv = "" if mv == null else mv
					var dd: String = Riferimenti.prima_differenza(mv, rv, [], "/squad[%d]/%s" % [j, k])
					if dd != "":
						d = dd
						break
				if d != "":
					break
		if d == "":
			d = Riferimenti.prima_differenza(sim.rng.prossimo(), c["next"], [], "/caso")
		if d != "":
			male.append(q + d)
		sim.chiudi()
	ok("chiusura di una partita di carriera identica alla PWA (%d carriere)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
