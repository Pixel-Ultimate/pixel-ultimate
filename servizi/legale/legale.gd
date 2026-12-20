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


## Apre una pagina nel browser del telefono. Falso se l'indirizzo non e' sicuro o il sistema non sa aprirlo (il gioco allora mostra il testo che ha gia' dentro).
static func apri(url: String) -> bool:
	if not url.begins_with("https://"):
		return false
	return OS.shell_open(url) == OK
