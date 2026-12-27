extends Collaudo
## Real player online con un database finto (nessuna rete vera): scelta del nome e accesso anonimo, caricamento della squadra, ricerca dell'avversario con punti vicini, partita registrata (punti Elo, gettoni,
## traguardi), risultato in coda senza rete e rinviato al ritorno della connessione, stagioni mensili (punti che ripartono, riga della classifica, badge), database senza le regole delle stagioni,
## classifica, Superpoteri con un profilo e una radice a parte. Il database vero non si tocca mai dai test.

const NOV_10: int = 1794312000000   # 2026-11-10 12:00 UTC
const DIC_02: int = 1796212800000   # 2026-12-02 12:00 UTC


func area() -> String:
	return "app"


func livello() -> String:
	return "pr"


func _squadra(seme: int) -> Dictionary:
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	var rng: Rng = Rng.new(seme)
	for pk in [0, 1, 54, 6]:
		for c in UltimateTeam.make_pack(ut, int(pk), rng):
			ut["col"].append(c)
	UltimateTeam.auto(ut)
	return ut


func _servizio(db: DbFinto, cartella: String, ora: Dictionary, eroi: bool = false) -> UtOnline:
	var s: UtOnline = UtOnline.new()
	s.fb.trasporto = db
	s.fb.ora = func() -> int: return int(ora["ms"])
	s.cartella = cartella
	s.usa_profilo(eroi)
	return s


func _pulisci(cartelle: Array) -> void:
	for c in cartelle:
		for f in [KEY_P, UtOnline.KEY_EROI, UtOnline.KEY_OBIETTIVI]:
			Salvataggi.elimina(c + f + ".json")
	for t in [ArchivioUt.TIPO_COMPUTER, ArchivioUt.TIPO_REAL, ArchivioUt.TIPO_EROI, ArchivioUt.TIPO_COSMETICI, ArchivioUt.ESITO]:
		ArchivioUt.elimina(t)


const KEY_P: String = UtOnline.KEY_REAL


