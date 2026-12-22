class_name ServizioLingua
extends RefCounted
## La lingua dell'app: mette insieme il dizionario, lo passa al Traduttore e aggancia la traduzione a Godot. L'italiano e' sempre la lingua di partenza:
## niente scelta automatica dalla lingua del telefono (PWA: 20-ui/30-lingua.js, setLang).
##
## Un dizionario nasce da tre file: quello della PWA (dati/json/lingua_*.json, generato: non si tocca), le sue scritte rilette nell'app (dati/lingue/<lingua>.json, che vincono:
## per lo spagnolo, che la PWA non ha, ci sono tutte) e le scritte che esistono solo nell'app (dati/lingue/app.json, con le traduzioni in fila nell'ordine di COLONNE).

const CARTELLA: String = "res://dati/lingue/"
const FILE_APP: String = CARTELLA + "app.json"
const COLONNE: Array = ["en", "fr", "de", "es"]
## Le lingue che la PWA aveva gia'.
const LINGUE_PWA: Array = ["en", "fr", "de"]

static var _agganciata: TraduzioneGioco = null
static var _ricchi: Dictionary = {}   # i paragrafi con grassetti nella lingua scelta, con i loro segni (PWA: LANG_BLK)

static var _app: Dictionary
static var _app_letta: bool = false
static var _lingue: Dictionary[String, Dictionary] = {}


static func _testi_app() -> Dictionary:
	if not _app_letta:
		_app = _leggi(FILE_APP)
		_app_letta = true
	return _app


static func _leggi(percorso: String) -> Dictionary:
	var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string(percorso))
	return dati if dati is Dictionary else {}


## Le scritte della PWA in questa lingua: {txt, pat, blk} del suo dizionario con le voci rilette nell'app al posto delle vecchie. I test di parita' (RegolePwa.solo_pwa) vogliono il dizionario com'era.
static func _scritte_pwa(codice: String) -> Dictionary:
	var d: Dictionary = Dati.tabella("lingua_" + codice) if codice in LINGUE_PWA else {}
	var testi: Dictionary = (d.get("txt", {}) as Dictionary).duplicate()
	var paragrafi: Dictionary = (d.get("blk", {}) as Dictionary).duplicate()
	var modelli: Array = (d.get("pat", []) as Array).duplicate()
	if not RegolePwa.solo_pwa:
		var rilette: Dictionary = _leggi(CARTELLA + codice + ".json")
		testi.merge(rilette.get("testi", {}), true)
		paragrafi.merge(rilette.get("ricchi", {}), true)
		# l'ordine dei modelli conta (vince il primo che va bene): quelli riletti restano al loro posto, quelli di una lingua nuova hanno gia' l'ordine giusto
		var posto: Dictionary = {}
		for i in modelli.size():
			posto[modelli[i][0]] = i
		for m in rilette.get("modelli", []):
			if posto.has(m[0]):
				modelli[posto[m[0]]] = m
			else:
				modelli.append(m)
		modelli = modelli.filter(func(m: Array) -> bool: return m[1] != "")   # una traduzione vuota toglie un modello della PWA
	return {"testi": testi, "ricchi": paragrafi, "modelli": modelli}


static func valida(codice: String) -> bool:
	return Traduttore.LINGUE.any(func(l: Array) -> bool: return l[0] == codice)


## I testi interi del dizionario piu' i paragrafi con grassetti, senza i segni HTML (qui le scritte sono testo semplice), piu' le scritte dell'app (i testi interi non scavalcano quelli della PWA).
## `ricchi` sono gli stessi paragrafi con i loro segni (per ricco()).
static func dizionario(codice: String) -> Dictionary:
	var d: Dictionary = _scritte_pwa(codice)
	var testi: Dictionary = d["testi"]
	var modelli: Array = d["modelli"]
	var ricchi: Dictionary = d["ricchi"]
	var segni: RegEx = RegEx.create_from_string("<[^>]*>")
	for k in ricchi:
		var chiave: String = _semplice(segni, str(k))
		if not testi.has(chiave):
			testi[chiave] = _semplice(segni, str(ricchi[k]))
	_aggiungi_app(codice, testi, modelli)
	# Nel gioco inglese lo stesso esito compare nella scena laterale e sul campo.
	if codice == "en":
		testi["Blocco in tuffo!"] = "LAYOUT D"
		testi["Intercetto in tuffo!"] = "LAYOUT D"
	var colonna: int = COLONNE.find(codice)
	var app: Dictionary = _testi_app().get("ricchi", {})
	for k in app:
		ricchi[k] = app[k][colonna]
	return {"testi": testi, "modelli": modelli, "ricchi": ricchi}


static func _aggiungi_app(codice: String, testi: Dictionary, modelli: Array) -> void:
	var colonna: int = COLONNE.find(codice)
	if colonna < 0:
		return
	var app: Dictionary = _testi_app()
	for k in app.get("testi", {}):
		if not testi.has(k):
			testi[k] = app["testi"][k][colonna]
	# quelli che cominciano con un testo fisso, un nome o un numero vanno davanti: i modelli generici della PWA («{0} · {1}») si prenderebbero la frase dell'app lasciandola in italiano.
	# Quelli che cominciano con un testo libero vanno in fondo, per non scavalcare una frase che la PWA sa gia' tradurre
	var davanti: int = 0
	for m in app.get("modelli", []):
		var coppia: Array = [m[0], m[colonna + 1]]
		if RegolePwa.solo_pwa or (str(m[0]).begins_with("{") and not str(m[0]).begins_with("{#") and not str(m[0]).begins_with("{=")):
			modelli.append(coppia)
		else:
			modelli.insert(davanti, coppia)
			davanti += 1


## PWA: lgRuns. La traduzione di un paragrafo con grassetti o corsivi, con i segni al loro posto; "" se il dizionario non ce l'ha (o in italiano).
static func ricco(html: String) -> String:
	return str(_ricchi.get(html.strip_edges(), ""))


static func _semplice(segni: RegEx, html: String) -> String:
	return segni.sub(html, "", true).replace("&lt;", "<").replace("&gt;", ">").replace("&nbsp;", " ").replace("&amp;", "&").strip_edges()


## Stacca la traduzione. Va fatto anche all'uscita: una traduzione scritta in GDScript non deve restare nel motore quando gli script sono gia' stati chiusi.
static func chiudi() -> void:
	if _agganciata != null:
		TranslationServer.remove_translation(_agganciata)
		_agganciata = null


## PWA: setLang(l). Una lingua sconosciuta vale l'italiano. La traduzione resta agganciata anche in italiano: la' passano il femminile e la moneta.
static func applica(codice: String) -> void:
	var l: String = codice if valida(codice) else "it"
	chiudi()
	_ricchi = {}
	if l == "it":
		Traduttore.imposta("it")
	else:
		var chiave: String = l + (" pwa" if RegolePwa.solo_pwa else "")
		if not _lingue.has(chiave):
			_lingue[chiave] = dizionario(l)
		var d: Dictionary = _lingue[chiave]
		_ricchi = d["ricchi"]
		Traduttore.imposta(l, d["testi"], d["modelli"])
	_agganciata = TraduzioneGioco.new()
	_agganciata.locale = l
	TranslationServer.add_translation(_agganciata)
	TranslationServer.set_locale(l)
