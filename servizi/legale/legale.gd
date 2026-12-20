class_name Legale
extends RefCounted
## Gli indirizzi delle pagine pubbliche richieste dagli store (informativa sulla privacy, richiesta di cancellazione dei dati) e il modo di aprirli dal gioco.
## Le pagine stanno sul sito del gioco; le pagine esistono gia' (informativa, supporto, cancellazione dell'account); docs/google-play/ dice cosa allineare. Gli indirizzi sono pubblici per natura: nessun contatto personale nel repository.

const SITO: String = "https://pixelultimate.com"
const URL_PRIVACY: String = SITO + "/privacy/index.html"
const URL_CANCELLAZIONE: String = SITO + "/delete-account/index.html"
const URL_SUPPORTO: String = SITO + "/support/index.html"
## Entro quanti giorni si completa una cancellazione richiesta. Il numero e' scritto in lettere nei testi (informativa, messaggio dopo la richiesta, docs/google-play/): se cambia, si cambiano tutti (lo controlla test_legale).
const GIORNI_CANCELLAZIONE: int = 30


## Le lingue del sito oltre all'inglese (indirizzo senza lingua): ci sono l'italiano (/it/) e lo spagnolo (/es/). Il gioco non ha lo spagnolo,
## quindi solo l'italiano porta alla sua versione; inglese, francese e tedesco aprono la pagina inglese.
const LINGUE_SITO: Array[String] = ["it"]


## L'indirizzo di una pagina del sito nella lingua del gioco (`lingua` come «it» o «it_IT»). Gli indirizzi fuori dal sito restano come sono.
static func nella_lingua(url: String, lingua: String) -> String:
	var l: String = lingua.substr(0, 2).to_lower()
	if not url.begins_with(SITO + "/") or not LINGUE_SITO.has(l):
		return url
	return SITO + "/" + l + url.trim_prefix(SITO)


## Apre una pagina nel browser del telefono, nella lingua del gioco se il sito la ha. Falso se l'indirizzo non e' sicuro o il sistema non sa aprirlo
## (il gioco allora mostra il testo che ha gia' dentro).
static func apri(url: String) -> bool:
	if not url.begins_with("https://"):
		return false
	return OS.shell_open(nella_lingua(url, TranslationServer.get_locale())) == OK
