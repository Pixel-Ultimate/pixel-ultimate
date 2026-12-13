class_name EsitoPartita
extends RefCounted
## La sessione decide il risultato una volta sola. Il riepilogo aspetta l'esultanza
## e la conferma delle scritture, che possono essere ritentate senza rigiocare il turno.

var abbandonata: bool = false
var _partita: PartitaApp
var _da_salvare: Array[Callable] = []
var _riepilogo: bool = false


func collega(partita: PartitaApp) -> void:
	_partita = partita
	if partita.carriera:
		partita.sessione.alla_fine = _chiudi_carriera
	if partita.alle == null and not PartitaApp.misura:
		partita.sessione.a_risultato = _registra
	partita.sessione.a_over = _mostra_fine
	partita.pannelli.abbandono_confermato.connect(_abbandona)


func salvato() -> bool:
	return _da_salvare.is_empty()


func _chiudi_carriera() -> void:
	PartitaCarriera.chiudi(CarrieraApp.sv, CarrieraApp.ctx, _partita.sim)
	var g: StatoPartita = _partita.sim.g
	if not g.forfeit:
		CarrieraApp.stampa = ConferenzaStampa.contesto(CarrieraApp.sv, g.score[0] > g.score[1], int(g.score[0]), int(g.score[1]), str(g.opp_name))


func _registra() -> void:
	var g: StatoPartita = _partita.sim.g
	var vinta: bool = g.score[0] > g.score[1]
	if _partita.online:
		g.finish["msg"] = UtApp.online.registra(UtApp.ut, vinta, int(g.score[0]))
		if UtApp.online.errore_salvataggio != OK:
			_da_salvare.append(UtApp.online.salva_risultato.bind(UtApp.ut))
		else:
			UtApp.online.invia_in_sospeso()
		return
	if _partita.ut:
		g.finish["msg"] = UltimateTeam.record(UtApp.ut, vinta)
		_da_salvare.append(ArchivioUt.salva.bind(UtApp.ut, true))
	elif _partita.torneo:
		var rng: Rng = Rng.new(int(Time.get_unix_time_from_system()) & 0x7FFFFFFF)
		g.finish["msg"] = Torneo.registra(rng, vinta, int(g.score[0]), int(g.score[1]), false)
		_da_salvare.append(Torneo.salva)
	if not _partita.ut and not g.forfeit:
		_da_salvare.append(ArchivioUt.gemme_partita.bind(vinta))
	if _partita.carriera and CarrieraApp.errore_salvataggio != OK:
		_da_salvare.push_front(CarrieraApp.salva)
		return
	_salva()


## Prima il turno, poi le gemme. Se una scrittura fallisce si riparte da quella.
func _salva(invia: bool = true) -> void:
	while not _da_salvare.is_empty():
		if _da_salvare[0].call() != OK:
			return
		_da_salvare.pop_front()
	if invia and _partita.online:
		UtApp.online.invia_in_sospeso()


## Ultima occasione se il dispositivo è tornato scrivibile. La rete può aspettare il rientro.
func proteggi_uscita() -> void:
	if not salvato():
		_salva(false)
	elif not abbandonata:
		_partita.sessione.registra_se_decisa()


func _mostra_fine() -> void:
	if _riepilogo:
		return
	if not abbandonata:
		_partita.sessione.registra_se_decisa()
	if not salvato():
		_partita.pannelli.errore_salvataggio(_ritenta)
		return
	_riepilogo = true
	if abbandonata:
		var testo: String = UtApp.online.msg if _partita.online else "Il risultato non è stato registrato."
		_partita.pannelli.avviso("Partita abbandonata", testo, "Continua", _partita._esci)
		_partita._esci()
	else:
		_partita.pannelli.apri_fine()


func _ritenta() -> void:
	_salva()
	_mostra_fine()


## Il motore resta in pausa: annullare il rientro non riapre una sfida già persa.
func _abbandona() -> void:
	if abbandonata or _partita.sim.g.recorded:
		return
	abbandonata = true
	_partita._ferma_primi()
	if _partita.online:
		if UtApp.online.regola_partita_lasciata(true) != OK:
			_da_salvare.append(UtApp.online.salva_profilo)
		else:
			UtApp.online.invia_in_sospeso()
	elif _partita.carriera:
		CarrieraApp.sv.d["susp"] = null
		_da_salvare.append(CarrieraApp.salva)
		_salva()
	_mostra_fine()
