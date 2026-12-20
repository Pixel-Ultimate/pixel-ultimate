class_name FiltroNomi
extends RefCounted
## Il filtro dei nomi scelti per la classifica online (solo app, non c'e' nella PWA: docs/DIFFERENZE-NOTE.md). Il nome di una squadra lo vedono tutti i giocatori, quindi per le regole di Google Play sui contenuti
## creati dagli utenti non puo' essere offensivo, ne' fingersi la squadra di sviluppo, ne' portare indirizzi o contatti. Il controllo e' locale e prudente: meglio lasciar passare un nome strano che rifiutarne uno
## onesto (esistono cognomi che contengono parolacce), per questo le parole corte si cercano solo come parole intere e solo le radici lunghe e inequivocabili anche dentro altre parole.
## Il resto lo fanno la segnalazione dei giocatori e la rimozione da parte di chi gestisce il gioco (docs/GOOGLE-PLAY.md).

## Perche' un nome non va bene. Il testo e' quello che vede il giocatore (passa dal traduttore).
const MOTIVO_OFFENSIVO: String = "Questo nome non è consentito: scegline uno rispettoso, senza parolacce né offese."
const MOTIVO_RISERVATO: String = "Questo nome è riservato al gioco: scegline un altro."
const MOTIVO_CONTATTO: String = "Nel nome non si scrivono indirizzi web, email o numeri di telefono."

## Parole che si cercano solo intere (dopo aver tolto accenti, cifre travestite da lettere e lettere ripetute).
const PAROLE_INTERE: PackedStringArray = [
	"cazzo", "merda", "culo", "figa", "troia", "troie", "puttana", "puttane", "negro", "negra", "frocio", "froci", "ricchione", "minchia", "porco", "porca", "bastardo", "bastarda",
	"pompino", "sborra", "zoccola", "mongoloide", "handicappato", "nazi", "nazista", "hitler", "stupro", "stupratore",
	"fuck", "shit", "bitch", "cunt", "pussy", "slut", "whore", "rape", "rapist", "nigga", "nigger", "faggot", "fag", "retard",
	"merde", "putain", "pute", "salope", "connard", "connasse", "encule", "nique",
	"scheisse", "scheiss", "arsch", "fotze", "hure", "wichser", "schlampe", "neger", "heil",
]
## Radici lunghe che offendono in qualunque punto del nome.
const RADICI: PackedStringArray = [
	"vaffanculo", "fanculo", "stronz", "puttan", "coglion", "cazzo", "troiaio", "fuck", "shit", "bitch", "asshole", "nigger", "faggot", "motherf", "hitler", "arschloch", "hurensohn", "wichser",
	"scheisse", "salope", "connard", "enculer", "frocio", "ricchion", "pompin", "sborr",
]
## Dalle radici lunghe quanto basta si cerca anche a cavallo di due parole («va fanculo», «f u c k»): le corte darebbero falsi allarmi («mas hit» contiene «shit»).
const RADICE_LUNGA: int = 7
## Nomi che farebbero credere a un altro giocatore di parlare con il gioco.
const RISERVATI: PackedStringArray = ["admin", "administrator", "amministratore", "moderatore", "moderator", "staff", "supporto", "support", "assistenza", "ufficiale", "official"]
## Il nome del gioco, anche scritto staccato o attaccato: nessuno si deve spacciare per lui.
const NOME_GIOCO: String = "pixelultimate"

## Le cifre e i segni che si usano al posto delle lettere («c4zz0», «$hit»).
const TRAVESTIMENTI: Dictionary = {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "@": "a", "$": "s", "!": "i", "€": "e", "|": "i"}
const ACCENTI: Dictionary = {"à": "a", "á": "a", "â": "a", "ä": "a", "ã": "a", "è": "e", "é": "e", "ê": "e", "ë": "e", "ì": "i", "í": "i", "î": "i", "ï": "i", "ò": "o", "ó": "o", "ô": "o", "ö": "o",
	"õ": "o", "ù": "u", "ú": "u", "û": "u", "ü": "u", "ç": "c", "ñ": "n", "ß": "ss"}

## Le forme gia' pronte per il confronto, calcolate una sola volta (liste piccole, ma il controllo non deve ripetere il lavoro).
static var _intere: Dictionary = {}
static var _radici: PackedStringArray = []
static var _riservati: PackedStringArray = []


## Ritorna il motivo per cui il nome non e' accettabile, oppure una stringa vuota se va bene.
static func motivo(nome: String) -> String:
	_prepara()
	var grezzo: String = nome.to_lower()
	if grezzo.contains("http") or grezzo.contains("www.") or grezzo.contains("@") or grezzo.contains(".com") or grezzo.contains(".it") or grezzo.contains(".net") or _cifre(grezzo) >= 6:
		return MOTIVO_CONTATTO
	var forma: String = _forma(nome, true)
	var parole: PackedStringArray = forma.split(" ", false)
	var compatta: String = forma.replace(" ", "")
	if compatta.contains(NOME_GIOCO):
		return MOTIVO_RISERVATO
	for p in parole:
		if _riservati.has(p):
			return MOTIVO_RISERVATO
		if _intere.has(p):
			return MOTIVO_OFFENSIVO
		for r in _radici:
			if p.contains(r):
				return MOTIVO_OFFENSIVO
	for r in _radici:
		if r.length() >= RADICE_LUNGA and compatta.contains(r):
			return MOTIVO_OFFENSIVO
	return ""


static func accettabile(nome: String) -> bool:
	return motivo(nome) == ""


## Quante cifre ci sono nel nome: un numero di telefono ne ha molte, una squadra «Team 7» una.
static func _cifre(t: String) -> int:
	var n: int = 0
	for i in t.length():
		var c: int = t.unicode_at(i)
		if c >= 48 and c <= 57:
			n += 1
	return n


## Il nome pronto per il confronto: minuscolo, senza accenti, cifre e segni al posto delle lettere riportati alle lettere, solo lettere e spazi, ogni lettera ripetuta ridotta a una.
static func _forma(nome: String, travestimenti: bool) -> String:
	var t: String = nome.to_lower()
	var out: String = ""
	var prec: String = ""
	for i in t.length():
		var ch: String = t[i]
		if ACCENTI.has(ch):
			ch = str(ACCENTI[ch])
		elif travestimenti and TRAVESTIMENTI.has(ch):
			ch = str(TRAVESTIMENTI[ch])
		for k in ch.length():
			var c: String = ch[k]
			var cod: int = c.unicode_at(0)
			var lettera: bool = cod >= 97 and cod <= 122
			if not lettera:
				c = " "
			if c == prec:
				continue
			out += c
			prec = c
	return out.strip_edges()


static func _prepara() -> void:
	if not _intere.is_empty():
		return
	for p in PAROLE_INTERE:
		_intere[_forma(p, false)] = true
	for r in RADICI:
		_radici.append(_forma(r, false))
	for r in RISERVATI:
		_riservati.append(_forma(r, false))
