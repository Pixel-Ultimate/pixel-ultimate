# Contratti del progetto

I contratti sono i punti in cui due modifiche indipendenti possono rompersi a vicenda **senza alcun conflitto Git**.
Prima di cambiare un'area leggi la sua sezione; quando integri (`/sincronizza`, `/integra`) rileggi quelle delle aree toccate da entrambi: `npm run confronto` (`tools/overlap.js`) le segnala.

**Stato**: le regole sono quelle decise nel piano (`docs/PIANO-MIGRAZIONE-GODOT.md`); valgono dal giorno in cui nasce il codice che riguardano (tappa M2 e seguenti). I contratti della PWA, finché si porta da lì, sono in `legacy-pwa/docs/CONTRATTI.md`.

Indice: [Repository e CI](#repository-e-ci) · [Motore e stato](#motore-e-stato) · [Parità](#parità) · [Dati](#dati) · [Salvataggi](#salvataggi) · [Online](#online) · [Interfaccia](#interfaccia) · [Build e segreti](#build-e-segreti)

## Repository e CI

- Il controllo obbligatorio di `main` si chiama **`verifica`** (lavoro in `.github/workflows/verifica.yml`, workflow «Verifica»). Nome e identificativo non si cambiano: li cercano il ruleset di GitHub, `aggiorna-rami.yml` e `tools/pr.js`. `tools/controlli-radice.js` lo controlla.
- La pubblicazione della PWA è in `pwa-pages.yml` e parte da una «Verifica» verde su `main`. Il progetto Godot ha build e distribuzione indipendenti. I workflow non devono interferire tra loro.
- I workflow stanno solo in `.github/workflows/` (GitHub non esegue quelli dentro `legacy-pwa/`).
- `legacy-pwa/` è intera e autonoma: niente file cancellati o rinominati; `cd legacy-pwa && npm test` deve restare verde. Un file nuovo alla radice non deve dipendere da percorsi interni della PWA, salvo gli strumenti di parità e di esportazione dei dati.
- `.gdignore` presente in `legacy-pwa/`, `tools/`, `docs/`.

## Motore e stato

- Il motore (`nucleo/`, `motore/`, `dominio/`) non usa `Node`, `SceneTree`, `Input`, `OS`, `FileAccess`, `Time`, autoload: così gira da riga di comando. Parla con l'esterno solo con `GanciPartita`.
- Un campo nuovo di `StatoPartita` si azzera in ogni avvio partita (partita veloce, carriera, Ultimate Team, torneo, allenamento) oppure in `Preparazione.new_game()` se vale per tutta la partita, o in `Schieramento.place_teams()` se vale per un punto. Un campo che la PWA crea a metà partita è `Variant = null` (null = «non ancora creato»). Un campo che deve sopravvivere a una sospensione va anche nell'istantanea di sospensione e nella ripresa (tappa M8).
- **Il motore va bit per bit come la PWA** (tappa M4): ogni modifica a `motore/` deve lasciare verdi `test_motore_finestre`, `test_motore_partite` e le prove di formule; un cambio voluto di gameplay passa prima dalla PWA (riferimenti rigenerati con un motivo scritto) o, dopo la consegna, da una decisione registrata in `docs/DIFFERENZE-NOTE.md`.
- **Ciclo di vita di una partita**: chi crea una `MatchSim` (la sessione di gioco, i test, le partite simulate) chiama `chiudi()` quando la partita non serve più: i sistemi e la partita si tengono a vicenda e senza `chiudi()` restano in memoria (`tests/unita/test_ciclo_vita_motore.gd`). `MatchSim.t` non si sostituisce mai (i sistemi ne tengono un alias): si svuota e si riempie. `chiudi()` scioglie anche i riferimenti diretti tra giocatori (`mark`, `mk_a`), che in GDScript formerebbero cicli (prova: `test_partita_giocata_chiusa`).
- Un sistema nuovo del motore estende `SistemaSim`, non ha stato proprio (lo stato sta in `StatoPartita` o nei giocatori), si crea in `MatchSim._init()` e si aggiunge a `MatchSim.chiudi()`.
- Un gancio nuovo va nell'elenco iniziale di `GanciPartita` (vuoto) e si spegne nei test.
- **Comandi di chi gioca** (`motore/comandi/`, tappa M5): tutto ciò che l'interfaccia fa al motore passa da `SessioneMotore.comando(nome, argomenti)` con i nomi di `SessioneMotore.COMANDI`, già in metri del campo (la conversione da pixel con la camera resta nell'interfaccia). I nomi sono quelli salvati nelle registrazioni: non si rinominano; un comando nuovo si aggiunge anche al giocatore automatico di `tools/parita/comandi-pwa-dentro.js` (la prova di copertura lo pretende). Ogni modifica a `motore/comandi/` lascia verde `tests/parita/test_comandi.gd` (condizione C2).
- **Sessione della partita giocata**: chi crea una `SessioneMotore` la fa avanzare con `fotogramma(dt, fonte)` (la fonte dà i comandi delle fasi 1 e 2, il punto mirato e l'attesa dello zoom, nell'ordine di `frame()` della PWA) e a fine partita chiama `SessioneMotore.chiudi()`, che chiude anche la `MatchSim` (condizione C4). La sessione si prende i ganci `cine`, `toast`, `over` e `new_match` del motore: l'interfaccia si collega a `a_toast`, `a_over`, `a_nuova_partita`, non ai ganci.
- Le parti di «interfaccia» della PWA che cambiano lo stato o il ritmo della partita (pull a tempo, difesa saltata, momenti, scene a tempo, replay che allunga la fascia della meta, `HOOKS.toast` che mette a terra chi prende in tuffo, fine partita) stanno in `motore/comandi/`, non nella grafica: la grafica non scrive mai nello stato (vedi `docs/DIFFERENZE-NOTE.md`, D-01 e D-02).
- `KEYS` (le 12 statistiche) e i pesi di `ROLE_W` (somma 1 per ruolo) sono contratti: li controllano i test del motore.
- Nell'app la potenza della rosa e quella di gara usano i medesimi pesi. In Carriera, quando sono disponibili entrambe le formazioni, si confrontano i posti delle linee effettive di ciascuna squadra. Il valore per il mercato resta quello della rosa. [Criteri e verifiche](SIMULAZIONE-LINEE.md).
- **Forza mostrata**: ogni numero di forza di una squadra (scelta della carriera, partita veloce, tornei, offerte, Home) è `Potenza.roster_power` della sua rosa vera. Per un club senza carriera si usa `Mondo.q_power` (o `Mondo.rosa_anteprima`), per uno straniero a carriera avviata `RicambioEstero.forza`. Il livello dichiarato nei dati non si mostra. La testata della Squadra mostra la media Overall dei sette in linea e la chiama «Overall».
- **Schemi**: `SchemiDati` è generato dalla PWA e non si ritocca; le tarature dell'app stanno in `SchemiApp`, da cui si leggono sempre `fit` ed `eff`.
- Una sola formula di potenza (`rosterPower` / `teamPow` / `matchPow`): non scriverne un'altra e non confrontare una potenza con un livello (vedi `legacy-pwa/docs/CONTRATTI.md`, «Forza, crescita e bilanciamento»).
- Il caso: sempre un `Rng` passato, mai generatori globali nel motore; la grafica ha il suo.