func test_giro_online() -> void:
	var cartelle: Array = ["user://prova_online_a/", "user://prova_online_b/"]
	ArchivioUt.cartella = "user://prova_online_ut/"
	_pulisci(cartelle)
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": NOV_10}
	var a: UtOnline = _servizio(db, cartelle[0], t)
	var b: UtOnline = _servizio(db, cartelle[1], t)
	var ut_a: Dictionary = _squadra(1)
	var ut_b: Dictionary = _squadra(2)
	ok("senza nome non c'e' un profilo", a.p.is_empty())
	# il nome: accesso anonimo, profilo, squadra caricata
	var r: Dictionary = await a.scegli_nome("Anna", ut_a)
	ok("il nome si sceglie e la squadra si carica", r["ok"] and r["pk"] != null, str(r.get("e")))
	var id_a: String = a.p["id"]
	var nodo: Dictionary = db.radice["ut"]["players"][id_a]
	ok("il nodo del giocatore ha nome, punti, forza e mese", nodo["n"] == "Anna" and int(nodo["p"]) == 1000 and int(nodo["pw"]) > 25 and nodo["s"] == "2026-11", str(nodo))
	ok("la squadra online ha 14 giocatori", (db.radice["ut"]["teams"][id_a]["m"] as Array).size() == 14)
	ok("la riga del mese e' scritta", db.radice["ut"]["seasons"]["2026-11"].has(id_a))
	ok("la stagione è indicizzata per giocatore", db.radice["ut"].get("seasonIndex", {}).get(id_a, {}).get("2026-11", false) == true)
	ok("il profilo e' salvato e si riapre", UtOnline.leggi_profilo(Salvataggi.leggi(UtOnline.KEY_REAL, cartelle[0] + UtOnline.KEY_REAL + ".json", 1)["contenuto"])["id"] == id_a)
	ok("il nome non si cambia: seconda scelta senza nuovo accesso", (await a.scegli_nome("Altro", ut_a))["ok"] and a.p["name"] == "Anna")
	var r_b: Dictionary = await b.scegli_nome("Bruno", ut_b)
	ok("anche il secondo giocatore e' dentro", r_b["ok"] and b.p["id"] != id_a)
	# la ricerca dell'avversario
	var rng: Rng = Rng.new(5)
	var f: Dictionary = await a.trova_avversario(func() -> bool: return true, rng)
	ok("l'avversario con punti vicini e' l'altro giocatore (mai se stessi)", f["ok"] and f["opp"] != null and f["opp"]["id"] == b.p["id"], str(f))
	var sq: Dictionary = await a.scarica_squadra(f["opp"])
	ok("la sua squadra si scarica ed e' di 14 giocatori", sq["ok"] and sq["ros"] != null and (sq["ros"] as Array).size() == 14)
	# solo app: segnalare e nascondere (docs/GOOGLE-PLAY.md)
	GiocatoriNascosti.percorso = "user://prova_nascosti_online.json"
	DirAccess.remove_absolute(GiocatoriNascosti.percorso)
	GiocatoriNascosti.ricarica()
	var seg: Dictionary = await a.segnala(b.p["id"], "Bruno", "o")
	var scritta: Dictionary = db.radice["ut"]["reports"][id_a][b.p["id"]]
	ok("la segnalazione e' scritta con nome, motivo e ora, a nome di chi segnala", seg["ok"] and not seg["gia"] and scritta["n"] == "Bruno" and scritta["r"] == "o" and scritta.has("at"), str(scritta))
	ok("non ci si segnala da soli, ne' con un motivo inventato, ne' un id strano", not (await a.segnala(id_a, "Anna", "o"))["ok"] and not (await a.segnala(b.p["id"], "Bruno", "x"))["ok"] and not (await a.segnala("../x", "Bruno", "o"))["ok"])
	db.rifiuta = ["ut/reports"]
	var doppia: Dictionary = await a.segnala(b.p["id"], "Bruno", "i")
	ok("una seconda segnalazione (rifiutata dal server) non e' un errore: «gia» segnalato", doppia["ok"] and doppia["gia"])
	db.rifiuta = []
	GiocatoriNascosti.nascondi(b.p["id"], "Bruno")
	var nascosto: Dictionary = await a.trova_avversario(func() -> bool: return true, rng)
	ok("chi hai nascosto non e' piu' scelto come avversario", nascosto["ok"] and nascosto["opp"] == null, str(nascosto))
	GiocatoriNascosti.mostra_tutti()
	var di_nuovo: Dictionary = await a.trova_avversario(func() -> bool: return true, rng)
	ok("mostrandoli di nuovo torna possibile", di_nuovo["ok"] and di_nuovo["opp"] != null)
	DirAccess.remove_absolute(GiocatoriNascosti.percorso)
	GiocatoriNascosti.percorso = GiocatoriNascosti.PERCORSO
	GiocatoriNascosti.ricarica()
	var da_solo: UtOnline = _servizio(db, "user://prova_online_c/", t)
	_pulisci(["user://prova_online_c/"])
	da_solo.p = da_solo.nuovo_profilo("nessuno", "Solo", "rt")
	db.radice["ut"]["players"].erase(b.p["id"])
	var vuoto: Dictionary = await a.trova_avversario(func() -> bool: return true, rng)
	ok("senza altri giocatori nessuno da sfidare", vuoto["ok"] and vuoto["opp"] == null)
	db.radice["ut"]["players"][b.p["id"]] = {"n": "Bruno", "p": 1000, "w": 0, "l": 0, "g": 0, "pw": 60, "u": NOV_10}
	# dieci vittorie e una sconfitta, poi l'invio
	var opp: Dictionary = f["opp"]
	var gettoni0: int = int(ut_a["coins"])
	for i in 11:
		a.segna_inizio(opp)
		var m: String = a.registra(ut_a, i != 5, 3)
		if i == 0:
			ok("il messaggio dice punti, gettoni e avversario", m.begins_with("Sfide online · vittoria contro Bruno (1000 punti): +16 punti, ora ne hai 1016. +40 gettoni"), m)
	ok("i gettoni salgono: 10 vittorie da 40 e una sconfitta da 15, piu' gli obiettivi", int(ut_a["coins"]) >= gettoni0 + 10 * 40 + 15, str(ut_a["coins"]))
	ok("il risultato e' in coda (dirty) e i punti sono nel profilo", a.p["dirty"] and int(a.p["g"]) == 11 and int(a.p["w"]) == 10 and int(a.p["p"]) > 1000)
	# senza rete il risultato resta in coda
	db.rete = false
	a.fb.ora = func() -> int: return int(t["ms"])
	await a.invia_in_sospeso()
	ok("senza rete resta da inviare", a.p["dirty"])
	db.rete = true
	await a.invia_in_sospeso()
	ok("tornata la rete, parte e la coda e' vuota", not a.p["dirty"] and int(db.radice["ut"]["players"][id_a]["p"]) == int(a.p["p"]) and int(db.radice["ut"]["players"][id_a]["g"]) == 11)
	ok("la riga del mese ha 11 partite", int(db.radice["ut"]["seasons"]["2026-11"][id_a]["g"]) == 11)
	var p_nov: int = int(a.p["p"])
	# il traguardo: 1100 punti sono un pacchetto di giocatori e uno di accessori
	ok("un traguardo di punti ha dato i pacchetti", int(ut_a["ms"]) >= 1 and (ut_a["packs"] as Array).size() >= 2, str(ut_a["packs"]))
	# cambio di mese: i punti ripartono, il mese chiuso va in prev, il badge arriva
	var badge: Array = []
	a.dai_badge = func(b_: int, s_: String, n_: String) -> bool:
		badge.append([b_, s_, n_])
		return true
	t["ms"] = DIC_02
	var sy: Dictionary = await a.sincronizza(ut_a)
	ok("la sincronizzazione del nuovo mese riesce", sy["ok"], str(sy.get("e")))
	ok("i punti ripartono 200 in meno (mai sotto 1000) e il mese e' quello nuovo", int(a.p["p"]) == ClassificaUt.uto_season_start(p_nov) and a.p["s"] == "2026-12" and int(a.p["sg"]) == 0, str(a.p))
	ok("il mese chiuso ha le sue 11 partite e il suo posto", a.p["prev"]["s"] == "2026-11" and a.p["prev"]["g"] == 11 and a.p["prev"]["done"] and a.p["prev"]["rank"] == 1, str(a.p["prev"]))
	ok("il badge e' stato dato al primo posto", badge == [[1, "2026-11", "Anna"]], str(badge))
	ok("il messaggio parla della nuova stagione e del badge", a.msg.contains("Riconoscimenti"), a.msg)
	# la classifica
	var cl: Dictionary = await a.classifica("cur")
	ok("la classifica del mese ha chi ha meno di 10 partite in attesa", cl["ok"] and cl["tipo"] == "stagione" and cl["fatti"].is_empty() and cl["attesa"].size() == 1 and cl["id"] == "2026-12", str(cl))
	var cl2: Dictionary = await a.classifica("prev")
	ok("la classifica del mese scorso ha Anna prima", cl2["ok"] and cl2["id"] == "2026-11" and cl2["fatti"].size() == 1 and cl2["fatti"][0]["n"] == "Anna", str(cl2))
	# errori in chiaro
	db.rete = false
	var e: Dictionary = await a.classifica("cur")
	ok("senza rete il messaggio e' chiaro", not e["ok"] and Firebase.messaggio_errore(e["e"], "Sfide online").begins_with("Nessuna connessione"))
	db.rete = true
	_pulisci(cartelle + ["user://prova_online_c/"])
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_traguardi_real_player_distanziati() -> void:
	var ut: Dictionary = UltimateTeam.nuovo()
	ut["rp"] = true
	uguale("Real Player sblocca il primo premio a 1100", 1, ClassificaUt.assegna_premi_real(ut, 1100))
	ok("il primo premio sblocca i potenziamenti", not UltimateTeam.up_lock(ut))
	uguale("bastano i premi effettivi per saltare più traguardi", 2, ClassificaUt.assegna_premi_real(ut, 1500))
	uguale("dopo 1500 non arrivano pacchetti ogni 100 punti", 0, ClassificaUt.assegna_premi_real(ut, 1900))
	uguale("una retrocessione e la risalita non ripetono i premi", 0, ClassificaUt.assegna_premi_real(ut, 1500))
	uguale("tre traguardi danno tre coppie di pacchetti", 6, (ut["packs"] as Array).size())

	var salvataggio: Dictionary = UltimateTeam.a_dizionario(ut)
	salvataggio["ms"] = 9   # prima del bilanciamento, premi riscossi fino a 1900
	salvataggio["mse"] = 9
	var esistente: Dictionary = UltimateTeam.da_dizionario(salvataggio)
	uguale("un profilo esistente incassa solo il nuovo traguardo", 1, ClassificaUt.assegna_premi_real(esistente, 2000))
	uguale("la coppia nuova si aggiunge ai pacchetti salvati", 8, (esistente["packs"] as Array).size())
	uguale("il saldo finale include solo il premio nuovo", [85, 335], (esistente["packs"] as Array).slice(-2))

	uguale("il premio a 2500 resta Platino", 85, ClassificaUt.pacchetto_real(ClassificaUt.premi_real(2500)))
	uguale("il primo Super pacchetto arriva a 3100", 96, ClassificaUt.pacchetto_real(ClassificaUt.premi_real(3100)))

