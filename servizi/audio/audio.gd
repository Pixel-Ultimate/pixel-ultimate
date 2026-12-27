class_name ServizioAudio
extends Node
## L'audio del gioco (autoload «Audio»): musiche a ciclo, effetti e pubblico, tutti file OGG resi dal codice Web Audio della PWA (tools/audio/rendi-audio.js).
## PWA: AUD (90-avvio/02-audio-ciclo.js): init, sync, sfx, setOn, setFx, hold/back. Tre bus sotto il Master (con il compressore della PWA: soglia -14 dB, rapporto 4):
## «Musica», «Pubblico» (tifo, applausi, trombette: scala con la presenza dello stadio) ed «Effetti». I livelli dei bus dei file sono gia' dentro i file (master, musicBus,
## crowdBus, sfxBus della PWA): qui si accende o si spegne e si scala il pubblico per lo stadio pieno o vuoto.
## Il tifo (livello 2-5, cioe' stadi con tribune) ha un giro a tempo con la musica della partita (tamburi, trombe, battimani), eventi (meta, cambio, coro, presa)
## e, ogni tanto, battimani, applausi e trombette; sotto il livello 2 si sentono solo la musica e gli effetti principali (come AUD.sfx).
## Differenze dalla PWA (docs/DIFFERENZE-NOTE.md): niente fischi periodici del pubblico (non sono a ciclo di 8 battute); le potenze del pubblico e le distanze del
## lancio sono a fasce; il ciclo del tifo e della musica parte da un'unica posizione (non si ricalcola a ogni 40 ms).

const CARTELLA: String = "res://assets/audio/"
const BUS_MUSICA: StringName = &"Musica"
const BUS_PUBBLICO: StringName = &"Pubblico"
const BUS_EFFETTI: StringName = &"Effetti"
const GIOCATORI_PER_BUS: int = 10

var musica_accesa: bool = true
var effetti_accesi: bool = true
var scena: String = "none"
var livello_tifo: int = 0
var presenza: float = 1.0
var manifest: Dictionary = {}

var _cache: Dictionary = {}
var _da_preparare: Array[String] = []
var _lettura: String = ""
var _musica: AudioStreamPlayer
var _giro: AudioStreamPlayer
var _pool: Dictionary = {}   # bus -> Array[AudioStreamPlayer]
var _ultimo: Dictionary = {}   # bus -> indice dell'ultimo giocatore usato (si sceglie in giro)
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()
var _ultimo_sfx: float = -9.0
var _pubblico_attivo: bool = false
var _prossimo_battimani: float = 0.0
var _prossima_ambiente: float = 0.0
var _zitto_fino: float = 0.0
var _battute: int = -1
var _pos_prima: float = 0.0
var _giri: int = 0
var _tween_musica: Tween
var _festa_giri: int = 0
var _festa_prima: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_caso.randomize()
	var imp: Node = get_node_or_null("/root/Impostazioni")   # le scelte del giocatore (musica ed effetti accesi o spenti)
	if imp != null:
		musica_accesa = bool(imp.ottieni("musica"))
		effetti_accesi = bool(imp.ottieni("effetti"))
	_leggi_manifest()
	_prepara_bus()
	_musica = _nuovo_giocatore(BUS_MUSICA)
	_giro = _nuovo_giocatore(BUS_PUBBLICO)
	for bus in [BUS_PUBBLICO, BUS_EFFETTI]:
		var l: Array = []
		for i in GIOCATORI_PER_BUS:
			l.append(_nuovo_giocatore(bus))
		_pool[bus] = l
		_ultimo[bus] = 0
	_livelli()


func _leggi_manifest() -> void:
	var testo: String = FileAccess.get_file_as_string(CARTELLA + "manifest.json")
	var json: JSON = JSON.new()
	if testo.is_empty() or json.parse(testo) != OK:
		push_warning("Audio: manifest non leggibile")
		manifest = {"file": {}, "giro": {"partita": {"len": 17.142857}, "home": {"len": 20.869565}}, "tifo_zitto": {"meta_mia": [], "meta_loro": []}, "tifo_periodico": {"app": [], "fischi": [], "ritmo": []}}
		return
	manifest = json.data