## Parità

- Durante il porting non si cambia nulla di gameplay, grafica, difficoltà o bilanciamento. Un difetto della PWA si annota in `docs/DIFFERENZE-NOTE.md`.
- I riferimenti di parità (`tests/riferimenti/`) vengono dalla PWA al commit `1bcaac7` (e dalle correzioni registrate in `docs/MATRICE-PARITA-FUNZIONALE.md`); si rigenerano solo con `tools/parita/genera.js` e con un motivo scritto.
- Le costanti di taratura si rimisurano, non si sommano, quando due modifiche toccano la stessa meccanica.
- Le trappole JavaScript → GDScript (divisione intera, arrotondamento, ordinamento stabile, ordine delle chiavi, estrazioni casuali) sono nell'Appendice A del piano e in `docs/GUIDA-PORTING.md`.

## Dati

- I dati generati o raccolti (`dati/json/`: roster, Overall, età, stemmi, ritratti, traduzioni) non si ritoccano a mano riga per riga: si rigenerano o si correggono nelle liste fatte apposta. Ogni rigenerazione aumenta `DATI_V` in `dati/json/manifest.json`.
- Dei giocatori reali entrano solo nome, ruolo, età e Overall; mai date di nascita o altri dati personali.
- **Nomi dei minorenni** (`dati/identita.gd`, `tools/dati/identita.js`): chi ha meno di 18 anni nel 2026 ha nome e cognome inventati. Ogni estrazione casuale che parte dal nome di una persona passa da `Identita.seme(...)`, che per quei nomi restituisce un testo con lo stesso `Js.hash_str` dell'originale: così caratteristiche, aspetto e potenziale non cambiano. Un nome nuovo da sostituire si aggiunge con `identita.js crea` da un elenco locale, che **non** va mai nel repository; poi si aumenta `DATI_V`. I generatori della parità leggono la PWA già rinominata in memoria (`sorgente`).
- Le rose generate da Godot con lo stesso seme devono essere identiche a quelle della PWA (parità P0).
- **Mixed** (solo app, `dati/json/mixed.json`, generato da `tools/dati/mixed.py` partendo dai CSV di `docs/dati/mixed-*.csv`): stessa forma di `leghe.json` (`def`, `cl`, `pl`) con il genere in fondo a ogni giocatore (1 = donna). Le leghe Mixed stanno solo in `FormatiLeghe.ids_mixed()`: `ids()`, `names()` e l'ordine dei campionati della PWA (`SchermataPartitaVeloce.LEGHE_ORDINE`) non le contengono, così le estrazioni di Open e Women non cambiano; gli elenchi completi usano `SchermataPartitaVeloce.tutte_leghe()`. Un club Mixed con il nome di un club Open o Women prende « Mixed» in fondo. Il genere viene dal foglio e da `docs/dati/mixed-genere-2026.csv`: una riga con `verifica` vuota è confermata da una fonte (pronome dichiarato nel roster USA Ultimate, roster di una squadra femminile o maschile, fonte web) e vale anche sopra il foglio; una riga «da verificare» è una stima dal nome e vale solo dove il foglio tace. La colonna `verifica` serve solo a chi corregge i dati e non entra nel gioco. **USA Mixed** (serie e lega «UM») non sta in `def`/`cl`: gioca nel formato USA, con i club in `us` (`[club, conference, rating, forza, città]`, in ordine di ranking) letti da `ClubUsa` (`m_names()`, `clubs("UM")`); `Mondo.us_league("UM")` è vero, le rose passano da `RoseUsa.us_roster` a `RoseMixed.rosa`. I club e le Conference vengono da `docs/dati/mixed-usa-club-2026.csv`, i nomi che completano le rose (fino a 28) da `docs/dati/mixed-usa-roster-2026.csv` (roster ufficiali 2026: solo nome e ruolo).

