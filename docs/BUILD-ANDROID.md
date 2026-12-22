# Build Android

**Stato (tappa M3)**: il 28/11/2026 il proprietario ha chiesto di accettare la licenza dell'SDK Android nella sessione di sviluppo; da lì è stato costruito e controllato un **APK di prova vero** (57,8 MB con il modello di debug, firma valida, version code e versione giusti, target SDK 36, solo i permessi INTERNET e VIBRATE, arm64-v8a e armeabi-v7a, orientamento orizzontale). Il primo APK ha trovato due errori che nessun test vedeva, entrambi corretti: mancava la compressione delle texture ETC2/ASTC (obbligatoria per Android e iOS, ora in `project.godot` e protetta da un test) e il controllo dell'orientamento del workflow si aspettava il formato sbagliato.
**Non ancora provati**: l'APK su un telefono vero e l'esecuzione di `android.yml` su GitHub.

## Cosa è configurato

| Cosa | Valore | Dove |
|---|---|---|
| Nome | Pixel Ultimate | `export_presets.cfg` (`package/name`) |
| Identificativo | **da scegliere (D3)**; per le build di prova provvisorio `com.example.pixelultimate` | variabile `APP_ID_ANDROID`, inserita in CI da `tools/prepara-export.js` |
| Versione del gioco | `1.0.0` | `project.godot` (`application/config/version`) |
| Version code | numero di commit (`git rev-list --count HEAD`), sempre crescente; **lo stesso numero della build iOS** | calcolato in CI |
| Orientamento | orizzontale con sensore (entrambi i lati) | `project.godot` (`display/window/handheld/orientation=4`) |
| Permessi | solo `INTERNET` e `VIBRATE` | `export_presets.cfg` |
| Architetture | `arm64-v8a` e `armeabi-v7a` | `export_presets.cfg` |
| Renderer | Compatibility (OpenGL ES 3) | `project.godot` |
| Icona | provvisoria: quella della PWA (512×512) | `assets/immagini/icona.png`; le icone adattive arrivano nella tappa M11 |
| SDK minimo / di destinazione | 24 / 36 (valori predefiniti di Godot 4.7.2) | non modificati |
| Formato | APK con il modello precompilato; niente Gradle, niente AAB per ora | `gradle_build/use_gradle_build=false` |

## Valori che deve fornire il proprietario

| Cosa | Dove va | Note |
|---|---|---|
| Identificativo dell'app (D3) | variabile `APP_ID_ANDROID` | formato `it.esempio.pixelultimate`: minuscole, numeri, trattino basso, almeno due parti. **Non si può cambiare dopo la pubblicazione sul Play Store** |
| Keystore di release | secret `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` | serve per le build `release`; vedi sotto. **Se si perde non si può più aggiornare l'app**: tenerne una copia fuori da GitHub |
| Keystore di debug fisso (consigliato) | secret `ANDROID_DEBUG_KEYSTORE_BASE64`, `ANDROID_DEBUG_KEYSTORE_PASSWORD`, `ANDROID_DEBUG_KEY_ALIAS` | con la stessa firma i tester aggiornano l'app senza disinstallarla. Senza, ogni build ha una firma diversa |

Come crearli:

```bash
# keystore di release (password solo con lettere e numeri; Godot vuole la stessa password per archivio e chiave)
keytool -v -genkey -keystore pixelultimate-release.keystore -alias pixelultimate -keyalg RSA -keysize 2048 -validity 10000
base64 -w0 pixelultimate-release.keystore        # su macOS: base64 -i pixelultimate-release.keystore
# keystore di debug fisso (convenzione Android: alias androiddebugkey, password android)
keytool -genkeypair -keystore debug.keystore -storepass android -keypass android -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
base64 -w0 debug.keystore
```

Il testo base64 si incolla in **Settings › Secrets and variables › Actions › New repository secret**. I file `.keystore` non vanno mai nel repository (`.gitignore` e `tools/controlli-radice.js` li bloccano).

## Costruire dalla CI

**Actions › Build Android › Run workflow**: `prova` (firma di debug) o `release` (firma di release). L'APK resta tra gli «Artifacts» del lavoro 7 giorni (`prova`) o 30 (`release`). Il workflow controlla l'APK prima di consegnarlo: firma valida, version code, identificativo e orientamento orizzontale.
Sulle pull request il workflow parte da solo **solo** se cambiano esportazione, progetto o strumenti di build. Se manca un valore per la `release`, il lavoro si ferma e scrive nel riepilogo **esattamente** quali.

## AAB per il test interno di Google Play

1. In GitHub, imposta la variabile Actions `APP_ID_ANDROID` con il package definitivo associato all'app in Play Console. Configura `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` e `ANDROID_KEY_ALIAS` con la **chiave di caricamento**. Se Play ha già registrato il certificato di caricamento, usa la chiave corrispondente. Con Play App Signing, Google gestisce la chiave di firma usata sugli APK consegnati ai tester.
2. Avvia **Actions › Build Android › Run workflow**, scegli il ramo da compilare e il tipo `play`. Usa un `version_code` maggiore dei codici già caricati se il conteggio dei commit non basta. La versione visibile proviene da `project.godot`.
3. Il job usa JDK 17 e il template Gradle di Godot 4.7.2 con Android API 36, Build Tools 36.1.0 e NDK 29.0.14206865. Verifica firma, package, versione, ABI ARM64 e allineamento a 16 KB. Scarica **Artifacts › aab-play** e apri il file ZIP che contiene l'AAB.
4. In Play Console, apri **Test e rilascio › Test › Test interno**, aggiungi i tester e crea una release. Carica l'AAB e controlla che package, versione e certificato corrispondano. Completa Play App Signing se richiesto. Salva la bozza. Per consegnarla ai tester occorre avviare esplicitamente il rollout sul canale interno e condividere il link di adesione.

