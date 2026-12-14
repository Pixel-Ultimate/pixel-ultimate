class_name TrasportoHttp
extends Trasporto
## Il tubo vero: un nodo HTTPRequest per ogni richiesta (le richieste possono andare in parallelo), con un tempo massimo. HTTPS verso gli indirizzi di Firebase; niente altro.

const TEMPO_MASSIMO: float = 20.0


func richiedi(metodo: String, url: String, intestazioni: PackedStringArray, corpo: String) -> Dictionary:
	var albero: SceneTree = Engine.get_main_loop() as SceneTree
	if albero == null:
		return {"rete": false, "status": 0, "testo": ""}
	var req: HTTPRequest = HTTPRequest.new()
	req.timeout = TEMPO_MASSIMO
	req.max_redirects = 0
	albero.root.add_child(req)
	var m: int = {"GET": HTTPClient.METHOD_GET, "PUT": HTTPClient.METHOD_PUT, "PATCH": HTTPClient.METHOD_PATCH, "POST": HTTPClient.METHOD_POST}.get(metodo, HTTPClient.METHOD_GET)
	var err: Error = req.request(url, intestazioni, m, corpo)
	if err != OK:
		req.queue_free()
		return {"rete": false, "status": 0, "testo": ""}
	var r: Array = await req.request_completed   # [result, codice, intestazioni, corpo]
	req.queue_free()
	if int(r[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"rete": false, "status": 0, "testo": ""}   # niente connessione, DNS, tempo scaduto: per il gioco e' lo stesso
	return {"rete": true, "status": int(r[1]), "testo": (r[3] as PackedByteArray).get_string_from_utf8()}


func in_linea() -> bool:
	return true   # Godot non ha un «navigator.onLine»: se manca la rete, la richiesta fallisce e si dice «nessuna connessione»
