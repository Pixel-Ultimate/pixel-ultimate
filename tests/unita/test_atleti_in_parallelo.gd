extends Collaudo
## La memoria riusa le pose identiche. Il disegno della partita usa i pixel del fotogramma corrente, anche quando il disco è in mano o ci sono le scie.


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


class Chi:
	extends RefCounted
	var t: int = 0
	var look: Dictionary = {}


func test_riusa_solo_le_pose_identiche() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var kits: Array = Stadio.UNI_BASE
	var chi: Chi = Chi.new()
	par.prepara([[1, "up", 0.31, 5.0, 38.6, false, chi], [1, "up", 0.31, 9.0, 38.6, false, chi]], kits)
	uguale("la posa ferma riusa i pixel anche in due istanti diversi", 1, par._memoria.size())
	par.prepara([[1, "run", 0.0, 0.03, 38.6, false, chi], [1, "run", 0.0, 0.06, 38.6, false, chi]], kits)
	uguale("la corsa conserva due pose vicine senza arrotondarle", 3, par._memoria.size())


func test_corpo_e_scia_del_fotogramma_corrente() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var kits: Array = Stadio.UNI_BASE
	var chi: Chi = Chi.new()
	var at: Atleta = Atleta.new()
	var atteso: RegistratorePittore = RegistratorePittore.new()
	var ottenuto: RegistratorePittore = RegistratorePittore.new()
	for i in 12:
		var t: float = i / 60.0 + 0.2
		var corpo: Dictionary = Atleta.dive_mo(t, 0.0, 80.0, t * 11.0)
		var scia: Dictionary = Atleta.dive_mo(t - 0.045, 0.0, 80.0, t * 11.0)
		par.prepara([[1, corpo["pose"], corpo["rot"], t, 38.6, false, chi], [1, scia["pose"], scia["rot"], t, 38.6, true, chi]], kits)
		for ghost in [false, true]:
			var v: Dictionary = scia if ghost else corpo
			at.disegna(atteso, kits, v["dx"], 150.0, v["hip"], 1, v["pose"], v["rot"], t, 38.6, 1.0, ghost, chi)
			par.disegna(at, ottenuto, kits, v["dx"], 150.0, v["hip"], 1, v["pose"], v["rot"], t, 38.6, 1.0, ghost, chi)
	ok("corpo e scia coincidono con il disegno diretto per ogni fotogramma del tuffo", ottenuto.chiamate == atteso.chiamate)


func test_texture_distinte_riusate_al_fotogramma_successivo() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var a: Image = Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	var b: Image = Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	var corpo: ImageTexture = par._carica(a)
	var scia: ImageTexture = par._carica(b)
	ok("corpo e scia hanno texture distinte", corpo != scia)
	par.prepara([], Stadio.UNI_BASE)
	ok("il fotogramma successivo riusa le due texture", par._carica(b) == corpo and par._carica(a) == scia)
	ok("le due immagini seguono il fotogramma corrente", par._immagini == [b, a])


func test_memoria_piena_conserva_le_pose_recenti() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var kits: Array = Stadio.UNI_BASE
	var chi: Chi = Chi.new()
	var esistente: Array = [1, "up", 0.31, 5.0, 38.6, false, chi]
	var k: int = AtletiInParallelo.chiave(kits, 1, "up", 0.31, 5.0, 38.6, false, chi)
	par.prepara([esistente], kits)
	var immagine: Image = par._memoria[k]["img"]
	for i in range(1, AtletiInParallelo.MAX_MEMORIA):
		par._memoria[-i] = {}
	par.prepara([esistente, [1, "run", 0.0, 0.06, 38.6, false, chi]], kits)
	uguale("la cache resta entro il limite", AtletiInParallelo.MAX_MEMORIA, par._memoria.size())
	ok("la posa appena richiesta conserva la stessa immagine", par._memoria.get(k, {}).get("img") == immagine)
	ok("si elimina solo la posa meno recente", not par._memoria.has(-1) and par._memoria.has(-2))


func test_cicli_sul_telefono() -> void:
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var kits: Array = Stadio.UNI_BASE.duplicate(true)
	var chi: Chi = Chi.new()
	var picco: int = 0
	var nuove: int = 0
	for i in 80:
		var t: float = i * 0.05
		var richieste: Array = [[1, "run", 0.0, t * 11.0, 38.6, false, chi], [-1, "ready", 0.0, t, 38.6, false, chi]]
		par.prepara(richieste, kits, true, t < 0.8)
		if t < 0.8:
			picco = maxi(picco, par._lavoro.size())
		else:
			nuove += par._lavoro.size()
	uguale("al massimo una posa per atleta a ogni fotogramma iniziale", 2, picco)
	uguale("due cicli completi", AtletiInParallelo.FASI * 2, par._memoria.size())
	uguale("anche con passi di 50 ms la mira riusa i due cicli", 0, nuove)
	var pronte: bool = true
	for voce: Dictionary in par._memoria.values():
		pronte = pronte and voce.get("tex") is ImageTexture
	ok("le texture sono già caricate", pronte)
	kits[0]["oro"] = true
	kits[0]["lp"] = 0.25
	var lampo: Array = [1, "run", 0.0, 0.03, 38.6, false, chi]
	par.prepara([lampo], kits, true, true)
	uguale("la divisa con riflesso conserva la fase esatta", 0.03, lampo[3])
	uguale("il cambio di maglia ricalcola l'immagine", 1, par._lavoro.size())


func test_ombra_costume_pirata_identica_e_parallela() -> void:
	for tinta: String in Dati.generazione()["pelle"]:
		var attesa: Array = Atleta.rgb(Pittore.shade(tinta, -0.16))
		uguale("ombra pelle identica per %s" % tinta, attesa, Atleta._ombra_pelle(tinta))
	var par: AtletiInParallelo = AtletiInParallelo.new()
	var kits: Array = Stadio.UNI_BASE.duplicate(true)
	kits[0]["skin"] = "pirata"
	var chi: Chi = Chi.new()
	chi.look = {"skin": "#f0c9a4", "hair": "#3a2616", "style": 0}
	var at: Atleta = Atleta.new()
	var atteso: RegistratorePittore = RegistratorePittore.new()
	var ottenuto: RegistratorePittore = RegistratorePittore.new()
	par.prepara([[1, "up", 0.31, 5.0, 38.6, false, chi]], kits)
	at.disegna(atteso, kits, 300.0, 150.0, 0.52, 1, "up", 0.31, 5.0, 38.6, 1.0, false, chi)
	par.disegna(at, ottenuto, kits, 300.0, 150.0, 0.52, 1, "up", 0.31, 5.0, 38.6, 1.0, false, chi)
	ok("il costume pirata in parallelo coincide pixel per pixel con il disegno diretto", ottenuto.chiamate == atteso.chiamate)
