# Audit delle prestazioni di Pixel Ultimate

La [procedura di benchmark mobile](BENCHMARK-MOBILE.md) descrive il diario per le partite giocate e la matrice per Android e iOS.

Il [confronto dei caricamenti di 11 schermate su Linux](CARICAMENTI-LINUX.md) riporta i risultati fino alla revisione `5941481`.

## Quinto passaggio: motore, Carriera, salvataggi e affidabilità

Confronta `4a9ccbe` (base, la `main` dopo il volo del pull) con le modifiche del ramo. Regola del passaggio: **stesso risultato bit per bit, meno lavoro**. Ambiente: Linux x86-64 a 4 core, binario editor di Godot 4.7.2, nessuna GPU (llvmpipe). Nessun telefono: contano i rapporti fra prima e dopo, non i millisecondi assoluti.

### Dove andava il tempo

- **Partita**: il motore ricalcolava distanze e posizioni per ogni coppia di giocatori; `MathJs.hypot` ed `exp` pagavano sempre il percorso generale.
- **Carriera**: Overall e potenza scorrevano dizionari di pesi e ordinavano la rosa intera per trovarne i sette migliori; il mercato delle avversarie cercava i giocatori prima di guardare se il club poteva permetterseli.
- **Torneo a 16**: il sorteggio provava le combinazioni dei gironi ricalcolando ogni volta tutte le somme.
- **Pacchetti di Ultimate Team**: per ogni carta estratta si metteva in ordine tutto il catalogo (oltre 4.000 giocatori) per usarne cinque.
- **Salvataggi**: lo stato della carriera veniva copiato più volte sia in scrittura sia in lettura.
- Il disegno per fotogramma non ha mostrato lavoro inutile da togliere: non è stato toccato.

### Interventi

| Intervento | File |
| --- | --- |
| Percorsi rapidi per `hypot` ed `exp`; posizioni lette una volta in `separate`; prefiltro sulle distanze in `spread_from` e `away_from`; uscite anticipate in `move_to`, `ath_bonus`, `hero_slow` | `nucleo/math_js.gd`, `motore/sistemi/` |
| `Overall.rate` con le somme scritte per esteso; `Potenza.pick_seven` senza ordinare tutta la rosa, usata anche dal motore | `motore/formule/`, `motore/sistemi/rose_sim.gd` |
| Mercato delle avversarie: prima le condizioni economiche, poi la ricerca | `dominio/carriera/mercato_ia.gd` |
| Sorteggio dei gironi con somme parziali e rami scartati appena superano il migliore | `dominio/campionati/torneo16.gd` |
| `CarteUt.real_pick`: una passata che tiene i cinque più vicini | `dominio/ultimate_team/carte_ut.gd` |
| Codifica e decodifica dei salvataggi senza copie inutili; `Js.interi` tocca solo i decimali | `servizi/salvataggi/salvataggi.gd`, `servizi/carriera/archivio_carriera.gd`, `nucleo/js.gd` |

### Risultati misurati

