class_name ComandiGiocatore
extends SistemaSim
## I comandi di chi gioca: cio' che nella PWA fanno i gestori dei tocchi e dei pulsanti quando cambiano lo stato della partita (G).
## Qui c'e' solo la parte che tocca il motore, con le coordinate gia' in metri del campo: la conversione da pixel a metri (camera, sxw/toWorld)
## e la forma dei gesti (drag, ddrag, doppio tocco) restano nell'interfaccia. Ogni comando e' anche cio' che la registrazione degli input salva
## (piano, sezione 6.5): la stessa sequenza di comandi data alla PWA e a Godot deve dare la stessa partita (condizione C2 del cancello G3).
## I colori dei messaggi sono i nomi della tavolozza della PWA (PAL: «sky», «gold», «green», «red») o un colore CSS («#ffffff»).

const NEAR_R: float = 3.4         # m: raggio entro cui un tocco prende un compagno (nearMate)
const PM_SPD: Array = [0.9, 1.0, 1.12, 1.12]   # velocita' degli indicatori del pull per difficolta'
## Solo nell'app (docs/DIFFERENZE-NOTE.md): il pull diventa piu' difficile salendo di difficolta', con indicatori piu' veloci e un errore piu' grande.
const PM_SPD_APP: Array = [0.85, 1.0, 1.18, 1.3]
const PULL_ERRORE_APP: Array = [0.85, 1.0, 1.15, 1.3]

## Indicatore del pull a tempo (pm della PWA): null = spento; {ph, t0, c, off}. Non e' nello stato G: nella PWA e' una variabile dell'interfaccia.
var pm: Variant = null
## Schema d'attacco all'apertura del timeout (toSch0): se alla ripresa e' cambiato, la squadra si rischiera.
var to_sch0: Variant = null
var _ultimo_toast: Variant = null
## Il replay delle mete (ReplayMeta): saltare la difesa o simulare la meta svuota la memoria degli ultimi secondi (RP.buf.length=0).
var replay: ReplayMeta = null
var passi_simulazione: int = 0


## PWA: inDefense (04-hud.js). La tua squadra difende: l'avversario ha il disco in mano o in volo, e non e' il pull.
func in_defense() -> bool:
	if g.mode != "play" or g.pull != null:
		return false
	return (g.holder != null and g.holder.t == 1) or (g.flight != null and g.flight["team"] == 1)


## PWA: nearMate(w,team,r) (05-input-impostazioni.js). Il giocatore della squadra piu' vicino al punto toccato (le mani stanno 1,4 m sopra i piedi).
func near_mate(wx: float, wy: float, team: int, r: float) -> GiocatoreSim:
	var b: GiocatoreSim = null
	var bd: float = r
	for q in t[team]:
		var d: float = MathJs.hypot(q.x - wx, q.y - 1.4 - wy)
		if d < bd:
			bd = d
			b = q
	return b


## PWA: quickCall(w,long) (05-input-impostazioni.js). Tocco su un compagno = taglio; pressione lunga = isolamento; tocco sul portatore = clear.
func quick_call(wx: float, wy: float, lunga: bool) -> void:
	var h: GiocatoreSim = g.holder
	if h == null or h.t != 0 or g.flight != null:
		return
	var q: GiocatoreSim = near_mate(wx, wy, 0, NEAR_R)
	if q == null:
		return
	if q == h:
		if s.ia_att.call_clear(0):
			s.ganci.emetti("floater", ["CLEAR!", h.x, h.y, "sky", ""])
			s.ganci.emetti("sfx", ["ui"])
			s.ganci.emetti("vibe", [8])
			s.ganci.emetti("tut_ev", ["clear"])
		return
	var k: Variant = s.ia_att.call_iso(q) if lunga else s.ia_att.call_cut(q, "auto")
	if not Js.vero(k):
		return
	s.ganci.emetti("tut_ev", ["iso" if lunga else "call"])   # il tutorial in partita aspetta questi gesti (14-primi-passi.js)
	var testo: String = "ISO!" if lunga else ("LUNGO!" if k == "deep" else ("RESET!" if k == "reset" else "VIENI!"))
	s.ganci.emetti("floater", [testo, q.x, q.y, "sky", ""])
	s.ganci.emetti("sfx", ["ui"])
	s.ganci.emetti("vibe", [8])


