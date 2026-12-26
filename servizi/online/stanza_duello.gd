extends RefCounted
## Amichevole su rete privata. L'host simula entrambi i lati, l'ospite invia solo input.
const LOCALE := "127.0.0.1"
var server := TCPServer.new()
var canale := PacketPeerStream.new()
var sessione: SessioneMotore
var codice := ""
var fase := "chiusa"
var stato := {}
var tick := 0
var _scadenza := 0
var _ultimo := 0
var _numero := 0
var _resto := 0.0
var _intervallo := 0
var _voti := [false, false]
var _gara := 0
var _identita := ""


func rivincita(partita: SessioneMotore) -> bool:
	if sessione == null or sessione.sim.g.mode != "over" or not _voti.all(func(v): return v):
		return false
	sessione.chiudi()
	sessione = partita
	sessione.abilita_duello_locale()
	_gara += 1
	_voti = [false, false]
	_intervallo = 0
	_resto = 0.0
	return true


const PORTA := 38427


static func privato(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return false
	var parti := ip.split(".")
	return parti.size() == 4 and (parti[0] == "10" or ip.begins_with("192.168.") or (parti[0] == "172" and int(parti[1]) in range(16, 32)))


static func indirizzi() -> Array[String]:
	var lista: Array[String] = []
	for ip in IP.get_local_addresses():
		if privato(ip):
			lista.append(ip)
	return lista


func crea(partita: SessioneMotore, porta: int = 0, ip := LOCALE) -> Error:
	if fase != "chiusa":
		return ERR_ALREADY_IN_USE
	if ip != LOCALE and not indirizzi().has(ip):
		return ERR_INVALID_PARAMETER
	var err := server.listen(porta, ip)
	if err != OK:
		return err
	sessione = partita
	sessione.abilita_duello_locale()
	codice = Crypto.new().generate_random_bytes(4).hex_encode().to_upper()
	fase = "attesa"
	return OK


func entra(porta: int, invito: String, ip := LOCALE) -> Error:
	if fase != "chiusa":
		return ERR_ALREADY_IN_USE
	var tcp := StreamPeerTCP.new()
	if ip != LOCALE and not privato(ip):
		return ERR_INVALID_PARAMETER
	var err := tcp.connect_to_host(ip, porta)
	if err == OK:
		codice = invito
		canale.stream_peer = tcp
		fase = "connessione"
		_scadenza = Time.get_ticks_msec() + 5000
	return err


func chiudi() -> void:
	server.stop()
	canale.stream_peer = null
	canale = PacketPeerStream.new()
	sessione = null
	fase = "chiusa"
	stato = {}
	codice = ""
	tick = 0
	_numero = 0
	_voti = [false, false]
	_gara = 0
	_identita = ""
	_intervallo = 0
	_ultimo = 0
	_resto = 0.0


func _perdita() -> void:
	if fase == "invito":
		canale = PacketPeerStream.new()
		fase = "attesa"
	else:
		chiudi()


func comando(azione: String, valore := Vector2.ZERO, indice := 0) -> bool:
	if fase != "gioco":
		return false
	if sessione != null:
		return _applica(0, azione, valore, indice)
	_numero += 1
	return canale.put_var([_numero, azione, valore, indice]) == OK


func _applica(lato: int, azione: String, valore: Vector2, indice: int) -> bool:
	match azione:
		"rivincita":
			if sessione.sim.g.mode != "over" or indice != _gara:
				return false
			_voti[lato] = true
			return true
		"lancio": return sessione.lancio_duello(lato, valore, indice == 1)
		"guida": return sessione.guida_duello(lato, indice, valore)
		"presa": return sessione.tocco_duello(lato, indice)
	return false


func _ricevi(dato: Variant) -> void:
	if fase == "invito":
		if typeof(dato) != TYPE_STRING or dato != codice:
			_perdita()
			return
		server.stop()
		fase = "gioco"
		_pubblica()
	elif sessione == null:
		if dato is Dictionary and typeof(dato.get("tick")) == TYPE_INT and dato.tick > stato.get("tick", -1):
			if not dato.has("atleti") and stato.has("atleti"):
				dato["atleti"] = stato.atleti
			stato = dato
			tick = dato.tick
			fase = "gioco"
	elif fase == "gioco" and dato is Array and dato.size() == 4:
		if typeof(dato[0]) == TYPE_INT and dato[0] == _ultimo + 1 and dato[1] is String and dato[2] is Vector2 and typeof(dato[3]) == TYPE_INT:
			_ultimo += 1
			_applica(1, dato[1], dato[2], dato[3])


func _pubblica() -> void:
	var sim := sessione.sim
	var g := sim.g
	var velocita := PackedVector2Array()
	var energia := PackedFloat32Array()
	var posizioni := PackedVector2Array()
	for squadra in sim.t:
		for p in squadra:
			velocita.append(Vector2(p.vx, p.vy))
			energia.append(p.st)
			posizioni.append(Vector2(p.x, p.y))
	stato = {"gara": _gara, "voti": _voti.duplicate(), "target": int(g.target), "tick": tick, "poss": g.poss, "punti": g.score.duplicate(), "disco": g.disc.duplicate(),
		"pull": g.pull != null, "volo": g.flight != null, "modo": g.mode, "posizioni": posizioni, "ack": _ultimo,
		"portatore": sim.t[g.poss].find(g.holder), "difensore": sim.t[1 - g.poss].find(g.ctrl),
		"direzione": g.dir[0], "scena": sessione.stacco.id_scena, "barre": []}
	stato.merge({"velocita": velocita, "energia": energia, "meta": g.point_no,
		"vento": g.wind.duplicate(), "rif": g.ref.duplicate(), "marcatore": sim.t[1 - g.poss].find(g.marker),
		"puller": sim.t[1 - g.poss].find(g.puller), "stall": g.stall_t,
		"club": [g.my_name, g.opp_name], "pronto": sessione._campo_duello(int(g.poss)),
		"lanciatore": -1, "traiettoria": {}})
	var f: Variant = g.flight if g.flight != null else g.pull
	if f != null:
		for k in ["sx", "sy", "tx", "ty", "T", "t", "high", "kind", "team", "landed", "cx", "cy", "e", "H"]:
			if f.has(k):
				stato.traiettoria[k] = f[k]
		if f.get("thrower") != null:
			stato.lanciatore = sim.t[f.thrower.t].find(f.thrower) + 7 * f.thrower.t
	if g.mode == "cine":
		for lato in 2:
			var barra: Variant = sessione.stacco.vista_lato(lato)
			if lato == 1 and is_same(barra, sessione.stacco.cine):
				break
			if barra != null:
				stato.barre.append({"pos": barra.pos, "hw": barra.hw, "yw": barra.yw, "bloccata": barra.locked, "esito": barra.out})
	var identita := "%d/%d" % [_gara, int(g.point_no)]
	if _identita != identita:
		_identita = identita
		stato["atleti"] = []
		for squadra in sim.t:
			for p in squadra:
				stato.atleti.append([p.name, p.label, p.look.duplicate(), p.f])
	if canale.put_var(stato) != OK:
		_perdita()


func aggiorna(dt: float) -> void:
	if fase == "attesa" and server.is_connection_available():
		var ospite := server.take_connection()
		if ospite == null or (ospite.get_connected_host() != LOCALE and not privato(ospite.get_connected_host())):
			return
		ospite.set_no_delay(true)
		canale.stream_peer = ospite
		fase = "invito"
		_scadenza = Time.get_ticks_msec() + 5000
	var tcp := canale.stream_peer as StreamPeerTCP
	if tcp == null:
		return
	tcp.poll()
	if tcp.get_status() in [StreamPeerTCP.STATUS_ERROR, StreamPeerTCP.STATUS_NONE] or (fase != "gioco" and Time.get_ticks_msec() > _scadenza):
		_perdita()
		return
	if tcp.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return
	if fase == "connessione":
		tcp.set_no_delay(true)
		canale.put_var(codice)
		fase = "verifica"
	for i in 64:
		if canale.stream_peer == null or canale.get_available_packet_count() == 0:
			break
		_ricevi(canale.get_var(false))
	if fase != "gioco" or sessione == null:
		return
	_resto += clampf(dt, 0.0, 0.1)
	while _resto >= 1.0 / 60.0 and fase == "gioco":
		_resto -= 1.0 / 60.0
		tick += 1
		var g := sessione.sim.g
		g.tick += 1.0 / 60.0
		if g.mode != "play" or g.freeze > 0 or g.walk != null or g.pull != null or g.goal_wait != null:
			g.cdir = null
		if g.mode == "cine":
			sessione.stacco.aggiorna(1.0 / 60.0)
		elif g.mode == "half":
			_intervallo += 1
			if _intervallo >= 120:
				sessione.sim.punto.start_second_half()
				_intervallo = 0
		elif g.mode in ["ready", "play", "banner"] and g.paused != true and not g.scheme_open:
			sessione.sim.punto.update(1.0 / 60.0)
		if tick % 3 == 0:
			_pubblica()