## Calcoli pronti (dati precalcolati nella build)

- Dopo `--import`, `tools/calcoli-pronti.gd` chiama `CalcoliPronti.genera`. Prepara le forze dei club della prima stagione (`forze_qm.bin`), il catalogo di Ultimate Team (`catalogo_ut.bin`), la mappa dei giovani (`precocita.bin`) e un file per ogni tabella di `ArchivioCalcoli.TABELLE`. Il percorso `dati/calcolati/` resta fuori da Git ed entra nell'esportazione con `include_filter`.
- `ArchivioCalcoli` legge il formato 2, scritto con `store_var` e compresso con ZSTD. Il dizionario `{formato, commit, solo_pwa, valore}` conserva i tipi esatti. Se cambia la struttura, aumentare `ArchivioCalcoli.FORMATO`.
- `Dati` carica ogni tabella alla prima richiesta, con ripiego sul JSON originale. `Precocita` usa la mappa iniziale solo con revisione zero e senza calcoli in corso. Dopo un cambio delle età la ricalcola.
- Un file si usa **solo se** formato, commit di `build_info.json` e `RegolePwa.solo_pwa` coincidono. Senza `build_info.json` (sviluppo, collaudo) il commit vale `locale` e i file non si usano mai: il gioco calcola come prima. Un file mancante o diverso non è un errore.
- Le forze si usano solo in stagione 1 e prima di una revisione delle età (`Precocita.revisione == 0`); il catalogo solo se `CarteUt` non è già pronto.
- Chi cambia `Mondo.q_roster`, `Potenza.roster_power`, `CarteUt.catalogo()` o i dati da cui dipendono non deve toccare nulla qui: il commit cambia e i file si rigenerano alla build. `test_calcoli_pronti` verifica con `var_to_bytes` che i file riletti siano identici al calcolo e che una chiave diversa venga ignorata.
- Non sono salvataggi: non stanno in `user://`, non si migrano e non passano da `Salvataggi`.

