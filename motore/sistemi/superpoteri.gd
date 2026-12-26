class_name Superpoteri
extends SistemaSim
## Modalita' Superpoteri (motore): ogni squadra ha fino a 3 eroi tra Lupo mannaro, Giraffa, Polpo, Telecinetico, Clone, Stregone di ghiaccio, Mietitore, Signore del vento
## e Signore del tempo; ogni eroe ha il suo timer (g.hz[squadra][eroe] = secondi di ricarica) e si trasforma in campo per HERO[k].dur secondi. Le combo (g.cb, g.cmb)
## nascono da due eroi insieme. Vale solo con g.heroOn. PWA: 27-superpoteri.js.
## p.hero = eroe del giocatore, p.hx = secondi di trasformazione che restano. La copia del clone (g.dec[squadra]) e' un GiocatoreSim con fake = true.

const FIELD_L: float = Campo.FIELD_L
const FIELD_W: float = Campo.FIELD_W
const MID: float = Campo.MID
const HERO: Dictionary = {
	"lupo": {"n": "Lupo mannaro", "dur": 8, "cd": 22, "txt": "Velocità, scatto, salto e resistenza molto più alti"},
	"giraffa": {"n": "Giraffa", "dur": 9, "cd": 24, "txt": "Vince tutti i duelli in aria e prende i dischi più alti"},
	"polpo": {"n": "Polpo", "dur": 8, "cd": 22, "txt": "Braccia lunghissime: intercetta molto più facilmente"},
	"tele": {"n": "Telecinetico", "dur": 7, "cd": 22, "txt": "Guida il disco in volo col dito: cambia la direzione, non la distanza"},
	"clone": {"n": "Clone", "dur": 8, "cd": 24, "txt": "Si sdoppia: tu sai qual è il vero, gli avversari no. La copia serve solo a distrarre"},
	"ghiaccio": {"n": "Stregone di ghiaccio", "dur": 6, "cd": 24, "txt": "Un’onda di freddo rallenta gli avversari che ha intorno"},
	"mietitore": {"n": "Mietitore", "dur": 8, "cd": 24, "txt": "Gli avversari si stancano molto più in fretta"},
	"vento": {"n": "Signore del vento", "dur": 8, "cd": 24, "txt": "Il vento è a favore: i tuoi lanci vanno più lontano e più dritti, quelli avversari sbandano"},
	"tempo": {"n": "Signore del tempo", "dur": 7, "cd": 24, "txt": "In difesa lo stall avversario corre e i cerchi rallentano; in attacco tutto va al rallentatore"}}
const HERO_K: Array[String] = ["lupo", "giraffa", "polpo", "tele", "clone", "ghiaccio", "mietitore", "vento", "tempo"]
const TEMPO_STALL: float = 1.5   # signore del tempo: stall avversario, rallentatore in attacco e sui cerchi, stall e precisione dell'IA
const TEMPO_SLOW: float = 0.6
const TEMPO_RING: float = 0.5
const TEMPO_OWN: float = 0.6
const TEMPO_AIM: float = 0.8
## COMBO: chiave = i due eroi in ordine alfabetico.
const HERO_COMBO: Dictionary = {
	"giraffa+tempo": {"n": "Volo lento", "txt": "la giraffa arriva ancora più in alto e più lontano"},
	"ghiaccio+tempo": {"n": "Era glaciale", "txt": "un’onda di freddo più larga che congela il doppio, e lo stall di chi è congelato corre ancora di più"},
	"polpo+tempo": {"n": "Riflessi", "txt": "il polpo allunga ancora di più le braccia e i cerchi di handblock e tuffo vanno ancora più piano"},
	"giraffa+tele": {"n": "Ascensore", "txt": "la giraffa arriva più in alto e le sue prese sono quasi sicure, anche contese"},
	"giraffa+vento": {"n": "Corrente ascensionale", "txt": "i lanci della squadra vanno altri 10 metri più lontano e la giraffa arriva più in alto"},
	"polpo+tele": {"n": "Rubata guidata", "txt": "il disco che il polpo intercetta riparte subito verso un compagno libero"},
	"lupo+polpo": {"n": "Branco", "txt": "in difesa lo stall avversario corre e i loro lanci sono meno precisi"},
	"clone+lupo": {"n": "Branco di lupi", "txt": "anche la copia diventa un lupo, corre come lui e inganna di più"},
	"lupo+vento": {"n": "Corsa nel vento", "txt": "il lupo corre ancora più veloce e le sue prese sono quasi sicure"},
	"tele+vento": {"n": "Uragano", "txt": "il disco guidato può andare fino a 15 metri più lontano"},
	"ghiaccio+mietitore": {"n": "Gelo mortale", "txt": "chi è congelato perde energia il doppio più in fretta"},
	"clone+ghiaccio": {"n": "Specchio di ghiaccio", "txt": "la copia è di ghiaccio: chi le sta addosso resta congelato"},
	"clone+mietitore": {"n": "Ombra", "txt": "la copia è un’ombra: chi le sta addosso perde energia"}}
const COMBO_DROP: float = 0.15   # prese quasi sicure (frazione degli errori)
const COMBO_RUN: float = 1.12    # velocita' del lupo
const COMBO_EXT: float = 15.0    # metri in piu' del disco guidato
const COMBO_DUR: float = 6.0     # durata della combo
const CB_CMP: float = 0.035      # riempimento della barra: passaggio, blocco, meta
const CB_BLK: float = 0.12
const CB_PT: float = 0.1
const CB_PER: float = 1.3
const CB_WIN: float = 0.2
const VENTO_R: float = 10.0   # signore del vento: metri di gittata in piu' (o in meno per gli avversari), dispersione dei lanci
const VENTO_OK: float = 0.8
const VENTO_KO: float = 1.35
const ICE_R: float = 12.0   # onda di freddo: raggio (m), durata del gelo (s), quanto rallenta subito (55%, poi sempre meno)
const ICE_T: float = 4.0
const ICE_K: float = 0.55
const REAP_DRAIN: float = 5.0   # mietitore: energia persa al secondo da ogni avversario in campo, e quanto costano di piu' i loro scatti
const REAP_K: float = 2.5
const HERO_N: int = 3
const HERO_LV_MAX: int = 5
const HERO_LV_D: float = 0.1   # livello 5: trasformazione +40%, ricarica -32%
const HERO_LV_C: float = 0.08
const HERO_TK_ROT: float = 2.4   # radianti al secondo: quanto in fretta il telecinetico puo' girare il disco
const HERO_LUPO: Dictionary = {"vel": 18, "sca": 18, "agi": 15, "sal": 12, "res": 15, "tuf": 10, "dif": 6}
const HERO_START: float = 8.0   # secondi di gioco prima del primo potere: nessuno si trasforma al pull
const CLONE_FOOL: float = 0.6   # quanto spesso un marcatore segue la copia (meno con Visione alta)
const HERO_PASS: float = 3.5