func test_prezzi_real_player() -> void:
	var ut: Dictionary = UltimateTeam.nuovo()
	var standard: Dictionary = UltimateTeam.shop_list(ut)[0]
	uguale("il pacchetto del torneo conserva il suo prezzo", 90, UltimateTeam.prezzo_pacchetto(ut, standard))
	ut["rp"] = true
	uguale("il negozio mostra il prezzo Real Player ribilanciato", 300, UltimateTeam.prezzo_pacchetto(ut, standard))
	ut["coins"] = 299
	ok("l’acquisto rispetta il nuovo costo", not UltimateTeam.compra(ut, "std"))
	ut["coins"] = 300
	ok("l’acquisto scala esattamente il prezzo Real Player", UltimateTeam.compra(ut, "std") and ut["coins"] == 0)


func test_database_senza_stagioni() -> void:
	var cartelle: Array = ["user://prova_online_d/"]
	ArchivioUt.cartella = "user://prova_online_ut/"
	_pulisci(cartelle)
	var db: DbFinto = DbFinto.new()
	db.rifiuta = ["ut/seasons"]
	var t: Dictionary = {"ms": NOV_10}
	var a: UtOnline = _servizio(db, cartelle[0], t)
	var ut_a: Dictionary = _squadra(3)
	var r: Dictionary = await a.scegli_nome("Dora", ut_a)
	ok("senza le regole delle stagioni il resto funziona", r["ok"], str(r.get("e")))
	ok("le stagioni si spengono per la sessione", a.no_season)
	ok("il rifiuto non lascia stagioni o indici parziali", not db.radice["ut"].has("seasons") and not db.radice["ut"].has("seasonIndex"))
	var cl: Dictionary = await a.classifica("cur")
	ok("la classifica e' quella dei punti di sempre", cl["ok"] and cl["tipo"] == "punti" and cl["fatti"].size() == 1, str(cl))
	_pulisci(cartelle)
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_superpoteri_e_partita_lasciata() -> void:
	var cartelle: Array = ["user://prova_online_e/"]
	ArchivioUt.cartella = "user://prova_online_ut/"
	_pulisci(cartelle)
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": NOV_10}
	var s: UtOnline = _servizio(db, cartelle[0], t, true)
	var ut: Dictionary = _squadra(4)
	ut["hm"] = true
	(ut["hc"] as Dictionary)["lupo"] = 2
	ut["col"][ut["sel"][0]]["hk"] = "lupo"
	var r: Dictionary = await s.scegli_nome("Eroe", ut)
	ok("i Superpoteri scrivono sotto «uh», non sotto «ut»", r["ok"] and db.radice.has("uh") and not db.radice.has("ut"), str(db.radice.keys()))
	var team: Array = db.radice["uh"]["teams"][s.p["id"]]["m"]
	ok("la squadra porta l'eroe con il suo livello", team.any(func(o: Dictionary) -> bool: return o.get("h") == "lupo2"), str(team.slice(0, 2)))
	ok("niente stagioni nei Superpoteri", not s.stagioni_attive() and s.p["s"] == "" and not db.radice["uh"].has("seasons"))
	# una partita lasciata a meta' conta come sconfitta alla riapertura
	s.segna_inizio({"id": "x", "n": "Altro", "p": 1000, "pw": 60})
	s.on = false
	var s2: UtOnline = _servizio(db, cartelle[0], t, true)
	ok("il profilo riletto ricorda la partita lasciata", s2.p["op"] == 1000)
	s2.regola_partita_lasciata()
	ok("conta come sconfitta", int(s2.p["l"]) == 1 and int(s2.p["p"]) < 1000 and s2.p["dirty"] and s2.msg.begins_with("La partita lasciata a metà conta come sconfitta"), s2.msg)
	_pulisci(cartelle)
	ArchivioUt.cartella = Salvataggi.CARTELLA


func _scena(percorso: String) -> Control:
	var radice: Control = (load(percorso) as PackedScene).instantiate() as Control
	albero.root.add_child(radice)
	return radice


func _premi(radice: Node, inizio: String) -> bool:
	if radice == null:
		return false
	for e in radice.find_children("*", "Button", true, false):
		if (e as Button).text.begins_with(inizio) and not (e as Button).disabled:
			(e as Button).pressed.emit()
			return true
	return false


func _testi(radice: Node) -> Array[String]:
	var out: Array[String] = []
	for e in radice.find_children("*", "Label", true, false):
		out.append((e as Label).text)
	return out


