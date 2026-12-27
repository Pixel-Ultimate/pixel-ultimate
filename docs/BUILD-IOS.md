# Build iOS

**Stato (tappa M2)**: preset, strumenti e workflow sono scritti. Su GitHub sono stati eseguiti la verifica senza firma e la firma ad hoc (11/12/2026); l'invio a TestFlight è scritto ma **non ancora provato** (vedi la sezione TestFlight). Provati: il caricamento del preset da parte di Godot, i controlli dei valori inseriti in CI e la validità del workflow (`actionlint`).
Il primo avvio di ogni modalità su GitHub è la prova vera.

**Primo giro su GitHub (07/12/2026)**: l'esportazione del progetto Xcode con Godot 4.7.2 riesce. La compilazione con Xcode 16.4 (immagine `macos-15`, SDK iOS 18.5) si è fermata al collegamento: mancavano simboli di iOS 26 (`_CADynamicRange*`, `_MTLTensorDomain`) usati dalle librerie di Godot. Il workflow ora sceglie l'Xcode 26 installato sul computer di GitHub prima di esportare. Se l'immagine non lo ha, il passo si ferma e scrive quali Xcode ci sono.

## Cosa serve (decisione D4 e valori del proprietario)

| Cosa | Come | Dove va |
|---|---|---|
| Account **Apple Developer Program** (a pagamento) | <https://developer.apple.com/programs/> | indispensabile per installare su iPhone fuori da Xcode |
| **ID del team** (Team ID) | 10 caratteri maiuscoli e cifre, per esempio `ABCDE12XYZ`, accanto al tuo nome su developer.apple.com › Account › Membership. **Non** il nome che Xcode mostra | variabile `APPLE_TEAM_ID` |
| **Bundle identifier** | lettere, numeri, trattini e punti, formato dominio invertito di un dominio tuo, per esempio `it.esempio.pixelultimate`. Deve essere unico e registrato nel tuo account (Certificates, Identifiers & Profiles › Identifiers) | variabile `APP_BUNDLE_ID_IOS` |
| **Certificato di distribuzione** (Apple Distribution) con chiave privata | si crea da Xcode o dal portale; si esporta da «Accesso Portachiavi» come `.p12` con una password | secret `IOS_CERTIFICATE_P12_BASE64` (il file in base64: `base64 -i certificato.p12`) e `IOS_CERTIFICATE_PASSWORD` |
| **Profilo di provisioning ad hoc** | portale Apple › Profiles › Distribution › Ad Hoc, con l'identificativo dell'app, il certificato e gli **UDID dei dispositivi dei tester** | secret `IOS_PROVISIONING_PROFILE_BASE64` (`base64 -i profilo.mobileprovision`) |
| Identità di firma (facoltativa) | di solito `Apple Distribution` (è il predefinito) | variabile `IOS_IDENTITA_FIRMA` |

I file `.p12`, `.mobileprovision`, `.p8` non vanno mai nel repository (il repository è pubblico: `.gitignore` e `tools/controlli-radice.js` li bloccano).

## Cosa fa il workflow

**Actions › iOS manuale · Xcode / firma Apple › Run workflow**, con l'opzione `firma`:

- **Spenta** (predefinita): Godot esporta il progetto Xcode e `xcodebuild` lo compila **senza firma**. Verifica che l'app compili; non produce un IPA installabile. Se mancano `APP_BUNDLE_ID_IOS` e `APPLE_TEAM_ID` usa valori **segnaposto** (`org.example.pixelultimate`, `ABCDE12XYZ`), validi solo per questo controllo.
- **Accesa**: importa certificato e profilo in un portachiavi temporaneo, fa produrre a Godot l'IPA firmato (metodo ad hoc), controlla `Info.plist` e conserva l'IPA 30 giorni. Se manca anche un solo valore, **si ferma e scrive quale**; a fine lavoro cancella portachiavi e profili.

Il numero di build è il numero di commit, **uguale a quello di Android** (workflow «Android · Google Play», stessa regola): nome e numero della build su TestFlight e su Google Play coincidono. Per forzarlo c'è il campo `numero_build` (vuoto = numero di commit): se lo scrivi, metti lo stesso numero in `version_code` del workflow Android. La versione di Xcode è quella dell'immagine `macos-15` di GitHub (da fissare in modo esplicito se serve una versione precisa).

## Codice nativo: `addons/ciclo_ios`