## PWA: toggleDmode (05-input-impostazioni.js). Marcatura della tua difesa: anticipo o contenimento.
func toggle_dmode() -> void:
	g.dmode[0] = 1 - int(g.dmode[0])
	s.ganci.emetti("sfx", ["ui"])
	s.ganci.emetti("vibe", [8])


## PWA: syncCall (90-avvio/02-audio-ciclo.js), la parte che tocca il motore: mentre si mira, i compagni leggono il punto mirato (chiamata).
## mira = [wx, wy] del punto mirato (gia' passato dalla griglia dei pixel della camera) oppure null se non si sta mirando.
func sync_call(mira: Variant) -> void:
	var h: GiocatoreSim = g.holder
	if mira != null and g.mode == "play" and h != null and h.t == 0 and g.flight == null and g.freeze <= 0:
		s.lanci.update_call(h, mira[0], mira[1], Js.vero(g.high))
	elif g.call != null:
		s.lanci.end_call()


## PWA: aimUp (20-ui/06-diagnostica-mira.js), dal momento in cui il dito si stacca. d_ok: il trascinamento aveva una direzione;
## exq: 1,18 se il lancio e' stato rilasciato in un lampo (meno preciso); tocco: [wx, wy] se era un tocco senza trascinare (chiamata rapida), altrimenti null.
## Restituisce «lancio», «chiamata», «doppio» (tocco nel campo libero: l'interfaccia arma il doppio tocco del lancio alto) o «».
func rilascia(wx: float, wy: float, d_ok: bool, exq: float, tocco: Variant) -> String:
	var h: GiocatoreSim = g.holder
	var ok: bool = g.mode == "play" and h != null and h.t == 0 and g.flight == null and g.freeze <= 0
	var hi: Variant = g.high
	var esito: String = ""
	if ok and d_ok and MathJs.hypot(wx - h.x, wy - h.y) >= 3.5:   # nessuna direzione o troppo vicino: il lancio si annulla
		s.lanci.update_call(h, wx, wy, Js.vero(hi), true)
		var aim: Dictionary = s.lanci.compute_aim(h, wx, wy, Js.vero(hi))
		s.lanci.do_throw(h, aim["x"], aim["y"], aim["intended"], hi, exq)
		esito = "lancio"
	elif ok and tocco != null:
		if near_mate(tocco[0], tocco[1], 0, NEAR_R) != null:
			quick_call(tocco[0], tocco[1], false)
			esito = "chiamata"
		else:
			esito = "doppio"
	g.high = false
	return esito


## PWA: fingerAdd e il doppio tocco (05-input-impostazioni.js), aimDown dei pulsanti (06): il tipo di lancio scelto mentre si mira (0, 1, true, false).
func imposta_alto(v: Variant) -> void:
	g.high = v


## Tieni premuto: il tuo corridore scatta sotto uno sparo (G.hold).
func tieni(v: bool) -> void:
	g.hold = v


## Difesa manuale: direzione del difensore cerchiato (G.cdir), gia' normalizzata dall'interfaccia; null = fermo.
func dir_difesa(dx: Variant, dy: Variant = null) -> void:
	g.cdir = null if dx == null else {"x": float(dx), "y": float(dy)}


