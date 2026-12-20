# Sicurezza

Revisione **difensiva** del 20/12/2026: solo lettura del codice, prove su emulatore locale e dati inventati. Nessuna prova su servizi di produzione, nessun deploy, nessuna chiave toccata o creata, nessun segreto in questo file.
Stati: **CONFORME**, **CORRETTO E VERIFICATO**, **RISCHIO ACCETTATO** (deciso dal proprietario e scritto), **RICHIEDE DECISIONE DEL PROPRIETARIO**, **DA VERIFICARE IN CONSOLE**.

## Che cosa è pubblico e che cosa no

| Cosa | Pubblico? | Nota |
|---|---|---|
| Indirizzo del database Firebase, chiave API web, id del progetto | Sì, per natura | La sicurezza sta nelle regole, non nel nascondere questi valori |
| Regole del database (`firebase/database.rules.json`) | Sì (repository pubblico) | Ogni campo ha `.validate`; test su emulatore |
| Codice amministrativo (`ut/adminKey`) | **No** | Scritto a mano dalla console Firebase; mai nel codice né nel repository |
| Account di servizio per cancellazione e moderazione | **No** | Secret/variabili di GitHub (`docs/GOOGLE-PLAY.md`); mai nel repository |
| Keystore Android, certificati e profili Apple, chiave App Store Connect | **No** | Secret di GitHub (`docs/BUILD-ANDROID.md`, `docs/BUILD-IOS.md`); `npm run controlli` cerca chiavi private e file di firma |

## Credenziali sul dispositivo (S-03)

Il token di rinnovo dell'accesso anonimo (`rt`, in `ut_profilo*.json` e `ut_accesso_servizio.json`) e il codice dell'Amministrazione (`ut_admin.json`) stanno in file JSON nella cartella privata dell'app (sandbox di Android e iOS), non cifrati.

- **Decisione del proprietario (20/12/2026): nessun modulo nativo né nuova dipendenza** (Keystore/Keychain). Il rischio è **accettato e scritto qui**.
- Perché il rischio è limitato: l'account è anonimo (nessuna email né password: il token dà accesso solo a quel profilo di gioco); la cartella è leggibile solo dall'app o con un telefono sbloccato con privilegi di root; il backup automatico di Android è spento;
  le regole del database limitano comunque cosa si può scrivere.
- Cosa resta scoperto: un telefono con root/jailbreak e un malware con quei privilegi potrebbero copiare il token e giocare come quel profilo. Il danno massimo è sul profilo di gioco (punti, nome); non ci sono dati personali né pagamenti.
- Verificato da `tests/integrazione/test_segreti_locali.gd`: il file di esportazione dei salvataggi (quello che il giocatore condivide) **non contiene** token, codice né chiavi dei file di accesso; nessun log (`print`, `push_error`…) dei servizi online e delle schermate nomina token o codici.
- Se in futuro si vuole cifrare: serve un plugin nativo (Keychain/Keystore) o `FileAccess.open_encrypted` con una chiave tenuta dal sistema; è una modifica di architettura e di dipendenze, quindi una decisione a parte.

## Amministrazione (S-02): resta, ma si toglie con un passo

**Decisione del proprietario**: per ora la funzione resta. È stata isolata con un interruttore unico, **senza cambiare il comportamento**:

- `UtAmministrazione.abilitata` (e `UtAmministrazione.disponibile()`) in `servizi/online/ut_amministrazione.gd`. Con `false`: sparisce la voce «Amministrazione» dal menu «Altro» (`app/main.gd`), la scena `ut_admin` si richiude, il Negozio non verifica il codice e non concede acquisti illimitati (`app/schermate/ut_negozio.gd`).
- Prova: `tests/integrazione/test_amministrazione_interruttore.gd` (acceso e spento).

### Rimozione dell'Amministrazione (quando si deciderà)

