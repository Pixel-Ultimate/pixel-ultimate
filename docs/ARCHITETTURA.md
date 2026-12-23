# Architettura

**Stato: progetto approvato. La tappa M4 ha portato il motore della partita (`motore/partita/`, `motore/sistemi/`). La tappa M2 ha creato lo scheletro (`app/`, `assets/`, `tests/`, preset di esportazione); i livelli `nucleo/`, `motore/`, `dominio/`, `dati/`, `servizi/`, `grafica/`, `interfaccia/` nascono dalla tappa M3, quando serve il primo file.** Questo documento è la mappa a cui il codice deve somigliare; quando il codice nasce lo si aggiorna con i nomi veri.
Il ragionamento dietro ogni scelta (alternative, compromessi) è in `docs/PIANO-MIGRAZIONE-GODOT.md`, sezioni 3-5. La mappa della PWA da cui si porta è in `legacy-pwa/docs/ARCHITETTURA.md`.

## Scelte di base

| Tema | Scelta |
|---|---|
| Motore | Godot 4.7.x stabile, versione esatta in `.godot-version` |
| Linguaggio | GDScript con i tipi dichiarati; niente C#; GDExtension solo come riserva misurata |
| Renderer | Compatibility (solo 2D), da confermare sui telefoni al cancello G1 |
| Simulazione | passo fisso 1/60 s, generatore `mulberry32` identico alla PWA, nessuna variabile globale |
| Grafica | tutto disegnato da codice come nella PWA, a strati trattenuti (un elemento si ridisegna solo quando cambia) |
| Salvataggi | file JSON in `user://` con involucro versionato, impronta SHA-256, scrittura atomica, copie a rotazione |
| Online | stesso Firebase Realtime Database della PWA, via REST (`HTTPRequest`) |

## Livelli e regole di dipendenza

```
interfaccia/  →  app/  →  servizi/  →  dominio/  →  motore/  →  nucleo/
     ↘ grafica/ (legge lo stato del motore, non lo modifica)      dati/ (sola lettura, passati a dominio e motore)
```

| Livello | Contenuto | Regola |
|---|---|---|
| `nucleo/` | `Rng` (mulberry32), `Js` (aritmetica a 32 bit, `arrotonda`, `hash_str`, ordinamento stabile), **`MathJs` (matematica di V8 bit per bit: tutto il motore la usa)**; poi `Orologio` (ora italiana) | nessuna dipendenza |
| `motore/` | simulazione della partita e formule di gioco (porting di `10-sim/`) | logica pura (`RefCounted`/classi statiche). **Vietati**: `Node`, `SceneTree`, `Input`, `OS`, `FileAccess`, `Time`, autoload. Parla fuori solo con `GanciPartita` |
| `dominio/` | carriera, campionati, economia, mercato, staff, Ultimate Team (logica), torneo, allenamento | logica pura come `motore/`; riceve contesto, dati e `Rng` |
| `dati/` | JSON generati in `json/`, traduzioni in `lingue/` (`app.json` per le scritte dell’app; `en`, `fr`, `de.json` per le correzioni ai dizionari della PWA; `es.json` per tutto lo spagnolo), caricamento in `Dati.gd` | sola lettura in esecuzione. I file di `lingue/` si aggiornano a mano |
| `servizi/` | salvataggi, impostazioni, lingua e testi, audio, online, statistiche anonime, piattaforma, calcoli pronti dalla build (`servizi/calcoli/`) | autoload con I/O; nessuna logica di gioco |
| `grafica/` | pittore, schermo a pixel, campo, tribune, omini, scene laterali, esultanze, replay, effetti | legge lo stato del motore |
| `interfaccia/` | tema, componenti, schermate, finestre, HUD | chiama `app/` e `dominio/` dai metodi pubblici |
| `app/` | avvio, navigazione, layout, sessioni (carriera, partita veloce, UT), ciclo principale, input | unico punto che collega le parti |

`tools/controlli.js` verifica queste regole: nomi vietati per cartella, nessun riferimento verso l'alto.

## Stato senza variabili globali

| PWA | Godot |
|---|---|
| `G` | `StatoPartita` (classe tipizzata, campi con gli stessi nomi in `snake_case`), dentro `MatchSim` |
| `T`, `SQ` | `sim.squadre`, giocatori `GiocatoreSim` tipizzati; la rosa della sessione in `sessione.rosa` |
| `HOOKS` | `GanciPartita`: campi `Callable` (vuoti = spenti nei test) |
| `SV` | `StatoCarriera`: campi principali tipizzati, sottostrutture come `Dictionary` con schema documentato; `a_dizionario()` / `da_dizionario()` |
| `UT` | `StatoUT` |
| `SETT` e chiavi sparse di `localStorage` | `Impostazioni` e `Progressi` (servizi) |
| `Math.random` | `sim.rng` / `contesto.rng`; la grafica ha un `Rng` separato |