| Operazione | Prima | Dopo | Variazione |
| --- | --- | --- | --- |
| Un passo del motore (12 partite automatiche) | 394–558 µs | 288–414 µs | da −25% a −30% |
| Prova di parità «Equilibrio degli schemi» (centinaia di partite, un'esecuzione, i due processi insieme e con la stessa pausa in mezzo) | 1510 s | 1165 s | almeno −23% |
| Carriera: simula una partita, media di tre carriere | 35 / 68 / 49 ms | 21–25 / 41–46 / 27–30 ms | circa −35% |
| Carriera: nuova stagione, media | 873 / 864 / 1370 ms | 583–658 / 556–647 / 914–1008 ms | circa −30% |
| Carriera: turno dell'EUCF, media | 246–261 ms | 99–124 ms | circa −55% |
| Salvataggio di una carriera (1 / 5 stagioni) | 156–173 / 297–308 ms | 100–104 / 171 ms | circa −40% |
| Caricamento di una carriera (1 / 5 stagioni) | 144–154 / 286–300 ms | 48 / 84–86 ms | circa −70% |
| Sorteggio di un torneo a 16 | 132 ms | 7,8 ms | −94% |
| Apertura di un pacchetto, media (massimo) | 57 (147) ms | 6,5 (16) ms | −89% |
| Partita con la grafica su llvmpipe: motore per fotogramma | 621 µs | 553 µs | −11% |

Apertura delle schermate con `misura-menu.gd` (finestra 844 × 390, processi prima e dopo in contemporanea su core distinti e scambiati a ogni replica): **nessun cambiamento dimostrato**. Tempo alla prima immagine, mediane:

| Schermata | Prima apertura (prima → dopo) | Ritorno (prima → dopo) | Repliche |
| --- | --- | --- | --- |
| Partita veloce | 634 → 616 ms | 46 → 36 ms | 11 (ritorno: 15 aperture) |
| Torneo | 1033 → 1036 ms | 45 → 44 ms | 5 |
| Ultimate Team | 527 → 529 ms | 39 → 39 ms | 1 |
| Carriera: Rosa | 785 → 785 ms | 53 → 58 ms | 3 |
| Carriera: Mercato | 1021 → 962 ms | 70 → 65 ms | 3 |
| Carriera: Campionato | 757 → 747 ms | 82 → 84 ms | 3 |

Le prime aperture qui comprendono la compilazione degli script: nell'app esportata sono più brevi.

### Come si è verificato che il gioco è lo stesso

- 12 partite automatiche con semi, difficoltà e meteo diversi: impronta dello stato identica a ogni confronto.
- Tre carriere simulate per più stagioni, con mercato, EUCF e nuova stagione: impronta finale identica.
- Pacchetti, squadra e tornei di Ultimate Team con semi fissi: impronta identica.
- Salvataggi: file identici salvo l'ora; quelli scritti prima si leggono con il codice nuovo e viceversa; troncati, alterati o vuoti si recuperano dalla copia.
- `tests/unita/test_calcoli_veloci.gd` confronta ogni calcolo riscritto con la sua versione semplice.

### Difetti trovati e corretti

- **Uscita dalla Carriera**: «Menu principale» e Indietro azzeravano la carriera prima che il titolo fosse caricato. Un altro tocco in quell'attimo trovava dati mancanti. Ora la carriera si chiude nel callback di `Navigazione.apri`, al cambio di schermata.
- **Pannelli e finestre**: il calcolo rinviato dell'altezza non parte più se nel frattempo si è usciti dalla schermata.
- **La tua squadra**: un nodo restava orfano se la schermata si apriva senza una collezione.
- **Test**: `tests/esegui.gd` aspetta gli autoload; lanciando un file da solo alcuni controlli fallivano per questo.

I primi due sono usciti da una prova a tocchi casuali (circa 8.000 tocchi in 10 giri, con doppi tocchi, Indietro e uscite dall'app); dopo le correzioni nessun errore.

### Non applicato, e perché

| Proposta | Motivo |
| --- | --- |
| Togliere la rilettura di verifica dopo ogni salvataggio | Costa, ma protegge dai file scritti male: l'affidabilità vale di più |
| Salvare la carriera in un thread | Lo stato cambia mentre si scrive: servirebbe una copia completa, e un'uscita dall'app nel mezzo sarebbe più rischiosa |
| Spezzare le funzioni lunghe del motore | Seguono una per una quelle della PWA: dividerle renderebbe più difficile la parità senza un guadagno |
| Pool di oggetti, C++ o GDExtension | Il profilo non mostra più un punto dominante |

### Problemi residui

- Nessuna misura su Android e iOS: procedura in fondo al documento.
- La nuova stagione resta l'operazione più lunga (0,6–1 s su questa macchina); gira già in un thread con l'attesa a schermo.
- Il primo fotogramma della partita resta il più lento, come nel quarto passaggio.

## Quarto passaggio: calcoli ripetuti, dati e partita

Questa iterazione confronta `dc78c45` (base, la `main` dopo il terzo passaggio) con le modifiche del ramo, sulla **build esportata** (template release di Godot 4.7.2, `script_export_mode=2`) per il percorso dell'utente e sul binario editor per le microprove e la partita. Ambiente: Linux x86-64 a 4 core, Xvfb, Compatibility su Mesa llvmpipe, `LP_NUM_THREADS=2`, 844 × 390, audio Dummy. Telefoni Android e iPhone non sono stati usati: i valori assoluti di un telefono saranno diversi, i rapporti fra base e ramo sono la parte utile.

### Dove andava il tempo

- **Torneo e Ultimate Team** (circa 6,8 e 5,9 s per essere completi) e **Partita veloce** passavano quasi tutto il tempo a generare le rose dei 236 club e i 4.149 giocatori del catalogo. Il cuore è `StatisticheDaOverall.ut_stats`: una bisezione di 26 passi per giocatore, ognuno con 14 statistiche arrotondate, chiamata decine di migliaia di volte. Il risultato dipende solo da dati, codice e stagione 1, ma si ricalcolava a ogni avvio.
- `Rng.prossimo()` e `Js.hash_str` emulavano l'aritmetica a 32 bit di JavaScript con chiamate di funzione per ogni operazione.
- In partita, a regime, lo script costa 2-4 ms per fotogramma (motore 1,1 ms, disegno 2,6 ms di media) e il gioco resta a 59-60 fps anche su llvmpipe: non c'è un collo di bottiglia continuo. Il costo si concentra nel primo fotogramma: tabelle dati, atlante del pubblico, scenografia e campo.
- La lettura delle tabelle dati (`Dati.decodifica`) chiamava una funzione per ogni numero dei file: sugli stemmi la decodifica costava più della lettura del JSON.

### Interventi

| Intervento | File | Effetto |
| --- | --- | --- |
| `ut_stats` con tabelle di indici e pesi preparate una volta (all'avvio della classe, quindi sicure anche dal thread di `Precocita`) e arrotondamento in linea; stessa bisezione, stesso ordine dei calcoli e delle estrazioni | `motore/formule/statistiche_da_overall.gd` | Stesse statistiche bit per bit, meno della metà del tempo |
| `Rng.prossimo()` e `Js.hash_str` in aritmetica a 32 bit diretta | `nucleo/rng.gd`, `nucleo/js.gd` | Stessa sequenza mulberry32 e stessi hash; 100.000 estrazioni passano da 175 a 42 ms |
| `GiocatoriVeri.name_key` ricorda le chiavi già calcolate | `dominio/campionati/giocatori_veri.gd` | Il catalogo non ripete la normalizzazione dei nomi |
| Rosa e forza di Partita veloce in `Mondo.q_roster` / `Mondo.q_power`, la stessa funzione per il gioco e per la build | `dominio/campionati/mondo.gd`, `app/schermate/partita_veloce.gd` | Un solo punto per il calcolo, usato anche da `CalcoliPronti` |
| **Calcoli pronti**: la CI calcola dopo l'importazione le forze dei club (stagione 1) e il catalogo di Ultimate Team e li mette nel pacchetto (`dati/calcolati/`, `store_var` compresso). Il gioco li usa solo se commit della build e regole coincidono; altrimenti calcola come prima | `servizi/calcoli/calcoli_pronti.gd`, `tools/calcoli-pronti.gd`, `export_presets.cfg`, workflow Android e iOS | Torneo, Ultimate Team e Partita veloce non ricalcolano più a ogni avvio |
| Il catalogo pronto si legge in un `WorkerThreadPool`, senza fermare il disegno | `app/modalita/ultimate_team.gd`, `dominio/ultimate_team/carte_ut.gd`, `app/schermate/ut_modalita.gd`, `app/schermate/ut_pacchetto.gd` | 30 ms di lettura fuori dal thread principale |
| I precaricamenti previsti per la schermata corrente passano sempre prima della compilazione anticipata | `app/navigazione/navigazione.gd` | Corregge la prima immagine di Partita veloce, rallentata nel terzo passaggio |
| `Dati.decodifica` tratta interi e testi nel ciclo, senza una chiamata per valore | `dati/dati.gd` | Stesse tabelle bit per bit, decodifica circa un terzo più rapida |

Ogni intervento è stato verificato con impronte SHA-256 di `var_to_bytes` prima e dopo: catalogo completo, forze dei 236 club, 20.000 chiamate di `ut_stats`, 100.000 valori del generatore, chiavi dei nomi e tutte le tabelle dati. Sono identiche. `tests/unita/test_calcoli_pronti.gd` confronta i file riletti con il calcolo e verifica che commit, regole o file diversi vengano ignorati.

### Risultati misurati

Ambiente: Linux x86-64 a 4 core, Xvfb, Compatibility su Mesa llvmpipe, `LP_NUM_THREADS=2`, finestra 844 × 390, audio Dummy. Template release di Godot 4.7.2 con `script_export_mode=2`. Base: commit `dc78c45`. Nuova: ramo `claude/gifted-thompson-ub9xp8`, commit `50cfa0a`. Per ogni build: cinque percorsi utente dopo un riscaldamento della cache e cinque avvii a freddo con profilo vuoto. Le repliche sono state fatte a blocchi (prima tutte di una build, poi dell'altra), non alternate. La macchina è rallentata nel corso delle misure: per esempio «Carriera, home» è passata da 162 a 226 ms sulla stessa build. Per questo le differenze piccole vanno lette come rumore. Nessun dispositivo fisico.

Tempi in millisecondi, mediane di cinque repliche, tra parentesi minimo e massimo. *Visibile* è la schermata disegnata. *Interattiva* è la schermata pronta a ricevere comandi. *Completa* è la fine del lavoro in corso: per il Torneo le forze dei club, per Ultimate Team il catalogo, per le altre schermate nessun lavoro in sospeso.

| Schermata | Base | Nuova | Variazione | Lettura |
| --- | --- | --- | --- | --- |
| Partita veloce, prima immagine | 158 (61–216) | 52 (52–60) | −67% | netto: intervalli separati |
| Partita veloce, comandi utilizzabili | 765 (693–822) | 237 (218–262) | −69% | netto: intervalli separati |
| Torneo, completa | 6119 (5582–6660) | 954 (921–1013) | −84% | netto: intervalli separati |
| Ultimate Team, completa | 5486 (5160–5857) | 112 (96–124) | −98% | netto: intervalli separati |
| Torneo, visibile | 42 (39–48) | 49 (45–53) | +15% (+6 ms) | differenza piccola, da ricontrollare |
| Ultimate Team, visibile | 53 (40–58) | 46 (38–56) | −13% | rumore |
| Dal titolo: Carriera / Torneo / UT / Partita, visibile | 65 / 36 / 37 / 61 | 70 / 37 / 35 / 66 | +8 / +4 / −5 / +9% | rumore: intervalli sovrapposti |
| Guida, visibile | 105 (86–118) | 88 (75–101) | −17% | rumore |
| Carriera, nove schermate | | | tra −16% e +26% | intervalli sovrapposti: nessun cambiamento dimostrato |

Avvio a freddo, cinque processi per build con profilo vuoto:

| Misura | Base | Nuova | Variazione |
| --- | --- | --- | --- |
| Pronta (`ready`) | 1482 (1450–1676) | 1444 (1291–1629) | −3%, entro il rumore |
| Primo disegno | 2277 (2194–2551) | 2222 (2041–2506) | −2%, entro il rumore |
| Memoria residente (RSS) | 327 MB | 327 MB | invariata |

La build release non riporta heap e picco (0,0 MB in entrambe le build): questi valori non si usano.

Fotogrammi del percorso: non sono confrontabili. Il conteggio dipende dalla durata del percorso, che cambia con i tempi di attesa (base 1585–1696 fotogrammi, nuova 1080–1162). Le mediane sono p50 16,3 → 14,9 ms, p95 31,0 → 28,3 ms, p99 60,6 → 70,4 ms, e i fotogrammi sopra 50 ms passano da 37 a 24. I segnali sono misti, quindi non li uso come prova.

**Sono buoni numeri?** Sì per Torneo, Ultimate Team e Partita veloce. Sul resto non c'è un miglioramento dimostrato, né una regressione.

- **Torneo e Ultimate Team:** il tempo fino ai dati pronti scende dell'84% e del 98%, con intervalli che non si toccano. È il risultato più solido e conferma che forze dei club e catalogo, preparati nella build, evitano il ricalcolo a ogni avvio.
- **Partita veloce:** prima immagine e comandi utilizzabili scendono di circa due terzi. Il guadagno deriva dai calcoli pronti (rose e forze non si ricalcolano più a ogni avvio) e dalla precedenza dei precaricamenti. Le misure non separano i due effetti.
- **Avvio:** invariato entro il rumore, come atteso, perché non era l'obiettivo di questo passaggio.
- **Limiti:** misure su llvmpipe, nessun telefono; repliche a blocchi; fotogrammi non confrontabili.

### Non applicato, e perché

| Proposta | Motivo |
| --- | --- |
| Precompilare shader e pipeline | Il renderer Compatibility non ha ubershader, precompilazione delle pipeline né shader baker; la documentazione consiglia solo di mostrare ogni materiale una volta durante il caricamento, cosa che fanno già il riscaldamento dei font e l'atlante del pubblico |
| Swappy, Thermal API, ADPF su Android | Richiedono codice nativo o un plugin: dipendenza esterna senza misure su un telefono |
| Cambiare renderer (Mobile/Vulkan) | Nessun benchmark su dispositivi reali; resta aperto alla convalida G1 |
| Cache del risultato in `user://` | Tocca il contratto dei salvataggi e lascia lento il primo avvio; i dati pronti nella build coprono anche il primo |
| Dati calcolati salvati in Git | Andrebbero rigenerati a mano a ogni modifica di rose o formule; la CI li ricava dal commit |
| Atlante del pubblico conservato fra una partita e l'altra | Dipende da colori delle squadre, luce e stadio; 40-90 ms una volta per partita, dietro lo stacco iniziale. Il rischio di un pixel diverso non vale il guadagno |
| Pool di oggetti, C++ o GDExtension | Il profilo a regime non mostra allocazioni o funzioni calde che li giustifichino |
| Ridurre FPS, frequenza della fisica, fotogrammi o qualità | Vietato: cambierebbe il gioco |

### Problemi residui

- Senza `build_info.json` (sviluppo, collaudo, esportazioni a mano) i calcoli pronti restano spenti e i tempi sono quelli del ricalcolo, già più rapido di prima.
- Le forze delle anteprime della carriera (seme `preview|`) dipendono dallo stato della carriera e si calcolano ancora a passi.
- Il primo fotogramma della partita resta il punto più lento (atlante del pubblico, scenografia, campo): è dietro lo stacco iniziale, ma su un telefono economico può valere qualche centinaio di millisecondi.
- Il conteggio dei fotogrammi del percorso non si può confrontare fra due build: servirebbe un percorso con tempi di attesa fissi.
- Le repliche sono state fatte a blocchi. La prossima misura va alternata (base, nuova, base, nuova) per separare il codice dal rumore della macchina.
- Torneo, prima schermata: +6 ms, da ricontrollare con repliche alternate.
- Tutte le misure sono su llvmpipe: la verifica su Android e iOS segue la procedura in fondo a questo documento.

## Terzo passaggio: avvio dell'app e compilazione degli script

Questa iterazione confronta `1f4c710` (base) con le modifiche del ramo e misura la **build esportata** (template release di Godot 4.7.2, `script_export_mode=2`), non l'editor. Linux x86-64, Xvfb, Compatibility su Mesa llvmpipe, `LP_NUM_THREADS=2`, 844 × 390, audio Dummy. Le misure sono state raccolte su Linux. Telefoni Android e iPhone non sono stati usati.

### Cosa costa davvero l'avvio

- Il motore vuoto, con lo stesso template, è pronto in circa 330 ms con 32 MB di heap. Il gioco esportato disegnava il titolo dopo circa 2,0–2,5 s con un profilo già usato e dopo 3,1–3,8 s con un profilo nuovo. La differenza di circa 1,7–2 s è codice del gioco, non del motore.
- Gli script esportati sono token binari: GDScript li **compila a ogni avvio**, la prima volta che servono. `GDScriptCache::get_full_script` tiene un mutex globale per tutta la compilazione, dipendenze comprese, quindi un caricamento a thread che compila blocca anche il thread principale che chiede un altro script ([gdscript_cache.cpp, 4.7.2](https://github.com/godotengine/godot/blob/4.7.2-stable/modules/gdscript/gdscript_cache.cpp)).
- Un riferimento a una `class_name`, anche solo come tipo, carica e compila tutta la chiusura delle sue dipendenze. Il grafo ha tre grandi cicli: dominio (34 script, 7.731 righe), grafica (35 script, 9.874 righe) e motore (26 script, 6.800 righe). Il titolo citava `PartitaApp` e `PremiApp`, e attraverso `ArchivioCarriera` anche `Allenatore` e `AvvioCarriera`: compilava la partita, Ultimate Team e quasi tutto il dominio della carriera prima di comparire. Nel binario editor la sola `main.tscn` costava 2.293 ms.

### Interventi

| Intervento | File | Effetto voluto |
| --- | --- | --- |
| Il titolo imposta `PartitaApp` per percorso e legge le novità dei premi con `Premi.novita(RegistroPremi.carica(), …)`, la stessa funzione che usava `PremiApp.stato()` | `app/main.gd` | Il titolo non compila più la partita né Ultimate Team |
| `ArchivioCarriera` raggiunge `Allenatore` e `AvvioCarriera` per percorso, solo quando scrive uno slot o completa una rosa vecchia | `servizi/carriera/archivio_carriera.gd` | L'elenco degli slot non compila il dominio della carriera |
| `ReteApp` conserva il trasporto HTTP e lo passa a `UtApp.online` solo se Ultimate Team è già caricato; altrimenti `UtApp` lo prende quando nasce | `app/modalita/rete.gd`, `app/modalita/ultimate_team.gd` | `ReteApp.collega()` non compila Ultimate Team all'avvio. Le prove restano senza rete come prima |
| Compilazione anticipata in sottofondo, uno script alla volta, dopo il primo disegno e solo quando il caricatore è libero | `app/navigazione/navigazione.gd` | Il lavoro tolto dall'avvio si sposta nei momenti di attesa, a passi brevi, invece di cadere sul primo clic |

La compilazione anticipata segue l'ordine dei livelli dell'architettura (`nucleo`, `dati`, `motore`, `servizi`, `grafica`, poi `interfaccia` e `app`) e prende l'elenco da `ProjectSettings.get_global_class_list()`. Dopo i livelli di base lascia passare i precaricamenti previsti per la schermata corrente, poi compila il resto. Si ferma durante una richiesta di schermata, un cambio di scena, un caricamento in corso e per tutta la partita. È spenta senza schermo; il collaudo la accende in `test_compilazione_anticipata`. Non cambia scene, risorse, animazioni, disegno né simulazione: anticipa solo una compilazione che sarebbe comunque avvenuta.

### Il ciclo del dominio non fa da punto di partenza

Con il dominio fra i livelli da compilare, aprendo una carriera Godot 4.7.2 terminava all'uscita con `double free or corruption (fasttop)`. Bisezione sui percorsi esportati:

- il crash compare entrando nel ciclo del dominio da `allenatore.gd`, `stagione.gd`, `cruscotto.gd` o `partita_carriera.gd`, e non partendo da `app/schermate/carriera_slot.gd`;
- serve aprire una carriera dopo la compilazione; senza grafica non si è riprodotto;
- si ripete anche con un `load()` sincrono sul thread principale, quindi dipende dal punto di ingresso nel ciclo e non dai thread;
- non dipende dalla modifica ad `ArchivioCarriera`.

Il dominio quindi si compila insieme agli script di servizi, interfaccia e app che lo usano, come senza compilazione anticipata. Con questa regola 3 + 3 percorsi completi sul template release e 2 nel binario editor sono usciti con codice 0. Per riprodurre il difetto: aggiungere `"dominio"` a `LIVELLI` dopo `"motore"`, esportare con grafica attiva, attendere la fine della compilazione sul titolo, aprire una carriera dalla schermata degli slot fino a «Home carriera» e chiudere il gioco. Va segnalato a Godot con un progetto minimo, quando sarà possibile isolarlo.

### Risultati misurati

Percorso dell'utente sulla build esportata, con profilo già usato e pause di 1 s: titolo, Partita veloce, partita, Torneo, Ultimate Team, carriera (slot, Home e sei sezioni), Guida. Mediane di 3 processi per variante, base → ramo. Tempi in ms dal comando.

| Passo | Prima immagine | Comandi utilizzabili | Lavoro finito |
| --- | ---: | ---: | ---: |
| Titolo disegnato, dall'avvio del processo | 2.083 → 1.323 | | |
| Partita veloce | 44 → 136 | 794 → 750 | 794 → 750 |
| Partita, dal pulsante Gioca | 36 → 31 | | |
| Torneo | 44 → 40 | | 6.745 → 6.804 |
| Ultimate Team | 83 → 47 | | 5.895 → 5.909 |
| Home carriera | 166 → 180 | | |
| Società | 107 → 68 | | |
| Allenamento | 111 → 77 | | |
| Rosa | 48 → 58 | | 90 → 130 |
| Mercato | 58 → 53 | | 318 → 287 |
| Guida | 101 → 93 | | 761 → 747 |

| Fotogrammi sul percorso | Base | Ramo |
| --- | ---: | ---: |
| Intervalli registrati | 1.729 | 1.681 |
| p50 / p95 / p99 | 15,0 / 32,0 / 65,3 ms | 15,7 / 31,2 / 65,0 ms |
| Oltre 50 ms / oltre 100 ms | 38 / 5 | 41 / 7 |
| Massimo | 176 ms | 180 ms |

Altre misure dello stesso ambiente: con profilo già usato il gioco è pronto in 1,1–1,35 s invece di 1,8–2,1 s, con circa 298 MB di RSS invece di 341 MB sul titolo. Nel binario editor l'heap sul titolo scende da 96,6 a 69,6 MB.

Lettura: il guadagno sicuro è l'avvio, circa 0,76 s in meno al primo disegno del titolo e meno memoria finché non si apre una modalità. Con tre repliche le differenze di poche decine di millisecondi sulle schermate sono nel rumore di llvmpipe. La prima immagine di Partita veloce arriva più tardi (136 ms) perché in quel momento può essere in corso la compilazione di uno script del livello base, ma i comandi diventano utilizzabili prima (750 ms). Torneo e Ultimate Team non cambiano: il loro tempo è calcolo delle rose e del catalogo, non compilazione.

### Calcoli ripetuti a ogni avvio (proposta, non implementata)

Realizzata nel quarto passaggio con i dati pronti nella build invece di una cache in `user://` (sezione «Quarto passaggio» in cima). Il testo che segue resta come storia della decisione.

Torneo (circa 6,8 s), catalogo di Ultimate Team (circa 5,9 s) e forze di Partita veloce ricalcolano a ogni avvio dati che dipendono solo da dati, codice e stagione 1: le rose dei 236 club e i 4.149 giocatori. Nello stesso processo le forze restano già in memoria (`SchermataPartitaVeloce._forze`), il catalogo si ricostruisce. Conservare il risultato su disco eliminerebbe quasi tutto questo tempo dal secondo avvio in poi.

Non è stato fatto in questa iterazione perché tocca il contratto dei salvataggi (`docs/CONTRATTI.md`, «Salvataggi»: ogni file passa da `Salvataggi`) e va deciso in revisione:

- `Salvataggi` scrive JSON: i decimali tornano esatti, ma gli interi tornano decimali (7 → 7.0). Per un catalogo che deve restare identico bit per bit servirebbe un formato che conserva i tipi (`store_var`/`get_var`) o una normalizzazione verificata campo per campo.
- La chiave deve cambiare con il codice: versione e commit di `build_info.json`. Senza `build_info.json` (sviluppo e collaudo) la cache resterebbe spenta.
- È un file nuovo in `user://` che non è un salvataggio: si può cancellare in ogni momento e non va mai migrato. Il contratto andrebbe esteso con questa eccezione.
- Il collaudo dovrebbe confrontare con `var_to_bytes` il catalogo e le forze calcolati con quelli riletti, e verificare che una chiave diversa venga ignorata.

## Prima apertura di Mercato e Rosa

Il riferimento per questo passaggio è `7a4f907`. Le misure usano processi nuovi, profili temporanei, Compatibility su Mesa llvmpipe e una finestra di 844 × 390. Sono riportate le mediane di tre coppie A/B, con ordine alternato.

| Problema | Intervento |
| --- | --- |
| Le schermate di carriera importavano Guida, Impostazioni, Tutorial e modifica dell’allenatore durante il caricamento | Il guscio comune carica la Guida su richiesta. Le altre schermate ricevono la configurazione quando la loro scena è disponibile in Navigazione |
| L’apertura costruiva barra e colonna e le ricostruiva nello stesso giro | Gli aggiornamenti richiesti durante la costruzione del corpo vengono accorpati. Il primo aggiornamento usa già saldo e segnalini correnti |
| L’ordinamento della Rosa ricalcolava Overall, potenziale e stipendio durante i confronti | Le chiavi si calcolano una volta per giocatore. Restano gli stessi criteri di parità e lo stesso ordinamento stabile |
| La prima visita al Mercato salva lo stato del segnalino. Ogni riscrittura rianalizzava il salvataggio principale anche se era quello appena scritto dal gioco | L’impronta dell’intero file già verificato permette di riconoscere fino a sedici file. Se i byte cambiano, il gioco controlla di nuovo l’involucro prima della rotazione. Il file temporaneo viene verificato a ogni scrittura |

| Dal progetto | Interattiva a freddo, ms | Interattiva al ritorno, ms | Completa a freddo, ms |
| --- | ---: | ---: | ---: |
| Mercato | 1.673,5 → 1.158,9 | 144,3 → 109,8 | 2.751,7 → 2.242,8 |
| Rosa | 1.657,4 → 1.227,7 | 139,8 → 141,7 | 1.830,8 → 1.348,9 |

| Dal pacchetto esportato | Interattiva a freddo, ms | Interattiva al ritorno, ms | Completa a freddo, ms |
| --- | ---: | ---: | ---: |
| Mercato | 1.255,2 → 913,2 | 107,4 → 114,7 | 2.071,7 → 1.776,0 |
| Rosa | 1.010,6 → 880,6 | 159,6 → 85,9 | 1.235,1 → 976,3 |

Nel pacchetto, il tempo di preparazione della risorsa scende da 796,0 a 530,8 ms per Mercato. Per Rosa il costo di `_ready()` scende da 131,5 a 58,2 ms. Una cattura per schermata dopo il completamento mostra zero pixel diversi fra le due versioni.

Al completamento delle liste, i nodi restano 427 in Mercato e 345 in Rosa. L’heap Godot passa da 104,06 a 103,58 MiB in Mercato e da 100,03 a 99,56 MiB in Rosa. L’RSS scende da 446,54 a 438,90 MiB e da 445,60 a 436,56 MiB, rispettivamente.

Nella prova headless con 105 cambi schermata e dieci partite, il numero di nodi, oggetti e risorse della stessa scena resta stabile tra la seconda e la decima chiusura. L’heap dopo l’ultima chiusura passa da 117,49 a 116,64 MiB e l’RSS da 320,13 a 314,78 MiB. La prova usa un processo per versione.

Nella serie che isola il guscio e il riuso dell’espressione regolare dei ritratti, la risorsa di Mercato diventa disponibile in 1.077,7 → 620,6 ms e quella della Rosa in 1.030,2 → 708,2 ms. In Home carriera, `_ready()` scende da 80,5 a 41,2 ms, mentre l’interattività a freddo in quella serie passa da 2.045,2 a 2.203,2 ms.

Nelle microprove headless, riscrivere lo stesso slot passa da 150,21 a 116,48 ms su diciotto riscritture per versione. Ordinare la stessa rosa 1.500 volte passa da 1.653,00 a 377,57 ms, mediana di dieci campioni. Gli indici coincidono per tutti e sei i criteri. Il test di recupero altera un file già verificato mantenendone la lunghezza e controlla che resti fuori dalla rotazione.

L’esperimento che rimuove dal titolo le dipendenze usate dai comandi diagnostici riduce il primo avvio da 4.014,0 a 3.237,0 ms in cinque coppie. Nel percorso immediato dal titolo a Partita veloce, però, il tempo dal primo disegno del titolo a «Gioca» sale da 1.870,2 a 2.543,3 ms e il percorso fino al campo passa da 4.276,6 a 4.321,0 ms. L’esperimento resta fuori dalla modifica.

`npm test` passa 1.156 controlli Godot su 1.156 e `npm run test:rapido` ne passa 484 su 484. La parte Godot di `npm run test:completo` passa 1.178 controlli su 1.178, incluse le carriere di più stagioni e i passi lunghi del motore. I controlli mirati registrano 116 esiti positivi prima di un errore dell’allocatore alla chiusura del runner isolato. Una prova separata dei comandi contestuali di carriera termina regolarmente.

Il comando completo esce con codice 1 per le divergenze nei quattro riferimenti PWA `math_js`, `motore_finestre`, `motore_partite` e `comandi`, riprodotte su `7a4f907`, e per l’assenza del binario Chromium atteso da Playwright nel primo tentativo. Ripetendo le verifiche interessate con Chromium già presente nell’ambiente, passano il controllo dei riferimenti grafici, i 43 percorsi nel browser, l’impaginazione su sette risoluzioni e le prove di Overall e ritratti.

## Prima apertura dello stadio e risposta dei pulsanti

Il riferimento per questo passaggio è `2044342`. Come nella fase precedente, si misurano separatamente l'attesa della risorsa, l'interattività dei comandi e il primo fotogramma. [Guida Android sulle prestazioni dei giochi](https://developer.android.com/games/optimize/gameperformance?hl=it)

- La traccia a freddo mostra il caricamento di dipendenze di `partita.gd` prima del disegno. La Guida in pausa e la festa del titolo ora caricano i propri script alla prima apertura. In questo modo l’ingresso in campo evita quel lavoro.
- La selezione di Partita veloce conserva le rose già generate per le due squadre scelte anche quando la cache espelle una squadra durante il confronto delle forze. Se una rosa manca, il gioco la prepara con il percorso esistente. Difficoltà, durata e primo attacco aggiornano gli stili dei pulsanti e la nota sul posto.
- Partita veloce carica la scena di gioco in sottofondo appena si apre il menu. Il menu può caricarsi indipendentemente dallo script della partita. La configurazione delle rose passa alla partita quando la scena è disponibile.
- I pulsanti condividono le risorse dei cinque stili predefiniti. I controlli che cambiano i margini duplicano lo stile dello stato da personalizzare. La microprova su 1.000 pulsanti passa da 74,85 a 31,53 ms, mediana di dieci ripetizioni. Il callback di cambio difficoltà passa da 10,55 a 0,77 ms, mediana di sedici ripetizioni. Le due catture a 844 × 390 dopo la selezione hanno zero pixel diversi.

Il confronto usa tre processi per variante e alterna l’ordine A/B. Ogni processo usa directory XDG nuove, Compatibility su Mesa llvmpipe a 844 × 390, audio Dummy e limite di 60 FPS. Per Partita veloce, «Gioca abilitato» parte dall’apertura del menu e «Primo disegno» parte dal clic. Per lo stadio 5, il tempo parte dal cambio scena C3. I numeri sono mediane in millisecondi.

| Prova dal progetto | Gioca abilitato | Risorsa pronta | Primo disegno | p95 primi 30 intervalli | p95 a regime |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stadio 5, prima variante | — | 1.446,1 → 975,8 | 1.717,6 → 1.193,9 | 51,6 → 56,1 | 30,9 → 27,5 |
| Prima Partita veloce, con riuso delle rose | 2.877,1 → 2.705,0 | 0 → 0 | 199,0 → 193,2 | 52,5 → 48,8 | 38,5 → 40,5 |

La prima variante comprendeva il caricamento su richiesta e il riuso degli stili. Il precedente valore di 1.396 ms appartiene a un’altra serie A/B. Un confronto dal progetto fra le ultime due varianti, dopo aver disaccoppiato il menu dalla partita e anticipato il precaricamento, ha portato «Gioca abilitato» da 3.225,7 a 2.595,4 ms. Il tempo dal clic al primo disegno è passato da 211,1 a 234,4 ms.

Il pacchetto dati esportato in modalità debug, eseguito su Linux con la stessa procedura, dà queste mediane.

| Prova dal pacchetto | Gioca abilitato | Risorsa pronta | Primo disegno | p95 primi 30 intervalli | p95 a regime |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stadio 5 | — | 900,3 → 719,0 | 1.129,8 → 991,1 | 51,9 → 47,9 | 37,0 → 34,0 |
| Prima Partita veloce | 2.565,7 → 2.499,1 | 0 → 0 | 183,5 → 183,7 | 41,8 → 39,9 | 47,3 → 36,8 |

Nel pacchetto, il costo residuo dal clic di Partita veloce si concentra fra `_ready()` e il primo disegno. La scena è già in cache al momento del clic. Il massimo intervallo iniziale nello stadio 5 sale da 527,9 a 598,9 ms mentre il p95 scende. Il confronto visivo allo stadio passa in tutti i 13 casi con zero pixel diversi fra pubblico diretto e MultiMesh. Le misure di questo passaggio riguardano il renderer software Linux. I tempi su telefono restano da verificare.

| Misura dal pacchetto | Stadio 5 | Prima Partita veloce |
| --- | ---: | ---: |
| FPS medi a regime | 35,0 → 40,2 | 29,5 → 32,1 |
| Intervallo p50 a regime, ms | 28,15 → 23,80 | 31,89 → 31,43 |
| Intervallo p99 a regime, ms | 40,89 → 47,26 | 89,94 → 46,63 |
| Motore di gioco p95 a regime, ms | 1,80 → 1,57 | 1,90 → 1,70 |
| Renderer viewport campo p95 a regime, CPU / GPU, ms | 4,92 / 5,34 → 4,70 / 4,82 | 12,87 / 14,35 → 11,88 / 13,14 |
| Heap Godot / RSS, MiB | 94,10 / 362,69 → 93,78 / 360,14 | 98,70 / 367,36 → 98,34 / 371,85 |
| Texture / memoria video stimate, MiB | 8,39 / 14,65 → 8,37 / 14,63 | 7,17 / 13,31 → 7,17 / 13,31 |

Gli FPS sono calcolati dagli intervalli fra i disegni di ogni replica. Le misure dei viewport riportano i contatori di Godot. Anche il rendering attribuito alla GPU nella tabella viene eseguito dalla CPU su llvmpipe.

Per le altre schermate, il confronto della prima variante dal progetto distingue il momento in cui i comandi rispondono dal completamento delle liste. I tempi delle schermate più brevi, con tre ripetizioni, sono sensibili alla variabilità del carico della macchina.

| Schermata | Interattiva a freddo, ms | Interattiva al ritorno, ms | Completa a freddo, ms |
| --- | ---: | ---: | ---: |
| Titolo | 1.615,4 → 1.425,4 | 69,5 → 72,1 | 1.615,4 → 1.425,4 |
| Mercato | 1.272,4 → 1.409,9 | 143,1 → 115,7 | 2.112,5 → 2.436,3 |
| Rosa | 1.363,0 → 1.312,2 | 120,6 → 164,4 | 1.538,7 → 1.480,2 |
| Home carriera | 2.009,0 → 2.221,7 | 160,5 → 148,9 | 2.009,0 → 2.221,7 |
| Guida | 522,4 → 526,8 | 100,2 → 79,7 | 1.416,2 → 1.389,2 |
| Tutorial | 494,9 → 422,9 | 53,8 → 75,0 | 494,9 → 422,9 |
| Torneo | 1.703,1 → 1.415,9 | 84,2 → 83,1 | 15.069,1 → 15.051,7 |
| Ultimate Team | 707,4 → 715,7 | 32,7 → 43,5 | 12.137,1 → 11.795,2 |

Una seconda serie dal progetto conferma un aumento del tempo alla prima interazione per Mercato (1.567,1 → 1.613,9 ms) e Home carriera (2.072,8 → 2.153,4 ms). In questa serie cresce anche il tempo della Rosa (1.239,3 → 1.422,9 ms). Al ritorno, le tre schermate migliorano rispettivamente da 160,7 a 152,3 ms, da 128,3 a 115,3 ms e da 182,1 a 144,0 ms. Nella prima serie, Home carriera trascorre gran parte dell’attesa nel caricamento della risorsa e Mercato spende tempo sia nel caricamento sia in `_ready()`.

Anche Home carriera ora carica la festa del titolo quando si conclude un campionato. Un confronto di sei coppie che isola questa modifica porta la prima interazione da 2.238,1 a 2.066,2 ms e il ritorno da 149,7 a 135,5 ms. Il test mirato della festa supera otto controlli su otto prima e dopo. Il runner isolato termina con un errore dell’allocatore in entrambe le versioni, dopo aver scritto gli esiti.

Lo stress headless da 105 cambi schermata e dieci partite termina su entrambe le versioni. Dopo l’ultima partita l’heap riportato da Godot è 117,72 → 116,80 MiB e l’RSS è 317,51 → 294,49 MiB. Si tratta di una sessione per variante, senza misure di memoria video. Il confronto precede l’intervento specifico su Home carriera.

I controlli statici della radice e di Godot passano. I test mirati di navigazione e Partita veloce passano 35 controlli su 35. Prima dell’ultimo intervento su Home carriera, `npm run test:rapido` passa 483 controlli su 483 e `npm test -- --solo=godot,radice` passa 1.155 su 1.155. Per la modifica di Home valgono il test mirato della festa e la prova esportata. L’esportazione debug finale lascia il progetto Xcode e il pacchetto dati, che su Linux supera la prova di apertura di Home carriera con renderer attivo. Xcode e uno smartphone sono necessari per la verifica del binario iOS. I tempi Android richiedono un dispositivo Android.

## Secondo passaggio su avvio e fluidità della partita

Il confronto di questa iterazione parte da `10cdbfd`. Seguendo la guida Android, abbiamo misurato separatamente caricamento della risorsa, primo disegno, intervalli dei fotogrammi e invio dei dati di rendering. [Guida Android sulle prestazioni dei giochi](https://developer.android.com/games/optimize/gameperformance?hl=it)

- `Navigazione` mantiene la risorsa `PackedScene` della partita nella cache LRU da cinque risorse. Ogni ingresso crea una scena nuova. La prova headless con 105 cambi schermata e dieci sessioni mostra un numero stabile di oggetti e risorse dalla seconda chiusura. Alla decima l'heap passa da 118,82 a 117,72 MiB e l'RSS rimane intorno a 343,4 MiB.
- `PubblicoGpu` invia trasformazioni e dati dello shader alla MultiMesh in un solo blocco. Nella prova isolata, dieci ripetizioni alternate con 3.000 istanze portano il costo CPU di preparazione e invio da 2,59 a 1,94 ms. I 13 confronti grafici su Compatibility rispettano le tolleranze esistenti.

Il primo confronto di cinque coppie, svolto con altri collaudi attivi, ha mostrato code di fotogrammi più lunghe in diverse prove. Il confronto seguente ripete le stesse condizioni senza altri collaudi concorrenti. Sono riportate le mediane di tre processi per variante, alternando l'ordine A/B, a 844 × 390 su llvmpipe.

| Scenario | Risorsa pronta dal clic | Primo disegno | p95 dei primi 30 intervalli | p95 a regime |
| --- | ---: | ---: | ---: | ---: |
| Prima Partita veloce | 0 → 0 ms | 182 → 179 ms | 40,1 → 62,6 ms | 33,5 → 34,9 ms |
| Partita veloce successiva | 0 → 0 ms | 45,8 → 46,2 ms | 34,5 → 32,7 ms | 32,5 → 32,1 ms |
| Stadio 5, prima partita C3 | 1.273 → 1.159 ms | 1.497 → 1.396 ms | 47,4 → 50,3 ms | 27,9 → 28,2 ms |
| Stadio 5, partita C3 successiva | 20,8 → 0 ms | 55,9 → 39,8 ms | 32,7 → 29,5 ms | 24,2 → 23,9 ms |

Partita veloce aveva già precaricato la risorsa al clic in entrambe le versioni. Il vantaggio più diretto della cache si vede nel ritorno allo stadio 5. Il costo completo di ricostruzione delle tribune comprende anche il lavoro sull'atlante. I primi intervalli di Partita veloce peggiorano ancora in questa prova, mentre a regime i risultati isolati sono vicini. L'avvio dell'app e le schermate di carriera mantengono le misure della fase precedente. Per attribuire i picchi residui a CPU, GPU o presentazione serve la matrice su Android descritta più avanti.

`npm test -- --solo=godot,radice` è passato con 1.152 controlli Godot su 1.152. Il collaudo limitato all'area `app` ha registrato 704 controlli riusciti su entrambe le versioni, seguiti in entrambi i casi da un errore dell'allocatore all'uscita dal runner. Due prove con renderer attivo hanno inoltre verificato pioggia e neve. Il progetto Xcode è stato esportato nuovamente e il pacchetto dati ha mostrato il titolo su Linux.

**Riferimento A/B** `aabdc7b` (PR #208), Godot `4.7.2.stable.official.ed1daf0bf`. Gli interventi partono dalla prima apertura, dai lavori progressivi e dal primo disegno della partita. I dati storici usano condizioni di prova proprie. I risultati sotto usano due checkout con la stessa strumentazione. La suite completa ha girato sul ramo con base `b810bc2`. L'integrazione successiva di `8ab6567` (PR #211) è verificata a parte. [Misure della PR #208](PRESTAZIONI-ACCESSO-PARTITE.md)

## Problemi individuati e interventi

| Problema | Evidenza e causa | File | Gravità | Intervento |
| --- | --- | --- | --- | --- |
| Picco di CPU durante la preparazione di Partita veloce, Torneo e Ultimate Team | Il budget di 4,5 ms viene controllato fra i callback. Nella sonda iniziale, 33 dei 47 callback di selezione di Partita veloce, 330 dei 347 del Torneo e 225 dei 237 del catalogo UT duravano oltre 4,5 ms. I valori includono la contesa del sistema in quel campione. Una rosa può attraversare più volte i calcoli di Overall e la scelta dei titolari | `app/navigazione/lavori_interfaccia.gd`, `motore/formule/statistiche_da_overall.gd`, `motore/formule/potenza.gd`, `dominio/ultimate_team/carte_ut.gd` | Alta | Calcolo degli scarti una volta per giocatore. La bisezione termina quando gli estremi producono le stesse statistiche. La selezione dei titolari valuta ogni giocatore una volta e usa lo stesso ordinamento stabile |
| Blocco al primo Mercato dopo un rinnovo | Il salvataggio sincrono di `mkSeen` ha impiegato 276 ms in un campione strumentato. La scrittura provava il passaggio JSON più volte per gli stessi decimali. Il controllo dei file decodificava anche il contenuto che avrebbe scartato | `app/schermate/carriera_mercato.gd`, `servizi/salvataggi/salvataggi.gd` | Alta | Cache locale alla singola codifica, fino a 2.048 valori finiti. Rilettura, controllo dell'impronta e copie a rotazione conservati. La verifica in scrittura evita la decodifica finale |
| Allocazione e trasferimento iniziali del pubblico | Ogni `PubblicoGpu` creava subito un'immagine RGBA8 di 1.024 × 1.024 pixel e una texture. Lo stadio di livello 0 ha solo pubblico in piedi. Le tre file del livello 1 occupano una frazione dell’atlante. Gli stadi con file MultiMesh caricavano anche la texture ancora vuota | `grafica/scenario/pubblico_gpu.gd`, `grafica/scenario/atlante_tifosi.gd` | Media | Creazione alla prima fila effettiva. Primo trasferimento con l'immagine già compilata. Rilascio quando le file diventano vuote. La griglia cresce in altezza da 112 a un massimo di 1.024 pixel. Dopo il trasferimento viene rilasciata l’immagine di lavoro CPU. Un atlante per scenario, senza cache fra scenari |
| Oggetti trattenuti dopo ogni partita | La prova di dieci partite sul riferimento ha rilevato 22 oggetti in più a ogni chiusura. Una sonda sugli ID ha trovato omini, esultanze, pose, `StatoPartita` e i giocatori. Esultanze e pose tenevano riferimenti forti ai rispettivi proprietari | `grafica/esultanze/esultanze.gd`, `grafica/esultanze/pose_esultanze.gd` | Alta | I riferimenti inversi sono deboli. La prova d’integrazione segue la liberazione di questi oggetti attraverso tre avvii e chiusure |
| Misure ambigue dei picchi | Il C3 mescolava il costo del motore corrente con quello del disegno precedente e assegnava alcune eccedenze a «GPU o sistema». Il tempo di cambio scena sommava attesa della risorsa e attesa dei dati | `app/partita/partita.gd`, `app/navigazione/navigazione.gd`, `tools/grafica/misura-menu.gd` | Alta per la diagnosi | Campioni allineati nel C3. Timer distinti di avvio, `_ready()`, lavori, script, viewport e primo disegno. p99 e soglie 16,67, 20 e 33,33 ms |
| Picchi iniziali al primo disegno della partita e delle schermate | Primo disegno e primi intervalli possono durare molto più di `_ready()`. Il risultato include risorse, lavoro del renderer software, layout e scheduling. Serve una traccia nativa per attribuire il residuo | `app/partita/partita.gd`, `grafica/partita/vista_partita.gd`, `app/navigazione/navigazione.gd` | Alta | Registrati separatamente. La misura include codice di preparazione, aggiornamento della vista, callback di disegno e timer dei due viewport, quando esposti |

Il progetto usa uno scheduler a turni e il budget di 4,5 ms rimane il valore predefinito. Il budget regolabile negli strumenti misura la somma dei passi avviati. Un singolo passo e le operazioni differite di Godot possono superarlo. Il registro diagnostico per ID di lavoro include durata, totale, massimo, esito e superamenti. Conserva fino a 128 registri e 1.024 durate per registro. I contatori e i massimi continuano ad aggiornarsi oltre il limite dei campioni.

La mappa `Precocita` continua a usare un solo thread su input privati. Nella sonda iniziale la lettura delle tabelle italiane era circa 8 ms e la copia profonda circa 2 ms. Il calcolo della mappa costava centinaia di millisecondi in una microprova separata, quindi il beneficio principale viene dalla riduzione del lavoro matematico. Pubblicazione, nodi, salvataggi e renderer passano dal thread principale.

La cache di `Navigazione` conserva fino a cinque `PackedScene`, con espulsione della meno recente. Le schermate vengono istanziate all'apertura e liberate all'uscita. Ogni atlante segue il proprio scenario e viene invalidato al cambio di file di pubblico, meteo, divise o altri parametri grafici usati come chiave. La sua immagine di lavoro dura fino al trasferimento. La cache dei decimali dura il tempo di una codifica, si ferma a 2.048 voci e viene ricreata alla scrittura successiva.

## Metodo del confronto

- Linux x86-64 su AMD EPYC 9V74, schermo virtuale Xorg, Compatibility OpenGL Mesa llvmpipe 25.0.7, 844 × 390, audio Dummy, limite 60 FPS. Il driver ha segnalato di non poter cambiare la modalità VSync. Le due varianti usano la stessa affinità CPU per scenario, `LP_NUM_THREADS=2` e accessibilità disabilitata. Il carico concorrente dei test era su altre CPU logiche. L'ambiente condivide una quota complessiva di due CPU.
- Ogni replica parte in un processo nuovo e usa cartelle temporanee nuove per `XDG_DATA_HOME`, `XDG_CACHE_HOME` e `XDG_CONFIG_HOME`. Le risorse importate di Godot sono già presenti. L'ordine delle varianti è alternato. I ritorni e la seconda partita riusano lo stesso processo.
- Le fixture di Carriera usano BFD La Fotta Offence, seme 2026, una partita simulata e lo stesso sponsor. Partita veloce segue i pulsanti effettivi della schermata con seme 2026. La prova dello stadio usa il C3 con IA su entrambe le squadre. Il C3 base esclude replay e scene laterali. Il test di memoria apre 105 schermate e avvia dieci sessioni da 120 fotogrammi, alternando stadi di livello 1 e 5. Una verifica aggiuntiva porta la stessa fixture al risultato finale in modalità headless.
- Gli intervalli da `frame_post_draw` forniscono la cadenza osservata dallo script. L’affinità a una sola CPU logica pesa anche su llvmpipe e amplifica la contesa rispetto a una GPU dedicata. I tempi di renderer CPU e GPU sono quelli dei viewport di Godot. Su llvmpipe anche il rendering è eseguito sulla CPU. L'heap è quello di Godot, RSS è quello del processo, memoria texture e video sono stime del renderer. I 4 MiB corrispondono alla dimensione RGBA8 dell'atlante. L'heap e la memoria video possono conteggiare componenti diverse dello stesso processo.
- `cambio_packed_ms` cronometra la chiamata `change_scene_to_packed`, che include lo sgancio della scena uscente. `ready_us` parte dall'inserimento della radice in albero e comprende `_ready()` e i figli creati durante l'inizializzazione. Il tempo fra `pronta` e primo disegno comprende lavoro differito, impaginazione, rendering e attese. L'impaginazione e la compilazione dello shader richiedono un profilo del motore per ottenere misure autonome.
- p95 e p99 usano il rango superiore. Le tabelle riportano la mediana delle repliche per singola metrica. Il totale dei campioni può crescere se la lista progressiva richiede più tempo per terminare. Il conteggio delle soglie va quindi letto insieme alla dimensione del campione.

## Risultati

### Microprove sul tempo CPU del processo

| Operazione | Ripetizioni | Prima | Dopo | Differenza |
| --- | ---: | ---: | ---: | ---: |
| 4.800 ricerche delle statistiche, quattro ruoli e semi 0–4.799 | 5 | 1.490 ms | 1.450 ms | −2,7% |
| Preparazione completa di `Precocita` | 5 | 290 ms | 210 ms | −27,6% |
| 400 calcoli del livello di una rosa italiana | 5 | 140 ms | 50 ms | −64,3% |
| Scrittura e verifica di una carriera già salvata | 5 | 260 ms | 150 ms | −42,3% |

Le colonne riportano le mediane del tempo CPU utente più sistema su Linux, da `/proc/self/stat` con granularità di 10 ms. La prima scrittura prepara la fixture e viene esclusa dalle cinque ripetizioni del salvataggio. I 4.800 risultati e lo stato del generatore hanno la stessa impronta. Coincidono anche l'impronta di `Precocita` e il totale dei livelli della rosa. La fixture del salvataggio contiene la carriera di BFD La Fotta Offence con seme 2026. La scrittura conserva il controllo del file appena scritto e della copia principale precedente.

### Avvio e navigazione su Linux

Il primo disegno del progetto avviato con un profilo vuoto passa da **6 521,3 a 6 479,2 ms**. `_ready()` termina a 5 193,4 → 5 123,3 ms dal riferimento monotono. Repliche per variante 5, 5.

| Schermata | Repliche per variante | Primo disegno, ms | Interattività a freddo, ms | Δ freddo | Completamento, ms | Interattività al ritorno, ms |
| --- | --- | --- | --- | --- | --- | --- |
| Titolo | 3 | 2 531,9 → 3 019,2 | 2 531,9 → 3 019,2 | +19,2% | 2 531,9 → 3 019,2 | 79,9 → 87,4 |
| Partita veloce | 5 | 2 493,2 → 2 787,9 | 4 093,7 → 4 183,5 | +2,2% | 4 093,7 → 4 183,5 | 72,6 → 71,9 |
| Rosa | 3 | 1 916,3 → 1 521,1 | 1 916,3 → 1 521,1 | -20,6% | 2 285,6 → 1 821,3 | 105,2 → 110,3 |
| Mercato | 5 | 1 935,7 → 2 276,3 | 1 935,7 → 2 276,3 | +17,6% | 3 511,1 → 3 912,6 | 99,3 → 165,3 |
| Home carriera | 3 | 3 016,7 → 3 809,6 | 3 016,7 → 3 809,6 | +26,3% | 3 016,7 → 3 809,6 | 242,3 → 184,2 |
| Torneo | 5 | 2 628,7 → 2 467,6 | 2 628,7 → 2 467,6 | -6,1% | 19 419,6 → 18 645,1 | 83,2 → 66,8 |
| Guida | 3 | 898,8 → 797,3 | 898,8 → 797,3 | -11,3% | 2 983,2 → 2 637,5 | 104,7 → 96,9 |
| Tutorial | 3 | 780,1 → 747,4 | 780,1 → 747,4 | -4,2% | 780,1 → 747,4 | 87,6 → 80,4 |
| Ultimate Team | 5 | 1 284,0 → 973,4 | 1 284,0 → 973,4 | -24,2% | 17 204,0 → 15 746,0 | 30,1 → 36,9 |

Il menu «Altro» sul titolo compare al primo clic in 73,0 → 83,0 ms e al ritorno in 79,9 → 87,5 ms. La misura parte dopo la stabilizzazione del titolo.

### Intervalli durante la prima visita

| Schermata | FPS | Media, ms | p50, ms | p95, ms | p99, ms | Massimo, ms | Campioni | Oltre 16,67 / 20 / 33,33 ms |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Titolo | 18,7 → 18,7 | 53,4 → 53,6 | 26,5 → 20,5 | 112,5 → 111,9 | 732,1 → 723,5 | 899,8 → 1 011,2 | 120 → 120 | 66 → 68 · 63 → 61 · 58 → 52 |
| Partita veloce | 23,6 → 22,1 | 42,3 → 45,2 | 22,9 → 24,2 | 63,0 → 67,9 | 156,3 → 160,1 | 1 414,1 → 1 489,6 | 120 → 120 | 90 → 94 · 79 → 79 · 38 → 44 |
| Rosa | 19,7 → 18,7 | 50,6 → 53,4 | 39,8 → 47,2 | 93,6 → 87,5 | 432,7 → 407,2 | 892,5 → 705,9 | 120 → 120 | 104 → 102 · 99 → 98 · 74 → 80 |
| Mercato | 15,0 → 15,2 | 66,9 → 65,8 | 44,4 → 49,0 | 121,6 → 120,0 | 714,0 → 617,4 | 928,6 → 998,5 | 120 → 120 | 103 → 103 · 100 → 101 · 74 → 73 |
| Home carriera | 28,0 → 29,7 | 35,7 → 33,6 | 19,0 → 20,8 | 81,3 → 72,5 | 243,1 → 295,5 | 875,4 → 932,7 | 127 → 140 | 72 → 81 · 63 → 66 · 46 → 57 |
| Torneo | 19,6 → 20,5 | 51,0 → 48,7 | 39,1 → 39,4 | 93,5 → 84,5 | 139,1 → 147,8 | 1 276,6 → 1 316,2 | 415 → 396 | 377 → 367 · 365 → 361 · 235 → 250 |
| Guida | 11,9 → 13,6 | 83,9 → 73,6 | 81,6 → 71,9 | 104,4 → 99,6 | 577,3 → 489,6 | 774,1 → 621,2 | 120 → 120 | 116 → 115 · 116 → 115 · 115 → 115 |
| Tutorial | 19,3 → 19,9 | 51,9 → 50,2 | 39,4 → 38,1 | 73,9 → 73,8 | 166,7 → 139,9 | 513,9 → 517,1 | 120 → 120 | 116 → 115 · 115 → 115 · 82 → 71 |
| Ultimate Team | 14,6 → 15,8 | 68,7 → 63,3 | 65,1 → 61,2 | 112,1 → 104,0 | 216,0 → 206,3 | 1 059,3 → 775,4 | 265 → 265 | 262 → 263 · 256 → 260 · 208 → 213 |

### Preparazione e callback su Linux

| Scenario | Chiamata di cambio, ms | Risorsa pronta, ms | Attesa dati, ms | Ingresso e _ready, ms | Callback schedulati | Oltre 4,5 ms | Massimo callback, ms | Tempo totale, ms |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Partita veloce | 0,08 → 0,08 | 2 349,94 → 2 684,01 | 0,02 → 0,02 | 36,47 → 60,52 | 47 → 47 | 26 → 27 | 36,2 → 55,2 | 281,6 → 368,9 |
| Torneo | 0,06 → 0,07 | 2 356,10 → 2 191,96 | 0,03 → 0,03 | 91,10 → 119,67 | 347 → 347 | 324 → 311 | 151,3 → 171,5 | 6 005,1 → 5 562,4 |
| Ultimate Team | 0,31 → 0,42 | 1 167,31 → 880,50 | 0,01 → 0,01 | 14,20 → 13,46 | 237 → 237 | 226 → 228 | 346,2 → 296,0 | 5 729,4 → 4 988,0 |
| Mercato | 0,08 → 0,07 | 1 229,41 → 1 561,02 | 0,02 → 0,02 | 413,19 → 331,38 | 15 → 15 | 15 → 15 | 64,4 → 60,5 | 343,9 → 363,9 |
| Rosa | 0,09 → 0,07 | 1 467,98 → 1 116,91 | 0,02 → 0,02 | 118,20 → 106,15 | 14 → 14 | 2 → 1 | 12,8 → 10,2 | 39,9 → 23,6 |
| Guida | 0,06 → 0,08 | 681,04 → 580,50 | 0,02 → 0,02 | 76,14 → 41,99 | 24 → 24 | 16 → 16 | 66,3 → 51,4 | 257,0 → 204,7 |

### Avvio della partita e cadenza

| Scenario | Repliche | Primo disegno, ms | Preparazione `_ready` / viewport, ms | FPS a regime | Media / p50 / p95 / p99, ms | Massimo a regime, ms | Oltre 16,67 / 20 / 33,33 ms | Massimo primi 30, ms |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Partita veloce prima | 5 | 351,9 → 292,1 | 79,6 → 25,6 · 23,0 → 2,7 | 27,9 → 25,0 | 35,8 → 40,0 · 30,7 → 28,8 · 65,2 → 67,0 · 71,4 → 83,2 | 71,4 → 83,2 | 90 → 90 · 86 → 83 · 33 → 38 | 817,7 → 968,5 |
| Partita veloce successiva | 5 | 83,7 → 89,3 | 62,5 → 64,7 · 4,6 → 3,3 | 26,5 → 23,1 | 37,8 → 43,3 · 31,6 → 33,8 · 67,4 → 74,5 · 76,1 → 99,1 | 76,1 → 99,1 | 90 → 90 · 81 → 87 · 41 → 45 | 271,3 → 289,2 |
| C3, stadio 1 prima | 5 | 2 355,7 → 2 213,4 | 90,4 → 93,2 · 22,8 → 7,5 | 32,9 → 35,5 | 30,4 → 28,2 · 21,6 → 20,8 · 57,8 → 55,7 · 65,1 → 62,4 | 66,6 → 65,4 | 118 → 113 · 98 → 81 · 46 → 42 | 832,2 → 859,6 |
| C3, stadio 1 successiva | 5 | 77,4 → 82,3 | 31,6 → 55,4 · 5,5 → 3,1 | 34,3 → 35,4 | 29,1 → 28,2 · 21,5 → 21,2 · 57,5 → 58,7 · 62,3 → 64,3 | 64,6 → 66,2 | 111 → 118 · 86 → 89 · 44 → 42 | 104,0 → 101,5 |
| C3, stadio 5 prima | 5 | 2 407,3 → 2 454,4 | 96,2 → 103,4 · 21,4 → 7,0 | 36,8 → 33,0 | 27,2 → 30,3 · 19,8 → 22,2 · 55,4 → 57,0 · 57,5 → 64,4 | 62,6 → 70,2 | 102 → 117 · 73 → 92 · 38 → 43 | 807,0 → 981,0 |
| C3, stadio 5 successiva | 5 | 73,6 → 85,2 | 55,2 → 23,1 · 5,0 → 2,9 | 35,7 → 35,8 | 28,0 → 28,0 · 21,9 → 21,2 · 56,3 → 56,7 · 60,2 → 62,3 | 68,1 → 70,5 | 124 → 108 · 96 → 83 · 42 → 43 | 133,4 → 184,7 |
| C3, pioggia prima | 1 | 1 178,6 → 1 392,4 | 51,9 → 72,0 · 6,6 → 9,8 | 35,7 → 28,6 | 28,0 → 35,0 · 27,9 → 35,0 · 40,5 → 45,5 · 48,3 → 63,8 | 59,2 → 159,5 | 533 → 570 · 493 → 570 · 103 → 309 | 580,1 → 636,4 |
| C3, neve prima | 1 | 2 323,2 → 2 709,3 | 111,4 → 145,9 · 25,5 → 9,2 | 30,3 → 25,5 | 33,0 → 39,2 · 31,6 → 31,0 · 58,8 → 67,9 · 74,1 → 76,7 | 91,9 → 162,6 | 549 → 552 · 517 → 515 · 215 → 255 | 717,5 → 1 206,8 |
| C3, stadio 5 con pubblico diretto prima | 1 | 1 514,0 → 1 313,5 | 56,6 → 54,3 · 5,5 → 3,5 | 43,2 → 37,9 | 23,2 → 26,4 · 22,5 → 19,7 · 31,8 → 54,1 · 32,2 → 80,2 | 37,7 → 81,4 | 149 → 98 · 111 → 67 · 1 → 38 | 514,5 → 460,4 |
| C3, stadio 5 con pubblico al 35% prima | 1 | 2 481,7 → 2 278,2 | 123,5 → 142,9 · 67,5 → 10,0 | 31,1 → 32,2 | 32,1 → 31,1 · 23,6 → 23,7 · 63,0 → 58,0 · 66,3 → 64,2 | 74,6 → 92,2 | 133 → 124 · 106 → 104 · 50 → 50 | 941,2 → 925,7 |

Partita veloce usa 90 intervalli a regime e gli stadi asciutti 150. Le prove con meteo usano 570 intervalli. La prova del pubblico diretto esegue disegno a rettangoli e mantiene l’IA e lo stesso stadio. Il pubblico ridotto usa un riempimento del 35% rispetto all’85% del C3 standard. La sua coppia A/B è stata raccolta su una CPU logica diversa dalle altre, quindi si interpreta soltanto al suo interno. I primi 30 intervalli partono dopo il primo disegno e includono gli eventuali picchi dei primi aggiornamenti.

### Fasi della preparazione sul thread principale

| Prima partita | Rose, punto e impostazioni stadio, ms | Motore e impostazioni, ms | Sessione, comandi e audio, ms | Viewport e strati, ms | HUD e ganci, ms | Layout e preparazione del pull, ms | Ricostruzioni pubblico / totale, ms |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Partita veloce | 9,37 → 5,34 | 0,76 → 0,79 | 4,49 → 3,60 | 23,00 → 2,73 | 16,74 → 12,09 | 1,80 → 0,75 | 1 → 1 · 13,92 → 21,81 |
| C3, stadio 1 | 31,47 → 28,47 | 0,29 → 0,33 | 0,14 → 0,14 | 22,80 → 7,51 | 28,55 → 26,01 | 1,04 → 1,42 | 1 → 1 · 3,46 → 1,86 |
| C3, stadio 5 | 31,32 → 28,45 | 0,31 → 0,26 | 0,12 → 0,13 | 21,42 → 7,01 | 59,05 → 32,33 | 1,22 → 1,43 | 1 → 1 · 85,56 → 100,54 |
| C3, pioggia | 24,16 → 28,01 | 0,27 → 0,29 | 0,10 → 0,24 | 6,65 → 9,78 | 20,26 → 30,99 | 0,38 → 2,62 | 1 → 1 · 69,81 → 93,78 |
| C3, neve | 42,29 → 63,41 | 0,39 → 0,36 | 0,15 → 0,14 | 25,55 → 9,20 | 40,21 → 71,13 | 2,75 → 1,62 | 1 → 1 · 74,43 → 121,31 |

### Costi a regime e memoria durante la partita

| Prima partita | Frame di processo Godot p95, ms | Motore / disegno / HUD p95, ms | Omini / effetti p95, ms | Campo CPU / timer GPU p95, ms | Finestra CPU / timer GPU p95, ms | Draw call p95 | RSS / texture / heap MiB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Partita veloce | 66,36 → 78,04 | 1,74 → 1,84 · 3,48 → 3,55 · 0,08 → 0,11 | 0,74 → 0,82 · 0,66 → 0,65 | 43,43 → 44,16 · 46,15 → 46,49 | 10,38 → 8,96 · 6,93 → 35,77 | 308 → 308 | 397,27 → 389,92 · 10,59 → 7,17 · 111,12 → 107,36 |
| C3, stadio 1 | 66,43 → 59,95 | 2,29 → 2,05 · 3,87 → 3,39 · 0,12 → 0,10 | 2,12 → 1,81 · 0,28 → 0,27 | 37,27 → 34,21 · 38,02 → 38,19 | 4,66 → 4,87 · 6,79 → 16,56 | 81 → 81 | 388,03 → 380,20 · 10,18 → 6,76 · 105,55 → 101,56 |
| C3, stadio 5 | 72,59 → 71,12 | 2,09 → 2,20 · 3,57 → 3,45 · 0,10 → 0,11 | 1,80 → 1,90 · 0,26 → 0,29 | 6,73 → 31,93 · 7,09 → 34,55 | 4,36 → 4,52 · 4,97 → 5,42 | 54 → 54 | 387,78 → 382,68 · 10,16 → 8,51 · 106,31 → 102,37 |
| C3, pioggia | 50,69 → 67,11 | 2,30 → 2,68 · 4,19 → 6,08 · 0,12 → 0,13 | 1,88 → 2,16 · 1,25 → 1,35 | 7,14 → 8,75 · 8,03 → 8,97 | 4,98 → 6,05 · 5,05 → 5,41 | 73 → 93 | 388,24 → 383,09 · 11,31 → 9,80 · 107,91 → 104,18 |
| C3, neve | 72,71 → 101,73 | 2,61 → 2,99 · 8,87 → 10,03 · 0,15 → 0,17 | 2,38 → 2,28 · 1,22 → 1,15 | 7,91 → 39,67 · 9,04 → 41,07 | 6,40 → 6,55 · 7,36 → 37,03 | 230 → 230 | 388,34 → 383,37 · 11,34 → 9,85 · 108,11 → 104,40 |
| C3, stadio 5 con pubblico diretto | 54,66 → 66,32 | 1,53 → 1,96 · 2,93 → 4,12 · 0,08 → 0,10 | 1,44 → 1,60 · 0,23 → 0,25 | 4,16 → 10,87 · 4,66 → 33,96 | 3,77 → 4,86 · 4,50 → 11,23 | 54 → 54 | 385,03 → 377,83 · 10,31 → 6,33 · 107,34 → 103,40 |
| C3, stadio 5 con pubblico al 35% | 166,08 → 68,29 | 2,33 → 2,14 · 4,04 → 3,14 · 0,09 → 0,10 | 2,05 → 1,71 · 0,31 → 0,29 | 36,54 → 7,90 · 36,87 → 32,50 | 4,88 → 4,67 · 37,90 → 34,30 | 54 → 54 | 386,45 → 380,63 · 10,16 → 7,32 · 106,01 → 102,04 |

| Prima partita | `_aggiorna_look()` p95, ms | `_aggiorna_cine()` p95, ms | `_aggiorna_strati()` p95, ms |
| --- | --- | --- | --- |
| Partita veloce | 0,02 → 0,03 | 0,00 → 0,00 | 0,25 → 0,27 |
| C3, stadio 1 | 0,03 → 0,03 | 0,00 → 0,00 | 0,15 → 0,14 |
| C3, stadio 5 | 0,02 → 0,03 | 0,00 → 0,00 | 0,13 → 0,13 |
| C3, pioggia | 0,03 → 0,03 | 0,01 → 0,01 | 0,17 → 0,20 |
| C3, neve | 0,03 → 0,04 | 0,01 → 0,01 | 0,20 → 0,21 |

Il p95 dello script di aggiornamento delle scene laterali descrive il percorso della fixture, in cui il C3 esclude la riproduzione delle scene. Nel C3 integrato il campo totalizza 55 → 43 ridisegni, da 2,90 a 2,64 ms di script per ridisegno. Scenografia, cartelloni, lato vicino, lato lontano e fondi hanno conteggi distinti nel file C3. I fotogrammi possono attraversare momenti di gioco diversi perché il benchmark termina a parità di fotogrammi visibili.

### Memoria dopo navigazioni e partite

| Campione | Nodi | Oggetti | Risorse | Heap MiB | RSS MiB | Texture MiB | Video MiB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 7 cambi | 180 → 180 | 2 578 → 2 577 | 296 → 296 | 120,66 → 116,87 | 463,30 → 462,66 | 16,15 → 14,48 | 22,39 → 20,72 |
| 35 cambi | 180 → 180 | 2 582 → 2 581 | 296 → 296 | 121,61 → 117,67 | 464,78 → 463,55 | 16,48 → 14,82 | 22,72 → 21,06 |
| 70 cambi | 180 → 180 | 2 582 → 2 581 | 296 → 296 | 121,89 → 117,91 | 469,21 → 469,20 | 16,48 → 14,82 | 22,72 → 21,06 |
| 105 cambi | 180 → 180 | 2 582 → 2 581 | 296 → 296 | 121,97 → 118,16 | 467,83 → 469,32 | 16,48 → 14,82 | 22,72 → 21,06 |
| senza scena | 35 → 35 | 2 044 → 2 044 | 295 → 295 | 113,91 → 114,10 | 467,80 → 469,29 | 11,72 → 11,72 | 17,84 → 17,84 |
| partita 1 | 92 → 92 | 2 593 → 2 604 | 295 → 295 | 121,15 → 117,39 | 469,59 → 469,69 | 18,35 → 14,95 | 24,48 → 21,08 |
| dopo partita 1 | 35 → 35 | 2 099 → 2 077 | 294 → 294 | 115,46 → 115,36 | 461,50 → 469,68 | 13,14 → 13,14 | 19,25 → 19,25 |
| dopo partita 2 | 35 → 35 | 2 122 → 2 078 | 294 → 294 | 115,80 → 115,39 | 474,36 → 469,69 | 13,14 → 13,14 | 19,25 → 19,25 |
| dopo partita 5 | 35 → 35 | 2 188 → 2 078 | 294 → 294 | 116,72 → 115,39 | 461,52 → 470,07 | 13,14 → 13,14 | 19,25 → 19,25 |
| partita 10 | 98 → 98 | 2 894 → 2 694 | 295 → 295 | 124,71 → 118,14 | 474,05 → 470,16 | 18,34 → 16,67 | 24,60 → 22,93 |
| dopo partita 10 | 35 → 35 | 2 298 → 2 078 | 294 → 294 | 118,27 → 115,39 | 474,04 → 470,14 | 13,14 → 13,14 | 19,25 → 19,25 |

### Lettura del confronto

- La prima visita al Mercato perde tempo nell’attesa della risorsa e nel primo disegno. La durata di `_ready()` scende, coerentemente con la microprova sul salvataggio, mentre l’interattività peggiora. Anche il ritorno al Mercato rimane sopra l’obiettivo indicativo di 100 ms.
- Partita veloce apre il campo più rapidamente alla prima partita, ma i primi 30 fotogrammi contengono ancora picchi. La seconda apertura risparmia meno tempo sul viewport e impiega più tempo prima di disegnare. Il tempo dei callback di preparazione della selezione resta un limite.
- Nello stadio 5 il primo trasferimento dell’atlante popolato ricade nella ricostruzione del pubblico. La mediana della somma di questa fase e della preparazione del viewport passa da 122,3 a 104,4 ms. Presa singolarmente, la ricostruzione aumenta in tutte e cinque le repliche. Il beneficio osservato con più regolarità è la memoria. Pioggia e neve hanno una sola coppia ciascuna e i picchi osservati richiedono altre repliche.
- Nello stress con renderer attivo, l’heap del ramo rimane a 115,39 MiB dalla seconda chiusura. Sul riferimento, dalla seconda alla decima chiusura, gli oggetti crescono di 176 e l’heap di 2,47 MiB. Dopo le chiusure la memoria texture torna allo stesso valore per entrambe le versioni. Il valore RSS oscilla e include anche allocazioni del processo che Godot non attribuisce all’heap.
- Nella prova headless prima della PR #211, tutte le dieci partite arrivano a 7–2. Dalla seconda alla decima chiusura restano 35 nodi, 2.231 oggetti, 289 risorse, circa 119,79 MiB di heap e nessun lavoro di interfaccia in attesa. RSS alla seconda e alla decima chiusura circa 343,9 MiB. La simulazione di questa prova è a 60 Hz. Il confronto della memoria texture si basa sulla prova separata con renderer attivo.
- Sul ramo allineato alla PR #211, la stessa prova headless chiude nuovamente tutte e dieci le partite a 7–2. Dalla seconda chiusura rimangono 35 nodi, 2.228 oggetti, 286 risorse, 119,22 MiB di heap e nessun lavoro di interfaccia in attesa. RSS rimane intorno a 319,1 MiB. La differenza fra i due collaudi headless riguarda due basi diverse e non entra nel confronto A/B.

### C3 integrato, 3.570 intervalli a regime

| Metrica | Prima | Dopo | Differenza |
| --- | ---: | ---: | ---: |
| Durata della prova | 104,1 s | 81,2 s | −22,9 s |
| FPS medi | 34,8 | 44,8 | +10,0 |
| Intervallo medio | 28,70 ms | 22,32 ms | −6,38 ms |
| Intervallo p50 | 27,57 ms | 21,91 ms | −5,66 ms |
| Intervallo p95 | 40,08 ms | 32,01 ms | −8,07 ms |
| Intervallo p99 | 56,06 ms | 37,63 ms | −18,43 ms |
| Intervallo massimo a regime | 106,55 ms | 132,68 ms | +26,13 ms |
| Intervalli oltre 16,67 / 20 / 33,33 ms | 3.535 / 3.417 / 923 | 2.929 / 2.189 / 148 | −606 / −1.228 / −775 |
| Massimo dei primi 30 intervalli | 121,39 ms | 139,40 ms | +18,01 ms |
| Motore / disegno / HUD p95 | 2,42 / 4,60 / 0,13 ms | 1,77 / 3,58 / 0,12 ms | −0,65 / −1,02 / −0,01 ms |

La singola coppia C3 mostra percentili inferiori e un picco massimo superiore. La durata a parità di fotogrammi varia con la cadenza. La prova copre fino a circa 1 minuto e 44 secondi su questo ambiente. Le sessioni di 5 e 20 minuti con renderer attivo e l’impatto termico su telefoni restano da misurare.

## Verifiche

| Comando | Esito |
| --- | --- |
| `npm run controlli` | Superato sul ramo di consegna |
| `npm run test:rapido` | Superato su base `b810bc2`, 483 controlli su 483 |
| `npm test` | Superato su base `b810bc2` con 1.133 controlli su 1.133 e ripetuto su base `8ab6567` con 1.152 su 1.152. Include navigazione, liste progressive, partita, ciclo di vita, sospensione e ripresa in app, impaginazione, salvataggi e parità selezionata |
| `npm run test:completo` | Godot ha superato tutti i 1.155 controlli. Con Node 22 sono passati anche i controlli statici, le 29 verifiche degli strumenti di esportazione e i cinque generatori eseguiti senza browser. Il comando complessivo è uscito con errore perché il browser gestito rifiutava gli URL `file://` delle fixture. Le due verifiche fallite sono state ripetute con Chromium 158 e sono passate entrambe, con `node tools/parita/genera-grafica.js --verifica` e `npm run test:completo -- --solo=pwa` |
| `npm run confronto` | Riesaminato al riallineamento alla PR #211. In `PartitaApp` convivono i controlli dei Primi passi e i timer dell'audit. Il test di avvio verifica il nuovo menu «Altro» e la liberazione della scena partita |

La ripetizione PWA completa ha superato 137 controlli del motore, 43 percorsi nel browser e 175 schermate a 7 risoluzioni. Ha superato anche i controlli sugli Overall e sui ritratti.

Dopo la PR #211 sono stati ripetuti i 13 casi del pubblico con renderer attivo, due avvii di Partita veloce e lo stress headless da 105 cambi e dieci partite complete. L'esportazione Xcode è stata rigenerata e il nuovo pacchetto dati ha mostrato il titolo su Linux.

| Prova con renderer attivo o esportazione | Esito |
| --- | --- |
| Pubblico diretto e MultiMesh | 13 casi su 13, livelli da 0 a 5, pubblico fermo, pre-pull e fascia meta. Il livello 1 conserva i quattro pixel di differenza già rilevati sul riferimento. Livello 0 senza atlante e livello 1 con texture più bassa |
| Confronto delle immagini fra i due checkout | 26 coppie, 20 identiche. Le differenze nelle altre sei sono confinate alle righe 28–48, nella zona dell'etichetta C3 che indica il fotogramma. Il campo e il pubblico coincidono fuori da quella fascia |
| Esultanze, divise, Stadio d'Oro e Greatest | Rendering delle anteprime su Compatibility. Raccolti rispettivamente 12, 4, 5 e 7 fotogrammi. La sonda del replay Callahan ha disegnato il replay e verificato l'uscita con `salta_replay` |
| Progetto Xcode debug | Il preset `iOS` ha prodotto il progetto Xcode e il pacchetto dati. Il pacchetto ha disegnato il titolo su Linux con Compatibility ed è uscito con codice zero. L'uscita ha segnalato quattro istanze e due risorse del flusso `musica_home.ogg` ancora in uso. Per compilare e firmare l'IPA servono macOS, Xcode e credenziali Apple |
| Esportazione Android debug | Tentata. Il bootstrap ha scaricato gli strumenti a riga di comando, poi ha richiesto l'accettazione delle licenze dell'SDK. `platform-tools`, `build-tools` e la configurazione Java SDK nell'editor sono richiesti per ottenere l'APK |
| Telefoni e tablet | Matrice descritta sotto. Le prove su Android economico, medio e recente e sui due iPhone richiedono dispositivi fisici |

## Problemi residui

- Il salvataggio del Mercato rimane sincrono per rispettare il contratto di persistenza. La riduzione del lavoro di codifica aiuta questo punto, mentre latenza I/O, layout e primo disegno richiedono misure a parte.
- Il budget dello scheduler non può interrompere un callback che ha già iniziato. Nelle misure rimangono rose e passi del catalogo più lunghi di 4,5 ms. Suddividerli richiede rendere interrompibili le calibrazioni delle rose e mantenere invariato l’ordine deterministico. Una lavorazione su thread richiederebbe preparare tutti gli input e definire l’invalidazione delle risposte. È una valutazione successiva sul confine fra app e dominio.
- I valori dei fotogrammi e dei timer dei viewport hanno code variabili su llvmpipe. Il carico software non permette di isolare in modo affidabile GPU, compilazione, presentazione e latenza al tocco di uno smartphone. I primi disegni da processo nuovo restano la prova da ripetere sul dispositivo.
- I menu a schede ricreano i controlli quando si ritorna. Le cache restano limitate. Il confronto non sostiene un aumento del numero di `PackedScene` o una cache delle scene già istanziate. Le prove di sospensione del processo, pressione memoria, temperatura e sessione lunga con un dispositivo fisico restano aperte.
- All'uscita delle suite PR e completa il runner Godot segnala 46 RID `CanvasItem`, 8.618 istanze e 32 risorse ancora in uso. Nel livello rapido gli avvisi hanno gli stessi conteggi su `b810bc2` e sul ramo di consegna, con 5.263 istanze e 30 risorse. Le prove di dieci partite e il controllo mirato degli ID verificano il ciclo di vita della scena della partita. L'attribuzione degli avvisi del runner ai singoli casi resta aperta.

## Riprodurre il confronto

Importare una copia di `aabdc7b` e quella con le ottimizzazioni. Per il riferimento applicare soltanto la strumentazione di `app/main.gd`, `app/navigazione/`, `app/partita/partita.gd`, `app/diagnostica/campioni_prestazioni.gd` e il suo `.uid`, `grafica/partita/vista_partita.gd`, `tools/grafica/misura-menu.gd` e `tools/grafica/misura-memoria.gd`. Tenere gli stessi argomenti e le stesse risorse importate. Questo comando esegue una replica su Linux.

```bash
profilo=$(mktemp -d)
export XDG_DATA_HOME="$profilo/dati" XDG_CONFIG_HOME="$profilo/config" XDG_CACHE_HOME="$profilo/cache"
LP_NUM_THREADS=2 godot --path . --accessibility disabled --audio-driver Dummy --resolution 844x390 --disable-vsync --max-fps 60 \
  --script res://tools/grafica/misura-menu.gd -- partita_veloce --giri=2 --fotogrammi=120 \
  --partite=2 --profila-prestazioni --seme-prova
```

Usare ogni volta un profilo fresco. Per l’avvio reale del progetto lanciare `godot --path . -- --profila-avvio --esci` e leggere `user://misura_avvio.json`. L'orologio monotono parte dal riferimento di Godot nel processo. Il file viene scritto al primo disegno. Con `--esci`, la chiusura attende fino a dieci secondi che terminino i precaricamenti. Per C3 con più metriche usare `misura-menu.gd -- partita --stadio=5 --giri=2 --fotogrammi=180 --profila-prestazioni`. `--meteo=0`, `1` e `2` impostano rispettivamente asciutto, pioggia e neve. `--pubblico-diretto` confronta l'implementazione a rettangoli con il percorso MultiMesh. `--riempimento=35` imposta il pubblico ridotto. `--misura-stadio --esci` lancia il C3 integrato da 3.600 fotogrammi. `tools/grafica/misura-memoria.gd -- --dieci-partite` aggiunge le dieci sessioni da 120 fotogrammi allo stress di navigazione. Per misurare RSS, texture e memoria video usare lo stesso renderer dei confronti grafici.

La prova qui sotto arriva alla fine di dieci partite con il seme della fixture. La sessione avanza attraverso le normali finestre di sostituzione e intervallo. Il passo a 60 Hz è fissato dal comando di prova.

```bash
godot --headless --path . --fixed-fps 60 --script res://tools/grafica/misura-memoria.gd -- --partite-complete
```

## Verifica su Android e iOS

Ripetere la matrice su Android economico, medio e recente e sui due iPhone di riferimento. Annotare modello, versione del sistema, renderer, risoluzione, refresh, temperatura, modalità risparmio, commit e tipo di build. Usare le stesse build e fixture per variante. Alternare A/B e lasciare tornare il dispositivo allo stesso stato termico. Distinguere sessione nuova con dati di prova vuoti, prima apertura con impostazioni già configurate e ritorno nello stesso processo. Per i salvataggi usare esclusivamente le fixture di una build di collaudo.

Per il cancello G1 verificare 60 FPS stabili sui dispositivi medi e recenti e almeno 30 FPS stabili sulla fascia economica. Controllare p95 entro 16,67 ms a 60 FPS o 33,33 ms a 30 FPS, superamenti ripetuti di 33,33 ms, primo ingresso in campo e ritorno ai menu entro circa 100 ms. La durata della simulazione e i comandi vanno verificati a entrambe le frequenze di rendering.

| Verifica | Procedura su dispositivo |
| --- | --- |
| Avvio e navigazione | Cinque processi per variante, partenza dal titolo, visita e ritorno di Partita veloce, Rosa, Mercato, Home carriera, Torneo, Guida, Tutorial e Ultimate Team. Raccogliere tempo interazione e trace della presentazione. Separare il dialogo di primo avvio. Includere il menu «Altro» sul titolo |
| Prima partita, successiva e meteo | Da Partita veloce registrare clic, prima immagine, prima azione e primi 30 fotogrammi. Ripetere con stadi piccoli e grandi e con pioggia e neve. Usare Diagnostica › Misura partita per C3 a seme fisso e le partite normali per pull, replay, salti, tuffi, scene laterali ed esultanze |
| Memoria e sospensione | Fare almeno 105 cambi, inclusi ritorni a Rosa e Mercato, più dieci partite. Ripetere sospensione e ripresa durante un pull, un replay e una partita di carriera. Dopo sessioni di 5 e 20 minuti rilevare RSS/PSS o memoria residente e confrontare con il valore alla stessa schermata dopo il rilascio |
| Presentazione Android | Da Android 12 usare Perfetto con `android.surfaceflinger.frametimeline`, eventi `sched_switch` e frequenza CPU, più categorie atrace `gfx`, `view`, `input` dove accessibili. Filtrare i frame dell'app e confrontare scadenza prevista, presentazione effettiva e durata sul thread principale. `adb shell dumpsys meminfo <pacchetto>` rileva PSS e memoria per categoria |
| Presentazione iOS | Usare una build di prova da Xcode e Instruments con Time Profiler, Allocations o VM Tracker e il profilo di animazioni/presentazione disponibile sul dispositivo. Raccogliere il periodo termico e la frequenza effettiva. Verificare su iPhone i contatori disponibili per OpenGL Compatibility prima di scegliere uno strumento GPU |
| Shader e latenza al tocco | Se driver e build permettono la cattura, usare RenderDoc o Android GPU Inspector per distinguere compilazione, upload e costo dei passaggi grafici. AGI cattura OpenGL ES tramite ANGLE su dispositivi compatibili e con app debuggable. Ripetere le misure di presentazione sul driver nativo. Per input-to-display usare eventi di input e presentazione dello stesso trace se correlabili, oppure una ripresa ad alta frequenza di dito e schermo |

La scelta di Compatibility resta aperta alla convalida G1 sui telefoni. Un profilo grafico automatico richiede prove controllate dei soli effetti secondari. Valutare carico stabile e temperatura su più finestre, verificare gli input a 60 e 30 FPS con passo fisso 1/60 s e controllare la leggibilità. Al momento le misure desktop autorizzano interventi su lavoro ripetuto e allocazioni. Il confronto dei renderer, la gestione termica e l'eventuale integrazione di Swappy dipendono da tracce reali della presentazione e del costo per dispositivo.

Il server display Android di Godot 4.7.2 applica la modalità VSync impostata al contesto di RenderingDevice. Nel percorso OpenGL il getter restituisce `VSYNC_ENABLED` e lo swap viene segnalato al livello della superficie. Questo dato del sorgente non misura il ritmo effettivo su un telefono. La procedura nativa va eseguita prima di valutare una modifica all'integrazione EGL. [Sorgente Godot 4.7.2](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/android/display_server_android.cpp#L979-L1005) · [Android Frame Pacing](https://developer.android.com/games/sdk/frame-pacing)

Per una cattura Android di 45 secondi si può usare questa configurazione. Il file va aperto in Perfetto e confrontato a parità di scenario, refresh e build. Nella stessa sessione si possono raccogliere `adb shell am start -W` per l'avvio e `adb shell dumpsys meminfo <pacchetto>` per PSS. Il C3 interattivo scrive in `user://misura_partita.txt`, recuperabile dalla cartella dati della build di sviluppo. [Perfetto FrameTimeline](https://perfetto.dev/docs/data-sources/frametimeline) · [CLI Perfetto](https://perfetto.dev/docs/reference/perfetto-cli)

```bash
adb shell perfetto --txt -c - -o /data/misc/perfetto-traces/pixel-ultimate.perfetto-trace <<'TRACE'
buffers { size_kb: 65536 fill_policy: RING_BUFFER }
duration_ms: 45000
data_sources { config { name: "android.surfaceflinger.frametimeline" } }
data_sources {
  config {
    name: "linux.ftrace"
    ftrace_config {
      ftrace_events: "sched/sched_switch"
      ftrace_events: "power/cpu_frequency"
      atrace_categories: "gfx"
      atrace_categories: "view"
      atrace_categories: "input"
    }
  }
}
TRACE
adb pull /data/misc/perfetto-traces/pixel-ultimate.perfetto-trace
```

La pioggia e la neve producono primitive 2D sul campo. Scene laterali e replay usano gli strati della vista. Il materiale esplicito MultiMesh usa `tifosi.gdshader`. I picchi residui possono coinvolgere preparazione di font, invio di primitive, upload o compositing. L'atlante più piccolo dimostra una riduzione del lavoro di memoria, mentre attribuire gli altri picchi alla compilazione richiede la cattura. L'API `RenderingServer` ha restituito risultati su llvmpipe. Il timer GPU su hardware, la presentazione Android e la cattura iOS restano da verificare sui dispositivi. [RenderingServer](https://docs.godotengine.org/en/stable/classes/class_renderingserver.html) · [Compilazione delle pipeline in Godot](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html) · [AGI](https://developer.android.com/agi/start)
