class_name Stacco
extends SistemaSim
## Le scene laterali a tempo (duello in salto, tuffo): la parte di regole di 20-ui/03-stacchi.js. Il motore apre la scena con ganci.cine(spec);
## qui si tiene il tempo, si legge il tocco (zona verde, gialla, nera) e alla fine si chiamano spec.resolve(bonus) e spec.apply(esito).
## Il disegno della scena (omini a pixel, barra) sta nella grafica e legge `cine`. Nella PWA `cine` e' una variabile dell'interfaccia, non e' in G.

const CINE_DK: Array = [1.0, 0.85, 0.72, 0.6]   # ampiezza di verde e giallo per difficolta' (Facile, Medio, Difficile, Estrema)

## La scena in corso (null = nessuna): {yw, spec, t, rt, phase, timing, locked, pos, bonus, quality, out, aim_end, hw, sp, stat_txt, lock_t, res_t0}.
var cine: Variant = null
var id_scena: int = 0
var _seconda: Variant = null
## «Riduci animazioni» (prefers-reduced-motion nella PWA): il risultato resta a schermo 0,2 s invece di 1,4.
var riduci_animazioni: bool = false


## I giocatori forti conservano un cursore più lento e un verde più ampio,
## ma il vantaggio si riduce soprattutto alle difficoltà alte.
static func velocita_presa(k: float, dk: float, solo_pwa: bool = false) -> float:
	if solo_pwa:
		return 2.3 - k
	return 2.3 - 0.65 * k + 0.35 * k * clampf((1.0 - dk) / 0.4, 0.0, 1.0)


## PWA: startCine(spec). Il campo si ferma (G.mode = «cine») e parte la barra a tempo.
func inizia(spec: Dictionary) -> void:
	id_scena += 1
	g.mode = "cine"
	_seconda = null
	var timing: bool = spec["kind"] == "jump" or Js.vero(spec.get("timing"))
	# ampiezza della zona verde: dipende dal Salto (duello in aria) o dal Tuffo del tuo giocatore
	var sk: String = "sal" if (spec["kind"] == "jump" or spec.get("sk") == "sal") else "tuf"
	var mp: GiocatoreSim
	if spec["kind"] == "jump":
		mp = spec["a"] if spec["a"].t == 0 else spec["d"]
	else:
		mp = spec["diver"]
	var stat: float = s.atl.ath_stat(mp, sk)
	var dk: float = Difficolta.scala(CINE_DK, g.lvl_dyn, Difficolta.CINE_DK_TETTO) if g.lvl_dyn >= 0.0 else CINE_DK[clampi(int(g.lvl[1]), 0, 3) if g.lvl.size() > 1 and g.lvl[1] != null else 0]
	if spec["kind"] in ["dive", "dive2"] and (g.opt.get("difesa_torneo", false) or g.opt.get("tuffo_online", false)):
		dk = CINE_DK[2]
	var k: float = clampf((stat - 40.0) / 60.0, 0.0, 1.0)
	var hw: float = (0.012 + 0.058 * k) * dk   # verde: da 2,4% (Salto o Tuffo 40) a 14% (100) della barra a Facile
	hw *= float(spec.get("verde", 1.0))
	cine = {"yw": 0.09 * dk, "spec": spec, "t": 0.0, "rt": 0.0, "phase": "aim", "timing": timing, "locked": false, "pos": 0.0, "bonus": 0.0,
		"quality": "", "out": null, "aim_end": 2.4 if timing else 1.0, "hw": hw, "sp": velocita_presa(k, dk, RegolePwa.solo_pwa),
		"stat_txt": ("Salto " if sk == "sal" else "Tuffo ") + Js.stringa(stat), "stage": 1, "bar0": 0.0, "bonus1": 0.0, "quality1": ""}
	if spec.get("duello", false) and g.opt.get("difesa_torneo", false) and g.opt.get("duello_locale", false):
		var rivale: GiocatoreSim = spec["a"] if mp == spec["d"] else spec["d"]
		var stat2: float = s.atl.ath_stat(rivale, sk)
		var forza := clampf((stat2 - 40.0) / 60.0, 0.0, 1.0)
		_seconda = cine.duplicate()
		_seconda["hw"] = (0.012 + 0.058 * forza) * dk * float(spec.get("verde2", 1.0))
		_seconda["sp"] = velocita_presa(forza, dk, RegolePwa.solo_pwa)
		_seconda["stat_txt"] = ("Salto " if sk == "sal" else "Tuffo ") + Js.stringa(stat2)
	if spec["kind"] == "greatest":
		# seconda barra (lancio): verde dipende soprattutto dal Lancio, un po' da Tuffo o Salto
		var sl: float = 0.7 * s.atl.ath_stat(mp, "lan") + 0.3 * stat
		var k2: float = clampf((sl - 40.0) / 60.0, 0.0, 1.0)
		cine["hw2"] = (0.012 + 0.058 * k2) * dk
		cine["sp2"] = 2.3 - 1.0 * k2
		cine["hw1"] = hw
		cine["sp1"] = cine["sp"]
		cine["stat_txt2"] = "Lancio " + Js.stringa(s.atl.ath_stat(mp, "lan"))
	s.ganci.emetti("vibe", [25])


