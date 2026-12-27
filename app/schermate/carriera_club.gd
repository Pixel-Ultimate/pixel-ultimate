class_name SchermataCarrieraClub
extends GuscioCarriera
## La Società: Generale (stato del club, obiettivi, sponsor e attività), Strutture e conti, Staff e Bacheca.

static var scheda: String = "man"   # man, str, stf, hon
static var sotto: String = "hon"   # nella Bacheca: hon (stagioni), ach (traguardi), rec (record)
static var spiegazioni: Dictionary = {}   # PWA: clInfo. Quali tasti «i» sono aperti
var _nota: String = ""


func _ready() -> void:
	if not CarrieraApp.attiva():
		Navigazione.apri.call_deferred("res://app/schermate/carriera_slot.tscn")
		return
	sezione = "club"
	costruisci("Società")
	aiuto("Strutture")
	_mostra()
	fumetto.call_deferred("club")


func _mostra() -> void:
	svuota()
	var sv: StatoCarriera = CarrieraApp.sv
	if _nota != "":   # il saldo e' nella barra in alto
		corpo.add_child(TemaPixel.etichetta(_nota, 18, TemaPixel.ACCENT))
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	for t in [["man", "Generale"], ["str", "Strutture e conti"], ["stf", "Staff"], ["hon", "Bacheca"]]:
		var b: Button = TemaPixel.pulsante(t[1], "acceso" if scheda == t[0] else "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func() -> void:
			scheda = t[0]
			_mostra())
		tabs.add_child(b)
	corpo.add_child(tabs)
	var scorri: ScrollContainer = ScrollContainer.new()
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corpo.add_child(scorri)
	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scorri.add_child(col)
	match scheda:
		"man":
			_societa(col, sv)
		"str":
			_strutture(col, sv)
		"stf":
			_staff(col, sv)
		"hon":
			var sub: HBoxContainer = HBoxContainer.new()
			sub.add_theme_constant_override("separation", 6)
			for t in [["hon", "Stagioni"], ["ach", "Traguardi"], ["rec", "Record"]]:
				var b2: Button = TemaPixel.pulsante(t[1], "acceso" if sotto == t[0] else "sec")
				b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b2.add_theme_font_size_override("font_size", 17)
				b2.pressed.connect(func() -> void:
					sotto = t[0]
					_mostra())
				sub.add_child(b2)
			col.add_child(sub)
			match sotto:
				"hon":
					col.add_child(BachecaCarriera.stagioni(sv))
					col.add_child(BachecaCarriera.trofei(sv))
					col.add_child(BachecaCarriera.albo(sv))
				"ach":
					col.add_child(BachecaCarriera.traguardi(sv))
				_:
					col.add_child(BachecaCarriera.record(sv))


## Un titolo di sezione col tasto «i»: le spiegazioni lunghe stanno dietro, per non riempire la schermata (PWA: inf).
func _titolo_con_info(col: VBoxContainer, titolo: String, chiave: String, testi: Array) -> void:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	var l: Label = PezziClub.titolo_pixel(titolo)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(l)
	var i: Button = TemaPixel.pulsante("i", "acceso" if spiegazioni.has(chiave) else "sec")
	i.add_theme_font_size_override("font_size", 15)
	i.name = "info_" + chiave
	i.custom_minimum_size = Vector2(34, 30)
	i.pressed.connect(func() -> void:
		if not spiegazioni.erase(chiave):
			spiegazioni[chiave] = true
		_mostra())
	r.add_child(i)
	col.add_child(r)
	if spiegazioni.has(chiave):
		for t in testi:
			_testo(col, str(t), TemaPixel.MUTE, 14)


## PWA: la card «Societa'» di renderClub: il saldo e le barre di tifosi, reputazione, morale (con la faccina dello spogliatoio) e affiatamento.
func _stato_club(col: VBoxContainer, sv: StatoCarriera) -> void:
	_titolo_con_info(col, "Società", "soc", [])
	var cassa: HBoxContainer = HBoxContainer.new()
	cassa.add_theme_constant_override("separation", 12)
	cassa.add_child(PezziClub.valore("Saldo"))
	var quanto: Label = PezziClub.valore("%d %s" % [sv.cash, TraduzioneGioco.MONETA])
	quanto.add_theme_font_size_override("font_size", 20)
	quanto.add_theme_color_override("font_color", TemaPixel.BAD_TESTO if sv.cash < 0 else TemaPixel.ACCENT)
	cassa.add_child(quanto)
	col.add_child(cassa)
	var tifosi: float = Tifosi.fans_of(sv)
	col.add_child(PezziClub.barra("Tifosi", tifosi, Color("#ff9a3a"), PezziClub.valore("%d%%" % int(Js.arrotonda(tifosi)))))
	col.add_child(PezziClub.barra("Reputazione", float(sv.rep), Color("#ffd23f"), PezziClub.valore("%d" % int(Js.arrotonda(float(sv.rep))))))
	col.add_child(PezziClub.barra("Morale", float(sv.mor), RiquadriCasa.colore_morale(float(sv.mor)), PezziClub.valore("%d" % int(Js.arrotonda(float(sv.mor))))))
	col.add_child(PezziClub.barra("Affiatamento", float(sv.chem), Color("#5ac8ff"), PezziClub.valore("%d" % int(Js.arrotonda(float(sv.chem))))))