## Un numero che puo' mancare (campo creato a meta' partita): null = 0.
static func _n(v: Variant) -> float:
	return 0.0 if v == null else float(v)


# ---------------------------------------------------------------- combo e tempo

## PWA: comboKey(a,b). Le due chiavi in ordine alfabetico.
static func chiave_coppia(a: String, b: String) -> String:
	return a + "+" + b if a < b else b + "+" + a


func combo_key(a: String, b: String) -> String:
	return chiave_coppia(a, b)


static func combo_draft(ck: String) -> bool:
	return ck != "giraffa+vento" and HERO_COMBO.has(ck)


## PWA: comboOn(t,k).
func combo_on(team: int, k: String) -> bool:
	if not g.hero_on or g.cmb == null:
		return false
	var c: Variant = g.cmb[team]
	return c != null and c["k"] == k


## PWA: comboFor(t,k). La combo che l'eroe k puo' fare adesso con un altro eroe gia' trasformato (o null).
func combo_for(team: int, k: String) -> Variant:
	if not g.hero_on or g.hz == null:
		return null
	for o in HERO_K:
		if o == k:
			continue
		var ck: String = combo_key(k, o)
		if not g.draft_eroi.is_empty():
			if combo_draft(ck) and hero_ready(team, o):
				return ck
		elif HERO_COMBO.has(ck) and hero_on(hero_of(team, o), o):
			return ck
	return null


## PWA: comboReady(t,k).
func combo_ready(team: int, k: String) -> bool:
	if not g.draft_eroi.is_empty():
		return g.cmb[team] == null and hero_ready(team, k) and combo_for(team, k) != null
	return g.cb != null and g.cb[team] >= 1.0 and not (g.cmb != null and g.cmb[team] != null) and hero_ready(team, k) and combo_for(team, k) != null


## PWA: tempoOn(t). Il signore del tempo di questa squadra e' trasformato?
func tempo_on(team: int) -> bool:
	return (team == 0 or team == 1) and hero_on(hero_of(team, "tempo"), "tempo")


## PWA: tempoAI(t). Per l'IA il rallentatore non ha senso: riceve l'effetto equivalente.
func tempo_ai(team: int) -> bool:
	return team == 1 or g.auto


## PWA: heroStallK(P). Moltiplicatore dello stall della squadra P che attacca.
func hero_stall_k(pp: int) -> float:
	if not g.hero_on or g.hz == null:
		return 1.0
	var k: float = 1.0
	if tempo_on(1 - pp) and g.draft_eroi.is_empty():
		k *= TEMPO_STALL
		if combo_on(1 - pp, "ghiaccio+tempo") and g.holder != null and _n(g.holder.frz) > 0.0:
			k *= 1.5
	if g.draft_eroi.is_empty() and tempo_on(pp) and tempo_ai(pp):
		k *= TEMPO_OWN
	if g.draft_eroi.is_empty() and combo_on(1 - pp, "lupo+polpo"):
		k *= 1.5   # «Branco»: la marcatura e' asfissiante
	return k


## PWA: heroAimK(t). Precisione dei lanci (in planThrow).
func hero_aim_k(team: int) -> float:
	if not g.hero_on:
		return 1.0
	return (TEMPO_AIM if (g.draft_eroi.is_empty() and tempo_on(team) and tempo_ai(team) and g.poss == team) else 1.0) * (1.25 if g.draft_eroi.is_empty() and combo_on(1 - team, "lupo+polpo") else 1.0)


## PWA: heroTimeTick(dtr). Rallentatore della tua partita (g.tm_k, sul tempo di gioco).
func hero_time_tick(dtr: float) -> float:
	var gg: float = 1.0
	if g.draft_eroi.is_empty() and g.hero_on and g.hz != null and not g.auto and tempo_on(0) and g.mode == "play":
		if g.poss == 0 and g.pull == null:
			gg = TEMPO_SLOW
		elif g.poss == 1 and (g.dive_win != null or s.lanci.hb_window() != null):
			gg = TEMPO_RING * 0.7 if combo_on(0, "polpo+tempo") else TEMPO_RING
	if not g.draft_eroi.is_empty() and not g.auto and g.poss == 1 and combo_on(0, "polpo+tempo") and (g.dive_win != null or s.lanci.hb_window() != null):
		gg = TEMPO_RING * 0.7
	g.tm_k = g.tm_k + (gg - g.tm_k) * (1.0 - MathJs.exp(-dtr * 8.0))
	return g.tm_k


## PWA: heroWind(t). +1 se la squadra t ha il vento a favore, -1 se ce l'ha contro, 0 altrimenti.
func hero_wind(team: int) -> float:
	if not g.hero_on or g.hz == null or (team != 0 and team != 1):
		return 0.0
	return (1.0 if hero_on(hero_of(team, "vento"), "vento") else 0.0) - (1.0 if hero_on(hero_of(1 - team, "vento"), "vento") else 0.0)