## La schermata di Real player per intero: il nome, la ricerca dell'avversario, la partita vera giocata fino alla fine e registrata, il ritorno alla schermata.
func test_schermata_real_player() -> void:
	var cartelle: Array = ["user://prova_online_f/", "user://prova_online_g/"]
	ArchivioUt.cartella = "user://prova_online_ut/"
	_pulisci(cartelle)
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": NOV_10}
	# un altro giocatore gia' in classifica
	var altro: UtOnline = _servizio(db, cartelle[1], t)
	await altro.scegli_nome("Bruno", _squadra(8))
	# il mio servizio
	var mio: UtOnline = _servizio(db, cartelle[0], t)
	UtApp.chiudi()
	UtApp.online = mio
	UtApp.entra_online(false)
	ok("entrando c'e' il pacchetto iniziale", (UtApp.ut["packs"] as Array).size() == 1 and UtApp.ut["rp"])
	var rng: Rng = Rng.new(9)
	while not (UtApp.ut["packs"] as Array).is_empty():
		UltimateTeam.open_pack(UtApp.ut, rng)
	UltimateTeam.auto(UtApp.ut)
	UtApp.salva()
	var sc: Control = _scena("res://app/schermate/ut_real.tscn")
	await albero.process_frame
	var campo: LineEdit = sc.find_children("*", "LineEdit", true, false)[0] as LineEdit
	ok("senza nome si chiede il nome e «Inizia partita» e' spento", campo != null and sc.find_child("gioca", true, false) != null and (sc.find_child("gioca", true, false) as Button).disabled)
	campo.text = "X"
	_premi(sc, "Conferma")
	await albero.process_frame
	ok("un nome troppo corto e' rifiutato", mio.p.is_empty() and mio.msg.begins_with("Il nome deve avere almeno 2 lettere"), mio.msg)
	campo = sc.find_children("*", "LineEdit", true, false)[0] as LineEdit
	campo.text = "Vaffanculo"
	_premi(sc, "Conferma")
	await albero.process_frame
	ok("un nome offensivo e' rifiutato senza toccare il server", mio.p.is_empty() and mio.msg == FiltroNomi.MOTIVO_OFFENSIVO, mio.msg)
	campo = sc.find_children("*", "LineEdit", true, false)[0] as LineEdit
	campo.text = "Carla"
	_premi(sc, "Conferma")
	await albero.process_frame
	ok("prima di salvare il nome si chiede di accettare le regole, e il nome non e' ancora salvato", mio.p.is_empty() and _testi(sc).has("Prima di scegliere il nome"))
	ok("«Accetto» salva il nome", _premi(sc, "Accetto"))
	await albero.process_frame
	await albero.process_frame
	ok("il nome e' salvato, con la squadra online", not mio.p.is_empty() and mio.p["name"] == "Carla" and db.radice["ut"]["teams"].has(mio.p["id"]) and mio.msg == "Nome salvato: Carla.", mio.msg)
	ok("ora si vedono punti, divisione e i traguardi", _testi(sc).any(func(x: String) -> bool: return x.begins_with("Carla · Divisione 10 · ★ 1000")) and _testi(sc).any(func(x: String) -> bool: return x == "Traguardi"), "; ".join(_testi(sc).slice(0, 4)))
	ok("«Inizia partita» e' attivo", sc.find_child("gioca", true, false) != null and not (sc.find_child("gioca", true, false) as Button).disabled)
	(sc.find_child("gioca", true, false) as Button).pressed.emit()
	for i in 300:
		if albero.current_scene is PartitaApp:
			break
		await albero.process_frame
	ok("l'avversario e' Bruno e la sua squadra e' pronta", UtApp.sfida.is_empty() or UtApp.sfida["opp"]["n"] == "Bruno")
	var partita: PartitaApp = albero.current_scene as PartitaApp
	ok("la partita online comincia con i nomi, l'etichetta e la difficolta' fissa", partita != null and partita.online and partita.sim.g.my_name == "Carla" and partita.sim.g.opp_name == "Bruno" and str(partita.sim.g.match_label) == "Sfide online · 1000 punti" and int(partita.sim.g.lvl[1]) == ClassificaUt.UTO_DIFF, str(partita.sim.g.match_label if partita != null else "nessuna partita"))
	ok("il profilo ricorda i punti dell'avversario (partita lasciata = sconfitta)", mio.p["op"] == 1000)
	if partita == null:
		sc.queue_free()
		return
	partita.set_process(false)
	var g: StatoPartita = partita.sim.g
	g.score = [float(g.target) - 1.0, 2.0]
	partita.pannelli.apri_pausa()
	var prima: Dictionary = mio.p.duplicate(true)
	var file: String = cartelle[0] + KEY_P + ".json"
	var impronta: String = FileAccess.get_sha256(file)
	ok("si chiede conferma prima di abbandonare", _premi(partita.pannelli._aperto, "Abbandona la partita"))
	var testo: String = " ".join(_testi(partita.pannelli._aperto))
	ok("l'avviso spiega la sconfitta e la perdita effettiva di punti", testo.contains("sconfitta") and testo.contains("16 punti"), testo)
	ok("Annulla torna alla pausa senza toccare profilo, file o partita", _premi(partita.pannelli._aperto, "Annulla") and partita.pannelli.in_pausa() and mio.on and mio.p == prima and FileAccess.get_sha256(file) == impronta and g.score == [float(g.target) - 1.0, 2.0])
	partita.pannelli.riprendi_da_pausa()
	var gettoni: int = int(UtApp.ut["coins"])
	var gemme: int = int(UtApp.ut["eq"]["gemme"])
	partita.sim.punto.score_goal(0, partita.sim.t[0][0])
	var salvato: Dictionary = Salvataggi.leggi(KEY_P, file, 1)
	ok("al primo istante dell'esultanza la vittoria è già nel profilo", g.mode == "banner" and salvato["ok"] and salvato["origine"] == "principale" and salvato["contenuto"]["op"] == null and int(salvato["contenuto"]["w"]) == 1)
	var riaperto: UtOnline = _servizio(db, cartelle[0], t)
	riaperto.regola_partita_lasciata()
	ok("riaprire prima del riepilogo non trasforma la vittoria in sconfitta", riaperto.p["g"] == 1 and riaperto.p["l"] == 0 and riaperto.p["p"] == 1016)
	var rosa: Dictionary = ArchivioUt.carica(true, false, Rng.new(1))
	ok("anche gettoni, gemme e obiettivi sono già salvati", int(rosa["coins"]) > gettoni and int(rosa["eq"]["gemme"]) > gemme and not riaperto.obiettivi().is_empty())
	partita.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	partita.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	g.banner["t"] = 0.0
	partita.sim.punto.update(0.01)
	partita.sessione.a_over.call()
	partita.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await albero.process_frame
	ok("la schermata finale non riassegna i premi", g.mode == "over" and int(UtApp.ut["coins"]) == int(rosa["coins"]) and int(UtApp.ut["eq"]["gemme"]) == int(rosa["eq"]["gemme"]) and mio.p["g"] == 1)
	ok("la vittoria e' registrata: punti, gettoni e coda", int(mio.p["p"]) == 1016 and int(mio.p["w"]) == 1 and mio.p["op"] == null and mio.msg.begins_with("Sfide online · vittoria contro Bruno"), mio.msg)
	ok("e il risultato parte in secondo piano", not mio.p["dirty"] and int(db.radice["ut"]["players"][mio.p["id"]]["p"]) == 1016, str(mio.p["dirty"]))
	partita.queue_free()
	await albero.process_frame
	UtApp.online = UtOnline.new()
	UtApp.chiudi()
	_pulisci(cartelle)
	ArchivioUt.cartella = Salvataggi.CARTELLA