## PWA: la pagina «Strutture» di renderClub: la card delle tre strutture e, accanto, il bilancio previsionale.
func _strutture(pagina: VBoxContainer, sv: StatoCarriera) -> void:
	var griglia: GridContainer = _griglia(pagina)
	var sinistra: VBoxContainer = VBoxContainer.new()
	sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sinistra.add_theme_constant_override("separation", 3)
	griglia.add_child(sinistra)
	var col: VBoxContainer = PezziClub.scheda("Strutture")
	sinistra.add_child(col.get_parent())
	var prima: bool = true
	for k in Economia.FAC:
		if not prima:
			var linea: ColorRect = ColorRect.new()
			linea.color = Color(0, 0, 0, 0.35)
			linea.custom_minimum_size = Vector2(0, 2)
			col.add_child(linea)
		prima = false
		col.add_child(_struttura(sv, k))
	var man: int = Economia.fac_upkeep(sv)
	if man > 0:
		_testo(col, "Manutenzione %d %s a partita." % [man, "credito" if man == 1 else "crediti"], TemaPixel.MUTE, 14)
	if not RegolePwa.solo_pwa and Economia.strutture_complete(sv):
		_preparazione(col, sv)
	var conti: Button = TemaPixel.pulsante("Conti delle partite", "sec")
	conti.name = "mostra_conti"
	conti.add_theme_font_size_override("font_size", 17)
	conti.pressed.connect(func() -> void:
		var elenco: VBoxContainer = finestra("Conti delle partite", "", minf(570, get_viewport_rect().size.x - 60))
		_conti_partite(elenco, sv)
		var chiudi: Button = TemaPixel.pulsante("Chiudi", "go")
		chiudi.pressed.connect(chiudi_finestra)
		elenco.add_child(chiudi))
	sinistra.add_child(conti)
	var bil: VBoxContainer = PezziClub.scheda("Bilancio previsionale")
	griglia.add_child(bil.get_parent())
	_bilancio(bil, sv)


## Opzione facoltativa disponibile dopo il quindicesimo miglioramento.
func _preparazione(col: VBoxContainer, sv: StatoCarriera) -> void:
	var resa: String = "Fino a fine stagione le sedute rendono il 25% in più per gli Under 22 e il 15% in più per gli altri."
	if Economia.preparazione_attiva(sv):
		_testo(col, "Preparazione personalizzata attiva", TemaPixel.INK, 16)
		_testo(col, resa, TemaPixel.MUTE, 14)
		return
	if not Stagione.regular_phase(sv):
		_testo(col, "Puoi finanziare la preparazione durante la stagione regolare.", TemaPixel.MUTE, 14)
		return
	var costo: int = Economia.costo_preparazione(sv)
	var b: Button = TemaPixel.pulsante("Preparazione · %d" % costo, "sec")
	b.name = "preparazione_club"
	b.disabled = not Economia.puo_preparare(sv)
	b.add_theme_font_size_override("font_size", 16)
	b.pressed.connect(func() -> void:
		var saldo: int = sv.cash - costo
		var righe: Array = [_riga("Costo", "%d crediti" % costo), _riga("Saldo dopo", str(saldo), TemaPixel.BAD_TESTO if saldo < 30 else TemaPixel.INK)]
		conferma("Preparazione personalizzata", resa, "Finanzia", false, func() -> void:
			if Economia.finanzia_preparazione(sv):
				_nota = "Preparazione personalizzata attiva"
				CarrieraApp.salva()
			_mostra(), righe))
	col.add_child(b)
	_testo(col, resa, TemaPixel.MUTE, 14)


## PWA: .fbar. Nome, tacche del livello e «Migliora», sotto la descrizione.
func _struttura(sv: StatoCarriera, k: String) -> Control:
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 10)
	v.add_child(r)
	var nome: Label = TemaPixel.etichetta(str(Economia.FAC[k][0]), 17, TemaPixel.INK)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(nome)
	r.add_child(PezziClub.tacche(sv.fac_lv(k), Economia.FAC_MAX))
	var costo: int = Economia.fac_cost(sv, k)
	var b: Button = TemaPixel.pulsante("Migliora · %d" % costo if costo > 0 else "Massimo", "sec")
	b.name = "migliora_" + str(k)
	b.custom_minimum_size = Vector2(96, 36)
	b.add_theme_font_size_override("font_size", 15)
	b.disabled = costo == 0 or sv.cash < costo
	b.pressed.connect(func() -> void: _chiedi_miglioria(sv, k))
	r.add_child(b)
	_testo(v, str(Economia.FAC[k][1]) + ".", TemaPixel.MUTE, 14)
	if k == "stad":
		_testo(v, "%d posti." % EconomiaPartita.stad_cap(sv, CarrieraApp.ctx), TemaPixel.INK, 14)
	return v


