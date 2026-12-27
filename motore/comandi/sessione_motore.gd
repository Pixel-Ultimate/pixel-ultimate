class_name SessioneMotore
extends RefCounted
## La partita giocata, senza grafica: il ciclo per fotogramma della PWA (frame() in 90-avvio/02-audio-ciclo.js) nella parte che cambia lo stato,
## con i comandi di chi gioca, le scene a tempo e il replay. L'interfaccia (app/) la usa a ogni fotogramma; i test la usano da riga di comando.
## Registrazione degli input (piano, sezione 6.5): se `registrazione` non e' null, ogni fotogramma vi aggiunge {dt, zh, mira, c} con i comandi
## nell'ordine e nella fase in cui sono arrivati. Riprodotta con RiproduttoreIngressi, la stessa registrazione da' la stessa partita.
## Fasi di un comando (dove cade nel fotogramma della PWA): 0 prima del fotogramma (tocchi e pulsanti), 1 dopo G.tick+=dt (controller),
## 2 dopo pull, difesa saltata e momenti (tasti di direzione, pressione lunga). A fine partita chi l'ha creata chiama chiudi() (contratto C4).

## Comandi ammessi: nome -> [oggetto, metodo]. Sono anche i nomi salvati nella registrazione: non si rinominano.
const COMANDI: Dictionary = {
	"chiamata": ["comandi", "quick_call"], "marcatura": ["comandi", "toggle_dmode"], "rilascia": ["comandi", "rilascia"],
	"alto": ["comandi", "imposta_alto"], "tieni": ["comandi", "tieni"], "dir_difesa": ["comandi", "dir_difesa"],
	"prendi": ["comandi", "prendi_vicino"], "tele": ["comandi", "tele"], "eroe": ["comandi", "eroe"],
	"cambio": ["comandi", "tocca_cambio"], "cambia_tutti": ["comandi", "cambia_tutti"], "pulsante_difesa": ["comandi", "pulsante_difesa"], "cambio_automatico": ["comandi", "cambio_automatico"], "difesa_modo": ["comandi", "difesa_modo"], "cambia_difensore": ["comandi", "cambia_difensore"],
	"pull": ["comandi", "pull_tocco"], "salta_difesa": ["comandi", "salta_difesa"], "tuffo": ["comandi", "tuffo_tocco"],
	"pausa": ["comandi", "pausa"], "riprendi": ["comandi", "riprendi"], "timeout": ["comandi", "timeout"], "fine_timeout": ["comandi", "fine_timeout"],
	"schema": ["comandi", "schema"], "apri_finestra": ["comandi", "apri_finestra"], "chiudi_finestra": ["comandi", "chiudi_finestra"], "secondo_tempo": ["comandi", "secondo_tempo"],
	"simula_meta": ["comandi", "simula_meta"], "stacco_tocco": ["stacco", "tocco"], "stacco_salta": ["stacco", "salta"],
	"salta_replay": ["replay", "salta"],
}
const MESSAGGIO_PARTITA_VELOCE: String = "Partita veloce: non cambia la carriera."

var sim: MatchSim
var comandi: ComandiGiocatore
var stacco: Stacco
var replay: ReplayMeta
var prima_del_passo: Callable
var resto: float = 0.0                 # simRemainder: il tempo non ancora simulato (passo fisso di 1/60 s)
var registrazione: Variant = null      # Array di fotogrammi registrati, o null se non si registra
var ultimo_replay: Variant = null      # cio' che la grafica disegna al posto del campo durante il replay ({a, b, f}) o null
## A fine partita (recordFinishedMatch, ramo della carriera): la modalita' registra da se' la partita (segna G.recorded, rimette la forma, scrive G.finish).
## Predefinito (non collegato): la partita veloce, che non cambia nulla.
var alla_fine: Callable = Callable()
## Dopo la registrazione, una sola volta. Il pannello (a_over) aspetta l'esultanza.
var a_risultato: Callable = Callable()
## Chiamato con la PWA HOOKS.newMatch, dopo che il replay si e' svuotato (per la grafica).
var a_nuova_partita: Callable = Callable()
## I messaggi del motore per l'interfaccia (HOOKS.toast e HOOKS.over della PWA), dopo la parte che cambia lo stato: (testo, benefit, ex) e ().
var a_toast: Callable = Callable()
var a_over: Callable = Callable()
## HOOKS.injury: a fine meta ci sono infortunati in campo (lista dei giocatori): la sessione ferma il campo (G.schemeOpen) e l'interfaccia apre i cambi.
var a_injury: Callable = Callable()
## Verso in cui la grafica disegna il giocatore (p.fc della PWA, scritto dal disegno): serve solo all'animazione del tuffo. Predefinito 1.
var verso: Callable = Callable()

