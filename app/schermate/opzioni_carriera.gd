class_name OpzioniCarriera
extends RefCounted
## La scheda «Carriera» delle Impostazioni, aperte dal menu della carriera (prima era la schermata «Opzioni della carriera»; PWA: #opts e renderOpts in
## 05-avvisi-opzioni-guida-pausa.js): solo cio' che riguarda la carriera aperta. Difficolta' e durata delle partite si cambiano e valgono dalla prossima partita;
## i salvataggi passano da qui («Ripristina la copia precedente», «Esporta su file» e «Importa da file», SalvataggioFile) e si ricomincia con «Nuova carriera».
## Le Impostazioni la caricano per percorso solo quando serve: dal titolo non si portano dietro salvataggi e condivisione.

var _schermata: SchermataImpostazioni
var _esito: String = ""


func _init(schermata: SchermataImpostazioni) -> void:
	_schermata = schermata


## I due riquadri della scheda: «Questa carriera» (difficolta' e durata) e «Salvataggi».
func costruisci(blocchi: HBoxContainer) -> void:
	var sv: StatoCarriera = CarrieraApp.sv
	var questa: VBoxContainer = _schermata.blocco(blocchi, "Questa carriera", 1.25)
	questa.add_theme_constant_override("separation", 3)
	var chi: HFlowContainer = HFlowContainer.new()   # ogni pezzo si traduce da solo
	chi.add_theme_constant_override("h_separation", 5)
	for pezzo in [sv.team, "·", str(Campionato.SERIES_NAME.get(sv.sr, "")), "·", "stagione %d" % sv.season]:
		chi.add_child(TemaPixel.etichetta(pezzo, 16, TemaPixel.MUTE))
	questa.add_child(chi)
	_difficolta(questa, sv)
	_durata(questa, sv)
	_salvataggi(_schermata.blocco(blocchi, "Salvataggi", 1.0))


## La difficolta' si cambia quando si vuole (CarrieraApp.cambia_difficolta): chi comincia in Facile puo' salire senza rifare la carriera.
func _difficolta(dove: VBoxContainer, sv: StatoCarriera) -> void:
	dove.add_child(TemaPixel.etichetta("Difficoltà", 18, TemaPixel.INTESTAZIONE))
	var diff: String = str(sv.d.get("diff")) if Forza.CAR_DIFF.has(str(sv.d.get("diff"))) else "easy"
	_schermata.nota(dove, str(Forza.CAR_DIFF[diff]["txt"]))
	var fisse: GridContainer = _griglia(dove, Forza.CAR_DIFF_ORDINE.size())
	var dinamica: GridContainer = _griglia(dove, 1)   # la Dinamica su una riga sua, sotto le quattro fisse
	for k in Forza.CAR_DIFF_SCELTE:
		var b: Button = _scelta(str(Forza.CAR_DIFF[k]["name"]), k == diff)
		b.name = "diff_%s" % k
		b.pressed.connect(_cambia_difficolta.bind(k))
		(dinamica if k == Forza.DYN else fisse).add_child(b)
	if diff == Forza.DYN:
		_schermata.nota(dove, Forza.dyn_stato(sv))
	_schermata.nota(dove, "Dalla prossima partita. Per i premi conta la difficoltà minima della stagione.")


## A stagione in corso, se il cambio sposta il badge della stagione, prima un avviso (CarrieraApp.avviso_difficolta): cosi' nessuno gioca l'anno in Facile
## e alza solo per la finale credendo di prendere il badge della difficolta' piu' alta.
func _cambia_difficolta(k: String) -> void:
	var cambia: Callable = func() -> void:
		CarrieraApp.cambia_difficolta(k)
		_schermata.ridisegna()
	var avviso: String = CarrieraApp.avviso_difficolta(k)
	if avviso == "":
		cambia.call()
		return
	_schermata.conferma("Badge di questa stagione", avviso, "Passa a %s" % Forza.CAR_DIFF[k]["name"], false, cambia)