## Superpoteri: i tuoi eroi sono le carte date ai titolari, quelli avversari arrivano con la squadra scaricata (qui il computer, senza altri giocatori); il motore parte con i poteri accesi.
func test_partita_superpoteri() -> void:
	primi_passi_gia_fatti()
	ArchivioUt.cartella = "user://prova_online_ut/"
	_pulisci(["user://prova_online_h/"])
	var db: DbFinto = DbFinto.new()
	var t: Dictionary = {"ms": NOV_10}
	var s: UtOnline = _servizio(db, "user://prova_online_h/", t, true)
	var ut: Dictionary = _squadra(12)
	ut["hm"] = true
	(ut["hc"] as Dictionary)["lupo"] = 2
	(ut["hc"] as Dictionary)["tele"] = 1
	ut["col"][ut["sel"][0]]["hk"] = "lupo"
	ut["col"][ut["sel"][3]]["hk"] = "tele"
	await s.scegli_nome("Eroe", ut)
	UtApp.chiudi()
	UtApp.ut = ut
	UtApp.online = s
	var bot: Dictionary = {"id": "cpu", "n": "Squadra del computer", "p": 1000, "pw": UltimateTeam.power(ut), "w": 0, "l": 0, "g": 0}
	UtApp.sfida = {"opp": bot, "ros": EroiUt.ut_hero_bot_roster(ut, 1000, ClassificaUt.UTO_START, "uhbot|1000|1", Rng.new(3))}
	PartitaApp.ut_attivo = true
	var partita: PartitaApp = _scena("res://app/partita/partita.tscn") as PartitaApp
	await albero.process_frame
	var sim: MatchSim = partita.sim
	ok("la partita ha i Superpoteri accesi", sim.g.hero_on and str(sim.g.match_label) == "Superpoteri · 1000 punti", str(sim.g.match_label))
	ok("il draft iniziale ferma il pull e offre cinque eroi", sim.g.mode == "draft" and DraftEroi.opzioni(sim.g, 0).size() == 5)
	var scelto: String = DraftEroi.opzioni(sim.g, 0)[0]
	ok("una scelta non offerta viene rifiutata", not partita.sessione.comando("eroe", ["non valido", false]))
	ok("la scelta sblocca il pull", partita.sessione.comando("eroe", [scelto, false]) and sim.g.mode == "ready")
	ok("lo stesso eroe non si assegna alle due squadre nel primo giro", not sim.g.hk[1].has(scelto) and sim.g.hk[1].size() == 1)
	var eroe: GiocatoreSim = sim.eroi.hero_of(0, scelto)
	ok("l'eroe è visibile da subito", eroe != null and int(eroe.hlv) == 1 and EroiAspetto.visibile(sim.g, eroe))
	sim.g.mode = "play"
	var regola: Array = DraftEroi.CARICA[scelto]
	ok("l'abilità parte scarica", not sim.eroi.hero_ready(0, scelto))
	for i in int(regola[0]):
		DraftEroi.azione(sim.g, eroe, regola[1][0])
	ok("l'abilità si carica con le azioni", sim.eroi.hero_ready(0, scelto))
	ok("l'abilità consuma la carica", partita.sessione.comando("eroe", [scelto, false]) and DraftEroi.carica(sim.g, 0, scelto) == 0.0)
	for mete in [2, 4, 6]:
		sim.g.score = [mete / 2.0, mete / 2.0]
		sim.schier.start_point(0)
		var offerte: Array = DraftEroi.opzioni(sim.g, 0)
		ok("draft al totale di %d mete" % mete, sim.g.mode == "draft" and not offerte.is_empty())
		var scelta: String = "+" + scelto if mete <= 4 else str(offerte[0])
		ok("la scelta del draft viene applicata", DraftEroi.scegli(sim, scelta))
	ok("il livello si ferma a tre e l'ultima scelta è al livello tre", sim.g.draft_eroi["squadre"][0][scelto] == 3 and sim.g.draft_eroi["livello"] == 3)
	# Combo e cariche sullo stesso motore usato dall'interfaccia.
	sim.g.draft_eroi["squadre"][0] = {"lupo": 2, "polpo": 2}
	DraftEroi.applica(sim)
	sim.g.mode = "play"
	var polpo: GiocatoreSim = sim.eroi.hero_of(0, "polpo")
	var lupo: GiocatoreSim = sim.eroi.hero_of(0, "lupo")
	DraftEroi.azione(sim.g, polpo, "handblock")
	DraftEroi.azione(sim.g, polpo, "tuffo")
	ok("il Polpo somma handblock e tuffo", sim.eroi.hero_ready(0, "polpo"))
	for i in 4:
		DraftEroi.azione(sim.g, lupo, "passaggio")
	ok("due cariche rendono disponibili le Chimere", sim.eroi.combo_ready(0, "polpo") and sim.eroi.combo_ready(0, "lupo"))
	lupo.s.vel = 95.0
	ok("un tocco attiva i due eroi e la combo", partita.sessione.comando("eroe", ["lupo", true]) and sim.eroi.chimera(polpo) and sim.eroi.chimera(lupo))
	ok("il bonus Chimera supera 99", lupo.s.vel == 120.0)
	ok("le Chimere mantengono il potere e consumano le cariche", float(sim.g.cmb[0]["t"]) > 600.0 and DraftEroi.carica(sim.g, 0, "polpo") == 0.0 and DraftEroi.carica(sim.g, 0, "lupo") == 0.0)
	sim.schier.start_point(0)
	ok("le Chimere terminano al pull successivo", sim.g.cmb[0] == null and lupo.s.vel == 95.0)
	for k in Superpoteri.HERO_K:
		var precedente: Dictionary = {}
		for lv in range(1, DraftEroi.LV_MAX + 1):
			sim.g.draft_eroi["squadre"][0] = {k: lv}
			DraftEroi.applica(sim)
			var portatore: GiocatoreSim = sim.eroi.hero_of(0, k)
			var base: Dictionary = portatore.s.duplicate()
			sim.eroi._attiva_abilita(portatore, k, null)
			var valori := Superpoteri.bonus_draft(k, lv)
			var corretti := true
			for stat in valori:
				corretti = corretti and valori[stat] > precedente.get(stat, 0) and is_equal_approx(portatore.s[stat], base[stat] + valori[stat])
			sim.eroi.hero_end(portatore)
			ok("bonus crescente e ripristino %s livello %d" % [k, lv], corretti and portatore.s == base)
			precedente = valori
	partita.queue_free()
	await albero.process_frame
	UtApp.online = UtOnline.new()
	UtApp.chiudi()
	_pulisci(["user://prova_online_h/"])
	ArchivioUt.cartella = Salvataggi.CARTELLA