## PWA: heroSlow(p). In vmaxOf e accOf: il gelo dello stregone, e il lupo della «Corsa nel vento».
func hero_slow(p: GiocatoreSim) -> float:
	if p.frz == null and not g.hero_on and g.draft_eroi.is_empty():
		return 1.0   # le partite senza superpoteri
	if not g.draft_eroi.is_empty() and g.draft_eroi.get("blocco", {}).has(p):
		return 0.0
	var frz: float = _n(p.frz)
	return (1.0 - ICE_K * minf(1.0, frz / ICE_T) if frz > 0.0 else 1.0) * (COMBO_RUN if (hero_on(p, "lupo") and combo_on(p.t, "lupo+vento")) else 1.0)


## PWA: heroDrain(p). Negli scatti di chi ha contro un mietitore trasformato.
func hero_drain(p: GiocatoreSim) -> float:
	return REAP_K if (g.draft_eroi.is_empty() and g.hero_on and g.hz != null and hero_on(hero_of(1 - p.t, "mietitore"), "mietitore")) else 1.0


## PWA: heroLvOf(p).
func hero_lv_of(p: GiocatoreSim) -> int:
	var l: int = int(_n(p.hlv)) if p != null else 0
	return clampi(l if l != 0 else 1, 1, HERO_LV_MAX)


## PWA: heroDur(k,lv).
func hero_dur(k: String, lv: int) -> float:
	return durata_livello(k, lv)


static func durata_livello(k: String, lv: int) -> float:
	return HERO[k]["dur"] * (1.0 + HERO_LV_D * ((lv if lv != 0 else 1) - 1))


## PWA: heroCd(k,lv).
func hero_cd(k: String, lv: int) -> float:
	return HERO[k]["cd"] * (1.0 - HERO_LV_C * ((lv if lv != 0 else 1) - 1))


## PWA: heroRand(). Mischia gli eroi con `sort(() => Math.random() - 0.5)` di V8 (ordinamento per inserzione binaria: stessa sequenza di estrazioni) e prende i primi HERO_N.
func hero_rand() -> Array:
	var a: Array = HERO_K.duplicate()
	var n: int = a.size()
	var cmp: Callable = func() -> float: return s.rng.prossimo() - 0.5
	# CountAndMakeRun (V8): la corsa iniziale, ascendente o discendente
	var run_len: int = 2
	var order: float = cmp.call()
	var descending: bool = order < 0.0
	var idx: int = 2
	while idx < n:
		order = cmp.call()
		if descending:
			if order >= 0.0:
				break
		else:
			if order < 0.0:
				break
		run_len += 1
		idx += 1
	if descending:
		var lo: int = 0
		var hi: int = run_len - 1
		while lo < hi:
			var tmp: Variant = a[lo]
			a[lo] = a[hi]
			a[hi] = tmp
			lo += 1
			hi -= 1
	# BinaryInsertionSort (V8) dal termine della corsa fino alla fine
	var start: int = run_len
	while start < n:
		var left: int = 0
		var right: int = start
		var pivot: Variant = a[start]
		while left < right:
			var mid: int = left + ((right - left) >> 1)
			order = cmp.call()
			if order < 0.0:
				right = mid
			else:
				left = mid + 1
		var p: int = start
		while p > left:
			a[p] = a[p - 1]
			p -= 1
		a[left] = pivot
		start += 1
	return a.slice(0, HERO_N)


# ---------------------------------------------------------------- eroi: stato e uso

## PWA: heroOn(p,k). p e' trasformato (in questo eroe, se k e' dato)?
func hero_on(p: Variant, k: String = "") -> bool:
	return g.hero_on and p != null and _n(p.hx) > 0.0 and (k == "" or p.hero == k)


## PWA: heroDuel(p). La giraffa vince i duelli in aria (contro un'altra giraffa decide il resto).
func hero_duel(p: GiocatoreSim) -> float:
	if not g.draft_eroi.is_empty():
		return (18.0 if hero_on(p) else 6.0) if p.hero == "giraffa" else 0.0
	return 400.0 if hero_on(p, "giraffa") else 0.0


## PWA: heroGirK(t). Combo che allungano la giraffa.
func hero_gir_k(team: int) -> bool:
	return combo_on(team, "giraffa+tele") or (g.draft_eroi.is_empty() and (combo_on(team, "giraffa+tempo") or combo_on(team, "giraffa+vento")))


## PWA: heroReach(p).
func hero_reach(p: GiocatoreSim) -> float:
	if not g.draft_eroi.is_empty() and p.hero == "giraffa" and not hero_on(p):
		return 0.45
	if hero_on(p, "giraffa"):
		return 1.8 if hero_gir_k(p.t) else 0.9
	return 0.0


## PWA: heroDropK(p). Errori di presa: la giraffa dell'«Ascensore» e il lupo della «Corsa nel vento» non sbagliano quasi mai.
func hero_drop_k(p: GiocatoreSim) -> float:
	if not g.hero_on or g.cmb == null:
		return 1.0
	return COMBO_DROP if ((hero_on(p, "giraffa") and combo_on(p.t, "giraffa+tele")) or (hero_on(p, "lupo") and combo_on(p.t, "lupo+vento"))) else 1.0


## PWA: heroRange(t). Gittata in piu' della squadra t (throwMax, throwComf): il signore del vento, e la «Corrente ascensionale».
func hero_range(team: int) -> float:
	return VENTO_R * hero_wind(team) + (VENTO_R if combo_on(team, "giraffa+vento") else 0.0)


## PWA: heroZ(p). In reachZ: fin dove arriva con la mano.
func hero_z(p: GiocatoreSim) -> float:
	if hero_on(p, "giraffa"):
		return 2.0 if hero_gir_k(p.t) else 1.2
	if chimera(p):
		return 1.35
	if hero_on(p, "polpo"):
		return 1.2 if combo_on(p.t, "polpo+tempo") else 0.8
	return 0.0


## PWA: heroLane(p). In laneR: quanto si allunga di lato per intercettare.
func hero_lane(p: GiocatoreSim) -> float:
	if chimera(p):
		return 2.8
	if not g.draft_eroi.is_empty() and p.hero == "polpo" and not hero_on(p):
		return 1.4
	if hero_on(p, "polpo"):
		return 3.4 if combo_on(p.t, "polpo+tempo") else 2.4
	return 1.0