## Salvataggi

- **Partita sospesa**. In Carriera, `susp.v` 2 conserva la rosa e i parametri iniziali in `inizio`, la formazione in `campo`, le linee, la forma dei giocatori e i dettagli delle mete. Per una sospensione precedente si usa la durata salvata e si ricavano i dati mancanti dalla carriera corrente.
- **Importazione**. Prima della prima scrittura si conservano i file interessati e le loro copie con il suffisso `.prima`. Finché esiste `importazione.json`, l’avvio ripristina lo stato precedente. I percorsi si ricavano solo dalla lista locale di `SalvataggioFile`.

- **Cosmetici**. Il file `cosmetici.json` contiene saldo gemme, skin possedute, skin attiva e colori. In sua assenza si sommano i saldi dei due vecchi archivi Ultimate Team e si uniscono gli acquisti. Superpoteri condivideva già l’equipaggiamento di Real player. Gli accessori restano nei salvataggi delle rispettive squadre.

- **Attività di squadra**. `sv.d["prossimaAttivitaSquadra"]` è il valore di `played` dal quale si può organizzare di nuovo una cena o una vacanza. Nei salvataggi precedenti la chiave manca e l’attività è disponibile.

- Un campo nuovo di un giocatore, della carriera o di Ultimate Team va in `a_dizionario()` / `da_dizionario()` con il valore predefinito per i salvataggi vecchi.
- Un formato incompatibile aumenta `SALVATAGGIO_V` del suo tipo di file, con la migrazione (`migra_da_N_a_M`) **e** il file campione della versione precedente in `tests/salvataggi/fixture/v<N>/`.
- Scrittura sempre atomica (file temporaneo, verifica, rinomina) con copie a rotazione; lettura con controllo dell'impronta e recupero dal backup. Mai cancellare un salvataggio in automatico.
- I salvataggi della PWA non si importano (decisione di progetto). Nomi di file e chiavi di salvataggio non si riusano con un significato diverso.
- Dopo la lettura JSON i campi interi si riportano a `int` (Godot legge tutti i numeri come `float`).
- Tutto passa da `Salvataggi` (`servizi/salvataggi/salvataggi.gd`): `scrivi(tipo, percorso, contenuto, versione)` e `leggi(tipo, percorso, versione_corrente, migrazioni)`. Un tipo nuovo dichiara il suo `SALVATAGGIO_V` e non scrive mai file per conto proprio. L'impronta si calcola sul contenuto con i numeri normalizzati (`interi()`), quindi un contenuto con decimali veri che hanno valore intero (5.0) si tratta come intero: se serve distinguerli, si salvano come testo o con i bit. **Decimali**: il JSON di Godot scrive e legge circa 15 cifre; `Salvataggi` salva i decimali che non tornano identici come testo `§d:` + i bit esadecimali (`codifica`/`decodifica`), gli altri restano numeri leggibili. Le carriere stanno negli slot di `ArchivioCarriera` (`servizi/carriera/`, `SALVATAGGIO_V` di `StatoCarriera`).
- `leggi(..., numeri_interi = true)` riporta a interi i numeri senza decimali mentre decodifica (lo usa la Carriera): chi legge così non richiama `Js.interi` sullo stesso contenuto. Il contenuto restituito appartiene al chiamante e si può modificare; quello passato a `scrivi` e `prepara` non viene toccato.
- Un file principale illeggibile non entra nella rotazione (non cancella una copia buona): si tiene come `.rotto`. Una versione futura si rifiuta senza toccare il file e senza ripiegare su una copia.
- File finora: `user://salvataggi/torneo.json` (tipo `torneo`), `user://salvataggi/progressi.json` (tipo `progressi`, l'allenamento), `user://impostazioni.json` (tipo `impostazioni`); campioni v1 in `tests/salvataggi/fixture/v1/`. I file senza involucro scritti dalle prove precedenti non si leggono (nessun giocatore li ha).
- File di backup per cambiare dispositivo (`app/modalita/salvataggio_file.gd`): involucro di tipo `esportazione`, versione 1; contenuto `{carriera_v, slot, slots: {n: carriera}, altre: {chiave: {v, dati}}}` con chiavi `ut`, `ut_real`, `ut_eroi`, `torneo`, `progressi`. Profilo online e impostazioni non ci entrano. Un formato nuovo di uno di questi dati va controllato anche qui; un file di versione più recente si rifiuta.

- **Potenziale in Carriera**. I campi facoltativi dei prospetti salvano tetti, riserva, prove stagionali e numero di aperture. Il campo facoltativo del bacino conserva i livelli iniziali dei club. Un salvataggio senza questi campi continua a usare i propri attributi e i tetti precedenti.
- **Revisione della Carriera**: campi facoltativi del giocatore `ctr` (stagioni di contratto), `rinn` (aumento dell'ultimo rinnovo), `tnd` (freccia di tendenza) e della carriera `litPausa`; nel litigio `aiuto`, `iv`, `riu`. Un salvataggio senza questi campi assegna i contratti con una durata riproducibile dal nome e parte con la freccia stabile: nessuna migrazione, `SALVATAGGIO_V` invariato.
- Il campo facoltativo `eu.forzeEstere` associa ai club esteri dell’edizione la potenza della rosa disponibile. Un trasferimento svuota la tabella e la lettura successiva la ricostruisce senza cambiare il ranking acquisito. Se manca in un torneo già sorteggiato, si mantengono le regole di quell’edizione fino alla sua conclusione. La prima edizione nuova crea la tabella. Il formato del salvataggio resta compatibile.
- **Preparazione personalizzata**. Il campo facoltativo di club `preparazioneClub` contiene la stagione finanziata. Assente o scaduto, il beneficio è inattivo. Il finanziamento non segue il dirigente nei trasferimenti.
- **Serie di tre gare**. I campi facoltativi `dynGare` (0–2 partite), `dynVinte` (vittorie nel blocco) e `dynScarto` (saldo dei risultati pesati da −4 a +4) valgono zero se assenti. Si azzerano al termine del blocco. Come `dynP`, seguono il dirigente nella lega incrociata. Il contatore avanza a fine gara, anche alla ripresa di un salvataggio preesistente. Formato invariato.
- **Difficoltà Dinamica**: `diff` può valere `"dyn"`; il campo facoltativo `dynP` della carriera (intero da 0 a 24) è il contatore, copiato anche nella lega incrociata e nei dati d'inizio della partita (sospensione). `diffMin.k` può valere `"dyn"` (stagione senza riconoscimenti). Un salvataggio senza `dynP` parte dal livello della difficoltà fissa salvata: nessuna migrazione, `SALVATAGGIO_V` invariato. In `StatoPartita` i campi `lvl_dyn` (−1 fuori dalla Dinamica) e `ai_dyn` si azzerano in `Preparazione.new_game()` e li rimette `PartitaCarriera.avvia`.
- **Mondo della carriera** (campi facoltativi): `semeMondo` (il seme del ricambio delle squadre straniere, resta lo stesso cambiando lega; se manca vale `seed`), `cicli` (vincitori recenti di ogni serie), `amb` (cassa e livello degli ultimi anni, `Ambizione`), `nomi_v` (versione dei nomi già aggiornati); nel giocatore `fen` (stagione in cui è arrivato come talento), `nato` (nuovo arrivo di una squadra straniera) e `lagS` (stagione dell'ultima lamentela). Le rose straniere non si salvano: `RicambioEstero.rosa` le ricalcola da seme, club e stagione.
- **Invasione di campo**: la chiave facoltativa `invasione` dello slot Carriera identifica la partita in cui la scena è già partita. Il campo facoltativo `tifoso` del registro Premi salva la skin sbloccata sul dispositivo.

## Online

- Stesso progetto Firebase e **stessi percorsi e formati** della PWA (`ut/players`, `ut/teams`, `ut/seasons`, `ut/meta`, `ut/ctl`, `ut/admins`, `ut/gifts`, `ut/stats`, `uh/…`): PWA e app condividono la classifica.
- Un campo nuovo delle squadre online va anche nelle regole (`firebase/database.rules.json`), che chi possiede il progetto Firebase deve ripubblicare. Non si modificano le regole senza aver studiato tutti i sistemi che ne dipendono.
- Richieste HTTPS asincrone con tempo massimo, nuovi tentativi, rinnovo del token, risposte malformate come errore pulito; senza rete il resto del gioco funziona e i risultati restano in coda.
- Mai credenziali di servizio né la frase dell'amministratore nel codice. Indirizzo del database e chiave API web sono pubblici per natura.

## Interfaccia

- Una schermata nuova si registra nell'elenco delle schermate e nella prova di impaginazione (5 risoluzioni, tablet e notch compresi); gli identificativi dei nodi sono unici dove servono ai test.
- Margini sicuri (notch, indicatore Home) solo da `Layout`; tocchi in pixel logici come nella PWA; niente zoom che nella PWA non c'è.
- Le azioni importanti o irreversibili passano dalla finestra di conferma, mai da dialoghi di sistema.
- Tutto il testo visibile passa da `Testi.prepara()`; una scritta nuova entra anche nei dizionari delle lingue; la moneta non si scrive a mano.
- Tono e parole fisse dei testi: `legacy-pwa/docs/STILE-TESTI.md`. Guida, tutorial, Primi passi e `docs/CHANGELOG.md` si aggiornano con la modifica.
- `project.godot` (autoload, mappa degli input, finestra, renderer, orientamento: le prova `tests/unita/test_progetto.gd`) ed `export_presets.cfg` sono contratti: una modifica si annuncia e `npm run confronto` la segnala.
- Le schermate dell’app si aprono con `Navigazione.apri()`; il callback facoltativo imposta i dati della destinazione dopo l’accettazione del cambio e prima del suo `_ready()`. Creazione di nodi, stato condiviso e salvataggi restano sul thread principale. Vedi [Prestazioni e navigazione](PRESTAZIONI-MOBILE.md).
- Finché la destinazione si carica, la schermata di partenza è ancora toccabile: ciò che lei usa (per esempio la carriera aperta) si azzera nel callback di `Navigazione.apri()`, mai prima della chiamata.
- **Interruzioni** (tendina, Centro di controllo, telefonata, altra app): iOS manda solo FOCUS_OUT/FOCUS_IN per la tendina e può non mandare RESUMED; le dita appoggiate non si rilasciano mai. Chi ricorda un dito lo dimentica a FOCUS_OUT; chi si ferma a PAUSED riparte anche a FOCUS_IN; in `_notification` di queste notifiche non si aggiungono figli a sé stessi (Godot li rifiuta): `call_deferred`. Nei test si usa `root.propagate_notification`, non `_notification` diretto.
- **Chiusura dell'app**: un oggetto tenuto da una variabile statica non conserva funzioni anonime create in un altro script (Godot 4.7.2 va in errore mentre smonta gli script, su iOS è un blocco): si usa `Callable(Classe, "metodo")`. Un lavoro in `WorkerThreadPool` si aspetta prima dell'uscita, da `Navigazione._exit_tree()`.
- `Js` e `MathJs` (nucleo) usano un buffer statico di lavoro: **non sono sicure tra thread**. Un calcolo lungo in un thread (cambio stagione, calcoli pronti) non deve girare mentre un altro thread, o la partita sul thread principale, usa le stesse funzioni; per cambiare questo vincolo ogni thread deve avere il suo buffer.
- **Codice eseguito da più processori insieme** (`WorkerThreadPool.add_group_task`; oggi solo gli omini delle scene, `AtletiInParallelo` → `Atleta.rasterizza`): in tutto ciò che chiama, ogni operazione (`+`, `<`, `==`, `not`…) ha operandi con il tipo dichiarato. Un numero letto da un `Array` o da un `Dictionary` passa prima in una variabile tipizzata. La prima volta che esegue un'operazione senza tipo, Godot 4.7 scrive nel codice della funzione quale versione usare: se due processori ci arrivano insieme l'app si ferma (segnale 11, visto su iPhone). Prova: `tests/unita/test_gara_omini.gd`.
- Le liste progressive e le preparazioni dell’interfaccia condividono il budget di `Navigazione.lavori`. Ogni passo deve essere breve e il proprietario annulla il lavoro quando esce dall’albero. La mappa `Precocita` si calcola su una copia privata dei dati e viene pubblicata sul thread principale solo quando è completa e corrisponde alla revisione corrente. Vedi [Misure della preparazione delle partite](PRESTAZIONI-ACCESSO-PARTITE.md).

## Grafica e audio

- Il disegno di una funzione della PWA si porta con la prova delle **chiamate di disegno** (`tools/parita/genera-grafica.js` + un test in `tests/parita/`): numero e somme di controllo ogni 25 chiamate uguali a quelle della PWA completa. Un difetto della PWA trovato cosi' si riproduce uguale e si annota in `docs/DIFFERENZE-NOTE.md`.
- La grafica ha il suo generatore del caso (`Effetti.rng`): mai quello della simulazione. La grafica non scrive nello stato del motore; l'unica eccezione e' la durata della fascia dell'universe point, che passa da `ComandiGiocatore.allunga_banner`.
- I suoni non si sintetizzano a runtime: si rendono con `node tools/audio/rendi-audio.js` e si committano in `assets/audio/`; un file nuovo va nel manifest (lo fa il generatore) e nelle scelte di `ScelteAudio`, e il test `tests/unita/test_audio.gd` deve restare verde.
- Le impostazioni del giocatore stanno in `user://impostazioni.json` (servizio `Impostazioni`): un campo nuovo ha il suo valore predefinito in `PREDEFINITE`; le chiavi di `localStorage` della PWA non si riusano.

## Build e segreti

- Il repository è **pubblico**: mai keystore, certificati, profili di provisioning, chiavi di servizio, password, email, salvataggi personali. Stanno nei Secret di GitHub; `tools/controlli-radice.js` cerca i file di firma e le chiavi private.
- **Una sola versione di Godot**, in `.godot-version` (solo stabili): la usano strumenti e CI; cambiarla è una pull request a parte con la suite completa. `tools/godot-scarica.js` scarica sempre quella, verificando l'impronta.
- `export_presets.cfg` contiene solo le opzioni scelte, **senza segreti né identificativi del proprietario**: li inserisce la CI in una copia (`tools/prepara-export.js`: `APP_ID_ANDROID`, `APP_BUNDLE_ID_IOS`, `APPLE_TEAM_ID`, `NUMERO_BUILD`). Un'opzione scritta male Godot la ignora in silenzio: i nomi vanno verificati contro il sorgente della versione fissata. `tools/controlli.js` cerca segreti e percorsi personali.
- Le licenze dell'SDK Android e l'accettazione di accordi di terzi non si automatizzano: le accetta una persona.
- Versioni separate: versione del gioco (`project.godot`), version code Android e build number iOS (calcolati in CI dal numero di commit di `main`, con la stessa regola: sui due store la build ha lo stesso nome e lo stesso numero; se si forza uno, si forza anche l'altro), `SALVATAGGIO_V`, `DATI_V`. Ogni build porta versione, commit, ramo, data, piattaforma e tipo in `build_info.json`.
- Una distribuzione ai tester è sempre esplicita (avvio manuale) e non finge un esito: se manca una credenziale il workflow dice quale.
