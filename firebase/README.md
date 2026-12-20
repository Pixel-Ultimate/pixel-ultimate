# Pixel Ultimate · Firebase per Godot

Configurazione locale del Realtime Database. Lasciare invariato il valore privato di `ut/adminKey`. Non inserire mai il valore nel repository, nei log o nelle build. Il pannello salva il codice sul dispositivo amministrativo. Usarlo solo su dispositivi protetti. La chiave condivisa non permette di revocare un singolo gestore. Gli accessi alla console vanno assegnati individualmente con verifica in due passaggi e privilegi minimi.

## Prima della pubblicazione

1. Conservare una copia protetta delle regole in uso e dei dati. Verificare il progetto e l’istanza europe-west1. Le regole qui riguardano Realtime Database. Verificare separatamente Cloud Firestore e chiudere gli accessi client se inutilizzato.
2. Nella cartella firebase usare Node 22 e Java 21. Eseguire `npm install`, `npm test` e `npm run emulator`. Conservare il lockfile dopo la verifica delle dipendenze. I test delle regole usano solo localhost e il progetto demo. Provare anche un ambiente di collaudo con autenticazione anonima attiva, due utenti e un amministratore. Verificare classifica, ricerca avversario, aggiornamento rosa, premi, cambio stagione, revoca statistiche e cancellazione con riavvio.
3. Preparare il processo di cancellazione descritto sotto. Coordinare l’uscita del nuovo client con la pubblicazione delle regole. Le versioni precedenti, anche web, possono perdere l’accesso online. Bloccarne l’uso prima della migrazione. Non riaprire le letture pubbliche.
4. Solo dopo i test selezionare il progetto ultimate-frisbee-e640e nella console, aprire Realtime Database → Regole e pubblicare il contenuto di database.rules.json. Evitare di importare il file nella scheda Dati. Controllare le richieste rifiutate e ripetere le verifiche. La vecchia procedura ut/ctl e le autorizzazioni permanenti ut/admins non sono più utilizzate. Esaminare in console gli eventuali valori obsoleti, inclusa la copia della chiave in ut/ctl, prima di rimuoverli.

## Cancellazioni

Su un ambiente fidato separato dal gioco configurare le credenziali predefinite Google per Admin SDK con accesso a Firebase Auth e al database del progetto. Preferire un’identità di servizio gestita. Non distribuire file di credenziali. Il comando punta alla produzione.

- `node processa.mjs` legge soltanto le richieste e stampa i conteggi.
- `node processa.mjs --applica` esegue le cancellazioni definitive richieste. Pianificarlo ad esempio ogni ora su un solo host, evitando esecuzioni sovrapposte. Controllare il codice di uscita e gestire gli errori. Senza questo processo le richieste restano in attesa.
- Vengono eliminati solo gli UID in deletionRequests, inclusi quelli tecnici revocati. Nessuna eliminazione per inattività. La richiesta blocca gli accessi del profilo. Dopo la rimozione Auth, una singola scrittura rimuove i dati dalle due modalità e dalle stagioni e attiva blockedUntil. Il processo riprova le richieste incomplete e rimuove i blocchi scaduti. I totali aggregati restano invariati. Definire separatamente la conservazione dei backup.

## Segnalazioni e moderazione

I giocatori segnalano il nome di un altro giocatore con una scrittura in `ut/reports/<chi segnala>/<chi è segnalato>` (campi `n`, `r` = o|i|a, `at`): solo scrittura, una sola per giocatore, mai a nome di altri, nessuna lettura dal client. Le regole sono in `database.rules.json` e provate in `rules.test.mjs`.
- `node modera.mjs --elenco` (o il workflow «Firebase · moderazione dei nomi») legge le segnalazioni raggruppate per giocatore.
- `node modera.mjs --rimuovi UID [--applica]` toglie un giocatore: scrive la richiesta di cancellazione e pulisce le sue segnalazioni; poi lavora `processa.mjs --applica` (cancellazione di Auth, rose, classifiche, premi, blocco). Senza `--applica` è una prova a vuoto.
- Stesse credenziali predefinite Google di `processa.mjs`; la logica sta in `moderazione.mjs`, provata in `moderazione.test.mjs`.
Guida completa: `docs/GOOGLE-PLAY.md`.

## App Check per Android

Il collegamento è opzionale e disattivato. Per la build Android definitiva registrare il package e il certificato SHA-256 corretti, configurare Firebase e Play Integrity, usare un export Gradle con Google Services e la dipendenza firebase-appcheck-playintegrity. Abilitare pixel_ultimate/app_check_android in project.godot solo nella build configurata. Verificare su dispositivo firmato l’inizializzazione Firebase, il bridge Java, il rinnovo e le metriche delle richieste. Se il provider è abilitato e manca il token, la richiesta si ferma. Attendere la verifica di tutte le piattaforme distribuite prima di imporre App Check in console. Per iOS occorre ancora un provider nativo.

## Limiti

L’autenticazione anonima permette ancora a chi crea un account di leggere identificativi nelle classifiche e consultare singole rose. I limiti per richiesta e il controllo della frequenza per UID tecnico non garantiscono l’assenza di abusi. I risultati sono calcolati dal client. Le sessioni amministrative durano al massimo 120 secondi e vengono rinnovate a ogni operazione. La scadenza invalida i privilegi anche se l’app si chiude senza rimuovere la sessione.

[Anteprime della cancellazione](../docs/anteprime/Anteprime-Firebase.png) · [Consenso nelle quattro lingue](../docs/anteprime/Statistiche.png)