## PWA: la conferma di una struttura (data-fac): livello, costo, saldo dopo e che cosa cambia.
func _chiedi_miglioria(sv: StatoCarriera, k: String) -> void:
	var costo: int = Economia.fac_cost(sv, k)
	if costo <= 0 or sv.cash < costo:
		_mostra()
		return
	var lv: int = sv.fac_lv(k)
	var righe: Array = [_riga("Livello", "%d → %d" % [lv, lv + 1]), _riga("Costo", "%d crediti" % costo), _riga("Saldo dopo", str(sv.cash - costo), TemaPixel.BAD if sv.cash - costo < 30 else TemaPixel.INK)]
	if k == "stad":
		righe.append(_riga("Posti", "%d → %d" % [EconomiaPartita.stad_cap(sv, CarrieraApp.ctx), EconomiaPartita.stad_cap(sv, CarrieraApp.ctx, lv + 1)]))
	elif Economia.fac_upkeep(sv, str(k)) != Economia.fac_upkeep(sv):
		righe.append(_riga("Manutenzione a partita", "%d → %d" % [Economia.fac_upkeep(sv), Economia.fac_upkeep(sv, str(k))]))
	conferma("Migliorare %s?" % Economia.FAC[k][0], str(Economia.FAC[k][1]) + ".", "Migliora per %d" % costo, false, func() -> void:
		if Economia.buy_fac(sv, k):
			_nota = "%s al livello %d." % [Economia.FAC[k][0], sv.fac_lv(k)]
			CarrieraApp.salva()
		_mostra(), righe)


## PWA: staffHTML(inf). Una card sola con i tre ruoli affiancati.
func _staff(pagina: VBoxContainer, sv: StatoCarriera) -> void:
	var col: VBoxContainer = PezziClub.scheda("")
	pagina.add_child(col.get_parent())
	_titolo_con_info(col, "Staff tecnico", "stf", ["Il contratto resta attivo finché lo rescindi o cambi persona. Paghi gli stipendi durante il campionato."])
	if Staff.STAFF_ORDINE.all(func(k: String) -> bool: return sv.staff_lv(k) == 0):   # solo app: a staff vuoto un consiglio su chi assumere per primo
		_testo(col, "Da dove cominciare: il Preparatore atletico fa rendere di più ogni allenamento; il Fisioterapista conviene quando gli infortuni pesano.", TemaPixel.ACCENT, 15)
	var griglia: HBoxContainer = HBoxContainer.new()
	griglia.add_theme_constant_override("separation", 8)
	col.add_child(griglia)
	for k in Staff.STAFF_ORDINE:
		griglia.add_child(_ruolo(sv, k))
	_testo(col, "Stipendi dello staff · %d crediti a stagione" % Staff.season_wage(sv), TemaPixel.MUTE, 14)


