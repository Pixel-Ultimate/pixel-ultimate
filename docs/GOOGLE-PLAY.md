# Conformità alle norme di Google Play

Questo documento dice **cosa richiede Google Play**, **cosa fa già il gioco** e **cosa deve fare il proprietario** fuori dal codice (siti, moduli di Play Console, Google Cloud). Non è un parere legale: le norme cambiano e vanno riviste prima di ogni pubblicazione in produzione.
Il caricamento delle build è in [BUILD-ANDROID.md](BUILD-ANDROID.md). I testi di partenza per il sito sono in [`docs/google-play/`](google-play/).

## Stato punto per punto

| Requisito | Stato | Dove |
|---|---|---|
| Livello API di destinazione (36) | Fatto | `export_presets.cfg`, bundle 335 |
| Permessi minimi (solo `INTERNET` e `VIBRATE`) | Fatto | `export_presets.cfg` |
| Nessuna pubblicità, nessun acquisto con denaro vero | Fatto (nessun SDK pubblicitario né di pagamento) | — |
| Dati facoltativi solo con consenso (statistiche) | Fatto | Impostazioni › Privacy, `StatisticheAnonime` |
| Informativa sulla privacy dentro l'app | Fatto | Impostazioni › Privacy › «Privacy e regole» (`informativa.gd`) |
| Informativa sulla privacy su una pagina web pubblica | Pagina esistente (bozza del 18/12/2026): **da allineare e rendere definitiva (proprietario)** | `Legale.URL_PRIVACY`; cosa allineare: sezione «Da allineare con il sito» |
| Eliminare il profilo dentro l'app | Fatto (doppia conferma) | Impostazioni › Privacy › «Elimina profilo online» |
| La cancellazione si completa davvero | Fatto nel codice, **da attivare (proprietario)** | workflow `cancellazioni-firebase.yml`, sezione sotto |
| Eliminare i dati anche senza l'app (pagina web) | Fatto: pagina esistente, con richiesta via email | `Legale.URL_CANCELLAZIONE` |
| Contenuti degli utenti (nomi delle squadre): regole da accettare | Fatto | conferma «Prima di scegliere il nome» (`ut_real.gd`) |
| Contenuti degli utenti: filtro dei nomi offensivi | Fatto | `FiltroNomi` |
| Contenuti degli utenti: segnalare, nascondere (bloccare), rimuovere | Fatto nel codice; **le nuove regole di Firebase vanno pubblicate (proprietario)** | sezione «Moderazione dei nomi» |
| Modulo «Sicurezza dei dati» in Play Console | **Da fare (proprietario)** | risposte pronte: [sicurezza-dati.md](google-play/sicurezza-dati.md) |
| Pubblico di destinazione e classificazione dei contenuti | **Da fare (proprietario)** | consigli in [sicurezza-dati.md](google-play/sicurezza-dati.md) |
| Nomi reali di giocatori e club | **Decisione del proprietario** | sotto |
| Test chiuso (account personali nuovi: almeno 12 tester per 14 giorni) | **Da fare (proprietario)** | Play Console |

## Da allineare con il sito

Il sito `pixelultimate.com` ha già le pagine di informativa, assistenza e cancellazione dell'account (indirizzi in `Legale`). Letto il 19/12/2026, restano queste differenze con il gioco, da risolvere prima di rendere l'informativa definitiva:

1. **L'informativa è ancora una «bozza del 18 dicembre»**: va resa definitiva prima della produzione.
2. **Cancellazione per inattività dopo 24 mesi**: l'informativa la annuncia, ma il gioco non la fa (`firebase/README.md`: «Nessuna eliminazione per inattività»). O si toglie la frase o si costruisce la verifica.
3. **Termine di cancellazione**: il gioco dice «entro 30 giorni». L'informativa e la pagina di cancellazione devono dire lo stesso.
4. **Segnalazioni**: la pagina di assistenza cita il tasto «!» della partita e la voce nella pausa, ma sono stati rimossi (decisione D-07 in `DIFFERENZE-NOTE.md`). La frase va tolta o sostituita con la segnalazione dei nomi, quando entra.
5. **Regole per il nome online e moderazione**: l'informativa non le dice (nome visibile agli altri, regole, rimozione). Il testo è in `google-play/informativa-privacy.md`.
6. **GitHub Actions**: l'informativa dice che GitHub Actions fa il controllo dell'inattività e le richieste di cancellazione; oggi lo fa solo il workflow `cancellazioni-firebase.yml`, una volta attivato (sezione sotto).
7. **Titolari**: l'informativa indica tre titolari congiunti. Il modulo «Sicurezza dei dati» e la scheda dello store devono avere lo stesso nome dello sviluppatore.
8. L'indirizzo email di assistenza sta già sul sito: non lo ripetiamo nel repository, che è pubblico.

