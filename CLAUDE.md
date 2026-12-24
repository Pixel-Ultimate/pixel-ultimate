# Pixel Ultimate: istruzioni per Claude Code

Gioco arcade 2D di Ultimate Frisbee in stile retro (riferimento: Retro Bowl), in italiano. Il progetto principale è un'**app Android e iOS sviluppata con Godot 4**;
la **PWA originale** è conservata intera in `legacy-pwa/` e serve come riferimento di parità. Ci lavorano **tre sviluppatori**, ognuno con Claude Code, sullo stesso repository GitHub.
Rispondi sempre in italiano, in modo semplice ma completo.

## Stato del progetto (leggi prima di cominciare)

La migrazione segue `docs/PIANO-MIGRAZIONE-GODOT.md` (tappe M0-M12): **lì sta lo stato aggiornato di ogni tappa**. Oggi la radice contiene la nuova organizzazione
del repository (tappa M1) e lo scheletro del progetto Godot (tappa M2: `project.godot`, `app/`, `assets/`, `tests/`, preset di esportazione, workflow); le cartelle `nucleo/`, `motore/`, `dominio/`... nascono con la tappa M3 e seguenti. Le sezioni sotto descrivono le regole già decise: dove una cartella
non esiste ancora, la regola vale dal giorno in cui nasce. **Non inventare decisioni**: se il piano non copre un caso, chiedi (e se è una decisione di architettura, vedi «Quando fermarsi»).

## Comandi

| Comando | A cosa serve |
|---|---|
| `npm test` | Verifica a livello PR: sceglie le aree dai file cambiati rispetto a `origin/main` e scrive cosa ha eseguito e cosa ha saltato (con il motivo) |
| `npm run test:rapido` | Come sopra con i passi più corti (per i passi intermedi) |
| `npm run test:completo` | Tutte le aree, senza guardare i file cambiati (prima di un rilascio, dopo modifiche a motore, IA, fisica, salvataggi, economia, online) |
| `npm run controlli` | Solo i controlli veloci di radice: struttura, segni di conflitto, chiavi private, a capo finale |
| `node tools/controlli.js` | Controlli statici di Godot (livelli del codice, API vietate nel motore, `.uid`, riferimenti rotti, preset senza segreti); li lancia anche `npm test` |
| `node tools/godot-scarica.js` | Scarica la versione di Godot fissata in `.godot-version` (impronta SHA-512 verificata) e stampa il percorso; con `--modelli --solo android` anche i modelli di esportazione |
| `node tools/test.js --solo=godot` | Solo l'area Godot (come la CI), senza guardare i file cambiati |
| `npm run riferimenti` | Dopo una modifica voluta alle uscite del gioco: rigenera `tests/riferimenti/` da Godot (poi si controlla il diff) |
| `npm run riferimenti` | Dopo una modifica **voluta** alle uscite del gioco: rigenera da Godot i riferimenti dei test (`tests/riferimenti/`), poi si controlla il diff (`docs/TEST.md`) |
| `npm run confronto` | Confronta il ramo con `origin/main`: chi ha cambiato cosa e dove le modifiche si toccano (GDScript, scene, `project.godot`, JavaScript della PWA) |
| `node tools/pr.js apri\|elenco\|stato\|attendi\|unisci` | Pull request: funziona sul computer e nelle sessioni cloud (dove `gh pr ...` non è disponibile) |
| `cd legacy-pwa && npm test` | Verifica della sola PWA (serve `npm install` dentro `legacy-pwa/`) |

## Com'è fatto il repository

```
project.godot  export_presets.cfg  .godot-version  app/  assets/  tests/   ← progetto Godot (tappa M2: scheletro, già presenti)
nucleo/  motore/  dominio/  dati/  servizi/  grafica/  interfaccia/                        ← i livelli del codice (dalla tappa M3: nascono quando serve il primo file)
tools/   docs/   .github/   .claude/   .githooks/                                                              ← strumenti, documenti, CI, ganci (già presenti)
legacy-pwa/                                                                                                    ← la PWA originale, intera e autonoma
```

