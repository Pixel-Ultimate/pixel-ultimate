class_name UtAmministrazione
extends RefCounted
## L'amministratore di Real player (PWA: 04-ut-online.js, uoa* e adm*): chi conosce il codice (`ut/adminKey`, scritto a mano dalla console di Firebase, mai nel codice o nel repository) lo inserisce una volta per
## dispositivo e vede le statistiche d'uso e «nuova stagione». Il codice viaggia insieme a un'ora del server (`ut/sessions/$uid`): le regole controllano entrambi, cosi' una vecchia scrittura non basta.
## Chiudere la stagione scrive `ut/meta` = {s: stagione nuova «AAAA-MM.NN», p: quella chiusa, at}: tutti la leggono e, al primo accesso, ripartono con 200 punti in meno come a inizio mese.
## Assegna anche i premi (PWA: 35-premi.js): l'elenco di chi ha un profilo online, con Sostenitore e Prima settimana da accendere e spegnere (`ut/gifts`).

## L'INTERRUTTORE UNICO dell'Amministrazione. Con `false` il gioco si comporta come se non esistesse: sparisce la voce nel menu «Altro» (app/main.gd), la scena `ut_admin`
## si richiude da sola e il Negozio non verifica ne' concede acquisti illimitati. Tutti i punti che la usano passano da `disponibile()`: per toglierla del tutto si seguono i passi di
## docs/SICUREZZA.md («Rimozione dell'Amministrazione»). E' una variabile (non una costante) perche' i test provano anche lo stato spento; nel gioco non cambia mai.
static var abilitata: bool = true

const CHIAVE: String = "ut_admin"
const VERSIONE: int = 1
## Le modalita' con il loro nome, come le contano le statistiche anonime.
const MODALITA: Array = [["carriera", "Carriera"], ["veloce", "Partita veloce"], ["utteam", "Ultimate Team"], ["sfide", "Sfide online"], ["poteri", "Superpoteri"], ["torneo", "Torneo"], ["allenam", "Allenamento"]]

var online: UtOnline


## Se l'Amministrazione e' disponibile in questa build (vedi `abilitata`).
static func disponibile() -> bool:
	return abilitata


func _init(servizio: UtOnline) -> void:
	online = servizio


func _percorso() -> String:
	return online.cartella + CHIAVE + ".json"


## PWA: uoaGet(). Il codice di questo dispositivo ("" = nessuno).
func codice() -> String:
	var r: Dictionary = Salvataggi.leggi(CHIAVE, _percorso(), VERSIONE)
	return str(r["contenuto"].get("c", "")) if (r["ok"] and r["contenuto"] is Dictionary) else ""


## PWA: uoaSet(c). Un codice vuoto lo toglie.
func imposta_codice(c: String) -> void:
	if c == "":
		Salvataggi.elimina(_percorso())
	else:
		Salvataggi.scrivi(CHIAVE, _percorso(), {"c": c}, VERSIONE)


## PWA: «admIn». Controlla il codice: le regole accettano la scrittura solo con quello giusto. {ok, e?, rifiutato}
func entra(c: String) -> Dictionary:
	# l'amministratore non ha bisogno di una squadra online: senza accesso se ne crea uno anonimo di servizio (una volta per dispositivo)
	var a: Dictionary = await online.assicura_accesso()
	if not a["ok"]:
		return {"ok": false, "e": a, "rifiutato": false}
	var e: Dictionary = await online.sessione_admin(c)
	if e["ok"]:
		imposta_codice(c)
		return {"ok": true}
	return {"ok": false, "e": e, "rifiutato": Firebase.negato(e)}


## Verifica il codice memorizzato prima di abilitare gli acquisti amministratore.
func verifica_negozio() -> bool:
	return await verifica_accesso()


## Confronta il codice salvato con le regole del server anche quando si apre Eventi.
func verifica_accesso() -> bool:
	if not disponibile():
		return false
	var c: String = codice()
	if c.is_empty():
		return false
	# Nel torneo locale il profilo online potrebbe non essere stato ancora aperto.
	if online.p.is_empty():
		online.usa_profilo(false)
	var e: Dictionary = await online.sessione_admin(c)
	return disponibile() and e["ok"] and codice() == c


## PWA: «admReset». Chiude la stagione in corso per tutti e ne apre una nuova. {ok, nuova, chiusa}
func chiudi_stagione() -> Dictionary:
	var accesso := await online.sessione_admin(codice())
	if not accesso["ok"]:
		return {"ok": false, "e": accesso, "rifiutato": Firebase.negato(accesso)}
	var cur: String = online.stagione_corrente()
	var ns: String = ClassificaUt.uto_season_next(cur)
	var e: Dictionary = await online.scrivi_db("PATCH", "ut", {"meta": {"s": ns, "p": cur, "at": online.ora()}})
	if not e["ok"]:
		return {"ok": false, "e": e, "rifiutato": Firebase.negato(e)}
	await online.stagione_meta(true)
	online.msg = ""
	await online.riallinea_dopo_chiusura()
	return {"ok": true, "nuova": ns, "chiusa": cur}