## Difesa manuale: tocco breve su un altro difensore (pointerup della PWA) = guidi lui.
func prendi_vicino(wx: float, wy: float, lato: int = 0) -> bool:
	if (not in_defense() and not g.opt.get("due_umani", false)) or s.ia_def.recupero_anticipo():
		return false
	var q: GiocatoreSim = near_mate(wx, wy, lato, NEAR_R)
	var eventi: bool = g.opt.get("difesa_eventi", false)
	if eventi:
		# Se il tocco è più vicino a un avversario, scegli chi lo marca.
		var raggio: float = NEAR_R if q == null else MathJs.hypot(q.x - wx, q.y - 1.4 - wy)
		var avversario := near_mate(wx, wy, 1 - lato, raggio)
		if avversario != null:
			if avversario == g.holder and g.marker != null:
				q = g.marker
			else:
				for difensore in t[lato]:
					if difensore.mark == avversario:
						q = difensore
						break
	if q == null:
		return false
	if eventi:
		s.ia_def.seleziona_torneo(q)
	else:
		g.ctrl = q
		g.ctrl_by = true
	s.ganci.emetti("sfx", ["ui"])
	s.ganci.emetti("vibe", [8])
	return true


## PWA: aimDown dei pulsanti in difesa: a sinistra il tuffo (hammer), a destra l'handblock; il tempismo decide la qualita'. In difesa automatica vale qualsiasi tasto per il tuffo.
func pulsante_difesa(hammer: bool) -> void:
	if hammer and g.opt.get("difesa_torneo", false):
		if g.dive_win != null and g.dive_win.get("anticipo", false):
			if g.paused != true and not g.scheme_open and in_defense() and s.defman() and not g.auto and g.skip != true:
				s.punto.dive_tap()
		else:
			s.ia_def.avvia_anticipo()
		return
	var w: Variant = g.dive_win
	if w != null and not w["done"] and (hammer or not s.defman()):
		s.punto.dive_tap()
	elif not hammer and s.lanci.try_handblock() >= 0.0:
		s.ganci.emetti("vibe", [12])


## PWA: Q o Tab (07-tastiera-controller.js): passa al difensore successivo (solo in difesa manuale).
func cambia_difensore(marcatore: bool = false, bersaglio: int = -1) -> void:
	if marcatore and g.opt.get("difesa_torneo", false):
		if in_defense() and s.defman() and not s.ia_def.recupero_anticipo() and g.marker != null and g.flight == null:
			s.ia_def.seleziona_torneo(g.marker)
			s.ganci.emetti("vibe", [12])
		return
	if s.defman() and not s.ia_def.recupero_anticipo():
		s.ia_def.cycle_ctrl(bersaglio)
		s.ganci.emetti("sfx", ["ui"])


## PWA: blockDef (12-allenamenti-rose.js). La meta che sta per cominciare e' di difesa (in carriera lo dice la linea, altrove chi riceve il pull).
func block_def() -> bool:
	return (str(g.line_k) == "d") if g.lines != null else int(g.poss) == 1


## Il giocatore scelto per il cambio (swapSel della PWA): null = nessuno. E' stato dell'interfaccia, ma serve a decidere i cambi, quindi sta qui.
var swap_sel: Variant = null


func _in_campo(i: int) -> bool:
	for q in t[0]:
		if q.id == i:
			return true
	return false


## PWA: tapSwap(id) (50-schermate/01-cruscotto-rosa.js). Tocca un giocatore in campo e uno in panchina: si scambiano (vale anche per le prossime mete della linea).
func tocca_cambio(id: int) -> void:
	if not _in_campo(id) and s.sq[id].inj > 0.0:
		return   # un infortunato non puo' entrare
	if swap_sel == null:
		swap_sel = id
		return
	if swap_sel == id:
		swap_sel = null
		return
	if _in_campo(int(swap_sel)) != _in_campo(id) and not (g.mixed and s.sq[int(swap_sel)].f != s.sq[id].f):   # nel Mixed (solo app) si cambia solo tra lo stesso genere
		var out: int = int(swap_sel) if _in_campo(int(swap_sel)) else id
		var inn: int = id if _in_campo(int(swap_sel)) else int(swap_sel)
		var nuova: Array = []
		for x in s.rose.lineup_ids():
			nuova.append(inn if x == out else x)
		s.rose.set_lineup(nuova)
		if g.in_match and g.lines != null and Js.vero(g.line_k):
			g.lines[g.line_k] = s.rose.lineup_ids()
		swap_sel = null
	else:
		swap_sel = id