var _fase: int = 0
var _in_attesa: Array = []             # comandi arrivati prima del fotogramma (fase 0)
var _fotogramma: Variant = null        # il fotogramma che si sta registrando


func _init(partita: MatchSim) -> void:
	sim = partita
	comandi = ComandiGiocatore.new(sim)
	stacco = Stacco.new(sim)
	replay = ReplayMeta.new(sim)
	comandi.replay = replay
	sim.ganci.cine = stacco.inizia
	sim.ganci.new_match = _nuova_partita
	sim.ganci.toast = _toast
	sim.ganci.meta_decisiva = _fine_partita
	sim.ganci.over = _over
	sim.ganci.injury = _injury
	if sim.g.tick == null:
		sim.g.tick = 0.0   # G.tick=0 all'avvio della PWA (01-ciclo-principale.js): da li' conta il tempo reale


## «Riduci animazioni»: niente replay, risultato delle scene piu' breve (prefers-reduced-motion della PWA).
func imposta_riduci_animazioni(v: bool) -> void:
	stacco.riduci_animazioni = v
	replay.riduci_animazioni = v


## Un comando di chi gioca (vedi COMANDI). Restituisce il valore del comando (per esempio l'esito di «rilascia»).
func comando(nome: String, argomenti: Array = []) -> Variant:
	var voce: Array = COMANDI[nome]
	var riga: Array = [_fase, nome, argomenti.duplicate()]
	if registrazione != null:
		if _fotogramma != null:
			_fotogramma["c"].append(riga)   # durante il fotogramma (fasi 1 e 2, o la fase 0 riprodotta)
		else:
			_in_attesa.append(riga)         # tra un fotogramma e l'altro: va nella fase 0 del prossimo
	return (get(voce[0]) as Object).callv(voce[1], argomenti)


## Un fotogramma (frame() della PWA). fonte: oggetto con comandi_fase(n), mira() -> [wx, wy] o null, attesa_zoom() -> bool;
## dal vivo e' l'interfaccia (comandi_fase(0) non fa niente: i tocchi sono gia' arrivati), nei test un RiproduttoreIngressi.
func fotogramma(dt: float, fonte: Object) -> void:
	var g: StatoPartita = sim.g
	if registrazione != null:
		_fotogramma = {"dt": dt, "zh": false, "mira": null, "c": _in_attesa}
		_in_attesa = []
		registrazione.append(_fotogramma)
	_fase = 0
	fonte.comandi_fase(0)
	g.tick = float(g.tick) + dt
	_fase = 1
	fonte.comandi_fase(1)
	comandi.pull_tick()
	comandi.def_tick()
	comandi.moment_tick()
	_fase = 2
	fonte.comandi_fase(2)
	var mira: Variant = fonte.mira()
	comandi.sync_call(mira)
	var zh: bool = fonte.attesa_zoom()
	g.zoom_hold = zh
	if _fotogramma != null:
		_fotogramma["mira"] = mira
		_fotogramma["zh"] = zh
	_fase = 0
	if g.paused == true or zh or g.scheme_open:
		resto = 0.0
	elif g.mode == "cine":
		resto = 0.0
		stacco.aggiorna(dt)
	else:
		resto = sim.punto.advance_simulation(resto, dt, _passo)
	if not Js.vero(g.primi):
		replay.controlla()
	ultimo_replay = replay.applica(dt)
	_fotogramma = null


func _passo(step: float) -> bool:
	var g: StatoPartita = sim.g
	if not Js.vero(g.primi):
		replay.registra(step)
	if prima_del_passo.is_valid():
		prima_del_passo.call(sim)
	sim.punto.update(step)
	return g.paused != true and not g.scheme_open and g.mode != "cine"


## PWA: recordFinishedMatch (08-schemi-fine-partita.js), la parte comune: il risultato si registra una volta sola e la forma torna quella vera.
func registra_se_decisa() -> void:
	var g: StatoPartita = sim.g
	if not g.recorded and maxf(g.score[0], g.score[1]) >= g.target:
		_fine_partita()


func _fine_partita() -> void:
	var g: StatoPartita = sim.g
	if not g.in_match or g.recorded == true:
		return
	if alla_fine.is_valid():
		alla_fine.call()   # prima che G.recorded sia vero: la carriera lo controlla e altrimenti non registrerebbe nulla
	else:
		g.recorded = true
		sim.prep.restore_form()
		g.finish = {"msg": MESSAGGIO_PARTITA_VELOCE, "grow": [], "mny": "", "hurt": [], "title": null}
	if a_risultato.is_valid():
		a_risultato.call()