## Nei duelli conserviamo anche la distanza dal centro dentro il verde.
static func precisione_duello(scarto: float, verde: float, giallo: float) -> float:
	if scarto <= verde:
		return lerpf(1.0, 0.6, scarto / verde)
	if scarto <= verde + giallo:
		return lerpf(0.6, 0.05, (scarto - verde) / giallo)
	return 0.0


## PWA: cineTap. Il tocco ferma la barra: verde 1, giallo da 0,5 a 1, nero 0.
func vista_lato(lato: int) -> Variant:
	return _seconda if lato == 1 and _seconda != null else cine


func tocco(lato: int = 0) -> bool:
	if lato != 0 and (lato != 1 or _seconda == null):
		return false
	var c: Variant = vista_lato(lato)
	if g.paused == true or c == null or c["phase"] != "aim" or not c["timing"] or c["locked"] or c["t"] < c["bar0"] + 0.8:
		return false
	var q: float = absf(c["pos"] - 0.5)
	c["precisione"] = precisione_duello(q, c["hw"], c["yw"])
	c["locked"] = true
	c["lock_t"] = c["t"]
	if q <= c["hw"]:
		c["bonus"] = 1.0
	elif q <= c["hw"] + c["yw"]:
		c["bonus"] = clampf(1.0 - 0.5 * (q - c["hw"]) / c["yw"], 0.5, 1.0)
	else:
		c["bonus"] = 0.0
	var b: float = c["bonus"]
	c["quality"] = "Perfetto!" if b >= 1.0 else ("Buono" if b >= 0.5 else ("Quasi" if b > 0.0 else "Fuori tempo"))
	s.ganci.emetti("sfx", ["timing", 1 if b >= 1.0 else (0.4 if b >= 0.5 else 0)])
	if _seconda != null:
		if cine["locked"] and _seconda["locked"]:
			cine["aim_end"] = minf(2.4, c["t"] + 0.45)
			_seconda["aim_end"] = cine["aim_end"]
	else:
		c["aim_end"] = c["t"] + 0.45
	if c["spec"]["kind"] == "greatest" and c["stage"] == 1:
		# la presa si sa subito: chi ha preso parte con lo stacco al tocco (la grafica lo legge), la seconda barra arriva dopo
		c["caught1"] = bool((c["spec"]["resolve"] as Callable).call(c["bonus"])["caught"])
		c["lock1"] = c["t"]
	if c["stage"] == 2:
		s.ganci.emetti("vibe", [18])
	return true


## PWA: cineResolve(c).
func _risolvi(c: Dictionary) -> void:
	var spec: Dictionary = c["spec"]
	if spec["kind"] == "greatest":
		_risolvi_greatest(c, spec)
		return
	var valore: float = c.get("precisione", 0.0) if spec.get("duello", false) else c["bonus"]
	if _seconda != null:
		c["out"] = (spec["resolve"] as Callable).call(valore, _seconda.get("precisione", 0.0))
		_seconda["out"] = c["out"]
		_seconda["phase"] = "res"
		_seconda["res_t0"] = c["t"]
	else:
		c["out"] = spec["fixed"] if spec.has("fixed") else (spec["resolve"] as Callable).call(valore)
	c["phase"] = "res"
	c["rt"] = 0.0
	c["res_t0"] = c["t"]


