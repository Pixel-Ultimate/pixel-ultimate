# Benchmark di Pixel Ultimate su Android e iOS

## Preparazione

Usare almeno un Android di fascia bassa, uno di fascia media e un iPhone compatibile. Per ogni prova annotare commit, versione di Godot e dell’OS, modello, GPU, renderer, risoluzione e frequenza effettiva dello schermo, modalità energetica, livello batteria, temperatura ambiente, preset, impostazioni di gioco e percorso di input. Tenere costanti luminosità, orientamento, rete, audio e condizioni di alimentazione. Usare dati di prova e disattivare statistiche anonime e suggerimenti quando la prova li esclude. Per misurare il primo avvio assoluto usare una nuova installazione di prova. Per misurare il primo avvio del processo con dati esistenti, ripristinare lo stesso profilo di prova e terminare l’app tra una replica e la successiva.

Confrontare A e B sullo stesso telefono con almeno cinque coppie e alternare l’ordine. Fare una serie con il diario attivo su entrambe le build per attribuire i picchi e una serie con la build rappresentativa senza diario o debugger per misurare la cadenza. Conservare una traccia per replica. Riportare mediana e dispersione tra repliche insieme alle statistiche di ciascuna replica.

## Diario di una sessione

Esportare in debug con i preset descritti in [build Android](BUILD-ANDROID.md) e [build iOS](BUILD-IOS.md). Su una copia locale del progetto aggiungere in fondo a `project.godot` questo blocco prima dell’esportazione.

```ini
[diagnostica]

profila_sessione=true
```

Per le prove controllate in **Partita veloce**, aggiungere allo stesso blocco queste opzioni e creare una build per ciascuna combinazione della matrice. Il meteo usa 0 sereno, 1 pioggia e 2 neve. Stadio, riempimento e meteo omessi seguono i dati della partita. La partita controllata conserva regole e input normali. In una partita normale il diario è attivo anche con `campione_veloce` omesso.

```ini
campione_veloce=true
seme=2026
stadio=5
meteo=0
riempimento=100
```

