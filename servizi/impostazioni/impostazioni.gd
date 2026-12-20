class_name ServizioImpostazioni
extends Node
## Le impostazioni del giocatore (autoload «Impostazioni»), salvate con il servizio Salvataggi in user://impostazioni.json. PWA: le chiavi di localStorage ultimate-audio, ultimate-effetti, ultimate-stacchi,
## ultimate-vento, ultimate-difesa (90-avvio/02-audio-ciclo.js, 20-ui/09-difesa-pull.js, 10-vento.js). Le chiavi e i nomi dei file della PWA non si riusano (regola dei salvataggi):
## qui un file solo, con un valore predefinito per ogni campo (un campo nuovo non rompe un file vecchio).

const PERCORSO: String = "user://impostazioni.json"
const SALVATAGGIO_V: int = 1
const PREDEFINITE: Dictionary = {
	"movimento_ridotto": false,
	"vibrazione": true,
	"scosse": true,
	"frequenza": 2,      # 30, 60, Auto fino a 120 in partita. Il menu resta a 30 o 60.
	"dettaglio_meteo": 1,
	"musica": true,       # la musica (menu e partita)
	"effetti": true,      # effetti e pubblico
	"stacchi": true,      # «Salti, tuffi e replay»: le scene laterali
	"meteo": true,        # vento, pioggia e neve
	"difesa": 1,          # 0 obsoleta, 1 manuale, 2 saltata
	"sensibilita": 2,     # lancio a trascinamento: 0 molto bassa ... 3 alta (PWA: SETT.ds)
	"carica_velocita": 2, # tastiera e controller, carica del lancio: 0 molto lenta ... 3 molto veloce (PWA: SETT.ci)
	"carica_rallentamento": 1, # quanto rallenta oltre i 20 m: 0 minimo ... 3 massimo (PWA: SETT.cs)
	"pulsanti": 2,        # dimensione dei pulsanti di gioco: 0 molto piccoli ... 4 molto grandi (PWA: SETT.bs)
	"posizioni": {},      # centro dei pulsanti spostati, in frazioni dello schermo: {"throw"|"hammer"|"sprint": [x, y]} (PWA: SETT.pos)
	"interfaccia": 1,     # grandezza di menu, pannelli e testi: 0 piu' piccola ... 3 molto piu' grande (PWA: SETT.uz)
	"colonna": 0,         # la colonna della carriera: 0 automatica (dal lato opposto al ritaglio dello schermo), 1 a destra, 2 a sinistra (PWA: SETT.rl)
	"suggerimenti": true, # i Primi passi nella prima partita (PWA: ultimate-suggerimenti)
	"stat_scelta": false,
	"statistiche": false,  # statistiche anonime d'uso (PWA: ultimate-stat-off al contrario)
	"stat_avviso": false, # l'avviso delle statistiche anonime e' gia' stato mostrato
	"cuore": {},          # la squadra del cuore di ogni campionato (PWA: ultimate-cuore): preferenza del dispositivo, non della carriera
	"lingua": "it",       # it, en, fr, de (PWA: ultimate-lingua)
	"avviso_simulazione": false, # resta in attesa se si chiude subito dopo la scelta della lingua
	"lingua_chiedi": false, # primo avvio senza ancora una scelta: la finestra della lingua si ripropone (PWA: ultimate-lingua-chiedi)
}

## PWA: UZ_STEP: passi di un quarto rispetto alla grandezza automatica.
const INGRANDIMENTI: Array = [0.75, 1.0, 1.25, 1.5]
## Lo spazio minimo, in unita' dell'interfaccia, in cui le schermate stanno ancora intere: ingrandendo non si scende sotto.
const SPAZIO_MINIMO: Vector2 = Vector2(675, 305)

signal cambiata(nome: String)

var valori: Dictionary = PREDEFINITE.duplicate()
var percorso: String = PERCORSO


## Il file non c'era all'avvio: chi apre il gioco per la prima volta sceglie la lingua.
var primo_avvio: bool = false