## PWA: staffCardHTML(k). Posto vacante col bordo smorzato, oppure la persona con volto, tacche, effetto, specialita' e i due tasti.
func _ruolo(sv: StatoCarriera, k: String) -> Control:
	var s: Variant = Staff.person(sv, k)
	var lv: int = sv.staff_lv(k)
	var occupato: bool = s != null and lv >= 1
	var v: VBoxContainer = PezziClub.scheda_persona(occupato)
	var testa: HBoxContainer = HBoxContainer.new()
	testa.add_theme_constant_override("separation", 8)
	v.add_child(testa)
	testa.add_child(PezziClub.volto((s as Dictionary).get("lk") if occupato else null))
	var nomi: VBoxContainer = VBoxContainer.new()
	nomi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nomi.add_theme_constant_override("separation", 2)
	testa.add_child(nomi)
	_testo(nomi, str(s["n"]) if occupato else str(Staff.STAFF[k]["n"]), TemaPixel.INK, 16)
	if not occupato:
		_testo(nomi, "Posto vacante", TemaPixel.MUTE, 14)
		_testo(v, str(Staff.STAFF[k]["d"]), TemaPixel.MUTE, 14)
	else:
		var ruolo: HFlowContainer = HFlowContainer.new()
		for t in [str(Staff.STAFF[k]["n"]), "%d anni" % int(s["a"])]:
			ruolo.add_child(PezziClub.valore(t))
			(ruolo.get_child(-1) as Label).add_theme_font_size_override("font_size", 15)
		nomi.add_child(ruolo)
		var aperto: bool = spiegazioni.has("s" + k)
		if k != "ana":
			var info: Button = TemaPixel.pulsante("i", "acceso" if aperto else "sec")
			info.name = "info_s" + k
			info.custom_minimum_size = Vector2(30, 28)
			info.add_theme_font_size_override("font_size", 14)
			info.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			info.pressed.connect(func() -> void:
				if not spiegazioni.erase("s" + k):
					spiegazioni["s" + k] = true
				_mostra())
			testa.add_child(info)
		var livello: HBoxContainer = HBoxContainer.new()
		livello.add_theme_constant_override("separation", 8)
		livello.add_child(PezziClub.tacche(lv, Staff.STAFF_MAX))
		livello.add_child(PezziClub.valore("Livello %d" % lv))
		livello.add_child(SegniGiocatore.umore(Staff.mood_key(sv)))
		v.add_child(livello)
		# una frase sola, come nel paragrafo della web: cosi' si traduce intera
		var vecchio: String = " Il vecchio stipendio vale fino a fine stagione." if Staff.vecchio_stipendio(sv, k) != 0 else ""
		_testo(v, "%s. %d crediti a stagione.%s" % [_passo_staff(k, lv), Staff.annual(sv, k), vecchio], TemaPixel.MUTE, 14)
		var tr: String = str(s.get("tr", ""))
		if tr != "":
			_testo(v, "Specialità", TemaPixel.INTESTAZIONE, 13)
			_testo(v, str(Staff.STAFF_TR[tr]["n"]), TemaPixel.ACCENT, 15)
			_testo(v, str(Staff.STAFF_TR[tr]["d"]) + ".", TemaPixel.ACCENT, 13)
		if aperto and k != "ana":
			for passo in (Staff.STAFF[k]["steps"] as Array).slice(0, lv):
				_testo(v, str(passo) + ".", TemaPixel.MUTE, 13)
	if k == "ana" and not RegolePwa.solo_pwa:   # solo app: che cosa da' davvero l'analista, con i numeri delle partite simulate
		if sv.staff_lv("ana") > 0:
			var r: Dictionary = Tattica.riepilogo_analista(sv)
			if int(r["rivali"]) > 0:
				_testo(v, "Vantaggio nelle partite simulate: in media +%s di forza, al massimo +%s (su una forza di squadra di circa %d)." % [str(snappedf(r["medio"], 0.01)).replace(".", ","), str(snappedf(r["massimo"], 0.01)).replace(".", ","), int(Forza.squad_level(sv))], TemaPixel.MUTE, 13)
		_testo(v, "Aiuta, ma non decide le partite: conta molto di più la forza della rosa.", TemaPixel.MUTE, 13)
	var spazio: Control = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spazio)
	var bottoni: HBoxContainer = HBoxContainer.new()
	bottoni.add_theme_constant_override("separation", 6)
	v.add_child(bottoni)
	var scelte: Array = [["Cambia", func() -> void: _candidati(sv, k)], ["Rescindi", func() -> void: _chiedi_rescissione(sv, k)]] if occupato else [["Scegli chi assumere", func() -> void: _candidati(sv, k)]]
	for x in scelte:
		var b: Button = TemaPixel.pulsante(x[0], "sec")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(x[1])
		bottoni.add_child(b)
	return v.get_parent()


## Una riga di tabella: la voce a sinistra, il valore a destra.
func _riga(voce: String, valore: String, colore: Color = TemaPixel.INK) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", 12)
	var a: Label = TemaPixel.etichetta(voce, 15, colore)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(a)
	r.add_child(TemaPixel.etichetta(valore, 15, colore))
	return r


## Le righe di un preventivo (PWA: staffQuoteHTML).
func _preventivo(sv: StatoCarriera, k: String, level: int, cost: int) -> Array:
	var righe: Array = Bilancio.staff_quote(sv, CarrieraApp.ctx, k, level, cost).map(func(x: Array) -> Control: return _riga(str(x[0]), "%d crediti" % int(x[1]), TemaPixel.BAD if int(x[1]) < 0 else TemaPixel.INK))
	var rosso: String = "" if RegolePwa.solo_pwa or cost == 0 else Bilancio.avviso_rosso(sv, CarrieraApp.ctx, float(cost - Staff.remaining(sv, k)))
	if rosso != "":   # solo app: prima di firmare si vede fra quante partite i conti andrebbero in rosso
		var avviso: Label = TemaPixel.etichetta(rosso, 15, TemaPixel.BAD_TESTO)
		avviso.name = "avviso_rosso"
		avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		righe.append(avviso)
	return righe


func _chiedi_rescissione(sv: StatoCarriera, k: String) -> void:
	var s: Variant = Staff.person(sv, k)
	if s == null:
		return
	conferma("Rescindere il contratto?", "%s lascia il club. Il ruolo di %s resta vacante." % [s["n"], str(Staff.STAFF[k]["n"]).to_lower()], "Rescindi", true, func() -> void:
		if Staff.leave(sv, k):
			CarrieraApp.salva()
		_mostra(), _preventivo(sv, k, 0, 0))


