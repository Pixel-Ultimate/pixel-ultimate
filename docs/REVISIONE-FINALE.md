# Revisione finale per la pubblicazione

Rapporto della revisione del 20/12/2026. **Non dichiara il gioco pronto alla pubblicazione e non garantisce l'approvazione degli store**: restano verifiche su dispositivo e in console e decisioni del proprietario (sezioni 13-15 e 17).
Il piano con ogni problema è in `docs/PIANO-REVISIONE-PUBBLICAZIONE.md`; i dettagli stanno nei documenti collegati.

## 1. Versione e commit esaminati

Progetto 0.1.0, Godot 4.7.2. Rapporto di partenza: «Pixel Ultimate · Revisione 20 dicembre 2026» (commit `0bc9e30`, 15 pagine). Punto di partenza del lavoro: `main` a `d8f7b46` (dopo le pull request #290-#300). Ramo di lavoro unico: `claude/revisione-pubblicazione-1797758817`.

## 2. Problemi trovati e 3. confermati

Le segnalazioni del rapporto sono raccolte nel piano, una riga con un id ciascuna; ognuna è stata riverificata sul codice attuale. Si sono aggiunti i problemi trovati durante il lavoro:
G-03 (test non ermetico), S-06 (regole Firebase mai provate in CI), Q-02 (verifica notturna che non partiva), I-03 (manifesto privacy iOS). Per ogni id lo stato (Già risolto, Corretto, Documentato) è nella tabella del piano:
quelli segnati «Già risolto» non erano più presenti; gli altri sono stati confermati dalla lettura del codice o da una prova.

## 4. Già risolti prima del mio intervento

AAB e caricamento su Google Play (A-01), privacy e regole nel gioco (P-01), moderazione dei nomi (S-01), aree di tocco di 44 punti (U-01 in parte), rosso più leggibile (U-02), livelli di ingrandimento. Verificati sul codice, non rifatti.

## 5. Corretti, 6. file toccati, 7. motivazioni

| Id | Modifica | Perché | File principali |
|---|---|---|---|
| T-01 | Il manuale dice 5, 7 o 9 mete come il gioco | Il testo prometteva durate inesistenti | `app/modalita/testi_manuale.gd`, `dati/lingue/app.json` |
| P-02 | «Spente: nessun conteggio inviato. Le sfide online usano comunque la rete» | Il testo vecchio era impreciso | `app/schermate/impostazioni.gd` |
| T-02 | «Ultima stagione» in Squadra (lista, legenda, «ULT» con spiegazione) | Richiesta del proprietario; stesso stile di «Contratto in scadenza» | `dominio/carriera/contratti.gd`, `app/schermate/carriera_rosa.gd`, `interfaccia/componenti/carta_giocatore.gd` |
| L-01 | Schermata «Autori e licenze»; testi OFL nel pacchetto | CC BY-SA 4.0 (Tsunami) e OFL chiedono attribuzione e testo | `app/schermate/crediti.*`, `export_presets.cfg` |
| S-02 | Interruttore unico dell'Amministrazione | Decisione: resta ma deve essere facile da togliere | `servizi/online/ut_amministrazione.gd`, `app/main.gd`, `app/schermate/ut_negozio.gd`, `ut_admin.gd` |
| S-04 | Regole: vittorie e sconfitte legate alle partite | Il server non ricalcola; riduce il danno senza piano a pagamento | `firebase/database.rules.json` |
| S-06 | CI Firebase, lockfile versionato | Regole e processi non erano mai provati in automatico | `.github/workflows/firebase.yml` |
| U-01 | Il tocco allargato guarda anche i pulsanti in altri contenitori | Caso non coperto | `interfaccia/tema/pulsante_pixel.gd` |
| U-03 | Impaginazione anche in inglese e su 9 misure in più | Copertura | `tests/integrazione/test_impaginazione.gd` |
| Q-01, Q-02, G-03 | JUnit valido; verifica notturna nel repository giusto; test ermetico | Pipeline affidabile | `tests/rapporto_junit.gd`, `tests/esegui.gd`, `verifica-notturna.yml`, `test_nascosti.gd` |
| I-03 | Rapporto del manifesto privacy iOS in CI | Decidere con i dati veri | `.github/workflows/ios.yml` |
| G-01 | Strumento di simulazione e misura su 600 partite | Il campione del rapporto era di 8 | `tools/diagnostica/` |

Il rimando al repository vero (`Pixel-Ultimate/pixel-ultimate`) nei documenti di collaborazione e distribuzione è un allineamento di testo. Elenco completo: `git diff --stat origin/main..HEAD` (54 file).

## 8-9. Test e risultati prima e dopo

Vedi `docs/TEST-E-REGRESSIONI.md`.

| Prova | Prima (`main`) | Dopo |
|---|---|---|
| Godot, livello `pr` | 3368 su 3370 (2 falliti in `test_nascosti.gd`, non ermetico) | l'area `app` passa per intero (la sola che cambia prima/dopo con i nuovi test); il livello completo comprende tutto |
| Godot, **livello completo** (`npm run test:completo`: PWA, controlli statici, importazione, tutte le aree) | non eseguito all'inizio | **3515 su 3515, nessun file saltato, nessun controllo saltato**; «VERIFICA SUPERATA» (circa un'ora) |
| Firebase `npm test` | 9/9 | 9/9 |
| Firebase emulatore (regole) | non eseguito da nessuna CI | 4/4 (2 nuovi) |
| Impaginazioni provate | 600 | 1302 |
| Controlli di radice e statici | superati | superati |

Non eseguito: prove su iPhone, iPad, Android, Xcode, App Store Connect, Play Console, esportazione dei pacchetti.

