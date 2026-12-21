class_name Firebase
extends RefCounted
## Il collegamento a Firebase (Realtime Database e accesso anonimo) con richieste web semplici, come nella PWA (04-ut-online.js: UTO_CFG, uoJson, uoSignUp, uoToken, uoDb).
## L'indirizzo del database e la chiave web sono pubblici per natura: la sicurezza sta nelle regole del database (firebase/database.rules.json), non qui. Nessuna credenziale di servizio, nessuna
## frase dell'amministratore nel codice. Anche le letture richiedono un token.
## Ogni chiamata (`await`) ritorna un esito: {ok, dati, status, msg, rete}; `rete` e' false se manca la connessione.

const DB: String = "https://ultimate-frisbee-e640e-default-rtdb.europe-west1.firebasedatabase.app"
const CHIAVE: String = "AIzaSyC3r-oo8RQ5__-428NDT-PdzjTaiUoGbFg"

var trasporto: Trasporto = Trasporto.new()
var db: String = DB
var chiave: String = CHIAVE
## Un orologio che si puo' sostituire nei test: millisecondi Unix.
var ora: Callable = func() -> int: return int(Time.get_unix_time_from_system() * 1000.0)
var uid: String = ""
var _rt_attivo: String = ""
var _token: String = ""
## Il plugin nativo restituisce il token App Check aggiornato, mai un segreto incorporato.
static var app_check: Callable = Callable()
var _scade: int = 0


func configurato() -> bool:
	return db != "" and chiave != ""


func _esito(ok: bool, dati: Variant = null, status: int = 0, msg: String = "", rete: bool = true) -> Dictionary:
	return {"ok": ok, "dati": dati, "status": status, "msg": msg, "rete": rete}


## PWA: uoJson(url,opt). Una richiesta e la sua risposta JSON; un codice che non e' 2xx e' un errore col messaggio del server.
func _json(metodo: String, url: String, intestazioni: PackedStringArray, corpo: String) -> Dictionary:
	if app_check.is_valid() and trasporto is TrasportoHttp:
		var attestazione: String = await app_check.call()
		if attestazione.is_empty() or attestazione.contains("\n") or attestazione.contains("\r"):
			return _esito(false, null, 0, "App Check", false)
		intestazioni.append("X-Firebase-AppCheck: " + attestazione)
	var r: Dictionary = await trasporto.richiedi(metodo, url, intestazioni, corpo)
	if not bool(r["rete"]):
		return _esito(false, null, 0, "", false)
	var j: Variant = JSON.parse_string(str(r["testo"])) if str(r["testo"]) != "" else null
	var st: int = int(r["status"])
	if st < 200 or st >= 300:
		var m: Variant = j.get("error") if j is Dictionary else null
		var msg: String = m if m is String else (str(m.get("message", "")) if m is Dictionary else "")
		return _esito(false, j, st, msg if msg != "" else "HTTP %d" % st)
	return _esito(true, j, st)


func _vita(s: Variant) -> int:
	return int(ora.call()) + maxi(60, int(float(s)) - 60) * 1000


## PWA: uoSignUp(). L'accesso anonimo: l'utente non vede niente, serve solo a legare la tua squadra al tuo dispositivo (le regole del database lo chiedono). {ok, id, rt}.
func sign_up() -> Dictionary:
	var e: Dictionary = await _json("POST", "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=" + chiave.uri_encode(), PackedStringArray(["Content-Type: application/json"]), "{\"returnSecureToken\":true}")
	if not e["ok"]:
		return e
	if not (e["dati"] is Dictionary):   # una risposta vuota o storta non e' un accesso: errore pulito invece di un arresto
		return _esito(false, null, 0, "Risposta non valida")
	var j: Dictionary = e["dati"]
	_token = str(j.get("idToken", ""))
	_scade = _vita(j.get("expiresIn", 0))
	e["id"] = str(j.get("localId", ""))
	e["rt"] = str(j.get("refreshToken", ""))
	uid = e["id"]
	_rt_attivo = e["rt"]
	if _token == "" or uid == "" or _rt_attivo == "":
		dimentica_accesso()
		return _esito(false)
	return e