Un plugin di esportazione di Godot (acceso in `project.godot`) aggiunge `ciclo_ios.cpp` al progetto Xcode, in ogni build iOS e senza passi in più. Corregge due limiti di Godot 4.7.2 che da GDScript non si possono evitare, perché in quel momento il gioco non gira:

- **interruzione audio** (telefonata, sveglia, Siri) con l'app in primo piano: Godot ferma il disegno e aspetta una «fine» che iOS non garantisce, quindi lo schermo può restare congelato. Ora la partita va in pausa e lo schermo resta vivo;
- **chiusura**: iOS può mandare altri avvisi dopo `applicationWillTerminate`, quando Godot ha già eliminato il motore. Ora si ignorano.

Si aggancia per nome alla classe `GDTAppDelegateService`: **quando si aggiorna Godot** va controllato che la classe e i metodi esistano ancora (`drivers/apple_embedded/app_delegate_service.mm`) e se il difetto è stato corretto; in quel caso la cartella si toglie. Se i nomi cambiano non si aggancia nulla e l'app si comporta come senza il plugin. La prova con un finto iOS è `tests/nativo/prova_ciclo_ios.cpp` (la lancia `tools/test-strumenti.js`); la verifica su un iPhone vero resta manuale: far suonare una sveglia durante una partita.

## Aggiungere un tester (UDID)

Un IPA ad hoc si installa **solo sui dispositivi i cui UDID sono nel profilo**.

1. Il tester accetta l'invito di Firebase App Distribution e acconsente a condividere l'identificativo del dispositivo; Firebase ti manda l'UDID per email. In alternativa lo trovi collegando l'iPhone a un Mac (Finder › clic sul numero di serie) o con il tool di cui si fidano.
2. Sul portale Apple: Devices › registra l'UDID; poi modifica il profilo ad hoc e aggiungi il dispositivo.
3. Scarica il profilo aggiornato, convertilo in base64 e sostituisci il secret `IOS_PROVISIONING_PROFILE_BASE64`.
4. Rilancia manualmente la build ad hoc e condividi l’IPA firmata con i tester autorizzati. Per il flusso ShipThis demo vedi [MOBILE_CI.md](MOBILE_CI.md).

## TestFlight (installare senza cavo)

Il workflow ha l'opzione `testflight`: firma l'IPA con il profilo **App Store** e lo carica su App Store Connect. Si avvia **solo a mano e solo da `main`** (il numero di build è il numero di commit e deve crescere: Apple rifiuta un numero già usato o più basso). L'opzione `testflight` ha la precedenza su `firma`.

Prima volta, da fare una sola volta sul sito di Apple:

1. **Scheda dell'app**: App Store Connect › Apps › **+** › Nuova app. Piattaforma iOS, nome, lingua, **Bundle ID** uguale a `APP_BUNDLE_ID_IOS` (deve comparire nell'elenco: si registra prima su developer.apple.com › Identifiers), un codice SKU a scelta.
2. **Profilo App Store**: developer.apple.com › Profiles › **+** › Distribution › **App Store Connect**. Scegli l'App ID e il certificato Apple Distribution (lo stesso della firma ad hoc). Non ha dispositivi. Scaricalo e mettilo in base64 nel secret `IOS_APPSTORE_PROVISIONING_PROFILE_BASE64`.
3. **Chiave API**: App Store Connect › Utenti e accessi › Integrazioni › API App Store Connect (il titolare dell'account deve prima chiedere l'accesso). Crea una chiave di team con ruolo **App Manager**. Il file `.p8` si scarica **una volta sola**. Servono tre secret: `APP_STORE_CONNECT_API_KEY_P8_BASE64` (il `.p8` in base64), `APP_STORE_CONNECT_KEY_ID` e `APP_STORE_CONNECT_ISSUER_ID` (li mostra la stessa pagina).

Poi: **Actions › iOS manuale · Xcode / firma Apple › Run workflow**, ramo `main`, spunta **testflight**. Se manca un valore il workflow si ferma e scrive quale. Se per errore si usa un profilo ad hoc, un controllo sull'IPA lo rifiuta prima dell'invio.

Dopo l'invio Apple elabora la build per alcuni minuti. In App Store Connect › TestFlight:

- la scheda può chiedere la **conformità all'esportazione** (crittografia): la risposta è una dichiarazione del proprietario e non la scrive il workflow;
- i **tester interni** sono le persone del team in App Store Connect (fino a 100) e non richiedono revisione; i tester esterni richiedono la revisione beta di Apple;
- l'installazione si fa dall'app TestFlight sull'iPhone.