- **Mappa e livelli**: `docs/ARCHITETTURA.md` (livelli e regole di dipendenza). Un livello può dipendere solo da quelli sotto: `interfaccia → app → servizi → dominio → motore → nucleo`;
  `grafica` legge lo stato del motore e non lo modifica. Il motore (`nucleo/`, `motore/`, `dominio/`) è logica pura: **niente `Node`, `SceneTree`, `Input`, `OS`, `FileAccess`, `Time`, autoload**,
  così gira da riga di comando e nei test. Parla con l'interfaccia solo attraverso `GanciPartita`.
- **Contratti** (punti in cui due modifiche indipendenti si rompono a vicenda senza conflitti Git): `docs/CONTRATTI.md`. Leggi la sezione dell'area prima di cambiarla.
- **Parità con la PWA**: `docs/MATRICE-PARITA-FUNZIONALE.md` (una riga per funzionalità, con stato e verifica) e `docs/GUIDA-PORTING.md` (trappole JavaScript → GDScript, dalla tappa M3).
- **PWA** (`legacy-pwa/`): sviluppo congelato (decisione D1, 28/11/2026). Solo correzioni; ognuna si segna in `docs/MATRICE-PARITA-FUNZIONALE.md` come «differenza da riportare in Godot».
  Il suo `CLAUDE.md` originale (`legacy-pwa/CLAUDE.md`) descrive come è fatta (un solo file HTML, `src/` concatenato in ordine alfabetico): leggilo quando porti codice di lì. **Non cancellare né rinominare nulla** in `legacy-pwa/`.
- **Documenti da leggere quando servono** (non sono caricati da soli): `docs/ARCHITETTURA.md`, `docs/CONTRATTI.md`, `docs/TEST.md`, `docs/COLLABORAZIONE.md`; per i testi del gioco `legacy-pwa/docs/STILE-TESTI.md` (tono e parole fisse restano quelli).

## Regole Git (obbligatorie)