A fine prova tornare al titolo e mandare l’app in background per chiudere la finestra di campionamento. Il file `user://profilazione-*.jsonl` si aggiorna ogni 30 secondi, ai cambi scena, in background e alla chiusura ordinata. Una terminazione forzata può perdere la finestra aperta. Su Android recuperare il file con Device Explorer nell’area privata del pacchetto di debug. Su iOS usare Devices and Simulators in Xcode per scaricare il container e cercarvi il file. L’avvio verboso di Godot stampa il percorso completo. [Percorsi dati Godot](https://docs.godotengine.org/en/4.7/tutorials/io/data_paths.html) · [Android Device Explorer](https://developer.android.com/studio/debug/device-file-explorer)

Per controllare il diario in locale o ripetere il flusso di tre partite veloci su un desktop con renderer attivo, usare la stessa versione di Godot indicata in `.godot-version`.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --path . -- --profila-sessione

godot --path . --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  --script res://tools/grafica/misura-accesso-partita.gd -- --profila-sessione --seme-prova

python3 tools/grafica/riassumi-profilazione.py percorso/profilazione-123.jsonl
python3 tools/grafica/riassumi-profilazione.py percorso/profilazione-123.jsonl --per-fase
```

La tabella TSV ricompone gli intervalli di tutte le finestre della stessa visita e calcola FPS come 1000 diviso la media in ms. Riporta media, p50, p95, p99, massimo e conteggi strettamente oltre 16,67, 20 e 33,33 ms. La prima visita e i ritorni hanno indici distinti. Le righe `inizio` contengono i primi 30 intervalli dopo il primo disegno della scena e le righe `regime` contengono gli intervalli successivi. Il JSONL conserva a parte l’intervallo che attraversa il cambio scena e i tempi dal clic al primo disegno. I frame che attraversano l’apertura o la chiusura di un effetto sono classificati secondo lo stato osservato a fine disegno.

## Matrice da eseguire su ogni dispositivo

| Prova | Sequenza | Dati specifici |
| --- | --- | --- |
| Primo avvio e primo accesso | Processo terminato. Avviare, raggiungere il titolo e aprire Partita veloce. Attendere 1,5 s dopo l’abilitazione di Gioca e avviare. In un giro separato premere Gioca appena possibile. | Tempo di lancio, titolo visibile e interattivo, clic → primo disegno, clic → formazioni interattive. |
| Secondo accesso | Tornare al titolo senza terminare il processo e ripetere stessi club, difficoltà, durata, primo attacco e input. | Visita 2 confrontata con visita 1 dello stesso processo. |
| Stadi 1 e 5 | Due serie serene a riempimento 85%, poi stadio 5 al 100%. Usare gli stessi club e lo stesso seme. Ripetere accessi a freddo e ritorni per ciascun caso. | Prima costruzione del pubblico, ricostruzioni, durata di celle e posti, chiamata di invio atlante, buffer istanze, texture e memoria. |
| Pioggia e neve | Stadio 5 al 100%, tre serie con meteo 0, 1 e 2. Ripetere la sequenza pull, possesso, mira lunga, lancio e difesa. | Primo disegno e regime degli effetti, fotogrammi durante lo zoom, tempi degli strati e picchi CPU/GPU. |
| Replay, mete e scene laterali | Con “Salti, tuffi e replay” attivi e riduzione animazioni del sistema disattivata, eseguire una meta, un tuffo e i passaggi tra campo e sequenze laterali. Far partire i replay disponibili e ripetere gli eventi nello stesso processo. | Ora del primo utilizzo e delle ripetizioni, tipi effettivamente osservati, dettaglio nativo dei picchi. |
| Partita completa | Giocare la durata massima selezionabile con animazioni attive. Percorrere pull, lanci alti e bassi, difesa, tuffi, mete, esultanze, intervallo e riepilogo. Registrare input e punteggio. Per gli eventi non comparsi, aggiungere una replica mirata con lo stesso input tra A e B. | Distribuzione della partita, distribuzione per fase, pose e risorse vive dopo il ritorno al titolo. |
| Navigazione | Titolo, Partita veloce, Carriera (slot, Home, Rosa, Mercato, Campionato, Società), Torneo, Ultimate Team (modalità, CPU, squadra, negozio), Allenamento, Guida, Tutorial e Impostazioni. Usare un salvataggio fissato e una condizione di rete dichiarata. Ripetere ciascun accesso subito dopo il ritorno e dopo almeno sei scene distinte. | Prima apertura, ritorno immediato e ritorno dopo pressione sulla cache. Segnare primo disegno, primo comando utile e fine delle liste separatamente. |
| Memoria e temperatura | Almeno 30 min consecutivi alternando partite nello stadio 5 pieno e il percorso di navigazione. Aggiungere una prova distinta di ritorno dal background. Ripartire da una temperatura iniziale comparabile per A e B. | Memoria al titolo iniziale, in partita e dopo ogni ritorno. Frequenze e stato termico all’inizio e poi almeno ogni 5 min. Confrontare i primi e gli ultimi 5 min con attività equivalenti. |

Annotare sulle tracce native i passaggi della matrice. Per il controllo desktop automatizzato di stadi, riempimento e meteo usare anche `misura-menu.gd` con `partita --giri=2 --stadio=5 --meteo=2 --riempimento=100 --fotogrammi=600 --profila-prestazioni` dopo `--`. Per le schermate usare i percorsi e i comandi elencati nell’[audit mobile precedente](PRESTAZIONI-AUDIT-MOBILE.md). Le misure automatiche C3 escludono replay e scene laterali.

### Barra di salti e tuffi

Tenere attiva l’opzione «Salti, tuffi e replay». Confrontare separatamente il salto da fermo, il salto in corsa, il tuffo singolo e quello conteso negli stadi 1 e 5. Con `--per-fase` leggere gli intervalli di `barra_presa` dal momento in cui il motore accetta il tocco fino al blocco o alla scadenza, anche per la seconda barra del Greatest. L’ingresso e l’esito rimangono in `scena_laterale`. Nelle versioni precedenti la misura era unica, quindi isolare sulla traccia la parte con la barra in movimento. Confrontare p95 e numero di intervalli oltre 16,67 e 33,33 ms. La misura ordinaria C3 disattiva sia le scene sia, nelle versioni precedenti, le catture diagnostiche.

Il 13/12/2026 abbiamo confrontato `16feed3` e la stessa versione senza segnalazioni, con Godot 4.7.2 su Linux x86-64 (AMD EPYC 9V74, senza schermo). Abbiamo ripetuto sei volte le otto combinazioni con sole, stadio pieno e passo di 1/60 s. Durante i 97 fotogrammi di movimento della barra, il registro richiedeva 16 immagini per scena, scese a zero dopo la rimozione. Per simulare la lettura dello schermo abbiamo duplicato in memoria un’immagine RGBA8 di 480 × 216 pixel e usato il ridimensionamento del registro a 420 × 189. La mediana dei tempi mediani delle catture nelle 48 prove era 2,05 ms. La prova esclude l’attesa della GPU. Per misurare la fluidità effettiva occorre confrontare gli APK sullo stesso telefono.

#### Disegno mobile durante il tocco

Per provare il percorso di Android e iOS sul computer, dopo l’importazione aggiungere `-- --mobile` alla misura degli stacchi. Senza questo argomento il disegno segue la piattaforma.

```sh
godot --headless --path . --fixed-fps 60 --script res://tools/grafica/misura-stacchi.gd -- --mobile
```

`barra_ms` somma l’aggiornamento della vista, il disegno della scena e i ridisegni di prato, tribune, cartelloni, traccia, cursore e istruzione. `pose_nuove_barra` conta le pose inviate alla rasterizzazione durante il movimento della barra. Nei primi 0,8 s il gioco prepara al massimo una posa per atleta a ogni fotogramma. Una divisa con riflesso animato o un cambio di dimensioni può richiedere nuove pose anche dopo l’ingresso.

Il 15/12/2026 abbiamo confrontato `53858cf` con il percorso mobile su Linux x86-64, AMD EPYC 9V74, Godot 4.7.2 senza schermo. Quattro serie alternate per versione, 480 × 216, stadio 5 pieno, 97 fotogrammi della barra per scena. Ogni colonna riporta la mediana delle quattro misure corrispondenti in millisecondi. Una prova della versione di partenza si è interrotta prima del primo campione ed è stata ripetuta.

| Scena | Meteo | Mediana prima | Mediana mobile | p95 prima | p95 mobile |
| --- | --- | ---: | ---: | ---: | ---: |
| Tuffo conteso | Sole | 3,64 | 0,36 | 5,11 | 0,53 |
| Salto in corsa | Sole | 3,60 | 0,38 | 4,61 | 0,50 |
| Tuffo singolo | Sole | 3,15 | 0,31 | 3,85 | 0,38 |
| Salto da fermo | Sole | 1,40 | 0,24 | 2,24 | 0,31 |
| Tuffo conteso | Pioggia | 3,57 | 0,36 | 4,97 | 0,48 |
| Salto in corsa | Pioggia | 3,62 | 0,39 | 4,85 | 0,54 |
| Tuffo singolo | Pioggia | 3,12 | 0,31 | 3,94 | 0,39 |
| Salto da fermo | Pioggia | 1,35 | 0,24 | 1,82 | 0,31 |

Nelle 32 scene mobili il contatore di pose nuove durante la barra è rimasto a zero. Il primo fotogramma del tuffo conteso con sole resta costoso (29,19 → 29,50 ms). Dopo la presa, il p95 del disegno dell’esito passa da 6,31 a 6,83 ms nello stesso caso. Questi tempi misurano il lavoro degli script. Per valutare la fluidità e la risposta al tocco servono le misure sul telefono.

#### Costo delle tribune

Per ripetere la misura degli script di disegno in uno stadio di livello 5 pieno, usare `misura-stacchi.gd` del ramo in prova. Il disegno dei cartelloni era compreso in quello delle tribune fino a #257. Ora lo strumento somma anche il tempo della fascia separata. Dalla radice del progetto eseguire

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tools/grafica/misura-stacchi.gd
```

Le righe `STACCO` separano il primo disegno, la barra e l’esito. `barra_ms` comprende anche i due strati disegnati a parte, prato e sfondo. `di_cui_sfondo_ms` è la quota dello sfondo già inclusa nel totale. Il salto da fermo permette di verificare il caso in cui lo sfondo rimane fermo.

Su Linux con Godot 4.7.2 senza schermo, quattro serie con ordine alternato e altri test in esecuzione hanno dato questi tempi indicativi. Entrambe le versioni includono la modifica #255 e la rimozione delle segnalazioni. Ogni valore è la mediana delle quattro mediane di `barra_ms` su 97 fotogrammi per scena.

| Scena | Meteo | Prima | Con i calcoli per fila |
| --- | --- | ---: | ---: |
| Tuffo conteso | Sole | 12,23 ms | 8,45 ms |
| Salto in corsa | Sole | 10,51 ms | 7,34 ms |
| Tuffo conteso | Pioggia | 10,68 ms | 7,29 ms |
| Salto in corsa | Pioggia | 11,07 ms | 8,11 ms |

#### Scorrimento di tribune e cartelloni, riuso delle pose

Confronto con #257 (`8ca9b4f`) su Linux x86-64, Godot 4.7.2 senza schermo, quattro serie alternate per versione con altri test in esecuzione. Per ogni combinazione si riportano la mediana delle quattro mediane di `barra_ms` e la mediana dei quattro p95. Ogni prova copre 97 fotogrammi della barra in uno stadio di livello 5 pieno, con passo fisso di 1/60 s.

| Scena | Meteo | Mediana #257 | Mediana nuova | p95 #257 | p95 nuovo |
| --- | --- | ---: | ---: | ---: | ---: |
| Tuffo conteso | Sole | 7,48 ms | 4,50 ms | 9,35 ms | 6,02 ms |
| Salto in corsa | Sole | 7,37 ms | 4,29 ms | 9,39 ms | 6,04 ms |
| Salto da fermo | Sole | 2,33 ms | 1,54 ms | 2,89 ms | 2,26 ms |
| Tuffo singolo | Sole | 6,05 ms | 3,66 ms | 8,62 ms | 5,43 ms |
| Tuffo conteso | Pioggia | 7,53 ms | 4,13 ms | 11,54 ms | 5,71 ms |
| Salto in corsa | Pioggia | 7,56 ms | 4,30 ms | 9,25 ms | 5,90 ms |
| Salto da fermo | Pioggia | 2,29 ms | 1,59 ms | 2,68 ms | 2,49 ms |
| Tuffo singolo | Pioggia | 5,17 ms | 3,62 ms | 8,27 ms | 5,46 ms |

Il primo disegno precede la barra e resta variabile. Nel primo tuffo conteso la mediana di `primo_ms` passa da 44,15 a 35,02 ms con il sole e da 22,05 a 25,83 ms con la pioggia. La prova misura il lavoro degli script. GPU, presentazione sul display e risposta al tocco richiedono la prova dell'APK sul dispositivo. Verificare anche la scelta a 30 FPS e il ritorno al limite del campo dopo la presa.

## Attribuire i picchi

- **Rendering e presentazione.** Il diario misura il tempo monotono fra segnali `frame_post_draw` di Godot. Per Android usare Perfetto con scheduling, frequenze, tracce del buffer grafico e FrameTimeline quando il layer dell’app è coperto. FrameTimeline richiede Android 12 o successivo e la documentazione segnala un limite per SurfaceView. Verificare che gli eventi della superficie del gioco siano presenti prima di pubblicare tempi di presentazione. Su iOS usare Instruments sul render loop e sulle tracce disponibili per il backend attivo. [Perfetto FrameTimeline](https://perfetto.dev/docs/data-sources/frametimeline) · [Apple, Understanding hitches in your app](https://developer.apple.com/documentation/xcode/understanding-hitches-in-your-app)
- **CPU e GPU.** Usare i tempi script del diario per motore, HUD, omini, strati ed effetti e il massimo di ogni fase con il relativo timestamp. Per distinguere esecuzione CPU da attesa, controllare thread principale, thread di rendering e driver in Perfetto o Time Profiler. Usare Godot Debugger per i callback GDScript in una replica dedicata. Per GPU usare il profiler supportato dall’API, dal driver e dal dispositivo. Con Compatibility, annotare eventuali catture OpenGL ES via ANGLE separatamente e indicare “n/d” quando manca la misura GPU sul driver effettivo. [Godot CPU](https://docs.godotengine.org/en/4.7/tutorials/performance/cpu_optimization.html) · [Godot Debugger](https://docs.godotengine.org/en/4.7/tutorials/scripting/debug/debugger_panel.html) · [Android GPU Inspector](https://developer.android.com/agi)
- **Risorse.** Salvare heap, risorse vive, nodi, oggetti e stime del renderer ai checkpoint. Il campo `scena_memoria` indica la scena presente durante la lettura del contatore, anche al cambio scena. Completare con PSS/RSS da `adb shell dumpsys meminfo <pacchetto>` oppure con footprint e Allocations su iOS. Per creazioni e distruzioni usare le allocazioni native osservabili da Perfetto/heapprofd o Instruments. Il diario conta le creazioni di texture degli omini, le espulsioni logiche dalla loro cache e le ricostruzioni del pubblico. La differenza fra due conteggi di risorse vive è un saldo. Per un conteggio esatto delle creazioni e dei rilasci di un’altra classe Godot, aggiungere marcatori di vita a quella classe e riportarne la copertura. [Android Game Performance](https://developer.android.com/games/optimize/gameperformance)
- **Primo utilizzo.** Allineare il massimo d’intervallo, `clic_us`, i callback sopra 4,5 ms e le fasi di avvio agli eventi osservati. I marcatori del diario sono nel clock monotono di Godot. Per allineare la traccia nativa usare anche un evento comune, ad esempio il tocco su Gioca o il ritorno al titolo. I contatori di scena, pubblico e pose sono cumulativi per visita. Una posa differita può generare più miss e una posa dinamica può creare una texture senza interrogare la cache. Il costo di invio dell’atlante misura la durata della chiamata lato CPU.

Per ogni intervento selezionare un picco tracciato e dichiarare quale misura deve migliorare. Per il pubblico confrontare il costo complessivo e dove ricade tra caricamento e gioco, mantenendo MultiMesh. Per shader ed effetti verificare il primo uso anche su un processo freddo e misurare quanto costa anticiparlo. Per pose e navigazione, confrontare i miss, le nuove texture e i singoli callback a parità di input. Per lo zoom confrontare i ridisegni per strato prima di valutare il budget di 9.000 µs. Verificare che l’intervento conservi input, resa degli effetti, regole e risultati del motore. Confrontare i tempi e la memoria insieme alla prova termica prima di integrare.

## Riferimento iniziale

Il C3 citato nella revisione conta 3.570 intervalli, 44,8 FPS medi, 22,32 ms di media, p50 di 21,91 ms, p95 di 32,01 ms e p99 di 37,63 ms. Il massimo a regime è 132,68 ms. Gli intervalli oltre 16,67, 20 e 33,33 ms sono rispettivamente 2.929, 2.189 e 148. Il campione proviene da Linux con Mesa llvmpipe. [Audit di riferimento](AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md#c3-integrato-3570-intervalli-a-regime)

Il diario e il riepilogo possono essere collaudati sullo stesso renderer. I valori di presentazione, GPU, temperatura e memoria su Android e iOS richiedono le prove in matrice.

## Collaudo Linux del diario

Una sessione su Godot 4.7.2, Compatibility e llvmpipe è partita da un profilo temporaneo e ha aperto tre partite veloci nello stesso processo. Il campione ha usato seme 2026, stadio 5, neve e riempimento al 100%, con 3.010 istanze del pubblico a ogni accesso. I tempi registrati per la prima ricostruzione di ogni partita sono in millisecondi.

| Accesso | Ricostruzione | Celle e posti | Invio atlante lato CPU | Buffer istanze |
| --- | ---: | ---: | ---: | ---: |
| 1 | 591,4 | 544,8 | 3,9 | 42,8 |
| 2 | 600,2 | 590,5 | 2,6 | 7,1 |
| 3 | 540,7 | 531,4 | 2,4 | 6,8 |

Celle e posti hanno assorbito tra il 92% e il 98% del tempo misurato in ciascuna ricostruzione. Il carico concorrente sul computer e l’uso di un renderer software limitano l’interpretazione dei valori assoluti. La prima verifica su telefono deve stabilire se la stessa fase pesa sul thread principale e in quale fotogramma cade rispetto alla presentazione.

## Simula meta e Salta difesa

Con Godot 4.7.2, dalla radice dopo l'importazione, eseguire `godot --headless --path . --script res://tools/diagnostica/misura-possessi.gd -- 2000`. La prova usa due rose di livello 60 e alterna le quattro difficoltà. Per la meta alterna anche chi riceve. Per la difesa si parte dal disco in mano agli avversari. I tempi riguardano il comando, esclusi il disegno, il salvataggio e l'attesa del fotogramma successivo.

Il 14/12/2026 su Linux senza schermo, con altri test attivi, 2.000 mete hanno richiesto 2,03 ms di mediana, 5,97 ms al p95 e 22,89 ms al massimo. Per 2.000 difese i rispettivi valori sono 1,45 ms, 3,05 ms e 20,21 ms. Non sono tempi misurati su Android.

Nei primi 200 semi confrontati con il motore di #259 la mediana del comando per una meta passa da 924,6 a 2,25 ms in una prova separata. In media i lanci passano da 7,71 a 7,46, le perdite di possesso da 1,39 a 1,42 e i blocchi da 0,89 a 0,88. Chi riceve il pull segna nel 55% e nel 57% dei casi. Il campione serve a individuare scostamenti macroscopici e non dimostra l'equilibrio su tutte le rose.