## PWA: swapAll(). Cambia tutta la formazione in una volta (i 7 migliori della panchina).
func cambia_tutti(difesa: Variant = null) -> void:
	var ids: Variant = s.rose.block_ids(block_def()) if difesa == null else (
		s.rose.migliori_difensori() if difesa else s.rose.migliori_attaccanti())
	if ids == null or ids.size() != 7:
		return
	s.rose.set_lineup(ids)
	if g.in_match and g.lines != null and Js.vero(g.line_k):
		g.lines[g.line_k] = s.rose.lineup_ids()
	swap_sel = null


## Superpoteri: il dito che guida il disco del telecinetico (G.tkp, letto da heroTick); null = dito alzato.
func tele(wx: Variant, wy: Variant = null) -> void:
	g.tkp = null if wx == null else {"x": float(wx), "y": float(wy)}


## Superpoteri: tocco su un pulsante d'eroe (combo: l'aggancio a tempo e' riuscito).
func eroe(k: String, combo: bool) -> bool:
	if g.mode == "draft":
		return DraftEroi.scegli(s, k)
	return s.eroi.hero_use(0, k, combo)


# ---------------------------------------------------------------- pull a tempo (09-difesa-pull.js)

## PWA: pullMineNow. Il pull tocca a te (e non e' la lezione degli schemi).
func pull_mine_now() -> bool:
	return g.mode == "ready" and g.primi != "schemi" and int(g.pull_team) == 0 and not g.auto and not g.scheme_open and g.paused != true and g.puller != null


## PWA: pmSpd. La difficolta' accelera un poco gli indicatori; nella lezione vanno piano.
func pm_spd() -> float:
	if g.drill != null:
		return 0.78
	if g.lvl_dyn >= 0.0:
		return Difficolta.scala(PM_SPD_APP, g.lvl_dyn)   # Dinamica: oltre Estrema resta quella di Estrema
	return (PM_SPD if RegolePwa.solo_pwa else PM_SPD_APP)[_livello()]


func _livello() -> int:
	return clampi(int(g.lvl[1]) if g.lvl.size() > 1 and g.lvl[1] != null else 0, 0, PM_SPD.size() - 1)


## PWA: pullTick. Accende l'indicatore quando il pull tocca a te (dopo mezzo secondo: un tocco dato per chiudere la meta precedente non lo fa partire).
func pull_tick() -> void:
	if not pull_mine_now():
		pm = null
		return
	if pm == null:
		pm = {"ph": 0, "t0": float(g.tick) + 0.5, "c": 0.0, "off": 0.0}


## PWA: pmVal. Fase 0: potenza 0..1; fase 1: direzione -1..1.
func pm_val() -> float:
	var big_t: float = s.ia_lanc.pull_period(g.puller, pm["ph"]) / pm_spd()
	var tt: float = maxf(0.0, float(g.tick) - pm["t0"])
	if pm["ph"] != 0:
		return s.ia_lanc.pull_wave(tt + pm["off"] * big_t, big_t) * 2.0 - 1.0
	return s.ia_lanc.pull_wave(tt, big_t)