Possibili ostacoli del primo giro: l'icona (ora Godot usa quella del progetto, 512×512 senza trasparenza: se Apple la rifiuta serve una 1024×1024), il manifesto della privacy (vedi sotto) e `altool` di Xcode 26, mai provato qui. Un errore di Apple compare nel log del passo «Invio a TestFlight».

## Da fare nelle tappe successive

- Icona 1024×1024 vera (ora Godot usa quella del progetto), orientamenti e indicatore Home verificati su dispositivo.
- La schermata di lancio usa `assets/immagini/avvio.png` (opzioni `storyboard/*` del preset, «Scale to Fill»), la stessa del boot splash di Godot: da verificare su iPhone con la prima build che la contiene.
- **Privacy**: Apple chiede il manifesto della privacy e la dichiarazione dei dati raccolti (identificativo anonimo e statistiche d'uso del gioco online): si compila in `export_presets.cfg` (sezione `privacy/…`) quando si prepara l'uscita pubblica.
- Fissare la versione di Xcode, provare l'esportazione con firma e le installazioni su iPhone e iPad.
- **Xcode 27 (scadenza Apple: aprile 2027).** Dopo ogni invio a TestFlight Apple scriveva l'avviso ITMS-90725: la build con l'SDK iOS 26.2 era accettata, ma da aprile 2027 serve l'SDK iOS 27. Il workflow ora usa **sempre Xcode 27** (immagine `xcode-27` di GitHub, macOS 27, solo Apple Silicon), senza opzione da scegliere. **Non provato** (non c'è un Mac qui): la prima esecuzione dice se Godot 4.7.2 compila con l'SDK 27. Primo giro consigliato: **Run workflow** su `main` con tutto spento (compila senza firma), poi `firma`, poi `testflight`. Se non compila, per tornare a prima basta rimettere `runs-on: macos-15` e `XCODE_VERSIONE: "26"` in `ios.yml` (finché Apple accetta l'SDK 26, cioè fino ad aprile 2027); la soluzione definitiva sarebbe una versione di Godot più recente, decisione di architettura da prendere prima di toccare il motore.

## iPad, schermate sicure e accessibilità (Apple HIG): stato al 20/12/2026

Fatto nel gioco (ogni voce ha la sua pull request e le sue prove): area di tocco di 44 punti per i pulsanti, livelli di ingrandimento distinti anche sui telefoni, rosso più leggibile e testi di servizio a 15 px, segno a pixel (spunta, trattino, croce) accanto al colore dell'esito del tempismo.

Verificato leggendo il codice, senza bisogno di cambiare nulla:
- **Margini sicuri** (notch, Dynamic Island, indicatore Home): tutte le schermate li prendono da `Layout`. iOS riserva lo stesso margine a destra e a sinistra (non dice da che parte sta l'isola), quindi la colonna della Carriera in modalità «Automatica» resta a sinistra ma già fuori dall'isola (`Layout.accanto_al_ritaglio`). Su Android il lato è quello vero. La scelta si può cambiare in Impostazioni.
- **iPad**: stessa impaginazione dei telefoni, il test di impaginazione prova ogni schermata sulle risoluzioni di `Layout.RISOLUZIONI` (tra cui 1024×768, il formato 4:3 dell'iPad), con e senza margini finti del notch, in italiano, tedesco e francese.

Da verificare su un dispositivo vero (non si può da qui):
- **Multitasking su iPad** (Split View, Slide Over, finestre ridimensionabili): il workflow `ios.yml` ora scrive nel riepilogo di ogni build le chiavi di `Info.plist` che lo decidono (`UIRequiresFullScreen`, orientamenti, famiglia di dispositivi). Se compare `UIRequiresFullScreen` = vero, l'app resta a schermo intero (scelta adatta a un gioco); se manca, iPadOS può ridimensionarla e va provata l'impaginazione nelle finestre strette.
- **Vibrazione**: gli impulsi brevi (8-25 ms) sono pensati per Android; su iPhone il motore usa il feedback tattile del sistema e può rendere diversamente. Si spegne da Impostazioni.
- Comodità del tocco su Pausa, ATT/DIF e «Indietro» sui telefoni più piccoli (iPhone SE/mini), dove l'area sensibile ha un tetto di 16 unità per lato.

Non realizzabile con Godot, motivo: **VoiceOver**, **Riduci movimento** e **Dynamic Type** di sistema richiedono moduli nativi iOS che il motore non offre per iOS. Il gioco ha già il proprio «Riduci movimento» e i livelli di ingrandimento in Impostazioni.
