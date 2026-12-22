class_name TraduzioneGioco
extends Translation
## Le scritte del gioco viste da Godot: le etichette e i pulsanti chiedono la loro al TranslationServer, che passa da qui. Nell'ordine della PWA:
## forma femminile nelle schermate Women -> traduzione (testo intero o modello) -> moneta al posto di «crediti».

## Il segnaposto della moneta: il carattere che i font del gioco disegnano con MonetaPixel.
const MONETA: String = ""

static var _insufficienti: RegEx = null
static var _crediti: RegEx = null
static var _decimali: RegEx = null
static var _due_punti: RegEx = null
static var _segni_doppi: RegEx = null


func _get_message(sorgente: StringName, _contesto: StringName) -> StringName:
	var s: String = str(sorgente)
	if Traduttore.lingua == "it":
		# nelle altre lingue si parte dal testo del gioco: in traduzione il femminile non c'e'
		return StringName(moneta(Femminile.adatta(s) if ContestoTesti.donne() else s))
	return StringName(spazi_francesi(decimali(moneta(_traduci(fondi(s))))))   # «Fondi insufficienti» prima di tradurre: il dizionario conosce quella (come nella PWA)


## Il gioco scrive i decimali con la virgola («3,5»): in francese, tedesco e spagnolo va bene, in inglese serve il punto. Gli elenchi hanno uno spazio dopo la virgola e non si toccano.
static func decimali(s: String) -> String:
	if Traduttore.lingua != "en" or not s.contains(","):
		return s
	if _decimali == null:
		_decimali = RegEx.create_from_string("(\\d),(\\d)")
	return _decimali.sub(s, "$1.$2", true)


## In francese «:», «;», «!», «?» e le virgolette vogliono uno spazio che non va mai a capo. Nei dizionari a volte e' uno spazio normale e nei messaggi composti («Demi-finale: Zero Gravity») manca.
static func spazi_francesi(s: String) -> String:
	if Traduttore.lingua != "fr":
		return s
	if _due_punti == null:
		_due_punti = RegEx.create_from_string("(?<=[\\w%°)»\\x{00C0}-\\x{00FF}])(?=[:;] )")
		_segni_doppi = RegEx.create_from_string(" (?=[:;!?»])|(?<=«) ")
	return _segni_doppi.sub(_due_punti.sub(s, "\u00a0", true), "\u00a0", true)


static func _traduci(s: String) -> String:
	if s.begins_with("Programma di allenamento · "):
		return _programma_allenamento(s)
	# piu' paragrafi in una scritta (nella PWA sono nodi separati): prima riga per riga, cosi' un modello generico non si mangia gli a capo
	if s.contains("\n") and not Traduttore.esatto(s):
		var v: String = "\n".join(Array(s.split("\n")).map(func(r: String) -> String: return Traduttore.tr_testo(r)))
		if v != s:
			return v
	return Traduttore.tr_testo(s)


## Anche i riepiloghi già salvati conservano l'italiano. Traduci ciascuna seduta e motivazione al momento di mostrarli.
static func _programma_allenamento(s: String) -> String:
	var sezioni: PackedStringArray = s.trim_suffix(".").split(" · ")
	for i in sezioni.size():
		var sezione: String = sezioni[i]
		if sezione.begins_with("squadra: "):
			var seduta: PackedStringArray = sezione.trim_prefix("squadra: ").trim_suffix(")").split(" (", true, 1)
			var motivo: String = " (%s)" % Traduttore.tr_testo(seduta[1]) if seduta.size() > 1 else ""
			sezioni[i] = "%s %s%s" % [Traduttore.tr_testo("squadra:"), Traduttore.tr_testo(seduta[0]), motivo]
		elif sezione.begins_with("individuale: "):
			var lavori: PackedStringArray = sezione.trim_prefix("individuale: ").trim_suffix(")").split("), ")
			for j in lavori.size():
				var lavoro: PackedStringArray = lavori[j].split(" (", true, 1)
				if lavoro.size() < 2:
					continue
				var dettaglio: PackedStringArray = lavoro[1].split(": ", true, 1)
				var motivo: String = ": " + Traduttore.tr_testo(dettaglio[1]) if dettaglio.size() > 1 else ""
				lavori[j] = "%s (%s%s)" % [lavoro[0], Traduttore.tr_testo(dettaglio[0]), motivo]
			sezioni[i] = "%s %s" % [Traduttore.tr_testo("individuale:"), ", ".join(lavori)]
		else:
			sezioni[i] = Traduttore.tr_testo(sezione)
	return " · ".join(sezioni) + ("." if s.ends_with(".") else "")


## PWA: coinWalk(root) (20-ui/14-moneta-crediti.js): «crediti insufficienti» diventa «Fondi insufficienti».
static func fondi(s: String) -> String:
	if not s.containsn("insufficienti"):
		return s
	_prepara()
	return _insufficienti.sub(s, "Fondi insufficienti", true)


## PWA: coinWalk(root): ogni altro «crediti» e «credito» diventa la moneta.
static func moneta(s: String) -> String:
	if not s.containsn("credit"):
		return s
	_prepara()
	return _crediti.sub(fondi(s), MONETA, true)


static func _prepara() -> void:
	if _crediti == null:
		_insufficienti = RegEx.create_from_string("(?i)\\bcrediti insufficienti\\b")
		_crediti = RegEx.create_from_string("(?i)\\b(crediti|credito)\\b")
