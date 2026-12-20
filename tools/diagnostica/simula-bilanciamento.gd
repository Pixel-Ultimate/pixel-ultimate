extends SceneTree
## Simula molte partite veloci senza grafica per guardare il bilanciamento (non cambia nulla del gioco: legge e basta).
##   godot --headless --path . --script res://tools/diagnostica/simula-bilanciamento.gd -- --forza=62 --livello=1 --partite=100 [--seme=1000]
## La rosa del lato 0 (forza 62, «controllo») e' pilotata dall'IA di base, come in bilancio-ia.gd; il lato 1 e' la rosa avversaria della forza chiesta, con il bonus del livello
## (0 Facile ... 3 Estrema). Ogni partita ha il suo seme (seme + numero) e alterna chi riceve: gli stessi argomenti danno sempre gli stessi risultati.
## Stampa una riga JSON per partita; `node tools/diagnostica/riassumi-bilanciamento.js file...` le riassume. Una partita dura ~6 secondi: per molte partite si lanciano piu' processi.
## Non fa parte di `npm test` (e' una misura, non una prova) e il motore resta quello vero: niente cambia il bilanciamento senza una proposta a parte (docs/TEST-E-REGRESSIONI.md).

const MAX_PASSI: int = 108000


func _initialize() -> void:
	var forza: int = 62
	var livello: int = 1
	var partite: int = 100
	var seme: int = 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--forza="):
			forza = int(a.trim_prefix("--forza="))
		elif a.begins_with("--livello="):
			livello = int(a.trim_prefix("--livello="))
		elif a.begins_with("--partite="):
			partite = int(a.trim_prefix("--partite="))
		elif a.begins_with("--seme="):
			seme = int(a.trim_prefix("--seme="))
	var incomplete: int = 0
	for n in partite:
		var r: Dictionary = _partita(forza, livello, n % 2, seme + n)
		print(JSON.stringify(r))
		if not r["fine"]:
			incomplete += 1
	quit(1 if incomplete > 0 else 0)


func _partita(forza: int, livello: int, riceve: int, seme: int) -> Dictionary:
	var sim := MatchSim.new()
	sim.rng = Rng.new(seme)
	var a := GenerazioneRose.make_roster(62, "controllo")
	var b := GenerazioneRose.make_roster(forza, "avversaria")
	sim.prep.avvia_veloce("A", "B", a, b, livello, 5, riceve)
	var g := sim.g
	g.auto = true
	g.scheme_open = false
	g.opt.cine = false
	var passi: int = 0
	var valido: bool = true
	for i in MAX_PASSI:
		sim.punto.update(Punto.SIM_STEP)
		passi += 1
		if g.mode == "half":
			sim.punto.start_second_half()
		if g.mode == "over":
			break
		if i % 30 == 0:
			for squadra in sim.t:
				for p in squadra:
					if not is_finite(p.x) or not is_finite(p.y):
						valido = false
			if not valido:
				break
	var r := {"forza": forza, "livello": livello, "riceve": riceve, "seme": seme, "fine": valido and g.mode == "over", "punti": g.score, "passi": passi,
		"lanci": g.st.thr, "turnover": g.st.to}
	sim.chiudi()
	return r