## I tre bus sotto il Master, e sul Master il compressore della PWA (DynamicsCompressor: soglia -14 dB, rapporto 4, attacco 10 ms, rilascio 250 ms) a 0,9.
func _prepara_bus() -> void:
	for nome in [BUS_MUSICA, BUS_PUBBLICO, BUS_EFFETTI]:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, &"Master")
	var m: int = AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(m, linear_to_db(0.9))
	if AudioServer.get_bus_effect_count(m) == 0:
		var c: AudioEffectCompressor = AudioEffectCompressor.new()
		c.threshold = -14.0
		c.ratio = 4.0
		c.attack_us = 10000.0
		c.release_ms = 250.0
		AudioServer.add_bus_effect(m, c)


func _nuovo_giocatore(bus: StringName) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


## Gli effetti dell’introduzione usano la stessa coda e gli stessi bus della partita.
## Se un suono arriva tardi si salta il suo attacco, senza bloccare il menu.
func prepara_titolo(eventi: Array) -> void:
	if not effetti_accesi:
		return
	for evento in eventi:
		var nome: String = evento[1]
		if not _cache.has(nome) and nome != _lettura and not _da_preparare.has(nome):
			_da_preparare.append(nome)


func effetto_titolo(nome: String, volume: float) -> void:
	if effetti_accesi and scena == "home" and _cache.has(nome):
		suona(nome, BUS_PUBBLICO if nome.begins_with("pubblico_") else BUS_EFFETTI, volume)


## Avvia una sola lettura per volta prima della partita, senza far partire
## alcun suono. La scena e la sequenza casuale dell'audio restano invariate.
func prepara_partita() -> void:
	_da_preparare.clear()
	if musica_accesa:
		_da_preparare.append("musica_partita")
	if effetti_accesi:
		_da_preparare.append_array(["sfx_pull", "sfx_presa", "sfx_blocco", "sfx_meta", "sfx_fischio"])
		# i suoni che altrimenti si leggerebbero dal disco nel mezzo del primo punto: lanci, tuffi, tocchi, tempismo e i battimani del pubblico
		_da_preparare.append_array(["sfx_lancio_basso_0", "sfx_lancio_basso_1", "sfx_lancio_basso_2", "sfx_lancio_basso_3",
				"sfx_lancio_alto_0", "sfx_lancio_alto_1", "sfx_lancio_alto_2", "sfx_lancio_alto_3", "sfx_tuffo", "sfx_schiaffo", "sfx_caduta",
				"sfx_tick_1", "sfx_tick_2", "sfx_tempismo_verde", "sfx_tempismo_giallo", "sfx_tempismo_rosso", "pubblico_battimani_a", "pubblico_battimani_b"])


func _raccogli() -> void:
	var st: AudioStream = ResourceLoader.load_threaded_get(CARTELLA + _lettura + ".ogg") as AudioStream
	if st != null:
		_cache[_lettura] = st
	_lettura = ""


func _prepara_audio() -> void:
	if _lettura != "":
		if ResourceLoader.load_threaded_get_status(CARTELLA + _lettura + ".ogg") == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		_raccogli()
	while not _da_preparare.is_empty():
		var nome: String = _da_preparare.pop_front()
		if not _cache.has(nome) and ResourceLoader.load_threaded_request(CARTELLA + nome + ".ogg", "AudioStream") == OK:
			_lettura = nome
			break


func _exit_tree() -> void:
	if _lettura != "":
		_raccogli()


func _stream(nome: String) -> AudioStream:
	if _lettura != "" and _lettura == nome:
		_raccogli()
	var s: Variant = _cache.get(nome)
	if s != null:
		return s
	var percorso: String = CARTELLA + nome + ".ogg"
	if not ResourceLoader.exists(percorso):
		return null
	var st: AudioStream = load(percorso)
	_cache[nome] = st
	return st


## Accende o spegne i bus come AUD.levels: musica, effetti e pubblico (che scala con lo stadio pieno o vuoto).
func _livelli() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_MUSICA), not musica_accesa)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS_EFFETTI), not effetti_accesi)
	var bp: int = AudioServer.get_bus_index(BUS_PUBBLICO)
	AudioServer.set_bus_mute(bp, not effetti_accesi)
	AudioServer.set_bus_volume_db(bp, linear_to_db(maxf(0.001, presenza)))


func _ora() -> float:
	return Time.get_ticks_msec() / 1000.0


