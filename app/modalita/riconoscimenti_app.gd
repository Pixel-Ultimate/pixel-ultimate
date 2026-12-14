class_name RiconoscimentiApp
extends RefCounted
## I ganci dei Riconoscimenti nell'app: la carriera (titoli e podio EUCF) e le stagioni di Sfide online scrivono nel registro del dispositivo.


static func ora() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


## PWA: ricGive(comp). La difficolta' e' quella della carriera (la piu' bassa giocata nella stagione, vedi difficolta()); con un badge nuovo arriva la notizia.
static func carriera(sv: StatoCarriera, comp: String) -> bool:
	if sv == null:
		return false
	var d: String = difficolta(sv)
	if d == Forza.DYN:
		return false   # per ora la Dinamica non da' riconoscimenti (docs/PROPOSTA-DIFFICOLTA-DINAMICA.md)
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	if not Riconoscimenti.dai(registro, comp, d, sv.team, sv.season, ora()):
		return false
	Riconoscimenti.completa_podio_e_difficolta(registro)
	RegistroRiconoscimenti.salva(registro)
	Notizie.news(sv, "Nuovo riconoscimento: %s · %s. Lo trovi nel menu iniziale." % [Riconoscimenti.def(comp)["name"], Forza.CAR_DIFF[d]["name"]])
	return true


## La difficolta' che vale per i Riconoscimenti: quella di adesso o, se nella stagione se n'e' giocata una piu' bassa, quella (CarrieraApp.cambia_difficolta).
## La Dinamica (Forza.DYN) conta come la piu' bassa di tutte: una stagione in cui l'hai usata non da' riconoscimenti.
static func difficolta(sv: StatoCarriera) -> String:
	var k: String = _chiave(sv.d.get("diff"))
	var minima: Variant = sv.d.get("diffMin")
	if minima is Dictionary and int((minima as Dictionary).get("s", 0)) == sv.season:
		k = piu_bassa(k, _chiave((minima as Dictionary).get("k")))
	return k


static func piu_bassa(a: String, b: String) -> String:
	if a == Forza.DYN or b == Forza.DYN:
		return Forza.DYN
	return a if Riconoscimenti.DIFFICOLTA.find(a) <= Riconoscimenti.DIFFICOLTA.find(b) else b


static func _chiave(v: Variant) -> String:
	return str(v) if v is String and (Riconoscimenti.DIFFICOLTA.has(v) or v == Forza.DYN) else "easy"


## PWA: ricUtGive(pos,season,name).
static func mese(pos: int, stagione: String, nome: Variant) -> bool:
	var registro: Dictionary = RegistroRiconoscimenti.carica()
	if not Riconoscimenti.dai_mese(registro, pos, stagione, str(nome), ora()):
		return false
	RegistroRiconoscimenti.salva(registro)
	return true
