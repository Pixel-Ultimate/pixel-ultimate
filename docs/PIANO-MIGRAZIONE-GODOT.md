# Pixel Ultimate → Godot 4: piano di migrazione

Piano approvato per la migrazione della PWA a un'app Android e iOS sviluppata con Godot 4. Progettato il 28/11/2026 (FASE A, con Opus) sul repository
`pelandro/pixel-ultimate` (già `ultimate-frisbee-game`), `main` a `1bcaac7` (PR #199). **Questo file è la fonte di verità**: si aggiorna a ogni tappa (sezione «Stato di avanzamento»);
se il contesto di una sessione si perde, si riparte da qui e dalla matrice di parità, senza inventare decisioni precedenti.

## Stato di avanzamento

> **Aggiornamento del 16/12/2026.** Le note «nel ramo» e «non ancora in `main`» qui sotto sono quelle del periodo di lavoro sul ramo di migrazione: oggi tutto il lavoro di M1-M10 è in `main` (ultima unione: PR #277), la PWA è obsoleta e non si aggiorna più. Restano da fare M11 (firma, App Distribution, prova su telefoni veri), la revisione M8 (`docs/CONTROLLO-M8.md`, **non ancora fatta**: si pianifica prima della consegna) e M12.

| Tappa | Stato | Note |
|---|---|---|
| M0 Decisioni | in parte | D1 presa. D2 in corso (vedi sotto). D7 presa il 01/12/2026: menu «Condividi» del telefono (su Android senza componenti aggiuntivi, su iPhone da fare in M11). Le altre aperte: servono dalla tappa M11 |
| M1 Riorganizzazione | fatta nel ramo, **non ancora in `main`** | PWA in `legacy-pwa/`, workflow separati, strumenti e documenti alla radice. Verificato in locale: 347 file spostati con contenuto identico (tranne `test-bilanci.js`, adattato), nessun file perso; verifica completa della PWA dalla nuova cartella superata; workflow validi per `actionlint` + `shellcheck`; logica dei lavori `cambi` e `verifica` provata con casi di esempio; ganci Git e di Claude Code provati. **Non verificato**: l'esecuzione dei workflow su GitHub (si prova con la prima pull request), la pubblicazione di Pages dopo la prima unione in `main` |
| M2 Scheletro Godot | fatta nel ramo, **non ancora in `main`** | Progetto che si apre e parte (Godot 4.7.2), esecutore dei test, controlli statici, preset Android e iOS, workflow Android / iOS / distribuzione. Provato in locale con Godot 4.7.2: importazione, 40 test, esportazione del pacchetto dati con entrambi i preset. **Non provato**: costruzione dell'APK (SDK Android non installato: le licenze le deve accettare una persona), esecuzione di `android.yml`, `ios.yml`, `distribuzione.yml` su GitHub, qualunque cosa su macOS/Xcode. Dettagli nella sezione «Tappa M2» sotto |
| M3 Fondamenta | fatta nel ramo (G1 su Android e G2 per l'Italia superati) | Nucleo identico a JavaScript bit per bit (`Rng`, `Js`, `MathJs`), riferimenti dalla PWA, formule pure identiche, esportatore dei dati e `Dati`, `Pittore` e `SchermoPixel`, banco delle prestazioni misurato su un Galaxy A7 2018 (grafica a strati: 58 FPS), rose dei 46 club italiani identiche (818 giocatori). **Aperti**: G1 su iPhone; le rose di USA, leghe europee e Women passano in M9 con i rispettivi campionati |
| M4 Motore | **fatta nel ramo** (cancello G3 superato con condizioni; C1 `SuiteMotore` chiusa: 25 passi con le stesse righe della PWA; C2-C4 passano a M5) | `10-sim/` portato in `motore/sistemi/` (sezione «Tappa M4» sotto): **identico alla PWA bit per bit** su 33 finestre committate (1498 in prova densa, circa 720.000 fotogrammi) e 8 partite intere committate (30 in prova densa), compreso lo stato finale e la stessa partita a 30/60/120 fotogrammi al secondo. **Da fare per chiudere M4**: `SuiteMotore` (porting di `14-test.js`, per la Diagnostica nel gioco), crescita e specializzazioni (`11-progressione`, `11b`, `20`, `26`: formule che servono alla carriera), misura del costo del motore sul telefono (G1 con motore e grafica insieme), revisione di Opus al cancello (fatta: sezione «Cancello G3») |
| M5 Partita giocabile | **in corso nel ramo** (C2, C3 sul Galaxy A7 e C4 chiuse; C3 su un telefono recente da fare prima del rilascio) | Fatto: motore della partita giocata (`motore/comandi/`) con registrazione degli input e **30 tipi di comando identici alla PWA bit per bit**; sessione nell'app con `chiudi()`; camera; campo, omini, disco, effetti, mira, pull, messaggi e banner; strati trattenuti (campo, pose dei giocatori come texture); HUD con i pulsanti di gioco e pannelli di pausa, intervallo, timeout, schemi, cambi (anche obbligati) e fine partita (aspetto provvisorio, tema in M6); misura C3 nell'app; **scene a tempo** (salto, tuffo a due, tuffo: 97 omini pixel per pixel e 85 scene intere uguali alla PWA); **esultanze** (52 mete, 2704 fotogrammi uguali); **audio** (musiche, effetti e tifo resi dal codice originale in 100 file OGG + servizio); tribune, bordocampo, cartelloni, pubblico e fondo campo, tribuna vicina; stemma e usura del prato; meteo. Da fare: superpoteri disegnati (teste degli animali, clone, ghiaccio: vanno con Ultimate Team, tappa M10, perche' gli eroi esistono solo li'); canzoncina della festa (con la festa, M11); confronto P4 e prova P5 sul telefono (suono, scene, esultanze) |
| M6 Interfaccia | **in corso nel ramo** (01/12/2026) | Fatto: tema azzurro, schermata iniziale con stadio, insegna e giocatore in tuffo, barra e colonna della carriera (anche a destra), rosa e mercato a carte con scheda completa, confronto e osservatore, opzioni della carriera con ripristino della copia, impostazioni, guida, tutorial e Primi passi, lingue, riconoscimenti, vibrazione, `Layout` con i margini del notch e prova di impaginazione. Fatti anche esporta e importa su file. **Da fare**: la condivisione su iPhone, le altre impostazioni (comandi, dimensione dei pulsanti), conferma sul telefono di aspetto, vibrazione, «riduci animazioni», «Condividi» e selettore file |
| M7 Modalità senza carriera | **fatta nel ramo** | Torneo personalizzato e campo di allenamento (lezioni, libero, sfide). Il torneo a 16 è in M9 (Nationals USA) |
| M8 Carriera Italia | **in corso nel ramo** (controllo Opus dopo M8: `docs/CONTROLLO-M8.md`, **non ancora fatto**) | Fatto: tutto il dominio (calendario, rosa, economia, mercato, vita dei giocatori, premi, traguardi, stagione, salvataggi nativi) identico alla PWA; schermate provvisorie: slot, squadra, allenatore e difficoltà, subentro, schermata principale con fine stagione, Rosa, Allenamenti, Mercato, Club (Società, Strutture, Staff, Bacheca), Posta, Campionato, sospendi e riprendi la partita. **Da fare**: conferenza stampa e consigli, Primi passi/tutorial, festa del titolo e alza coppa, conti e avvisi rifiniti, punti fissi di bilanciamento (P3), riconoscimenti |
| M9 Campionati | **fatta nel ramo** (dominio P0) | USA e USA Women, leghe europee e Women, EUCF, lega incrociata, offerte tra le leghe: identici alla PWA su decine di carriere intere; scelta del campionato e carriera in ogni lega. Mancano le schermate rifinite (Conference, Play-in, Nationals, albo) |
| M10 Ultimate Team e online | **fatta nel ramo** salvo i premi | UT contro il computer, Real player e Superpoteri (pacchetti, carte vere, equipaggiamento, torneo, negozio, eroi), Firebase (accesso anonimo, squadre, classifica, stagioni, badge), coda senza rete, statistiche anonime, amministratore: provati con un database finto in memoria. **Da fare**: premi Oro Nero e Sostenitore (con i riconoscimenti), **prova sul database vero** con un profilo di prova (serve la decisione del proprietario) |
| M11 Mobile completo | da fare | Firma Android/iOS, App Distribution, tablet e notch su dispositivo, prestazioni: servono credenziali e telefoni del proprietario |
| M12 Consegna | da fare | Matrice «Verificato», confronto finale, PR verso `main` (solo con l'autorizzazione del proprietario) |

### Decisioni del proprietario

- **D1, congelamento della PWA: sì** (28/11/2026: «tutti gli aggiornamenti a parte questa sono fermi»). Dalla versione `1bcaac7` la PWA riceve solo correzioni, ognuna registrata.
- **D2, ramo d'integrazione**: per ora il lavoro della migrazione sta sul ramo `claude/upbeat-allen-afuydj` (l'unico su cui la sessione cloud può caricare). Resta da decidere se creare `migrazione/godot` e, in quel caso, autorizzare la sessione a usarlo.
  Nessuna pull request è stata aperta e `main` non è stato toccato.
- D3-D8: da decidere (sezione 21).

### Scostamenti dal piano nella tappa M1 (e perché)

1. **`.gitattributes` e `.gitignore`**: il file della PWA è passato in `legacy-pwa/` (i suoi percorsi relativi restano validi) e la radice ne ha di nuovi. `LICENSE` sta alla radice con una copia in `legacy-pwa/`.
2. **`verifica.yml` è un aggregatore**: lavori `cambi`, `radice`, `pwa`, `godot` e `verifica` (il controllo richiesto da `main`, stesso nome di prima). Le aree si scelgono dai file cambiati e ogni area saltata è scritta nel riepilogo; un'area fallita o annullata fa fallire `verifica`.
   Un controllo per area con filtri sui percorsi a livello di workflow non andava bene: un controllo obbligatorio che non parte lascia la pull request bloccata.
3. **`pwa-pages.yml` parte da `workflow_run`** della «Verifica» su `main` (e a mano), così mantiene la regola «pubblica solo dopo una verifica verde». Ripubblica solo se il commit ha toccato `legacy-pwa/`.
   Un `workflow_run` conta solo dal giorno in cui il file è su `main`: fino ad allora la pubblicazione della PWA resta quella vecchia; dopo la prima unione si controlla che la pagina si aggiorni (se non succede: Actions › Pubblica la PWA › Run workflow).
4. **`.claude/settings.json`**: nella tappa M1 era rimasto identico a quello della PWA (un primo tentativo di aggiungere permessi era stato bloccato dal classificatore automatico perché non richiesto). Su richiesta esplicita del proprietario sono state poi aggiunte le regole `Bash(cd legacy-pwa && npm *)` e `Bash(cd legacy-pwa && node tools/*)`, così i comandi lanciati dentro `legacy-pwa/` non chiedono conferma. Se Claude Code valuta i comandi con `&&` un pezzo alla volta e continua a chiedere, si aggiunge anche la regola per `cd legacy-pwa` da solo.
5. **Un solo adattamento ai file della PWA**: `legacy-pwa/tools/test-bilanci.js` (opzione `--se-serve`) legge i file cambiati relativi a `legacy-pwa/`. Gli altri strumenti, i ganci e i comandi della PWA sono invariati e servono solo come archivio.
6. **`overlap.js` della radice** legge già GDScript, scene, `project.godot` e i file-contratto (era previsto per la tappa M2). `tools/test.js` e `tools/controlli-radice.js` sono provvisori e crescono con la tappa M2.
7. **Documenti**: di quelli elencati alla sezione 17 sono creati in M1 `PIANO`, `ARCHITETTURA`, `CONTRATTI`, `COLLABORAZIONE`, `TEST`, `CHANGELOG` e `MATRICE-PARITA-FUNZIONALE`. Gli altri (`BUILD-*`, `FIREBASE-*`, `SALVATAGGI`, `CONFIGURAZIONE-AMBIENTE`, `MAPPA-PORTING`, `GUIDA-PORTING`, `DIFFERENZE-NOTE`) nascono con la tappa che li rende veri.

### Cancello G3: revisione (29/11/2026, sessione su Opus)

**Verdetto: superato con condizioni.** Il motore è accettato come base per la partita giocabile (M5). La revisione è stata fatta in questa sessione con il modello Opus, dopo la misura del proprietario sul telefono.

Che cosa è stato controllato:
1. **Il metodo di parità regge.** Il ponte con la PWA è dimostrato in due lingue (stesso testo canonico, stessa impronta), le prove confrontano ogni fotogramma e lo stato finale, compreso lo stato del generatore casuale. Non è una banda statistica: è uguaglianza. Le bande P3 della suite della PWA ne sono una conseguenza (stesse partite = stessi numeri).
2. **Copertura.** Coperte: partite IA contro IA con tutti i livelli, vento, superpoteri, durata 11, 30/60/120 fps; durante la revisione aggiunte due partite «da carriera» (infortuni con condizione bassa, due linee con i cambi intelligenti, rosa avversaria corta con giocatori in entrambe le linee): identiche al primo colpo. **Scoperte**: i percorsi di chi gioca (difesa manuale, mira e chiamate, tocchi su tuffo e handblock, cambio di schema, timeout, scene a tempo `cine`) e l'allenamento (`G.drill`, Primi passi). → condizione C2.
3. **Architettura.** Coerente con `docs/ARCHITETTURA.md`: nessuna variabile globale, sistemi senza stato proprio, ganci spenti nei test. Il ciclo di riferimenti `MatchSim` ↔ sistemi è gestito: `chiudi()` provato da un test (tre partite chiuse, zero oggetti in più). Contratti scritti in `docs/CONTRATTI.md` («Motore e stato»). I nomi dei file seguono i file della PWA (più facile da tracciare); i tre file sopra le 600 righe restano interi per fedeltà, si rivedono in M12.
4. **Costo sul telefono** (Samsung Galaxy A7 2018, Mali-G71, misura del proprietario con `banco_motore`): un fotogramma di simulazione costa in media **5,04 ms**, il 95% sotto **8,08 ms**, massimo 42,7 ms (sul server: 0,60 ms). Con la grafica a strati misurata in G1 (0,58 ms di script) il lavoro della CPU sta in media intorno a 6 ms su 16,7: **regge i 60 Hz con margine**, ma i picchi oltre 16,7 ms faranno saltare qualche fotogramma su un telefono di questa fascia. Non blocca: è un telefono del 2018. → condizione C3.

Condizioni (si chiudono nelle tappe indicate, ognuna con la sua prova):
- **C1 (subito, M4) — CHIUSA il 29/11/2026**: `SuiteMotore` divisa in sei file (`motore/diagnostica/`), 25 passi su 29 identici alla PWA riga per riga, compresi i passi lunghi provati uno per uno; i 4 passi di Ultimate Team e la riga «Squadra online con gli eroi» restano dichiarati come rinviati a M10. La suite ha trovato un errore di porting nella chiamata di un compagno senza l'orologio dell'interfaccia (corretto). Era:, porting di `14-test.js`, con le stesse righe della PWA (nomi, valori, esiti) per i passi che dipendono solo dal motore; i passi di Ultimate Team e carriera compaiono come «rinviati a M8/M10» con il motivo, mai nascosti.
- **C2 (M5) — CHIUSA il 29/11/2026**: parità dei percorsi di chi gioca con la registrazione degli input (sezione 6.5): la stessa sequenza di comandi data alla PWA e a Godot dà la stessa partita, bit per bit (sezione «Tappa M5»).
- **C3 (M5)**: misura di motore e grafica insieme sullo stesso telefono, con l'elenco dei fotogrammi sopra 16,7 ms e la loro causa. Obiettivo sul Galaxy A7 2018: media del motore ≤ 6 ms e meno dell'1% dei fotogrammi oltre 16,7 ms. Le ottimizzazioni ammesse sono solo quelle che lasciano verdi le prove di parità (meno dizionari creati a ogni chiamata, valori calcolati una volta per fotogramma); niente thread separato per ora.
- **C4 (M5)**: la sessione di partita che crea `MatchSim` chiama `chiudi()` a fine partita (contratto scritto).

### Tappa M5: la partita giocata, parte del motore (29/11/2026)

**Cosa si è scoperto leggendo la PWA**: una parte del codice «di interfaccia» (`20-ui/`, `50-schermate/`, `frame()` in `90-avvio/02-audio-ciclo.js`) cambia lo stato o il ritmo della partita: i gestori dei tocchi (lancio, chiamate, difesa), l'indicatore del pull a tempo (estrae dal caso della partita), la difesa saltata e la meta simulata (giocano il motore in un istante), i momenti (`G.momPt`), le scene a tempo (`G.mode='cine'`, esito del duello), il replay (allunga la fascia della meta), `HOOKS.toast` (mette a terra chi prende in tuffo), l'attesa dello zoom della camera (`G.zoomHold`) e la fine partita (`restoreForm`). Tutto questo è stato portato in `motore/comandi/` (logica pura, senza `Node`): `ComandiGiocatore`, `Stacco`, `ReplayMeta`, `SessioneMotore` (il fotogramma, nell'ordine di `frame()`) e `RiproduttoreIngressi`. L'interfaccia di Godot darà solo comandi con le coordinate già in metri.
**Registrazione degli input (sezione 6.5)**: `SessioneMotore.registrazione` salva per ogni fotogramma la durata, l'attesa dello zoom, il punto mirato e i comandi con la loro fase (prima del fotogramma, dopo l'orologio, dopo i momenti). Formato compatto: i fotogrammi vuoti uguali diventano una riga sola.
**Prova C2**: `tools/parita/comandi-pwa.js` prende dalla PWA i **veri** gestori (`aimUp`, `quickCall`, `pullTap`, `skipDefense`, `startCine`, `rpCheck`, `simPoint`, `HOOKS.toast`...) e li esegue nel blocco del motore; un giocatore automatico (con un suo generatore, mai `Math.random`) gioca contro l'IA con tutti i 23 comandi; `tests/parita/test_comandi.gd` rigioca la registrazione in Godot. Risultato: **4 partite committate e 80 in prova densa (597.379 fotogrammi, 14.785 comandi) identiche** (riassunto ogni 10 fotogrammi, punteggio, statistiche, caso, stato finale). La prova ha trovato due errori di porting del motore che le prove della tappa M4 non vedevano (`_duel`, `p.b` dopo `restoreForm`): corretti.
**Differenze volute** (`docs/DIFFERENZE-NOTE.md`): nella PWA la grafica consuma lo stesso `Math.random` della partita (polvere, scintille, `diveAir`) e scrive nei giocatori alcuni dati di disegno (`p.ph`, `p.fc`, `landedFx`); in Godot la grafica ha un suo `Rng` e non scrive nello stato (regola già decisa). Il gameplay non cambia; cambia solo quale sequenza di numeri esce quando si disegna.
**Non ancora provato**: i cambi in partita e la finestra degli infortuni (`HOOKS.injury`), la sospensione, la carriera a fine partita (`recordFinishedMatch` fuori dalla partita veloce: tappe M7-M8), tastiera e controller.
**C4 chiusa**: `SessioneMotore.chiudi()` (e `MatchSim.chiudi()`, che ora scioglie anche i riferimenti tra giocatori `mark`/`mk_a`: in Godot formavano cicli) e la scena della partita la chiama uscendo; `tests/unita/test_ciclo_vita_motore.gd` lo prova su 4 partite giocate.
**Grafica (29/11/2026)**: portati Pittore (primitive e font a pixel della PWA, licenza OFL in `assets/fonti/`), stadio e tavolozze, campo, omini, disco, effetti, mira, pull, messaggi e banner; i dati del disegno (lettere a blocchi, prati, divise) esportati in `dati/json/grafica.json`. Tre dipendenze nascoste trovate e rispettate: il disegno della PWA scrive dati di animazione nei giocatori (in Godot stanno nella grafica, D-02), consuma il caso della partita (D-01) e il disegno della mira chiama `aimSnap`, che scrive `G.snapQ` (in Godot lo fa l'app nello stesso punto del fotogramma). Strati trattenuti come da sezione 3.5: sul server il disegno e' sceso da 2,7 a 1,9 ms di script per fotogramma. **C3**: la misura sta nell'app («Misura partita (motore e grafica)», `user://misura_partita.txt`).
**C3, prima misura sul Galaxy A7 2018 (APK M5b, 29/11/2026)**: 3570 fotogrammi in 60,5 s (59,1 FPS); fotogramma medio 16,78 ms (il tetto dei 60 Hz), massimo 72 ms; **motore: media 3,22 ms, 95% sotto 4,61 ms, massimo 28,8 ms (obiettivo ≤ 6 ms: ok)**; **disegno (script): media 6,97 ms, 95% sotto 10,33 ms, massimo 29,4 ms**; fotogrammi oltre 16,7 ms: 142 (4,0%, obiettivo sotto l'1%), cause: disegno 94, GPU o sistema 26, motore e disegno 17, motore 5. Conclusione: il motore regge; il limite e' il disegno, e con tribune e bordocampo ancora da aggiungere non c'e' margine. **Risposta alla domanda «serve cambiare come e' organizzato il disegno?»**: la struttura a strati trattenuti resta quella giusta (il costo vero era negli omini, non nel campo); non serve cambiarla, serve ridurre il lavoro per fotogramma. Fatto (senza cambiare cio' che si vede): ogni posa di ogni giocatore diventa una texture riusata (6.529 controlli: identica al ridisegno), i testi dipinti nelle mete si calcolano una volta, i colori «shade» hanno memoria. Sul server: disegno da 1,9 a 1,56 ms (circa 5,5 ms sul Galaxy A7, da rimisurare con l'APK M5c). Scenari se dopo la rimisura i fotogrammi lenti restano sopra l'1%: (a) effetti e pubblico a 30 Hz (cambia un poco la fluidita' di polvere e tifosi); (b) disegnare gli omini lontani con meno dettaglio (cambia l'aspetto); (c) abbassare la risoluzione del buffer da 224 a 180 pixel di altezza (cambia la nitidezza). Nessuno e' stato applicato: sono scelte di aspetto, le decide il proprietario.
**C3, misure successive sul Galaxy A7 2018 (29/11/2026)**: APK M5c: fotogrammi oltre 16,7 ms 31,7% (regressione dei pulsanti dell'HUD, che rifacevano lo stile a ogni fotogramma: corretta). APK M5d: **4,3%** (154), motore 3,27 ms in media, disegno 6,18 ms, interfaccia 0,13 ms. APK M5e (al massimo 3 pose nuove a fotogramma, font preparati prima, seme fisso): **4,6%** (165), motore 3,18 ms, disegno 6,50 ms (95% sotto 10,56 ms): il tetto alle pose non ha cambiato i fotogrammi lenti, che sono quindi un costo diffuso del disegno e non picchi di caricamento. **Proposta al proprietario (confermata dal proprietario il 29/11/2026 con «vai avanti»)**: il Galaxy A7 2018 usato e' il caso peggiore (i telefoni di oggi sono molto piu' veloci); la soglia dell'1% sta bene per un telefono recente, sul Galaxy A7 si propone di accettare fino al 5% di fotogrammi oltre 16,7 ms (oggi 4,6%) purche' il motore resti sotto i 6 ms in media (oggi 3,2). Si rimisura su un telefono recente (Android e iPhone) prima del rilascio. Tribune, bordocampo e fondo campo sono statici (strati trattenuti, costo di script quasi nullo); il pubblico animato e il meteo si aggiornano a cadenza ridotta come da piano.

**C3, tribune e pubblico (29/11/2026, Galaxy A7 2018)**: la scenografia (tribune, cielo, alberi, rete, LED) e il pubblico hanno fatto salire i fotogrammi lenti al 6-7% (APK M5f-M5i; stadio grande «livello 5» 69,3% con il disegno diretto dei tifosi). Interventi, tutti senza cambiare cio' che si vede: (1) **pubblico seduto alla GPU** (`PubblicoGpu`: atlante di tifosi + MultiMesh + shader; saltelli, ola, festa alla meta, bandiere e lampi si animano a 60 Hz senza script; prova visiva `tools/grafica/confronto-pubblico.gd`: 0 pixel diversi dal disegno diretto, salvo i lampi dei livelli 4-5); (2) la scenografia non si disegna se il bordo alto del campo e' sotto la barra (come `drawStands` della PWA); (3) il LED del parapetto e le bandierine d'angolo hanno un nodo loro; (4) meno ridisegni durante gli zoom (scenografia sopra il 4% e al piu' ogni 9 fotogrammi, campo sopra il 3% e al piu' ogni 6). **Misura finale APK M5j**: stadio grande 58,6 FPS, **3,9%** oltre 16,7 ms (138), oltre 20 ms 0,7%, oltre 30 ms 0,1%, motore 3,06 ms; partita di prova 58,7 FPS, **4,9%** (175), oltre 20 ms 1,4%, oltre 30 ms 0,3%, motore 3,10 ms; il 95% dei fotogrammi sta sotto 16,67 ms. **Entrambe sotto il 5% concordato per l'A7 con il motore sotto i 6 ms: C3 chiusa per il Galaxy A7.** Margine stretto nella partita di prova (4,9%): resta la possibilita' di ridurre alberi e rete (13,8 ms a ridisegno) e il campo (4,8 ms). Una prova su un Oppo Find X5 Lite (Mali-G68) ha mostrato il pubblico alla GPU disegnato correttamente, ma i numeri erano falsati dalla condivisione schermo; il proprietario ha deciso di non proseguire con quel telefono: **la misura su un telefono recente (tetto 1%) resta aperta e va fatta prima del rilascio**, con iPhone nella tappa M11.

### Tappa M4: il motore della partita (29/11/2026)

**Metodo**: portare `10-sim/` funzione per funzione (stessi nomi in `snake_case`, stesse costanti, stesso ordine di calcoli ed estrazioni) e provare ogni parte contro la PWA fotogramma per fotogramma, non a campione. Per questo sono stati costruiti prima i ponti di prova:
`tools/parita/stato-motore.js` esporta lo stato esatto del motore della PWA (G, giocatori, rosa avversaria, stato del generatore casuale, con i decimali come bit), `tests/stato_motore.gd` lo ricarica in `MatchSim` e lo riscrive; due testi canonici (JavaScript e GDScript) con impronta SHA-256 dimostrano che il ponte non perde niente (33 stati su 33).
**Prove** (docs/TEST.md): finestre di 360 fotogrammi da stati reali, partite intere con preparazione e fine partita, prove dense non committate. Il primo tentativo ha dato 34 finestre su 35 identiche; gli errori trovati dopo con le prove dense erano tutti di porting (non di matematica): `tratto` `""` invece di `null`, il riordino in place di `sort`, una lambda che non riassegna le variabili catturate, il clone, l'ordine delle estrazioni di `heroRand`.
**Decisioni di struttura** (restano nei limiti di docs/ARCHITETTURA.md): un sistema per file della PWA, tutti con il riferimento a `MatchSim` e nessuno stato proprio; le sottostrutture (volo, schema in corso, pull, banner...) sono `Dictionary` con le chiavi in `snake_case` come i campi; i campi creati a metà partita sono `Variant = null`; `trait` diventa `tratto` (parola riservata di GDScript); le tabelle degli schemi sono generate dal codice della PWA (`SchemiDati`) e provate contro un riferimento.
**Scostamenti dal piano** (da non confondere con decisioni di architettura): (1) i file si chiamano come i file della PWA e non come nella tabella della sezione 5 (`motore/sistemi/lanci.gd`, `prese.gd`... invece di `prese_duelli.gd` + `tuffi.gd`; l'elenco vero è in `docs/MAPPA-PORTING.md`, generata); (2) `ia_coordinazione` sta dentro `ia_attacco.gd` e `pull` dentro `ia_lanciatore.gd` (una sola funzione ciascuno nei file della PWA); (3) alcuni file superano le 600 righe (`ia_attacco`, `lanci`, `superpoteri`): è un porting fedele di file della PWA lunghi, da dividere in M12 se serve.
**Non ancora provato**: le scene a tempo (duello in salto, tuffo) passano da `ganci.cine` e sono spente nei test come nella PWA; `Timeout` e `RoseSim.two_lines` sono portati ma non hanno ancora un confronto proprio; le funzioni di mira e chiamata (`aim_snap`, `compute_aim`, `update_call`) servono solo a chi gioca e si provano con la partita giocabile (M5). Il costo in tempo del motore su un telefono vero non è misurato: in questo ambiente (server Xeon) un fotogramma di simulazione costa in media 0,60 ms (95% sotto 0,96 ms); il banco `app/diagnostica/banco_motore.gd` (pulsante «Prova costo del motore» o `--banco-motore`) lo misura sul dispositivo e scrive `user://banco_motore.txt`. Un APK di prova con il banco è stato consegnato al proprietario per la misura su un Galaxy A7 2018.

### Tappa M3: decisioni e misure (28/11/2026, Opus)

1. **`MathJs`: la matematica del motore è quella di V8, riprodotta bit per bit** (decisione architetturale nuova). Misure: `Math.hypot` ≠ `sqrt(a*a+b*b)` nel 37% dei casi (il motore lo usa 139 volte); `log exp sin cos atan2 pow asin acos` di V8 ≠ libreria C nel 2-13%. Con `MathJs` la parità può essere verificata su **partite intere** (non solo tratti brevi: il livello P2 del piano si estende) e la simulazione è **uguale su Android, iOS e computer**. Porting di fdlibm da V8 12.4 (Node 22), 16 controlli identici su circa 10.000 valori. `tools/controlli.js` vieta nel motore la matematica di Godot.
2. **Godot legge male alcuni decimali**: l'ultimo bit in circa un decimale su cinque nei JSON (35.973 su 200.000), e alcune costanti lunghe nel codice (i decimali corti come `0.85` sono letti giusti: 0 errori su 38.198). Quindi: riferimenti e dati con i decimali come bit esatti (`f:<esadecimale>`); costanti lunghe dai bit; **i salvataggi della tappa M8 dovranno fare lo stesso**.
3. **Grafica (G1 preliminare, CPU Xeon 2,1 GHz, GPU emulata in software)**: 5.000 rettangoli per fotogramma costano allo script 0,41 ms se ridisegnati tutti, 0,04 ms a strati; fotogramma intero 8,9 ms (immediato), 7,3 ms (strati), **5,0 ms (strati con le parti ferme in una texture)**. Decisione iniziale (poi corretta dalla misura su telefono, vedi sotto): strati e parti ferme in una texture. Il costo vero sarà il calcolo attorno a ogni rettangolo, non la chiamata di disegno. **G1, misura su telefono vero (Samsung Galaxy A7 2018, Mali-G71, Android, schermo 844×410, buffer 422×205): ridisegnare tutto a ogni fotogramma (come la PWA) = 45,4 FPS (script 4,28 ms) → insufficiente; a strati = 57,9 FPS (script 0,58 ms); a strati con le parti ferme in una texture = 58,5 FPS (script 0,78 ms) → nessun vantaggio sul telefono (il vantaggio visto sul server era dell'emulazione software). DECISIONE: grafica a strati, senza la texture di cache (più semplice). Il fotogramma da 17 ms è il limite dei 60 Hz: regge, ma il margine non è misurato. G1 su Android: superato per la grafica; manca l'iPhone e il costo del motore insieme alla grafica (tappa M4).** Il banco è nell'app (pulsante «Prova prestazioni grafiche» o `--banco`).
4. **Costi in GDScript da tenere presenti nella tappa M4**: `Rng.prossimo` 1,3 µs, `MathJs.hypot` 0,36 µs (dopo l'ottimizzazione che la mantiene identica), `sin`/`atan2` circa 2,3 µs, contro circa 0,06 µs delle funzioni di Godot. La PWA simula una partita in 567 ms con V8: anche 30-100 volte più lento, il motore resta nell'ordine di pochi millisecondi per fotogramma, ma va misurato non appena gira il primo punto.
5. Le rose generate, i tratti e l'aspetto dipendono da `hashStr` sulle unità UTF-16 e da un ordinamento **stabile**: portati e verificati (`Js.hash_str`, `Js.ordina_stabile`).

### Tappa M3: cancello G2 (rose dei club veri identiche) — Italia FATTO, altre leghe spostate in M9

**Stato (28/11/2026)**: le rose dei **46 club italiani (818 giocatori) sono identiche alla PWA** (`tests/parita/test_rose_club.gd`, area `campionati`). I riferimenti di tutti i 12 campionati (6.400 giocatori) sono già generati (`tools/parita/genera-rose.js`) e aspettano il porting.
**Decisione di riordino**: le rose di USA, leghe europee e Women dipendono da una catena grande (stelle, doppioni tra leghe, età di club, `usCard`, `starPlayer`, `ovrFix`, tabelle `LN_*`/`US_*`: circa 80 KB di codice e 400 KB di dati) che nella PWA vive nei moduli di campionato e che si collauda meglio insieme a calendari e classifiche. Non c'è nessuna dipendenza tra queste rose e il motore della partita: si portano con ogni campionato nella tappa **M9** (criterio di uscita invariato: tutte le rose identiche, ora in M9), e il motore (M4) parte subito. Il metodo qui sotto resta valido.

#### Specifica (metodo, già applicata all'Italia)

Obiettivo: per **ogni club di ogni campionato** (`LEAGUES` della PWA: Italia A/B/C, USA Open, USA Women, Belgio, Francia, Germania, Regno Unito, Women europei) la rosa costruita da Godot con lo stesso seme è identica a quella della PWA (`roster(n, 'preview|'+n)` di `LEAGUES`, più `aiRoster` con due semi di carriera). Metodo e strumenti già pronti: `tools/parita/` (riferimenti), `tools/dati/` (esportazione), `Dati`, `Js`, `Rng`, `MathJs`, `tests/parita/`.

1. **Caricare la PWA intera per i dati di carriera.** I dati dei campionati stanno fuori dal blocco del motore (`30-carriera/`, `35-usa/`, `37-leghe/`, `38-ovr/`) e alcuni si costruiscono all'avvio (`REAL` da `REAL_ALL` con `ovrMergeIT`). Si apre il gioco costruito in Chromium con Playwright (già in `legacy-pwa/`), con lo stesso accorgimento di `legacy-pwa/tools/test-bilanci.js` (`window.__ev=s=>eval(s)` inserito prima della fine della chiusura), in un nuovo `tools/parita/pwa-browser.js`. Attenzione: le rose usano solo `Math.round`, `hashStr`, `mulberry32` e ordinamenti, quindi il V8 di Chromium va bene; per i riferimenti del **motore** si continua a usare Node 22 (`tools/parita/pwa.js`), perché `MathJs` riproduce quel V8.
2. **Esportare le tabelle** in `dati/json/` (`tools/dati/esporta-dati-pwa.js`, `DATI_V` 2): `SERIES`, `SERIES_NAME`, `TEAM`; `REAL` già unito (`ovrMergeIT` fatto dalla PWA: si esporta il risultato, non si porta la funzione); `OVR_2026`, `OVR_OUT`, `OVR_FORCE`, `OVR_ADD`, `OVR_PART`, `OVR_POW`, `OVR_SHIFT`, `OVR_ADJ`, `OVR_DUAL_US`; leghe: `LN_DEF`, `LN_CL`, `LN_BY`, `LN_PL`, `LN_DUAL`, `LN_OUT`, `LN_STAR_CLUB`, `LN_AGE_HI`, `LN_PL_PLUS`, le rose di Belgio e Germania, i dati Women; USA: `US_*`, `UW_*`, Fantasy (`US_FF`), età e storia UFA; `STARS`. Una tabella per argomento (`italia.json`, `overall.json`, `leghe.json`, `usa.json`, `women.json`), decimali come bit esatti. Conteggi di controllo nel manifest (848 giocatori del foglio Overall, 46 squadre italiane, 48 club per divisione USA).
3. **Portare, in quest'ordine** (un file per argomento in `motore/formule/` per ciò che sta nel blocco del motore, in `dominio/campionati/` per il resto): `utStats` e `statsLineaDifesa` (`10-sim/22-statistiche-da-overall.js`); `realGap`, `flavorAge`, `shortSur`, `realRoster` (`10-sim/12`); `realPrec`, `precMix` (`30-carriera/32-precocita.js`, tabella costruita una volta da tutte le rose italiane); `realOpt`, `flavorOf`, `aiRoster(n, seme)`, `userRoster`; poi `lnShape`, `lnRoster`, `ovrFix` (`37-leghe/02`, `38-ovr/01`); `usRoster` e le funzioni `usFF*` (`35-usa/02`); `womenRoster` (`37-leghe/07`); infine `foreignRoster`, `allClubs`, `clubLega`, `clubLvl` (`35-usa/05`). Le funzioni che leggono `SV` ricevono il seme o lo stato come parametro (il dominio non ha variabili globali).
4. **Trappole già viste in questo codice**: `Math.max(...lista)`; `Object.assign` (l'ordine delle chiavi conta solo dove si itera); `!!x` e `x||0` con stringhe vuote; `Set` per i nomi presi; `sort((x,y)=>x-y)` numerico e **stabile** (`Js.ordina_stabile`); `a>>1` su indici; un generatore per giocatore (`hashStr(seme+'|'+full)`) e uno per il talento (`'|tal|'`): l'ordine delle estrazioni dentro ogni giocatore va rispettato; `typeof realPrec==='function'` è sempre vero nel gioco completo; `o.gen` aggiunge `' (g'+idx+')'` al nome completo.
5. **Test G2** (`tests/parita/test_rose_club.gd`, area `campionati`): per ogni club una riga di riepilogo e, se diversa, il primo giocatore che differisce. I riferimenti sono grandi: un file per campionato (`tests/riferimenti/rose_<campionato>.json`), e il livello `pr` controlla tutti i club. Poi `aiRoster` con due semi di carriera per 5 club per campionato.
6. **Fatto quando**: tutte le rose identiche; `tools/dati/esporta-dati-pwa.js --verifica` e `tools/parita/genera.js --verifica` verdi; matrice (CAM-01…CAM-09, CAR-04) aggiornata a «Implementato/Testato» per la parte rose.

### Tappa M2: riverifiche, scostamenti e cosa resta aperto

**Riverifiche fatte il 28/11/2026** (elenco che il piano chiedeva a inizio M2):
- Godot: `4.7.2-stable` è l'ultima stabile (`4.7.3` e `4.8` non esistono ancora come release stabili); fissata in `.godot-version`.
- Android (documentazione 4.7 e sorgente 4.7.2): JDK 17 o più recente, `platform-tools`, `build-tools;35.0.1`, `platforms;android-35`. NDK e CMake sono elencati dalla documentazione ma il codice dell'esportazione non li usa: servono solo alle build Gradle, quindi **non servono per l'APK con il modello precompilato**. Il target SDK predefinito è **36** (non 35) e Godot accetta qualsiasi build-tools tra la 28 e il target. Godot non legge variabili d'ambiente per i percorsi di JDK e SDK: vanno nelle impostazioni dell'editor (`tools/android-sdk.js`).
- iOS: la documentazione richiede solo macOS con Xcode; non indica una versione minima di Xcode, quindi non è fissata (immagine `macos-15`). Team ID e bundle identifier sono obbligatori per l'esportazione.
- `firebase-tools`: la documentazione di Firebase dice che con la Workload Identity Federation si usa un file di credenziali al posto della chiave del servizio (lo crea `google-github-actions/auth`); versione fissata `15.35.0`. **Mai eseguito.**
- Le azioni di GitHub restano alle versioni major già usate dal repository; le più recenti non sono state verificate (l'ambiente non raggiungeva l'elenco delle release).

**Scostamenti dal piano (e perché)**
1. `tests/esegui.gd` non usa GUT né gdUnit4 (come previsto dal piano): `Collaudo` ha `ok`, `uguale` (stretto sul tipo, per vedere subito un intero che diventa decimale) e `vicino`.
2. `tools/controlli.js` non ripete i controlli di `project.godot` già fatti sull'effetto da `tests/unita/test_progetto.gd`: niente test duplicati.
3. Gli strumenti nuovi sono: `godot-scarica.js` (impronta SHA-512), `android-sdk.js`, `prepara-export.js`, `build-info.js`, `note-distribuzione.js`, `test-strumenti.js`. `android-sdk.js` **non accetta le licenze dell'SDK Android da solo**: serve `--accetta-licenze`, scelta di una persona. Questo ha impedito di costruire l'APK nella sessione di sviluppo.
4. `export_presets.cfg` contiene solo le opzioni scelte (34 chiavi, tutte verificate contro il sorgente di Godot 4.7.2): all'avvio Godot completa da solo le mancanti. I campi segreti (`keystore/*`, profili iOS) Godot li salva comunque fuori dal file, in `.godot/export_credentials.cfg`.
5. Un'opzione scritta male in un preset verrebbe ignorata in silenzio: per questo le chiavi sono state verificate programmaticamente contro il sorgente (ripetere se si aggiungono opzioni: la prima volta che qualcuno apre la finestra Esporta dell'editor, Godot riscrive il file con tutte le opzioni).
6. L'identificativo dell'app e il numero di build non stanno nel repository: `prepara-export.js` li inserisce in CI (e rifiuta di scrivere fuori da CI). Le build di prova senza `APP_ID_ANDROID` usano il provvisorio `com.example.pixelultimate`; la build iOS senza firma usa segnaposto dichiarati, solo per verificare la compilazione.
7. Il numero di build è `git rev-list --count HEAD`: crescente sul ramo, uguale per Android e iOS.

**Aperto (serve il proprietario o un computer diverso)**
- ~~Accettare le licenze dell'SDK Android~~: fatto il 28/11/2026 su richiesta esplicita del proprietario; APK di prova costruito e controllato (vedi `docs/BUILD-ANDROID.md`).
- D3-D5 (identificativi, account Apple, app Firebase, gruppo e accesso da GitHub): `docs/BUILD-ANDROID.md`, `docs/BUILD-IOS.md`, `docs/FIREBASE-APP-DISTRIBUTION.md`.
- Prima esecuzione reale dei tre workflow (e della pubblicazione di Pages dopo la prima unione in `main`).
- Il cancello G1 (prestazioni su telefoni veri) resta nella tappa M3.

Indice: 0 Sintesi · 1 Stato attuale · 2 Inventario · 3 Architettura · 4 Cartelle · 5 Suddivisione del codice ·
6 Migrazione delle meccaniche · 7 Conservazione della PWA · 8 Dati e roster · 9 Salvataggi · 10 Firebase online ·
11 Tre sviluppatori · 12 GitHub · 13 Test · 14 Android · 15 iOS · 16 Firebase App Distribution · 17 Documentazione ·
18 Rischi · 19 Fasi di implementazione · 20 Criteri di completamento · 21 Decisioni del proprietario ·
Appendice A Regole di porting JS→GDScript · Appendice B Secret e variabili · Appendice C Fonti

---

## 0. Sintesi

### Il punto di partenza in numeri

| Misura | Valore |
|---|---|
| File sorgente | 233 in `src/` (19 HTML, 35 CSS, 179 JS) |
| JavaScript | 3,49 MB: 1,79 MB di dati generati, 1,54 MB di logica, 0,16 MB di test interni |
| CSS / HTML | 241 KB / 117 KB |
| Funzioni e costanti globali | circa 1.290 funzioni dichiarate e 1.230 costanti, in un unico ambito globale |
| Stato | `G` (partita) circa 127 campi, `SV` (carriera) circa 118 campi, `UT` 28 campi |
| Interfaccia | 25 schermate (`SCREENS`) e circa 30 finestre sovrapposte, 143 punti che generano HTML da codice |
| Grafica | nessuna immagine esterna: tutto è disegnato da codice su un buffer alto circa 224 pixel, ingrandito a numeri interi. Misurati circa **5.000 rettangoli per fotogramma in partita** e 900 nel menu |
| Audio | nessun file: tutto sintetizzato con Web Audio (musiche, effetti, tifo per 6 livelli di impianto) |
| Lingue | italiano + inglese, tedesco, francese (circa 3.000 frasi e 330 paragrafi per lingua) |
| Dati reali | 848 ritratti disegnati a mano, rose di Italia, USA Open e Women, 4 leghe europee e 5 campionati Women |
| Verifica attuale | `npm run test:rapido`: 137 controlli su 137, verde (116 s). Una partita simulata costa 567 ms in Node (658 volte il tempo reale) |
| Ritmo di sviluppo | repository nato il 20/11/2026, 199 pull request in 8 giorni, 3 autori |

### Decisioni principali

| Tema | Decisione |
|---|---|
| Motore | Godot **4.7.x stabile** (oggi 4.7.2), fissato in un solo file; passaggio a 4.8 con una PR dedicata quando esce la 4.8.1 |
| Linguaggio | **GDScript tipizzato**. Niente C# (export iOS ancora sperimentale). GDExtension C++ solo come piano di riserva misurato (cancello G1) |
| Renderer | **Compatibility** (solo 2D, massima copertura di dispositivi, avvio rapido). Si conferma sui dispositivi al cancello G1; cambiarlo è un'impostazione |
| Grafica | Port fedele delle funzioni di disegno su un'API «Pittore» con le stesse primitive; disegno **a strati trattenuti** (Godot ridisegna un elemento solo quando glielo si chiede): gli strati fermi costano zero script per fotogramma |
| Simulazione | Port 1:1 del motore, passo fisso 1/60 s come oggi, generatore `mulberry32` riprodotto esattamente, motore senza stato globale (istanze) |
| Parità | Vettori di riferimento generati dalla PWA (stessi semi), confronti funzione per funzione, tracce brevi, bande statistiche (le stesse della suite attuale), confronti di immagini |
| Dati | Esportati una volta dalla PWA in JSON (`dati/json/`), poi i JSON diventano la fonte; i generatori Python vengono riallineati al JSON |
| Salvataggi | Nuovo sistema nativo JSON con involucro versionato, impronta SHA-256, scrittura atomica, copie a rotazione, migrazioni con file campione. **Nessuna importazione dei salvataggi PWA** |
| Online | Stesso Firebase Realtime Database, stessi percorsi, stesse regole, via REST con `HTTPRequest`: PWA e app restano compatibili e condividono la classifica |
| Audio | I suoni vengono **resi in file** dal codice Web Audio originale (Chromium, `OfflineAudioContext`): stessi suoni, zero costo a runtime |
| Interfaccia | Scene Control con un Tema che riproduce i token del CSS, una libreria di componenti, una pipeline di testo unica (femminile → traduzione → moneta) |
| Collaborazione | Si tiene il sistema attuale (rami, PR, unione automatica, «Aggiorna rami», ganci, comandi Claude) adattato a Godot; il controllo obbligatorio resta `verifica` |
| CI/CD | `verifica.yml` (aggregatore), `pwa-pages.yml`, `android.yml`, `ios.yml`, `distribuzione.yml`; Workload Identity Federation per App Distribution |

### Dimensione del lavoro, detto chiaramente

È una **riscrittura completa** di circa 1,5 MB di logica densa più tutta l'interfaccia. In GDScript leggibile vuol dire indicativamente
40.000-70.000 righe, più scene e tema. Il piano la divide in 13 tappe (M0-M12), ognuna verificabile; la prima partita giocabile
in Godot arriva alla tappa M5. Due condizioni rendono il lavoro sostenibile: **congelare le funzionalità della PWA** durante la
migrazione (decisione D1) e **verificare la parità con strumenti automatici**, non a occhio.

**Alternativa considerata e scartata:** incapsulare la PWA così com'è in un'app (Capacitor o simili) darebbe app Android e iOS in pochi giorni
con parità totale, ma non è Godot e lascerebbe lo sviluppo futuro nel codice web. Avete chiesto Godot come progetto principale: il piano
segue quella strada. Scartati anche un interprete JavaScript dentro Godot (due linguaggi, debugging difficile) e una WebView in Godot.

---

## 1. Stato attuale del repository

### Come è fatto
- Un solo file HTML ottenuto concatenando `src/` in ordine alfabetico (`tools/build.js`), con trasformazione del CSS per la rotazione
  automatica, icone, `@@BUILD@@`. Tutto il JavaScript sta in un'unica funzione `(()=>{ ... })()`: nessun modulo.
- **Motore** `src/30-js/10-sim/` tra `/*SIM_START*/` e `/*SIM_END*/`: niente pagina, gira in Node. Passo fisso `SIM_STEP=1/60` con
  accumulatore (`advanceSimulation`): il test verifica risultati identici a 30, 60 e 120 FPS. Il caso è `Math.random`, sostituito da
  `mulberry32(seme)` nei test.
- **Interfaccia**: HTML statico (`src/20-html/`), CSS (`src/10-css/`, con font a pixel incorporati), schermate generate da codice
  (`innerHTML`), osservatori del DOM per traduzione, testi al femminile e moneta.
- **Grafica**: tela piccola (`VW×VH`, circa 224 px di altezza, `PXS` intero), primitive `px()`/`fillRect`, sprite a righe di caratteri,
  qualche motivo (`createPattern`), poche trasparenze, testo con font a pixel. Ritratti: un foglio PNG 1536×576 con 841 sprite 32×32.
  Stemmi: griglie a corse orizzontali.
- **Salvataggio**: `localStorage`, contenitore unico `ultimate-salvataggi-v1` scritto con un solo `setItem` (`saveStore`), slot carriera,
  copia `-bak`, `SAVE_V=3`, conversioni in `hydrateCareer`, 31 chiavi `ultimate-*`.
- **Online**: Firebase Realtime Database via `fetch` (`UTO_CFG` con indirizzo e chiave API pubblica), accesso anonimo Identity Toolkit,
  rinnovo con Secure Token, coda dei risultati, statistiche anonime, stagioni mensili, amministratore, premi.
- **Test**: `tools/check.js` (statici), `tools/test-sim.js` (suite del motore, seme fisso, bande attese), `tools/test-browser.js`
  (Playwright sui percorsi principali), `test-layout.js` (5 risoluzioni), `test-ovr.js`, `test-avatar.js`, `test-stemmi.js`,
  `test-salvataggi.js`, `test-bilanci.js` (punti fissi di economia e crescita con carriere simulate). In gioco: Diagnostica con
  `selfTestPlan/selfTestRun`, `careerSelfTest`, `usaSelfTest`, `lnSelfTest`.
- **Collaborazione**: `CLAUDE.md`, `docs/CONTRATTI.md`, `docs/COLLABORAZIONE.md`, comandi `/inizia /sincronizza /consegna /integra /stato`,
  ganci Claude (`guard-git.js`, `session-start.js`), ganci Git (`.githooks`), `tools/pr.js`, `tools/overlap.js`; GitHub: ruleset
  *Proteggi main* con controllo obbligatorio `verifica`, unione automatica, `aggiorna-rami.yml` che riallinea e approva le verifiche.
- **Pubblicazione**: lavoro `pubblica` di `verifica.yml` su GitHub Pages, solo dopo verifica verde e solo se il commit è ancora l'ultimo.

### Stato verificato oggi
- Albero pulito, ramo `claude/upbeat-allen-afuydj` allineato a `main`, nessuna pull request aperta.
- `node tools/test.js --rapido`: **verde**, 137/137.
- La prova nel browser non è stata eseguita (richiede `npm install` di Playwright, che attiverebbe anche i ganci: evitato per non
  modificare la configurazione locale in questa fase). La misura dei disegni è stata fatta con il Chromium preinstallato, costruendo il
  gioco in memoria nella cartella temporanea.

### Osservazioni che pesano sul piano
1. **Bersaglio mobile**: 8 PR al giorno. Senza congelamento la parità non si chiude mai.
2. **Ambito globale**: tutto il codice legge e scrive `G`, `T`, `SQ`, `SV`, `UT` globali. In Godot si passa a istanze esplicite (più pulito
   e testabile, ma ogni funzione portata deve ricevere il suo contesto).
3. **Interfaccia ricca**: HTML/CSS con disposizioni flessibili e molte regole di adattamento (`--ui`, `data-ew`, `data-eh`, `data-big`,
   rotazione, margini sicuri). È la parte più lunga da portare.
4. **Prestazioni di GDScript**: GDScript è molte volte più lento del JavaScript con JIT. Per la partita in tempo reale il margine c'è
   (oggi il motore usa circa lo 0,15% del tempo di un fotogramma); per la grafica (5.000 rettangoli) e per le suite statistiche dei test
   servono le scelte di sezione 3 e 13.

---

## 2. Inventario delle funzionalità

Diventa `docs/MATRICE-PARITA-FUNZIONALE.md` (una riga per funzionalità; struttura in sezione 17). Qui l'elenco completo per area.

### 2.1 Partita (motore `10-sim/`)
- Campo 100×37 m, mete da 18 m, direzioni che si invertono a ogni meta e all'intervallo; durata 7/11/15 mete (`LEN_OPTS`, `halfAt`),
  intervallo con recupero, fine partita, sconfitta a tavolino.
- 12 statistiche (`KEYS`), Overall per ruolo (`ROLE_W`, `ovr`, `posOf`, H/C/D), tratti (`TRAITS`, `traitFor`, Poser), forma del giorno,
  condizione, fatica ed energia, infortuni, intesa (`G.duo`), specializzazioni (`SPECS`), pavimento del gioco di squadra (`flowFloor`),
  due linee (`DBL_PEN`, `COND_PEN`, `fatShare`, `autoLines`), cambi (`tapSwap`, `swapAll`, `blockIds`).
- Pull: bravura, qualità (brick, corto, buono, gran pull), pull a tempo del giocatore (barre, zona verde), vantaggio (`G.edge`),
  brick e punto d'uscita.
- Possesso: stall con marcatore vicino (`stallK`), turnover, fuori campo (`oobSpot`, `outRestart`), ripartenza dalla linea di meta,
  raccolta del disco (`G.walk`).
- Lanci: piatto/alto con le dita, dritto, rovescio, hammer, scoober, sparo oltre 30 m, gittata (`throwComf`, `throwMax`), precisione,
  marcatore e lato chiuso, handblock, intercetti lungo il volo (`laneRead`, `laneCheck`), lancio accorciato (`pl.short`), carica
  (`chargeDist`, velocità e rallentamenti configurabili `CH_SPEEDS`, `CH_SLOWS`).
- Prese, duelli in aria (salto da fermo o in corsa, `jumpRun`), tuffi (in scena laterale e sul campo, `fieldDive`, finestra del tuffo),
  meta in tuffo con attesa (`DIVE_GOAL_WAIT`), Callahan.
- IA in attacco: tagli in coppia, give-and-go, isolamenti, clear out, passo di lato, tagli profondi in base alla fiducia nella gittata,
  coordinazione; IA del lanciatore (`aiPick`, `aiThrow`, `estimateThrow`); IA in difesa: marcature, marcatura sul pericolo, anticipi,
  aiuti, intercetti, zona, adattamento agli schemi ripetuti (`G.rep`, `adaptOf`), controgiochi (`SCH_FIT`, `SCH_EFF`).
- Schemi e playbook: verticale, orizzontale, weave, 1 in 3-4 con varianti, attacco in meta, formazione dal centro (`pb.prep`), fasi
  automatiche, stall massimo dello schema; schemi della carriera per livello (`SCHEME_LV`).
- Controlli: chiamate rapide, isolamento, clear, difesa automatica / manuale / saltata (`G.opt.def`), difensore guidato e cambio di
  difensore, sprint, handblock e tuffo a tempo, sensibilità del trascinamento, posizione dei pulsanti modificabile (`posedit`),
  tastiera e controller.
- Livelli dell'IA (`DIFF_AI`, `DIFF_PLUS`, `oppBoost`), identità tattica delle squadre.
- Vento e meteo (pioggia, neve, sole), effetti su deriva, gittata, prese.
- Timeout, etichetta della situazione, match point / universe point, cartello delle partite importanti.
- Superpoteri: 9 eroi, livelli, ricariche, 13 combo e barra combo, IA con eroi, clone, tempo, vento, ghiaccio, mietitore, lupo, giraffa,
  polpo, telecinetico.
- Partite simulate (`simPointP`, `simMatch`, `simCareerMatch`), salto del possesso avversario, statistiche di partita.
- Sospensione e ripresa di una partita di carriera (`suspSnap`, `resumeMatch`).

### 2.2 Presentazione della partita (`20-ui/`, `90-avvio/`)
- Campo retro per livello d'impianto 0-5 (terra, prato consumato, prato curato, taglio del prato, usura, pozzanghere, neve, margherite),
  scritte dipinte nelle mete e distanze, stemma di centrocampo, fondo campo per livello (zaini, gazebo, siepe, ringhiera).
- Tribune per livello (rete, tribunetta, gradoni, tetto, piloni), pubblico animato (ombrelli, sciarpe, bandiere, ola, flash),
  bordocampo (panchine, segnapunti, telecamere che seguono il disco), cartelloni (striscioni, pannelli, LED con «META»), sponsor,
  Stadio d'Oro dei sostenitori, divisa Oro Nero, ombre a 16 bit.
- Omini a pixel con corsa a 6 fotogrammi, viste di lato/schiena/fronte, lancio in tre tempi, presa con rinculo; disco in tre taglie;
  nomi di chi conta; tracce dei tagli; mira, fionda della difesa, anelli di carica dei pulsanti, indicatore di vento e meteo.
- Scene laterali di salto e tuffo (`03-stacchi.js`, sfondo su più piani), rallentatore, replay delle mete spettacolari, fascia della meta
  con assist, esultanze (balletti, maglia tolta all'universe point, mucchio), titolo con tuffo nel menu, festa del titolo con trofei e
  canzoncina sincronizzata, scossa dello schermo, vibrazione.
- HUD a pixel sulla griglia del gioco, sigle delle squadre, toasts, avviso «Difesa adattata», pausa con tabellone, fine partita a
  tabellone, intervallo, infortuni, cambi.
- Audio: tre musiche, effetti (lancio, pull, presa, blocco, tuffo, tick dello stall, tempismo, interfaccia...), pubblico di base e tifo per
  livello (`TIFO_LV`), volume del pubblico secondo il riempimento, musica ed effetti separati.

### 2.3 Modalità
- Partita veloce (maschile/femminile, squadre da ogni campionato, difficoltà, durata, chi inizia).
- Torneo personalizzato (creazione, gruppi di squadre, tabellone, eliminazione diretta, finale).
- Campo di allenamento: allenamento libero, sfide, esercitazioni, fine esercizio (`drEnd`).
- Tutorial completo (capitoli e lezioni `TUT`), Primi passi in partita (`PP_STEPS`), Guida a schede, fumetti, consigli.
- Ultimate Team: torneo contro il computer (sei turni), pacchetti (rarità, garanzie, paracadute `UT_PITY`), collezione, titolari e
  riserve, potenziamenti e scarti, gettoni, Negozio, pacchetti speciali Handler/Cutter, carte di giocatori veri, equipaggiamento (6
  accessori, 3 rarità, divisa), obiettivi del giorno e della settimana, traguardi.
- Ultimate Team · Real player (online): profilo anonimo, nome scelto una volta, squadra online, ricerca avversario per punti, Elo,
  classifica, divisioni, stagioni mensili con badge, gettoni e traguardi, coda dei risultati, abbandono = sconfitta.
- Ultimate Team · Superpoteri (online con radice `uh`): eroi sulle carte, pacchetti eroi, livelli, portafoglio separato.
- Amministratore: codice, numeri d'uso, nuova stagione, premi ai giocatori (Sostenitore, Prima settimana).

### 2.4 Carriera
- Slot multipli, eliminazione, scelta del campionato e della divisione, squadra del cuore, anteprima delle rose, avviso roster generati,
  allenatore (volto, nome, difficoltà), partenza da subentrato.
- Rosa e linee ATT/DIF, titolari e panchina, scheda del giocatore, soprannome, riposo, colloquio, morale, scuse, infortuni,
  condizione, crescita, potenziale, maturità, precocità, sorprese di crescita, esperienza, specializzazioni, ritiri.
- Allenamenti (intensità, programma automatico, anteprima, fuori stagione per le partite minime), strutture (manutenzione, usura),
  staff come persone (candidati, caratteristiche, rinnovi), scouting.
- Mercato (giocatori veri e generati, stranieri, svincolati, prezzi, motivazioni, compatibilità tattica), cessioni, offerte,
  mercato tra le squadre del computer, scambi, offerte di lavoro tra leghe.
- Economia: incassi per partita, spettatori, stadio e tribune, sponsor con obiettivi, stipendi, bilancio previsionale, conti in rosso,
  esonero e nuove offerte, premi di promozione, conti del club.
- Stagione: calendario, classifiche, statistiche del girone e della carriera, playoff, promozioni e retrocessioni, fine stagione,
  albo d'oro, Hall of Fame, traguardi, premi individuali, rivalità e storie, tifosi e umore, notizie, Posta, imprevisti,
  conferenza stampa, presentazioni delle partite che contano, «Questa settimana».
- Campionati: Italia Open (Serie A, B, C), USA Men's Club (48 club, 8 Conference, Play-in, Nationals, ranking), USA Women's Club,
  leghe europee (Belgio, Francia, Germania, Regno Unito, con formati e promozioni), campionati Women (Italia, Belgio, Francia, Germania,
  Regno Unito) e Champions femminile, EUCF (torneo a 16), lega incrociata.
- Partite sospese e ripresa; simulazione di una partita; festa del titolo.

### 2.5 Altro
- Riconoscimenti (badge per campionato e difficoltà, podio EUCF, primi 10 del mese), premi dell'amministratore.
- Impostazioni a 4 schede (Partita, Comandi, Schermo e audio, Generali; dal 07/12/2026 la Diagnostica si apre dalla versione e dalla carriera c’è anche la scheda Carriera), dimensione dei pulsanti, ingrandimento
  dell'interfaccia, colonna a destra o sinistra, riduci animazioni, suggerimenti, scene laterali, vento, difesa.
- Lingue (italiano, inglese, tedesco, francese), scelta della lingua al primo avvio, testi al femminile nei contesti Women.
- Diagnostica (test del motore e delle carriere sul dispositivo).
- Statistiche anonime d'uso con avviso e spegnimento.

### 2.6 Funzioni proprie del browser (nella matrice come «non applicabile», con motivo)
Service worker e installazione sulla Home, rotazione automatica dei telefoni in verticale (l'app è bloccata in orizzontale),
schermo intero (l'app lo è sempre), correzione del testo di WebKit (`tszFix`), conflitto tra schede (`storage`), caricamento di
Barlow Condensed da Google Fonts (nell'app il font è incluso).

---

## 3. Architettura Godot proposta

### 3.1 Versione, linguaggio, renderer

- **Godot 4.7.x stabile**, versione esatta in `.godot-version` (letta da CI e strumenti). Motivo: è l'ultima serie stabile; la 4.8 è in
  beta (beta 4 del 18/11/2026). Alternativa: partire in 4.8 beta → scartata (instabile per una base di lungo periodo). Aggiornamento a
  4.8.x con una PR dedicata dopo la 4.8.1, con la suite completa.
- **GDScript con tipi statici ovunque** (`var x: float`, `func f(a: int) -> float`): leggibile, veloce quanto GDScript permette,
  errori presi dall'editor. C# scartato: export iOS ancora sperimentale e runtime più pesante. GDExtension C++ scartato come base
  (compilazione per 3 piattaforme), tenuto come riserva per al massimo due punti caldi misurati (cancello G1).
- **Renderer Compatibility** (OpenGL ES 3): il gioco è solo 2D, non usa ombre o luci 3D; funziona sul maggior numero di telefoni,
  avvia in fretta. Alternativa: Mobile (Vulkan/Metal) → da riconsiderare solo se il test su iPhone al cancello G1 mostra problemi;
  il cambio è un'impostazione del progetto.
- **Niente motore fisico**: il gioco ha la sua cinematica; nessun `RigidBody`/`Area2D`.

### 3.2 Livelli e regole di dipendenza

```
interfaccia/  →  app/  →  servizi/  →  dominio/  →  motore/  →  nucleo/
     ↘ grafica/ (sola lettura dello stato del motore)        dati/ (letto da dominio e motore tramite tabelle passate)
```

| Livello | Cosa contiene | Regola |
|---|---|---|
| `nucleo/` | Generatore `Rng` (mulberry32), `hash_str`, funzioni di compatibilità JS (`Js.round`, ordinamento stabile, `to_fixed`, accenti), utilità matematiche, `Orologio` (ora italiana) | Nessuna dipendenza |
| `motore/` | Simulazione della partita e formule di gioco (port di `10-sim/`) | Solo `RefCounted`/classi statiche. Vietati `Node`, `SceneTree`, `Input`, `OS`, `FileAccess`, `Time`, autoload. Parla fuori solo con `GanciPartita` |
| `dominio/` | Carriera, campionati, economia, mercato, staff, Ultimate Team (logica), torneo, allenamento | Logica pura come `motore/`; riceve il contesto (stato, dati, `Rng`, `Orologio`) |
| `dati/` | Caricamento dei JSON e accesso in sola lettura (`Dati`) | Solo lettura dei file in `res://dati/` |
| `servizi/` | Salvataggi, impostazioni, lingua e testi, audio, online, statistiche anonime, piattaforma (margini sicuri, vibrazione, condivisione) | Autoload con I/O; nessuna logica di gioco |
| `grafica/` | Pittore, schermo a pixel, campo, tribune, omini, scene laterali, esultanze, replay, effetti | Legge lo stato del motore, non lo modifica |
| `interfaccia/` | Tema, componenti, schermate, finestre, HUD | Chiama `app/` e `dominio/` tramite i loro metodi pubblici |
| `app/` | Avvio, navigazione (`SCREENS`/`showScreen`/guscio della carriera), sessioni (carriera, partita veloce, UT), ciclo principale | Unico punto che collega le parti |

`tools/controlli.js` verifica queste regole (nomi vietati per cartella), come oggi `check.js` controlla che il motore non usi la pagina.

### 3.3 Stato senza variabili globali

| PWA | Godot | Note |
|---|---|---|
| `G` | `StatoPartita` (classe tipizzata) dentro `MatchSim` | campi con gli stessi nomi in snake_case |
| `T`, `SQ` | `sim.squadre: Array[Array]` di `GiocatoreSim`, `sessione.rosa` | `GiocatoreSim` tipizzato (prestazioni) |
| `HOOKS` | `GanciPartita`: campi `Callable` (vuoti = spenti) | Callable e non segnali, perché alcuni ganci restituiscono valori (`cine`) |
| `SV` | `StatoCarriera`: campi principali tipizzati, sottostrutture come `Dictionary` con schema documentato | `a_dizionario()` / `da_dizionario()` sostituiscono `squadData`/`setSquad` |
| `UT` | `StatoUT` | idem |
| `SETT` e chiavi sparse | `Impostazioni` (autoload) | un solo file |
| `Math.random` | `sim.rng` / `contesto.rng`; per gli effetti visivi un `Rng` separato | così la grafica non sposta mai la sequenza della simulazione |

Con il motore a istanze i test possono far girare più partite in parallelo e nessuna prova sporca quella dopo.

### 3.4 Motore della partita

```
MatchSim (RefCounted): stato, squadre, rng, ganci, opzioni
  ├─ movimento: Movimento          (03-movimento-schemi)
  ├─ playbook: Playbook            (03b, 03c)
  ├─ ia_attacco: IaAttacco         (04, 04b)
  ├─ ia_difesa: IaDifesa           (05)
  ├─ allenamento: RegoleAllenamento(06)
  ├─ lanci: Lanci                  (07, 07c, 07d)
  ├─ intercetti: Intercetti        (07b)
  ├─ prese: PreseDuelli            (08)
  ├─ lanciatore: IaLanciatore      (09, parte lanciatore)
  ├─ pull: Pull                    (09, parte pull)
  ├─ punto: FlussoPunto            (10: meta, intervallo, update, advance_simulation)
  ├─ vento: VentoMeteo             (15)
  ├─ timeout: Timeout              (18)
  ├─ poser: Poser                  (24)
  └─ eroi: Superpoteri             (27)
Classi statiche (formule pure): Overall, Tratti, Progressione, Specializzazioni, Intesa, GenerazioneRose, Potenza,
  PartiteSimulate, Durata, PacchettiUT, ClassificaUT, EquipaggiamentoUT, StatisticheDaOverall, Pavimento, SorpreseCrescita, DueLinee
Suite: SuiteMotore (port di 14-test.js): usata sia dalla Diagnostica nel gioco sia dai test in CI
```

- Ogni sistema ha `var sim: MatchSim` e chiama gli altri con `sim.lanci.plan_throw(...)`. Nessun riferimento circolare tra file:
  passano tutti da `MatchSim`.
- `update(dt)` e `advance_simulation(resto, trascorso)` restano identici a oggi: passo 1/60 s, rallentatori (`K_DEF`, `K_ATT`,
  `SLOW_K`, signore del tempo) applicati al tempo di gioco.
- Prestazioni: niente `Dictionary` nel ciclo per fotogramma, niente allocazioni per fotogramma, campi tipizzati, `Vector2` dove il JS
  usa coppie x/y solo se non cambia l'ordine dei calcoli (vedi Appendice A).

### 3.5 Grafica: Pittore e strati trattenuti

**Problema misurato**: 5.000 rettangoli per fotogramma. In GDScript ogni chiamata di disegno costa qualche decimo di microsecondo:
ridisegnare tutto a ogni fotogramma su un telefono medio occuperebbe buona parte del tempo disponibile.

**Soluzione**: Godot conserva i comandi di disegno di ogni `CanvasItem` finché non si chiama `queue_redraw()`. Il disegno della PWA
viene diviso in strati, ognuno ridisegnato solo quando cambia; la GPU rifà comunque tutto a ogni fotogramma, ma senza costo di script.

| Strato | Contenuto | Quando si ridisegna |
|---|---|---|
| Campo | prato, linee, mete, scritte, stemma, fondo campo, pozzanghere | inizio partita, cambio di meteo, cambio del lato del campo |
| Tribune | struttura, tetto, file lontane | inizio partita |
| Pubblico | persone animate, bandiere, ola, flash | alla cadenza della sua animazione (da misurare, 10-15 Hz) |
| Cartelloni | file alta e bassa | cambio LED (`LED_T`), lampeggio «META» |
| Bordocampo | panchine, segnapunti, telecamere che seguono il disco | a ogni fotogramma ma solo le parti mobili |
| Giocatori | un nodo per giocatore | cambio di posa/fotogramma; lo spostamento è solo una posizione (gratis) |
| Disco, mira, effetti, meteo, fascia, toasts | | a ogni fotogramma (pochi elementi) |

- `SchermoPixel` (port di `resize()`): calcola `VW`, `VH`, `PXS`, `BAR`, `UIZ`, `BZ` dalla finestra e dai margini sicuri;
  `SubViewport` di `VW×VH` con filtro *nearest*; `TextureRect` ingrandito di `PXS` intero.
- `Pittore`: stessa API delle primitive JS (`px`, rettangoli, sprite a righe `sprDraw`, `patFill`, ellissi a pixel, `ptext`/`ptw` con
  font a pixel senza antialiasing, immagini, trasparenza con pila salva/ripristina, ritaglio). Colori: le stringhe CSS (`#rrggbb`,
  `rgba(...)`) si convertono una volta e restano in memoria (come `cMix`/`cShade` con memoria nella PWA).
- I disegni temporanei della PWA su tele nascoste (16 `createElement('canvas')`) diventano `Image`/`ImageTexture` generate una volta
  o `SubViewport` dedicate (per esempio il clone trasparente dei Superpoteri, la festa del titolo).
- Le scene laterali e la festa del titolo hanno ciascuna una `SubViewport` con lo stesso `Pittore`.
- **Cancello G1** (tappa M3): si portano campo, tribune, pubblico e omini e si misura su un telefono Android di fascia media e su un
  iPhone: obiettivo 60 FPS stabili e meno di 4 ms di script per fotogramma per la grafica. Se non basta: più strati, pubblico a cadenza
  più bassa; ultima riserva una piccola GDExtension che disegna una lista di rettangoli.

### 3.6 Interfaccia

- **Tema** (`interfaccia/tema/pixel.tres`): colori e misure presi dalle variabili del CSS (giallo per l'azione principale, azzurro `--hd`
  per le intestazioni, arancione `--warn` per gli avvisi), `StyleBoxFlat` senza antialiasing per bordi e ombre a pixel, i quattro font
  (Tiny5, Press Start 2P, Jersey 10, Barlow Condensed; licenza OFL, inclusi nel progetto).
- **Componenti** (`interfaccia/componenti/`): pulsante con gli stati comuni (disabilitato, scelto, pericoloso, in attesa di conferma),
  segmentato, interruttore, linguette, pannello, pulsante «i» con riquadro, finestra di conferma (`askConfirm`), fumetto, riga e carta
  del giocatore, ritratto, stemma, classifica, barra, elenco che non torna in cima (`keepY`), testo con moneta.
- **Pipeline del testo** (`servizi/lingua/Testi`): tutto ciò che si mostra passa da `Testi.prepara(it)` nello stesso ordine della PWA
  (da verificare nel codice a inizio porting): forma femminile nei contesti Women (`FEM_PH`) → traduzione per frase intera o modello
  `{0}` (port di `lgTr`, con gli stessi dizionari esportati) → moneta al posto di «crediti». I testi fissi delle scene usano la
  traduzione automatica di Godot tramite una sottoclasse di `Translation` che implementa le stesse regole: un solo dizionario per due vie.
- **Adattamento allo schermo** (`app/Layout`): port di `resize()` (ingrandimento `UIZ` con scelta del giocatore, `data-ew`/`data-eh`/
  `data-big`), `content_scale_factor` della finestra, margini sicuri da `DisplayServer.get_display_safe_area()` e ritagli
  (`get_display_cutouts`), colonna della carriera a destra o a sinistra. Ogni schermata reagisce al segnale `cambiato`.
- **Navigazione** (`app/Navigazione`): elenco delle schermate, `mostra(id)`, guscio della carriera (barra in alto, colonna con 6
  sezioni `CSC`, menu), pila delle finestre, tasto Indietro di Android ed Esc come `ESC_CLOSE`, fuoco per tastiera e controller.
- **HUD della partita**: Control sopra la vista di gioco, misure in multipli del pixel di gioco (`--gpz`).

### 3.7 Audio

- `tools/audio/rendi-audio.js` (Playwright + `OfflineAudioContext`) esegue il `buildAudio` originale della PWA e scrive OGG in
  `assets/audio/` con un `manifest.json` (durate, punti di ciclo, tempo della festa `CUP_BEAT`).
- Effetti con parametri: varianti per fascia (es. lancio: 6 distanze × piatto/alto), più prese casuali per non suonare sempre uguale,
  volume e intonazione per i parametri continui.
- Musiche e pubblico: cicli lunghi per scena (menu, partita) e per livello di tifo 0-5; eventi del pubblico come suoni singoli.
- `servizi/audio/Audio` (autoload): bus Musica, Pubblico, Effetti, Master con compressore uguale alla PWA (soglia −14 dB, rapporto 4),
  livelli e dissolvenze come `AUD.levels`, sincronia della festa con l'orologio audio (`AUD.festaT`).
- Compromesso: per cambiare un suono si modifica il generatore e si rigenerano i file, oppure si sostituisce l'OGG. Alternativa
  scartata: sintetizzare in GDScript in tempo reale (troppo costoso sui telefoni).

### 3.8 Servizi di piattaforma
- `Piattaforma`: margini sicuri, vibrazione (`Input.vibrate_handheld`), condivisione di file (vedi decisione D7), lingua del sistema.
- Ciclo di vita: alla sospensione dell'app (`NOTIFICATION_APPLICATION_PAUSED`, perdita del fuoco, chiusura) si salva subito e una
  partita in corso diventa sospesa come oggi.

---

## 4. Struttura delle cartelle

```
/
├─ project.godot              impostazioni, autoload, mappa degli input
├─ export_presets.cfg         preset Android e iOS (nessun segreto: le password arrivano da variabili d'ambiente in CI)
├─ .godot-version             es. 4.7.2-stable (unica fonte per CI e strumenti)
├─ README.md  CLAUDE.md  LICENSE
├─ package.json               solo script (nessuna dipendenza): npm test, npm run confronto, ...
├─ nucleo/                    Rng, hash, compatibilità JS, Orologio
├─ motore/                    simulazione (sezione 3.4) + diagnostica/SuiteMotore
├─ dominio/
│   ├─ carriera/              stato, stagione, rosa e linee, economia, mercato, staff, allenatore, notizie, imprevisti, premi...
│   ├─ campionati/            italia/, usa/, europa/, women/, eucf/, torneo16/, lega_incrociata/
│   ├─ ultimate_team/         pacchetti, negozio, carte reali, equipaggiamento, superpoteri, online (logica)
│   ├─ torneo/  allenamento/  partita_veloce/
├─ dati/
│   ├─ json/                  dati generati (roster, Overall, leghe, stemmi, ritratti, testi lunghi)  ← non si ritoccano a mano
│   ├─ lingue/                en.json, de.json, fr.json
│   └─ Dati.gd                caricamento e accesso
├─ servizi/                   salvataggi/, impostazioni/, lingua/, audio/, online/, statistiche/, piattaforma/
├─ grafica/                   pittore/, schermo/, campo/, tribune/, bordocampo/, omini/, stacchi/, esultanze/, replay/, effetti/, festa/
├─ interfaccia/
│   ├─ tema/  componenti/  hud/
│   ├─ schermate/             una cartella per schermata: scena .tscn + script
│   └─ finestre/              una cartella per finestra
├─ app/                       Avvio, Navigazione, Layout, sessioni, ciclo principale (main.tscn)
├─ assets/                    font/ (con licenze), audio/ (generati + manifest), immagini/ (ritratti, icone dell'app)
├─ tests/                     esegui.gd, unita/, parita/, integrazione/, statistici/, interfaccia/, salvataggi/ (fixture), riferimenti/
├─ tools/                     strumenti Node (con .gdignore): test.js, controlli.js, overlap.js, pr.js, hooks/, dati/, parita/, audio/
├─ docs/                      documentazione Godot (sezione 17) (con .gdignore)
├─ .github/workflows/  .github/pull_request_template.md
├─ .claude/  .githooks/
└─ legacy-pwa/                la PWA intera e autonoma (con .gdignore)
```

Motivi: cartelle per **area**, non per tipo di file: chi cambia i lanci sa che è in `motore/lanci*.gd` e i loro test in
`tests/*/lanci*`; scene e script di una schermata stanno insieme. I file `.gdignore` impediscono a Godot di importare `legacy-pwa/`,
`tools/` e `docs/` (altrimenti l'editor proverebbe a importare migliaia di file). Le cartelle `addons/` e `scenes/`/`scripts/` separate
non servono: nessun componente esterno previsto.

Convenzioni: cartelle e file in `snake_case` italiano; classi `PascalCase` (`class_name` solo per ciò che serve da fuori);
funzioni e variabili `snake_case`; costanti di taratura con **lo stesso nome della PWA** (`K_DEF`, `PULL_EDGE`, `DBL_PEN`) per
ritrovarle nei documenti; un file per sistema, di norma sotto le 600 righe. Ogni funzione portata ha in testa
`## PWA: nomeFunzione (file.js)`. I file Godot 4.4+ `.uid` si salvano in Git; `.godot/` no.

---

## 5. Suddivisione del codice: dove va ogni parte della PWA

| PWA | Godot | Area |
|---|---|---|
| `10-sim/01-nucleo.js` | `motore/stato_partita.gd`, `motore/giocatore_sim.gd`, `motore/ganci_partita.gd`, `motore/campo.gd` (costanti), `nucleo/rng.gd` | Motore |
| `10-sim/02, 11, 11b, 11c, 20, 22, 23, 26, 28` | `motore/formule/` (overall, tratti, progressione, specializzazioni, intesa, sorprese, statistiche_da_overall, aspetti, pavimento) | Motore |
| `10-sim/03, 03b, 03c` | `motore/movimento.gd`, `motore/playbook.gd`, `motore/schemi/*.gd` (uno per schema) | Motore |
| `10-sim/04, 04b, 05` | `motore/ia_attacco.gd`, `motore/ia_coordinazione.gd`, `motore/ia_difesa.gd` | Motore |
| `10-sim/06` | `motore/regole_allenamento.gd` | Motore |
| `10-sim/07, 07b, 07c, 07d` | `motore/lanci.gd`, `motore/intercetti.gd`, `motore/gittata.gd`, `motore/serie_atletica.gd` | Motore |
| `10-sim/08` | `motore/prese_duelli.gd`, `motore/tuffi.gd` | Motore |
| `10-sim/09, 10` | `motore/ia_lanciatore.gd`, `motore/pull.gd`, `motore/flusso_punto.gd`, `motore/match_sim.gd` | Motore |
| `10-sim/12` | `motore/formule/generazione_rose.gd`, `potenza.gd`, `infortuni_forma.gd`, `allenamenti.gd` | Motore |
| `10-sim/13, 17, 18, 21, 24` | `motore/partite_simulate.gd`, `durata.gd`, `timeout.gd`, `due_linee.gd`, `poser.gd` | Motore |
| `10-sim/14` | `motore/diagnostica/suite_motore.gd` | Motore / Test |
| `10-sim/15` | `motore/vento_meteo.gd` | Motore |
| `10-sim/16, 19, 25` | `dominio/ultimate_team/pacchetti.gd`, `classifica_online.gd`, `equipaggiamento.gd` | Carriera e modalità |
| `10-sim/27` | `motore/superpoteri.gd` (+ `motore/schemi`) | Motore |
| `20-ui/01, 05-rotazione` | `grafica/schermo/schermo_pixel.gd`, `app/layout.gd` | Grafica |
| `20-ui/02, 02b, 02c, 22, 24b, 25, 25b` | `grafica/pittore/`, `grafica/campo/`, `grafica/omini/puppet.gd`, `grafica/omini/disco.gd` | Grafica |
| `20-ui/02a, 30-carriera/10b, 10c` | `grafica/stemmi.gd`, `grafica/ritratti.gd` (+ dati JSON e PNG) | Grafica / Dati |
| `20-ui/03, 26` | `grafica/stacchi/` | Grafica |
| `20-ui/04, 27-hud` | `interfaccia/hud/` | Interfaccia |
| `20-ui/05, 06, 07` | `app/input/` (tocco, mira, tastiera, controller), `interfaccia/schermate/impostazioni/`, `posedit/` | Interfaccia |
| `20-ui/08, 09, 10, 13, 16, 21` | `interfaccia/hud/` + `interfaccia/finestre/` (schemi, fine partita, pull a tempo, vento, momenti, conta, avviso adattamento) | Interfaccia |
| `20-ui/11, 35-usa/06, 37-leghe/05` | `dominio/diagnostica/` (test della carriera nel gioco) | Carriera |
| `20-ui/12, 13, 27, 28, 33-stadio-oro` | `grafica/replay/`, `grafica/esultanze/`, `grafica/titolo/`, `grafica/stadio_oro/` | Grafica |
| `20-ui/14, 19, 30, 31, 32` | `servizi/lingua/` (Testi, Traduzione, Femminile, Moneta) + `dati/lingue/` | Interfaccia / Dati |
| `20-ui/15, 17, 18, 23, 24` | `grafica/bordocampo/`, `grafica/tribune/`, `grafica/cartelloni/` | Grafica |
| `20-ui/20` | `grafica/superpoteri/` + `interfaccia/hud/pulsanti_eroi` | Grafica |
| `20-ui/29` | Rimosso in Godot il 13/12/2026 | D-07 in [Differenze note](DIFFERENZE-NOTE.md) |
| `30-carriera/*` | `dominio/carriera/*` (un file per file JS, stessi argomenti) | Carriera |
| `30-carriera/00-*`, `02-roster-2026` | `dati/json/italia/`, `dati/json/overall/` | Dati |
| `34-torneo16`, `36-europa` | `dominio/campionati/torneo16/`, `dominio/campionati/eucf/` | Carriera |
| `35-usa/*` | `dominio/campionati/usa/` + `dati/json/usa/` | Carriera / Dati |
| `37-leghe/*`, `38-ovr` | `dominio/campionati/europa/`, `women/` + `dati/json/europa/` | Carriera / Dati |
| `40-modalita/01, 05, 06, 07, 08` | `dominio/ultimate_team/` + `interfaccia/schermate/ut_*` | Carriera e modalità |
| `40-modalita/02, 03` | `dominio/allenamento/`, `dominio/torneo/` | Carriera e modalità |
| `40-modalita/04` | `servizi/online/` (rete) + `dominio/ultimate_team/online.gd` (regole) | Online |
| `50-schermate/*` | `interfaccia/schermate/*`, `interfaccia/finestre/*` | Interfaccia |
| `90-avvio/01` | `app/ciclo_principale.gd` | App |
| `90-avvio/00, 02` | `servizi/audio/` + `tools/audio/` | Grafica e audio |
| `06-salvataggi.js` | `servizi/salvataggi/` (nuovo sistema) | Infrastruttura |
| `20-html/07-guida.html`, `50-schermate/14, 20` | `dati/json/testi/guida.json`, `tutorial.json`, `primi_passi.json` (BBCode) + scene | Interfaccia / Dati |

`docs/MAPPA-PORTING.md` (generata da `tools/mappa.js` nuovo) elenca **ogni funzione JS** con il file e la funzione Godot che la sostituisce
e lo stato. Serve a trovare in un attimo «dove è finito `planThrow`» e a controllare che nulla venga dimenticato.

---

## 6. Strategia di migrazione delle meccaniche

### 6.1 Ordine
Dal basso verso l'alto, così ogni pezzo si verifica appena portato:
1. `nucleo/` (Rng, hash, compatibilità JS) → 2. formule pure (Overall, tratti, potenza, generazione delle rose, progressione) →
3. esportazione dei dati → 4. motore della partita → 5. partite simulate e suite del motore → 6. grafica e input della partita →
7. interfaccia e modalità senza carriera → 8. carriera Italia → 9. altri campionati → 10. Ultimate Team e online.

### 6.2 Metodo per ogni modulo
1. Leggere il modulo JS, la sezione di `CONTRATTI.md` e le voci di `ARCHITETTURA.md`.
2. Creare il file Godot con l'intestazione «Origine PWA» e portare **funzione per funzione**, stessi nomi in snake_case, stesse
   costanti, stesso ordine dei calcoli e delle estrazioni casuali (Appendice A).
3. Generare dalla PWA i vettori di riferimento della funzione (`tools/parita/genera.js`) e scrivere il test di parità.
4. Aggiornare `MAPPA-PORTING.md` e la riga della matrice.
5. Mai «migliorare» durante il porting: un difetto trovato si annota in `docs/DIFFERENZE-NOTE.md` e si corregge dopo, con una PR a parte.

### 6.3 Livelli di parità

| Livello | Cosa si confronta | Dove si usa |
|---|---|---|
| P0 identico | uscite esatte con gli stessi ingressi e lo stesso seme | Overall, potenza, stipendi, prezzi, generazione delle rose, pacchetti, Elo, calendari, classifiche |
| P1 numerico | uscite in virgola mobile entro 1e-9 relativo | traiettorie, gittata, precisione, `estimateThrow` |
| P2 traccia breve | da un'istantanea, N fotogrammi (60-300) con lo stesso seme: posizioni, possesso, eventi | movimento, IA, lanci, prese |
| P3 statistico | molte partite con semi diversi: punteggi, completamenti, turnover, huck, blocchi, tuffi, durata; le bande attese della suite attuale più un confronto delle distribuzioni JS/Godot | equilibrio complessivo |
| P4 visivo | stessa scena disegnata dalla PWA (Playwright) e da Godot: pixel uguali per gli strati fermi, differenza minima per quelli mobili | campo, tribune, omini, HUD |
| P5 manuale | lista di prove sui dispositivi (sensazione dei controlli, tempi, suoni) | controlli e ritmo |

Perché non basta una partita intera identica: JavaScript e Godot possono differire nell'ultima cifra di `sin`, `exp`, `log` e la partita
è un sistema caotico: dopo migliaia di fotogrammi due motori corretti divergono. Per questo P2 su finestre brevi e P3 sull'insieme.

### 6.4 Controlli
- Il port dei gesti lavora in «pixel logici» come la PWA (pixel CSS): posizione del tocco ÷ scala dello schermo. Così restano uguali
  tutte le soglie (`SL_DEAD`, `slFull`, `HAM_WIN`, sensibilità `SL_SENS`).
- Multi-tocco con `InputEventScreenTouch/Drag.index` (l'equivalente di `pointerId`), cattura del tocco per pulsante come
  `setPointerCapture`. Su computer: tocco emulato dal mouse solo in sviluppo.
- Tastiera e controller: mappa degli input di Godot con le stesse azioni di `07-tastiera-controller.js`.
- Prova P5 obbligatoria sui telefoni prima di chiudere la tappa M5.

### 6.5 Registrazione degli input (novità solo interna, per i test)
Il motore è deterministico dato seme e comandi: Godot registra i comandi al motore con il numero di fotogramma. Una partita
registrata diventa un test di regressione (stesso risultato dopo ogni modifica). Non cambia nulla per il giocatore.

---

## 7. Conservazione della PWA

1. **Spostamento** con `git mv` (cronologia conservata) di tutto ciò che è PWA in `legacy-pwa/`: `src/`, `tools/`, `docs/`,
   `package.json`, `CLAUDE.md`, `README.md`, `.claude/` (copia d'archivio), `.githooks/` (copia d'archivio), `.gitattributes` (regole
   riportate anche alla radice con i nuovi percorsi). `LICENSE` resta alla radice (vale per tutto) con una copia in `legacy-pwa/`.
2. `legacy-pwa/` resta **autonoma**: `cd legacy-pwa && npm install && npm test` funziona come oggi (gli strumenti usano percorsi
   relativi a sé stessi). Tre strumenti leggono Git con percorsi dalla radice e vanno adattati al prefisso `legacy-pwa/`:
   `overlap.js`, `test-bilanci.js --se-serve`, `session-start.js` (quest'ultimo diventa quello nuovo alla radice).
3. `legacy-pwa/LEGGIMI-ARCHIVIO.md` (nuovo): cos'è, come si prova, che lo sviluppo continua in Godot. `CLAUDE.md` e `README.md` originali
   restano intatti.
4. **GitHub Pages**: nuovo `pwa-pages.yml` costruisce da `legacy-pwa/` con `UF_PAGES=1` e pubblica allo stesso indirizzo
   (<https://pelandro.github.io/pixel-ultimate/>), con le stesse garanzie di oggi (solo dopo verifica verde, solo l'ultimo commit
   di `main`, una pubblicazione alla volta).
5. I test PWA partono solo quando cambia `legacy-pwa/**` (o uno strumento che la usa, come il generatore dei riferimenti).
6. Le decisioni prese finora restano consultabili in `legacy-pwa/docs/` (CHANGELOG, CONTRATTI, ARCHITETTURA, revisioni degli Overall).
7. **Congelamento** (decisione D1): dal tag `pwa-riferimento-<data>` la PWA riceve solo correzioni; ognuna aggiorna la matrice
   («differenza da riportare in Godot») e, se tocca il motore, rigenera i riferimenti di parità.

---

## 8. Dati e roster

### 8.1 Esportazione
`tools/dati/esporta-dati-pwa.js` (Node): costruisce la PWA da `legacy-pwa/`, esegue i file di dati e le funzioni che li preparano in un
contesto `vm` e scrive JSON in `dati/json/` con un `manifest.json` (versione dei dati `DATI_V`, commit della PWA di origine, numero di
voci per tabella). Fallisce se una tabella attesa manca o è vuota. Uscita deterministica (stesso ingresso → stessi byte).

| Origine | Destinazione |
|---|---|
| `30-carriera/02-roster-2026.js` (`REAL_ALL`), `00-eta-verificate.js` | `dati/json/italia/` |
| `00-dati-ovr-2026.js`, `00-ovr-2026.js` (`OVR_OUT`, `OVR_FORCE`, `OVR_ADD`, `OVR_PART`, `OVR_POW`, `OVR_SHIFT`...), `00-ovr-eventi.js` | `dati/json/overall/` |
| `35-usa/00-*.js`, `07-dati-rose.js`, `02-roster-women.js` | `dati/json/usa/` |
| `37-leghe/00-*.js`, `08-rose-belgio.js`, `09-rose-germania.js` | `dati/json/europa/` |
| `20-ui/02a-stemmi-dati.js` (`CLUB_ART`) | `dati/json/stemmi.json` (con attribuzioni) |
| `30-carriera/10b-avatar-dati.js` | `assets/immagini/ritratti.png` + `dati/json/ritratti.json` (nomi, maglie) |
| `20-ui/31-lingua-*.js`, `32-lingua-*-blocchi.js` | `dati/lingue/{en,de,fr}.json` (frasi, modelli, paragrafi) |
| `TUT`, `PP_STEPS`, `TIPS`, `20-html/07-guida.html` | `dati/json/testi/` con l'HTML convertito in BBCode |
| `NAME_POOL`, `LOOKS`, sponsor `SP_NAMES`/`SP_BRAND`/`SP_LOCAL` | `dati/json/generazione/` |

### 8.2 Regola su cosa è dato e cosa è codice
- **Dati generati o raccolti** (rose, Overall, età, stemmi, ritratti, traduzioni, testi lunghi) → JSON, mai ritoccati a mano.
- **Regole scritte a mano** (formati dei campionati `LN_DEF`, Conference `US_CONF`, costanti di bilanciamento, tabelle degli schemi) →
  costanti GDScript accanto al codice che le usa: si rivedono con il codice.

### 8.3 Verifiche
- Conteggi attesi (848 ritratti, 46 squadre italiane, 48 club USA per divisione...), unicità delle chiavi, campi obbligatori.
- **Parità P0 delle rose**: per ogni club di ogni campionato la rosa generata da Godot con lo stesso seme è identica a quella della PWA
  (nomi, ruoli, età, 12 statistiche, tratti, potenziale). È il controllo più forte che i dati e le formule siano passati bene.
- Dei giocatori reali entrano solo nome, ruolo, età e Overall (regola attuale, ricontrollata dal test).

### 8.4 Dopo la migrazione
I JSON diventano la fonte. `usa-women-2026.py`, `avatar-da-zip.py` e la procedura degli Overall (`test-ovr.js --calcola`) vengono
riscritti per leggere e scrivere i JSON (tappa M9). Caricamento: i dati di base all'avvio, quelli di ogni campionato quando servono
(misurare il tempo di avvio sui telefoni; se serve, conversione in risorse binarie all'esportazione).

---

## 9. Salvataggi (sistema nativo Godot)

Nessuna importazione dai salvataggi della PWA (regola 7). La PWA tiene il suo sistema in `legacy-pwa/`.

### 9.1 File

| Contenuto | File in `user://` | Chiave PWA equivalente |
|---|---|---|
| Carriera, slot N | `salvataggi/carriera_N.json` | `ultimate-carriera-N` |
| Indice degli slot | `salvataggi/indice.json` | `ultimate-frisbee` |
| Ultimate Team: computer, Real player, Superpoteri | `salvataggi/ut_computer.json`, `ut_real.json`, `ut_eroi.json` | `ultimate-ut`, `-ut-real`, `-ut-eroi` |
| Torneo personalizzato | `salvataggi/torneo.json` | `ultimate-torneo` |
| Impostazioni (comandi, audio, effetti, scene, vento, difesa, suggerimenti, lingua, vista della rosa, statistiche anonime...) | `impostazioni.json` | `ultimate-settings` e altre 10 chiavi |
| Progressi del dispositivo (tutorial, Primi passi, scuola, riconoscimenti, premi, squadra del cuore, fumetti) | `progressi.json` | `ultimate-tutorial`, `-primi`, `-scuola`, `-riconoscimenti`, `-premi`, `-cuore` |
| Profili online e coda | `online/profilo_ut.json`, `profilo_eroi.json`, `coda.json`, `obiettivi.json`, `statistiche.json` | `ultimate-ut-online`, ... |

### 9.2 Formato e sicurezza
- Involucro: `{"formato":"pixel-ultimate","tipo":"carriera","v":1,"dati_v":..,"app":"1.0.0","build":"..","salvato":<ms>,"sha256":"..","contenuto":{...}}`.
- **Scrittura atomica**: scrive `nome.tmp`, chiude, verifica rileggendo l'impronta, poi rinomina sopra il file (sullo stesso
  filesystem la rinomina è atomica su Android e iOS). Prima della rinomina il file vecchio diventa `.bak1` (rotazione `.bak1`→`.bak2`→`.bak3`).
  In più, a ogni inizio stagione, una copia `carriera_N.stagione-K.json` (si tengono le ultime 2).
- **Integrità**: SHA-256 del contenuto. In lettura: impronta errata o JSON rotto → si prova `.bak1`, `.bak2`, `.bak3`; se si recupera,
  avviso chiaro e possibilità di scegliere la copia; mai una cancellazione automatica.
- **Quando si salva**: dove la PWA chiama `persist()`, con un breve accorpamento (scritture ravvicinate → una sola) e scrittura forzata
  alla sospensione dell'app, alla chiusura e prima di ogni partita. Scrittura su un thread di lavoro per non fermare l'interfaccia.
- JSON e non risorse Godot: leggibile, confrontabile, e un file `.tres` modificato potrebbe eseguire codice al caricamento.
- Numeri: i campi interi si riportano a `int` dopo la lettura (il parser JSON di Godot restituisce numeri in virgola mobile).

### 9.3 Versioni e migrazioni
- `SALVATAGGIO_V` per tipo di file; catena `migra_da_1_a_2(d) -> d` pura e testata. Un campo nuovo con il suo valore predefinito
  non richiede una nuova versione (come oggi `careerInit()`), un cambio incompatibile sì.
- **File campione**: `tests/salvataggi/fixture/v<N>/` contiene salvataggi reali di ogni versione (carriera Italia, USA, lega europea,
  Women, UT, con partita sospesa). Il test carica tutti i campioni di tutte le versioni con la versione corrente. Il controllo statico
  fallisce se `SALVATAGGIO_V` sale senza i campioni della versione precedente.
- Contratto (come oggi): un campo nuovo di un giocatore va in `a_dizionario()`/`da_dizionario()` con il predefinito; un campo di
  `StatoPartita` da conservare nella sospensione va in `istantanea_sospensione()`/`riprendi()`.

### 9.4 Prove
Scrittura interrotta (file `.tmp` lasciato a metà) → si legge l'ultimo buono; file troncato, impronta sbagliata, JSON non valido,
versione futura (rifiuto con messaggio, nessuna sovrascrittura), migrazione di ogni campione, salvataggio e ricarica a metà partita.

---

## 10. Firebase online

### 10.1 Compatibilità
Stesso progetto (`ultimate-frisbee-e640e`), stesso database, **stessi percorsi e formati** (`ut/players`, `ut/teams`, `ut/seasons`,
`ut/meta`, `ut/ctl`, `ut/admins`, `ut/gifts`, `ut/stats`, `uh/...`), stesse regole (`docs/firebase-rules.json` non cambia). La PWA e
l'app giocano nella stessa classifica. Indirizzo del database e chiave API restano nel codice (sono pubblici per natura; protegge
il database con le regole); mai account di servizio o la frase dell'amministratore.

### 10.2 Componenti
| Classe | Compito |
|---|---|
| `servizi/online/http.gd` | richieste HTTPS asincrone con `HTTPRequest`: tempo massimo (10 s), nuovi tentativi con attesa crescente (1-2-4 s, solo richieste ripetibili), risposta non JSON o malformata = errore pulito |
| `servizi/online/accesso.gd` | accesso anonimo (`accounts:signUp`), rinnovo (`securetoken`) prima della scadenza o dopo un 401, token in memoria e rinnovo salvato nel profilo |
| `servizi/online/database.gd` | GET/PUT/PATCH su `<percorso>.json?auth=` come `uoDb` |
| `servizi/online/coda.gd` | risultati non inviati salvati su file e inviati alla prima occasione, nell'ordine, senza doppioni |
| `servizi/online/connessione.gd` | stato in linea / non in linea, nuovo tentativo al ritorno della rete e quando l'app torna in primo piano |
| `servizi/online/ut_online.gd` | port dei flussi di `04-ut-online.js` (sincronizzazione, avversario, invio, stagioni, traguardi, premi, amministratore) |
| `servizi/statistiche/` | contatori anonimi senza accesso, avviso al primo avvio, spegnimento, niente invii durante i test |
| `dominio/ultimate_team/online.gd` | regole pure già nel motore della PWA (`utoDelta`, `utoPickOpp`, `utoPack/utoUnpack` con ripulitura, `utoSeason*`, `utoCoins`, `utoMiles`, divisioni) |

### 10.3 Comportamento senza rete
Tutto il resto del gioco funziona. Real player e Superpoteri mostrano il messaggio di oggi; i risultati restano in coda.

### 10.4 Da controllare prima dell'uscita (proprietario)
- La chiave API web non deve essere limitata ai siti (referrer), altrimenti le richieste dell'app vengono rifiutate. In alternativa
  chiavi separate per Android e iOS limitate all'app (con le intestazioni `X-Android-Package`/`X-Android-Cert` e
  `X-Ios-Bundle-Identifier`, che le richieste REST devono mandare a mano). Decisione D6.
- Per i negozi (non richiesto ora): dichiarazioni sulla raccolta dati (identificativo anonimo, statistiche) e file di privacy di iOS.

---

## 11. Organizzazione per tre sviluppatori

### 11.1 Aree (non rigide)

| Area | Cartelle | Esempi di lavoro |
|---|---|---|
| A. Motore e simulazione | `nucleo/`, `motore/` | lanci, IA, schemi, bilanciamento della partita |
| B. Grafica e interfaccia | `grafica/`, `interfaccia/`, `assets/` | campo, omini, schermate, tema |
| C. Carriera e modalità | `dominio/` | campionati, economia, mercato, Ultimate Team |
| D. Dati e roster | `dati/`, `tools/dati/` | rose, Overall, stemmi, ritratti, traduzioni |
| E. Servizi online | `servizi/online/`, `servizi/statistiche/` | Real player, classifiche, coda |
| F. Infrastruttura e test | `app/`, `servizi/` (altri), `tests/`, `tools/`, `.github/` | salvataggi, CI, build mobili |

Proposta iniziale: uno sviluppatore su A+F, uno su B, uno su C+D+E (la decide il proprietario). `docs/COLLABORAZIONE.md` riporta la tabella;
`/stato` mostra chi sta toccando quale area.

### 11.2 Regole per ridurre i conflitti
- Codice nuovo in file nuovi; file sotto le 600 righe; scene piccole con la logica negli script.
- `project.godot` (autoload, input, impostazioni) e `export_presets.cfg` sono **contratti**: una modifica si annuncia e
  `npm run confronto` la segnala.
- Le scene `.tscn` si modificano preferibilmente dall'editor e una alla volta; un conflitto in una scena si risolve riaprendo
  entrambe le versioni, non unendo il testo alla cieca.
- `docs/CHANGELOG.md` con `merge=union` come oggi.

---

## 12. Sistema GitHub

### 12.1 Cosa resta uguale
Rami `agg/<nome>` da `main`, `main` solo con PR, controllo obbligatorio **`verifica`** (lo stesso nome: il ruleset non va toccato),
unione automatica, «Aggiorna rami» (cerca le esecuzioni chiamate «Verifica»: il nome del workflow resta quello), niente force push,
niente `--admin`, unione ragionata delle modifiche (le regole di `CLAUDE.md` restano).

### 12.2 Cosa cambia
- `tools/overlap.js` riscritto per GDScript e scene: simboli `func`, `class_name`, `const`, `signal`, `var` di classe, nodi delle scene,
  autoload e azioni di `project.godot`; elenco dei contratti Godot (`SALVATAGGIO_V`, `StatoCarriera`, `GiocatoreSim`, `GanciPartita`,
  `KEYS`, `ROLE_W`, elenco delle schermate, `project.godot`, formati JSON dei dati, percorsi Firebase).
- `tools/hooks/guard-git.js` e `session-start.js` alla radice, con le stesse regole; `pre-push` lancia `tools/controlli.js` (Godot) e,
  se cambia `legacy-pwa/`, anche `legacy-pwa/tools/check.js`.
- `tools/pr.js` resta uguale (funziona anche nelle sessioni cloud).
- Nuovo modello di PR `.github/pull_request_template.md`: cosa cambia, area, contratti toccati, test eseguiti (livello), righe della
  matrice, salvataggi (versione cambiata?), anteprima visiva per le modifiche grafiche.
- Comandi Claude aggiornati: `/inizia`, `/sincronizza`, `/consegna` (con il livello di test giusto), `/integra`, `/stato`; nuovo
  `/parita <area>` (rigenera e confronta i riferimenti).

### 12.3 Ramo della migrazione
Proposta (decisione D2): un ramo d'integrazione `migrazione/godot` da `main`; ogni tappa entra lì con PR `agg/godot-*` verificate dalla
CI; `main` viene unito periodicamente dentro `migrazione/godot` (Git riconosce i file spostati e porta le correzioni della PWA in
`legacy-pwa/`). La PR finale `migrazione/godot → main` si unisce solo con l'autorizzazione del proprietario. Fino ad allora la pagina
della PWA continua a essere pubblicata da `main` come oggi. Consigliato (al proprietario) un ruleset anche per `migrazione/**`.

Nota su questa sessione cloud: può caricare solo sul ramo `claude/upbeat-allen-afuydj`, salvo autorizzazione esplicita per altri rami.

---

## 13. Sistema dei test

### 13.1 Strumenti
- **Esecutore interno** `tests/esegui.gd` (circa 300 righe): `godot --headless --path . --script res://tests/esegui.gd -- --livello=rapido|pr|completo [--area=motore]`.
  Raccoglie i controlli come la suite attuale («[OK] nome: valore (nota)»), scrive un rapporto JUnit per GitHub, esce con 1 se qualcosa
  fallisce, stampa **cosa è stato eseguito e cosa saltato, con il motivo**. Scelto al posto di GUT o GdUnit4 perché la suite da portare è
  fatta di controlli con bande attese (non asserzioni xUnit) e per non dipendere dalla compatibilità di un componente esterno a ogni
  versione di Godot.
- **Orchestratore** `tools/test.js` (Node, come oggi): `npm test`, `npm run test:rapido`; sceglie le aree dai file cambiati
  (`tests/aree.json`: percorso → gruppi di test).
- **Controlli statici** `tools/controlli.js`: segni di conflitto, a capo finale, regole di dipendenza tra livelli, `print` dimenticati,
  validità dei JSON, chiavi di traduzione orfane, versioni dei salvataggi con campioni, nomi doppi di `class_name`, impostazioni di
  `project.godot` (autoload attesi). Più `godot --headless --import` (riferimenti rotti e risorse mancanti) e il caricamento di tutti gli
  script (errori di sintassi e di tipo).
- **Riferimenti dalla PWA** `tools/parita/genera.js`: esegue il motore e il dominio della PWA in Node con semi fissi e scrive
  `tests/riferimenti/*.json` (con il commit della PWA). Con la PWA congelata cambiano solo per correzioni registrate.

### 13.2 Livelli

| Livello | Quando | Contenuto | Durata obiettivo |
|---|---|---|---|
| 1 Rapido | durante lo sviluppo, `pre-push` | statici, import, script, test unitari e di parità **delle aree toccate**, contratti | < 90 s |
| 2 PR | ogni PR (job `verifica`) | livello 1 su tutto + integrazione + parità P0-P2 complete + suite del motore con poche partite + prova di tutte le schermate senza finestra (ogni scena si istanzia, percorsi principali con input simulati) + salvataggi (campioni e guasti) + APK di debug **solo** se cambiano export o progetto | < 10 min |
| 3 Completo | prima di un rilascio, dopo modifiche a motore, IA, fisica, salvataggi, economia, online; ogni notte su `main` | suite statistiche complete (bande P3), punti fissi di economia e crescita (port di `test-bilanci`), confronti visivi P4 (Godot sotto `xvfb` con Compatibility), build Android e iOS, misure di prestazioni | 30-60 min |

### 13.3 Velocità
GDScript sarà più lento del JavaScript con JIT: la suite statistica del motore, che oggi dura 2 minuti in Node, può durare molto di più.
Contromisure: livelli diversi di numero di partite (come oggi `test:rapido` con 3 partite per gruppo e completa con 6), esecuzione in
parallelo su più processi Godot, test statistici pesanti solo al livello 3 o quando si tocca il motore. Nessun test importante si
toglie per andare più veloci; un test saltato è sempre scritto nel rapporto con il motivo.

### 13.4 Regressioni e conflitti logici
- `tests/aree.json` dichiara anche le **dipendenze incrociate** (motore ↔ interfaccia, IA ↔ movimento, lanci ↔ prese, statistiche ↔
  Overall, carriera ↔ economia, salvataggi ↔ progressione, campionati ↔ calendari, UT ↔ pacchetti, online ↔ modalità): toccare un'area
  esegue anche i test di quelle collegate.
- Ogni PR è provata sul risultato dell'unione con `main` (come oggi) e «Aggiorna rami» riprova le PR rimaste indietro.
- Partite registrate (6.5) come regressione del motore.

### 13.5 PWA
`cd legacy-pwa && npm test` resta com'è; il workflow lo esegue solo se cambia `legacy-pwa/**`.

`docs/TEST.md` spiega tutto questo, con i comandi.

---

## 14. Pipeline Android

- **Preset** «Android» in `export_presets.cfg`: nome «Pixel Ultimate», identificativo da `APP_ID_ANDROID` (decisione D3), versione dal
  progetto, `version_code` calcolato in CI (16.1), icone dalle icone attuali (`tools/icone/` convertite in icona adattiva: primo piano
  e sfondo), orientamento orizzontale con sensore, schermo immersivo, permessi: solo `INTERNET` e `VIBRATE`, architetture arm64-v8a e
  armeabi-v7a, SDK minimo e di destinazione quelli predefiniti della versione di Godot fissata (verificati in M2).
- **Build** in CI su `ubuntu-latest`: Java 17 e Android SDK (presenti sull'immagine, con le versioni richieste dalla documentazione di
  Godot fissata), Godot e modelli di esportazione scaricati dalle release ufficiali con verifica dell'impronta, in cache.
  - APK di **prova** (debug firmato con una chiave di debug **fissa** salvata nei secret, così i tester possono aggiornare senza
    disinstallare);
  - APK **release** firmato (`GODOT_ANDROID_KEYSTORE_RELEASE_PATH/USER/PASSWORD` da secret; il keystore si ricostruisce da base64 in
    un file temporaneo e si cancella a fine lavoro);
  - **AAB** solo quando servirà il Play Store (richiede la build Gradle e il modello installato con l'opzione da riga di comando della
    versione fissata).
  - Controllo con `apksigner verify`, artefatti conservati 30 giorni.
- **Valori del proprietario**: identificativo dell'app, keystore di release (creato una volta, con copia di sicurezza fuori da GitHub:
  se si perde non si possono più aggiornare le installazioni), password. `docs/BUILD-ANDROID.md` spiega come crearlo
  (`keytool`), come convertirlo in base64 e dove incollarlo.

## 15. Pipeline iOS

- Richiede macOS e Xcode: si usa il runner macOS di GitHub (gratuito sui repository pubblici), con versione di Xcode fissata
  (`xcode-select`), quella richiesta dalla versione di Godot.
- **Preset** «iOS»: identificativo da `APP_BUNDLE_ID_IOS`, `APPLE_TEAM_ID`, versione e build number, icone, orientamento orizzontale
  (sinistra e destra), indicatore Home nascosto, schermo intero, file di privacy.
- **Senza certificati** (sempre possibile): esportazione del progetto Xcode e `xcodebuild build` senza firma → verifica che l'app compila;
  artefatto con il progetto Xcode.
- **Con certificati**: portachiavi temporaneo, importazione del certificato di distribuzione (p12) e del profilo **ad hoc** con gli UDID
  dei tester, `xcodebuild archive` e `-exportArchive` con `ExportOptions.plist` (metodo ad hoc), IPA come artefatto; il portachiavi si
  cancella a fine lavoro.
- Il workflow non finge: se mancano certificato o profilo si ferma dopo la compilazione senza firma e scrive esattamente quali secret
  mancano.
- **Valori del proprietario**: account Apple Developer Program (a pagamento), Team ID, certificato di distribuzione con chiave privata
  (p12 e password), profilo ad hoc, UDID dei dispositivi dei tester. `docs/BUILD-IOS.md` spiega ogni passo e come aggiungere un tester
  (UDID raccolto da Firebase App Distribution → portale Apple → nuovo profilo → nuova build).

## 16. Firebase App Distribution

- Distinto dal Realtime Database ma nello stesso progetto Firebase: si registrano un'app Android e un'app iOS (decisione D5) per avere
  `FIREBASE_ANDROID_APP_ID` e `FIREBASE_IOS_APP_ID`.
- `distribuzione.yml`, **solo a mano** (`workflow_dispatch`) con scelta: Android / iOS / entrambe, tipo (prova o release), note per i
  tester, gruppo. Richiama `android.yml` e `ios.yml` come workflow riutilizzabili, poi carica APK/IPA con `firebase-tools` (versione
  fissata): `firebase appdistribution:distribute <file> --app <id> --groups <gruppo> --release-notes-file <note>`.
- **Accesso**: Workload Identity Federation con `google-github-actions/auth` (nessuna chiave salvata; ruolo «Firebase App Distribution
  Admin» su un account di servizio dedicato). Riserva: chiave JSON di un account di servizio nei secret.
- **Prima verifica**: un passo iniziale controlla tutti i secret e le variabili necessari e, se manca qualcosa, si ferma con l'elenco
  esatto. Nessun «distribuito» scritto senza la risposta positiva di Firebase (il riepilogo del lavoro mostra il link della release).
- Note automatiche: versione, build, commit, ramo, data e le voci di `docs/CHANGELOG.md` dall'ultima distribuzione, più le note scritte a mano.
- Le PR normali producono solo artefatti (nessuna notifica ai tester).

### 16.1 Versionamento (Android e iOS)
| Cosa | Dove | Regola |
|---|---|---|
| Versione del gioco | `project.godot` → `application/config/version` | `MAGGIORE.MINORE.CORREZIONE`, cambiata a mano nelle PR di rilascio |
| Version code Android / build number iOS | calcolato in CI | numero di commit di `main` (`git rev-list --count`): sempre crescente, uguale per le due piattaforme |
| Versione dei salvataggi | `SALVATAGGIO_V` per tipo | sezione 9 |
| Versione dei dati | `DATI_V` in `dati/json/manifest.json` | sale a ogni rigenerazione |
| Identità della build | `build_info.json` generato in CI e incluso nell'export | versione, commit, ramo, data, piattaforma, tipo (debug/prova/release); mostrata sotto il titolo |

---

## 17. Documentazione

| File | Contenuto |
|---|---|
| `README.md` | cos'è, Godot è il progetto principale, installare la versione fissata, aprire, avviare, test, export Android e iOS, App Distribution, collaborazione, dov'è la PWA |
| `CLAUDE.md` | guida principale per Claude: architettura e livelli, regole di codice, moduli, contratti, dipendenze, test per livello, salvataggi, Firebase, Git (rami, PR, unione ragionata), build, tre sviluppatori, anteprime grafiche, cosa non fare senza chiedere |
| `docs/PIANO-MIGRAZIONE-GODOT.md` | questo piano, aggiornato a ogni tappa (stato delle tappe e dei cancelli) |
| `docs/ARCHITETTURA.md` | livelli, cartelle, classi principali, flusso della partita e della carriera |
| `docs/MATRICE-PARITA-FUNZIONALE.md` | una riga per funzionalità: descrizione, file PWA, sistema Godot, verifica (P0-P5), stato (Da analizzare / Da implementare / Implementato / Testato / Verificato con la versione originale) |
| `docs/MAPPA-PORTING.md` | funzione JS → funzione Godot (generata) |
| `docs/GUIDA-PORTING.md` | Appendice A estesa, con esempi |
| `docs/CONTRATTI.md` | contratti per area, riscritti per Godot |
| `docs/COLLABORAZIONE.md` | lavoro a tre, aree, comandi, cosa succede quando si lavora insieme |
| `docs/TEST.md` | livelli, comandi, aree, riferimenti di parità, come aggiungere un test |
| `docs/BUILD-ANDROID.md`, `docs/BUILD-IOS.md` | preset, firma, CI, valori da fornire |
| `docs/FIREBASE-APP-DISTRIBUTION.md` | registrazione delle app, accesso da GitHub, gruppi, UDID, procedura per i tester |
| `docs/FIREBASE-ONLINE.md` | Real player e Superpoteri nell'app (deriva da `ULTIMATE-TEAM-ONLINE.md`), regole, chiave API |
| `docs/SALVATAGGI.md` | file, formato, versioni, migrazioni, campioni, recupero |
| `docs/CONFIGURAZIONE-AMBIENTE.md` | Godot, Node, Android SDK, Java, Xcode; sessioni cloud di Claude |
| `docs/STILE-TESTI.md` | invariato nei contenuti, aggiornato nei percorsi |
| `docs/CHANGELOG.md` | registro delle modifiche dell'app Godot |
| `docs/DIFFERENZE-NOTE.md` | differenze volute o difetti della PWA trovati durante il porting |

---

## 18. Rischi e dipendenze

| # | Rischio | Probabilità / impatto | Contromisura |
|---|---|---|---|
| R1 | La PWA continua a cambiare (8 PR al giorno) | alta / alto | congelamento (D1), registro delle correzioni, riferimenti rigenerati |
| R2 | Prestazioni della grafica in GDScript | media / alto | strati trattenuti, cancello G1 su dispositivi veri, riserva GDExtension |
| R3 | Prestazioni del motore e dei test | media / medio | tipi statici, niente allocazioni per fotogramma, test a livelli, processi in parallelo |
| R4 | Parità numerica e del caso | alta / alto | Appendice A, riferimenti PWA, P0-P3 |
| R5 | Volume dell'interfaccia (25 schermate, 30 finestre, 240 KB di CSS) | alta / alto | tema e componenti prima, schermata per schermata con confronto di immagini |
| R6 | Pipeline del testo (traduzioni a frase intera, femminile, moneta) | media / medio | un solo `Testi.prepara`, stessi dizionari, test su tutte le frasi |
| R7 | iOS: account, certificati, UDID; OpenGL deprecato su Apple | media / alto | pipeline senza firma sempre verde, D4, renderer verificato al cancello G1 |
| R8 | Restrizioni della chiave API Firebase | media / medio | D6, prova reale in M10 |
| R9 | Condivisione della segnalazione sui telefoni | Superato | Funzione rimossa il 13/12/2026 |
| R10 | Licenze: stemmi CC BY-SA, font OFL nell'app distribuita | media / medio | D8 (crediti nell'app) |
| R11 | Conflitti su scene e `project.godot` | media / medio | regole 11.2, `overlap.js` |
| R12 | Aggiornamenti di Godot | bassa / medio | versione fissata in un file, aggiornamento con PR e suite completa |
| R13 | Tempo di avvio e memoria (dati di più MB, foglio dei ritratti) | media / medio | caricamento per campionato, misure in M11 |
| R14 | Audio generato da strumento esterno | bassa / basso | generatore versionato e documentato |
| R15 | Durata complessiva (40-70 mila righe) | alta / alto | tappe piccole verificabili, prima partita giocabile in M5, lavoro in parallelo per aree dopo M4 |

Dipendenze esterne: Godot e modelli di esportazione; Node 22 (strumenti); Playwright/Chromium (solo strumenti di riferimento, audio e PWA);
Java 17 e Android SDK; macOS, Xcode e account Apple; Firebase (database e App Distribution) e Google Cloud (accesso da GitHub).

---

## 19. Fasi di implementazione

Ogni tappa è una o più PR verso `migrazione/godot`, con verifica verde. Colonna «Modello»: chi conviene usare (sezione finale).

| Tappa | Fase del prompt | Contenuto | Fatto quando | Modello |
|---|---|---|---|---|
| **M0** Decisioni | – | risposte D1-D8, tag `pwa-riferimento`, ramo `migrazione/godot` | decisioni scritte nel piano | proprietario |
| **M1** Riorganizzazione | FASE 1 | `git mv` in `legacy-pwa/`, `.gdignore`, workflow separati (`verifica` aggregatore, `pwa-pages`), strumenti alla radice, ganci e comandi adattati, piano copiato in `docs/` | `cd legacy-pwa && npm test` verde; pubblicazione di prova della PWA; `verifica` verde; nessun file perso (confronto dell'elenco dei file prima e dopo) | Sonnet |
| **M2** Scheletro Godot | FASE 2 | `project.godot`, cartelle, autoload vuoti, `esegui.gd`, `controlli.js`, Godot in CI con cache, preset Android/iOS, APK di debug e progetto Xcode non firmato in CI | il progetto si apre e parte (schermata vuota); APK installabile; test vuoti verdi | Sonnet |
| **M3** Fondamenta | FASE 2-3 | `nucleo/` + Appendice A come codice; esportazione dei dati; generatore dei riferimenti; formule pure (Overall, potenza, rose) con P0; `Pittore` + `SchermoPixel` + strati; prova delle prestazioni (campo, tribune, pubblico, omini) | **G1** prestazioni rispettate su Android e iPhone; **G2** rose di tutti i club identiche alla PWA | **Opus** |
| **M4** Motore | FASE 3 | tutto `10-sim/` + `SuiteMotore` | **G3**: parità P1-P2 e bande P3 della suite attuale tutte verdi; motore identico a 30/60/120 FPS | Sonnet (Opus al cancello) |
| **M5** Partita giocabile | FASE 3-4 | grafica completa della partita, input, HUD, scene laterali, replay, esultanze, audio, pausa, intervallo, fine, cambi, timeout; partita veloce completa | P4 sugli strati; prova P5 sui telefoni; prima distribuzione ai tester (se credenziali pronte) | Sonnet |
| **M6** Interfaccia | FASE 4 | tema, componenti, titolo, impostazioni, guida, tutorial, Primi passi, lingue, riconoscimenti, diagnostica | tutte le schermate di questa tappa nella prova di impaginazione a 5 risoluzioni | Sonnet |
| **M7** Modalità senza carriera | FASE 5 | torneo personalizzato, campo di allenamento, torneo a 16 | percorsi completi nei test di interfaccia | Sonnet |
| **M8** Carriera Italia | FASE 5-6 | tutta la carriera italiana + salvataggi nativi completi + punti fissi di bilanciamento portati | carriere simulate con gli stessi punti fissi della PWA; campioni di salvataggio | Sonnet (Opus al controllo) |
| **M9** Campionati | FASE 5 | USA Open e Women, leghe europee, Women, EUCF, Nationals, lega incrociata, mercato dell'IA; generatori dei dati su JSON | test delle carriere USA e leghe (port di `usaSelfTest`, `lnSelfTest`) | Sonnet |
| **M10** Ultimate Team e online | FASE 5-6 | UT completo, Superpoteri, Real player, Firebase, statistiche, premi, amministratore, coda senza rete | prove online reali sul database con un profilo di prova; prove senza rete | Sonnet |
| **M11** Mobile completo | FASE 7-8 | firma Android, iOS completo, App Distribution, versioni, tablet e notch, prestazioni e memoria | build firmate distribuite ai 3 sviluppatori | Sonnet |
| **M12** Consegna | FASE 9 | matrice tutta «Verificato», test completi, confronto finale con la PWA, documenti, PR finale verso `main` | criteri di sezione 20; autorizzazione del proprietario | Opus (revisione) + Sonnet |

Dopo M4 il lavoro si può dividere tra i tre sviluppatori: M5-M6 (area B), M7-M9 (area C/D), M10 (area E), M11 (area F).

---

## 20. Criteri di completamento

Valgono le caselle della sezione 19 del prompt; per ognuna, la prova concreta:

- **Repository**: Godot alla radice; `legacy-pwa/` con tutti i file (elenco confrontato con il tag di riferimento); `cd legacy-pwa && npm test`
  verde; GitHub Pages pubblica la PWA allo stesso indirizzo; workflow separati.
- **Gioco**: si apre nell'editor e sul telefono; ogni riga della matrice in «Verificato con la versione originale» o «Non applicabile»
  con motivo; parità P0-P3 verde; P4 entro le soglie; prova P5 firmata dai tre sviluppatori; dati e conteggi verificati; punti fissi
  di bilanciamento rispettati.
- **Tecnico**: regole di dipendenza rispettate dal controllo statico; salvataggi con guasti simulati e campioni di tutte le versioni;
  online provato davvero e senza rete; documenti della sezione 17 presenti e aggiornati.
- **Collaborazione**: PR protette con `verifica`; «Aggiorna rami» funzionante; `overlap.js` per Godot; una prova di due PR in parallelo che
  toccano la stessa area unite senza perdite.
- **Mobile**: APK di prova e release firmati; progetto iOS compilato in CI; IPA firmata quando ci sono le credenziali; distribuzione
  Firebase riuscita (o, senza credenziali, il workflow si ferma dicendo esattamente cosa manca).
- **Prestazioni**: 60 FPS stabili in partita su un Android di fascia media e un iPhone di riferimento; avvio entro pochi secondi;
  nessuna perdita di memoria in una carriera di 10 stagioni.
- **Test**: tre livelli funzionanti, tempi entro gli obiettivi, nessun test duplicato, rapporto con ciò che è stato saltato e perché.

---

## 21. Decisioni che spettano al proprietario

| # | Decisione | Proposta |
|---|---|---|
| D1 | Congelare le funzionalità della PWA durante la migrazione | **Sì**, dal tag `pwa-riferimento-<data>`: solo correzioni, registrate |
| D2 | Ramo d'integrazione `migrazione/godot` e rami `agg/godot-*` (questa sessione cloud ha bisogno dell'autorizzazione per caricare su rami diversi da `claude/upbeat-allen-afuydj`) | Sì |
| D3 | Identificativi dell'app (Android e iOS) e nome mostrato | nome «Pixel Ultimate»; identificativo da scegliere (es. dominio invertito di vostra proprietà + `.pixelultimate`): non lo invento |
| D4 | Account Apple Developer Program e UDID dei dispositivi iOS | necessario per installare su iPhone fuori da Xcode |
| D5 | Registrare app Android e iOS nel progetto Firebase esistente; gruppo di tester; accesso da GitHub con Workload Identity Federation | Sì, stesso progetto |
| D6 | Chiave API: riusare quella web (senza limiti per sito) o chiavi per piattaforma | riusare quella web all'inizio, chiavi per piattaforma prima di un'uscita pubblica |
| D7 | Condivisione di file dal telefono | Il menu di sistema rimane disponibile per i backup dopo la rimozione della segnalazione. |
| D8 | Schermata «Crediti» nell'app per le licenze di stemmi (CC BY-SA) e font (OFL) | Sì, è un obbligo di licenza quando si distribuisce un'app |

---

## Appendice A. Regole di porting JavaScript → GDScript

Sono le trappole che rompono la parità senza nessun errore visibile.

1. **Divisione**: in GDScript `int / int` è una divisione intera (`3/2 == 1`). Variabili `float` tipizzate e letterali `1.0`.
2. **Arrotondamento**: `Math.round(x)` = `floor(x + 0.5)` (−2,5 → −2); `round()` di Godot arrotonda via dallo zero (−2,5 → −3). Usare `Js.round()`.
3. `x|0` = troncamento verso zero → `int(x)`; `>>>0` → `& 0xFFFFFFFF`; `Math.imul` → `Js.imul()` a 32 bit con segno; `mulberry32` e `hashStr`
   riprodotti con queste funzioni e provati contro sequenze di riferimento.
4. **Resto**: `%` di JS sui decimali = `fmod` (segno del dividendo); non usare `posmod` salvo dove il JS fa `((x%n)+n)%n`.
5. **Verità**: in GDScript array e dizionari vuoti sono falsi, in JS `[]` e `{}` sono veri. `x||0`, `x??y`, `x|0` vanno scritti esplicitamente.
6. **Mancanti**: `undefined` non esiste: `dict.get(k, predefinito)`; aritmetica con `null` dà errore, in JS dà `NaN`.
7. **Ordinamento**: `Array.sort` di JS è stabile, `sort_custom` di Godot no → `Js.sort_stabile(arr, cmp)`; il comparatore JS restituisce
   un numero, quello di Godot un booleano.
8. **Ordine delle chiavi**: gli oggetti JS mettono prima le chiavi numeriche in ordine crescente; i dizionari di Godot seguono
   l'inserimento. Dove l'ordine conta, ordinare come fa JS.
9. **Lambda**: in GDScript le variabili locali catturate sono copiate; un contatore modificato dentro una lambda non cambia fuori.
10. **Caso**: mai `randf()` globale; sempre `rng` passato. Stesso numero e stesso ordine di estrazioni del JS (anche le estrazioni
    «inutili» in un ramo vanno mantenute).
11. **Funzioni matematiche** (CORRETTA in M3 dopo le misure): `Math.hypot` **non** è `sqrt(a*a+b*b)` (diverso nel 37% dei casi): si usa `MathJs.hypot`; anche `sin cos atan2 exp log pow asin acos` di V8 differiscono da quelle di Godot, quindi il motore usa `MathJs`, identica a V8 bit per bit. `Math.max/min` a più argomenti → catene di `maxf/minf`. Dettagli e altre trappole misurate (costanti lunghe, numeri nei JSON): `docs/GUIDA-PORTING.md`.
12. **Testi**: `toFixed(n)` → `Js.to_fixed()`; accenti tolti con `normalize('NFD')` → `Js.senza_accenti()` con tabella; espressioni
    regolari con la classe `RegEx` (verificare la sintassi); `localeCompare` → funzione dedicata dove usata.
13. **Date**: `Date.now()` → millisecondi da `Time.get_unix_time_from_system()`; il mese in ora italiana (`utoSeason`) → `Orologio.mese_italia()`
    con le regole dell'ora legale, provato sui giorni di cambio.
14. **JSON**: Godot legge tutti i numeri come `float`: riconvertire gli interi; prima di scrivere, i campi interi devono essere `int`
    (altrimenti `1000` diventa `1000.0`), importante per Firebase e per i salvataggi.
15. **Copie**: `structuredClone` / `Object.assign({}, x)` → `duplicate(true)` / `duplicate()`; attenzione a cosa la PWA condivide per riferimento.
16. **Asincrono**: `async/await fetch` → `await` sul segnale di `HTTPRequest`.
17. **Prestazioni nel motore**: classi tipizzate al posto di dizionari, nessuna creazione di oggetti per fotogramma, cicli con indici tipizzati.

## Appendice B. Secret e variabili di GitHub

**Variabili** (Settings › Secrets and variables › Actions › Variables; non segrete):
`APP_ID_ANDROID`, `APP_BUNDLE_ID_IOS`, `APPLE_TEAM_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_ANDROID_APP_ID`, `FIREBASE_IOS_APP_ID`,
`FIREBASE_TESTER_GROUP`, `GCP_WORKLOAD_IDENTITY_PROVIDER`, `GCP_SERVICE_ACCOUNT`.

**Secret**:
| Nome | Contenuto |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | keystore di release in base64 |
| `ANDROID_KEYSTORE_PASSWORD` | password (Godot usa una sola password per archivio e chiave: crearlo così) |
| `ANDROID_KEY_ALIAS` | alias della chiave |
| `ANDROID_DEBUG_KEYSTORE_BASE64` | keystore di debug fisso per le build di prova |
| `IOS_CERTIFICATE_P12_BASE64`, `IOS_CERTIFICATE_PASSWORD` | certificato di distribuzione con chiave privata |
| `IOS_PROVISIONING_PROFILE_BASE64` | profilo ad hoc |
| `FIREBASE_SERVICE_ACCOUNT_JSON` | solo se non si usa Workload Identity Federation |

Nessuno di questi valori entra nel repository (pubblico). `.godot/` (dove l'editor salva le credenziali di esportazione locali) resta fuori da Git.

## Appendice C. Fonti consultate

- Versioni di Godot: <https://godotengine.org/releases/4.7/>, <https://gamedev.net/news/5172-godot-engine-472-stable-released/>,
  <https://www.linuxcompatible.org/story/godot-48-beta-4-released-as-likely-final-beta-before-stable-launch/>,
  <https://docs.godotengine.org/en/latest/about/release_policy.html>
- Export: <https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html>,
  <https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_ios.html>, <https://github.com/godotengine/godot/issues/109551>
- App Distribution: <https://firebase.google.com/docs/app-distribution/best-practices-distributing-android-apps-to-qa-testers-with-ci-cd>,
  <https://firebase.google.com/docs/app-distribution/authenticate-service-account?platform=ios>,
  <https://firebase.google.com/docs/app-distribution/register-additional-devices>, <https://github.com/google-github-actions/auth>
- Test in Godot (valutati e non scelti): <https://github.com/MikeSchulze/gdUnit4-action>, <https://mikeschulze.github.io/gdUnit4/faq/ci>
- Repository: `CLAUDE.md`, `README.md`, `docs/ARCHITETTURA.md`, `docs/CONTRATTI.md`, `docs/COLLABORAZIONE.md`, `docs/STILE-TESTI.md`,
  `docs/ULTIMATE-TEAM-ONLINE.md`, `docs/firebase-rules.json`, `package.json`, `src/`, `tools/`, `.github/workflows/`, `.claude/`, `.githooks/`.

Da riverificare all'inizio di M2 sulle pagine ufficiali: ultima versione 4.7.x, SDK Android e versione di Xcode richiesti, opzione da riga
di comando per installare il modello Gradle, supporto del file di credenziali di Workload Identity Federation da parte di `firebase-tools`.
