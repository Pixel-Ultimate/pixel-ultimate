class_name SchermataUtReal
extends GuscioSchermata
## Real player e Superpoteri (PWA: schermata «utReal», renderUtReal, 04-ut-online.js): il nome (si sceglie una volta sola), i punti e la divisione, la stagione del mese, «Inizia partita» (cerca un avversario con punti
## vicini, scarica la sua squadra e la fa giocare all'IA), la squadra, gli eroi (Superpoteri), l'equipaggiamento, la classifica, il Negozio, gli obiettivi e i traguardi di punti.
## Senza connessione il resto del gioco funziona come sempre; i risultati restano in coda e partono al ritorno della rete.

static var _ultimo_riallineamento: int = 0
var _versione_ricerca: int = 0
var _bozza: String = ""
var _nome: LineEdit
var _sinistra: VBoxContainer


func _ready() -> void:
	if not UtApp.caricata() or not Js.vero(UtApp.ut.get("rp")):
		Navigazione.apri.call_deferred("res://app/schermate/ut_modalita.tscn")
		return
	if not (UtApp.ut["packs"] as Array).is_empty():   # i pacchetti arrivati (traguardi, Negozio) si aprono subito
		UtPacchetto.indietro = "res://app/schermate/ut_real.tscn"
		Navigazione.apri.call_deferred("res://app/schermate/ut_pacchetto.tscn")
		return
	var onl: UtOnline = UtApp.online
	costruisci(onl.modo(), "res://app/schermate/ut_modalita.tscn")
	onl.regola_partita_lasciata()
	_mostra()
	_riallinea()


func _exit_tree() -> void:
	_versione_ricerca += 1   # una ricerca in corso si annulla (PWA: uoCancelSearch)
	if UtApp.online != null:
		if UtApp.online.busy and UtApp.online.msg in ["Salvo il nome…", "Cerco un avversario con i tuoi punti…"]:
			UtApp.online.msg = ""   # uscendo a meta' l'attesa non resta scritta per sempre al rientro
		UtApp.online.busy = false


## PWA: uoSeasonKick e il rinvio del risultato in coda: entrando, senza aspettare la prossima partita; poi la schermata si ridisegna.
func _riallinea() -> void:
	var onl: UtOnline = UtApp.online
	if onl.p.is_empty() or onl.senza_rete() or not onl.configurato():
		return
	var ora: int = onl.ora()
	if onl.p["dirty"] and not onl.busy and ora - onl.tried > 15000:
		await onl.invia_in_sospeso()
	elif onl.stagioni_attive() and not onl.p["fresh"] and not onl.p["dirty"] and not onl.busy and ora - _ultimo_riallineamento >= 30000:
		_ultimo_riallineamento = ora
		await onl.riallinea_stagione()
	else:
		return
	if is_inside_tree():
		_mostra()


