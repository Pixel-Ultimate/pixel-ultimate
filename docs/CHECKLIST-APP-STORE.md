# Checklist App Store (Apple)

Stato al 20/12/2026. Non è un parere legale e **non garantisce l'approvazione**: Apple decide in revisione. Le regole di Apple cambiano: le date qui sotto vanno ricontrollate sulle pagine ufficiali il giorno dell'invio
(<https://developer.apple.com/news/upcoming-requirements/> e le Linee guida di revisione dell'App Store).
Stati: **CONFORME** (provato nel codice o in CI), **DA VERIFICARE SU DISPOSITIVO** (serve un iPhone/iPad o un Mac), **DA VERIFICARE IN CONSOLE** (App Store Connect), **RICHIEDE DECISIONE DEL PROPRIETARIO**, **NON APPLICABILE**.

## Requisiti tecnici

| Requisito | Stato | Dettaglio |
|---|---|---|
| Build con Xcode 26 e SDK iOS 26 (obbligatorio per i caricamenti dal 28/04/2026, secondo la pagina «Upcoming requirements» di Apple, letta il 20/12/2026) | CONFORME in CI | `ios.yml` selezionava Xcode 26 su `macos-15` fino al 20/12/2026; ora è sostituito dalla riga sotto |
| Build con Xcode 27 e SDK iOS 27 (obbligatorio per i caricamenti da **aprile 2027**: avviso ITMS-90725 ricevuto da Apple dopo la build 345, 20/12/2026) | **IN CI, DA PROVARE** | `ios.yml` ora usa sempre Xcode 27 (immagine GitHub `xcode-27`, solo Apple Silicon). **Non ancora provato** con Godot 4.7.2: prima compilazione senza firma, poi TestFlight. Se non compila serve un Godot più recente (decisione di architettura: chiedere) |
| Target minimo di distribuzione iOS 13 o superiore (requisito Apple dal 09/09/2026, stessa pagina) | **DA VERIFICARE SU DISPOSITIVO / MAC** | il valore del progetto è quello del modello di Godot 4.7.2: da leggere nell'`Info.plist` esportato (il rapporto di `ios.yml` stampa le chiavi principali) |
| Archivio firmato e caricamento su TestFlight | Scritto, **non ancora provato** su GitHub (`docs/BUILD-IOS.md`) | servono variabili e secret del proprietario |
| Firma, certificato di distribuzione, profilo App Store | **RICHIEDE DECISIONE DEL PROPRIETARIO** | non si creano né si sostituiscono qui |
| Bundle identifier definitivo e Team ID | **RICHIEDE DECISIONE DEL PROPRIETARIO** | `APP_BUNDLE_ID_IOS`, `APPLE_TEAM_ID`; non modificati |
| Manifesto della privacy (`PrivacyInfo.xcprivacy`) con le ragioni delle API di sistema e i dati raccolti | **DA VERIFICARE SU MAC** | il preset dichiara User ID, Gameplay Content, Other User Content (collegati, App Functionality) e Product Interaction (non collegato, Analytics), nessun tracciamento; ragioni delle API: valori predefiniti di Godot. Il riepilogo di `ios.yml` mostra il file generato (vedi `docs/PRIVACY-E-DATI.md`) |
| Orientamento, iPhone e iPad, schermate sicure (notch, indicatore Home) | **DA VERIFICARE SU DISPOSITIVO** | `Layout` + rapporto di `Info.plist` in `ios.yml`; impaginazione provata su 15 risoluzioni (`test_impaginazione.gd`) |
| Icona 1024×1024 senza trasparenza, schermata di avvio | **FILE PRONTO, DA VERIFICARE IN CONSOLE** | `assets/immagini/icona.png` è 1024×1024, RGB senza trasparenza (20/12/2026): Godot ne ricava tutte le misure di iOS senza ingrandirla. `avvio.png`; controllare nell'archivio |
| Nessuna API vietata o SDK di terzi | CONFORME | nessun plugin nativo (`.gdextension`) né SDK nel repository |
| Prestazioni, memoria, batteria su iPhone vecchi | **DA VERIFICARE SU DISPOSITIVO** | `docs/PRESTAZIONI-MOBILE.md`; misure di Linux non sostituiscono quelle su telefono |

## App Store Connect (le compila il proprietario)

| Voce | Stato | Nota |
|---|---|---|
| App Privacy (tipi di dati) | **DA VERIFICARE IN CONSOLE** | usare la mappa di `docs/PRIVACY-E-DATI.md` (identificativo anonimo, nome squadra, punti, conteggi facoltativi; nessun tracciamento) |
| URL dell'informativa e di assistenza | **DA VERIFICARE IN CONSOLE** | pagine del sito: da allineare (`docs/GOOGLE-PLAY.md`, «Da allineare con il sito») |
| Eliminazione dell'account (regola 5.1.1(v)): se l'app permette di creare un profilo, deve permettere di eliminarlo dall'app | CONFORME nel codice | Impostazioni › Privacy › «Elimina profilo online» (doppia conferma); esecuzione sul server da attivare (`FIREBASE_WIF_PROVIDER`, `FIREBASE_SERVICE_ACCOUNT`) |
| Contenuti generati dagli utenti (regola 1.2): filtro, segnalazione, blocco, contatto, rimozione tempestiva | CONFORME nel codice | `FiltroNomi`, segnala/nascondi, `moderazione-firebase.yml`; **le regole Firebase nuove vanno pubblicate** |
| Età: classificazione | **DA VERIFICARE IN CONSOLE** | risposte attese in `docs/google-play/sicurezza-dati.md` (nessuna violenza, azzardo, acquisti; interazione tra utenti limitata ai nomi). se App Store Connect propone un questionario aggiornato sull’età, compilarlo con gli stessi fatti |
| Crittografia (esportazione) | **RICHIEDE DECISIONE DEL PROPRIETARIO** | il gioco usa solo HTTPS di sistema; la dichiarazione (`ITSAppUsesNonExemptEncryption`) è del proprietario e non è stata impostata qui |
| Acquisti in-app | **NON APPLICABILE** | nessuno |
| Account demo per la revisione | **NON APPLICABILE** | nessun login: le Sfide online chiedono solo un nome |
| Schermate per iPhone e iPad (dimensioni richieste da Apple) | **DA VERIFICARE IN CONSOLE** | si fanno da simulatore o dispositivo; non si usano immagini non reali |
| Nome, sottotitolo, descrizione, parole chiave | **RICHIEDE DECISIONE DEL PROPRIETARIO** | non usare marchi altrui né «Frisbee» da solo senza verifica (`docs/LICENZE-E-ATTRIBUZIONI.md`); dire che non c'è affiliazione con leghe o club |
| Diritti su nomi e stemmi reali | **RICHIEDE DECISIONE DEL PROPRIETARIO** | `docs/LICENZE-E-ATTRIBUZIONI.md`: oggi **non documentati** |
| Note per il revisore | consigliato | spiegare le Sfide online anonime, la moderazione dei nomi e come eliminare il profilo |

## Prima dell'invio (nell'ordine)

1. Pubblicare le regole Firebase aggiornate e impostare le variabili GitHub (`docs/SICUREZZA.md`).
2. Decidere la sorte dell'Amministrazione nelle build pubbliche (`docs/SICUREZZA.md`).
3. Chiudere i diritti sui nomi e stemmi reali (`docs/LICENZE-E-ATTRIBUZIONI.md`).
4. Archivio firmato → TestFlight → prove su un iPhone e un iPad veri (tocco, notch, pausa e ripresa, audio con silenzioso, chiamata in arrivo, VoiceOver sui comandi principali).
5. Controllare nell'archivio: `PrivacyInfo.xcprivacy`, `Info.plist`, icona, target minimo.
6. Compilare App Privacy, età, crittografia; poi inviare.
