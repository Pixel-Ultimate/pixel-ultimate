class_name StatoCarriera
extends RefCounted
## Lo stato della carriera (la `SV` della PWA). Decisione del piano e di docs/DECISIONE-STATO-CARRIERA.md (opzione 1): un solo dizionario con le STESSE chiavi della PWA
## (cosi' il confronto con la PWA e il salvataggio sono il dizionario stesso) e, per i campi stabili, proprieta' tipizzate che lo leggono e scrivono. Un campo si tipizza quando
## una funzione portata lo usa; gli altri si leggono con `ottieni(chiave, predefinito)`. La rosa viva (`squad`) e' una lista di schede-giocatore (Dictionary, come le rose portate).
## Un campo nuovo o cambiato di tipo si segnala in docs/CONTRATTI.md (Salvataggi) e, se incompatibile, aumenta SALVATAGGIO_V.

const SALVATAGGIO_V: int = 1   # versione del formato di Godot (la `SAVE_V` della PWA non si porta: i salvataggi della PWA non si importano)

var d: Dictionary = {}

var team: String:
	get: return str(d.get("team", ""))
	set(v): d["team"] = v
var sr: String:
	get: return str(d.get("sr", "C"))
	set(v): d["sr"] = v
var season: int:
	get: return int(d.get("season", 1))
	set(v): d["season"] = v
var round: int:   # giornata corrente; `(SV.round|0)` nella PWA
	get: return int(d.get("round", 0))
	set(v): d["round"] = v
var event: String:
	get: return str(d.get("event", "camp"))
	set(v): d["event"] = v
var cash: int:
	get: return int(d.get("cash", 0))
	set(v): d["cash"] = v
var rep: float:
	get: return float(d.get("rep", 0))
	set(v): d["rep"] = v
var mor: float:
	get: return float(d.get("mor", 60))
	set(v): d["mor"] = v
var chem: float:
	get: return float(d.get("chem", 50))
	set(v): d["chem"] = v
var squad: Array:   # la rosa: schede-giocatore
	get: return d.get("squad", [])
	set(v): d["squad"] = v


func ottieni(chiave: String, predefinito: Variant = null) -> Variant:
	return d.get(chiave, predefinito)


## PWA: `(SV.x|0)`: intero con 0 se manca.
func int0(chiave: String) -> int:
	return int(d.get(chiave, 0)) if d.get(chiave) != null else 0


## PWA: staffLv(k). Il livello di un membro dello staff (0 se non c'e').
func staff_lv(k: String) -> int:
	var s: Variant = d.get("staff")
	return int(s.get(k, 0)) if s is Dictionary else 0


## PWA: facLv(k). Il livello di una struttura del club.
func fac_lv(k: String) -> int:
	var f: Variant = d.get("fac")
	return int(f.get(k, 0)) if f is Dictionary else 0


## Copia completa dello stato come dizionario (il formato del salvataggio e della prova contro la PWA).
## Come squadData della PWA, la condizione dei giocatori si salva arrotondata (in partita e in sessione resta decimale).
func a_dizionario() -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	var rosa: Variant = out.get("squad")
	if rosa is Array:
		for p in rosa:
			if p is Dictionary and (p.get("cond") is float):
				p["cond"] = int(Js.arrotonda(p["cond"]))
	return out


## `pronto`: il dizionario e' gia' normalizzato (Js.interi) e nessun altro lo usa, si tiene com'e' senza ricopiarlo.
static func da_dizionario(dati: Dictionary, pronto: bool = false) -> StatoCarriera:
	var s: StatoCarriera = StatoCarriera.new()
	s.d = dati if pronto else (Js.interi(dati) as Dictionary).duplicate(true)
	SostituzioniAtleti.carriera(s.d)
	return s