const PROVA_ESITO: String = "user://prova_esito_online/"


func _prepara_sfida(punti: int, blocca_inizio: bool = false) -> PartitaApp:
	primi_passi_gia_fatti()
	ArchivioUt.cartella = PROVA_ESITO
	_pulisci([PROVA_ESITO])
	UtApp.chiudi()
	UtApp.ut = _squadra(15)
	UtApp.salva()
	var s: UtOnline = _servizio(DbFinto.new(), PROVA_ESITO, {"ms": NOV_10})
	s.p = s.nuovo_profilo("prova", "Anna", "rt")
	s.p["p"] = punti
	s.salva_profilo()
	UtApp.online = s
	if blocca_inizio:
		DirAccess.make_dir_absolute(ProjectSettings.globalize_path(ArchivioUt.percorso(KEY_P) + ".tmp"))
	UtApp.sfida = {"opp": {"id": "avv", "n": "Bruno", "p": punti}, "ros": CarteUt.ut_opp_roster(62.0, "prova")}
	PartitaApp.ut_attivo = true
	var partita: PartitaApp = _scena(Navigazione.PARTITA) as PartitaApp
	await albero.process_frame
	return partita


func _chiudi_sfida() -> void:
	Navigazione.annulla()
	UtApp.chiudi()
	UtApp.online = UtOnline.new()
	_pulisci([PROVA_ESITO])
	ArchivioUt.cartella = Salvataggi.CARTELLA


func test_abbandono_confermato() -> void:
	var partita: PartitaApp = await _prepara_sfida(1, true)
	var s: UtOnline = UtApp.online
	var blocco: String = ProjectSettings.globalize_path(ArchivioUt.percorso(KEY_P) + ".tmp")
	ok("senza la scrittura iniziale la sfida non parte", not partita.is_processing() and partita.pannelli.aperto())
	DirAccess.remove_absolute(blocco)
	ok("il nuovo tentativo segna l'inizio prima di giocare", _premi(partita.pannelli._aperto, "Riprova salvataggio") and partita.is_processing() and s.on and s.p["op"] == 1)
	partita.pannelli.apri_pausa()
	_premi(partita.pannelli._aperto, "Abbandona la partita")
	ok("il costo dell'abbandono è limitato ai punti disponibili", " ".join(_testi(partita.pannelli._aperto)).contains("1 punto in classifica"))
	DirAccess.make_dir_absolute(blocco)
	var conferma: Control = partita.pannelli._aperto
	_premi(conferma, "Abbandona")
	_premi(conferma, "Abbandona")
	var casa: String = UtApp.casa()
	ok("due tocchi contano una sconfitta e il guasto blocca il rientro", not Navigazione.sta_aprendo(casa) and not s.on and s.p["g"] == 1 and s.p["l"] == 1 and s.p["p"] == 0 and s.p["op"] == null)
	DirAccess.remove_absolute(blocco)
	ok("il salvataggio si ritenta senza ricalcolare la sconfitta", _premi(partita.pannelli._aperto, "Riprova salvataggio") and Navigazione.sta_aprendo(casa))
	Navigazione.annulla()
	ok("annullare il rientro non consente di riprendere la sfida persa", partita.sim.g.paused and not partita.pannelli.in_pausa() and _premi(partita.pannelli._aperto, "Continua") and Navigazione.sta_aprendo(casa))
	Navigazione.annulla()
	partita.queue_free()
	await albero.process_frame
	var r: UtOnline = _servizio(DbFinto.new(), PROVA_ESITO, {"ms": NOV_10})
	r.regola_partita_lasciata()
	ok("nessun premio o seconda sconfitta alla riapertura", r.p["l"] == 1 and r.p["g"] == 1 and r.p["p"] == 0 and r.p["sg"] == 1 and r.p["dirty"] and r.obiettivi().is_empty() and UtApp.ut["eq"]["gemme"] == 0)
	_chiudi_sfida()


