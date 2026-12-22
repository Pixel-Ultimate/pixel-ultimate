class_name ArchivioCarriera
extends RefCounted
## Gli slot delle carriere sul dispositivo (piano, sezione 9): tre slot, ognuno un file `carriera_N.json` con l'involucro di `Salvataggi` (impronta, scrittura atomica, tre copie, recupero), piu' un indice
## `indice.json` con un riassunto di ogni slot (per la schermata di scelta senza aprire le carriere). PWA: persist, loadSave, slotInfo (30-carriera/03-calendario-stagione.js); i salvataggi della PWA non si importano.
## Formato: `StatoCarriera.SALVATAGGIO_V`. Un campo nuovo o un cambio di formato: docs/CONTRATTI.md (Salvataggi) e una voce in MIGRAZIONI.

const TIPO: String = "carriera"
const SLOT: int = 3
const CARTELLA: String = "user://salvataggi/"
const INDICE: String = "indice"
# migra_da_N: {versione di partenza: Callable(contenuto) -> contenuto della versione dopo}. Vuota finche' il formato e' alla versione 1.
const MIGRAZIONI: Dictionary = {}

static var cartella: String = CARTELLA   # le prove la cambiano

# Allenatore e AvvioCarriera portano con sé quasi tutto il dominio della carriera. Si raggiungono per percorso, alla prima scrittura
# o al completamento di una rosa vecchia: così il titolo, che legge solo l'elenco degli slot, non li compila all'avvio.
const ALLENATORE: String = "res://dominio/carriera/allenatore.gd"
const AVVIO_CARRIERA: String = "res://dominio/carriera/avvio_carriera.gd"
const CALENDARIO: String = "res://dominio/carriera/calendario.gd"

static var _allenatore_gd: GDScript = null
static var _avvio_gd: GDScript = null
static var _calendario_gd: GDScript = null


static func percorso(slot: int) -> String:
	return "%scarriera_%d.json" % [cartella, slot]


static func percorso_indice() -> String:
	return "%s%s.json" % [cartella, INDICE]


## Salva la carriera nello slot (1..3) e ne aggiorna il riassunto. Ritorna OK o l'errore.
static func salva(sv: StatoCarriera, slot: int, build: String = "") -> Error:
	if slot < 1 or slot > SLOT:
		return ERR_PARAMETER_RANGE_ERROR
	sv.d["slot"] = slot
	sv.d["savedAt"] = int(Time.get_unix_time_from_system() * 1000.0)
	var e: Error = Salvataggi.scrivi(TIPO, percorso(slot), sv.d, StatoCarriera.SALVATAGGIO_V, build, true)
	if e == OK:
		return _aggiorna_indice(slot, riassunto(sv))
	return e


## Il riassunto che la schermata di scelta mostra per uno slot.
## `rank` e `rankEnd`: il posto in classifica (0 = inizio stagione) e se e' quello di fine stagione; `cups` i trofei vinti; `susp` una partita sospesa.
## Gli indici scritti prima di questi campi non li hanno: la schermata li tratta come assenti fino al salvataggio successivo.
static func riassunto(sv: StatoCarriera) -> Dictionary:
	var posto: Array = _posto(sv)
	var tr: Dictionary = sv.d.get("troph") if sv.d.get("troph") is Dictionary else {}
	var coppe: int = 0
	for k in tr:
		var ks: String = str(k)
		if ks in ["A", "B", "C", "eu", "U", "UW", "UM"] or ks.contains("."):
			coppe += int(tr[k])
	if _allenatore_gd == null:
		_allenatore_gd = load(ALLENATORE) as GDScript
	return {"team": sv.team, "sr": sv.sr, "season": sv.season, "round": sv.round, "done": bool(sv.d.get("done", false)), "savedAt": sv.int0("savedAt"),
		"coach": str(_allenatore_gd.call("nome", sv)), "rank": posto[0], "rankEnd": posto[1], "cups": coppe, "susp": sv.d.get("susp") != null}