func _durata(dove: VBoxContainer, sv: StatoCarriera) -> void:
	dove.add_child(TemaPixel.etichetta("Durata delle partite", 18, TemaPixel.INTESTAZIONE))
	var lungo: int = Forza.car_len(sv)
	var opzioni: Array = Durata.scelte()
	var r: GridContainer = _griglia(dove, opzioni.size())
	for o in opzioni:
		var n: int = o[0]
		var b: Button = _scelta(o[1], n == lungo)
		b.name = "durata_%d" % n
		b.pressed.connect(func() -> void:
			CarrieraApp.sv.d["len"] = n
			CarrieraApp.salva()
			_schermata.ridisegna())
		r.add_child(b)
	_schermata.nota(dove, "Dalla prossima partita per tutti, simulazioni incluse. Esperienza invariata.")


func _salvataggi(dove: VBoxContainer) -> void:
	_schermata.nota(dove, "Il backup include tutte le carriere e le modalità salvate. Profilo online e impostazioni restano sul dispositivo.")
	var r: GridContainer = _griglia(dove, 1)
	for v in [["slot", "Scegli lo slot", func() -> void: _schermata.esci_verso("res://app/schermate/carriera_slot.tscn")],
			["esporta", "Esporta su file", _esporta], ["importa", "Importa da file", _importa], ["ripristina", "Ripristina la copia precedente", _ripristina]]:
		var b: Button = _scelta(v[1], false)
		b.name = v[0]
		b.pressed.connect(v[2])
		r.add_child(b)
	if _esito != "":
		var esito: Label = TemaPixel.etichetta(_esito, 16, TemaPixel.ACCENT)
		esito.name = "esito"
		esito.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dove.add_child(esito)
	var spazio: Control = Control.new()   # «Nuova carriera» staccata dalle altre: cancella una scelta, non e' un salvataggio
	spazio.custom_minimum_size.y = 10
	dove.add_child(spazio)
	var nuova: Button = TemaPixel.pulsante("Nuova carriera", "pericolo")
	nuova.name = "nuova_carriera"
	nuova.add_theme_font_size_override("font_size", 17)
	nuova.pressed.connect(_ricomincia)
	dove.add_child(nuova)


func _ripristina() -> void:
	_schermata.conferma("Ripristina la copia precedente", "Conferma: torna al salvataggio precedente", "Ripristina", true, func() -> void:
		var errore: String = CarrieraApp.ripristina_copia()
		_esito = errore if errore != "" else "Copia precedente ripristinata."
		_schermata.ridisegna())


## PWA: exportSave.
func accesso(dove: VBoxContainer) -> void:
	var b: Button = TemaPixel.pulsante("Importa da file", "sec")
	b.name = "importa"
	b.pressed.connect(_importa)
	dove.add_child(b)
	if _esito != "":
		_schermata.nota(dove, _esito)


func _esporta() -> void:
	var percorso: String = Condivisione.prepara(SalvataggioFile.NOME)
	var errore: String = "Esportazione non riuscita su questo dispositivo."
	if SalvataggioFile.esporta(percorso) == OK:
		if OS.get_name() == "iOS":
			_schermata.conferma("Backup di Pixel Ultimate", "Copia il backup come testo e conservalo in un file privato. Per ripristinarlo, scegli Importa e incolla il testo.", "Copia", false, func() -> void:
				_esito = Condivisione.copia_testo(percorso)
				_schermata.ridisegna())
			return
		var r: Dictionary = Condivisione.condividi(percorso, "Backup di Pixel Ultimate")
		if r["condiviso"]:
			errore = "Backup pronto: scegli dove mandarlo o conservarlo."
		elif r["errore"] == "":
			errore = "Su questo dispositivo la condivisione non è disponibile. File salvato in: %s" % r["percorso"]
	_esito = errore
	_schermata.ridisegna()