## Suona un file (uno dei giocatori del bus, a rotazione). volume_lineare: 1 = com'e' nel file.
func suona(nome: String, bus: StringName = BUS_EFFETTI, volume_lineare: float = 1.0) -> void:
	var st: AudioStream = _stream(nome)
	if st == null:
		return
	var lista: Array = _pool[bus]
	var p: AudioStreamPlayer = null
	for x in lista:
		if not (x as AudioStreamPlayer).playing:
			p = x
			break
	if p == null:   # tutti occupati: si riusa il piu' vecchio
		_ultimo[bus] = (int(_ultimo[bus]) + 1) % lista.size()
		p = lista[_ultimo[bus]]
	p.stream = st
	p.volume_db = linear_to_db(maxf(0.001, volume_lineare))
	p.play()


func _versione() -> String:
	return "a" if _caso.randf() < 0.5 else "b"


func _gioia(potenza: float) -> void:
	suona(ScelteAudio.pubblico("gioia", potenza, _versione()), BUS_PUBBLICO)


func _delusione(potenza: float) -> void:
	suona(ScelteAudio.pubblico("delusione", potenza, _versione()), BUS_PUBBLICO)


func _applauso(potenza: float) -> void:
	suona(ScelteAudio.pubblico("applauso", potenza, _versione()), BUS_PUBBLICO)


func _evento_tifo(tipo: String, mia: bool) -> void:
	var nome: String = ScelteAudio.evento_tifo(tipo, mia, livello_tifo)
	if nome == "" or not manifest["file"].has(nome):
		return
	suona(nome, BUS_PUBBLICO)
	var zitto: Array = manifest["tifo_zitto"].get("meta_mia" if mia else "meta_loro", [])
	if tipo == "goal" and livello_tifo < zitto.size():   # durante la festa della curva il giro tace
		_zitto_fino = _ora() + float(zitto[livello_tifo])


## PWA: AUD.sfx(type, a, b). Il gancio HOOKS.sfx del motore (GanciPartita.sfx).
func sfx(tipo: String, a: Variant = null, b: Variant = null) -> void:
	if not effetti_accesi:
		return
	if tipo == "ui":
		suona("sfx_ui")
		return
	if scena != "match":
		return
	var lv: int = livello_tifo
	var piccolo: bool = lv < 2
	if tipo == "goal":
		if a != null and int(a) == 0:
			suona("sfx_meta")
			_gioia(0.3 + lv * 0.12)
		else:
			suona("sfx_fischio")
			if not piccolo:
				_delusione(0.25 + lv * 0.1)
		if not piccolo:
			_evento_tifo("goal", a != null and int(a) == 0)
	elif tipo == "catch" or tipo == "block":
		var risalto: bool = b == "salto" or b == "tuffo"
		if not piccolo or risalto:
			suona(ScelteAudio.effetto(tipo), BUS_EFFETTI, float(a) if (tipo == "catch" and a != null) else 1.0)
		if risalto or (not piccolo and (tipo == "block" or (a != null and float(a) >= 1.0))):
			if not piccolo:
				_evento_tifo(tipo, true)
			_applauso(0.16 + lv * 0.08)
	elif tipo == "turn" or tipo == "crowd":
		var ora: float = _ora()
		if piccolo or ora - _ultimo_sfx < 2.0:
			return
		_ultimo_sfx = ora
		var mia: bool = tipo == "crowd" or (a != null and int(a) == 0)
		_evento_tifo(tipo, mia)
		if mia:
			_gioia((float(a) if (a != null and float(a) != 0.0) else 0.5) if tipo == "crowd" else 0.25)
		else:
			_delusione(0.28)
	else:
		var nome: String = ScelteAudio.effetto(tipo, a, b)
		if nome != "" and (not piccolo or not ScelteAudio.MUTI_IN_PICCOLO.has(tipo)):
			suona(nome)


