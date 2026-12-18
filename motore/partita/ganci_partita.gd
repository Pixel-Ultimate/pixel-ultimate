class_name GanciPartita
extends RefCounted
## I ganci con cui il motore parla fuori (HOOKS della PWA): campi Callable, vuoti = spenti (nei test e nella partita simulata).
## Il motore non conosce l'interfaccia: chiama `emetti("toast", [testo])` e, se qualcuno ha collegato il gancio, lui risponde.

var cine: Callable = Callable()
var toast: Callable = Callable()
var menu: Callable = Callable()
var meta_decisiva: Callable = Callable()   # il punteggio è definitivo, prima dell'esultanza
var over: Callable = Callable()
var vibe: Callable = Callable()
var injury: Callable = Callable()
var sfx: Callable = Callable()
var half: Callable = Callable()
var shake: Callable = Callable()
var drill: Callable = Callable()
var hero: Callable = Callable()
var combo: Callable = Callable()
var new_match: Callable = Callable()
# ganci dei comandi del giocatore (motore/comandi/): messaggi che nella PWA scrive direttamente l'interfaccia
var band: Callable = Callable()          ## fascia a tutto schermo: (testo, durata, colore)
var floater: Callable = Callable()       ## scritta che sale dal campo: (testo, x, y, colore, tipo)
var snap: Callable = Callable()          ## la camera salta subito all'inquadratura giusta (cam.snap=true)
var azzera_input: Callable = Callable()  ## l'interfaccia dimentica i gesti in corso (drag, ddrag, aimPid)
var tut_ev: Callable = Callable()        ## evento per il tutorial in partita: (nome)


## Chiama il gancio `nome` se e' collegato; restituisce il suo valore (null se spento).
func emetti(nome: StringName, argomenti: Array = []) -> Variant:
	var c: Callable = get(nome)
	if c.is_valid():
		return c.callv(argomenti)
	return null


## Un gancio e' acceso? (equivale a controllare HOOKS.x nella PWA, per i ganci che possono mancare).
func acceso(nome: StringName) -> bool:
	return (get(nome) as Callable).is_valid()


## Azzera tutti i collegamenti verso l'interfaccia a fine partita.
func chiudi() -> void:
	cine = Callable()
	toast = Callable()
	menu = Callable()
	meta_decisiva = Callable()
	over = Callable()
	vibe = Callable()
	injury = Callable()
	sfx = Callable()
	half = Callable()
	shake = Callable()
	drill = Callable()
	hero = Callable()
	combo = Callable()
	new_match = Callable()
	band = Callable()
	floater = Callable()
	snap = Callable()
	azzera_input = Callable()
	tut_ev = Callable()
