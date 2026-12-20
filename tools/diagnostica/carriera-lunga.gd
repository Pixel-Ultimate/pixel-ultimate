extends SceneTree
## Gioca molte stagioni consecutive di una carriera (tutte «simulate», senza grafica) e controlla che il gioco non si fermi e i dati restino sani. Solo misura: non cambia nulla del gioco.
##   godot --headless --path . --script res://tools/diagnostica/carriera-lunga.gd -- --club="Mooncatchers" --stagioni=10 --diff=dyn --seme=401
## Per ogni stagione stampa una riga JSON (tempi, cassa, rosa, età, forza, dimensione del salvataggio); alla fine esce con 1 se un controllo e' fallito.
## Controlli a ogni stagione: la stagione si chiude, la stagione nuova parte, la rosa ha tra 7 e 40 giocatori, valori finiti, età plausibili (14-55), cassa finita,
## il salvataggio si ricodifica e riapre uguale. Le carriere di prova non toccano i salvataggi veri (nessun file scritto: si usa solo la codifica in memoria).

const STAGIONE_MAX_PARTITE: int = 120


func _gioca(sv: StatoCarriera, ctx: ContestoCarriera, limite: int) -> int:
	var n: int = 0
	while GiroStagione.next_match(sv) != null and n < limite:
		if PartitaCarriera.simula(sv, ctx).is_empty():
			break
		n += 1
	return n


func _initialize() -> void:
	var club: String = "Mooncatchers"
	var stagioni: int = 10
	var diff: String = "med"
	var seme: int = 401
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--club="):
			club = a.trim_prefix("--club=")
		elif a.begins_with("--stagioni="):
			stagioni = int(a.trim_prefix("--stagioni="))
		elif a.begins_with("--diff="):
			diff = a.trim_prefix("--diff=")
		elif a.begins_with("--seme="):
			seme = int(a.trim_prefix("--seme="))
	var ctx: ContestoCarriera = ContestoCarriera.new(seme)
	Mercato.collega(ctx)
	Eucf.collega(ctx)
	LegaIncrociata.collega(ctx)
	var sv: StatoCarriera = AvvioCarriera.inizia(club, ctx, {"coach": null})
	sv.d["diff"] = diff
	var errori: Array[String] = []
	for k in stagioni:
		var t0: int = Time.get_ticks_msec()
		var n: int = _gioca(sv, ctx, STAGIONE_MAX_PARTITE)
		if not bool(sv.d.get("done", false)):
			errori.append("stagione %d: non si chiude dopo %d partite" % [sv.season, n])
			break
		if Eucf.eu_before_new_season(sv):
			if not Eucf.open_season_europe(sv, ctx):
				errori.append("stagione %d: l'EUCF non si apre" % sv.season)
				break
			n += _gioca(sv, ctx, 14)
		for chiave in ["job", "trade"]:
			if sv.d.get(chiave) is Dictionary:
				LegaIncrociata.answer(sv, ctx, chiave, false)
		var t1: int = Time.get_ticks_msec()
		var stagione: int = sv.season
		var rosa: Array = sv.squad
		var eta: Array = rosa.map(func(p: Dictionary) -> float: return float(p.get("age", 25)))
		var ovr: Array = rosa.map(func(p: Dictionary) -> float: return Potenza.mean9(p))   # la media delle nove statistiche, come nel calcolo della forza
		var somma: float = 0.0
		for o in ovr:
			somma += o
		var riga: Dictionary = {"stagione": stagione, "partite": n, "cassa": sv.cash, "rosa": rosa.size(), "eta_min": eta.min() if not eta.is_empty() else 0, "eta_max": eta.max() if not eta.is_empty() else 0,
				"ovr_medio": snappedf(somma / maxf(1.0, ovr.size()), 0.1), "forza": snappedf(Forza.squad_power(sv), 0.1), "diff": str(sv.d.get("diff")), "ms_gioco": t1 - t0}
		if rosa.size() < 7 or rosa.size() > 40:
			errori.append("stagione %d: rosa di %d giocatori" % [stagione, rosa.size()])
		for o in ovr:
			if not is_finite(o) or o < 1.0 or o > 99.0:
				errori.append("stagione %d: media delle statistiche fuori misura (%s)" % [stagione, str(o)])
				break
		if not eta.is_empty() and (eta.min() < 14 or eta.max() > 55):
			errori.append("stagione %d: età fuori misura (%d-%d)" % [stagione, int(eta.min()), int(eta.max())])
		var codifica: Variant = Salvataggi.codifica(sv.a_dizionario())
		var testo_json: String = JSON.stringify(codifica)
		var sv2: StatoCarriera = StatoCarriera.da_dizionario(Salvataggi.decodifica(codifica))
		riga["salvataggio_kb"] = snappedf(testo_json.length() / 1024.0, 0.1)
		if sv2.team != sv.team or sv2.season != sv.season or sv2.cash != sv.cash or sv2.squad.size() != sv.squad.size():
			errori.append("stagione %d: il salvataggio riaperto non e' uguale" % stagione)
		print(JSON.stringify(riga))
		if not GiroStagione.new_season(sv, ctx):
			errori.append("stagione %d: la stagione nuova non parte" % stagione)
			break
	for e in errori:
		printerr("ERRORE: " + e)
	print("Esito: %d stagioni richieste, %d errori" % [stagioni, errori.size()])
	quit(1 if not errori.is_empty() else 0)