## PWA: uoToken(). Il token d'accesso valido (si rinnova col token di rinnovo `rt` del profilo); `rt_nuovo` e' il nuovo token di rinnovo, se e' cambiato. {ok, token, rt_nuovo}.
func token(rt: String) -> Dictionary:
	if rt != "" and _rt_attivo == rt and _token != "" and int(ora.call()) < _scade:
		return {"ok": true, "token": _token, "rt_nuovo": "", "dalla_cache": true}
	if rt == "":
		return _esito(false, null, 0, "Nessun accesso: scegli il nome")
	var e: Dictionary = await _json("POST", "https://securetoken.googleapis.com/v1/token?key=" + chiave.uri_encode(), PackedStringArray(["Content-Type: application/x-www-form-urlencoded"]), "grant_type=refresh_token&refresh_token=" + rt.uri_encode())
	if not e["ok"]:
		return e
	if not (e["dati"] is Dictionary):
		return _esito(false, null, 0, "Risposta non valida")
	var j: Dictionary = e["dati"]
	_token = str(j.get("id_token", ""))
	_scade = _vita(j.get("expires_in", 0))
	var nuovo: String = str(j.get("refresh_token", ""))
	uid = str(j.get("user_id", ""))
	_rt_attivo = nuovo if nuovo != "" else rt
	if _token == "" or uid == "":
		dimentica_accesso()
		return _esito(false)
	return {"ok": true, "token": _token, "rt_nuovo": nuovo if nuovo != rt else ""}


## Dimentica il token (cambio di profilo).
func dimentica_accesso() -> void:
	_token = ""
	uid = ""
	_rt_attivo = ""
	_scade = 0


## RTDB REST. La query è interna e non può sostituire le credenziali.
func chiama(metodo: String, percorso: String, corpo: Variant = null, q: String = "", rt: String = "", ritentato: bool = false) -> Dictionary:
	if q.uri_decode().to_lower().contains("auth=") or percorso.contains("?") or percorso.contains("#"):
		return _esito(false)
	var t: Dictionary = await token(rt)
	if not t["ok"]:
		return t
	var rt_nuovo: String = t["rt_nuovo"]
	var auth: String = "auth=" + str(t["token"]).uri_encode()
	var qs: Array = []
	for x in [auth, q]:
		if x != "":
			qs.append(x)
	var url: String = db.rstrip("/") + "/" + percorso + ".json" + (("?" + "&".join(qs)) if not qs.is_empty() else "")
	var e: Dictionary
	if corpo == null:
		e = await _json(metodo, url, PackedStringArray(), "")
	else:
		e = await _json(metodo, url, PackedStringArray(["Content-Type: application/json"]), JSON.stringify(corpo))
	# Un token tenuto in memoria puo' essere stato revocato o scaduto prima del previsto: al primo 401 si dimentica e si rinnova col token di rinnovo, una volta sola.
	if not ritentato and bool(t.get("dalla_cache", false)) and int(e.get("status", 0)) == 401 and rt != "":
		dimentica_accesso()
		var seconda: Dictionary = await chiama(metodo, percorso, corpo, q, rt, true)
		if rt_nuovo != "" and str(seconda.get("rt_nuovo", "")) == "":
			seconda["rt_nuovo"] = rt_nuovo
		return seconda
	e["rt_nuovo"] = rt_nuovo
	return e


## Il messaggio che compare quando l'accesso anonimo di questo dispositivo non si puo' piu' rinnovare (account cancellato o token revocato).
const MSG_ACCESSO_PERSO: String = "Il tuo accesso online non è più valido su questo dispositivo. Scollega il profilo e scegli un nome nuovo."


## Solo app: il rinnovo dell'accesso e' stato rifiutato per sempre (400: token di rinnovo non valido, scaduto, utente inesistente). USER_DISABLED può essere temporaneo.
static func accesso_perso(e: Dictionary) -> bool:
	if int(e.get("status", 0)) != 400:
		return false
	var m: String = str(e.get("msg", ""))
	for k in ["INVALID_REFRESH_TOKEN", "TOKEN_EXPIRED", "USER_NOT_FOUND", "INVALID_GRANT"]:
		if m.begins_with(k):
			return true
	return false


## PWA: uoDenied(e). Il server ha rifiutato (401 o 403): spesso e' il database senza le regole nuove.
static func negato(e: Dictionary) -> bool:
	return int(e.get("status", 0)) == 401 or int(e.get("status", 0)) == 403


## PWA: uoErr(e). Il messaggio per il giocatore. `modo`: «Sfide online» o «Superpoteri».
static func messaggio_errore(e: Dictionary, modo: String) -> String:
	if not bool(e.get("rete", true)):
		return "Nessuna connessione: %s ha bisogno di internet. Il resto del gioco funziona anche offline." % modo
	if int(e.get("status", 0)) == 400 and str(e.get("msg", "")).begins_with("USER_DISABLED"):
		return "Accesso online sospeso. Riprova più tardi. Se il problema continua, contatta l’assistenza."
	if accesso_perso(e):
		return MSG_ACCESSO_PERSO
	if negato(e):
		return "Il server di %s ha rifiutato la richiesta: riprova più tardi." % modo
	return "Errore online: %s. Riprova tra poco." % (str(e.get("msg", "")) if str(e.get("msg", "")) != "" else "sconosciuto")