## PWA: admStats(). I numeri d'uso: giocatori con un profilo, attivi nelle ultime 24 ore e negli ultimi 15 minuti, e i contatori anonimi degli ultimi 7 giorni.
## {ok, totale, giorno, ora, per_modalita: {chiave: [giocate, simulate]}, dispositivi: {giorno: [hanno giocato, aperture]}, difesa: [auto, manuale, saltata], oggi}
func statistiche() -> Dictionary:
	var accesso := await online.sessione_admin(codice())
	if not accesso["ok"]:
		return {"ok": false, "e": accesso}
	var ora: int = online.ora()
	var d0: String = ClassificaUt.uto_day(ora - 6 * 86400000)
	var tot: Dictionary = await online.leggi_db("ut/players", "shallow=true")
	var giorno: Dictionary = await online.leggi_db("ut/players", "orderBy=%%22u%%22&startAt=%d&limitToLast=500" % (ora - 86400000))
	var quarto: Dictionary = await online.leggi_db("ut/players", "orderBy=%%22u%%22&startAt=%d&limitToLast=500" % (ora - 900000))
	var st: Dictionary = await online.leggi_db("ut/stats", "orderBy=%%22%%24key%%22&startAt=%%22%s%%22" % d0)
	for e in [tot, giorno, quarto, st]:
		if not e["ok"]:
			return {"ok": false, "e": e}
	var n: Callable = func(o: Variant) -> int: return (o as Dictionary).size() if o is Dictionary else 0
	var somma: Dictionary = {}
	var dati: Dictionary = st["dati"] if st["dati"] is Dictionary else {}
	for d in dati:
		for m in dati[d]:
			somma[m] = int(somma.get(m, 0)) + int(dati[d][m])
	var g: Callable = func(k: String) -> int: return int(somma.get(k, 0))
	var per_modalita: Dictionary = {}
	for m in MODALITA:
		per_modalita[m[0]] = [g.call(m[0]), g.call("x" + m[0])]
	var disp: Dictionary = {}
	for d in dati:
		disp[d] = [int(dati[d].get("dauto", 0)) + int(dati[d].get("dmanual", 0)) + int(dati[d].get("dsalta", 0)), int(dati[d].get("apre", 0))]
	return {"ok": true, "totale": n.call(tot["dati"]), "giorno": n.call(giorno["dati"]), "ora": n.call(quarto["dati"]), "per_modalita": per_modalita, "dispositivi": disp,
			"difesa": [g.call("dauto"), g.call("dmanual"), g.call("dsalta")], "oggi": ClassificaUt.uto_day(ora)}


# ---------------------------------------------------------------- premi

## Rinnova l’autorizzazione prima di leggere i premi.
func premi_dati() -> Dictionary:
	var e := await online.sessione_admin(codice())
	if e["ok"]:
		e = await online.leggi_db("ut/gifts")
	if not e["ok"]:
		return {"ok": false, "msg": "Premi non ancora attivi: vanno pubblicate le regole nuove del database." if Firebase.negato(e) else Firebase.messaggio_errore(e, "Sfide online")}
	return {"ok": true, "premi": e["dati"] if e["dati"] is Dictionary else {}}


## PWA: admLoad(). Una volta tutti i profili (delle due modalita'), con i premi gia' dati. {ok, giocatori: [{id, n, p}] in ordine di nome, premi, msg}
func giocatori() -> Dictionary:
	var g: Dictionary = await premi_dati()
	if not g["ok"]:
		return g
	var a: Dictionary = await online.leggi_db("ut/players")
	if not a["ok"]:
		return {"ok": false, "msg": Firebase.messaggio_errore(a, "Sfide online")}
	var b: Dictionary = await online.leggi_db("uh/players")
	var visti: Dictionary = {}
	for r in (UtOnline.righe(b["dati"]) if b["ok"] else []) + UtOnline.righe(a["dati"]):
		visti[r["id"]] = r
	for id in g["premi"]:
		if not visti.has(id):   # un premio dato a un profilo che non c'e' piu' si deve poter togliere
			visti[id] = {"id": id, "n": "—", "p": 0}
	var tutti: Array = Js.ordina_stabile(visti.values(), func(x: Dictionary, y: Dictionary) -> float: return float(str(x["n"]).naturalnocasecmp_to(str(y["n"]))))
	return {"ok": true, "giocatori": tutti, "premi": g["premi"]}


## PWA: admSave(list,change). Scrive i premi di uno o piu' giocatori in un colpo solo (null = nessun premio): `cambia` riceve {d, w} e li modifica.
## Aggiorna anche `premi`. Se tra loro c'e' il proprio profilo, il valore scritto torna in `mio` (chi chiama lo applica a questo dispositivo). {ok, msg, mio?}
func salva_premi(elenco: Array, premi: Dictionary, cambia: Callable) -> Dictionary:
	var su: Dictionary = {}
	var valori: Dictionary = {}
	for p in elenco:
		var g: Dictionary = {"d": false, "w": false}
		g.merge(premi.get(p["id"], {}), true)
		cambia.call(g)
		var d: bool = Js.vero(g.get("d"))
		var w: bool = Js.vero(g.get("w"))
		var v: Variant = {"k": d, "d": d, "w": w, "at": {".sv": "timestamp"}} if (d or w) else null   # l'ora la mette il server
		valori[p["id"]] = v
		su["gifts/" + str(p["id"])] = v
	var e := await online.sessione_admin(codice())
	if e["ok"]:
		e = await online.scrivi_db("PATCH", "ut", su)
	if not e["ok"]:
		return {"ok": false, "msg": "Non autorizzato: controlla il codice e le regole del database." if Firebase.negato(e) else Firebase.messaggio_errore(e, "Sfide online")}
	var out: Dictionary = {"ok": true}
	for id in valori:
		if valori[id] != null:
			premi[id] = valori[id]
		else:
			premi.erase(id)
		if id == str(online.p.get("id", "")):
			out["mio"] = valori[id]
	out["msg"] = "Salvato: lo riceveranno alla prossima apertura del gioco." if elenco.size() > 1 else "Salvato: lo riceverà alla prossima apertura del gioco."
	return out