1. Mettere `abilitata = false` (rimozione dalla vista, reversibile) **oppure** togliere del tutto:
2. Eliminare `servizi/online/ut_amministrazione.gd`, `app/schermate/ut_admin.gd` e `.tscn`, `tests/integrazione/test_ut_amministrazione.gd`, `test_amministrazione_interruttore.gd` e la parte amministratore di `test_premi_app.gd`.
3. Togliere le 3 righe di aggancio: voce nel menu (`app/main.gd`), verifica nel Negozio (`ut_negozio.gd`), controllo in `ut_admin.gd` (sparisce col file).
4. In `servizi/online/ut_online.gd`: `sessione_admin`, `assicura_accesso`, `_rt_servizio`, `_salva_rt_servizio` e il supporto `KEY_SERVIZIO` (l'accesso di servizio serve solo all'amministratore).
5. Regole Firebase (**le pubblica il proprietario**): togliere `ut/sessions`, il controllo su `ut/adminKey` e le scritture su `ut/meta`, `ut/gifts` che dipendono dall'amministratore; aggiornare i test delle regole. Cancellare dalla console il nodo `ut/adminKey`.
6. Dizionari delle lingue: voci «Amministrazione» e «Amministratore»; guida e changelog.
7. `npm test` completo e `npm run emulator` nella cartella `firebase`.

Rischio residuo finché resta: il codice amministrativo è un segreto condiviso per dispositivo (si scrive in chiaro sul telefono dell'amministratore); chi lo conosce può chiudere la stagione e assegnare premi. È il motivo della raccomandazione di toglierla dalle build pubbliche prima del lancio.
**RICHIEDE DECISIONE DEL PROPRIETARIO** (data e modo della rimozione).

## Classifica e risultati online (S-04)

Senza Cloud Functions né piano a pagamento (decisione del proprietario) il server non può ricalcolare gli esiti: un giocatore modificato potrebbe scrivere il proprio profilo. Le regole riducono il danno:

- punti, partite, vittorie e sconfitte hanno limiti; **nuovo (revisione)**: vittorie e sconfitte non scendono mai e crescono al massimo quanto le partite; un profilo nuovo parte da 0 vittorie e 0 sconfitte; `ut` e `uh` uguali.
- Prova su emulatore: `firebase/rules-risultati.test.mjs` (e `rules.test.mjs`); in CI `firebase.yml` (`npm run emulator`).
- Limite che resta: un cliente modificato può ancora dichiarare più partite del vero e gonfiare punti e record entro i limiti delle regole. **RISCHIO ACCETTATO** in assenza di calcolo sul server.
- **Le regole nuove non sono state pubblicate**: le pubblica il proprietario (`firebase deploy --only database` dal suo computer). Finché non lo fa, in produzione valgono le regole vecchie.

## Contenuti degli utenti (S-01)

Il nome della squadra è l'unico testo libero visibile ad altri: regole da accettare, filtro automatico (`FiltroNomi`), segnala/nascondi, strumento di moderazione (`moderazione-firebase.yml`), cancellazione. CONFORME nel codice; la parte server richiede regole pubblicate e variabili GitHub (vedi sopra).

## Rete e dati

- Solo HTTPS verso Firebase; nessuna chiamata ad altri host dal gioco (a parte i link che il giocatore apre nel browser: informativa, cancellazione, licenze).
- Salvataggi con impronta SHA-256, scrittura atomica, copia di recupero; file di backup rifiutato se alterato (`test_salvataggio_file.gd`, `tests/salvataggi/`). I salvataggi non si cifrano né firmano contro chi ha accesso al telefono: non sono un confine di sicurezza (non c'è denaro né acquisti).
- Nessuna esecuzione di codice o di script dai file importati: il backup è JSON validato campo per campo.

## Strumenti e CI

- Secret solo in GitHub; `npm run controlli` cerca chiavi private e file di firma; i workflow Firebase usano federazione di identità e non chiavi di lunga durata.
- `firebase/package-lock.json` ora è versionato e la CI usa `npm ci` (installazioni ripetibili).
- Il workflow notturno gira solo nel repository vero (non nei fork).

## Diagnostica

La schermata Diagnostica (misure di prestazioni) si apre con 7 tocchi sulla versione in Impostazioni › Generali. Non mostra né invia dati personali. Resta com'è (non cambia l'esperienza); se si vuole nasconderla del tutto nelle build pubbliche è una scelta del proprietario.

## Cosa non è stato fatto (e perché)

Nessuna prova offensiva né test sui servizi in produzione; nessuna rotazione di chiavi; nessuna pubblicazione di regole. Revisione di terze parti (penetration test) non eseguita: consigliata prima di un lancio con molti giocatori.
