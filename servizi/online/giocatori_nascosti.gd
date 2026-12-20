class_name GiocatoriNascosti
extends RefCounted
## I giocatori che chi gioca ha scelto di non vedere piu' (solo app, docs/GOOGLE-PLAY.md: le regole di Google Play sui contenuti degli utenti chiedono di poterli bloccare).
## Vale solo su questo dispositivo: sparisce dalla classifica e non viene piu' scelto come avversario. Un file suo (`giocatori_nascosti.json`), nessun dato personale: id anonimo e nome.

const PERCORSO: String = "user://giocatori_nascosti.json"
const SALVATAGGIO_V: int = 1
## Oltre questo numero si dimenticano i piu' vecchi: il file non cresce senza fine.
const MASSIMO: int = 200

## Per le prove: un file diverso da quello vero.
static var percorso: String = PERCORSO
static var _ids: Dictionary = {}   # id -> nome visto al momento in cui si e' nascosto, in ordine di inserimento
static var _letto: bool = false


static func ricarica() -> void:
	_ids = {}
	_letto = true
	var letto: Dictionary = Salvataggi.leggi("nascosti", percorso, SALVATAGGIO_V)
	if not letto["ok"] or not (letto["contenuto"] is Dictionary):
		return
	var dati: Variant = (letto["contenuto"] as Dictionary).get("ids")
	if dati is Dictionary:
		for id in dati:
			if id is String and dati[id] is String:
				_ids[id] = dati[id]


static func ha(id: String) -> bool:
	if not _letto:
		ricarica()
	return _ids.has(id)


static func quanti() -> int:
	if not _letto:
		ricarica()
	return _ids.size()


static func nascondi(id: String, nome: String) -> Error:
	if not _letto:
		ricarica()
	if id == "":
		return ERR_INVALID_PARAMETER
	_ids.erase(id)   # rimesso in fondo: e' l'ultimo nascosto
	_ids[id] = nome.substr(0, 20)
	while _ids.size() > MASSIMO:
		_ids.erase(_ids.keys()[0])
	return _salva()


static func mostra_tutti() -> Error:
	if not _letto:
		ricarica()
	_ids = {}
	return _salva()


## La lista senza i giocatori nascosti (ogni voce ha il campo `id`).
static func senza(lista: Array) -> Array:
	if not _letto:
		ricarica()
	if _ids.is_empty():
		return lista
	return lista.filter(func(r: Variant) -> bool: return not (r is Dictionary and _ids.has(str((r as Dictionary).get("id", "")))))


static func _salva() -> Error:
	return Salvataggi.scrivi("nascosti", percorso, {"ids": _ids}, SALVATAGGIO_V)