## Cancellazione automatica dei profili

Quando un giocatore sceglie «Elimina profilo online», l'app scrive una richiesta (`deletionRequests/<id>`) e blocca subito l'accesso. I dati veri li toglie `firebase/processa.mjs --applica`: se nessuno lo lancia, le richieste restano in attesa e **per Google il profilo non è cancellato**.
Il workflow `.github/workflows/cancellazioni-firebase.yml` lo lancia ogni ora da solo. Non contiene chiavi: usa «Workload Identity Federation», cioè Google riconosce il workflow di GitHub e gli dà un accesso temporaneo. Finché le due variabili qui sotto non esistono, il job viene saltato.

Passi (una volta sola, dal computer del proprietario, con `gcloud` e i diritti sul progetto `ultimate-frisbee-e640e`):

```bash
gcloud iam workload-identity-pools create github --project=ultimate-frisbee-e640e --location=global --display-name="GitHub"
```

```bash
gcloud iam workload-identity-pools providers create-oidc github --project=ultimate-frisbee-e640e --location=global --workload-identity-pool=github --issuer-uri="https://token.actions.githubusercontent.com" --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" --attribute-condition="assertion.repository=='Pixel-Ultimate/pixel-ultimate'"
```

```bash
gcloud iam service-accounts create cancellazioni --project=ultimate-frisbee-e640e --display-name="Cancellazioni profili"
```

```bash
gcloud projects add-iam-policy-binding ultimate-frisbee-e640e --member="serviceAccount:cancellazioni@ultimate-frisbee-e640e.iam.gserviceaccount.com" --role="roles/firebaseauth.admin"
```

```bash
gcloud projects add-iam-policy-binding ultimate-frisbee-e640e --member="serviceAccount:cancellazioni@ultimate-frisbee-e640e.iam.gserviceaccount.com" --role="roles/firebasedatabase.admin"
```

Poi, con `NUMERO` = il numero del progetto Google Cloud (si vede in Google Cloud › Impostazioni del progetto):

```bash
gcloud iam service-accounts add-iam-policy-binding cancellazioni@ultimate-frisbee-e640e.iam.gserviceaccount.com --project=ultimate-frisbee-e640e --role="roles/iam.workloadIdentityUser" --member="principalSet://iam.googleapis.com/projects/NUMERO/locations/global/workloadIdentityPools/github/attribute.repository/Pixel-Ultimate/pixel-ultimate"
```

Infine, in GitHub › Settings › Secrets and variables › Actions › **Variables** (non Secrets):

| Variabile | Valore |
|---|---|
| `FIREBASE_WIF_PROVIDER` | `projects/NUMERO/locations/global/workloadIdentityPools/github/providers/github` |
| `FIREBASE_SERVICE_ACCOUNT` | `cancellazioni@ultimate-frisbee-e640e.iam.gserviceaccount.com` |

Prova: Actions › «Firebase · cancellazioni dei profili online» › Run workflow con `applica` spento: stampa i conteggi e non cancella niente. Dopo, ogni ora il workflow lavora da solo; un errore lo si vede come esecuzione rossa.
Il diritto di accesso è minimo: solo Authentication e Realtime Database del progetto, e solo da questo repository.

## Moderazione dei nomi

Il nome della squadra online compare in classifica, quindi è un contenuto creato dagli utenti. Google chiede regole da accettare, un filtro, la possibilità di segnalare e bloccare, e un modo per rimuovere. Nel gioco:

