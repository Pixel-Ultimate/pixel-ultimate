# CI/CD Android e iOS

Pixel Ultimate usa il progetto Godot in radice, con i preset `Android` e `iOS` in `export_presets.cfg`. Entrambe le pipeline leggono la versione di Godot da `.godot-version` (attualmente 4.7.2-stable).

| Workflow GitHub Actions | Avvio | Risultato |
|---|---|---|
| **Android · build e distribuzione (testing)** | Dopo la verifica su `main` se cambia il gioco Android. Supporta anche il push o l’avvio manuale su `testing` | APK in `apk-prova` per 30 giorni. Firebase è un passaggio facoltativo dopo l'upload dell'artefatto. |
| **iOS manuale · ShipThis (consuma un utilizzo)** | **Run workflow**, seleziona un ramo e spunta la conferma | Un utilizzo ShipThis per un'IPA demo in `ios-ipa-demo` per 30 giorni. |
| **iOS manuale · Xcode / firma Apple** | **Run workflow** esplicito, su macOS GitHub | Progetto Xcode compilato senza firma, oppure IPA ad hoc con le credenziali Apple del proprietario. |

Il flusso Android riusa `android.yml` per compilare e `distribuzione.yml` per Firebase. Rimane disponibile il workflow **Build Android** per gli export manuali di debug o release e per le verifiche di export sulle pull request. Queste esecuzioni producono solo artefatti. I due workflow iOS accettano solo `workflow_dispatch` e nessun altro workflow li richiama.

Dopo una verifica riuscita su `main`, **Aggiorna testing da main** confronta il codice verificato con l’ultima versione su `testing`. Se cambiano il gioco, le risorse o gli strumenti di export Android, avanza `testing` e avvia la pipeline Android per quel commit. Le modifiche alla sola documentazione o ai controlli CI resteranno in attesa della prossima modifica Android. Gli invii a Firebase richiedono `MOBILE_FIREBASE_ENABLED=true` e la configurazione descritta sotto.

Il ramo `testing` segue `main` senza riscrivere la cronologia. Se ha commit propri, il workflow si ferma e segnala il problema. Il numero di commit del checkout diventa il `versionCode` Android. GitHub Actions serializza le esecuzioni Android sul ramo. Se arrivano più aggiornamenti durante una build, GitHub può sostituire l'esecuzione in attesa con quella più recente.

Per un rilascio manuale scegli `testing` in **Run workflow**. Lascia vuoto il campo **Commit atteso**, che l’automazione usa per verificare che la build corrisponda esattamente al commit approvato.

## Android

Per una build manuale apri **Actions → Android · build e distribuzione (testing) → Run workflow**, scegli `testing` e aggiungi eventuali note. Apri l'esecuzione e scarica **Artifacts → apk-prova**. Il runner Ubuntu usa Node.js 22, JDK 17 e l'SDK Android del runner. Gli script esistenti verificano le impronte dei template Godot e controllano firma, package, versione e orientamento dell'APK.

Per gli aggiornamenti usa sempre il package della build già installata, lo stesso certificato e un numero di build crescente. La CI conserva l'APK anche quando Firebase è disattivato, i valori sono incompleti oppure l'upload fallisce. In assenza della chiave dedicata viene generato un APK di debug con una chiave temporanea. Usa questo artefatto per verifiche isolate, perché cambiarne la firma impedisce di aggiornarlo in-place.

### Chiave di test e identificativo

Se i tester hanno già una build, recupera il package e la **stessa** chiave con cui è stata firmata. Per un gruppo nuovo, genera una chiave dedicata con il JDK una sola volta, fuori dal repository. Usa la stessa password per il keystore e la chiave Godot.

```powershell
keytool -genkeypair -keystore "$HOME\pixel-ultimate-test.jks" -storetype JKS -alias pixel-ultimate-test -keyalg RSA -keysize 2048 -validity 10000
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$HOME\pixel-ultimate-test.jks")) | Set-Clipboard
```

In **Settings → Secrets and variables → Actions** registra questi valori. Base64 è una codifica. Incolla il valore nel secret, svuota gli appunti e conserva una copia sicura del file e delle password.

| Nome | Dove | Valore |
|---|---|---|
| `APP_ID_ANDROID` | Variable | Package effettivo, uguale all'app già installata e a quella registrata in Firebase. |
| `ANDROID_DEBUG_KEYSTORE_BASE64` | Secret | Intero file della chiave di test, codificato Base64. |
| `ANDROID_DEBUG_KEYSTORE_PASSWORD` | Secret | Password scelta per il keystore e la chiave di test. |
| `ANDROID_DEBUG_KEY_ALIAS` | Secret | Alias della chiave, per esempio `pixel-ultimate-test` se usato nel comando. |