## PWA: AUD.sync(name). Cambia la scena musicale: «home», «match» o «none»; con la partita il livello dello stadio (0-5) e quanto e' pieno (0-1).
func sincronizza(nome: String, lv: int = 0, riempimento: float = 1.0) -> void:
	livello_tifo = lv if nome == "match" else 0
	var presenza_nuova: float = (0.3 + 0.7 * riempimento) if nome == "match" else 1.0
	if presenza_nuova != presenza:
		presenza = presenza_nuova
		_livelli()
	# La preparazione dei suoni (prepara_partita) continua anche a partita cominciata: svuotarla qui lasciava gli ultimi suoni da leggere dal disco a meta' punto.
	if nome == scena:
		_aggiorna_giro()
		return
	_ferma_scena(0.8 if nome == "none" else 0.0)
	scena = nome
	_battute = -1
	_giri = 0
	_pos_prima = 0.0
	if nome == "home" or nome == "match":
		var st: AudioStream = _stream("musica_home" if nome == "home" else "musica_partita")
		if st != null:
			(st as AudioStreamOggVorbis).loop = true
			_musica.stream = st
			_musica.volume_db = -60.0
			_musica.play()
			if _tween_musica != null:
				_tween_musica.kill()
			_tween_musica = create_tween()
			_tween_musica.tween_property(_musica, "volume_db", 0.0, 1.2)   # dissolvenza in entrata di 1,2 s (AUD: start)
	_pubblico_attivo = effetti_accesi and nome == "match"
	if _pubblico_attivo:
		var t: float = _ora()
		_prossimo_battimani = t + _caso.randf_range(4.0, 9.0)
		_prossima_ambiente = t + _caso.randf_range(8.0, 16.0)
	_aggiorna_giro()


func _ferma_scena(dissolvenza: float) -> void:
	if _tween_musica != null:
		_tween_musica.kill()
	if _musica.playing:
		if dissolvenza > 0.0:   # uscita dalla partita: la musica sfuma in 0,8 s (AUD: stop); se parte un'altra scena si ferma subito
			var tw: Tween = create_tween()
			tw.tween_property(_musica, "volume_db", -60.0, dissolvenza)
			tw.parallel().tween_property(_giro, "volume_db", -60.0, dissolvenza)   # anche il coro sfuma insieme alla musica, invece di tagliarsi di colpo
			tw.tween_callback(func() -> void:
				if scena == "none":
					_musica.stop()
					_giro.stop())
			_tween_musica = tw
			_pubblico_attivo = false
			return
		_musica.stop()
	_giro.stop()
	_pubblico_attivo = false


## Il giro del tifo parte con la musica (o cambia con il livello dello stadio); sotto il livello 2 non c'e'.
func _aggiorna_giro() -> void:
	if scena != "match" or not effetti_accesi or livello_tifo < 2 or not _pubblico_attivo:
		var sfuma: bool = scena == "none" and _giro.playing and _tween_musica != null and _tween_musica.is_running()
		if not sfuma:   # all'uscita dalla partita il coro sfuma con la musica: lo ferma la dissolvenza
			_giro.stop()
		return
	var nome: String = "tifo_giro_%d" % livello_tifo
	var st: AudioStream = _stream(nome)
	if st == null:
		_giro.stop()
		return
	if _giro.stream == st and _giro.playing:
		return
	(st as AudioStreamOggVorbis).loop = true
	_giro.stream = st
	_giro.volume_db = 0.0
	_giro.play(_musica.get_playback_position() if _musica.playing else 0.0)   # a tempo con la musica della partita


## PWA: AUD.festa(). La canzoncina della festa del titolo, sempre dall'inizio: la musica sul suo bus, il boato e i «Ehi!» su quello del pubblico.
## Il file ha l'attacco (rullo e colpo pieno) e poi il giro, che si ripete da `inizio_giro`.
func festa(donne: bool) -> void:
	_ferma_scena(0.0)
	scena = "festa"
	livello_tifo = 0
	_festa_giri = 0
	_festa_prima = 0.0
	if presenza != 1.0:
		presenza = 1.0
		_livelli()
	var giro: float = float(manifest.get("festa", {}).get("inizio_giro", 0.0))
	for v in [[_musica, "musica_festa"], [_giro, "festa_pubblico_donne" if donne else "festa_pubblico"]]:
		var st: AudioStream = _stream(v[1])
		if st == null:
			continue
		(st as AudioStreamOggVorbis).loop = true
		(st as AudioStreamOggVorbis).loop_offset = giro
		var player: AudioStreamPlayer = v[0]
		player.stream = st
		player.volume_db = 0.0
		player.play()