## PWA: heroAssign(list,keys). Sceglie gli eroi tra una lista di giocatori: il telecinetico a un handler, il lupo al piu' veloce, la giraffa a chi salta di piu'...
func hero_assign(lista: Array, keys: Variant = null) -> void:
	var ks: Array = keys if keys != null else HERO_K
	var free: Array = []
	for p in lista:
		if p != null:
			free.append(p)
			p.hero = null
			p.hx = 0.0
	var pick: Callable = func(k: String, f: Callable) -> void:
		if free.is_empty() or not ks.has(k):
			return
		var ord: Array = Js.ordina_stabile(free, func(a: GiocatoreSim, b: GiocatoreSim) -> float: return f.call(b) - f.call(a))   # (le lambda di GDScript non riassegnano le variabili catturate: si lavora sulla lista in place)
		free.clear()
		free.append_array(ord)   # come sort() di JavaScript, che riordina la lista stessa: i pareggi dei pick successivi partono da questo ordine
		var p: GiocatoreSim = free.pop_front()
		p.hero = k
		if p.tratto == "poser":
			p.tratto = null   # il Poser cambia p.s come il lupo: un eroe non lo ha
	pick.call("tele", func(p: GiocatoreSim) -> float: return p.s.lan + p.s.vis + (20.0 if p.role == "H" else 0.0))
	pick.call("lupo", func(p: GiocatoreSim) -> float: return p.s.vel + p.s.sca + p.s.agi)
	pick.call("giraffa", func(p: GiocatoreSim) -> float: return p.s.sal * 2.0 + p.s.pre)
	pick.call("polpo", func(p: GiocatoreSim) -> float: return p.s.dif * 2.0 + p.s.agi)
	pick.call("clone", func(p: GiocatoreSim) -> float: return p.s.vel + p.s.agi + (20.0 if p.role == "C" else 0.0))
	pick.call("ghiaccio", func(p: GiocatoreSim) -> float: return p.s.vis + p.s.dif)
	pick.call("mietitore", func(p: GiocatoreSim) -> float: return p.s.res * 2.0 + p.s.dif)
	pick.call("vento", func(p: GiocatoreSim) -> float: return p.s.spa * 2.0 + p.s.lan)
	pick.call("tempo", func(p: GiocatoreSim) -> float: return p.s.vis * 2.0 + p.s.lan)


## PWA: heroOf(t,k). Il giocatore in campo che ha l'eroe k (o null).
func hero_of(team: int, k: String) -> GiocatoreSim:
	for p in t[team]:
		if p.hero == k:
			return p
	return null


## PWA: heroInit(k0,k1). Avvia i timer degli eroi.
func hero_init(k0: Variant = null, k1: Variant = null) -> void:
	g.hzm = [{}, {}]
	g.hz = [{}, {}]
	g.cb = [0.0, 0.0]
	g.cmb = [null, null]
	g.cbl = null
	g.tm_k = 1.0
	g.dec = [null, null]
	g.hk = [k0 if k0 != null else HERO_K.duplicate(), k1 if k1 != null else HERO_K.duplicate()]
	for team in [0, 1]:
		for k in HERO_K:
			g.hz[team][k] = HERO_START


## PWA: heroReady(t,k). L'eroe si puo' usare adesso?
func hero_ready(team: int, k: String) -> bool:
	if not g.draft_eroi.is_empty():
		var p: GiocatoreSim = hero_of(team, k)
		return g.mode == "play" and g.pull == null and p != null and not hero_on(p) and not chimera(p) and DraftEroi.carica(g, team, k) >= 1.0
	return g.hero_on and g.hz != null and g.mode == "play" and g.pull == null and g.hz[team][k] <= 0.0 and hero_of(team, k) != null


## PWA: heroUse(t,k,combo). Trasforma l'eroe k della squadra t (con la combo se pronta e richiesta).
func hero_use(team: int, k: String, combo: bool = false) -> bool:
	if not hero_ready(team, k):
		return false
	var ck: Variant = combo_for(team, k) if (combo and combo_ready(team, k)) else null
	if not g.draft_eroi.is_empty():
		_usa_carica(team, k, ck)
		return true
	var p: GiocatoreSim = hero_of(team, k)
	var lv: int = hero_lv_of(p)
	var du: float = hero_dur(k, lv)
	p.hx = du
	p.hxd = du
	g.hz[team][k] = du + hero_cd(k, lv)
	if g.hzm != null:
		g.hzm[team][k] = g.hz[team][k]
	if k == "clone":
		clone_make(p)
	if k == "ghiaccio":
		for q in t[1 - team]:
			if MathJs.hypot(q.x - p.x, q.y - p.y) <= ICE_R:
				q.frz = ICE_T   # l'onda di freddo: chi e' dentro il raggio si congela
	if k == "lupo" and p.hrb == null:
		p.hrb = p.s
		p.s = p.s.duplicate()
		for sk in HERO_LUPO:
			p.s[sk] = p.s[sk] + HERO_LUPO[sk]
	if not g.st.has("hero"):
		g.st["hero"] = [0, 0]
	g.st["hero"][team] += 1
	s.ganci.emetti("hero", [p, k, true])
	if ck != null:
		g.cb[team] = 0.0
		g.cmb[team] = {"k": ck, "t": COMBO_DUR, "b0": g.st["blk"][team] if g.st.has("blk") else 0}
		if not g.st.has("combo"):
			g.st["combo"] = [0, 0]
		g.st["combo"][team] += 1
		if ck == "ghiaccio+tempo":
			var w: GiocatoreSim = hero_of(team, "ghiaccio")
			if w == null:
				w = p
			for q in t[1 - team]:
				if MathJs.hypot(q.x - w.x, q.y - w.y) <= ICE_R * 1.5:
					q.frz = ICE_T * 2.0   # era glaciale: un'onda piu' larga che congela il doppio
		s.ganci.emetti("combo", [team, ck, p])
	return true


func chimera(p: GiocatoreSim) -> bool:
	return not g.draft_eroi.is_empty() and p.hero in ["lupo", "polpo"] and combo_on(p.t, "lupo+polpo")


