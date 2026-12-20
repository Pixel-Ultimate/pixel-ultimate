# Checklist Google Play

Stato al 20/12/2026. Non garantisce l'approvazione. Le regole di Google cambiano: ricontrollare le pagine ufficiali il giorno dell'invio
(<https://support.google.com/googleplay/android-developer/answer/11926878> sul livello API, «Norme per gli sviluppatori»). Il dettaglio dei contenuti e dei passi è in `docs/GOOGLE-PLAY.md` e `docs/google-play/`: qui c'è lo stato per requisito.
Stati: **CONFORME**, **DA VERIFICARE SU DISPOSITIVO**, **DA VERIFICARE IN CONSOLE** (Play Console), **RICHIEDE DECISIONE DEL PROPRIETARIO**, **NON APPLICABILE**.

## Requisiti tecnici

| Requisito | Stato | Dettaglio |
|---|---|---|
| Formato **AAB** (non APK) | CONFORME | `tools/prepara-export.js --aab`, `play-test-interno.yml` (#290-#293); manifest finale da controllare sull'AAB vero (`tools/verifica-aab.sh`) |
| Livello API di destinazione **36** (Android 16: richiesto dal 31/08/2026 per nuove app e aggiornamenti, secondo la pagina di Google letta il 20/12/2026; esiste una proroga su richiesta) | CONFORME | target SDK 36 verificato nell'APK e nel flusso AAB (`docs/BUILD-ANDROID.md`) |
| Pagine di memoria da **16 KB** | CONFORME in CI, **DA VERIFICARE SU DISPOSITIVO** | il job dell'AAB verifica l'allineamento; provare su un dispositivo/emulatore con pagine da 16 KB |
| Architetture | CONFORME | arm64-v8a e armeabi-v7a |
| Permessi | CONFORME | solo `INTERNET` e `VIBRATE`; nessun permesso sensibile |
| Firma delle build | **RICHIEDE DECISIONE DEL PROPRIETARIO** | keystore e Play App Signing: non toccati né rigenerati |
| Numero di versione | CONFORME | calcolato in automatico (1 + il più alto su Google Play) |
| Orientamento e schermate sicure | **DA VERIFICARE SU DISPOSITIVO** | `Layout`; impaginazione provata su 15 risoluzioni, inglese incluso |
| Prestazioni, ANR, memoria | **DA VERIFICARE SU DISPOSITIVO** | Android vitals dopo il test chiuso; `docs/PRESTAZIONI-MOBILE.md` |

## Play Console (le compila il proprietario)

| Voce | Stato | Nota |
|---|---|---|
| Sicurezza dei dati | **DA VERIFICARE IN CONSOLE** | risposte pronte in `docs/google-play/sicurezza-dati.md`; mappa in `docs/PRIVACY-E-DATI.md` |
| Informativa sulla privacy (URL pubblico) | **DA VERIFICARE IN CONSOLE** | il sito ha una bozza del 18/12/2026: da allineare |
| Eliminazione dell'account e dei dati: dentro l'app e tramite pagina web | CONFORME nel codice, server da attivare | pagina del sito + «Elimina profilo online»; variabili GitHub del proprietario |
| Contenuti generati dagli utenti: filtro, segnalazione, blocco | CONFORME nel codice | regole Firebase nuove da pubblicare |
| Pubblico di destinazione | **DA VERIFICARE IN CONSOLE** | fasce 13+ (nessuna sotto i 13: eviterebbe le norme «Famiglie») |
| Classificazione dei contenuti (IARC) | **DA VERIFICARE IN CONSOLE** | risposte attese in `docs/google-play/sicurezza-dati.md` |
| Annunci / ID pubblicitario / acquisti | **NON APPLICABILE** | nessuno |
| Test chiuso: almeno 12 tester per 14 giorni (account personali nuovi) | **DA VERIFICARE IN CONSOLE** | prima della produzione; `promuovi-testing.yml` e `play-test-interno.yml` esistono, la produzione resta esclusa |
| Scheda dello store: titolo, descrizione, schermate, immagine in evidenza, icona 512 | **RICHIEDE DECISIONE DEL PROPRIETARIO** | schermate reali del gioco; nessun marchio altrui nel titolo; dire che non c'è affiliazione |
| Diritti su nomi e stemmi reali | **RICHIEDE DECISIONE DEL PROPRIETARIO** | `docs/LICENZE-E-ATTRIBUZIONI.md` |
| Attribuzioni di terzi (CC BY-SA, OFL, MIT) | CONFORME | schermata «Autori e licenze» + testi nel pacchetto |
| Titolare / account sviluppatore e contatto | **RICHIEDE DECISIONE DEL PROPRIETARIO** | non inventato |

## Prima dell'invio

Stesso ordine della checklist Apple (regole Firebase, Amministrazione, diritti), poi: AAB firmato dal flusso → test interno → test chiuso con 12 tester × 14 giorni → controllo di Android vitals → richiesta di produzione.
