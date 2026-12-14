extends Collaudo
## Le statistiche anonime d'uso: i contatori si accumulano nel file, partono a +100 al massimo e una volta al minuto, con accesso tecnico separato, restano se manca la rete o il server rifiuta,
## si cancellano e smettono quando le spegni, la difesa e le scene laterali contano una volta al giorno, l'avviso si mostra una volta sola. Database finto: niente rete vera.

const GIORNO: int = 1794312000000   # 2026-11-10 12:00 UTC


func area() -> String:
	return "app"


func _crea(db: DbFinto, ora: Dictionary) -> StatisticheAnonime:
	var s: StatisticheAnonime = StatisticheAnonime.new()
	s.fb.trasporto = db
	s.fb.ora = func() -> int: return int(ora["ms"])
	s.cartella = "user://prova_stat/"
	Salvataggi.elimina(s.cartella + "stat_accesso.json")
	s.impostazioni = ImpFinta.new()
	s.imposta(true)
	Salvataggi.elimina(s.cartella + "statistiche.json")
	return s


func _ultimo_patch(db: DbFinto) -> Dictionary:
	for i in range(db.richieste.size() - 1, -1, -1):
		if db.richieste[i]["metodo"] == "PATCH":
			return db.richieste[i]
	return {}


func test_conteggio_e_invio() -> void:
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": GIORNO}
	var s: StatisticheAnonime = _crea(db, t)
	db.rete = false
	s.conta("carriera", false, 1, false)
	s.conta("carriera", true)
	s.conta("carriera", false, 1, false)
	var att: Dictionary = s.in_attesa()["2026-11-10"]
	uguale("senza rete i contatori restano nel file: due giocate, una simulata", [2, 1], [att["carriera"], att["xcarriera"]])
	ok("la difesa e le scene laterali contano una volta al giorno", att["dmanual"] == 1 and att["nolato"] == 1 and not att.has("dauto"), str(att))
	s.conta("pippo")
	ok("una modalita' che non esiste non conta", not s.in_attesa()["2026-11-10"].has("pippo"))
	db.rete = true
	t["ms"] += 61000
	await s.invia()
	var p: Dictionary = _ultimo_patch(db)
	ok("accesso tecnico e contatori nella stessa scrittura", p["url"].contains("/ut.json?auth=") and p["corpo"].contains("statRate/"), str(p.get("url")))
	var corpo: Dictionary = JSON.parse_string(p["corpo"])
	ok("ogni contatore e' un incremento del server", corpo["stats/2026-11-10/carriera"][".sv"]["increment"] == 2.0 and corpo["stats/2026-11-10/xcarriera"][".sv"]["increment"] == 1.0 and corpo["stats/2026-11-10/dmanual"][".sv"]["increment"] == 1.0, p["corpo"])
	ok("inviato, il file e' vuoto", s.in_attesa().is_empty())
	# non piu' di una volta al minuto
	s.conta("torneo")
	var n_richieste: int = db.richieste.size()
	await s.invia()
	uguale("un secondo invio nello stesso minuto non parte", n_richieste, db.richieste.size())
	ok("il contatore resta in attesa", s.in_attesa()["2026-11-10"]["torneo"] == 1)
	# non piu' di 100 per volta
	for i in 105:
		s.conta("veloce")
	await s.invia(true)
	var c2: Dictionary = JSON.parse_string(_ultimo_patch(db)["corpo"])
	ok("al massimo +100 per scrittura: il resto aspetta", c2["stats/2026-11-10/veloce"][".sv"]["increment"] == 100.0 and s.in_attesa()["2026-11-10"]["veloce"] == 5, str(s.in_attesa()))
	# un invio fallito non perde niente
	var s2: StatisticheAnonime = _crea(db, t)
	db.rifiuta = ["ut"]
	s2.conta("utteam")
	db.richieste.clear()
	await s2.invia(true)
	ok("se il server rifiuta, restano i contatori e per la sessione si smette", s2.in_attesa()["2026-11-10"]["utteam"] == 1)
	db.rifiuta = []
	var n3: int = db.richieste.size()
	await s2.invia(true)
	uguale("dopo un rifiuto non si riprova nella stessa sessione", n3, db.richieste.size())
	s.impostazioni.free()
	s2.impostazioni.free()
	Salvataggi.elimina(s.cartella + "statistiche.json")


func test_spegnere_e_avviso() -> void:
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": GIORNO}
	var s: StatisticheAnonime = _crea(db, t)
	s.impostazioni.imposta("stat_scelta", false)
	s.apertura()
	s.conta("veloce")
	ok("prima della scelta niente raccolta, l’avviso interrotto ritorna", s.avviso_da_mostrare() and s.avviso_da_mostrare() and db.richieste.is_empty() and s.in_attesa().is_empty())
	s.imposta(true)
	ok("dopo la scelta l’avviso non ritorna", not s.avviso_da_mostrare())
	db.rete = false
	s.apertura()
	s.apertura()
	uguale("l'apertura conta una volta al giorno", 1, s.in_attesa()["2026-11-10"]["apre"])
	s.conta("veloce")
	s.imposta(false)
	ok("spegnendo si cancella quello che non era ancora partito", s.in_attesa().is_empty() and not s.attive())
	s.conta("veloce")
	s.apertura()
	ok("da spente non si conta piu' niente", s.in_attesa().is_empty())
	s.imposta(true)
	s.conta("veloce")
	ok("riaccese, si conta di nuovo", s.in_attesa()["2026-11-10"]["veloce"] == 1)
	s.impostazioni.free()
	Salvataggi.elimina(s.cartella + "statistiche.json")


func test_revoca_offline() -> void:
	var db := DbFinto.new()
	var s := _crea(db, {"ms": GIORNO})
	Salvataggi.elimina(s.cartella + "stat_accesso.json")
	await s.apertura()
	var id := s.fb.uid
	db.rete = false
	s.imposta(false)
	ok("revoca in attesa offline", not id.is_empty() and not db.radice.has("deletionRequests"))
	db.rete = true
	await s.apertura()
	ok("revoca del solo accesso tecnico", db.radice.get("deletionRequests", {}).has(id) and s.fb.uid.is_empty())
	s.impostazioni.free()