func _candidati(sv: StatoCarriera, k: String) -> void:
	var vecchio: Variant = Staff.person(sv, k)
	var col: VBoxContainer = finestra("Assumi: %s" % Staff.STAFF[k]["n"], "", 640.0)
	if vecchio != null and sv.staff_lv(k) >= 1:
		_testo(col, "Chi assumi prende il posto di %s." % vecchio["n"], TemaPixel.MUTE, 15)
	_testo(col, str(Staff.STAFF[k]["d"]), TemaPixel.MUTE, 15)
	_testo(col, "Saldo: %d." % sv.cash, TemaPixel.MUTE, 15)
	var lista: Array = Staff.cands(sv, k)
	var schede: HBoxContainer = HBoxContainer.new()
	schede.add_theme_constant_override("separation", 8)
	col.add_child(schede)
	for i in lista.size():
		schede.add_child(_candidato(sv, k, i, lista[i]))
	var r: HBoxContainer = HBoxContainer.new()
	var nuovi: Button = TemaPixel.pulsante("Altri candidati · %d" % Staff.STAFF_RENEW, "sec")
	nuovi.disabled = sv.cash < Staff.STAFF_RENEW
	nuovi.pressed.connect(func() -> void:
		Staff.renew(sv, k)
		CarrieraApp.salva()
		_candidati(sv, k))
	r.add_child(nuovi)
	var chiudi: Button = TemaPixel.pulsante("Chiudi", "sec")
	chiudi.pressed.connect(func() -> void:
		chiudi_finestra()
		_mostra())
	r.add_child(chiudi)
	col.add_child(r)


## La scheda di un candidato (PWA: renderHire): nome, eta', livello e che cosa fa, specialita', stipendio e «Assumi · firma».
func _candidato(sv: StatoCarriera, k: String, i: int, c: Dictionary) -> Control:
	var p: PanelContainer = TemaPixel.pannello()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	var lv: int = int(c["lv"])
	var costo: int = Staff.hire_cost(sv, k, lv)
	_testo(v, str(c["n"]), TemaPixel.INK, 16)
	_testo(v, "livello %d · %d anni" % [lv, int(c["a"])], TemaPixel.INK, 14)
	_testo(v, str(_passo_staff(k, lv)), TemaPixel.MUTE, 14)
	var tr: String = str(c.get("tr", ""))
	if tr != "":
		_testo(v, str(Staff.STAFF_TR[tr]["n"]), TemaPixel.ACCENT, 14)
		_testo(v, str(Staff.STAFF_TR[tr]["d"]), TemaPixel.ACCENT, 13)
	_testo(v, "%d crediti a stagione" % Staff.annual(sv, k, lv), TemaPixel.MUTE, 14)
	var spazio: Control = Control.new()
	spazio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spazio)
	var b: Button = TemaPixel.pulsante("Assumi · %d" % costo, "go")
	b.name = "assumi_%d" % i
	b.disabled = sv.cash < costo
	b.pressed.connect(func() -> void: _chiedi_assunzione(sv, k, i))
	v.add_child(b)
	return p


## PWA: la conferma di un'assunzione (hireList): che cosa fa il livello e quanto resta in cassa. «Annulla» torna ai candidati.
func _chiedi_assunzione(sv: StatoCarriera, k: String, i: int) -> void:
	var c: Dictionary = Staff.cands(sv, k)[i]
	var lv: int = int(c["lv"])
	var costo: int = Staff.hire_cost(sv, k, lv)
	var righe: Array = [_riga("Livello %d" % lv, str(_passo_staff(k, lv)), TemaPixel.ACCENT)]
	righe.append_array(_preventivo(sv, k, lv, costo))
	if sv.staff_lv(k) > 0:
		righe.append(TemaPixel.etichetta("Chi ricopre ora il ruolo lascia il posto.", 15, TemaPixel.MUTE))
	conferma("Assumere %s?" % c["n"], "", "Assumi per %d" % costo, false, func() -> void:
		_nota = Staff.hire(sv, k, i)
		CarrieraApp.salva()
		_mostra(), righe)


static func _passo_staff(k: String, lv: int) -> String:
	if k != "ana":
		return str(Staff.STAFF[k]["steps"][lv - 1])
	return ["Più opzioni tattiche", "Più varietà in attacco e in difesa", "Preparazione tattica completa e consigli per i derby"][lv - 1]


func _testo(col: VBoxContainer, t: String, colore: Color = TemaPixel.INK, dim: int = 16) -> Label:
	var l: Label = TemaPixel.etichetta(t, dim, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l)
	return l


## PWA: .cgrid, due colonne di riquadri.
func _griglia(pagina: VBoxContainer) -> GridContainer:
	var griglia: GridContainer = GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 10)
	griglia.add_theme_constant_override("v_separation", 10)
	pagina.add_child(griglia)
	return griglia


func _colonne_societa(pagina: VBoxContainer) -> GridContainer:
	var griglia := _griglia(pagina)
	griglia.resized.connect(func() -> void: griglia.columns = 2 if griglia.size.x >= 570.0 else 1)
	return griglia