func _mostra() -> void:
	var onl: UtOnline = UtApp.online
	if onl.errore_salvataggio != OK:
		errore_archivio(salva_e_continua.bind(onl.salva_profilo, _mostra))
		return
	svuota()
	var ut: Dictionary = UtApp.ut
	var spento: bool = not onl.configurato()
	var ha: bool = not (ut["col"] as Array).is_empty() and UltimateTeam.completa(ut)
	var rete_ko: bool = onl.senza_rete()
	var p: Dictionary = onl.p
	var info: String
	if spento:
		info = "%s non è disponibile in questa versione del gioco." % onl.modo()
	elif not p.is_empty():
		var divisione: String = ClassificaUt.uto_div_name(int(ClassificaUt.uto_div(int(p["p"]))["n"]))
		var pezzi: Array[String] = [divisione, "★ %d" % int(p["p"]), "Vittorie %d" % int(p["w"]), "Sconfitte %d" % int(p["l"])]
		if ha:
			pezzi.append("Forza: %d" % UltimateTeam.power(ut))
		info = str(p["name"]) + " · " + " · ".join(pezzi.map(Traduttore.tr_testo))
		if not (ut["col"] as Array).is_empty():
			info += " · %s %d · ◆ %d" % [TraduzioneGioco.MONETA, int(ut["coins"]), int(ut["eq"]["gemme"])]
	else:
		info = "Scegli il tuo nome per cominciare: lo vedranno gli altri giocatori. Si sceglie una volta sola."
	_etichetta(info, 16, TemaPixel.INK)
	if p.is_empty() and not spento:
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		_nome = LineEdit.new()
		_nome.max_length = 16
		_nome.text = _bozza
		_nome.text_changed.connect(func(t: String) -> void: _bozza = t)
		_nome.placeholder_text = "Il tuo nome (2-16 lettere)"
		_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_nome.custom_minimum_size = Vector2(0, 44)
		_nome.editable = not onl.busy
		riga.add_child(_nome)
		var ok_b: Button = TemaPixel.pulsante("Conferma", "go")
		ok_b.disabled = onl.busy
		ok_b.pressed.connect(_conferma_nome)
		riga.add_child(ok_b)
		corpo.add_child(riga)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var colonne: HFlowContainer = HFlowContainer.new()   # PWA: .urcols, i pulsanti a sinistra e i traguardi a destra
	colonne.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonne.add_theme_constant_override("h_separation", 14)
	scorri.add_child(colonne)
	_sinistra = VBoxContainer.new()
	_sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sinistra.custom_minimum_size.x = 300
	_sinistra.add_theme_constant_override("separation", 5)
	colonne.add_child(_sinistra)
	var gioca: SchedaScelta = _tasto("gioca", "disco", "Inizia partita", "Serve internet" if rete_ko else ((("Gioca con la squadra di Sfide online: prima completala lì (7 in attacco e 7 in difesa)" if onl.hm else "Prima completa la tua squadra (7 in attacco e 7 in difesa)") if not ha else "Contro un giocatore con punti simili ai tuoi")), true)
	gioca.disabled = spento or p.is_empty() or not ha or onl.busy or rete_ko
	gioca.pressed.connect(_inizia)
	var ha_carte: bool = not (ut["col"] as Array).is_empty()
	if ha_carte:
		_vai("squadra", "roster", "La tua squadra", "ATT %d/7 · DIF %d/7" % [ut.sel.size(), UltimateTeam.difesa(ut).size()], "res://app/schermate/ut_squadra.tscn")
		if onl.hm:
			_vai("eroi", "fulmine", "Eroi", "Collezione e abilità", "res://app/schermate/ut_eroi.tscn")
		var n_acc: int = _accessori(ut)
		_vai("equipaggiamento", "maglia", "Equipaggiamento", ("%d accessori" % n_acc) if n_acc > 0 else "Accessori", "res://app/schermate/ut_equipaggiamento.tscn")
	# in inglese e in tedesco «Classifica» da sola è la tabella del campionato: qui serve la parola della classifica online
	var voce: String = "Classifica online" if Traduttore.lingua in ["en", "de"] else "Classifica"
	var cl: SchedaScelta = _vai("classifica", "coppa", voce, "I migliori giocatori online", "res://app/schermate/ut_classifica.tscn")
	cl.disabled = spento or rete_ko
	if not p.is_empty() and not onl.hm and not spento:
		var obiettivi: SchedaScelta = _tasto("obiettivi", "coppa", "Obiettivi", "Premi in gettoni", false)
		obiettivi.pressed.connect(_obiettivi)
	var destra: VBoxContainer = VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.custom_minimum_size.x = 300
	destra.add_theme_constant_override("separation", 5)
	colonne.add_child(destra)
	_traguardi(destra)
	if ha_carte:
		_vai("negozio", "market", "Negozio", "Pacchetti e skin", "res://app/schermate/ut_negozio.tscn", destra)
		_premi_partita(destra)
	var testo: String = "Nessuna connessione: %s ha bisogno di internet. Il resto del gioco funziona anche offline." % onl.modo() if (rete_ko and onl.msg == "") else (onl.msg if onl.msg != "" else ("Risultato in attesa di sincronizzazione." if (not p.is_empty() and p["dirty"]) else ""))
	if testo != "":
		_destra_testo(destra, testo, TemaPixel.ACCENT)
	if not p.is_empty() and p["dirty"] and testo != "Risultato in attesa di sincronizzazione.":
		_destra_testo(destra, "Risultato in attesa di sincronizzazione.", TemaPixel.AVVISO)
	if rete_ko and onl.msg != "":
		_destra_testo(destra, "Nessuna connessione", TemaPixel.AVVISO)
	if onl.msg == Firebase.MSG_ACCESSO_PERSO and not p.is_empty():
		var scollega: Button = TemaPixel.pulsante("Scollega il profilo da questo dispositivo", "pericolo")
		scollega.pressed.connect(_scollega)
		destra.add_child(scollega)
	if not spento:
		_destra_testo(destra, "Il gioco controlla la rosa di un altro giocatore. Abbandonare conta come sconfitta.", TemaPixel.MUTE)