1. **Un ramo per ogni aggiornamento**: `agg/<nome-breve>` (per la migrazione `agg/godot-<nome-breve>`), creato dall'ultima `main` (o dal ramo di base indicato in `docs/COLLABORAZIONE.md`). Mai commit su `main`.
2. **`main` cambia solo con le pull request**, unite quando il controllo `verifica` di GitHub è verde. Mai push diretto, mai force push su `main`, mai `--admin`. Non si cambiano le regole di protezione di `main`.
3. **Prima di integrare, sincronizza**: `git fetch origin` e `git merge origin/main` nel ramo di lavoro. Si usa il merge, non il rebase: così non serve mai un force push.
4. **Non eliminare né riscrivere il lavoro degli altri sviluppatori** (commit, rami, file) senza la loro autorizzazione. Se una loro modifica sembra sbagliata, integrala e segnalalo.
5. Se un altro unisce per primo, la tua pull request si riallinea da sola (workflow «Aggiorna rami», con l'unione automatica attiva): non rifare a mano la sincronizzazione. Intervieni solo se il bot lascia un commento di conflitto: allora `/sincronizza`, risolvi con l'unione ragionata e ricarica il ramo.
6. Dopo ogni integrazione: `npm test`. Una pull request con verifica rossa non si unisce.
7. I ganci in `tools/hooks/` e `.githooks/` bloccano le violazioni: se un comando viene fermato, non aggirarlo, segui l'indicazione.
8. **La migrazione a Godot non si unisce in `main` senza la revisione e l'autorizzazione del proprietario.**

Comandi pronti: `/inizia` (nuovo ramo), `/sincronizza` (porta dentro `main`), `/consegna` (verifica, push, pull request con unione automatica), `/integra` (pull request degli altri), `/stato`.

## Unione ragionata delle modifiche

L'obiettivo è integrare **tutti** i miglioramenti: mai sovrascrivere, mai perdere una funzionalità compatibile.

1. **Parti diverse** (file o funzioni diverse, nessuna dipendenza incrociata): unione automatica, poi `npm test`. Non chiedere conferma.
2. **Stessa funzione, stessa scena o stessa meccanica**: leggi le tre versioni (antenato, mia, altrui) e i messaggi dei commit, capisci lo scopo di ciascuna modifica, scrivi una versione che li realizza tutti. Non prendere una in blocco.
   Le scene e le risorse di Godot (`.tscn`, `.tres`) non si uniscono come testo alla cieca: riapri le versioni e controlla che nodi, segnali, risorse e `id` dei due lavori ci siano ancora.
3. **Davvero incompatibili** (due regole opposte per la stessa cosa): fermati, proponi la soluzione che conserva di più di entrambe, chiedi conferma. È l'unico caso in cui si chiede.
4. **Senza conflitti Git non vuol dire senza problemi.** Esegui sempre `npm run confronto` e controlla le *dipendenze incrociate* (uno cambia una funzione che l'altro usa: parametri, valore restituito, effetti) e i *contratti* (`docs/CONTRATTI.md`).
5. Nel messaggio del merge scrivi in poche righe che cosa hai integrato a mano e perché. Segnala all'utente solo i conflitti realmente problematici.

## Regole che valgono sempre

- **Parità**: durante il porting non si «migliora» né si cambia nulla di gameplay, grafica, difficoltà o bilanciamento. Si porta funzione per funzione, con gli stessi nomi (in `snake_case`), le stesse costanti e lo stesso ordine di calcoli ed estrazioni casuali. Un difetto trovato nella PWA si annota in `docs/DIFFERENZE-NOTE.md` e si corregge dopo, con una pull request a parte.
- **Caso**: mai `randf()` o generatori globali nel motore; sempre un `Rng` passato (mulberry32, identico a quello della PWA). La grafica ha un `Rng` suo, così non sposta mai la simulazione.
- **Codice**: GDScript con i tipi dichiarati; commenti in italiano che spiegano il perché; un file per sistema, di norma sotto le 600 righe; funzioni con una responsabilità; costanti di taratura con lo stesso nome della PWA; niente duplicazioni, dipendenze circolari, `print` dimenticati. Ogni funzione portata ha in testa `## PWA: nomeFunzione (file.js)`. Ogni file finisce con un a capo.
- **Dati generati** (`dati/json/`: roster, Overall, età, stemmi, ritratti, traduzioni): non si ritoccano a mano riga per riga, si rigenerano o si correggono nelle liste fatte apposta. Dei giocatori reali entrano solo nome, ruolo, età e Overall; niente date di nascita o altri dati personali.
- **Salvataggi**: un campo nuovo di un giocatore o della carriera va in `a_dizionario()`/`da_dizionario()` con il valore predefinito per i salvataggi vecchi; un cambio incompatibile aumenta `SALVATAGGIO_V` **con la migrazione e il file campione della versione precedente** (`tests/salvataggi/fixture/`). Non si importano i salvataggi della PWA (decisione di progetto). Le chiavi e i nomi dei file di salvataggio non si riusano.
- **Firebase**: stesso database e stessi percorsi della PWA (`ut/…`, `uh/…`), per restare compatibili e condividere la classifica. Un campo nuovo delle squadre online va anche in `firebase/database.rules.json`. Mai credenziali di servizio o la frase dell'amministratore nel codice; indirizzo del database e chiave API web sono pubblici per natura, la sicurezza sta nelle regole.
- **Test**: niente test duplicati, niente test superficiali, niente test tolti per andare più veloci. Livelli e aree in `docs/TEST.md`. Un controllo saltato si dice sempre, con il motivo. Mai saltare, disattivare o mettere in quarantena un test per ottenere il verde.
- **Segreti e firma**: il repository è **pubblico**. Mai chiavi, password, keystore, certificati, profili di provisioning, account di servizio, email, salvataggi personali, nemmeno nei messaggi dei commit. Stanno nei Secret di GitHub (`docs/BUILD-ANDROID.md`, `docs/BUILD-IOS.md`). `npm run controlli` li cerca.
- **Interfaccia**: una schermata nuova si registra nell'elenco delle schermate e nella prova di impaginazione; le azioni importanti passano dalla finestra di conferma, mai da dialoghi di sistema; i margini sicuri (notch, indicatore Home) vengono da `Layout`.
- **Testi**: tono e parole fisse di `legacy-pwa/docs/STILE-TESTI.md`; guida, tutorial, Primi passi e `docs/CHANGELOG.md` si aggiornano con la modifica. Le scritte nuove entrano anche nei dizionari delle lingue.

## Efficienza (vale per tutto ciò che si pubblica)

Sono regole di buon senso, non soglie: servono a non far entrare codice lento per distrazione. **Valgono sempre, per ogni aggiunta** (funzioni, schermate, animazioni, grafica): se una cosa non si riesce a fare senza appesantire caricamenti, avvio o partita, **non si aggiunge** (meglio rinunciare che metterla fatta male) e lo si dice all'utente, proponendo un'alternativa. Solo se il costo è piccolo e giustificato si può accettare, scrivendo il motivo e la misura nella pull request.

- **Ogni fotogramma** (`_process`, `_physics_process`, `_draw`, il passo del motore): niente letture di file, `load()`, nodi, texture o shader creati, ricerche in tutto l'albero, tabelle ricostruite. Si calcola una volta, si tiene da parte e si ridisegna solo quando cambia qualcosa.
- **Caricamenti**: scene e immagini grandi passano da `Navigazione`, che le precarica; mai un `load()` sincrono nel mezzo di una partita o di un'animazione. Il titolo e le schermate visitate spesso non si portano dietro, con `preload` o nomi di classe, sistemi che non usano.
- **Calcoli lunghi** (rose, cataloghi, simulazioni di stagione): non sul thread principale mentre qualcosa si muove. Si fanno a passi, in un thread (solo logica pura) o arrivano pronti dalla build (`CalcoliPronti`, `docs/CONTRATTI.md`).
- **Stesso risultato**: un'ottimizzazione non cambia estrazioni casuali, pixel, fotogrammi delle animazioni, FPS, frequenza della fisica né schermate. Se serve un compromesso visibile, si chiede prima.
- **Misura**: se la modifica tocca avvio, caricamenti, partita o grafica del campo, nella pull request va una misura prima/dopo con `tools/grafica/misura-menu.gd` ([procedura](docs/AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md#riprodurre-il-confronto)), dicendo su quale macchina. Serve a vedere le regressioni evidenti, non a inseguire i millisecondi.
- **Niente complessità gratis**: cache, thread, dati precalcolati o dipendenze nuove entrano solo con un guadagno misurato.

## Quando fermarsi e chiedere una revisione a Opus

Il lavoro si fa di norma con Sonnet; l'architettura è già decisa nel piano. Non cambiarla da sola. Fermati e prepara una sintesi tecnica precisa (problema, vincoli, opzioni, rischi) quando incontri:
un problema architetturale importante; una decisione che cambia il funzionamento di più sistemi; una scelta che può compromettere la parità con la PWA; requisiti incompatibili; una modifica importante a un contratto tra moduli; un problema complesso che richiede una nuova valutazione di progetto.
Punti di controllo previsti: dopo scheletro e fondamenta (M3), dopo il motore (M4), dopo carriera e salvataggi (M8), prima della consegna (M12). Non dichiarare mai di aver consultato Opus se non è avvenuto.

## Anteprime grafiche

Prima di pubblicare una modifica grafica, invia al giocatore un'anteprima visiva: una schermata reale del gioco in locale quando possibile; se non puoi ottenerla, una bozza fedele alla grafica originale, dichiarata come bozza.
Ogni modifica grafica mantiene lo stile originale di Pixel Ultimate, salvo richiesta esplicita. Riusa tema, font, palette e componenti del gioco anche nelle anteprime.

## Cosa non fare senza chiedere

- Pubblicare o distribuire il gioco oltre a ciò che è già autorizzato: il repository pubblico (`pelandro/pixel-ultimate`). La PWA (`legacy-pwa/`) è obsoleta: non si aggiorna e non si pubblica più. Distribuzioni ai tester (Firebase App Distribution), negozi di app, rilasci e annunci vanno chiesti.
- Cancellare rami o commit altrui, cambiare le regole di protezione di `main`, disattivare i ganci o i test, modificare i permessi di `.claude/settings.json`.
- Modificare le regole di Firebase senza aver studiato tutti i sistemi che ne dipendono.
