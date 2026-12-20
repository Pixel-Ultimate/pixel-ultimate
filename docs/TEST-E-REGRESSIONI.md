# Test, simulazioni e regressioni (revisione del 20/12/2026)

Completa `docs/TEST.md` (livelli e aree). Qui c'è ciò che la revisione ha aggiunto o misurato, con i numeri veri e i limiti. Nessun test è stato tolto, saltato, indebolito o adattato per ottenere il verde.

## Test aggiunti o rafforzati

| Test | Che cosa prova | Problema |
|---|---|---|
| `tests/unita/test_tutorial_durate.gd` | Nessuna frase del manuale dice «11 o 15 mete»; le durate dette coincidono con `Durata.METE` (5, 7, 9) | T-01 |
| `tests/integrazione/test_ritiro_rosa.gd` | «Ultima stagione» nella lista, legenda in testata, «ULT» sulle carte; non compare per chi non si ritira né accanto a un infortunio | T-02 |
| `tests/integrazione/test_crediti.gd` | La schermata «Autori e licenze» cita Tsunami (CC BY-SA 4.0, autore, modifiche), Godot (MIT) e i caratteri (OFL); i testi OFL si leggono; i preset li includono nel pacchetto; traduzioni in en/fr/de | L-01 |
| `tests/unita/test_junit.gd` | Il rapporto JUnit è XML valido (riletto con il parser del motore) con virgolette, apici, `<`, `&`, accenti e caratteri di controllo | Q-01 |
| `tests/integrazione/test_impaginazione.gd` | Ora anche l'inglese e nove misure di dispositivi veri (740×360 … 1920×1080), oltre alle sei di `Layout.RISOLUZIONI`: 1302 impaginazioni (prima 600). Le misure nuove si giudicano sul vero (il minimo comprende già i margini del notch, quindi basta che stia nello schermo intero); il margine di sicurezza in più delle misure storiche non è stato né tolto né abbassato. La prima versione le giudicava col margine storico e la CI ha segnalato il Mercato a 896×414 col notch (862 su 800 «utili»), che con i margini inclusi sta in 896: non era un difetto del gioco | U-03 |
| `tests/unita/test_aree_tocco.gd` | L'area di tocco allargata non ruba il tocco a un pulsante in **un altro contenitore** | U-01 |
| `tests/integrazione/test_amministrazione_interruttore.gd` | Con l'interruttore spento la voce «Amministrazione» non c'è nel menu; acceso è tutto come prima | S-02 |
| `tests/integrazione/test_segreti_locali.gd` | Token e codici stanno nei file locali ma **non** nel file di esportazione; nessun log li nomina | S-03 |
| `firebase/rules-risultati.test.mjs` (emulatore, `ut` e `uh`) | Un profilo nuovo con vittorie ≠ 0 è rifiutato; vittorie/sconfitte coerenti con le partite sono accettate; regalate, in aumento sproporzionato o in calo sono rifiutate | S-04 |
| `tests/unita/test_nascosti.gd` (corretto) | Ora è ermetico: prima toglieva solo il file e non le copie di recupero, quindi falliva al secondo giro nello stesso ambiente | G-03 |

Nuova verifica automatica: `.github/workflows/firebase.yml` esegue `npm test` e `npm run emulator` (Java 21, Node 22, `npm ci`) a ogni modifica di `firebase/**`: prima nessuna CI le eseguiva.
`ios.yml` scrive nel riepilogo anche `PrivacyInfo.xcprivacy` del progetto esportato; la verifica notturna ora parte nel repository vero.

## Simulazioni di bilanciamento (G-01)

Strumento nuovo (solo misura, non cambia il gioco): `tools/diagnostica/simula-bilanciamento.gd` e `tools/diagnostica/riassumi-bilanciamento.js`.
Metodo: partita veloce a 5 mete, senza grafica; il **lato 0** è una rosa di forza 62 pilotata dall'IA di base (non da una persona); il **lato 1** è la rivale della forza indicata con il bonus del livello
(Medio +2, Estrema +6: `Punto.DIFF_PLUS`); 100 partite per scenario, semi 1000-1049 e 1050-1099 (ripetibili), chi riceve alterna. Tutte le partite sono finite (nessun blocco, nessuna posizione non valida).

| Forza rivale | Livello | Partite | Finite | Vince lato 0 | Vince lato 1 | Punti lato 0 | Punti lato 1 | Durata mediana (s) |
|---|---|---|---|---|---|---|---|---|
| 50 | Facile | 100 | 100 | 99 (99%) | 1 (1%) | 4.98 | 0.68 | 166 |
| 50 | Medio | 100 | 100 | 92 (92%) | 8 (8%) | 4.86 | 1.58 | 207 |
| 50 | Difficile | 100 | 100 | 73 (73%) | 27 (27%) | 4.42 | 2.89 | 272 |
| 50 | Estrema | 100 | 100 | 67 (67%) | 33 (33%) | 4.22 | 3.17 | 262 |
| 62 | Facile | 100 | 100 | 50 (50%) | 50 (50%) | 3.83 | 3.63 | 229 |
| 62 | Medio | 100 | 100 | 21 (21%) | 79 (79%) | 2.58 | 4.48 | 218 |
| 62 | Difficile | 100 | 100 | 8 (8%) | 92 (92%) | 1.89 | 4.87 | 207 |
| 62 | Estrema | 100 | 100 | 5 (5%) | 95 (95%) | 1.49 | 4.85 | 188 |
| 74 | Facile | 100 | 100 | 0 (0%) | 100 (100%) | 0.69 | 5.00 | 168 |
| 74 | Medio | 100 | 100 | 0 (0%) | 100 (100%) | 0.35 | 5.00 | 142 |
| 74 | Difficile | 100 | 100 | 0 (0%) | 100 (100%) | 0.40 | 5.00 | 139 |
| 74 | Estrema | 100 | 100 | 0 (0%) | 100 (100%) | 0.33 | 5.00 | 135 |