func _premi_partita(destra: VBoxContainer) -> void:
	_destra_testo(destra, "%s Vittoria +%d (bonus fino a +%d), sconfitta +%d" % [TraduzioneGioco.MONETA, ClassificaUt.UTO_COIN_W, int(ClassificaUt.UTO_UPSET[0][1]), ClassificaUt.UTO_COIN_L], TemaPixel.MUTE)
	_destra_testo(destra, "◆ Vittoria +%d, sconfitta +%d" % [EquipaggiamentoUt.GEMME_VITTORIA, EquipaggiamentoUt.GEMME_SCONFITTA], TemaPixel.MUTE)


func _destra_testo(destra: VBoxContainer, testo: String, colore: Color) -> void:
	var l: Label = TemaPixel.etichetta(testo, 14, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	destra.add_child(l)


func _etichetta(t: String, dim: int, colore: Color) -> Label:
	var l: Label = TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.add_child(l)
	return l


func _accessori(ut: Dictionary) -> int:
	var n: int = 0
	for k in (ut["eq"]["own"] as Dictionary):
		for r in 3:
			if EquipaggiamentoUt.eq_has(ut["eq"], k, r):
				n += 1
	return n


## I pulsanti grandi con il disegno (PWA: .hbtn).
func _tasto(nome: String, disegno: String, titolo: String, sotto: String, principale: bool, dove: Container = null) -> SchedaScelta:
	var t: SchedaScelta = RiquadriCasa.tasto(nome, disegno, titolo, sotto, principale, false, 46.0)
	var colonna: Container = dove if dove != null else _sinistra
	colonna.add_child(t)
	return t


func _vai(nome: String, disegno: String, titolo: String, sotto: String, scena: String, dove: Container = null) -> SchedaScelta:
	var b: SchedaScelta = _tasto(nome, disegno, titolo, sotto, false, dove)
	b.pressed.connect(func() -> void: Navigazione.apri(scena))
	return b


## PWA: renderObj. Gli obiettivi di oggi e della settimana.
func _obiettivi() -> void:
	var st: Dictionary = UtApp.online.obiettivi_aggiornati()
	if st.is_empty():
		errore_archivio(_obiettivi, true, chiudi_finestra)
		return
	var colonna: VBoxContainer = finestra("Obiettivi", "")
	for per in [["d", "Obiettivi di oggi"], ["w", "Della settimana"]]:
		colonna.add_child(_intestazione_pixel(per[1]))
		for o in ClassificaUt.UTO_OBJ:
			if o[1] != per[0]:
				continue
			var v: int = mini(int(o[3]), int(st["c"].get(o[0], 0)))
			var fatto: bool = Js.vero(st["r"].get(o[0]))
			var r: HBoxContainer = HBoxContainer.new()
			var t: Label = TemaPixel.etichetta(str(o[5]), 15, TemaPixel.GOOD if fatto else TemaPixel.INK)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(t)
			var barra: ProgressBar = ProgressBar.new()   # la barretta del progresso
			barra.show_percentage = false
			barra.custom_minimum_size = Vector2(64, 8)
			barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			barra.max_value = int(o[3])
			barra.value = int(o[3]) if fatto else v
			barra.add_theme_stylebox_override("background", TemaPixel.riquadro(Color(1, 1, 1, 0.14), Color.BLACK, 0, Vector2.ZERO))
			barra.add_theme_stylebox_override("fill", TemaPixel.riquadro(TemaPixel.GOOD, TemaPixel.GOOD, 0, Vector2.ZERO))
			r.add_child(barra)
			r.add_child(TemaPixel.etichetta("✓" if fatto else "%d/%d" % [v, int(o[3])], 15, TemaPixel.GOOD if fatto else TemaPixel.MUTE))
			r.add_child(TemaPixel.etichetta("  +%d" % int(o[4]), 15, TemaPixel.ACCENT))
			colonna.add_child(r)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(chiudi_finestra)
	colonna.add_child(chiudi)


func _intestazione_pixel(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 10, TemaPixel.ACCENT, true)
	l.uppercase = true
	return l


## PWA: renderMiles. Il riquadro dei traguardi di punti, dal piu' alto in cima; il segno «Tu» sta tra l'ultimo raggiunto e il prossimo.
func _traguardi(dove: Container) -> void:
	var onl: UtOnline = UtApp.online
	var ut: Dictionary = UtApp.ut
	var pt: int = int(onl.p["p"]) if not onl.p.is_empty() else ClassificaUt.UTO_START
	var presi: int = int(ut.get("ms", 0))
	if not onl.hm:
		presi = ClassificaUt.premi_real(ClassificaUt.uto_mile_pts(presi))
	var N: int = ClassificaUt.UTO_MILE_PK.size()
	var prossimo: int = presi + 1
	var riquadro: PanelContainer = PanelContainer.new()   # PWA: .urm
	riquadro.name = "traguardi"
	var stile: StyleBoxFlat = TemaPixel.riquadro(Color("#304564"), Color.WHITE, 3, Vector2(8, 5))
	stile.shadow_color = Color.BLACK
	stile.shadow_size = 1
	stile.shadow_offset = Vector2(4, 4)
	riquadro.add_theme_stylebox_override("panel", stile)
	riquadro.custom_minimum_size.x = 300
	riquadro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riquadro.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	dove.add_child(riquadro)
	var lista: VBoxContainer = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 1)
	riquadro.add_child(lista)
	lista.add_child(_intestazione_pixel("Traguardi"))
	var io: bool = false
	var ultimo: int = N if onl.hm else clampi(prossimo, N, ClassificaUt.REAL_TRAGUARDI.size())
	for i in range(ultimo, ultimo - N, -1):
		var punti: int = ClassificaUt.uto_mile_pts(i) if onl.hm else ClassificaUt.REAL_TRAGUARDI[i - 1]
		if not io and pt >= punti:
			io = true
			lista.add_child(_segno_tu(pt))
		var disco: DiscoUt
		var testo: String
		if onl.hm:
			var hp: int = EroiUt.ut_hero_mile(i)
			disco = DiscoUt.new(CarteUt.ut_pk_q(hp), str(CarteUt.ut_pack_size(hp, false)), "S")
			testo = "%s · %d eroi" % [EroiUt.ut_hero_pack_name(hp), CarteUt.ut_pack_size(hp, false)]
		else:
			var pk: int = ClassificaUt.pacchetto_real(i)
			var q: int = CarteUt.ut_pk_q(pk)
			disco = DiscoUt.new(q, str(CarteUt.ut_pack_size(pk, false)), "")
			testo = "%s · %d giocatori + %d accessori%s" % ["Super pacchetto" if q == 6 else PacchettiUt.UT_PQN[q], CarteUt.ut_pack_size(pk, false), CarteUt.ut_pack_size(ClassificaUt.pacchetto_real(i, true), false), " · potenziamenti" if i == 1 else ""]
		lista.add_child(_traguardo(disco, punti, testo, "done" if i <= presi else ("next" if i == prossimo else ""), maxi(0, punti - pt)))
	if not io:
		lista.add_child(_segno_tu(pt))
	if onl.hm and presi >= N:
		var poi: Label = TemaPixel.etichetta("Poi un %s ogni %d punti: il prossimo a %d." % [EroiUt.ut_hero_pack_name(EroiUt.ut_hero_mile(presi + 1)), ClassificaUt.UTO_MILE, ClassificaUt.uto_mile_pts(presi + 1)], 13, TemaPixel.MUTE)
		poi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lista.add_child(poi)