func _spiegazioni_societa(pagina: VBoxContainer, sv: StatoCarriera) -> void:
	var ctx: ContestoCarriera = CarrieraApp.ctx
	var manutenzione: int = Economia.fac_upkeep(sv)
	var conti := _colonne_societa(pagina)
	conti.name = "info_conti"
	var entrate := PezziClub.scheda("Entrate")
	var uscite := PezziClub.scheda("Uscite")
	for sezione in [entrate, uscite]:
		sezione.add_theme_constant_override("separation", 7)
		conti.add_child(sezione.get_parent())
	_testo(entrate, "In casa incassi i biglietti: lo stadio ha %d posti e i tifosi, la posta in gioco e la forma decidono quanti ne riempi." % EconomiaPartita.stad_cap(sv, ctx), TemaPixel.INK, 17)
	_testo(entrate, "Lo sponsor paga durante il campionato. La lega premia ogni vittoria, di più nelle partite importanti.", TemaPixel.INK, 17)
	_testo(uscite, "Gli stipendi costano %d a partita%s." % [Economia.wage_bill(sv), ", la manutenzione delle strutture %d" % manutenzione if manutenzione > 0 else ""], TemaPixel.INK, 17)
	_testo(uscite, "In trasferta niente biglietti e %d di viaggio; in campo neutro (tornei, finali) i biglietti si dividono a metà." % EconomiaPartita.travel_cost(sv, ctx), TemaPixel.INK, 17)
	_testo(pagina, "La reputazione decide chi accetta di venire; morale e affiatamento spostano un poco la forma dei tuoi in partita.", TemaPixel.MUTE, 17)


func _societa(pagina: VBoxContainer, sv: StatoCarriera) -> void:
	var griglia := _colonne_societa(pagina)
	var sinistra := VBoxContainer.new()
	var destra := VBoxContainer.new()
	for lato in [sinistra, destra]:
		lato.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lato.add_theme_constant_override("separation", 6)
		griglia.add_child(lato)
	var col := PezziClub.scheda("")
	sinistra.add_child(col.get_parent())
	col.add_theme_constant_override("separation", 5)
	_stato_club(col, sv)
	# avviso del rosso (PWA: redNoteHTML)
	if sv.cash < 0:
		var volte: int = int((sv.d.get("red", {}) as Dictionary).get("n", 0)) if sv.d.get("red") is Dictionary else 0
		var resta: int = maxi(0, EconomiaPartita.red_limit(sv) - volte)
		var tempo: String = "La dirigenza può intervenire alla prossima verifica." if resta == 0 else ("Resta una partita prima dell’esonero." if resta == 1 else "Restano %d partite prima dell’esonero." % resta)
		_testo(col, "Saldo in rosso di %d crediti. %s Per rientrare puoi cedere dalla rosa o incassare con le prossime partite." % [absi(sv.cash), tempo], TemaPixel.BAD, 15)
		var rosa: Button = TemaPixel.pulsante("Apri la rosa", "sec")
		rosa.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/carriera_rosa.tscn"))
		col.add_child(rosa)
	var sponsor := PezziClub.scheda("Sponsor e obiettivo")
	sponsor.add_theme_constant_override("separation", 6)
	destra.add_child(sponsor.get_parent())
	_sponsor(sponsor, sv)
	if spiegazioni.has("soc"):
		_spiegazioni_societa(pagina, sv)
	var obiettivi := PezziClub.scheda("Obiettivi dei giocatori")
	sinistra.add_child(obiettivi.get_parent())
	_obiettivi_giocatori(obiettivi, sv)
	var attivita: VBoxContainer = PezziClub.scheda("Attività di squadra")
	var pannello_attivita := attivita.get_parent() as PanelContainer
	pannello_attivita.add_theme_stylebox_override("panel", TemaPixel.riquadro(RiquadriCasa.FONDO, TemaPixel.LINE, 2, Vector2(10, 8)))
	attivita.add_theme_constant_override("separation", 6)
	destra.add_child(pannello_attivita)
	_attivita_squadra(attivita, sv)


func _sponsor(col: VBoxContainer, sv: StatoCarriera) -> void:
	var sp: Variant = sv.d.get("sp")
	var ob: Variant = sv.d.get("obj")
	if sp is Dictionary and sp.get("k"):
		col.add_child(PezziClub.striscia_sponsor(str(sp.get("name", ""))))
		_testo(col, "Bonus: %d %s a partita di campionato" % [int(sp["fix"]), "credito" if int(sp["fix"]) == 1 else "crediti"])
		if ob is Dictionary:
			_testo(col, "Obiettivo del contratto: %s (%d crediti)%s" % [ob["txt"], int(ob["reward"]), (" · Titolo (%d crediti)" % int(ob["titleReward"])) if Js.vero(ob.get("titleReward")) else ""])
	else:
		_testo(col, "Sponsor da scegliere.")
		if sp is Dictionary and sp.get("off") is Array and sv.d.get("evt") == null:
			var b: Button = TemaPixel.pulsante("Scegli lo sponsor", "go")
			b.pressed.connect(func() -> void: Navigazione.apri("res://app/schermate/carriera_home.tscn"))
			col.add_child(b)
	var chal: Variant = sv.d.get("chal")
	if chal is Dictionary:
		col.add_child(PezziClub.titolo_pixel("Sfida della dirigenza"))
		_testo(col, Dinamica.chal_txt(sv))
		_testo(col, ("Riuscita: premio incassato." if Js.vero(chal.get("won")) else "Non riuscita in questa stagione.") if Js.vero(chal.get("done")) else "Facoltativa: %d crediti e reputazione se riesce, niente se non riesce." % int(chal.get("reward", 0)), TemaPixel.MUTE, 14)


