extends Collaudo
## Il filtro dei nomi della classifica online (FiltroNomi, solo app): lascia passare i nomi onesti, anche quelli strani, e ferma offese, nomi riservati e contatti.


func area() -> String:
	return "app"


func test_nomi_onesti_passano() -> void:
	for nome in ["Fulmini Roma", "Team 7", "Dragons", "Aquile 2026", "Cazzaniga FC", "Mas Hit", "Bassotti", "Scunthorpe United", "Les Étoiles", "Müller Stars", "Culoz Rangers", "PD Warriors", "Claude", "Pixel", "Isis", "Duce Staley", "Hot Dog"]:
		var m: String = FiltroNomi.motivo(nome)
		ok("passa: %s" % nome, m == "", m)


func test_offese_fermate() -> void:
	for nome in ["Vaffanculo", "stronzi uniti", "C4zz0 Team", "fuuuck you", "$h1t", "Bitch Squad", "Nazi Boys", "Scheiße", "Arschloch FC", "Putain", "Heil Team", "fanculo"]:
		uguale("fermato: %s" % nome, FiltroNomi.MOTIVO_OFFENSIVO, FiltroNomi.motivo(nome))


func test_nomi_riservati() -> void:
	for nome in ["Admin", "Moderatore", "Pixel Ultimate", "PixelUltimate", "Staff Ufficiale", "P1x3l Ultimate"]:
		uguale("riservato: %s" % nome, FiltroNomi.MOTIVO_RISERVATO, FiltroNomi.motivo(nome))
	ok("«Admiral» non e' «admin»", FiltroNomi.motivo("Admiral") == "")


func test_indirizzi_e_contatti() -> void:
	for nome in ["www.sito.it", "ciao@posta", "http://x", "chiamami 3331234567", "squadra.com"]:
		uguale("contatto fermato: %s" % nome, FiltroNomi.MOTIVO_CONTATTO, FiltroNomi.motivo(nome))
	ok("poche cifre vanno bene", FiltroNomi.motivo("Squadra 12") == "")