Per aggiornare un secret usa **Update**. Ripristina la stessa chiave dal backup se necessario. Generarne una nuova cambia il certificato e richiede una nuova installazione. Se devi cambiare canale, usa prima la funzione di esportazione dei salvataggi del gioco. Le credenziali `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` e `ANDROID_KEY_ALIAS` servono solo all'export manuale Android **release**. [Istruzioni Android](BUILD-ANDROID.md)

### Attivare Firebase App Distribution

1. Registra un'app Android in Firebase con lo stesso package di `APP_ID_ANDROID`. Copia l'**App ID** dalla configurazione dell'app. Ha il formato `1:…:android:…`; il package name è il valore che hai usato per registrare l'app.
2. In **App Distribution → Tester e gruppi** del progetto `pixel-ultimate-test`, crea il gruppo con alias `android-interni`. Aggiungi solo i collaboratori interni autorizzati. Verifica che nessun tester ufficiale di Google Play sia incluso. Il workflow controlla l’alias, non gli iscritti. Il gruppo precedente `tester-android` e le liste Play rimangono invariati.
3. Configura l'accesso a Google con Workload Identity Federation oppure con l'account di servizio. Imposta `MOBILE_FIREBASE_ENABLED=true` quando vuoi autorizzare il caricamento automatico da `testing`.

| Nome | Dove | Valore |
|---|---|---|
| `MOBILE_FIREBASE_ENABLED` | Variable | `true` per attivare la distribuzione. Rimuovi la variabile per sospenderla. |
| `FIREBASE_PROJECT_ID` | Variable | `pixel-ultimate-test`. |
| `FIREBASE_ANDROID_APP_ID` | Variable | App ID Android di Firebase. |
| `FIREBASE_TESTER_GROUP` | Variable | Solo `android-interni`. |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | Variable | Nome completo del provider OIDC Google, se usi la federazione. |
| `GCP_SERVICE_ACCOUNT` | Variable | Email dell'account di servizio a cui il provider concede l'accesso. |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | Secret | In alternativa alla federazione, chiave JSON completa di un account dedicato con il ruolo Firebase App Distribution Admin. |

Con la federazione limita almeno il trust al repository e a `refs/heads/testing`. Per l'alternativa JSON, crea la chiave in Google Cloud IAM, copiala nel secret senza stamparla e rimuovi il file locale dopo averla registrata. Per ruotarla, aggiorna il secret con la nuova chiave, convalida una distribuzione autorizzata e revoca la vecchia. [Configurazione Google Cloud](FIREBASE-APP-DISTRIBUTION.md) · [Firebase CLI](https://firebase.google.com/docs/app-distribution/android/distribute-cli)

## iOS con ShipThis

1. Crea un account ShipThis e un progetto Godot iOS seguendo la guida ufficiale. Usa il progetto nella radice di questo repository. Puoi creare il progetto e generare il token senza avviare una compilazione. Il comando ufficiale per una nuova chiave del progetto è `shipthis apiKey create`. Il progetto di prova usa le credenziali demo del servizio.
2. Inserisci il token come secret GitHub `SHIPTHIS_TOKEN`. Crea la variabile `SHIPTHIS_GAME_ID` con l'UUID del progetto dal pannello ShipThis o dal campo `project.id` del suo `shipthis.json`. Crea la variabile `APP_BUNDLE_ID_IOS` con il bundle identifier che intendi mantenere sul telefono. Il workflow passa l'UUID alla CLI e prepara il preset in una copia temporanea. Se devi ruotare il token, aggiorna il secret e revoca quello vecchio in ShipThis.
3. Per autorizzare **un utilizzo**, apri **Actions → iOS manuale · ShipThis (consuma un utilizzo) → Run workflow**. Scegli il ramo, spunta la conferma e avvia. Controlla prima quota e condizioni correnti nel tuo account. Dopo un errore, leggi il log prima di decidere se autorizzare un nuovo run. **Re-run jobs** si ferma prima della chiamata a ShipThis.
4. A esecuzione riuscita scarica **Artifacts → ios-ipa-demo**. Il riepilogo riporta il bundle identifier effettivo letto dall'IPA. La firma demo può imporre un identificativo diverso da quello richiesto. La CLI usa `--useDemoCredentials` e `--skipPublish`; l'IPA demo resta un artefatto GitHub.

