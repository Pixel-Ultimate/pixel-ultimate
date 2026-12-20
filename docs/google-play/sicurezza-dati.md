# Risposte per Play Console

*Risposte pronte per i moduli di Google Play Console, ricavate dal comportamento del gioco (oggi: versione 0.1.0). Il modulo lo compila il proprietario: Play Console › Monitora e migliora › Norme e programmi › Contenuti dell'app. Se il gioco cambia (nuovi SDK, nuovi dati), si ricontrolla tutto.*

## Sicurezza dei dati

**Il gioco raccoglie o condivide dati utente?** Sì (solo per le funzioni online).
**Tutti i dati sono criptati in transito?** Sì (HTTPS verso Firebase).
**Gli utenti possono chiedere la cancellazione dei dati?** Sì. Indirizzo da inserire: la pagina «Cancella i miei dati» (`Legale.URL_CANCELLAZIONE`, bozza in [cancellazione-dati.md](cancellazione-dati.md)).
**Informativa sulla privacy:** `Legale.URL_PRIVACY` (bozza in [informativa-privacy.md](informativa-privacy.md)).

| Tipo di dato (categoria di Google) | Raccolto | Condiviso con terzi | Facoltativo | Scopo |
|---|---|---|---|---|
| ID dispositivo o altri ID › ID anonimo di Firebase Authentication | Sì | No (Google/Firebase agisce come responsabile del trattamento per conto nostro) | Sì: solo con le Sfide online | Funzionalità dell'app; Gestione dell'account |
| Info personali › Nome (il nome della squadra scelto dal giocatore, visibile agli altri) | Sì | No (visibile agli altri giocatori nell'app) | Sì | Funzionalità dell'app |
| Attività nell'app › Altre azioni (punti, vittorie e sconfitte, rosa online) | Sì | No | Sì | Funzionalità dell'app |
| Attività nell'app › Altre azioni (segnalazioni di nomi: identificativo anonimo di chi segnala e del segnalato, nome, motivo) | Sì, solo se il giocatore segnala | No | Sì | Sicurezza e conformità |
| Attività nell'app › Interazioni con l'app (conteggi anonimi: partite giocate, difesa scelta, aperture) | Sì, **solo se il giocatore accende «Statistiche facoltative»** | No | Sì (spente di partenza) | Analisi |
| Dati sul dispositivo o altri ID (indirizzo IP trattato da Google per la connessione) | Non raccolti da noi | — | — | — |

Non raccolgono: posizione, contatti, foto, file, messaggi, informazioni finanziarie, salute, cronologia di navigazione. Nessuna pubblicità, nessuna condivisione con altre società a scopo commerciale.

## Pubblico di destinazione e contenuti

- **Fasce d'età consigliate:** 13-15, 16-17, 18+ (nessuna fascia sotto i 13). Includere i bambini farebbe scattare le norme «Famiglie»: classifica pubblica e nomi scelti liberamente non rientrerebbero facilmente.
- **L'app è rivolta in parte ai bambini?** No: nessun personaggio da cartone animato, nessun tema infantile.
- **Annunci:** nessuno.
- **Acquisti in-app:** nessuno (monete, gettoni e pacchetti si ottengono solo giocando).
- **Account:** nessun account con email o password: profilo online anonimo e facoltativo. Il giocatore può eliminarlo dall'app e dal sito.
- **Contenuti generati dagli utenti:** il nome della squadra. Le regole si accettano prima di sceglierlo; filtro automatico dei nomi offensivi; rimozione da parte nostra.
- **Gioco d'azzardo:** nessuno (i pacchetti si ottengono solo con monete del gioco, mai con denaro vero né con premi in denaro).

## Classificazione dei contenuti (IARC)

Risposte attese per una simulazione sportiva senza violenza, senza gioco d'azzardo, con interazione tra utenti limitata a nomi in classifica: nessuna violenza, nessuna scena di sangue, nessun linguaggio volgare nel gioco, nessun contenuto sessuale, nessuna sostanza, nessun gioco d'azzardo simulato né reale, nessuna posizione condivisa, **«gli utenti possono interagire o scambiarsi contenuti»: Sì** (nomi di squadra visibili agli altri).
Risultato atteso: PEGI 3 o 7 / ESRB Everyone, con la nota sull'interazione tra utenti.

## Dichiarazioni sull'app

- Dichiarazione sull'**ID pubblicitario**: l'app non lo usa.
- **App governative / finanziarie / salute / notizie**: no.
- **Accesso all'app**: nessun login richiesto per le funzioni principali.
- **Categoria**: Giochi › Sport.
- **Scheda dello store**: nessun nome di marchio altrui nel titolo; nella descrizione dire che il gioco non è affiliato ad alcuna federazione, lega o società.
