class_name Identita
extends RefCounted
## I nomi inventati al posto di quelli delle persone reali sotto i 18 anni (dati/json/identita.json, generato da tools/dati/identita.js: nel file non c'e' nessun nome vero).
## Chi ha il consenso (o non e' minorenne) tiene il nome vero; «ritorni» (nome inventato -> vero) serve per i salvataggi fatti con la versione 1.
## Cambiano solo nome e cognome. Statistiche, eta' stimate, tratto, potenziale e aspetto si estraggono con un seme fatto dal nome: per chi ha un nome inventato
## si usa un testo equivalente (stessa lunghezza e stesso Js.hash_str di prima), cosi' ogni estrazione resta identica.
## Regola: ogni `hash_str`/`da_testo` che contiene il nome di un giocatore passa da `seme()`.

## La versione dei nomi: un salvataggio senza questo numero (campo `nomi_v`) si controlla una volta, quando si apre.
const NOMI_V: int = 2

static var _semi: Dictionary = {}
static var _nuovi: Dictionary = {}
static var _ritorni: Dictionary = {}
## La chiave dipende solo dal testo e dalle tabelle fisse dei dati, e le rose la chiedono per gli stessi nomi decine di migliaia
## di volte (catalogo di Ultimate Team, forze dei club, carriera): si calcola una volta per nome. I nomi sono quelli dei dati,
## quindi l'elenco resta limitato.
static var _chiavi: Dictionary[String, String] = {}
static var _parola: RegEx = RegEx.create_from_string("[\\p{L}\\p{M}'’.()-]+")


static func _carica() -> void:
	var t: Dictionary = Dati.tabella("identita")
	_semi = t["semi"]
	_nuovi = t["nuovi"]
	_ritorni = t["ritorni"]


## Il testo da mettere in un seme al posto di `nome` (che puo' essere «Cognome Nome», «Nome Cognome», «CognomeNome» o la chiave ordinata).
static func seme(nome: String) -> String:
	if _semi.is_empty():
		_carica()
	return _semi.get(nome, nome)


## PWA: usNameKey(s) = ovrKey(s). Parole senza accenti, in minuscolo e in ordine alfabetico («Mattia Brini» e «Brini Mattia» sono la stessa persona). Si toglie il segno (NFD) come JavaScript:
## lettere come ø o ł non si scompongono e diventano uno spazio.
static func chiave(s: String) -> String:
	var nota: Variant = _chiavi.get(s)
	if nota != null:
		return nota
	var parole: PackedStringArray = _piano(s).split(" ", false)
	parole.sort()   # come sort() di JavaScript: per codice (le parole sono solo a-z)
	var k: String = " ".join(parole)
	_chiavi[s] = k
	return k


static func _piano(s: String) -> String:
	var nfd: Dictionary = Dati.ovr()["nfd"]
	var base: String = ""
	for ch in s:
		base += str(nfd[ch]) if nfd.has(ch) else ch
	var pulito: String = ""
	for ch in base.to_lower():
		pulito += ch if ((ch >= "a" and ch <= "z") or ch == " ") else " "
	return " ".join(pulito.split(" ", false))


## [cognome, nome, ordine] inventati se `nome` e' il nome completo di una persona da sostituire, altrimenti una lista vuota.
static func nuovo(nome: String) -> Array:
	if _nuovi.is_empty():
		_carica()
	var impronta: String = chiave(nome).sha256_text().substr(0, 20)
	return _nuovi.get(impronta, _ritorni.get(impronta, []))


## Il nome completo inventato, nello stesso ordine del testo di partenza («Cognome Nome» o «Nome Cognome»); lo stesso testo se non c'e' niente da cambiare.
static func nome_nuovo(testo: String) -> String:
	var r: Array = nuovo(testo)
	if r.is_empty():
		return testo
	var cognome_prima: bool = _piano(testo).sha256_text().substr(0, 8) == str(r[2])
	return "%s %s" % ([r[0], r[1]] if cognome_prima else [r[1], r[0]])


## Un salvataggio fatto prima della sostituzione: stessi giocatori e stessi progressi, cambiano solo i nomi (rosa, avversari, ex giocatori, notizie, partita sospesa).
## `x` e' tutto suo (appena letto dal file) e si cambia sul posto. Si chiama una volta sola per salvataggio.
static func aggiorna(x: Variant) -> Variant:
	if x is String:
		return _in_testo(x)
	if x is Array:
		for i in x.size():
			if x[i] is String or x[i] is Array or x[i] is Dictionary:
				x[i] = aggiorna(x[i])
	elif x is Dictionary:
		var r: Array = []
		for campo in ["full", "f", "label"]:
			if x.get(campo) is String and x.get("gen") != true:
				r = nuovo(x[campo])
				if not r.is_empty():
					break
		if not r.is_empty():
			_persona(x, r)
		for k in x.keys():
			var v: Variant = x[k]
			if v is String or v is Array or v is Dictionary:
				x[k] = aggiorna(v)
			if k is String:
				var k2: String = nome_nuovo(k) if " " in k else k
				if k2 != k:
					x[k2] = x[k]
					x.erase(k)
	return x


## La scheda di un giocatore: il cognome e il nome corto della maglia («Cognome» o «Cognome I.»); i nomi completi li cambia `aggiorna`.
static func _persona(p: Dictionary, r: Array) -> void:
	var cognome: String = str(p.get("sur", ""))
	for campo in ["n", "name"]:
		var corto: Variant = p.get(campo)
		if corto is String and corto != "" and nuovo(corto).is_empty():
			p[campo] = str(r[0]) + (" %s." % str(r[1])[0] if (corto as String).ends_with(".") else "")
	if cognome != "":
		p["sur"] = r[0]
	if p.has("nm"):
		p["nm"] = r[1]


## Una frase (notizie, avvisi): si cercano i gruppi di 2-4 parole vicine che sono un nome da cambiare.
static func _in_testo(t: String) -> String:
	if t.length() < 5 or not " " in t:
		return t
	var parole: Array[RegExMatch] = _parola.search_all(t)
	var out: String = ""
	var da: int = 0
	var i: int = 0
	while i < parole.size() - 1:
		var preso: int = 1
		if parole[i].get_string().to_lower() != parole[i].get_string():   # un nome comincia con la maiuscola: le altre parole non si guardano
			for quante in range(mini(4, parole.size() - i), 1, -1):
				var inizio: int = parole[i].get_start()
				var pezzo: String = t.substr(inizio, parole[i + quante - 1].get_end() - inizio).rstrip(" .,;:()")
				if "\n" in pezzo or "," in pezzo or nuovo(pezzo).is_empty():
					continue
				out += t.substr(da, inizio - da) + nome_nuovo(pezzo)
				da = inizio + pezzo.length()
				preso = quante
				break
		i += preso
	return out + t.substr(da)