func test_ripristino_esito_interrotto() -> void:
	for tipo in [KEY_P, UtOnline.KEY_OBIETTIVI, ArchivioUt.TIPO_COSMETICI, ArchivioUt.TIPO_REAL]:
		var partita: PartitaApp = await _prepara_sfida(1099)
		partita.set_process(false)
		var s: UtOnline = UtApp.online
		var blocco: String = ProjectSettings.globalize_path(ArchivioUt.percorso(tipo) + ".tmp")
		uguale("guasto su " + tipo, OK, DirAccess.make_dir_absolute(blocco))
		var g: StatoPartita = partita.sim.g
		g.score = [float(g.target) - 1.0, 3.0]
		partita.sim.punto.score_goal(0, partita.sim.t[0][0])
		var monete: int = int(UtApp.ut["coins"])
		var premi: Array = UtApp.ut["packs"].duplicate()
		var punti: int = int(s.p["p"])
		var obiettivi: Dictionary = {}
		ClassificaUt.uto_obj_add(obiettivi, NOV_10, {"g": 1, "w": 1, "m": int(g.target)})
		ok("risultato in memoria e recuperabile con " + tipo + " bloccato", s.errore_salvataggio != OK and punti == 1115 and premi.size() == 2 and FileAccess.file_exists(ArchivioUt.percorso(ArchivioUt.ESITO)))
		s.registra(UtApp.ut, true, int(g.target))
		ok("una seconda registrazione non assegna premi", s.p["g"] == 1 and int(UtApp.ut["coins"]) == monete and UtApp.ut["packs"] == premi)
		partita.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		if tipo == ArchivioUt.TIPO_REAL:
			g.banner["t"] = 0.0
			partita.sim.punto.update(0.01)
			ok("il riepilogo non conferma un salvataggio incompleto", not _premi(partita.pannelli._aperto, "Continua") and _premi(partita.pannelli._aperto, "Riprova salvataggio"))
			DirAccess.remove_absolute(blocco)
			ok("dopo un tentativo fallito si può riprovare ancora", _premi(partita.pannelli._aperto, "Riprova salvataggio") and s.errore_salvataggio == OK)
			ok("il rientro punta ai premi guadagnati", _premi(partita.pannelli._aperto, "Continua") and Navigazione.sta_aprendo("res://app/schermate/ut_pacchetto.tscn"))
			Navigazione.annulla()
		partita.queue_free()
		await albero.process_frame
		UtApp.chiudi()
		if tipo != ArchivioUt.TIPO_REAL:
			var bloccato: UtOnline = _servizio(DbFinto.new(), PROVA_ESITO, {"ms": NOV_10})
			bloccato.regola_partita_lasciata()
			ok("non si liquida una sfida con recupero in corso", bloccato.p.is_empty())
			DirAccess.remove_absolute(blocco)
		var r: UtOnline = _servizio(DbFinto.new(), PROVA_ESITO, {"ms": NOV_10})
		r.regola_partita_lasciata()
		var ut: Dictionary = ArchivioUt.carica(true, false, Rng.new(1))
		ok("una sola vittoria al riavvio dopo il guasto su " + tipo, r.p["g"] == 1 and r.p["w"] == 1 and r.p["l"] == 0 and r.p["op"] == null and r.p["p"] == punti and r.p["dirty"])
		ok("gettoni, gemme e pacchetti del traguardo esatti", int(ut["coins"]) == monete and int(ut["eq"]["gemme"]) == 20 and Js.interi(ut["packs"]) == premi and r.traguardi(ut) == 0)
		ok("un solo passo degli obiettivi e scritture completate", Js.interi(r.obiettivi()) == Js.interi(obiettivi) and not Salvataggi.esiste(ArchivioUt.percorso(ArchivioUt.ESITO)))
		_chiudi_sfida()


func test_nome_e_obiettivi_non_salvabili() -> void:
	ArchivioUt.cartella = PROVA_ESITO
	_pulisci([PROVA_ESITO])
	var db: DbFinto = DbFinto.new()
	var s: UtOnline = _servizio(db, PROVA_ESITO, {"ms": NOV_10})
	var squadra: Dictionary = _squadra(15)
	var blocco: String = ProjectSettings.globalize_path(ArchivioUt.percorso(KEY_P) + ".tmp")
	uguale("profilo non scrivibile", OK, DirAccess.make_dir_recursive_absolute(blocco))
	var r: Dictionary = await s.scegli_nome("Anna", squadra)
	var id: String = str(s.p.get("id", ""))
	ok("il nome non è confermato né pubblicato se il file non si salva", not r["ok"] and not id.is_empty() and not db.radice.has("ut"))
	DirAccess.remove_absolute(blocco)
	r = await s.scegli_nome("Anna", squadra)
	ok("si salva senza ricreare l'identità", r["ok"] and s.p["id"] == id and db.radice["ut"]["players"].has(id))
	var file: String = ArchivioUt.percorso(UtOnline.KEY_OBIETTIVI)
	var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	f.store_string("incompleto")
	f.close()
	var inizio: Error = s.segna_inizio({"n": "Bruno", "p": 1000})
	ok("un archivio obiettivi illeggibile non si azzera e non segna una sfida iniziata", inizio == ERR_FILE_CANT_READ and not s.on and s.p["op"] == null and FileAccess.get_file_as_string(file) == "incompleto")
	_chiudi_sfida()


func test_ultima_meta_e_chiusura() -> void:
	var partita: PartitaApp = await _prepara_sfida(1000)
	var g: StatoPartita = partita.sim.g
	g.score = [float(g.target) - 1.0, float(g.target) - 1.0]
	partita.sim.rng = Rng.new(267)
	ok("in Ultimate Team non si simula la meta", not partita.sessione.comando("simula_meta"))
	partita.sessione.comando("difesa_modo", [2])
	ok("in Ultimate Team resta la difesa manuale", partita.sim.defman() and partita.sessione.comandi.difesa_obbligatoria())
	partita.sim.punto.score_goal(0, partita.sim.t[0][0])
	ok("la meta decide la sfida fuori dal fotogramma", g.recorded and g.mode == "banner")
	var vinta: bool = g.score[0] > g.score[1]
	var profilo: Dictionary = UtApp.online.p.duplicate(true)
	var monete: int = int(UtApp.ut["coins"])
	var gemme: int = int(UtApp.ut["eq"]["gemme"])
	partita.free()   # chiusura sincrona: nessun fotogramma e nessuna schermata finale
	UtApp.chiudi()
	var s: UtOnline = _servizio(DbFinto.new(), PROVA_ESITO, {"ms": NOV_10})
	s.regola_partita_lasciata()
	var ut: Dictionary = ArchivioUt.carica(true, false, Rng.new(1))
	ok("il punteggio decide l'unico risultato al riavvio", s.p["op"] == null and s.p["g"] == 1 and s.p["w"] == int(vinta) and s.p["l"] == int(not vinta) and s.p["p"] == profilo["p"])
	ok("i premi della partita finita si ritrovano anche se si perde", gemme > 0 and monete > 0 and int(ut["eq"]["gemme"]) == gemme and int(ut["coins"]) == monete)
	_chiudi_sfida()