func _usa_carica(team: int, k: String, ck: Variant) -> void:
	var p: GiocatoreSim = hero_of(team, k)
	var chiavi: Array = [k] if ck == null else Array(str(ck).split("+"))
	for id in chiavi:
		var eroe: GiocatoreSim = hero_of(team, id)
		g.draft_eroi["carica"][team][id] = 0
		_attiva_abilita(eroe, id, ck)
	if ck != null:
		var durata: float = 999.0 if ck == "lupo+polpo" else COMBO_DUR
		g.cmb[team] = {"k": ck, "t": durata, "b0": g.st["blk"][team]}
		if not g.st.has("combo"):
			g.st["combo"] = [0, 0]
		g.st["combo"][team] += 1
		s.ganci.emetti("combo", [team, ck, p])


const BONUS_DRAFT := {
	"lupo": ["vel", "sca", "sal"], "giraffa": ["sal", "pre"], "polpo": ["dif", "tuf"],
	"tele": ["lan", "vis"], "clone": ["agi", "vel"], "ghiaccio": ["dif", "vis"],
	"mietitore": ["res", "dif"], "vento": ["spa", "lan"], "tempo": ["vis", "lan"]
}


static func bonus_draft(k: String, lv: int) -> Dictionary:
	var passi := clampi(lv, 1, DraftEroi.LV_MAX) - 1
	if k == "lupo":
		return {"vel": 18 + 3 * passi, "sca": 18 + 3 * passi, "sal": 6 + 2 * passi}
	var chiavi: Array = BONUS_DRAFT[k]
	return {chiavi[0]: 8 + 3 * passi, chiavi[1]: 4 + 2 * passi}


func _attiva_abilita(p: GiocatoreSim, k: String, ck: Variant) -> void:
	var durata: float = hero_dur(k, hero_lv_of(p))
	if k in ["polpo", "giraffa"] or ck == "lupo+polpo":
		durata = 999.0
	p.hx = durata
	p.hxd = durata
	var lv := hero_lv_of(p)
	var bonus := bonus_draft(k, lv)
	if ck == "lupo+polpo" or (ck == "clone+lupo" and k == "clone"):
		var lupo := bonus_draft("lupo", lv)
		for sk in lupo:
			bonus[sk] = lupo[sk] + (4 if ck == "lupo+polpo" and sk != "sal" else 0)
	if p.hrb == null:
		p.hrb = p.s
	p.s = p.hrb.duplicate()
	for sk in bonus:
		p.s[sk] += bonus[sk]
	match k:
		"clone":
			clone_make(p)
		"mietitore":
			for q in t[1 - p.t]:
				q.st = maxf(0.0, q.st - 15.0)
		"tempo":
			if ck != "giraffa+tempo":
				var avversari: Array = t[1 - p.t]
				var q: GiocatoreSim = avversari[int(s.rng.prossimo() * avversari.size())]
				if not g.draft_eroi.has("blocco"):
					g.draft_eroi["blocco"] = {}
				g.draft_eroi["blocco"][q] = 2.5
				q.vx = 0.0
				q.vy = 0.0
		"ghiaccio":
			for q in t[1 - p.t]:
				if MathJs.hypot(q.x - p.x, q.y - p.y) <= ICE_R * (1.5 if ck == "ghiaccio+tempo" else 1.0):
					q.frz = ICE_T * (2.0 if ck == "ghiaccio+tempo" else 1.0)
	if not g.st.has("hero"):
		g.st["hero"] = [0, 0]
	g.st["hero"][p.t] += 1
	s.ganci.emetti("hero", [p, k, true])


func bonus_handblock(p: GiocatoreSim) -> float:
	if g.draft_eroi.is_empty() or (p.hero != "polpo" and not chimera(p)):
		return 1.0
	if combo_on(p.t, "polpo+tempo") or chimera(p):
		return 2.3
	return 2.0 if hero_on(p) else 1.3


func fine_bonus(p: GiocatoreSim, k: String) -> void:
	if not g.draft_eroi.is_empty() and hero_on(p, k) and not chimera(p):
		hero_end(p)


func velocita_disco(f: Dictionary) -> float:
	if g.draft_eroi.is_empty():
		return 1.0
	if combo_on(f["team"], "giraffa+tempo"):
		return 0.65
	return 0.82 if hero_on(hero_of(f["team"], "tele"), "tele") else 1.0


func calamita(f: Dictionary, dt: float) -> void:
	if g.draft_eroi.is_empty():
		return
	if combo_on(f["team"], "giraffa+tele"):
		var q: GiocatoreSim = hero_of(f["team"], "giraffa")
		if q != null and q != f["thrower"]:
			hero_steer(f, {"x": q.x + q.vx * 0.6, "y": q.y + q.vy * 0.6}, dt)
	if combo_on(1 - int(f["team"]), "polpo+tele"):
		var q: GiocatoreSim = hero_of(1 - int(f["team"]), "polpo")
		if q != null and MathJs.hypot(q.x - g.disc["x"], q.y - g.disc["y"]) <= 5.0:
			hero_steer(f, {"x": q.x, "y": q.y}, dt * 0.28)


## PWA: heroEnd(p). Fine della trasformazione.
func hero_end(p: GiocatoreSim) -> void:
	if p.hrb != null:
		p.s = p.hrb
		p.hrb = null
	var c: Variant = g.dec[p.t] if g.dec != null else null
	if c != null and c.o == p:
		g.dec[p.t] = null
		s.ganci.emetti("hero", [c, "clone", false])   # la copia sparisce in una nuvola
	var was: bool = _n(p.hx) > 0.0
	p.hx = 0.0
	if was:
		s.ganci.emetti("hero", [p, p.hero, false])


## PWA: heroReset(). A ogni punto: nessuna trasformazione resta.
func hero_reset() -> void:
	if not g.draft_eroi.is_empty() and g.cmb != null:
		g.cmb = [null, null]
		g.draft_eroi.erase("blocco")
	for p in t[0] + t[1]:
		if _n(p.hx) > 0.0 or p.hrb != null:
			hero_end(p)
		p.frz = 0.0