*(20/12/2026: aggiunti i livelli Facile e Difficile, stessi semi 1000-1099; tutte le 1200 partite sono finite, nessun blocco, nessuna posizione non valida. Con forze uguali (62 contro 62) la curva scende regolare: 50% Facile, 21% Medio, 8% Difficile, 5% Estrema; nessuna anomalia, nessun cambio proposto. Il lato 0 resta un'IA di base, non una persona.)*

**Che cosa dice e che cosa no.** Conferma il dato del rapporto (con rivale 74 il lato 0 non vince mai) con un campione vero invece di 8 partite. Ma attenzione:
- il lato 0 è un'IA di base, **non un giocatore**: l'esito di una persona (che schiva, sceglie il lancio, usa i poteri) è molto diverso e non si misura così;
- a parità di forza (62 contro 62) il lato 1 vince lo stesso il 79%: c'è il bonus di livello (+2) e l'IA avversaria è fatta per sfidare; dice che la curva è ripida (circa 10 punti di forza fanno passare da ~90% a ~0%), non che sia sbagliata;
- la durata mediana (2-4 minuti di gioco) è in linea con il formato a 5 mete.
**Nessun cambio al bilanciamento.** Proposta (da decidere, con prove su giocatori veri): misurare lo stesso con un giocatore di riferimento (ad esempio registrare partite di tester su Medio) prima di toccare `DIFF_PLUS` o la forza delle rivali in Carriera.
Ripetere la misura: `godot --headless --path . --script res://tools/diagnostica/simula-bilanciamento.gd -- --forza=74 --livello=1 --partite=50 --seme=1000` (circa 25 s a partita su un computer con più processi in parallelo).

## Memoria e istanze vive (R-01)

- **Riprodotto**: eseguendo `tools/grafica/anteprima-ut.gd` con xvfb escono «285 ObjectDB instances were leaked» e «216 resources still in use». Sono dello **strumento**, non del gioco: lo script di anteprima si ferma con un errore di script
  (il profilo creato dall'anteprima è incompleto: manca la chiave `fresh` e `invia_in_sospeso` la legge; la causa probabile è che dopo #294 il nome si sceglie passando dalla finestra delle regole, che l'anteprima non conosce: ipotesi non verificata) e chiude con le scene aperte.
  Il gioco crea sempre i profili completi (`nuovo_profilo`). **Da sistemare nello strumento, non nel gioco** (`tools/grafica/anteprima-ut.gd`, non toccato in questa revisione).
- **Misura vera**: `tools/grafica/misura-memoria.gd` (7 schermate a rotazione, 15 giri): dal cambio 35 al cambio 105 nodi (250), oggetti (2750), risorse (413) e heap (≈150,3 MB) **restano fissi**; la memoria di processo cresce di 0,6 MB in 70 cambi (rumore del sistema). Nessuna perdita crescente.
  Alla chiusura restano 10 istanze e 2 risorse: è il difetto noto di chiusura di Godot 4.7.2 già accettato (e limitato) in `tools/esito-godot.js`.
- Limite: misura su Linux con renderer OpenGL virtuale; su telefono la memoria dipende da texture e driver. **DA VERIFICARE SU DISPOSITIVO** (`docs/PRESTAZIONI-MOBILE.md`).

## Affidabilità: copertura già presente

Esistono test per: salvataggio atomico con copia di recupero e file corrotto o interrotto (`tests/salvataggi/`), importazione ed esportazione con file alterato (`test_salvataggio_file.gd`),
sospensione e ripresa della partita (`test_sospensione.gd`, `test_ciclo_vita_motore.gd`), errore di scrittura che non perde la carriera in memoria, rete assente (`test_ut_online.gd`), profilo online e cancellazione (`test_privacy_firebase.gd`).
Non è stata fatta una lettura riga per riga di tutti i test esistenti: sono stati cercati per tema e non sono stati trovati temi scoperti oltre a quelli elencati sopra. Le prove con telefono vero (chiamata in arrivo, batteria, multitasking, VoiceOver/TalkBack) restano **DA VERIFICARE SU DISPOSITIVO**.

## Primo avvio (G-02)

Il rapporto segnala tre passaggi prima del menu e 27 lezioni. Nel codice il Tutorial non è obbligatorio (si apre da «Altro» o dalla Guida) e i fumetti di aiuto si possono spegnere («Suggerimenti»).
Valutare se il primo avvio sia troppo lungo richiede giocatori veri: **nessuna modifica**, proposta di osservare 5-10 nuovi giocatori e contare quanti arrivano alla prima partita.

## Come eseguire tutto

| Comando | Quando |
|---|---|
| `npm test` | A ogni pull request (sceglie le aree dai file cambiati) |
| `npm run test:completo` | Prima di un rilascio e dopo modifiche a motore, IA, fisica, salvataggi, economia, online |
| `cd firebase && npm ci && npm test && npm run emulator` | Dopo ogni modifica di regole o strumenti Firebase (ora gira da sola in CI) |
| `node tools/diagnostica/riassumi-bilanciamento.js file…` | Per riassumere le simulazioni |
