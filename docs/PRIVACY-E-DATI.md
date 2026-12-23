# Privacy e dati

Mappa dei dati ricavata **dal codice** (non da come si vorrebbe che fosse). Serve per compilare App Privacy (Apple), Sicurezza dei dati (Google), l'informativa e la cancellazione.
Non è un parere legale. Titolare, indirizzo di contatto, tempi di conservazione e dichiarazioni vanno decisi dal proprietario: dove mancano sono segnati **RICHIEDE DECISIONE DEL PROPRIETARIO**.
Testi pronti da copiare: `docs/google-play/` (informativa, sicurezza dei dati, cancellazione) e `docs/GOOGLE-PLAY.md` (cosa allineare sul sito).

## Quadro

- **Si gioca senza account e senza internet.** Carriera, partite, collezioni, torneo e impostazioni restano nei file dell'app (`user://`, cartella privata del gioco); il backup automatico di Android è spento (`user_data_backup/allow=false`).
- **Nessuna pubblicità, nessuna analisi di terzi, nessun acquisto con denaro vero.** Non ci sono SDK di terzi nel gioco: l'unico servizio esterno è Firebase (Authentication e Realtime Database) chiamato via HTTPS dal codice del gioco (`servizi/online/`).
- **Permessi Android**: solo `INTERNET` e `VIBRATE`. Nessun permesso iOS per posizione, foto, contatti, microfono, fotocamera.
- **Configurazione pubblica**: indirizzo del database e chiave API web di Firebase sono pubblici per natura; la sicurezza sta nelle regole (`firebase/database.rules.json`). Nessuna credenziale di servizio nel repository (controllo `npm run controlli`).

## Che cosa lascia il dispositivo, quando e perché

| Dato | Percorso Firebase | Quando | Perché | Visibile ad altri |
|---|---|---|---|---|
| Identificativo anonimo (UID di Firebase Authentication) | `ut/players/$uid`, `uh/players/$uid`, ecc. | Solo scegliendo un nome nelle Sfide online | Riconoscere il profilo | No (appare solo come chiave del profilo) |
| Nome della squadra scelto dal giocatore | `ut/players`, `uh/players` | Come sopra | Classifica e sfide | **Sì, pubblico** |
| Rosa online, punti, vittorie, sconfitte, partite | `ut/teams`, `uh/teams`, `ut/players` | Come sopra | Classifica e ricerca di avversari | Sì (rosa, punti, record) |
| Premi assegnati | `ut/gifts/$uid` | Quando l'amministratore li assegna | Funzione dell'app | No |
| Segnalazione di un nome | `ut/reports/$uid` | Solo se il giocatore segnala | Moderazione | No (solo moderatore) |
| Conteggi giornalieri senza nomi, con un codice tecnico separato dal profilo | `ut/stats/$d`, `ut/statRate/$uid` | **Solo se si accende «Statistiche facoltative»** (spente di partenza) | Capire come si usa il gioco | No |
| Richiesta di cancellazione | `deletionRequests/$uid` | Quando il giocatore elimina il profilo | Cancellazione dei dati dal server | No |
| Indirizzo IP, dati di connessione | — | A ogni chiamata a Google | Trattati da Google per il servizio (non li leggiamo) | No |

Non vengono raccolti: nome vero, email, telefono, posizione, contatti, foto, file, informazioni finanziarie, salute. Il giocatore reale non è identificabile dai dati del gioco.
Dei giocatori reali presenti nei campionati entrano nel gioco solo nome, ruolo, età e Overall (regola del progetto); nessuna data di nascita.

## Mappa per Apple (App Privacy) e per Google (Sicurezza dei dati)

Le risposte sono le stesse in sostanza; le tabelle complete sono in `docs/google-play/sicurezza-dati.md`. In sintesi:

| Categoria | Raccolto | Collegato all'identità | Tracciamento | Facoltativo |
|---|---|---|---|---|
| Identificativi › ID utente (UID anonimo) | Sì, solo con le Sfide online | Sì, al profilo di gioco (non alla persona) | **No** | Sì |
| Contenuti degli utenti › altri contenuti (nome della squadra, rosa) | Sì, solo con le Sfide online | Sì | No | Sì |
| Dati di utilizzo › interazione col prodotto (punti, record; conteggi anonimi se accese le statistiche) | Sì | Punti e record sì; conteggi no | No | Sì |
| Posizione, contatti, foto, finanziari, salute, cronologia | **No** | — | — | — |
| Diagnostica e arresti anomali di terzi | **No** (nessun SDK) | — | — | — |

Stato: **DA VERIFICARE IN CONSOLE** (compila il proprietario). Le risposte vanno ricontrollate se cambia un campo scritto sul server.

### Privacy Manifest di Apple

Apple chiede `PrivacyInfo.xcprivacy` e le «ragioni» per l'uso di certe API di sistema (timestamp dei file, spazio su disco, orologio di avvio, preferenze). Godot 4.7.2 lo genera
dal preset iOS (`privacy/*_access_reasons`, `privacy/collected_data/*`).