## PWA: heroTick(dt). Timer, trasformazioni, combo e IA degli eroi.
func hero_tick(dt: float) -> void:
	if not g.hero_on or g.hz == null:
		return
	for team in [0, 1]:
		for k in HERO_K:
			g.hz[team][k] = maxf(0.0, g.hz[team][k] - dt)
	for p in t[0] + t[1]:
		if _n(p.hx) > 0.0:
			p.hx -= dt
			if p.hx <= 0.0:
				hero_end(p)
	for p in t[0] + t[1]:
		if _n(p.frz) > 0.0:
			p.frz = maxf(0.0, p.frz - dt)
	combo_tick(dt)
	var blocco: Dictionary = g.draft_eroi.get("blocco", {})
	for q in blocco.keys():
		blocco[q] = float(blocco[q]) - dt
		if blocco[q] <= 0.0:
			blocco.erase(q)
	for team in [0, 1]:
		if (g.draft_eroi.is_empty() or combo_on(team, "ghiaccio+mietitore")) and hero_on(hero_of(team, "mietitore"), "mietitore"):
			var gm: bool = combo_on(team, "ghiaccio+mietitore")
			for q in t[1 - team]:
				q.st = maxf(0.0, q.st - REAP_DRAIN * (2.0 if (gm and _n(q.frz) > 0.0) else 1.0) * dt)   # il mietitore toglie energia a tutti gli avversari in campo
	if g.dec != null:
		for team in [0, 1]:
			var c: Variant = g.dec[team]
			if c == null:
				continue
			if not t[team].has(c.o) or not (_n(c.o.hx) > 0.0):
				g.dec[team] = null
				continue
			clone_tick(c, dt)
			if combo_on(team, "clone+lupo") and not (c.wolf == true):
				c.wolf = true
				c.hero = "lupo"
				c.s = c.o.s.duplicate()
				if g.draft_eroi.is_empty():
					for sk in HERO_LUPO:
						c.s[sk] += HERO_LUPO[sk]
				c.fool.clear()   # «Branco di lupi»: anche la copia e' un lupo
			var ice: bool = combo_on(team, "clone+ghiaccio")
			var sh: bool = combo_on(team, "clone+mietitore")
			c.ice = ice
			c.shade = sh
			if ice or sh:
				for q in t[1 - team]:
					if MathJs.hypot(q.x - c.x, q.y - c.y) < 2.0:
						if ice:
							q.frz = maxf(_n(q.frz), 1.5)
						if sh:
							q.st = maxf(0.0, q.st - 8.0 * dt)   # «Specchio di ghiaccio» e «Ombra»: chi sta addosso alla copia
	hero_rubata()
	hero_ai(dt)
	var f: Variant = g.flight
	if f != null and g.pull == null:
		calamita(f, dt)
	if f != null and g.pull == null and hero_on(hero_of(f["team"], "tele"), "tele") and (g.draft_eroi.is_empty() or not combo_on(f["team"], "giraffa+tele")):
		var ai: bool = f["team"] == 1 or g.auto
		var rc: GiocatoreSim = null
		for p in t[f["team"]]:
			if p.fl != null and p != f["thrower"]:
				rc = p
				break
		var pt: Variant = null
		if ai:
			if rc != null:
				pt = {"x": rc.x + rc.vx * 0.4, "y": rc.y + rc.vy * 0.4}
		else:
			pt = g.tkp
		if pt != null:
			hero_steer(f, pt, dt)


## PWA: heroSteer(f,pt,dt). Guida il disco verso pt: la strada che manca resta la stessa, cambia solo la direzione (al massimo HERO_TK_ROT rad/s).
func hero_steer(f: Dictionary, pt: Dictionary, dt: float) -> bool:
	var sv: float = s.lanci.flight_s(f, minf(1.0, f["t"] / f["T"]))
	if sv > 0.94:
		return false
	var pp: Dictionary = s.lanci.flight_at(f, sv)
	var d: float = MathJs.hypot(f["tx"] - pp["x"], f["ty"] - pp["y"])
	if d < 0.6:
		return false
	if combo_on(f["team"], "tele+vento"):
		var want: float = MathJs.hypot(pt["x"] - pp["x"], pt["y"] - pp["y"])
		var ext0: float = _n(f.get("ext"))
		var ext: float = minf(minf(maxf(0.0, want - d), COMBO_EXT - ext0), 12.0 * dt)
		if ext > 0.0:
			d += ext
			f["ext"] = ext0 + ext   # «Uragano»: il disco puo' anche allungarsi, fino a COMBO_EXT metri
	var a: float = MathJs.atan2(f["ty"] - pp["y"], f["tx"] - pp["x"])
	var w: float = MathJs.atan2(pt["y"] - pp["y"], pt["x"] - pp["x"])
	var da: float = w - a
	while da > PI:
		da -= 2.0 * PI
	while da < -PI:
		da += 2.0 * PI
	var rot: float = HERO_TK_ROT * (1.55 if not g.draft_eroi.is_empty() and combo_on(f["team"], "tele+vento") else 1.0)
	da = clampf(da, -rot * dt, rot * dt)
	if absf(da) < 1e-4 and _n(f.get("ext")) == 0.0:
		return false
	var b: float = a + da
	var old: Dictionary = {"x": f["tx"], "y": f["ty"]}
	f["st"] = {"s": sv, "x": pp["x"], "y": pp["y"]}
	f["tx"] = pp["x"] + MathJs.cos(b) * d
	f["ty"] = pp["y"] + MathJs.sin(b) * d
	f["tk"] = float(int(_n(f.get("tk"))) + 1)
	for p in t[0] + t[1]:
		if p.fl != null and p.fl["x"] == old["x"] and p.fl["y"] == old["y"]:
			p.fl["x"] = f["tx"]
			p.fl["y"] = f["ty"]   # chi correva verso il punto d'arrivo segue il nuovo
	return true