## PWA: renderCareers(), la posizione della scheda: [posto, a fine stagione]. A fine stagione vale il posto finale, durante il posto in classifica,
## prima della prima giornata nessuno (0). La classifica si raggiunge per percorso: il titolo legge solo l'indice e non deve compilare il calendario.
static func _posto(sv: StatoCarriera) -> Array:
	if bool(sv.d.get("done", false)) and sv.d.get("next") is Dictionary:
		return [int((sv.d["next"] as Dictionary).get("rank", 0)), true]
	var tab: Variant = sv.d.get("tab")
	var mem: Variant = sv.d.get("mem")
	if sv.round > 0 and tab is Dictionary and mem is Dictionary and (mem as Dictionary).get(sv.sr) is Array:
		if _calendario_gd == null:
			_calendario_gd = load(CALENDARIO) as GDScript
		var classifica: Array = _calendario_gd.call("ranking", tab, mem[sv.sr])
		return [classifica.find(sv.team) + 1, false]
	return [0, false]


## Apre lo slot. Ritorna {ok, stato, avviso, errore, futuro}: `avviso` dice se si e' dovuta usare una copia.
static func carica(slot: int) -> Dictionary:
	var r: Dictionary = Salvataggi.leggi(TIPO, percorso(slot), StatoCarriera.SALVATAGGIO_V, MIGRAZIONI, true)
	if not r["ok"]:
		return {"ok": false, "stato": null, "avviso": "", "errore": r["errore"], "futuro": r["futuro"]}
	return _stato_da(r["contenuto"], r["avviso"])


## La carriera com'era prima dell'ultimo salvataggio (PWA: la chiave «-bak» di «Ripristina la copia precedente»). Non scrive nulla: decide chi chiama.
static func carica_copia(slot: int) -> Dictionary:
	var r: Dictionary = Salvataggi.leggi_copia(TIPO, percorso(slot), StatoCarriera.SALVATAGGIO_V, MIGRAZIONI, 1, true)
	if not r["ok"]:
		return {"ok": false, "stato": null, "avviso": "", "errore": r["errore"], "futuro": false}
	return _stato_da(r["contenuto"], "")


## Una carriera arrivata da un file di backup (formato `v`): converte e controlla la forma, senza scrivere nulla.
static func stato_da_file(contenuto: Variant, v: int) -> Dictionary:
	for versione in range(v, StatoCarriera.SALVATAGGIO_V):
		if not MIGRAZIONI.has(versione):
			return {"ok": false, "stato": null, "avviso": "", "errore": "Manca la conversione del formato.", "futuro": false}
		contenuto = (MIGRAZIONI[versione] as Callable).call(contenuto)
	return _stato_da(Js.interi(contenuto), "")


## `contenuto`: gia' con i numeri interi e tutto suo (appena letto dal file o appena copiato): diventa lo stato della carriera senza altre copie.
static func _stato_da(contenuto: Variant, avviso: String) -> Dictionary:
	if not (contenuto is Dictionary) or not _forma_valida(contenuto):
		return {"ok": false, "stato": null, "avviso": "", "errore": "Il salvataggio non ha la forma di una carriera.", "futuro": false}
	_completa_rosa(contenuto)
	return {"ok": true, "stato": StatoCarriera.da_dizionario(contenuto, true), "avviso": avviso, "errore": "", "futuro": false}


## Le prime versioni di prova salvavano i ragazzi del vivaio e dei provini come semplici voci di rosa (senza ruolo, talento e aspetto): qui si completano,
## tenendo quello che nel frattempo hanno gia' accumulato.
static func _completa_rosa(d: Dictionary) -> void:
	var rosa: Array = d["squad"]
	for i in rosa.size():
		var p: Variant = rosa[i]
		if p is Dictionary and not p.has("role") and p.has("r"):
			if _avvio_gd == null:
				_avvio_gd = load(AVVIO_CARRIERA) as GDScript
			var intera: Dictionary = _avvio_gd.call("da_voce_roster", p)
			for k in p:
				if k != "nk" and k != "ex" and k != "hi":
					intera[k] = p[k]
			rosa[i] = intera