## PWA: HOOKS.toast (20-ui/01-base-camera.js), la parte che scrive nello stato: chi prende in tuffo resta a terra (p.dv), chi prende in salto
## o a una mano ha la sua posa per un attimo (p.cfx). Polvere, scintille e scritte li fa poi la grafica (a_toast) con il suo caso.
func _toast(testo: Variant = null, benefit: Variant = null, ex: Variant = null) -> void:
	var g: StatoPartita = sim.g
	var txt: String = "" if testo == null else str(testo)
	var tk: float = float(g.tick)
	if txt != "Presa mancata" and txt.begins_with("Presa"):
		if ex is Dictionary and ex.get("p") != null:
			var p: GiocatoreSim = ex["p"]
			if ex.get("ck") == "tuffo":
				if p.dv == null:
					p.dv = {"t0": tk - 0.3, "dir": _verso(p), "end": tk, "landed_fx": true}
			else:
				p.cfx = {"k": ex["ck"] if Js.vero(ex.get("ck")) else "", "until": tk + 0.42}
	elif not txt.begins_with("Tuffo mancat") and not txt.begins_with("Tuffi mancat") and _blocco.search(txt) != null:
		if txt.to_lower().contains("tuffo") and g.holder != null and g.holder.dv == null:
			g.holder.dv = {"t0": tk - 0.3, "dir": _verso(g.holder), "end": tk, "landed_fx": true}   # il difensore che ha preso il disco in tuffo e' a terra
	if a_toast.is_valid():
		a_toast.call(testo, benefit, ex)


var _blocco: RegEx = RegEx.create_from_string("Intercetto|Handblock|Bloccat|Blocco|terra|Fuori!|Stall")


func _verso(p: GiocatoreSim) -> int:
	if verso.is_valid():
		var v: Variant = verso.call(p)
		if Js.vero(v):
			return int(v)
	return 1


## PWA: HOOKS.over = showOver, che registra il risultato (se non era gia' fatto) e mostra la fine.
func _over() -> void:
	_fine_partita()
	if a_over.is_valid():
		a_over.call()


## PWA: HOOKS.injury (50-schermate/05-...-pausa.js), la parte che scrive nello stato: il campo aspetta i cambi.
func _injury(lista: Array) -> void:
	sim.g.scheme_open = true
	comandi.swap_sel = int(lista[0].id)
	if a_injury.is_valid():
		a_injury.call(lista)


func _nuova_partita() -> void:
	replay.nuova_partita()
	if a_nuova_partita.is_valid():
		a_nuova_partita.call()


## Contratto C4: a fine partita si scioglie il ciclo di riferimenti tra la partita, i suoi sistemi e i comandi.
func chiudi() -> void:
	prima_del_passo = Callable()
	if sim == null:
		return
	sim.ganci.cine = Callable()
	sim.ganci.new_match = Callable()
	sim.ganci.toast = Callable()
	sim.ganci.meta_decisiva = Callable()
	sim.ganci.over = Callable()
	sim.ganci.injury = Callable()
	a_injury = Callable()
	a_toast = Callable()
	a_over = Callable()
	a_risultato = Callable()
	verso = Callable()
	for sistema in [comandi, stacco, replay]:
		sistema.chiudi()
	comandi.replay = null
	replay.cattura = Callable()
	alla_fine = Callable()
	a_nuova_partita = Callable()
	sim.chiudi()
	sim = null


## Prototipo locale. Il lato è assegnato dalla sessione, le coordinate sono metri di campo.
func abilita_duello_locale() -> void:
	var g := sim.g
	g.opt = g.opt.duplicate()
	g.opt.merge({"due_umani": true, "duello_locale": true, "difesa_torneo": true, "difesa_eventi": true, "def": 1}, true)
	g.hb_wifi = {}
	g.recupero_hb = [0.0, 0.0]
	g.auto = false
	g.dmode = [0, 0]
	g.cdir = null


func _campo_duello(lato: int) -> bool:
	var g := sim.g
	return lato in [0, 1] and g.opt.get("due_umani", false) and g.mode == "play" and g.paused != true and not g.scheme_open and g.freeze <= 0 and g.walk == null and g.pull == null and g.goal_wait == null


func mira_duello(lato: int, attiva: bool) -> bool:
	var g := sim.g
	if not _campo_duello(lato) or g.poss != lato or g.holder == null or g.flight != null or g.hb_wifi.has("punto"):
		return false
	if attiva and not g.hb_wifi.is_empty():
		return false
	g.hb_att = null
	g.hb_wifi = {"h": g.holder, "q": g.marker} if attiva else {}
	return true