## Caricamento automatico su Google Play (test interni o chiusi)

Come per TestFlight su iOS: avvii un workflow e la build arriva ai tester dei test interni o dei test chiusi «Alpha». Il primo caricamento di un'app resta manuale (lo richiede Google); da lì in poi basta il workflow.

**Una volta sola (valori del proprietario, mai nel repository):**
1. **Google Cloud**: abilita *Google Play Android Developer API*, crea un **account di servizio** e scarica la sua chiave in formato JSON.
2. **Play Console › Utenti e autorizzazioni › Invita nuovi utenti**: invita l'email dell'account di servizio (finisce con `iam.gserviceaccount.com`) con accesso all'app e permesso di rilasciare nei test interni. Possono servire alcuni minuti prima che valga.
3. **GitHub › Settings › Secrets and variables › Actions**: Secret `PLAY_SERVICE_ACCOUNT_JSON` con il contenuto intero del file JSON; Secret `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` e `ANDROID_KEY_ALIAS` della chiave di caricamento; variabile `APP_ID_ANDROID`.

**Ogni volta:** *Actions › Android · Google Play (test interni o chiusi) › Run workflow*, ramo `main`. `traccia` = `internal` (Test interni, predefinita) oppure `alpha` (Test chiusi - Alpha). `stato` = `completed` (i tester la ricevono subito) oppure `draft` (resta in bozza in Play Console e la avvii tu). Il **version code è il numero di commit di `main`**, lo stesso numero che il workflow iOS dà alla build di TestFlight: nome (`project.godot`) e numero coincidono sui due store, per esempio «1.0.0 (97)» sia su Google Play sia su TestFlight. Prima di costruire il workflow legge da Google Play il numero più alto già caricato: se il numero di commit non lo supera, si ferma subito e dice cosa fare (fare un nuovo commit su `main`, oppure scrivere a mano lo stesso numero in `version_code` qui e in `numero_build` nel workflow iOS). Lo stesso commit non si può caricare due volte con lo stesso numero (Google lo rifiuta). Se Google non risponde, il lavoro si ferma subito, prima di costruire. Da un ramo diverso da `main` il numero non coincide con quello di TestFlight (che parte solo da `main`): il workflow lo segnala con un avviso.

Il workflow carica **solo** nei test interni o nei test chiusi Alpha: non può spedire alla produzione. Per «Alpha» servono, come per il caricamento a mano, l'elenco dei tester e i paesi già impostati in Play Console; l'account di servizio deve avere il permesso *Rilascio di app per i canali di test*. Se qualcosa manca, si ferma e scrive nel riepilogo cosa; se Google rifiuta (permessi, version code già usato, app non trovata) scrive la causa in parole semplici e annulla la modifica a metà. La build dell'AAB tiene in cache le dipendenze di Gradle (la prima volta è più lenta) e, se l'esportazione fallisce per un errore passeggero di rete (come il «429 Too Many Requests» di Maven Central), la ripete una volta dopo 60 secondi; un errore vero si ripete uguale e il lavoro si ferma con la causa nel log. L'AAB resta comunque negli *Artifacts*, quindi si può sempre caricare a mano.

## Costruire sul proprio computer

Servono: JDK 17 o più recente, SDK Android, modelli di esportazione. Con gli strumenti del repository:

```bash
node tools/godot-scarica.js --modelli --solo android     # Godot + modelli Android (circa 1,3 GB scaricati, ne restano pochi MB)
node tools/android-sdk.js                                 # installa i pacchetti dell'SDK e dice a Godot dove stanno JDK e SDK
GODOT=$(node tools/godot-scarica.js)
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-debug "Android" build/PixelUltimate.apk      # APK di prova
```

**Licenza dell'SDK Android**: `tools/android-sdk.js` non accetta mai l'accordo al posto tuo. Se le licenze non sono accettate si ferma e ti dice come: leggi <https://developer.android.com/studio/terms>, poi `sdkmanager --licenses` oppure rilancia con `--accetta-licenze` (accetti tu con quell'opzione). Le immagini dei runner di GitHub hanno già le licenze accettate.
Pacchetti installati (da `docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html`): `platform-tools`, `build-tools;35.0.1`, `platforms;android-35`. NDK e CMake **non servono** per l'APK con il modello precompilato (solo per le build Gradle). Godot accetta qualsiasi build-tools dalla versione 28 al target.

Per installare l'APK su un telefono: abilita il debug USB e `adb install build/PixelUltimate.apk`. Se compare «Could not install to device», sul telefono c'è già un'app con lo stesso identificativo ma firmata con un'altra chiave: va disinstallata.

## Da fare nelle tappe successive

- **Android 15 e successivi** (target 36): le app a tutto schermo con notch e barre di sistema vanno provate su dispositivo; i margini sicuri arrivano con `Layout` (tappa M6) e si verificano in M11.
- Icone adattive e monocromatiche, schermata di avvio; riduzione dei permessi dopo aver visto cosa serve davvero.
- Controllo della dimensione e delle prestazioni su un telefono di fascia media (cancello G1 del piano).