func _obiettivi_giocatori(col: VBoxContainer, sv: StatoCarriera) -> void:
	var con_obiettivo: Array = sv.squad.filter(func(p: Dictionary) -> bool: return p.get("goal") is Dictionary and int(p["goal"].get("s", -1)) == sv.season)
	if con_obiettivo.is_empty():
		_testo(col, "Nessun obiettivo in questa stagione.", TemaPixel.MUTE, 15)
	for p in con_obiettivo:
		var g: Dictionary = p["goal"]
		var ok_: bool = ProgressioneClub.goal_ok(p)
		var stato: String = ("OK" if ok_ else "NO") if Js.vero(g.get("done")) else "%d/%d" % [int(Js.arrotonda(ProgressioneClub.goal_cur(p, g["id"]))), int(g["tgt"])]
		_testo(col, "%s  %s: %s%s" % [stato, Notizie.pname(p), ProgressioneClub.goal_txt(g), (" · deluso %d %s" % [int(p["sad"]), "volta" if int(p["sad"]) == 1 else "volte"]) if int(p.get("sad", 0)) > 0 else ""], (TemaPixel.GOOD if ok_ else TemaPixel.BAD) if Js.vero(g.get("done")) else TemaPixel.INK, 15)


func _conti_partite(col: VBoxContainer, sv: StatoCarriera) -> void:
	var fin: Array = (sv.d.get("fin", []) as Array).slice(0, 8)
	if fin.is_empty():
		_testo(col, "Dopo la prima partita qui compaiono i conti di ogni giornata.", TemaPixel.MUTE, 15)
	else:
		var tot: int = 0
		var vt: Dictionary = {"H": "In casa", "A": "In trasferta", "N": "Campo neutro"}
		for x in fin:
			tot += int(x["n"])
			var r: HBoxContainer = HBoxContainer.new()
			var l: Label = TemaPixel.etichetta("%s · %s (%s)" % [Traduttore.sigla("V" if Js.vero(x.get("w")) else "S"), x["o"], Traduttore.tr_testo(vt.get(x.get("v"), ""))], 15, TemaPixel.INK)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(l)
			r.add_child(TemaPixel.etichetta("%+d" % int(x["n"]), 15, TemaPixel.GOOD if int(x["n"]) >= 0 else TemaPixel.BAD))
			col.add_child(r)
		var rt: HBoxContainer = HBoxContainer.new()
		var lt: Label = TemaPixel.etichetta("Ultime %d" % fin.size(), 15, TemaPixel.MUTE)
		lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rt.add_child(lt)
		rt.add_child(TemaPixel.etichetta("%+d" % tot, 16, TemaPixel.GOOD if tot >= 0 else TemaPixel.BAD))
		col.add_child(rt)


func _attivita_squadra(col: VBoxContainer, sv: StatoCarriera) -> void:
	var attesa: int = Economia.attesa_attivita(sv)
	if attesa > 0:
		var avviso: String = Traduttore.tr_testo("Prossima attività tra una partita.") if attesa == 1 else Traduttore.tr_testo("Prossima attività tra %d partite.") % attesa
		_testo(col, avviso, TemaPixel.MUTE, 13)
	for id in Economia.ATTIVITA_SQUADRA:
		var voce: Dictionary = Economia.ATTIVITA_SQUADRA[id]
		var costo: int = Economia.costo_attivita(sv, id)
		var recupero: float = minf(100.0 - sv.chem, float(voce["intesa"]))
		var nome: String = Traduttore.tr_testo(voce["nome"])
		var effetto: String = Traduttore.tr_testo("+%s affiatamento") % String.num(snappedf(recupero, 0.1), 1).trim_suffix(".0").replace(".", ",")
		var prezzo: String = Traduttore.tr_testo("Costo: %d crediti") % costo
		var moneta: String = "%d %s" % [costo, TraduzioneGioco.MONETA]
		var riga: HBoxContainer = HBoxContainer.new()
		riga.add_theme_constant_override("separation", 9)
		riga.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bottone: Button = TemaPixel.pulsante(nome, "sec")
		bottone.add_theme_font_size_override("font_size", 18)
		bottone.custom_minimum_size.y = 34
		bottone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bottone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottone.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bottone.disabled = attesa > 0 or sv.cash < costo or recupero <= 0.0
		bottone.pressed.connect(func() -> void:
			conferma(nome, "%s · %s" % [effetto, prezzo], "Organizza", false, func() -> void:
				if Economia.organizza_attivita(sv, id):
					CarrieraApp.salva()
					_mostra()))
		var importo: Label = PezziClub.valore(moneta)
		importo.add_theme_color_override("font_color", TemaPixel.ACCENT)
		importo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(bottone)
		var dettagli: VBoxContainer = VBoxContainer.new()
		dettagli.add_theme_constant_override("separation", 0)
		dettagli.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dettagli.add_child(importo)
		dettagli.custom_minimum_size.x = 116
		_testo(dettagli, effetto, TemaPixel.GOOD, 14)
		riga.add_child(dettagli)
		col.add_child(riga)