func _importa() -> void:
	if OS.get_name() == "iOS" and not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		_schermata.conferma("Importa da file", "Copia il testo del backup, poi tocca Incolla per esaminarlo.", "Incolla", false, func() -> void:
			_anteprima(SalvataggioFile.leggi_testo(DisplayServer.clipboard_get())))
		return
	if not Condivisione.scegli_file(_file_scelto):
		_esito = "Su questo dispositivo non si può scegliere un file."
		_schermata.ridisegna()


## PWA: previewSaveImport: cosa c'e' nel file, dove metterlo e la conferma.
func _file_scelto(percorso: String) -> void:
	_anteprima(SalvataggioFile.leggi(percorso))


func _anteprima(backup: Dictionary) -> void:
	if not backup["ok"]:
		_esito = str(backup["errore"])
		_schermata.ridisegna()
		return
	var scelta: StatoCarriera = backup["slots"][backup["slot"]]
	var righe: Array = [_riga_testo("%s · stagione %d" % [scelta.team, scelta.season])]
	for n in backup["slots"]:
		var c: StatoCarriera = backup["slots"][n]
		righe.append(_riga_testo("Slot %d · %s · stagione %d" % [n, c.team, c.season]))
	righe.append(_riga_testo("Destinazione"))
	var destinazione: OptionButton = OptionButton.new()
	destinazione.name = "destinazione"
	var elenco: Array = ArchivioCarriera.elenco()
	for n in range(1, ArchivioCarriera.SLOT + 1):
		var info: Dictionary = elenco[n - 1]
		destinazione.add_item("Slot %d · %s" % [n, str(info.get("team", "vuoto"))], n)
	if backup["slots"].size() > 1:
		destinazione.add_item("Tutti gli slot presenti nel file", 0)
	destinazione.select(destinazione.get_item_index(clampi(CarrieraApp.slot, 1, ArchivioCarriera.SLOT)))
	righe.append(destinazione)
	var altre: CheckBox = null
	var nomi: Array = SalvataggioFile.nomi_altre(backup)
	if not nomi.is_empty():
		altre = CheckBox.new()
		altre.name = "anche_altre"
		altre.text = "Ripristina anche le altre modalità"
		righe.append(altre)
		righe.append(_riga_testo(", ".join(nomi.map(func(n: String) -> String: return _schermata.tr(n)))))
	_schermata.conferma("Importare il salvataggio?", "Gli slot selezionati e le eventuali modalità spuntate saranno sostituiti.", "Importa", true, func() -> void:
		var dove: int = destinazione.get_selected_id()
		var errore: String = SalvataggioFile.importa(backup, dove, dove == 0, altre != null and altre.button_pressed)
		if errore == "":
			var sv: StatoCarriera = CarrieraApp.sv
			_esito = "Carriera importata: %s · stagione %d." % [sv.team, sv.season]
		else:
			_esito = errore
		_schermata.ridisegna(), righe)


func _riga_testo(testo: String) -> Label:
	var l: Label = TemaPixel.etichetta(testo, 16, TemaPixel.MUTE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## PWA: il gestore di «hNew». La carriera vecchia resta finche' non si comincia e si salva quella nuova.
func _ricomincia() -> void:
	_schermata.conferma("Sostituire la carriera?", "La sostituzione avviene quando inizi e salvi la nuova carriera.", "Scegli la nuova squadra", true, func() -> void:
		_schermata.esci_verso("res://app/schermate/carriera_squadra.tscn"))


func _griglia(dove: VBoxContainer, colonne: int) -> GridContainer:
	var r: GridContainer = GridContainer.new()
	r.columns = colonne
	r.add_theme_constant_override("h_separation", 4)
	r.add_theme_constant_override("v_separation", 4)
	dove.add_child(r)
	return r


## Un tasto di scelta come quelli delle altre schede: acceso quello in uso.
func _scelta(testo: String, acceso: bool) -> Button:
	var b: Button = TemaPixel.pulsante(testo, "acceso" if acceso else "sec")
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 17)
	return b