## PWA: .urmr. `stato`: "done" ottenuto, "next" il prossimo, "" lontano.
func _traguardo(disco: DiscoUt, punti: int, testo: String, stato: String, mancano: int) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", TemaPixel.riquadro(Color(1.0, 214 / 255.0, 64 / 255.0, 0.12) if stato == "next" else Color(0, 0, 0, 0), TemaPixel.ACCENT if stato == "next" else Color(0, 0, 0, 0), 3, Vector2(6, 1)))
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	p.add_child(r)
	disco.custom_minimum_size = Vector2(46, 29)
	disco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(disco)
	var colonna: VBoxContainer = VBoxContainer.new()
	colonna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	colonna.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	colonna.add_theme_constant_override("separation", -4)
	r.add_child(colonna)
	colonna.add_child(TemaPixel.etichetta("%d punti ★" % punti, 16, TemaPixel.INK))
	var det: Label = TemaPixel.etichetta(testo, 15, Color("#dde6f1"))
	det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	det.add_theme_constant_override("line_spacing", -4)
	colonna.add_child(det)
	if stato != "":
		var segno: Label = TemaPixel.etichetta("✓ ottenuto" if stato == "done" else "mancano %d" % mancano, 14, Color("#3ddc97") if stato == "done" else TemaPixel.ACCENT)
		segno.autowrap_mode = TextServer.AUTOWRAP_OFF
		r.add_child(segno)
	else:
		p.modulate.a = 0.5
	return p


