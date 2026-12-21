class_name DbFinto
extends Trasporto
## Un database finto in memoria che parla come Firebase Realtime Database (REST) e come l'accesso anonimo: per provare tutta la logica online senza rete e senza toccare il database vero.
## Capisce GET, PUT, PATCH su un percorso (anche con piu' percorsi nelle chiavi), e nelle letture orderBy sul campo di un figlio con startAt, endAt, limitToFirst e limitToLast. `rifiuta` = percorsi (prefissi) che rispondono 403, come
## un database senza le regole nuove; `rete` = false simula la mancanza di connessione. Ogni richiesta resta in `richieste`.

var radice: Dictionary = {}
var rete: bool = true
var rifiuta: Array[String] = []
## Token di rinnovo che il server ha revocato (il rinnovo risponde 400 INVALID_REFRESH_TOKEN) e token d'accesso scaduti prima del previsto (la lettura risponde 401).
var rt_revocati: Array[String] = []
var rt_sospesi: Array[String] = []
var token_scaduti: Array[String] = []
var richieste: Array[Dictionary] = []
var _proprietari := {}
var _utenti: int = 0
var _tempo: int = 0


func richiedi(metodo: String, url: String, _intestazioni: PackedStringArray, corpo: String) -> Dictionary:
	richieste.append({"metodo": metodo, "url": url, "corpo": corpo})
	if not rete:
		return {"rete": false, "status": 0, "testo": ""}
	if url.begins_with("https://identitytoolkit.googleapis.com/"):
		_utenti += 1
		_proprietari["rt%d" % _utenti] = "utente%d" % _utenti
		return _ok({"idToken": "tok%d" % _utenti, "refreshToken": "rt%d" % _utenti, "expiresIn": "3600", "localId": "utente%d" % _utenti})
	if url.begins_with("https://securetoken.googleapis.com/"):
		if rt_sospesi.has(corpo.get_slice("refresh_token=", 1).uri_decode()):
			return {"rete": true, "status": 400, "testo": JSON.stringify({"error": {"code": 400, "message": "USER_DISABLED"}})}
		if rt_revocati.has(corpo.get_slice("refresh_token=", 1).uri_decode()):
			return {"rete": true, "status": 400, "testo": "{\"error\":{\"code\":400,\"message\":\"INVALID_REFRESH_TOKEN\"}}"}
		_tempo += 1
		var proprietario = _proprietari.get(corpo.get_slice("refresh_token=", 1).uri_decode(), "x")
		_proprietari["rtN%d" % _tempo] = proprietario
		return _ok({"id_token": "tokR%d" % _tempo, "refresh_token": "rtN%d" % _tempo, "expires_in": "3600", "user_id": proprietario})
	var s: String = url.substr(url.find("/", 8) + 1)   # tolto «https://host/»
	var q: String = ""
	if s.contains("?"):
		q = s.substr(s.find("?") + 1)
		s = s.substr(0, s.find("?"))
	var percorso: String = s.trim_suffix(".json")
	for r in rifiuta:
		if percorso.begins_with(r) and metodo != "GET":
			return {"rete": true, "status": 403, "testo": "{\"error\":\"Permission denied\"}"}
	var par: Dictionary = {}
	for kv in q.split("&", false):
		var i: int = kv.find("=")
		par[kv.substr(0, i)] = kv.substr(i + 1).uri_decode() if i >= 0 else ""
	if par.has("auth") and token_scaduti.has(str(par["auth"])):
		return {"rete": true, "status": 401, "testo": "{\"error\":\"Auth token is expired\"}"}
	if not par.has("auth"):
		return {"rete": true, "status": 401, "testo": "{\"error\":\"Auth token is required\"}"}
	var dati: Variant = JSON.parse_string(corpo) if corpo != "" else null
	match metodo:
		"GET":
			return _ok(_leggi(percorso, par))
		"PUT":
			_scrivi(percorso, dati)
			return _ok(dati)
		"PATCH":
			# Verifica tutti i percorsi prima di applicare qualsiasi modifica.
			for chiave in dati:
				var destinazione: String = percorso.path_join(String(chiave))
				for prefisso in rifiuta:
					if destinazione.begins_with(prefisso):
						return {"rete": true, "status": 403, "testo": "{\"error\":\"Permission denied\"}"}
			var n: Variant = _nodo(percorso)
			var d: Dictionary = (n as Dictionary).duplicate(true) if n is Dictionary else {}
			for k in dati:
				if not String(k).contains("/"):
					d[k] = dati[k]
			_scrivi(percorso, d)
			for k in dati:   # come Firebase: una chiave con «/» scrive in profondita' (aggiornamento di piu' percorsi) e null toglie
				if String(k).contains("/"):
					_scrivi(percorso + "/" + String(k), dati[k])
			return _ok(dati)
	return {"rete": true, "status": 400, "testo": "{\"error\":\"metodo\"}"}


func _ok(v: Variant) -> Dictionary:
	return {"rete": true, "status": 200, "testo": JSON.stringify(v)}


func _nodo(percorso: String) -> Variant:
	var n: Variant = radice
	for k in percorso.split("/", false):
		if not (n is Dictionary) or not n.has(k):
			return null
		n = n[k]
	return n


func _scrivi(percorso: String, valore: Variant) -> void:
	var parti: PackedStringArray = percorso.split("/", false)
	var n: Dictionary = radice
	for i in parti.size() - 1:
		if not (n.get(parti[i]) is Dictionary):
			n[parti[i]] = {}
		n = n[parti[i]]
	if valore == null:
		n.erase(parti[parti.size() - 1])
	else:
		n[parti[parti.size() - 1]] = valore


func _leggi(percorso: String, par: Dictionary) -> Variant:
	var n: Variant = _nodo(percorso)
	if par.get("shallow") == "true" and n is Dictionary:
		var sh: Dictionary = {}
		for k in n:
			sh[k] = true
		return sh
	if not par.has("orderBy") or not (n is Dictionary):
		return n
	var campo: String = str(par["orderBy"]).trim_prefix("\"").trim_suffix("\"")
	var per_chiave: bool = campo == "$key"
	var chiavi: Array = []
	for k in n:
		var f: Variant = k if per_chiave else (n[k].get(campo) if n[k] is Dictionary else null)
		if f == null:
			continue
		if per_chiave:
			var da: String = str(par.get("startAt", "")).trim_prefix("\"").trim_suffix("\"")
			if da != "" and String(f) < da:
				continue
		else:
			if par.has("startAt") and float(f) < float(par["startAt"]):
				continue
			if par.has("endAt") and float(f) > float(par["endAt"]):
				continue
		chiavi.append(k)
	chiavi = Js.ordina_stabile(chiavi, func(a: String, b: String) -> float:
		if per_chiave:
			return -1.0 if a < b else (1.0 if a > b else 0.0)
		var d: float = float(n[a][campo]) - float(n[b][campo])
		return d if d != 0.0 else (-1.0 if a < b else 1.0))
	if par.has("limitToFirst"):
		chiavi = chiavi.slice(0, int(par["limitToFirst"]))
	if par.has("limitToLast"):
		chiavi = chiavi.slice(maxi(0, chiavi.size() - int(par["limitToLast"])))
	var out: Dictionary = {}
	for k in chiavi:
		out[k] = n[k]
	return out