## 10-11. Confronto delle schermate e differenze grafiche

Schermate nuove o modificate, con anteprime reali del gioco (844×390) fornite durante il lavoro:
- **Squadra (Carriera)**: tabella e carte con «Ultima stagione» / «ULT» e legenda (prima: niente di visibile per chi si ritira nella lista). Stile, colori e posizioni invariati.
- **Autori e licenze**: schermata nuova, stessa finestra e stessi titoli di sezione di «Privacy e regole».
- **Impostazioni › Generali**: un pulsante in più («Autori e licenze») sotto «Privacy e regole»; il testo delle statistiche è più preciso.
- Il titolo è «Autori e licenze» e non «Crediti» perché «Crediti» è la valuta del gioco e il traduttore la mostrava come icona moneta.
Nessun'altra differenza grafica intenzionale; grafica, palette, font e animazioni non sono stati toccati.

## 12. Prestazioni prima e dopo

Nessuna modifica al motore, ai fotogrammi o ai caricamenti. L'unico codice nel percorso del tocco è il controllo dei vicini (solo per un tocco nella striscia invisibile, mai per fotogramma, al massimo il sottoalbero di 4 livelli). Misura di memoria su 105 cambi di schermata: nessuna crescita (`docs/TEST-E-REGRESSIONI.md`). Prestazioni su telefono: **DA VERIFICARE SU DISPOSITIVO**.

## 13. Problemi ancora aperti

- Diritti su nomi di giocatori e club reali e su stemmi diversi da Tsunami: **non documentati** (L-02).
- Amministrazione ancora presente in tutte le build (decisione del proprietario); token di rinnovo e codice in chiaro nel file locale (rischio accettato).
- Vittorie e record online non verificabili dal server (nessun piano a pagamento): un cliente modificato può ancora gonfiarli entro i limiti.
- Privacy Manifest di Apple non verificato (richiede Mac).
- Accessibilità (VoiceOver, TalkBack) dei controlli disegnati a mano: non provata.
- Primo avvio e curva di difficoltà: osservazioni da provare con giocatori veri, nessuna modifica.
- `tools/grafica/anteprima-ut.gd` non è aggiornato al flusso delle regole del nome (strumento, non gioco).
- `LICENSE` cita ancora il profilo personale precedente come indirizzo del repository.

## 14. Verifiche su dispositivi reali

iPhone e iPad (tocco, notch, pausa e ripresa, audio, chiamata in arrivo, VoiceOver); Android con pagine da 16 KB e telefoni piccoli (TalkBack, tasto Indietro, Android vitals); prestazioni, batteria e memoria; impaginazione con testi in 4 lingue su schermi reali.

## 15. Operazioni del proprietario

1. Pubblicare le regole Firebase (`firebase deploy --only database`) e impostare `FIREBASE_WIF_PROVIDER` e `FIREBASE_SERVICE_ACCOUNT`.
2. Decidere quando togliere l'Amministrazione dalle build pubbliche (`docs/SICUREZZA.md`).
3. Diritti su nomi e stemmi reali, titolare e contatto, `LICENSE` (`docs/LICENZE-E-ATTRIBUZIONI.md`).
4. Allineare le pagine del sito (privacy «bozza 18/12», termine di cancellazione, tasto «!» citato nell'assistenza).
5. App Store Connect e Play Console: App Privacy, Sicurezza dei dati, età/IARC, crittografia, schede, test chiuso (12 tester × 14 giorni).
6. Firma, bundle identifier, certificati: non toccati.

## 16. Valutazione della sicurezza

Buona per un gioco senza pagamenti né dati personali, con due punti da decidere: Amministrazione e token in chiaro (entrambi documentati in `docs/SICUREZZA.md`). Le regole Firebase sono più rigide ma **non pubblicate**. Nessuna prova offensiva è stata eseguita; nessun segreto nel repository o nei documenti.

## 17. Valutazione per area e prontezza alla pubblicazione

| Area | Stato | Motivo |
|---|---|---|
| App Store | PARZIALMENTE CONFORME · DA VERIFICARE SU DISPOSITIVO · RICHIEDE DECISIONE DEL PROPRIETARIO | Xcode 26 in CI; manca TestFlight provato, Privacy Manifest, firma, App Privacy, diritti |
| Google Play | PARZIALMENTE CONFORME · DA VERIFICARE IN CONSOLE | AAB, target 36, 16 KB in CI; mancano moduli, test chiuso, firma, diritti |
| Qualità del codice | CORRETTO E VERIFICATO | modifiche piccole, un test per ognuna, nessun test indebolito |
| Sicurezza | PARZIALMENTE CONFORME | vedi sezione 16 |
| Privacy | PARZIALMENTE CONFORME | codice conforme; sito, console e server da allineare |
| Interfaccia | CONFORME (da provare su schermi veri) | 15 risoluzioni × 4 lingue nel test |
| Accessibilità | DA VERIFICARE SU DISPOSITIVO | aree di tocco e contrasto già corretti (#296, #298); lettori di schermo non provati |
| Gameplay | CONFORME (nessun cambio) | bilanciamento misurato, proposta a parte |
| Stabilità | CORRETTO E VERIFICATO sui test; DA VERIFICARE SU DISPOSITIVO | nessuna perdita di memoria rilevata |
| Prestazioni | DA VERIFICARE SU DISPOSITIVO | nessun cambio al percorso per fotogramma |

**Prontezza**: **non pronto per la pubblicazione**. I bloccanti sono fuori dal codice: diritti su nomi e stemmi reali, regole e variabili Firebase, moduli degli store, firma e prove su dispositivi veri. Nessun bloccante tecnico noto resta nel codice del gioco.
