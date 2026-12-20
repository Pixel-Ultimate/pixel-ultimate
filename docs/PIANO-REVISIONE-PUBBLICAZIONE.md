# Piano di revisione per la pubblicazione

Documento di lavoro della revisione del 20/12/2026 (partenza: `main` a `d8f7b46`, Godot 4.7.2, progetto 0.1.0). Nasce dal rapporto «Pixel Ultimate · Revisione 20 dicembre 2026»
(commit esaminato `0bc9e30`; dopo di lui sono entrate le pull request #290-#300). **Ogni segnalazione è stata riverificata sul codice attuale**: alcune erano già risolte.
Si aggiorna a ogni passo; il risultato finale è in `docs/REVISIONE-FINALE.md`.

Regole della revisione: nessun redesign, stessa grafica, stessi comandi, stesse modalità; ogni modifica è piccola, motivata da un problema verificato e provata da un test;
una modifica che richiede una scelta di prodotto non si fa e si documenta con una proposta. Niente piani a pagamento, niente nuove dipendenze, niente chiavi nuove.

Gravità: **P0** bloccante per la pubblicazione · **P1** da risolvere prima del lancio · **P2** consigliato · **P3** facoltativo.
Stato: **Confermato** (c'è, lo provo) · **Già risolto** (prima di questa revisione) · **Corretto** (risolto qui, con test) · **Documentato** (non si può chiudere nel codice: serve il proprietario o un dispositivo) · **Ipotetico** (non provabile da qui).

## Punto di partenza misurato

| Prova | Esito |
|---|---|
| Controlli di radice, controlli statici e importazione Godot | superati |
| Area Godot (livello `pr`) su `main` | 3368 su 3370: due falliti, entrambi in `test_nascosti.gd` (test non ermetico, vedi G-03) |
| Firebase: processi di cancellazione e moderazione | 9 su 9 |
| Firebase: regole su emulatore (`rules.test.mjs`) | superate, ma **nessuna verifica automatica le eseguiva** (vedi S-06) |

## Problemi

| Id | Gr. | Stato | Problema e prova | Intervento | Test |
|---|---|---|---|---|---|
| A-01 | P0 | Già risolto | Per Google Play serve un AAB. Il preset produce APK, ma `tools/prepara-export.js --aab` e `play-test-interno.yml` costruiscono e caricano l'AAB firmato (#290-#293) | Nessuno. Da verificare sull'AAB vero: manifest finale e allineamento a 16 KB | `tools/test-strumenti.js` |
| A-02 | P1 | Documentato | Target API 36 e pagine da 16 KB: target 36 verificato nell'APK e nel flusso AAB, allineamento a 16 KB controllato dal job dell'AAB | Controllo su dispositivo con pagine da 16 KB (`docs/CHECKLIST-GOOGLE-PLAY.md`) | — |
| P-01 | P0 | Già risolto | Informativa non raggiungibile dal gioco: ora Impostazioni › «Privacy e regole» (#294) con link alla pagina pubblica | Nessuno (il sito va allineato: `docs/GOOGLE-PLAY.md`) | `test_legale.gd` |
| P-02 | P0 | Corretto | Il testo «Spente: non viene inviato niente» è impreciso: le sfide online usano comunque la rete (`impostazioni.gd:169`) | Testo corretto in 4 lingue | `test_chiarezza_app.gd` |
| P-03 | P0 | Corretto | Manca una mappa dei dati per App Privacy, Data Safety e informativa | `docs/PRIVACY-E-DATI.md`, ricavata dal codice | — |
| S-01 | P0 | Già risolto | Nomi pubblici senza regole né segnalazione: filtro, accettazione delle regole, segnala/nascondi, strumento per il moderatore (#294, #295) | Nessuno (le regole Firebase vanno pubblicate dal proprietario) | `test_filtro_nomi.gd`, `test_nascosti.gd`, regole su emulatore |
| S-02 | P0 | Corretto (predisposto) | La schermata Amministrazione e il codice amministrativo sono in tutte le build. **Decisione del proprietario: per ora resta**, ma va resa facile da togliere | Interruttore unico `UtAmministrazione.abilitata` / `disponibile()` (menu «Altro», scena `ut_admin`, Negozio) e passi di rimozione in `docs/SICUREZZA.md`; nessun cambio di comportamento | `test_amministrazione_interruttore.gd` |
| S-03 | P1 | Documentato | Token di rinnovo e codice amministrativo in file JSON dell'app (nessuna cifratura). **Decisione: nessun modulo nativo.** L'account è anonimo, i file sono privati dell'app, il backup Android è spento e il file di esportazione non li contiene | Rischio accettato e scritto in `docs/SICUREZZA.md`; verificato con un test che esportazione e log non contengono token | `test_segreti_locali.gd` |
| S-04 | P1 | Corretto | Il server non può ricalcolare gli esiti (niente Cloud Functions, **decisione: nessun piano a pagamento**). Le regole limitavano punti e partite, ma vittorie e sconfitte non erano legate alle partite | Regole: vittorie e sconfitte non scendono e crescono al massimo quanto le partite; un profilo nuovo parte da zero | `firebase/rules-risultati.test.mjs` (`ut` e `uh`) |
| S-05 | P1 | Documentato | Cancellazione completa: richiesta, blocco, elaborazione sono provati; l'esecuzione sul server dipende dalle variabili `FIREBASE_WIF_PROVIDER` e `FIREBASE_SERVICE_ACCOUNT` del proprietario | Passi in `docs/GOOGLE-PLAY.md` | `worker.test.mjs` |
| S-06 | P1 | Corretto | I test delle regole e dei processi Firebase non giravano in nessuna verifica; il `package-lock.json` era ignorato da git (installazioni non riproducibili) | Nuovo `firebase.yml` (Java 21, Node 22, `npm ci`), lockfile versionato | stessa CI |
| L-01 | P0 | Corretto | Lo stemma Tsunami (CC BY-SA 4.0) e i tre font OFL non hanno attribuzione nel gioco; i testi delle licenze non entrano nel pacchetto | Schermata «Autori e licenze» in Impostazioni; i testi sono inclusi nell'esportazione | `test_crediti.gd` |
| L-02 | P0 | Documentato | Diritti di stemmi, nomi e ritratti reali, sponsor, audio e marchi non documentati | `docs/LICENZE-E-ATTRIBUZIONI.md`: inventario e autorizzazioni da ottenere. Nessuna risorsa tolta o sostituita | — |
| T-01 | P1 | Corretto | Tutorial: «7 mete (11 o 15 nelle partite più lunghe)», ma il gioco offre 5, 7 o 9 (`durata.gd`) | Il testo si genera dalle durate vere | `test_tutorial_durate.gd` |
| T-02 | P1 | Corretto | In Squadra chi ha annunciato il ritiro non ha una scritta chiara (sulla carta c'è solo «ULT»; nella lista niente) | Scritta «Ultima stagione» in giallo, come «Contratto in scadenza» | `test_ritiro_rosa.gd` |
| U-01 | P1 | Corretto (rafforzato) | Aree di tocco: 44 punti (#296). Il controllo dei vicini guardava solo i fratelli nello stesso contenitore | Il controllo considera tutti i pulsanti vicini della stessa schermata | `test_aree_tocco.gd` |
| U-02 | P1 | Già risolto | Contrasto del rosso (3,63:1): ora 5,3:1 (#298) | — | `test_contrasto.gd` |
| U-03 | P1 | Corretto | Il test di impaginazione prova solo italiano, tedesco e francese e sei risoluzioni | Inglese aggiunto; risoluzioni aggiunte (740×360, 812×375, 852×393, 896×414, 915×412, 932×430, 1180×820, 1366×1024, 1920×1080) | `test_impaginazione.gd` |
| G-01 | P1 | Documentato | Con rivale di forza 74 si perdono 6 partite su 8 (campione piccolo: una sola rosa e pochi semi) | Misurato su 600 partite (6 scenari × 100) con lo strumento nuovo `simula-bilanciamento.gd`: risultati e limiti (il lato 0 è un'IA, non una persona) in `docs/TEST-E-REGRESSIONI.md`; nessun cambio al bilanciamento | `tools/diagnostica/simula-bilanciamento.gd` |
| G-02 | P2 | Documentato | Primo avvio: tre passaggi prima del menu e 27 lezioni | Proposta di design da provare con giocatori (non cambia il gioco) | — |
| G-03 | P1 | Corretto | `test_nascosti.gd` non era ermetico: toglieva solo il file e non le copie di recupero, quindi falliva al secondo giro nello stesso ambiente (scoperto dalla baseline) | Usa `Salvataggi.elimina` | lo stesso test, due giri di fila |
| Q-01 | P1 | Corretto | Il rapporto `godot.xml` non si legge con un parser XML: virgolette non codificate nei nomi dei test | Codifica degli attributi corretta | `test_junit.gd` e lettura con parser XML |
| Q-02 | P1 | Corretto | La verifica notturna ha la condizione `github.repository == 'pelandro/pixel-ultimate'`: nel repository attuale non parte mai | Condizione sul repository attuale; i fork restano esclusi | `actionlint` della CI |
| Q-03 | P1 | Documentato | `tools/esito-godot.js` accetta un arresto anomalo dopo un riepilogo completo (difetto noto di Godot 4.7.2) | Si mantiene, già limitato a SIGABRT/SIGSEGV con tutti i controlli superati; test e nota aggiornati | `tools/test-strumenti.js` |
| Q-04 | P2 | Documentato | Node 22 e Node 24 danno risultati diversi nel confronto con la PWA storica | Resta fissato Node 22 in tutta la CI; nessun riferimento aggiornato per far passare i test | — |
| R-01 | P1 | Documentato | Avvisi di istanze e risorse vive alla chiusura dell'anteprima Ultimate Team | Riprodotto: sono dello strumento di anteprima (si ferma con un errore di script), non del gioco; 105 cambi di schermata non fanno crescere nodi, oggetti, risorse né heap (`docs/TEST-E-REGRESSIONI.md`) | `tools/grafica/misura-memoria.gd` |
| I-01 | P0 | Documentato | App Store: archivio firmato, TestFlight, App Privacy, Privacy Manifest, età, crittografia, schermate iPhone/iPad | Checklist con i passi dal Mac e dal sito di Apple | — |
| I-02 | P0 | Documentato | Google Play: modulo Sicurezza dei dati, IARC, contatti, schermate, test chiuso (12 tester per 14 giorni) | Checklist con i passi in Play Console | — |
| I-03 | P0 | Fatto, da verificare su Mac | Privacy Manifest di Apple: dal 20/12/2026 il preset iOS dichiara i dati raccolti (`privacy/collected_data/*`, vedi `docs/PRIVACY-E-DATI.md`); le ragioni delle API restano quelle predefinite di Godot | `ios.yml` scrive nel riepilogo il `PrivacyInfo.xcprivacy` esportato; da controllare su Mac prima dell'invio | — |
| X-01 | P2 | Documentato | VoiceOver e TalkBack sui controlli disegnati a mano; backup e cambio telefono | Da provare su dispositivo; limiti di Godot in `docs/BUILD-IOS.md` | — |

## Cosa non si può fare da qui

Archivio e firma con Xcode, prove su iPhone, iPad e Android veri, App Store Connect, Play Console, pubblicazione delle regole Firebase, impostazione delle variabili GitHub.
Sono nelle checklist (`docs/CHECKLIST-APP-STORE.md`, `docs/CHECKLIST-GOOGLE-PLAY.md`) con lo stato «DA VERIFICARE SU DISPOSITIVO» o «DA VERIFICARE IN CONSOLE».