## PWA: heroUseAI(t,k,lv). L'IA tenta la combo quando puo': ci riesce piu' spesso alle difficolta' alte.
func hero_use_ai(team: int, k: String, lv: int) -> void:
	var com: bool = combo_ready(team, k) and s.rng.prossimo() < 0.3 + 0.2 * lv
	hero_use(team, k, com)


## PWA: heroAI(dt). L'IA usa gli eroi della sua squadra (e della tua nelle mete simulate).
func hero_ai(dt: float) -> void:
	for team in [0, 1]:
		if team == 0 and not g.auto:
			continue   # i tuoi eroi li usi tu (nelle mete simulate li usa il computer)
		var lv: int = (int(g.lvl[1]) if (g.lvl.size() > 1 and g.lvl[1] != null) else 0) if team == 1 else 1
		var k1: float = (0.6 + 0.25 * lv) * dt
		var f: Variant = g.flight
		var gi: GiocatoreSim = hero_of(team, "giraffa")
		if gi != null and hero_ready(team, "giraffa") and f != null and g.pull == null and MathJs.hypot(gi.x - f["tx"], gi.y - f["ty"]) < 6.0:
			hero_use_ai(team, "giraffa", lv)
		if hero_ready(team, "polpo") and g.holder != null and g.holder.t != team and s.rng.prossimo() < 0.35 * k1:
			hero_use_ai(team, "polpo", lv)
		if hero_ready(team, "lupo") and (g.holder != null or f != null) and s.rng.prossimo() < 0.3 * k1:
			hero_use_ai(team, "lupo", lv)
		if hero_ready(team, "tele") and g.holder != null and g.holder.t == team and g.stall_t > 2.0 and s.rng.prossimo() < 0.5 * k1:
			hero_use_ai(team, "tele", lv)   # prima di lanciare: il disco partira' gia' guidato
		var w: GiocatoreSim = hero_of(team, "ghiaccio")
		if w != null and hero_ready(team, "ghiaccio"):
			var n: int = 0
			for q in t[1 - team]:
				if MathJs.hypot(q.x - w.x, q.y - w.y) <= ICE_R:
					n += 1
			if n >= 3 and s.rng.prossimo() < 0.8 * k1:
				hero_use_ai(team, "ghiaccio", lv)   # l'onda quando ha almeno tre avversari intorno
		if hero_ready(team, "vento") and g.holder != null and (g.holder.t != team or g.stall_t > 1.5) and s.rng.prossimo() < 0.4 * k1:
			hero_use_ai(team, "vento", lv)   # prima di un lancio suo, o mentre lancia l'avversario
		if hero_ready(team, "mietitore") and (g.holder != null or f != null) and s.rng.prossimo() < 0.3 * k1:
			hero_use_ai(team, "mietitore", lv)
		if not g.draft_eroi.is_empty() and hero_ready(team, "tempo") and g.holder != null and g.holder.t != team and s.rng.prossimo() < 0.8 * k1:
			hero_use_ai(team, "tempo", lv)
		var c: GiocatoreSim = hero_of(team, "clone")
		if c != null and hero_ready(team, "clone") and g.holder != null and g.holder != c and s.rng.prossimo() < 0.35 * k1:
			hero_use_ai(team, "clone", lv)   # in attacco libera il clone, in difesa copre un altro uomo


# ---------------------------------------------------------------- clone