func _ready() -> void:
	primo_avvio = not FileAccess.file_exists(percorso)
	carica()
	Animazioni.preferenza_ridotta = bool(ottieni("movimento_ridotto"))
	if OS.has_feature("mobile"):
		Engine.max_fps = 30 if int(ottieni("frequenza")) == 0 else 60
	ServizioLingua.applica(str(ottieni("lingua")))
	get_tree().root.size_changed.connect(applica_interfaccia)
	applica_interfaccia.call_deferred()


func _exit_tree() -> void:
	ServizioLingua.chiudi()


## Legge il file: i campi che mancano restano al valore predefinito, quelli che non conosciamo si ignorano.
func carica() -> void:
	valori = PREDEFINITE.duplicate()
	var letto: Dictionary = Salvataggi.leggi("impostazioni", percorso, SALVATAGGIO_V)
	if not letto["ok"] or not (letto["contenuto"] is Dictionary):
		return
	var dati: Dictionary = Salvataggi.interi(letto["contenuto"])   # JSON legge i numeri come decimali
	for k in PREDEFINITE:
		if dati.has(k) and typeof(dati[k]) == typeof(PREDEFINITE[k]):
			valori[k] = dati[k]
	if valori["difesa"] != 2:
		valori["difesa"] = 1
	# Nelle vecchie versioni la semplice apertura equivaleva a una scelta.
	if not valori["stat_scelta"]:
		valori["stat_scelta"] = dati.get("stat_avviso", false) and dati.get("statistiche") == false
		valori["statistiche"] = false


func salva() -> Error:
	return Salvataggi.scrivi("impostazioni", percorso, valori, SALVATAGGIO_V)


## Quanto ingrandire: la scelta del giocatore, senza far uscire le schermate da `vista` (lo spazio a grandezza automatica).
## Su un telefono il massimo che ci sta e' circa 1,28 (844/675): senza altro, «Più grande» (1,25) e «Molto più grande» (1,5) davano quasi lo stesso risultato. Per questo i due livelli sopra
## l'Automatica si distribuiscono fino al massimo di questo schermo: il livello 2 arriva a meta' strada (al massimo 1,25), il livello 3 al massimo possibile (al massimo 1,5). Dove il massimo e' 1,5 o piu'
## (tablet) i valori sono quelli di sempre.
static func ingrandimento(scelta: int, vista: Vector2) -> float:
	var f: float = INGRANDIMENTI[clampi(scelta, 0, INGRANDIMENTI.size() - 1)]
	if f <= 1.0:
		return f
	var tetto: float = maxf(1.0, minf(vista.x / SPAZIO_MINIMO.x, vista.y / SPAZIO_MINIMO.y))
	var frazione: float = (f - 1.0) / (INGRANDIMENTI[INGRANDIMENTI.size() - 1] - 1.0)   # 0,5 per «Più grande», 1 per «Molto più grande»
	return minf(f, 1.0 + (tetto - 1.0) * frazione)


## PWA: resize(), la parte di UIZ. Il campo non cambia: si calcola sui pixel veri.
func applica_interfaccia() -> void:
	if not is_inside_tree():
		return
	var radice: Window = get_tree().root
	var f: float = ingrandimento(int(ottieni("interfaccia")), radice.get_visible_rect().size * radice.content_scale_factor)
	if absf(f - radice.content_scale_factor) > 0.001:
		radice.content_scale_factor = f


func ottieni(nome: String) -> Variant:
	return valori.get(nome, PREDEFINITE.get(nome))


func imposta(nome: String, v: Variant) -> void:
	if nome == "difesa" and v != 2:
		v = 1
	if not PREDEFINITE.has(nome) or valori[nome] == v:
		return
	valori[nome] = v
	if nome == "movimento_ridotto":
		Animazioni.preferenza_ridotta = bool(v)
	if nome == "frequenza" and OS.has_feature("mobile"):
		Engine.max_fps = 30 if int(v) == 0 else 60
	salva()
	cambiata.emit(nome)
	if nome == "interfaccia":
		applica_interfaccia()
	var audio: Node = get_node_or_null("/root/Audio") if is_inside_tree() else null
	if audio != null:
		if nome == "musica":
			audio.imposta_musica(bool(v))
		elif nome == "effetti":
			audio.imposta_effetti(bool(v))
