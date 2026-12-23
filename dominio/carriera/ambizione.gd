class_name Ambizione
extends RefCounted
## Solo app: che cosa succede se i soldi restano in cassa e la squadra non cresce. Nessuna tassa: la dirigenza alza l'obiettivo e una parte del pubblico resta a casa, finche' non si investe.
## Si guarda a inizio stagione: cassa molto alta oggi e un anno fa, livello della rosa quasi fermo in due stagioni e nessun primo posto nell'ultima. A Facile l'effetto e' dimezzato.

## Cassa «molto alta» in Serie C; nelle altre si moltiplica per il peso della serie (Economia.SR_K). Nelle carriere di prova chi gestisce la squadra resta sempre sotto, chi non spende la supera in due stagioni.
const CASSA_ALTA: float = 500.0
## Punti di livello della rosa in due stagioni sotto i quali la squadra e' «ferma».
const CRESCITA_MIN: float = 2.0
const SCATTI_MAX: int = 3
const PUBBLICO_PER_SCATTO: float = 0.07


static func soglia(sv: StatoCarriera) -> float:
	return CASSA_ALTA * float(Economia.SR_K.get(sv.sr, 1.0))


## A inizio stagione, prima degli obiettivi: aggiorna la memoria degli ultimi anni e il numero di stagioni passate cosi'.
static func aggiorna(sv: StatoCarriera) -> void:
	if RegolePwa.solo_pwa or sv.squad.is_empty():
		return
	var a: Dictionary = sv.d["amb"] if sv.d.get("amb") is Dictionary else {"anni": [], "n": 0}
	var anni: Array = a["anni"]
	var livello: float = Forza.squad_level(sv)
	var ferma: bool = false
	if anni.size() >= 2:
		var ultimo: Variant = sv.d.get("lastRk")
		var primo: bool = ultimo is Dictionary and int(ultimo.get("rank", 0)) == 1
		ferma = not primo and float(sv.cash) >= soglia(sv) and float(anni[-1][1]) >= soglia(sv) * 0.5 and livello - float(anni[-2][0]) < CRESCITA_MIN
	a["n"] = mini(SCATTI_MAX, int(a["n"]) + 1) if ferma else 0
	anni.append([snappedf(livello, 0.01), sv.cash])
	a["anni"] = anni.slice(-2)
	sv.d["amb"] = a
	if ferma:
		Notizie.alert_add(sv, "dir", "In cassa ci sono %d crediti, ma la squadra è ferma da due stagioni. La dirigenza alza l’obiettivo e una parte dei tifosi resta a casa finché non investi in giocatori, staff o strutture." % sv.cash, {"imp": int(a["n"]) == 1})


## Quante posizioni in piu' chiede la dirigenza.
static func scatti(sv: StatoCarriera) -> int:
	if RegolePwa.solo_pwa or not sv.d.get("amb") is Dictionary:
		return 0
	var n: int = int(sv.d["amb"]["n"])
	return floori(n * 0.5) if _facile(sv) else n


## Il pubblico che resta (1 = tutto). Appena la cassa scende sotto la soglia, cioe' si investe, tornano tutti senza aspettare la stagione nuova.
static func pubblico(sv: StatoCarriera) -> float:
	if RegolePwa.solo_pwa or not sv.d.get("amb") is Dictionary or float(sv.cash) < soglia(sv):
		return 1.0
	return 1.0 - PUBBLICO_PER_SCATTO * float(sv.d["amb"]["n"]) * (0.5 if _facile(sv) else 1.0)


static func _facile(sv: StatoCarriera) -> bool:
	return int(Forza.car_diff(sv)["ai"]) == 0