## PWA: cloneMake(p). La copia eredita dal giocatore (in JavaScript con Object.create): qui e' un GiocatoreSim che ne riprende i campi, con i propri x, y, velocita' e corsa.
func clone_make(p: GiocatoreSim) -> void:
	var side: float = 1.0 if p.y < MID else -1.0
	var c: GiocatoreSim = GiocatoreSim.new()
	for pr in p.get_property_list():
		if (int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
			c.set(pr["name"], p.get(pr["name"]))
	c.fake = true
	c.o = p
	c.x = p.x
	c.y = clampf(p.y + side * 1.2, 1.0, FIELD_W - 1.0)
	c.vx = p.vx
	c.vy = p.vy
	c.mark = null
	c.fl = null
	c.fl_d = 0.0
	c.cmd = null
	c.dv = null
	c.cfx = null
	c.arm_t = 0.0
	c.m = {}
	c.st = p.st
	c.spr = false
	c._brk = 0.0
	c.cs = "cut"
	c.tx = p.x
	c.ty = p.y
	c.r_t = 0.0
	c.md = null
	c.fool = {}
	g.dec[p.t] = c


## PWA: cloneTick(c,dt). La copia in attacco corre in uno spazio libero lontano dal vero (sembra un taglio), in difesa si mette davanti all'attaccante piu' libero.
func clone_tick(c: GiocatoreSim, dt: float) -> void:
	var o: GiocatoreSim = c.o
	# i campi che in JavaScript la copia legge dal giocatore vero (prototipo): si riallineano a ogni fotogramma
	c.frz = o.frz
	c.hx = o.hx
	c.t = o.t
	var pp: int = g.poss
	var atk: bool = o.t == pp
	var md: String = "a" if atk else "d"
	c.r_t -= dt
	if c.md != md or c.r_t <= 0.0 or (atk and MathJs.hypot(c.x - c.tx, c.y - c.ty) < 1.5):
		c.md = md
		var ref: Variant = g.holder if g.holder != null else g.ref
		var real: Array = t[1 - o.t]
		if atk:   # un punto libero, avanti e lontano dal vero: la difesa deve credere a un taglio
			var d: float = dir_of(o.t)
			var best: Variant = null
			var bs: float = -1e9
			for i in 12:
				var x: float = clampf(ref.x + d * s.rng.intervallo(4.0, 22.0), 1.0, FIELD_L - 1.0)
				var y: float = s.rng.intervallo(4.0, FIELD_W - 4.0)
				if MathJs.hypot(x - o.x, y - o.y) < 7.0:
					continue
				var op: float = 12.0
				for q in real:
					op = minf(op, MathJs.hypot(q.x - x, q.y - y))
				var sc: float = op - absf(MathJs.hypot(x - ref.x, y - ref.y) - 14.0) * 0.15 + s.rng.intervallo(0.0, 2.0)
				if sc > bs:
					bs = sc
					best = {"x": x, "y": y}
			if best != null:
				c.tx = best["x"]
				c.ty = best["y"]
			c.r_t = s.rng.intervallo(2.2, 3.2)
			c.cs = "cut"
		else:   # davanti all'attaccante piu' libero, dalla parte del disco: chi lancia lo crede marcato
			var h: GiocatoreSim = g.holder
			var a: GiocatoreSim = null
			var bo: float = -1.0
			for q in real:
				if q == h:
					continue
				var op2: float = 99.0
				for df in t[o.t]:
					op2 = minf(op2, MathJs.hypot(df.x - q.x, df.y - q.y))
				if op2 > bo:
					bo = op2
					a = q
			if a != null:
				var rf: Variant = h if h != null else ref
				var hx: float = rf.x - a.x
				var hy: float = rf.y - a.y
				var hl: float = MathJs.hypot(hx, hy)
				if hl == 0.0:
					hl = 1.0
				c.tx = clampf(a.x + hx / hl * 1.3, 0.5, FIELD_L - 0.5)
				c.ty = clampf(a.y + hy / hl * 1.3, 0.5, FIELD_W - 0.5)
			c.r_t = 0.5
			c.cs = "set"
	s.mov.move_to(c, c.tx, c.ty, dt)


## PWA: heroMarkOf(q). Chi marca il clone (che non ha il disco) a volte segue la copia, e continua a seguirla finche' dura.
func hero_mark_of(q: GiocatoreSim) -> GiocatoreSim:
	var a: GiocatoreSim = q.mark
	if a == null or g.dec == null:
		return a
	var c: Variant = g.dec[a.t]
	if c == null or c.o != a or a == g.holder:
		return a
	if not c.fool.has(q):
		c.fool[q] = s.rng.prossimo() < clampf(CLONE_FOOL + (0.2 if c.wolf == true else 0.0) - (q.s.vis - 60.0) * 0.008, 0.35, 0.9)   # la copia lupo inganna di piu'
	return c if c.fool[q] else a


## PWA: heroSeen(t). I difensori della squadra t come li vede chi attacca: con la copia del clone, che non sa riconoscere.
func hero_seen(team: int) -> Array:
	var c: Variant = g.dec[team] if g.dec != null else null
	return t[team] + [c] if c != null else t[team]


## PWA: heroPass(th,q,dist,fwd). Chi gioca col computer cerca i compagni trasformati: sono i ricevitori preferiti.
func hero_pass(th: GiocatoreSim, q: GiocatoreSim, dist: float, fwd: float) -> float:
	if not g.hero_on or g.hz == null:
		return 0.0
	var b: float = 0.0
	if hero_on(q):
		b += HERO_PASS
		if q.hero == "giraffa" and dist >= 20.0:
			b += 3.0   # la giraffa vince i dischi lunghi
		elif q.hero == "lupo":
			b += clampf(fwd * 0.12, 0.0, 3.0)   # il lupo scappa in profondita'
	if dist >= 20.0 and (hero_wind(th.t) > 0.0 or hero_on(hero_of(th.t, "tele"), "tele")):
		b += 1.5   # vento a favore o disco guidato dal telecinetico: il lancio lungo conviene
	return b


## PWA: heroCutOn(p).
func hero_cut_on(p: GiocatoreSim) -> bool:
	return g.hero_on and p.t == g.poss and hero_on(p)


## PWA: heroCut(p,H,d). Taglio lungo del lupo o della giraffa trasformati (6 volte su 10).
func hero_cut(p: GiocatoreSim, h: Variant, d: float) -> Variant:
	if not hero_cut_on(p) or not (p.hero == "lupo" or p.hero == "giraffa") or s.rng.prossimo() > 0.6:
		return null
	return {"x": clampf(h.x + d * s.rng.intervallo(22.0, 36.0), 1.0, FIELD_L - 1.0), "y": clampf(p.y + s.rng.intervallo(-8.0, 8.0), 3.0, FIELD_W - 3.0), "deep": true}


## PWA: comboTick(dt). La barra delle combo si riempie con i passaggi completati, i blocchi e le mete; la combo in corso si consuma.
func combo_tick(dt: float) -> void:
	if g.cb == null:
		return
	var cmp: Array = g.st["cmp"] if g.st.has("cmp") else [0, 0]
	var blk: Array = g.st["blk"] if g.st.has("blk") else [0, 0]
	var sc: Array = g.score
	if g.cbl == null:
		g.cbl = {"c": cmp.duplicate(), "b": blk.duplicate(), "s": sc.duplicate()}
	for team in [0, 1]:
		var d: float = (cmp[team] - g.cbl["c"][team]) * CB_CMP + (blk[team] - g.cbl["b"][team]) * CB_BLK + (sc[team] - g.cbl["s"][team]) * CB_PT
		if d > 0.0 and g.cmb[team] == null:
			g.cb[team] = minf(1.0, g.cb[team] + d)
		if g.cmb[team] != null:
			g.cmb[team]["t"] -= dt
			if g.cmb[team]["t"] <= 0.0:
				g.cmb[team] = null
	g.cbl = {"c": cmp.duplicate(), "b": blk.duplicate(), "s": sc.duplicate()}


## PWA: heroRubata(). «Rubata guidata»: il disco appena intercettato dal polpo riparte subito verso un compagno libero (una volta per combo).
func hero_rubata() -> void:
	var h: GiocatoreSim = g.holder
	if h == null or g.flight != null or g.pull != null or g.mode != "play" or h.hero != "polpo" or (g.draft_eroi.is_empty() and not hero_on(h, "polpo")) or not combo_on(h.t, "polpo+tele"):
		return
	var c: Dictionary = g.cmb[h.t]
	if c.get("rg") == true or g.hold_t > 0.25 or g.freeze > 0.0:
		return
	if g.st["blk"][h.t] == c["b0"]:
		return   # solo dopo un blocco fatto durante la combo
	c["rg"] = true
	s.ia_lanc.ai_throw(h)