## PWA: pullTap. Ogni tocco ferma un indicatore; al secondo parte il pull (con l'errore in piu' di chi gioca).
func pull_tocco() -> bool:
	if pm == null or not pull_mine_now() or float(g.tick) < pm["t0"]:
		return false
	if pm["ph"] == 0:
		pm["c"] = maxf(0.12, pm_val())
		pm["ph"] = 1
		pm["t0"] = float(g.tick) + 0.2
		pm["off"] = s.rng.intervallo(0.0, 2.0)
		var troppa: bool = pm["c"] > IaLanciatore.PULL_TH
		if not RegolePwa.solo_pwa:   # nell'app la potenza e' troppa quando il disco, con questo vento, uscirebbe dal fondo
			var fine: float = g.puller.x + s.ia_lanc.pull_volo(0, pm["c"], 0.0 if dir_of(0) > 0 else PI).x
			troppa = fine < 0.0 or fine > Campo.FIELD_L
		s.ganci.emetti("sfx", ["tick", 2 if troppa else 1])
		s.ganci.emetti("vibe", [10])
		if troppa:
			s.ganci.emetti("sfx", ["warn"])
		return true
	var c: float = pm["c"]
	var a: float = (0.0 if dir_of(0) > 0 else PI) + pm_val() * IaLanciatore.PULL_SW
	pm = null
	var hum: Array = IaLanciatore.PULL_HUM
	if not RegolePwa.solo_pwa:   # l'errore del pull di chi gioca cresce con la difficolta'
		var k: float = PULL_ERRORE_APP[_livello()]
		hum = [hum[0] * k, hum[1] * k, hum[2] * k]
	s.ia_lanc.do_pull(c, a, hum)
	return true


# ---------------------------------------------------------------- difesa automatica, saltata, tuffo a tempo (09-difesa-pull.js)

func difesa_obbligatoria() -> bool:
	return g.opt.get("difesa_torneo", false) or g.opt.get("ultimate_team", false)


## PWA: canSkipDef. Si puo' saltare il possesso avversario.
func can_skip_def() -> bool:
	return not difesa_obbligatoria() and g.goal_wait == null and g.in_match and g.drill == null and not Js.vero(g.primi) and g.paused != true and g.mode == "play" and int(g.poss) == 1 and g.pull == null and g.dive_win == null and (g.holder != null or g.flight != null)


## Il possesso avversario si risolve per eventi. Il passo a 60 Hz resta per il confronto con la PWA.
func salta_difesa() -> bool:
	if not can_skip_def():
		return false
	var gc: GanciPartita = s.ganci
	var salvati: Dictionary = {}
	for k in ["toast", "sfx", "vibe", "shake", "cine"]:
		salvati[k] = gc.get(k)
	var c0: Variant = g.opt.get("cine")
	var cmp0: float = g.st["cmp"][1]
	_ultimo_toast = null
	var n: int = 0
	gc.emetti("azzera_input")
	g.cdir = null
	gc.toast = _cattura_toast
	for k in ["sfx", "vibe", "shake", "cine"]:
		gc.set(k, Callable())
	g.opt["cine"] = false
	g.skip = true
	if replay != null:
		replay.svuota()
	if not RegolePwa.solo_pwa:
		PossessoRapido.new(s).simula(true)
	else:
		while n < 14400 and g.mode == "play" and int(g.poss) == 1:
			n += 1
			s.punto.update(1.0 / 60.0)
	for k in salvati:
		gc.set(k, salvati[k])
	g.opt["cine"] = c0
	g.skip = false
	s.punto.end_dive()
	g.slow_tail = 0.0
	g.hold = false
	g.sprint = null
	g.ctrl = null
	gc.emetti("snap")
	var pas: float = g.st["cmp"][1] - cmp0
	var rec: String = "1 passaggio avversario" if pas == 1.0 else Js.stringa(pas) + " passaggi avversari"
	if g.mode == "banner" and g.banner != null:
		gc.emetti("sfx", ["goal", g.banner["team"]])
		return true
	if g.mode == "play" and int(g.poss) == 0:
		gc.emetti("sfx", ["turn", 0])
		var ul: Variant = _ultimo_toast
		var testo: String = (ul[0].trim_suffix("!") if ul != null and ul[1] == 0.0 else "Disco recuperato").to_upper()
		gc.emetti("band", [testo, 1.5, "green"])
		var hx: float = g.holder.x if g.holder != null else g.disc["x"]
		var hy: float = g.holder.y if g.holder != null else g.disc["y"]
		gc.emetti("floater", [rec, hx, hy, "#ffffff", "t"])
	return true