| Cosa | Come |
|---|---|
| Regole da accettare | Prima di salvare il nome compare «Prima di scegliere il nome» (`ut_real.gd`); le stesse regole sono in «Privacy e regole» |
| Filtro | `FiltroNomi`: parolacce e offese in quattro lingue, nomi riservati («admin», il nome del gioco…), indirizzi e telefoni. È prudente di proposito: meglio un nome strano che rifiutare un cognome onesto |
| Segnalare | In Classifica si tocca un giocatore › «Segnala il nome» › motivo. Scrive `ut/reports/<chi segnala>/<chi è segnalato>` (una sola segnalazione per giocatore) |
| Nascondere (bloccare) | In Classifica si tocca un giocatore › «Nascondi questo giocatore». Vale su quel dispositivo: sparisce dalla classifica e non è più scelto come avversario (`GiocatoriNascosti`). «Mostra di nuovo i giocatori nascosti» in cima alla lista |
| Rimuovere | Strumento per chi gestisce (sotto): toglie profilo, rosa, classifiche e blocca l'accesso |

### Pubblicare le regole nuove (una volta)

Le segnalazioni usano un percorso nuovo del database, `ut/reports`, che le regole attuali non conoscono: **finché non si pubblicano, «Segnala» risponde «il server ha rifiutato la richiesta»**, mentre tutto il resto funziona. Le regole nuove aggiungono solo quel percorso (solo scrittura per chi segnala, mai lettura dai giocatori) e sono provate con l'emulatore (`cd firebase && npm test && npm run emulator`).
Si pubblicano come dice `firebase/README.md`: console Firebase › Realtime Database › Regole › contenuto di `firebase/database.rules.json`. Non cambia niente per le versioni già installate.

### Leggere le segnalazioni e togliere un giocatore

Dal computer di chi gestisce (stesso accesso delle cancellazioni, `firebase/README.md`) o da GitHub: Actions › «Firebase · moderazione dei nomi» › Run workflow.

```bash
cd firebase && node modera.mjs --elenco
```

L'elenco mostra, per ogni giocatore segnalato, il suo identificativo, il nome attuale, quante persone diverse lo hanno segnalato e i motivi. Per toglierlo (prima senza `--applica`, che prova a vuoto):

```bash
cd firebase && node modera.mjs --rimuovi UID --applica
```

Togliere scrive la richiesta di cancellazione di quel profilo e pulisce le segnalazioni che lo riguardano; il giro orario delle cancellazioni (sezione sopra) completa il lavoro e blocca l'accesso. Chi viene tolto vede «accesso perso» e può scegliere un nome nuovo scollegando il profilo.
Attenzione: i log di un repository pubblico sono pubblici. L'elenco stampa nomi e identificativi che chi usa il gioco vede già in classifica, ma per non esporli senza bisogno conviene lanciarlo dal proprio computer.
Limite noto: chi ha un profilo può inviare molte segnalazioni; contano le persone diverse, non il numero di segnalazioni. Non c'è cancellazione automatica per numero di segnalazioni: decide una persona.

## Nomi reali di giocatori e club

I dati (`dati/json/*.json`) contengono nomi reali di atleti e club (solo nome, ruolo, età e Overall, come da regola del progetto). Gli stemmi e le divise sono generati. Le norme di Google vietano di spacciarsi per una persona o un'organizzazione e di usare loghi e marchi senza permesso. Usare i soli nomi in un gioco sportivo di fantasia è un'area grigia: **la decisione è del proprietario**. Le strade possibili:
1. tenere i nomi reali, con una frase nella scheda dello store che dica che il gioco non è affiliato ad alcuna federazione, lega o società;
2. sostituire i nomi con nomi di fantasia generati (richiede un lavoro sui dati generati e sulla parità con la PWA).
Il testo di non affiliazione è già nella bozza dell'informativa per il sito.

## Da compilare in Play Console

Le risposte consigliate sono in [google-play/sicurezza-dati.md](google-play/sicurezza-dati.md): Sicurezza dei dati, pubblico di destinazione (consigliato 13+; includere i bambini fa scattare le norme «Famiglie», più severe), classificazione dei contenuti (IARC) e dichiarazioni sull'app.

## Da ricontrollare a ogni cambiamento

- Un SDK nuovo (pubblicità, statistiche, acquisti) cambia il modulo «Sicurezza dei dati» e l'informativa.
- Un campo nuovo nei dati online va anche in `firebase/database.rules.json` e nell'informativa.
- Un permesso Android nuovo va giustificato in Play Console.
- Il livello API di destinazione sale ogni anno (31 agosto): oggi 36.