## PWA: .urmy, la riga «Tu» tra le due sbarrette.
func _segno_tu(pt: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 6)
	var testo: Label = TemaPixel.etichetta("Tu: %d punti ★" % pt, 14, TemaPixel.ACCENT)
	testo.autowrap_mode = TextServer.AUTOWRAP_OFF
	for i in 2:
		var barra: ColorRect = ColorRect.new()
		barra.color = TemaPixel.ACCENT
		barra.custom_minimum_size = Vector2(14, 3)
		barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if i == 1:
			barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(barra)
		if i == 0:
			r.add_child(testo)
	return r


## Solo app: l'accesso online non vale piu'. Dopo la conferma si cancella il profilo online di questo dispositivo e si puo' scegliere un nome nuovo.
func _scollega() -> void:
	conferma("Scollegare il profilo?", "Si cancella il profilo online di questo dispositivo (nome e punti qui salvati). Le tue carte e la Carriera non cambiano. Poi puoi scegliere un nome nuovo.", "Scollega", true, func() -> void:
		var onl: UtOnline = UtApp.online
		var e: Error = onl.scollega_profilo()
		if e != OK:
			onl.msg = "Non sono riuscito a cancellare il profilo: libera spazio e riprova."
		_mostra())


## PWA: il gestore di «urNameOk».
func _conferma_nome() -> void:
	var onl: UtOnline = UtApp.online
	if not onl.p.is_empty():
		_mostra()
		return
	var nm: String = ClassificaUt.uto_name(_nome.text if _nome != null else "")
	_bozza = nm
	if nm.length() < 2:
		onl.msg = "Il nome deve avere almeno 2 lettere."
		_mostra()
		return
	if onl.busy or not onl.configurato():
		return
	var motivo: String = FiltroNomi.motivo(nm)   # solo app: il nome lo vedono tutti, non puo' essere offensivo (docs/GOOGLE-PLAY.md)
	if motivo != "":
		onl.msg = motivo
		_mostra()
		return
	conferma("Prima di scegliere il nome", "Il nome lo vedranno tutti i giocatori. Scegliendolo accetti le regole: niente offese o parolacce, niente nomi di persone reali o del gioco, niente indirizzi o contatti. Chi gestisce il gioco può togliere la squadra dalla classifica. Si sceglie una volta sola.", "Accetto", false, _salva_nome.bind(nm))