func _cattura_toast(testo: Variant = null, b: Variant = null, _ex: Variant = null) -> void:
	if Js.vero(testo):
		_ultimo_toast = [testo, null if b == null else float(b)]


## PWA: diveTouch. Difesa automatica: durante il rallentatore del tuffo basta un tocco sullo schermo.
func tuffo_tocco() -> bool:
	if g.mode != "play" or s.defman() or not in_defense() or g.dive_win == null or g.dive_win["done"]:
		return false
	s.punto.dive_tap()
	return true


## PWA: defTick. Difesa saltata: appena l'avversario ha il disco in mano (e si e' vista la fascia del cambio di possesso) il possesso si risolve da solo.
func def_tick() -> void:
	if g.opt.get("def") == 2 and g.holder != null and g.holder.t == 1 and g.hold_t > 0.45 and g.walk == null and can_skip_def():
		salta_difesa()


# ---------------------------------------------------------------- momenti, pausa, timeout, schemi, intervallo, meta simulata

## PWA: momentTick (13-momenti.js). All'inizio della meta: MATCH POINT o UNIVERSE POINT.
func moment_tick() -> void:
	if not g.in_match or g.drill != null or Js.vero(g.primi) or g.mode != "ready" or g.scheme_open or g.mom_pt == g.point_no:
		return
	g.mom_pt = g.point_no
	var a: float = g.score[0]
	var b: float = g.score[1]
	var tt: float = g.target - 1.0
	if a == tt and b == tt:
		s.ganci.emetti("band", ["UNIVERSE POINT", 2.4, "gold"])
		s.ganci.emetti("sfx", ["crowd", 0.8])
		s.ganci.emetti("vibe", [30])
	elif a == tt or b == tt:
		s.ganci.emetti("band", ["MATCH POINT" if a == tt else "MATCH POINT PER LORO", 1.7, "green" if a == tt else "red"])
		s.ganci.emetti("sfx", ["crowd", 0.35])


## PWA: openPause (50-schermate/05-...-pausa.js), la parte del motore. La partita si ferma davvero.
func pausa() -> bool:
	var duello: bool = g.mode == "cine" and not RegolePwa.solo_pwa
	if not g.in_match or not (g.mode == "play" or g.mode == "ready" or duello) or g.paused == true:
		return false
	g.paused = true
	g.scheme_open = true
	s.ganci.emetti("azzera_input")
	g.cdir = null
	return true


## PWA: closePause.
func riprendi() -> void:
	g.paused = false
	g.scheme_open = false


## PWA: il pulsante Timeout (bTO). Il campo si ferma, lo stall riparte da zero, si puo' cambiare lo schema d'attacco.
func timeout() -> bool:
	if not s.tmo.call_timeout(0):
		return false
	g.paused = true
	g.scheme_open = true
	s.ganci.emetti("azzera_input")
	g.high = false
	to_sch0 = g.sch["att"]
	return true


## PWA: toResume. Se lo schema d'attacco e' cambiato la squadra si rischiera subito.
func fine_timeout() -> void:
	if to_sch0 != null and to_sch0 != g.sch["att"]:
		s.tmo.timeout_rescheme()
	to_sch0 = null
	g.paused = false
	g.scheme_open = false


## PWA: choose(side,id) di openSchemes (08-schemi-fine-partita.js): schema d'attacco («att») o di difesa («def»).
func schema(lato: String, id: String) -> void:
	if lato != "def" or id != "zone" or not g.opt.get("difesa_torneo", false):
		g.sch[lato] = id