- **Ragioni delle API**: il preset lascia i valori predefiniti di Godot 4.7.2 (timestamp dei file DDA9.1 e C617.1, spazio su disco E174.1 e 85F4.1, orologio di avvio 35F9.1), quelli dell'uso del motore. Non si sono inventati codici di motivo.
- **Dati raccolti** (dal 20/12/2026 nel preset, come la proposta per App Store Connect di «Consegna per gli store»): nessun tracciamento (`privacy/tracking_enabled=false`) e quattro tipi.

| Tipo (Apple) | Opzione di Godot | Collegato all'utente | Finalità | Che cosa |
|---|---|---|---|---|
| User ID | `user_id` | Sì | App Functionality | UID del profilo online; ID tecnico delle statistiche, usato solo per limitare gli invii ripetuti |
| Gameplay Content | `gameplay_content` | Sì | App Functionality | nome della squadra, rose, risultati, abbinamenti, classifiche e premi online (non i salvataggi che restano sul dispositivo) |
| Other User Content | `other_user_content` | Sì | App Functionality | segnalazioni dei nomi: nome contestato, motivo, orario (la sicurezza rientra in App Functionality per Apple) |
| Product Interaction | `product_interaction` | No | Analytics | statistiche facoltative: contatori giornalieri sommati per tutti i giocatori, senza ID accanto (`ut/stats/<giorno>/<metrica>`) |

`tests/unita/test_legale.gd` controlla che il preset dica esattamente questo e che ogni opzione abbia un nome che Godot conosce (un nome sbagliato Godot lo ignora in silenzio).
Se cambiano i dati scritti sul server, si cambiano insieme il preset, questa tabella, il test e la scheda App Privacy.
Stato: **DA VERIFICARE SU MAC** — il riepilogo di `ios.yml` mostra il `PrivacyInfo.xcprivacy` esportato: deve contenere i quattro `NSPrivacyCollectedDataType…` della tabella; le risposte in App Store Connect devono coincidere.

## Cancellazione

- **Nel gioco**: Impostazioni › Privacy › «Elimina profilo online» (due conferme): il profilo si scollega subito e la richiesta va in `deletionRequests/$uid`; le regole bloccano da quel momento letture e scritture di quell'UID.
- **Sul server**: il workflow `cancellazioni-firebase.yml` elabora le richieste (profilo, rose, classifiche, premi); testato su emulatore (`worker.test.mjs`). **Si attiva solo con le variabili GitHub `FIREBASE_WIF_PROVIDER` e `FIREBASE_SERVICE_ACCOUNT`** (azione del proprietario). Il termine dichiarato ai giocatori è «entro 30 giorni».
- **Senza l'app**: pagina del sito (`Legale.URL_CANCELLAZIONE`), da allineare con il flusso (differenze in `docs/GOOGLE-PLAY.md`).
- **Dati locali**: si tolgono disinstallando il gioco o dal sistema; il giocatore può esportarli (file di backup senza token né codici: `test_segreti_locali.gd`).
- **Dati del giocatore che resta nelle classifiche mensili chiuse**: i conteggi aggregati senza nomi restano nei totali (dichiarato nell'informativa).

## Conservazione

I dati del profilo online restano finché non si chiede la cancellazione; nessun profilo viene cancellato per inattività (oggi). Un tempo massimo di inattività è una scelta del proprietario:
**RICHIEDE DECISIONE DEL PROPRIETARIO** (nessun valore è stato inventato).

## Minori

Il gioco non è pensato per i minori di 13 anni (fasce consigliate 13+). Il nome della squadra è l'unico testo libero visibile ad altri: ha regole da accettare, filtro automatico, segnalazione e rimozione (#294, #295).
**Rose dei campionati.** Le persone reali che nel 2026 hanno meno di 18 anni compaiono con nome e cognome inventati, tranne quelle per cui il proprietario ha indicato che il nome vero si può usare; ruolo, età, caratteristiche e aspetto del personaggio non cambiano. `dati/json/identita.json` contiene solo impronte, mai i nomi. `node tools/dati/identita.js cerca` cerca nomi rimasti e i controlli statici lo eseguono sui dati a ogni verifica. I salvataggi vecchi si aggiornano da soli alla prima apertura. Restano fuori, e serve una decisione del proprietario: la cronologia Git (pubblica) e i file della PWA congelata in `legacy-pwa/`. Una squadra online già caricata mostra il cognome di prima finché il suo proprietario non si sincronizza.
Stato: **CONFORME nel codice**; dichiarazioni di pubblico e classificazione **DA VERIFICARE IN CONSOLE**.

## Dove si cambia

| Se cambia… | Si aggiornano |
|---|---|
| Un campo scritto su Firebase | `firebase/database.rules.json`, questa mappa, `docs/google-play/sicurezza-dati.md`, informativa del sito, test delle regole |
| Un SDK o servizio nuovo | tutto: informativa, App Privacy, Sicurezza dei dati, `docs/LICENZE-E-ATTRIBUZIONI.md`, Privacy Manifest |
| Il termine di cancellazione | testo in `informativa.gd` (e traduzioni), sito, `docs/google-play/` |