## Il motore (`motore/`)

Dalla tappa M4 il motore esiste e va **bit per bit come quello della PWA** (docs/TEST.md). Com'è fatto:

- `motore/partita/`: lo stato. `StatoPartita` (G della PWA, campi tipizzati con gli stessi nomi in `snake_case`; i campi che la PWA crea a metà partita sono `Variant = null`), `GiocatoreSim` (un giocatore in campo), `MatchSim` (una partita: `g`, `t`, `sq`, `opp`, `rng`, `ganci` e i sistemi), `GanciPartita` (HOOKS: `Callable` spenti nei test), `Campo` (misure e costanti di base), `SistemaSim` (base dei sistemi).
- `motore/sistemi/`: un sistema per file della PWA, ognuno con un riferimento a `MatchSim` e nessuno stato proprio: `Movimento` (03), `Playbook`, `Schieramento` (03, 03b, 03c), `IaAttacco` (04, 04b), `IaDifesa` (05, 06), `Lanci` (07), `Intercetti` (07b), `Gittata` (07c), `SerieAtletica` (07d), `Prese` (08), `IaLanciatore` (09: IA di chi ha il disco e pull), `Punto` (10: flusso del punto, `update`), `Intesa` (11c), `Vento` (15), `VoloPull` (solo app: il volo del pull nell'aria), `Durata` (17), `Timeout` (18), `RoseSim` (parte di 12 e 21), `Preparazione` (01 e 12: giocatori, `newGame`, `setSquad`, forma del giorno), `Poser` (24), `Superpoteri` (27), `Pavimento` (28); `SchemiDati` è generato dalla PWA (`tools/parita/genera-schemi-dati.js`).
- `motore/comandi/` (tappa M5): la partita **giocata** senza grafica. `SessioneMotore` (il fotogramma di `frame()`, i comandi di chi gioca per nome, la registrazione degli input, `chiudi()`), `ComandiGiocatore` (lancio, chiamate, pull a tempo, difesa, pausa, timeout, meta simulata), `Stacco` (scene a tempo di salto e tuffo: regole), `ReplayMeta` (replay delle mete: regole e tempi), `RiproduttoreIngressi` (rigioca una registrazione). Hanno uno stato proprio solo dove la PWA lo tiene fuori da G (indicatore del pull, scena in corso, memoria del replay). L'interfaccia converte i gesti in comandi in metri; la grafica legge `Stacco.cine` e `SessioneMotore.ultimo_replay`.
- `motore/formule/`: formule pure come classi statiche (Overall, tratti, progressione, aspetto, potenza, generazione e rose vere, `PartiteSimulate` per le partite simulate).
- I sistemi si chiamano tra loro dai campi di `MatchSim` (`s.mov.move_to(...)`, `s.lanci.do_throw(...)`); non c'è nessuna variabile globale. `MatchSim.t` (le due squadre in campo) non si sostituisce mai: i sistemi ne tengono un alias.
- La mappa `docs/MAPPA-PORTING.md` indica dove si trova ogni funzione della PWA. La genera `node tools/mappa-porting.js` dai commenti `## PWA: nome`. Per la rimozione del registro delle segnalazioni vedi D-07 in [Differenze note](DIFFERENZE-NOTE.md).

## Grafica

Strati ridisegnati solo quando cambiano (misurato su un Galaxy A7 2018: 58 FPS con 5.000 rettangoli, contro 45 ridisegnando tutto; la texture di cache non ha dato vantaggi sul telefono: docs/PIANO, tappa M3). Strati: campo, tribune, pubblico, cartelloni, bordocampo, giocatori (un nodo per giocatore), disco, mira, effetti, meteo, fascia, toast. Gli strati fermi si ridisegnano solo al cambio (inizio partita, meteo, lato del campo, LED);
il pubblico a una sua cadenza; lo spostamento di un giocatore è solo una posizione. `SchermoPixel` calcola `VW`, `VH`, `PXS`, `BAR`, `UIZ`, `BZ` e ingrandisce a numeri interi con filtro *nearest*.
`Pittore` ha le stesse primitive della PWA (rettangoli, sprite a righe, ellissi a pixel, testo a pixel, trasparenza, ritaglio). Le tele nascoste della PWA diventano `Image`/`SubViewport`.

## Cartelle della grafica (stato della tappa M5)

| Cartella | Contenuto |
|---|---|
| `grafica/pittore/` | `Pittore` (primitive della PWA, opacita' globale), `RegistroDisegno`, `Ombre16`, `PittoreMuto` (per provare un disegno a vuoto) |
| `grafica/campo/`, `grafica/scenario/`, `grafica/partita/` | campo e prato, tribune, pubblico (alla GPU), cartelloni, bordocampo, fondi, tribuna vicina, meteo, messaggi, vista della partita con gli strati |
| `grafica/omini/` | `DisegnoOmini` (puppet, puppetDive, disco), pose come texture (`NodoOmino`) |
| `grafica/esultanze/` | `Esultanze` (stato, scia, fumetto, disco) e `PoseEsultanze` (le sette esultanze): solo disegno, il motore non ne sa nulla |
| `grafica/stacchi/` | scene a tempo di salto e tuffo: `Atleta` (omini a pixel e scheletro delle pose), `TribuneStacco`, `DisegnoStacco`, `AtletiInParallelo` (calcolo su piu' processori) |
| `servizi/audio/`, `servizi/impostazioni/` | `Audio` (musica, effetti, pubblico, tifo: file OGG resi dalla PWA) e `Impostazioni` (file `user://impostazioni.json`) |

Regola per gli strati ancorati al mondo (bordo campo, scenografia): durante lo zoom si ingrandiscono in modo uniforme e si riancorano al bordo del campo (`StratoMondo`); i ridisegni dovuti allo zoom hanno un budget per fotogramma (`VistaPartita.posto_per_ridisegno`).

## Interfaccia

Tema (`interfaccia/tema/pixel.tres`: colori e misure dal CSS della PWA, quattro font OFL), componenti (pulsante con stati, segmentato, interruttore, linguette, pannello, «i», conferma, fumetto, carta e riga del giocatore, ritratto, stemma, classifica),
una cartella per schermata (scena `.tscn` + script). Tutto il testo passa da `Testi.prepara()` nello stesso ordine della PWA: forma femminile nei contesti Women → traduzione (frase intera o modello `{0}`) → moneta.
`Layout` gestisce adattamento allo schermo, margini sicuri (notch, indicatore Home), colonna della carriera a destra o a sinistra. `Navigazione` tiene l'elenco delle schermate, il guscio della carriera, la pila delle finestre e il tasto Indietro.

## Caricamenti

Chi aggiunge una schermata o un calcolo lungo segue questo schema (regole in `CLAUDE.md`, sezione «Efficienza»; misure in `docs/AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md`).

| Momento | Chi | Cosa fa |
| --- | --- | --- |
| Avvio | `app/main.gd` | Il titolo cita solo ciò che disegna: partita, Ultimate Team e carriera si raggiungono per percorso e non si compilano prima di servire |
| Dopo il primo disegno, a gioco fermo | `Navigazione` | Ordine di priorità: 1) la richiesta dell'utente; 2) il precaricamento a thread delle scene previste dalla schermata corrente (`ResourceLoader.load_threaded_request`); 3) la compilazione anticipata degli script, uno alla volta, per livelli. Si ferma durante un cambio di scena, un caricamento e per tutta la partita |
| Cambio di schermata | `Navigazione` | Carica la scena a thread, mostra la prima immagine appena è istanziata; le schermate pesanti preparano il resto a passi (`await` di un fotogramma fra un blocco e l'altro) |
| Rose e catalogo | `Precocita` (thread, solo logica pura), `CalcoliPronti`, `UtApp.prepara_catalogo` | Le forze di Partita veloce e il catalogo di Ultimate Team arrivano pronti dalla build (lettura del catalogo in un `WorkerThreadPool`); senza file si calcolano come prima, a passi |
| Tabelle dati | `Dati` | Ogni tabella si legge e si decodifica una volta, la prima volta che serve |
| Inizio partita | `PartitaApp`, `PubblicoGpu` | Rose, vista, HUD e atlante del pubblico si preparano dietro lo stacco iniziale; a regime nessun caricamento |

Una cache o un dato precalcolato nuovo deve dare lo stesso risultato del calcolo (prova con `var_to_bytes` o con le impronte), spegnersi da solo quando la chiave non coincide e avere un guadagno misurato.

## Audio

I suoni si generano **una volta** eseguendo il codice Web Audio originale (`tools/audio/rendi-audio.js`, Chromium + `OfflineAudioContext`) e si salvano come OGG in `assets/audio/` con un `manifest.json`;
`servizi/audio/Audio` ha i bus Musica, Pubblico, Effetti e Master (compressore come nella PWA) e i livelli di tifo per impianto.

## Salvataggi e online

Vedi `docs/CONTRATTI.md` (regole) e, dalle tappe che li realizzano, `docs/SALVATAGGI.md` e `docs/FIREBASE-ONLINE.md`.

## Convenzioni

Cartelle e file in `snake_case` italiano; classi `PascalCase` (`class_name` solo per ciò che serve da fuori); funzioni e variabili `snake_case`; costanti di taratura con lo stesso nome della PWA (`K_DEF`, `PULL_EDGE`, `DBL_PEN`);
un file per sistema, di norma sotto le 600 righe; in testa a ogni funzione portata `## PWA: nomeFunzione (file.js)`; commenti in italiano che spiegano il perché; i file `.uid` si salvano in Git, `.godot/` no.
`legacy-pwa/`, `tools/` e `docs/` hanno un `.gdignore`: l'editor non li importa.