## PWA: careerSaveShape(d). Controlli minimi sulla forma di una carriera salvata.
static func _forma_valida(d: Dictionary) -> bool:
	if not (d.get("team") is String) or d["team"] == "" or not (d.get("season") is int) or d["season"] < 1:
		return false
	var mem: Variant = d.get("mem")
	if not (mem is Dictionary) or not (mem.get(d.get("sr")) is Array):
		return false
	var names: Array = mem[d["sr"]]
	if not names.has(d["team"]) or not d.get("tab") is Dictionary:
		return false
	for n in names:
		var t: Variant = d.get("tab", {}).get(n)
		if not (t is Dictionary) or not (t.get("pts") is int or t.get("pts") is float):
			return false
	var sched: Variant = d.get("sched")
	if not (sched is Array) or sched.is_empty() or not (d.get("round") is int) or d["round"] < 0 or d["round"] > sched.size():
		return false
	var squad: Variant = d.get("squad")
	if not _rosa_valida(squad):
		return false
	var sospesa: Variant = d.get("susp")
	if sospesa == null:
		return true
	if not sospesa is Dictionary or not sospesa.get("tg") is int or not Sospensione.completa(sospesa):
		return false
	if not Durata.salvata_valida(int(sospesa["tg"])):   # anche 5 e 9: una partita sospesa a quelle durate deve riaprirsi
		return false
	if sospesa.get("v", 1) == 1:
		return true
	if sospesa["v"] != 2 or not sospesa.get("campo") is Array or sospesa["campo"].size() != 7:
		return false
	for id in sospesa["campo"]:
		if not id is int or id < 0 or id >= sospesa["my"].size() or sospesa["campo"].count(id) != 1:
			return false
	var inizio: Variant = sospesa.get("inizio")
	if not inizio is Dictionary or not _rosa_valida(inizio.get("squad")) or inizio["squad"].size() != sospesa["my"].size():
		return false
	for i in sospesa["my"].size():
		var p: Variant = sospesa["my"][i]
		if p.get("f") != inizio["squad"][i].get("full"):
			return false
	return true


static func _rosa_valida(rosa: Variant) -> bool:
	if not rosa is Array or rosa.size() < 7:
		return false
	for p in rosa:
		if not p is Dictionary or not p.get("full") is String or not (p.get("s") is Dictionary or p.has("r")):
			return false
	return true


static func esiste(slot: int) -> bool:
	return Salvataggi.esiste(percorso(slot))


## Il riassunto di ogni slot ({} se vuoto): legge l'indice, e se manca o e' rotto lo ricostruisce aprendo le carriere.
static func elenco() -> Array:
	var out: Array = []
	var ind: Dictionary = _leggi_indice()
	for slot in range(1, SLOT + 1):
		if not esiste(slot):
			out.append({})
		elif ind.has(str(slot)):
			out.append(ind[str(slot)])
		else:
			var c: Dictionary = carica(slot)
			out.append(riassunto(c["stato"]) if c["ok"] else {"errore": c["errore"]})
	return out


## Elimina lo slot e le sue copie (solo su richiesta esplicita del giocatore). Ritorna OK o il primo errore (un file che non si riesce a togliere, l'indice che non si riscrive):
## l'interfaccia non deve dire «Carriera eliminata» se non lo e'.
static func elimina(slot: int) -> Error:
	var esito: Error = Salvataggi.elimina(percorso(slot))
	var ind: Dictionary = _leggi_indice()
	ind.erase(str(slot))
	var e: Error = Salvataggi.scrivi(INDICE, percorso_indice(), ind, 1)
	return esito if esito != OK else e


static func _leggi_indice() -> Dictionary:
	var r: Dictionary = Salvataggi.leggi(INDICE, percorso_indice(), 1)
	return Js.interi(r["contenuto"]) if (r["ok"] and r["contenuto"] is Dictionary) else {}


static func _aggiorna_indice(slot: int, voce: Dictionary) -> Error:
	var ind: Dictionary = _leggi_indice()
	ind[str(slot)] = voce
	return Salvataggi.scrivi(INDICE, percorso_indice(), ind, 1)


## Libera i riferimenti agli script caricati pigramente alla chiusura dell'app.
static func chiudi() -> void:
	_allenatore_gd = null
	_avvio_gd = null
	_calendario_gd = null