## PWA: AUD.festaT(). Secondi dall'inizio della canzoncina, come li sente chi gioca; -1 senza musica (la festa segue allora il suo orologio).
func festa_t() -> float:
	if scena != "festa" or not musica_accesa or not _musica.playing:
		return -1.0
	var pos: float = _musica.get_playback_position()
	if pos <= 0.0:
		return -1.0
	var dati: Dictionary = manifest.get("festa", {})
	if pos < _festa_prima - 1.0:
		_festa_giri += 1   # il giro e' ricominciato: il tempo della festa va avanti
	_festa_prima = pos
	var t: float = pos + _festa_giri * float(dati.get("giro", 0.0)) + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	return maxf(0.0, t - float(dati.get("margine", 0.0)))


## PWA: AUD.setOn: musica accesa o spenta (la musica continua a scorrere in silenzio: il tifo resta a tempo).
func imposta_musica(acceso: bool) -> void:
	musica_accesa = acceso
	_livelli()


## PWA: AUD.setFx: effetti e pubblico accesi o spenti.
func imposta_effetti(acceso: bool) -> void:
	effetti_accesi = acceso
	_pubblico_attivo = acceso and scena == "match"
	if acceso:
		var t: float = _ora()
		_prossimo_battimani = t + _caso.randf_range(4.0, 9.0)
		_prossima_ambiente = t + _caso.randf_range(8.0, 16.0)
	_livelli()
	_aggiorna_giro()


func _process(_dt: float) -> void:
	if _lettura != "" or not _da_preparare.is_empty():
		_prepara_audio()
	if not _pubblico_attivo or livello_tifo < 2 or not effetti_accesi:
		return
	var ora: float = _ora()
	var ritmo: float = float(manifest["tifo_periodico"]["ritmo"][livello_tifo]) if livello_tifo < manifest["tifo_periodico"]["ritmo"].size() else 1.0
	if ora >= _prossimo_battimani:   # battimani ritmati ogni 10-18 s (chant)
		suona("pubblico_battimani_" + _versione(), BUS_PUBBLICO)
		_prossimo_battimani = ora + _caso.randf_range(10.0, 18.0) / ritmo
	if ora >= _prossima_ambiente:   # ogni tanto, piano: qualcuno applaude o suona la trombetta in curva
		if _caso.randf() < 0.6:
			_applauso(_caso.randf_range(0.12, 0.22))
		else:
			suona("pubblico_tromba_lunga_" + _versione(), BUS_PUBBLICO)
		_prossima_ambiente = ora + _caso.randf_range(18.0, 35.0) / ritmo
	# il giro tace durante la festa della curva
	_giro.volume_db = -60.0 if ora < _zitto_fino else 0.0
	_applausi_periodici()


## Un applauso ogni app battute (TIFO_LV.app): le battute si contano dalla posizione della musica.
func _applausi_periodici() -> void:
	if not _musica.playing:
		return
	var len: float = float(manifest["giro"]["partita"]["len"])
	var pos: float = _musica.get_playback_position()
	if pos < _pos_prima - len * 0.5:
		_giri += 1
	_pos_prima = pos
	var n: int = _giri * 8 + int(pos / (len / 8.0))
	if n == _battute:
		return
	_battute = n
	var app: Array = manifest["tifo_periodico"]["app"]
	if livello_tifo < app.size() and int(app[livello_tifo]) > 0 and n % int(app[livello_tifo]) == int(app[livello_tifo]) - 2:
		suona("tifo_applauso_%d" % livello_tifo, BUS_PUBBLICO)


## Fine della partita o uscita dalla scena: la musica e il pubblico si fermano.
func ferma() -> void:
	sincronizza("none")


func _notification(what: int) -> void:
	if what == NOTIFICATION_OS_MEMORY_WARNING:
		_da_preparare.clear()
		_cache.clear()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_da_preparare.clear()   # app in secondo piano: la musica si ferma subito (AUD.hold)
		AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), true)
	elif (what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN) and AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Master")):
		# iOS non manda RESUMED se l'app ha gia' ripreso il fuoco (per esempio alla fine di una telefonata): senza FOCUS_IN il gioco resterebbe muto fino al riavvio
		AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), false)
		if _pubblico_attivo:   # dopo la pausa i tempi del pubblico sono tutti scaduti: battimani e ambiente non partono insieme, si riprogrammano
			var t: float = _ora()
			_prossimo_battimani = t + _caso.randf_range(4.0, 9.0)
			_prossima_ambiente = t + _caso.randf_range(8.0, 16.0)