## Greatest: la prima barra decide la presa; se riesce parte la seconda (il giocatore resta in aria, il tempo va al rallentatore), altrimenti la scena finisce.
func _risolvi_greatest(c: Dictionary, spec: Dictionary) -> void:
	if c["stage"] == 1:
		var o1: Dictionary = (spec["resolve"] as Callable).call(c["bonus"])
		c["bonus1"] = c["bonus"]
		c["quality1"] = c["quality"]
		if o1["caught"]:
			c["stage"] = 2   # preso: seconda barra, senza atterrare
			c["bar0"] = c["t"]
			c["aim_end"] = c["t"] + 2.4
			c["locked"] = false
			c["pos"] = 0.0
			c["bonus"] = 0.0
			c["quality"] = ""
			c["hw"] = c["hw2"]
			c["sp"] = c["sp2"]
			c["stat_txt"] = c["stat_txt2"]
			s.ganci.emetti("vibe", [25])
			return
		c["out"] = o1
	else:
		c["out"] = (spec["resolve2"] as Callable).call(c["bonus"])
	c["phase"] = "res"
	c["rt"] = 0.0
	c["res_t0"] = c["t"]


## PWA: updateCine(dt). La barra va avanti e indietro; senza tocco, a tempo scaduto vale «Nessun tocco».
func aggiorna(dt: float) -> void:
	var c: Variant = cine
	if c == null:
		return
	c["t"] += dt
	if _seconda != null:
		_seconda["t"] = c["t"]
		if c["phase"] == "aim":
			for barra in [c, _seconda]:
				if barra["locked"]:
					continue
				var fase := fmod((c["t"] - 0.8) * barra["sp"], 2.0)
				barra["pos"] = maxf(0.0, 1.0 - absf(fase - 1.0))
				if c["t"] >= c["aim_end"]:
					barra["locked"] = true
					barra["lock_t"] = c["t"]
					barra["quality"] = "Nessun tocco"
			if c["t"] >= c["aim_end"]:
				_risolvi(c)
			return
		_seconda["rt"] = c["rt"] + dt
	if c["phase"] == "aim":
		if c["timing"] and not c["locked"]:
			var ph: float = fmod((c["t"] - c["bar0"] - 0.8) * c["sp"], 2.0)
			c["pos"] = 0.0 if ph < 0.0 else (ph if ph < 1.0 else 2.0 - ph)
			if c["t"] >= c["aim_end"]:
				c["locked"] = true
				c["lock_t"] = c["t"]
				c["bonus"] = 0.0
				c["quality"] = "Nessun tocco"
				c["aim_end"] = c["t"] + 0.1
		if c["t"] >= c["aim_end"]:
			_risolvi(c)
	else:
		c["rt"] += dt
		if c["rt"] >= (0.2 if riduci_animazioni else 1.4):
			fine()


## PWA: endCine. Si torna al gioco e il motore applica l'esito.
func fine() -> void:
	var c: Variant = cine
	if c == null:
		return
	cine = null
	_seconda = null
	g.mode = "play"
	s.ganci.emetti("vibe", [20])
	(c["spec"]["apply"] as Callable).call(c["out"])


## PWA: skipCine. Salta la scena (con il tocco ancora da dare vale come nessun tocco).
func salta() -> void:
	var c: Variant = cine
	if g.paused == true or c == null:
		return
	if _seconda != null or (g.opt.get("difesa_torneo", false) and g.opt.get("duello_locale", false) and c["spec"]["kind"] == "dive"):
		return
	while c["phase"] == "aim":
		_risolvi(c)   # Greatest: due barre, senza tocco valgono entrambe «nessun tocco»
	fine()


## Sgancia i ganci catturati da una scena in corso se la partita si chiude a meta'.
func chiudi() -> void:
	cine = null
	super.chiudi()
