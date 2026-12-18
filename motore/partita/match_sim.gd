class_name MatchSim
extends RefCounted
## Una partita in corso: lo stato (G), le due squadre in campo (T), la rosa della sessione (SQ), la rosa avversaria (OPP), il generatore del caso e i ganci.
## Tutto cio' che nella PWA era una variabile globale vive qui: niente stato condiviso tra partite. I sistemi (movimento, IA, lanci...) sono classi
## con un riferimento a questa (docs/ARCHITETTURA.md); a fine partita `chiudi()` scioglie i riferimenti.

var dati_iniziali: Dictionary = {}   # contesto della sola partita sospendibile
var g: StatoPartita = StatoPartita.new()   # G
var t: Array = [[], []]                    # T: t[0] la tua squadra (stessi oggetti di sq), t[1] l'avversaria
var sq: Array = []                         # SQ: la rosa della sessione (tutti i giocatori, anche in panchina)
var opp: Dictionary = {"list": [], "ln": null}   # OPP: voci della rosa avversaria (list) e le sue due linee (ln)
var rng: Rng = Rng.new(0)                  # il caso della simulazione: mai randf()
var ganci: GanciPartita = GanciPartita.new()

# i sistemi (nomi come i file della PWA: docs/MAPPA-PORTING.md)
var mov: Movimento
var playbook: Playbook
var schier: Schieramento
var ia_att: IaAttacco
var ia_def: IaDifesa
var gittata: Gittata
var atl: SerieAtletica
var intesa: Intesa
var vento: Vento
var durata: Durata
var poser: Poser
var pavimento: Pavimento
var eroi: Superpoteri
var lanci: Lanci
var intercetti: Intercetti
var prese: Prese
var greatest: Greatest
var ia_lanc: IaLanciatore
var punto: Punto
var rose: RoseSim
var prep: Preparazione
var tmo: Timeout


func _init() -> void:
	mov = Movimento.new(self)
	playbook = Playbook.new(self)
	schier = Schieramento.new(self)
	ia_att = IaAttacco.new(self)
	ia_def = IaDifesa.new(self)
	gittata = Gittata.new(self)
	atl = SerieAtletica.new(self)
	intesa = Intesa.new(self)
	vento = Vento.new(self)
	durata = Durata.new(self)
	poser = Poser.new(self)
	pavimento = Pavimento.new(self)
	eroi = Superpoteri.new(self)
	lanci = Lanci.new(self)
	intercetti = Intercetti.new(self)
	prese = Prese.new(self)
	greatest = Greatest.new(self)
	ia_lanc = IaLanciatore.new(self)
	punto = Punto.new(self)
	rose = RoseSim.new(self)
	prep = Preparazione.new(self)
	tmo = Timeout.new(self)


## PWA: defMan(). La difesa e' manuale: opzione «difesa manuale» oppure allenamento (li' la difesa e' sempre manuale).
func defman() -> bool:
	return g.opt.get("def") == 1 or g.drill != null or g.primi_manual == true


## Scioglie il ciclo di riferimenti tra la partita e i suoi sistemi (da chiamare quando la partita non serve piu').
func chiudi() -> void:
	ganci.chiudi()
	for sistema in [mov, playbook, schier, ia_att, ia_def, gittata, atl, intesa, vento, durata, poser, pavimento, eroi, lanci, intercetti, prese, greatest, ia_lanc, punto, rose, prep, tmo]:
		sistema.chiudi()
	var tutti: Array = sq + t[1]
	if g.dec is Array:
		for d in g.dec:
			if d is GiocatoreSim:
				tutti.append(d)
	# anche i giocatori si tengono a vicenda (il difensore marca l'attaccante, mark; l'attaccante ricorda il suo marcatore, mk_a): in JavaScript ci
	# pensa il garbage collector, in Godot (conteggio dei riferimenti) resterebbero in memoria. Questi campi il motore li azzera a ogni punto.
	for p in tutti:
		for pr in p.get_property_list():
			if (int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and p.get(pr["name"]) is GiocatoreSim:
				p.set(pr["name"], null)
	g.holder = null
	g.marker = null
	g.puller = null
	g.reset_h = null
	g.ctrl_h = null
	g.ctrl = null
	g.hb_confermato = null
	g.flight = null
	g.banner = null
	g.dive_goal = null
	g.dec = null
	g.draft_eroi.clear()
	g.injured.clear()