## PWA: budgetHTML(). Che cosa succede ai conti da qui alla fine del campionato.
func _bilancio(col: VBoxContainer, sv: StatoCarriera) -> void:
	var f: Dictionary = Bilancio.budget_forecast(sv, CarrieraApp.ctx)
	if int(f["left"]) == 0:
		_testo(col, "Si calcola durante il campionato." if sv.event == "eu" else ("Stagione regolare conclusa: restano i Play-in e i Nationals." if (Mondo.is_us(sv) and not Js.vero(sv.d.get("done"))) else ("Gironi conclusi: restano le fasi finali." if (Mondo.is_ln(sv) and not Js.vero(sv.d.get("done"))) else "Campionato concluso: i conti ripartono con la nuova stagione.")), TemaPixel.MUTE, 15)
		return
	_testo(col, "Da qui alla fine del campionato: %d %s, con circa il %d%% di vittorie attese." % [int(f["left"]), "partita" if int(f["left"]) == 1 else "partite", int(Js.arrotonda(float(f["winP"]) * 100.0))], TemaPixel.MUTE, 15)
	col.add_theme_constant_override("separation", 1)
	var premio: String = "Premio di classifica (da %d°)" if RegolePwa.solo_pwa else "Premio di classifica (posizione %d)"
	var righe: Array = [["Saldo", float(f["now"])], ["Biglietti attesi", float(f["gate"])], ["Affitti dell’impianto", float(f["rent"])] if float(f["rent"]) != 0.0 else null, ["Sponsor", float(f["spon"])], ["Premi vittoria attesi", float(f["wb"])], ["Trasferte", -float(f["trv"])],
			["Stipendi giocatori", -float(f["wage"])], ["Manutenzione", -float(f["up"])] if float(f["up"]) != 0.0 else null, ["Stipendi staff", -float(f["stf"])], ["Saldo all’ultima giornata", float(f["end"])], [premio % int(f["rank"]), float(f["prize"])],
			["Bonus dello sponsor" + ("" if float(f["obj"]) != 0.0 else " (oggi mancato)"), float(f["obj"])], ["Dopo i premi", float(f["after"])]]
	var dettaglio: VBoxContainer = VBoxContainer.new()
	dettaglio.add_theme_constant_override("separation", 1)
	dettaglio.visible = false
	var mostra: Button = TemaPixel.pulsante(Traduttore.tr_testo("Entrate e spese") + "  ▼", "sec")
	mostra.add_theme_font_size_override("font_size", 16)
	mostra.pressed.connect(func() -> void:
		dettaglio.visible = not dettaglio.visible
		mostra.text = Traduttore.tr_testo("Entrate e spese") + ("  ▲" if dettaglio.visible else "  ▼")
		TemaPixel.stile_pulsante(mostra, "acceso" if dettaglio.visible else "sec")
		mostra.add_theme_font_size_override("font_size", 16))
	var totali: bool = false
	for x in righe:
		if x == null:
			continue
		var r: HBoxContainer = HBoxContainer.new()
		var l: Label = TemaPixel.etichetta(str(x[0]), 15, TemaPixel.INK)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(l)
		r.add_child(TemaPixel.etichetta("%d" % int(Js.arrotonda(x[1])), 15, TemaPixel.GOOD if float(x[1]) >= 0 else TemaPixel.BAD))
		if x[0] == "Saldo all’ultima giornata":
			totali = true
		if x[0] == "Saldo":
			col.add_child(r)
			col.add_child(mostra)
			col.add_child(dettaglio)
		elif totali:
			col.add_child(r)
		else:
			dettaglio.add_child(r)
	if not RegolePwa.solo_pwa:   # solo app: i contratti che scadono cambiano i conti della stagione dopo
		var scadono: Array = sv.squad.filter(func(p: Dictionary) -> bool: return Contratti.in_scadenza(p) and int(p.get("ret", 0)) != 1)
		if not scadono.is_empty():
			_testo(col, "Contratti in scadenza: %d. Rinnovarli alza gli stipendi; lasciarli andare li libera, ma senza incassare nulla." % scadono.size(), TemaPixel.MUTE, 14)
	if float(f["end"]) < 0:
		_testo(col, "Attenzione: a questo ritmo finisci in rosso prima dei premi (niente acquisti e morale in calo). È una stima: cambia con i risultati, gli acquisti e le strutture.", TemaPixel.BAD, 14)