func test_scrittura_ripristinata_in_uscita() -> void:
	var partita: PartitaApp = await _prepara_sfida(1000)
	var blocco: String = ProjectSettings.globalize_path(ArchivioUt.percorso(ArchivioUt.ESITO) + ".tmp")
	uguale("ricevuta inizialmente bloccata", OK, DirAccess.make_dir_absolute(blocco))
	partita.sim.g.score = [float(partita.sim.g.target) - 1.0, 0.0]
	partita.sim.punto.score_goal(0, partita.sim.t[0][0])
	ok("vittoria in memoria", UtApp.online.errore_salvataggio != OK and UtApp.online.p["w"] == 1)
	DirAccess.remove_absolute(blocco)
	partita.free()
	UtApp.chiudi()
	var s: UtOnline = _servizio(DbFinto.new(), PROVA_ESITO, {"ms": NOV_10})
	s.regola_partita_lasciata()
	ok("la chiusura ritenta la scrittura senza registrare una sconfitta", s.p["g"] == 1 and s.p["w"] == 1 and s.p["l"] == 0 and s.p["op"] == null)
	_chiudi_sfida()


class LetturaLenta extends UtOnline:
	signal risposta
	var letture: int = 0

	func _db(_metodo: String, _percorso: String, _corpo: Variant = null, _q: String = "") -> Dictionary:
		letture += 1
		await risposta
		return {"ok": true, "dati": null}


func _leggi_stagione(s: UtOnline, esiti: Array, forza: bool) -> void:
	esiti.append(await s.stagione_meta(forza))


func test_letture_contemporanee() -> void:
	var s: LetturaLenta = LetturaLenta.new()
	var esiti: Array = []
	_leggi_stagione(s, esiti, false)
	_leggi_stagione(s, esiti, false)
	_leggi_stagione(s, esiti, true)
	uguale("due schermate condividono la lettura in corso", 1, s.letture)
	s.risposta.emit()
	ok("la lettura forzata parte dopo la prima risposta", s.letture == 2 and esiti.size() == 2)
	s.risposta.emit()
	ok("tutte le richieste ricevono risposta", esiti.size() == 3 and esiti.all(func(e: Dictionary) -> bool: return e["ok"]))


## Accesso online scaduto: il token tenuto in memoria che il server rifiuta si rinnova da solo una volta; un token di rinnovo revocato da' il messaggio chiaro e il profilo si puo' scollegare.
func test_accesso_scaduto_e_scollega_profilo() -> void:
	ArchivioUt.cartella = PROVA_ESITO
	_pulisci([PROVA_ESITO])
	var db: DbFinto = DbFinto.new()
	var s: UtOnline = _servizio(db, PROVA_ESITO, {"ms": NOV_10})
	var squadra: Dictionary = _squadra(16)
	var r: Dictionary = await s.scegli_nome("Anna", squadra)
	ok("il nome si sceglie", r["ok"] and not s.p.is_empty())
	var rt: String = str(s.p["rt"])
	# 1. il token d'accesso in memoria non vale piu': un solo rinnovo e la richiesta riesce
	db.token_scaduti.append(s.fb._token)
	var prima: int = db.richieste.size()
	var l: Dictionary = await s.fb.chiama("GET", "ut/players/" + str(s.p["id"]), null, "", rt)
	ok("al primo 401 il token si rinnova e la richiesta riesce", l["ok"], str(l.get("status")))
	var rinnovi: int = db.richieste.slice(prima).filter(func(x: Dictionary) -> bool: return str(x["url"]).begins_with("https://securetoken.")).size()
	uguale("il rinnovo e' uno solo", 1, rinnovi)
	# Una sospensione deve lasciare intatti profilo e rinnovo dopo il riavvio.
	var identita: String = str(s.p["id"])
	db.rt_sospesi.append(rt)
	s.fb.dimentica_accesso()
	var pausa: Dictionary = await s.fb.chiama("GET", "ut/players/" + identita, null, "", rt)
	ok("il rinnovo sospeso non propone lo scollegamento", not pausa["ok"] and not Firebase.accesso_perso(pausa) and Firebase.messaggio_errore(pausa, "Sfide online").begins_with("Accesso online sospeso"))
	var riavviato: UtOnline = _servizio(db, PROVA_ESITO, {"ms": NOV_10})
	ok("identita e credenziale sono conservate", riavviato.p.get("id") == identita and riavviato.p.get("rt") == rt)
	db.rt_sospesi.clear()
	var ripresa: Dictionary = await riavviato.fb.chiama("GET", "ut/players/" + identita, null, "", str(riavviato.p.get("rt", "")))
	ok("il rinnovo riprende dopo la riattivazione", ripresa["ok"])
	# 2. il token di rinnovo e' stato revocato: messaggio chiaro, nessun tentativo infinito
	db.rt_revocati.append(rt)
	s.fb.dimentica_accesso()
	var e: Dictionary = await s.fb.chiama("GET", "ut/players/" + str(s.p["id"]), null, "", rt)
	ok("con il rinnovo revocato l'esito e' un accesso perso", not e["ok"] and Firebase.accesso_perso(e), str(e.get("msg")))
	uguale("il messaggio dice che l'accesso non e' piu' valido", Firebase.MSG_ACCESSO_PERSO, Firebase.messaggio_errore(e, "Sfide online"))
	ok("un 403 delle regole non e' un accesso perso", not Firebase.accesso_perso({"status": 403, "msg": "Permission denied"}))
	var sospeso: Dictionary = {"status": 400, "msg": "USER_DISABLED"}
	ok("la sospensione non implica che il profilo sia perso", not Firebase.accesso_perso(sospeso))
	for modalita in ["Sfide online", "Superpoteri"]:
		var avviso: String = Firebase.messaggio_errore(sospeso, modalita)
		ok("durante la sospensione si propone di riprovare", avviso.begins_with("Accesso online sospeso") and avviso != Firebase.MSG_ACCESSO_PERSO)
	ok("un account eliminato resta distinguibile", Firebase.accesso_perso({"status": 400, "msg": "USER_NOT_FOUND"}))
	# 3. scollegare: i file del profilo vanno via e il nome si puo' sceglierne un altro
	uguale("il profilo si scollega", OK, s.scollega_profilo())
	ok("il profilo e' vuoto e i file non ci sono piu'", s.p.is_empty() and not Salvataggi.esiste(PROVA_ESITO + KEY_P + ".json"))
	db.rt_revocati.clear()
	r = await s.scegli_nome("Bruno", squadra)
	ok("dopo lo scollegamento si sceglie un nome nuovo, con un accesso nuovo", r["ok"] and s.p["name"] == "Bruno" and str(s.p["rt"]) != rt)
	_pulisci([PROVA_ESITO])

