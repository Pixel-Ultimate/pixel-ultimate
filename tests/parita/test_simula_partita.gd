extends Collaudo
## Parita' P0 della partita di carriera SIMULATA con la PWA (simCareerMatch): potenza di oggi, risultato, esperienza e statistiche di chi sarebbe sceso in campo, infortuni, risultato registrato. Tre partite di fila
## in cinque carriere diverse (difficolta', infortuni, staff, strutture, umori), confrontando tutto lo stato dopo ogni partita.
## Riferimento: tests/riferimenti/carriera_simula.json (tools/parita/genera-carriera.js).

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


func _diff(sv: StatoCarriera, dump: Dictionary, con_rose: bool) -> String:
	var mia: Dictionary = sv.d.duplicate(true)
	for club in mia["rost"]:
		for o in mia["rost"][club]:
			if o.get("trait") == "":
				o["trait"] = null
	var ign: Array = IGNORA.duplicate()
	if not con_rose:
		ign.append("rost")
	var d: String = Riferimenti.prima_differenza(mia, dump, ign)
	if d != "":
		return d
	var rif_sq: Array = dump["squad"]
	for j in rif_sq.size():
		var x: Dictionary = _scheda(rif_sq[j])
		var p: Dictionary = sv.squad[j]
		for k in x:
			if k == "n" or k == "r" or k == "nk" or k == "ex" or k == "hi":
				continue
			var rv: Variant = x[k]
			var mv: Variant = p.get(k)
			if rv == null and not Js.vero(mv):
				continue
			if k == "cond":
				mv = Js.arrotonda(float(mv))
			if k == "trait":
				rv = "" if rv == null else rv
				mv = "" if mv == null else mv
			var dd: String = Riferimenti.prima_differenza(mv, rv, [], "/squad[%d]/%s" % [j, k])
			if dd != "":
				return dd
	return ""


func test_simula_partita_di_carriera() -> void:
	var r: Dictionary = Riferimenti.carica("carriera_simula")
	var male: Array[String] = []
	for c in r["casi"]:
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
		for k in c["passi"].size():
			var passo: Dictionary = c["passi"][k]
			ctx.rng = Rng.new(int(c["seme2"]) + k)
			PartitaCarriera.simula(sv, ctx)
			var d: String = _diff(sv, passo["dump"], k == c["passi"].size() - 1)
			if d == "":
				d = Riferimenti.differenza(ctx.rng.prossimo(), passo, "next", [], "/caso")
			if d != "":
				male.append("%s, partita %d: %s" % [c["nome"], k + 1, d])
				break
	ok("partite di carriera simulate identiche alla PWA (%d carriere, 3 partite l'una)" % r["casi"].size(), male.is_empty(), "; ".join(male.slice(0, 5)))