## Dopo che il giocatore ha accettato le regole: il nome si salva sul server (PWA: il resto di «urNameOk»).
func _salva_nome(nm: String) -> void:
	var onl: UtOnline = UtApp.online
	if onl.busy or not onl.p.is_empty():
		return
	onl.busy = true
	onl.msg = "Salvo il nome…"
	_mostra()
	var r: Dictionary = await onl.scegli_nome(nm, UtApp.ut)
	onl.busy = false
	if onl.errore_salvataggio != OK:
		onl.msg = ""
	elif r["ok"]:
		onl.msg = "Nome salvato: %s." % nm
	elif onl.p.is_empty():
		onl.msg = Firebase.messaggio_errore(r, onl.modo())
	else:
		onl.msg = Firebase.messaggio_errore(r["e"], onl.modo()) if UltimateTeam.completa(UtApp.ut) else "Nome salvato. Completa la tua squadra per giocare."
	if is_inside_tree():
		_mostra()


## PWA: uoStart(). Cerca un avversario con i tuoi punti e comincia la partita.
func _inizia() -> void:
	if Navigazione.sta_aprendo(Navigazione.PARTITA):
		return
	var onl: UtOnline = UtApp.online
	var ut: Dictionary = UtApp.ut
	if onl.busy:
		return
	if onl.p.is_empty():
		onl.msg = "Scegli prima il tuo nome."
		_mostra()
		return
	if not UltimateTeam.completa(ut):
		onl.msg = "Servono 7 in attacco e 7 in difesa: completa la tua squadra."
		_mostra()
		return
	_versione_ricerca += 1
	var v: int = _versione_ricerca
	var corrente: Callable = func() -> bool: return v == _versione_ricerca and is_inside_tree()
	onl.busy = true
	onl.msg = "Cerco un avversario con i tuoi punti…"
	_mostra()
	var fine: Callable = func() -> void:
		if v == _versione_ricerca:
			onl.busy = false
			if is_inside_tree():
				_mostra()
	var r: Dictionary = await onl.sincronizza(ut)
	if not corrente.call():
		return
	if onl.errore_salvataggio != OK:
		onl.msg = ""
		fine.call()
		return
	if not r["ok"]:
		onl.msg = Firebase.messaggio_errore(r["e"], onl.modo())
		fine.call()
		return
	var f: Dictionary = await onl.trova_avversario(corrente, UtApp.rng())
	if not corrente.call():
		return
	if not f["ok"]:
		onl.msg = Firebase.messaggio_errore(f["e"], onl.modo())
		fine.call()
		return
	var o: Variant = f["opp"]
	if o == null and onl.hm:   # Superpoteri senza altri giocatori: una squadra del computer con i suoi eroi
		onl.msg = ""
		var ora: int = onl.ora()
		var bot: Dictionary = {"id": "cpu", "n": "Squadra del computer", "p": int(onl.p["p"]), "pw": UltimateTeam.power(ut), "w": 0, "l": 0, "g": 0}
		_lancia(bot, EroiUt.ut_hero_bot_roster(ut, int(onl.p["p"]), ClassificaUt.UTO_START, "uhbot|%d|%d" % [int(onl.p["p"]), ora], UtApp.rng()))
		return
	if o == null:
		onl.msg = "Non ci sono ancora altri giocatori: invita un amico a creare la sua squadra."
		fine.call()
		return
	var sq: Dictionary = await onl.scarica_squadra(o)
	if not corrente.call():
		return
	if not sq["ok"]:
		onl.msg = Firebase.messaggio_errore(sq["e"], onl.modo())
		fine.call()
		return
	if sq["ros"] == null:
		onl.msg = "La squadra di %s non è valida: riprova e ti abbino a un’altra." % o["n"]
		onl.p["last"] = o["id"]
		onl.salva_profilo()
		fine.call()
		return
	onl.p["last"] = o["id"]
	onl.msg = ""
	_lancia(o, sq["ros"])


## PWA: uoLaunch(o, ros). La partita comincia.
func _lancia(o: Dictionary, ros: Array) -> void:
	UtApp.online.busy = false
	_mostra()   # dopo un caricamento annullato il comando è di nuovo utilizzabile
	if UtApp.online.errore_salvataggio != OK:
		return
	Navigazione.apri(Navigazione.PARTITA, func() -> void:
		UtApp.sfida = {"opp": o, "ros": ros}
		PartitaApp.ut_attivo = true
		PartitaApp.veloce = {}
		PartitaApp.torneo_attivo = false
		PartitaApp.carriera_attiva = false
		PartitaApp.misura = false
		PartitaApp.livello_stadio = -1)