La CLI ufficiale `shipthis@0.1.64` espone il download dell'IPA e il controllo della pubblicazione. L'Action ufficiale espone un flusso di invio agli store. Il workflow invia a ShipThis una sola richiesta di build; il monitoraggio e il download del risultato fanno parte dello stesso comando. [CLI ufficiale e modalità demo](https://github.com/shipth-is/cli#can-i-build-my-game-as-apkaabipa-without-an-apple-or-google-account) · [Action ufficiale](https://github.com/shipth-is/action)

### Scaricare e aprire l'IPA da Windows

Installa Sideloadly e GitHub CLI. Esegui `gh auth login` e accedi a un account con accesso ad Actions. Dalla radice del repository lancia:

```powershell
powershell -NoProfile -ExecutionPolicy RemoteSigned -File .\tools\apri-ultima-ipa.ps1
```

Il comando usa `RemoteSigned` per il singolo processo PowerShell. Lo script scarica l'artefatto dell'ultima esecuzione manuale. Un errore, un'esecuzione in corso o un artefatto scaduto producono un messaggio e un riferimento alla pagina GitHub. Se in Windows le IPA sono associate a Sideloadly, lo script usa l'associazione. Altrimenti seleziona il file in Esplora file per trascinarlo in Sideloadly. Puoi anche passare `-SideloadlyPath 'C:\percorso\Sideloadly.exe'` per aprire il programma accanto al file.

Collega e autorizza l'iPhone, selezionalo in Sideloadly e completa la rifirma e l'installazione nell'interfaccia. Può servire il Developer Mode su iOS. Per provare un aggiornamento, usa lo stesso Apple ID/team e lo stesso identificativo **dopo la rifirma**, inclusa qualsiasi opzione di identificativo personalizzato. Se iOS propone di rimuovere l'app o l'identità è cambiata, esporta prima i salvataggi dal gioco e verifica l'identificativo. La firma con Apple ID gratuito è temporanea (tipicamente sette giorni) e soggetta ai limiti del Personal Team. Un'IPA demo va comunque verificata sul dispositivo, perché provisioning, entitlement o regole di iOS possono impedirne la rifirma o l'installazione. [Sideloadly](https://sideloadly.io/) · [Programmi Apple](https://developer.apple.com/support/compare-memberships/)

### Passare a TestFlight

Quando scegli di attivare Apple Developer Program, mantieni il bundle identifier che puoi registrare nel tuo team, crea l'app in App Store Connect e configura la firma sul progetto ShipThis. Le credenziali Apple per la pubblicazione futura includono una chiave App Store Connect dedicata (file `.p8`, Key ID, Issuer ID) e il certificato e il profilo richiesti dal metodo scelto. Per il flusso nativo Apple ad hoc esistono già `APPLE_TEAM_ID`, `IOS_CERTIFICATE_P12_BASE64`, `IOS_CERTIFICATE_PASSWORD` e `IOS_PROVISIONING_PROFILE_BASE64`, con `IOS_IDENTITA_FIRMA` facoltativa. Sono configurazioni distinte. L'upload a TestFlight è ora nel workflow `ios.yml` (opzione `testflight`, solo manuale e solo da `main`): segreti, profilo App Store e passi in [BUILD-IOS.md](BUILD-IOS.md#testflight-installare-senza-cavo). Resta un opt-in esplicito a ogni avvio. Per i tester esterni possono servire i controlli Beta App Review e l'invito tramite TestFlight. [Firma iOS](BUILD-IOS.md) · [TestFlight](https://developer.apple.com/testflight/)

## Risoluzione dei problemi

- **Android rifiuta l'aggiornamento.** Confronta package, impronta del certificato e `versionCode` dei due APK. Evita di disinstallare la build con i salvataggi. Se hai perso la chiave, esporta i salvataggi prima di reinstallare.
- **APK presente, Firebase saltato.** Nel riepilogo trovi i prerequisiti mancanti. Se l'autenticazione fallisce, verifica trust, ruolo IAM, account di servizio e alias del gruppo. Il file APK resta recuperabile.
- **ShipThis fallisce o l'IPA manca.** Verifica versione, token, UUID e log. Se il comando ha già inviato la richiesta, controlla il suo stato prima di decidere se avviare un nuovo run. Un timeout GitHub non conferma l'annullamento del job remoto.
- **Sideloadly non installa l'IPA.** Controlla scadenza, Developer Mode, firma, versione iOS e bundle effettivo. Il download è automatizzato. Firma, conferme di iOS e prova dell'aggiornamento richiedono il dispositivo.