func lancio_duello(lato: int, punto: Vector2, alto: bool = false) -> bool:
	var g := sim.g
	var h: GiocatoreSim = g.holder
	if not _campo_duello(lato) or g.poss != lato or h == null or h.t != lato or g.flight != null:
		return false
	if g.hb_wifi.has("punto"):
		return false
	if not punto.is_finite() or punto.x < 0 or punto.x > Campo.FIELD_L or punto.y < 0 or punto.y > Campo.FIELD_W or MathJs.hypot(punto.x - h.x, punto.y - h.y) < 3.5:
		mira_duello(lato, false)
		return false
	var q: GiocatoreSim = g.marker
	if q != null and q == g.ctrl and q.t != lato and Vector2(h.x - q.x, h.y - q.y).length() < 3.8:
		g.hb_wifi = {"h": h, "q": q, "punto": punto, "alto": alto, "remain": 0.10}
		return true
	g.hb_wifi = {}
	g.hb_att = null
	return _rilascia_duello(h, punto, alto)


func _rilascia_duello(h: GiocatoreSim, punto: Vector2, alto: bool) -> bool:
	var mira := sim.lanci.compute_aim(h, punto.x, punto.y, alto, true)
	sim.lanci.do_throw(h, mira.x, mira.y, mira.intended, alto, 1.0)
	return true


func aggiorna_rilascio(dt: float) -> void:
	var g := sim.g
	for lato in 2:
		g.recupero_hb[lato] = maxf(0.0, g.recupero_hb[lato] - dt)
	var w: Dictionary = g.hb_wifi
	if w.is_empty():
		return
	if g.holder != w.h or not _campo_duello(w.h.t) or g.flight != null:
		g.hb_wifi = {}
		g.hb_att = null
		return
	if not w.has("punto"):
		w.q = g.marker
		if g.hb_att != null:
			var eta: float = 0.8 - g.recupero_hb[1 - g.poss]
			if eta >= 0.8 or g.hb_att.q != g.marker:
				g.hb_att = null
			elif eta > 0.150001:
				g.hb_att.qual = maxf(0.0, 0.59 * (0.8 - eta) / 0.65)
		return
	w.remain -= dt
	if w.remain <= 0.000001:
		g.hb_wifi = {}
		_rilascia_duello(w.h, w.punto, w.alto)


func difesa_duello(lato: int, azione: String, valore: Vector2, indice: int) -> bool:
	var g := sim.g
	if not _campo_duello(lato) or g.poss == lato or not valore.is_finite():
		return false
	var ia := sim.ia_def
	match azione:
		"handblock":
			if g.recupero_hb[lato] > 0.000001 or sim.lanci.hb_window() == null:
				return false
			g.recupero_hb[lato] = 0.8
			g.hb_att = {"q": g.marker, "qual": 1.0}
			return true
		"anticipa":
			if g.dive_win != null and g.dive_win.get("anticipo", false):
				return sim.punto.dive_tap()
			if not ia.anticipo_pronto():
				return false
			ia.avvia_anticipo()
			return true
		"marcatura":
			g.dmode[lato] = 1 - int(g.dmode[lato])
			return true
	if ia.recupero_anticipo():
		return false
	match azione:
		"cambio":
			ia.cycle_ctrl(indice)
		"marcatore":
			if g.marker == null or g.flight != null or g.marker.t != lato:
				return false
			ia.seleziona_torneo(g.marker)
		"seleziona":
			return comandi.prendi_vicino(valore.x, valore.y, lato)
		_:
			return false
	return true


func guida_duello(lato: int, indice: int, leva: Vector2) -> bool:
	var g := sim.g
	if indice == -1 and lato in [0, 1]:
		indice = sim.t[lato].find(g.ctrl)
	if not _campo_duello(lato) or g.poss != 1 - lato or indice < 0 or indice >= sim.t[lato].size() or not leva.is_finite():
		return false
	if g.ctrl != sim.t[lato][indice]:
		if sim.ia_def.recupero_anticipo():
			return false
		sim.ia_def.seleziona_torneo(sim.t[lato][indice])
	var v := leva.limit_length()
	if v == Vector2.ZERO:
		comandi.dir_difesa(null)
	else:
		comandi.dir_difesa(v.x, v.y)
	return true


func tocco_duello(lato: int, scena: int) -> bool:
	return sim.g.opt.get("due_umani", false) and sim.g.mode == "cine" and scena == stacco.id_scena and stacco.tocco(lato)
