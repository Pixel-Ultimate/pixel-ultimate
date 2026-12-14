class_name ServizioLingua
extends RefCounted
## La lingua dell'app: carica il dizionario (dati/json/lingua_*.json), lo passa al Traduttore e aggancia la traduzione a Godot. L'italiano e' sempre la lingua di partenza:
## niente scelta automatica dalla lingua del telefono (PWA: 20-ui/30-lingua.js, setLang).

## Le scritte che nella PWA non c'erano: stessa forma, con le tre traduzioni in fila.
const FILE_APP: String = "res://dati/lingue/app.json"
const COLONNE: Array = ["en", "fr", "de"]

static var _agganciata: TraduzioneGioco = null
static var _ricchi: Dictionary = {}   # i paragrafi con grassetti nella lingua scelta, con i loro segni (PWA: LANG_BLK)

static var _app: Dictionary
static var _app_letta: bool = false
static var _lingue: Dictionary[String, Dictionary] = {}


static func _testi_app() -> Dictionary:
	if not _app_letta:
		var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE_APP))
		if dati is Dictionary:
			_app = dati
		_app_letta = true
	return _app


static func valida(codice: String) -> bool:
	return Traduttore.LINGUE.any(func(l: Array) -> bool: return l[0] == codice)


## I testi interi del dizionario piu' i paragrafi con grassetti, senza i segni HTML (qui le scritte sono testo semplice), piu' le scritte dell'app (i testi interi non scavalcano quelli della PWA).
static func dizionario(codice: String) -> Dictionary:
	var d: Dictionary = Dati.tabella("lingua_" + codice)
	var testi: Dictionary = (d.get("txt", {}) as Dictionary).duplicate()
	var segni: RegEx = RegEx.create_from_string("<[^>]*>")
	var blocchi: Dictionary = d.get("blk", {})
	for k in blocchi:
		var chiave: String = _semplice(segni, str(k))
		if not testi.has(chiave):
			testi[chiave] = _semplice(segni, str(blocchi[k]))
	var modelli: Array = (d.get("pat", []) as Array).duplicate()
	_aggiungi_app(codice, testi, modelli)
	# Nel gioco inglese lo stesso esito compare nella scena laterale e sul campo.
	if codice == "en":
		testi["Blocco in tuffo!"] = "LAYOUT D"
		testi["Intercetto in tuffo!"] = "LAYOUT D"
	return {"testi": testi, "modelli": modelli}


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
		if str(m[0]).begins_with("{") and not str(m[0]).begins_with("{#") and not str(m[0]).begins_with("{="):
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
		if not _lingue.has(l):
			var d: Dictionary = dizionario(l)
			var ricchi: Dictionary = Dati.tabella("lingua_" + l).get("blk", {}).duplicate()
			var col: int = COLONNE.find(l)
			var app: Dictionary = _testi_app().get("ricchi", {})
			for it_html in app:
				ricchi[it_html] = app[it_html][col]
			d["ricchi"] = ricchi
			_lingue[l] = d
		var d: Dictionary = _lingue[l]
		_ricchi = d["ricchi"]
		Traduttore.imposta(l, d["testi"], d["modelli"])
	_agganciata = TraduzioneGioco.new()
	_agganciata.locale = l
	TranslationServer.add_translation(_agganciata)
	TranslationServer.set_locale(l)