## Manuale (1) o saltata (2). Il valore 0 resta solo per le tracce della PWA.
func difesa_modo(v: int) -> void:
	if difesa_obbligatoria():
		return
	g.opt["def"] = v if RegolePwa.solo_pwa or v == 2 else 1
	g.cdir = null
	g.ctrl = null
	s.ganci.emetti("azzera_input")


## Apre una finestra che ferma il campo senza pausa (schemi, cambi): G.schemeOpen.
func apri_finestra() -> void:
	g.scheme_open = true
	swap_sel = null


## PWA: bGo (schemi) e bSubGo (cambi). Si richiude e a inizio meta la squadra si schiera con lo schema e la formazione scelti.
func chiudi_finestra() -> void:
	g.scheme_open = false
	swap_sel = null
	if g.mode == "ready":
		s.schier.place_teams(int(g.poss))


## PWA: il pulsante «Cambio automatico» dei cambi.
func cambio_automatico() -> void:
	s.rose.fix_lineup()
	if g.in_match and g.lines != null and Js.vero(g.line_k):
		g.lines[g.line_k] = s.rose.lineup_ids()
	swap_sel = null


## PWA: hCont dell'intervallo. Si riparte con il secondo tempo.
func secondo_tempo() -> bool:
	if g.mode != "half":
		return false
	s.punto.start_second_half()
	return true


## Simula la meta prima del pull. In Ultimate Team il comando è sempre disattivato.
func simula_meta(limite: int = 24000) -> bool:
	if g.opt.get("ultimate_team", false) or (not RegolePwa.solo_pwa and g.mode != "ready"):
		return false
	if not g.in_match or g.drill != null or Js.vero(g.primi) or g.paused == true or not (g.mode == "ready" or g.mode == "play"):
		return false
	var gc: GanciPartita = s.ganci
	var salvati: Dictionary = {}
	for k in ["toast", "sfx", "vibe", "shake", "cine"]:
		salvati[k] = gc.get(k)
	var c0: Variant = g.opt.get("cine")
	var tot: float = g.score[0] + g.score[1]
	if passi_simulazione == 0:
		passi_simulazione = 24000
		gc.emetti("azzera_input")
		g.cdir = null
		g.scheme_open = false
		if replay != null:
			replay.svuota()
	for k in salvati:
		gc.set(k, Callable())
	g.opt["cine"] = false
	g.auto = true
	# Lo stesso passo fisso anche quando il pulsante suddivide la meta tra più fotogrammi.
	var quanti: int = clampi(limite, 1, passi_simulazione)
	var n: int = 0
	if not RegolePwa.solo_pwa:
		PossessoRapido.new(s).simula(false)
	else:
		while n < quanti and (g.mode == "ready" or g.mode == "play") and g.score[0] + g.score[1] == tot:
			n += 1
			s.punto.update(1.0 / 60.0)
	for k in salvati:
		gc.set(k, salvati[k])
	g.opt["cine"] = c0
	g.auto = false
	passi_simulazione -= n
	if passi_simulazione > 0 and g.mode in ["ready", "play"] and g.score[0] + g.score[1] == tot:
		return true
	passi_simulazione = 0
	g.dive_win = null
	g.slow_tail = 0.0
	g.hold = false
	g.sprint = null
	g.ctrl = null
	gc.emetti("snap")
	if g.mode == "banner" and g.banner != null:
		g.banner["sim"] = 1   # meta simulata: niente esultanza (27-esultanze.js)
		gc.emetti("sfx", ["goal", g.banner["team"]])
	return true


## PWA: celStart, b.t += CEL_UNI_X. La fascia della meta vinta all'universe dura di piu' (l'esultanza della maglia): la chiede la grafica a inizio esultanza.
func allunga_banner(secondi: float) -> void:
	if g.mode == "banner" and g.banner != null:
		g.banner["t"] += secondi
