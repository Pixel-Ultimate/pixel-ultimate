# Differenze note tra la PWA e il gioco Godot

Qui si annotano i punti in cui Godot **non** fa esattamente come la PWA, con il motivo e chi l'ha deciso, e i difetti della PWA trovati durante il porting
(che si correggono dopo, con una pull request a parte: regola «Parità» di `CLAUDE.md`). Una riga per differenza; chi la cambia aggiorna anche la data.

## IA in partita (14/12/2026)

- I tagli corti liberi confrontano i due lati in base a Visione, lettura tattica, spazi e tempo di corsa. Restano i profili, le statistiche e i bonus di difficoltà precedenti.
- ISO e CLEAR chiudono la sequenza corrente mantenendo la formazione. Lo scarico automatico vale per una singola ricezione e può riprovare se gli handler sono impegnati.
- Prima di restringere la scelta ai ruoli dello schema, il lanciatore cerca compagni entro gittata e ad almeno 3,5 m. Senza candidati mantiene la valutazione di emergenza.
- A zona il vecchio marcatore eredita il posto del nuovo. Se tutti gli schemi offensivi hanno reso poco, la selezione tattica usa i pesi della squadra.
- Prima di un taglio libero si controlla anche lo spazio lungo la corsia. Le linee verso ricevitori già in posizione hanno precedenza su quelle previste. Un cutter marcato può iniziare con un passo opposto se ha tempo, energia e agilità. Il compagno del taglio in coppia rispetta spazio e gittata. Il dai e vai considera il punto di caduta.
- Dal livello medio la scelta finale fra i tre migliori ricevitori considera anche l’appoggio successivo finché lo stall resta sotto 6,5. Il regista dà più peso alla continuità. Le specializzazioni sul lungo e lo stile della squadra influenzano la profondità dei tagli. I bonus di difficoltà restano 0, 2, 4 e 6.
- A uomo un difensore cambia marcatura al massimo una volta per valutazione. Vicino alla meta i difensori più attenti proteggono la profondità contro uno scatto. A zona ogni settore segue una minaccia distinta mentre il portatore ha il disco. Le coperture si aggiornano al cambio di portatore e ogni 0,65–0,88 secondi di simulazione secondo la difficoltà.
- Le prove di parità conservano le decisioni storiche con `RegolePwa.solo_pwa`. Le prove dell’app sono in `tests/unita/test_ia_partita.gd`.

## Differenze volute

| # | Dove | PWA | Godot | Perché, decisione | Data |
|---|---|---|---|---|---|
| D-01 | Partita giocata: caso della grafica | Polvere, scintille, fumo dei superpoteri, scossa dello schermo e la polvere dell'atterraggio dal tuffo (`burst`, `catchPop`, `heroSmoke`, `diveAir`, `render`) usano `Math.random`, lo **stesso** generatore della simulazione: la partita giocata cambia a seconda di cosa si disegna (e di quanti fotogrammi disegna lo schermo). | La grafica ha un suo `Rng` e non sposta mai la simulazione. La partita giocata in Godot è identica alla PWA **senza** grafica (la prova C2 lo verifica). Le probabilità e il gameplay non cambiano: cambia solo quale sequenza di numeri esce. | Regola «Caso» di `CLAUDE.md` e piano §3 (architettura decisa); verificato in M5 (`tests/parita/test_comandi.gd`). | 29/11/2026 |
| D-02 | Partita giocata: dati scritti dal disegno | Il disegno degli omini scrive nei giocatori la fase della corsa, il verso, il braccio del lancio, girate e atterraggi (`p.ph`, `p.fc`, `p.armT`, `p.turnT`, `p.landT`, `p._hx`...), `diveAir` segna `p.dv.landedFx` e `diveProg` azzera `p.dv` quando il giocatore si e' rialzato; il primo disegno scrive anche lo stadio (`G.vn`, `venueNow`). | La grafica tiene questi valori per sé e non scrive nello stato (`grafica` legge il motore e non lo modifica). Il motore non li legge mai (verificato: `p.ph` viene solo azzerato, `p.fc` e `landedFx` mai letti), quindi la partita non cambia. Il verso del tuffo dopo una presa (`p.fc||1`) lo chiede `SessioneMotore.verso` alla grafica. Un tuffo finito resta in `p.dv` (con `end`): la grafica lo considera concluso come se fosse azzerato; il motore lo azzera al punto dopo. Conseguenza visibile (rara, da rivedere con il confronto P4): se lo stesso giocatore prende di nuovo in tuffo nello stesso punto, `HOOKS.toast` non gli rimette la caduta perche' trova ancora `p.dv`. Lo stadio (`G.vn`) lo calcola l'avvio della partita con la stessa funzione, prima del primo disegno, quindi `G.vn` e' uguale. | Architettura (livelli, `docs/ARCHITETTURA.md`). | 29/11/2026 |
| D-03 | Superpoteri | Eroi assegnati prima della partita, trasformazioni a tempo. | Draft in partita, abilità caricate con le azioni, combo con due cariche. | Scelta del proprietario. La parità conserva la modalità storica come riferimento. | 03/12/2026 |
| D-04 | Overall dei nuovi giocatori generati | Gli scarti del profilo influenzano il livello medio in base al ruolo. Le carte generate possono perdere il ruolo D. | Il calcolo centra i profili dei giocatori di Carriera e delle squadre inventate sullo stesso livello. Le carte generate per il ruolo D lo conservano. | Correzione del bilanciamento richiesta dal proprietario, misurata in [Audit Overall](AUDIT-OVERALL.md). | 04/12/2026 |
| D-05 | Progressione Real Player | Una coppia di pacchetti ogni 100 punti. | Traguardi distanziati, primo Super pacchetto a 3100 e nuovi prezzi nel negozio di Real Player. | Rallentamento della progressione richiesto dal proprietario. | 11/12/2026 |
| D-06 | Schermata di avvio | La pagina web si apre senza schermata di avvio. | Al posto del logo di Godot (e nella schermata di lancio di iOS) compare lo stadio del titolo con l'insegna «PIXEL ULTIMATE» (`assets/immagini/avvio.png`, generata da `tools/grafica/genera-avvio.gd`). | Richiesta del proprietario: dall'icona al menu si vede solo Pixel Ultimate. Non tocca gioco né salvataggi. | 12/12/2026 |
| D-07 | Segnalazioni in partita | Il tasto «!» e la pausa permettono di esportare gli ultimi 15 secondi. | Rimossi il tasto, la voce nella pausa, la cattura dello schermo e la raccolta delle posizioni per la segnalazione. I replay delle mete restano disponibili. | Su richiesta del gruppo di sviluppo. Lo strumento serviva durante le prove e richiedeva lavoro aggiuntivo anche durante salti e tuffi. | 13/12/2026 |
| D-08 | Barra del punteggio | Alta `ceil(28/PXS)` pixel di gioco: sugli schermi con i pixel di gioco grandi (tablet, telefoni poco allungati) scende a 12 e i numeri grandi (16) si tagliano sopra e sotto. | Mai sotto 17 pixel di gioco (`PartitaApp.altezza_barra`): i numeri restano interi; dove la barra cresce il campo è più basso di qualche pixel. | Difetto della PWA segnalato dal proprietario. Le prove di parità usano ancora l'altezza della PWA. | 14/12/2026 |
| D-09 | Festa del titolo: scritta in alto | Titolo e squadra scritti sopra la festa, attaccati al bordo in alto, con il contorno nero. | Titolo e squadra dentro una targa come l'insegna del titolo (fondo blu, filo d'oro, ombra), un po' più in basso; il titolo resta su una riga e, se serve, il carattere si rimpicciolisce. | Richiesta del proprietario: scritta più bassa e più bella. Solo grafica. | 14/12/2026 |
| D-10 | Categoria Mixed | Solo Open e Women. | Terza divisione **Mixed** (Italia Mixed: Serie A e B, 30 club; USA Mixed: 48 club nel formato USA di Open e Women, cioè 8 Conference da 6 con le 6 migliori del ranking USA Ultimate 2026 in ogni regione, stagione di Conference e interregionali, Play-in e Nationals; serie «UM», traguardo «Campioni d’America Mixed»; rose dal foglio del proprietario completate con i roster ufficiali USA Ultimate 2026 fino a 28) in Carriera, Partita veloce e Torneo. È un mondo a parte come le Women: i club Mixed giocano solo tra loro e non entrano negli elenchi né nelle estrazioni di Open e Women (`FormatiLeghe.ids()`/`names()` restano quelli della PWA). Rose da 16 con almeno 7 per genere (chi manca è inventato al livello della panchina; nei club USA i nomi dei roster ufficiali prendono ruolo e Overall dai «Posti USA» del foglio, nei club che il foglio non ha da posti tipo ricavati dalla forza, stimata dal rating USA Ultimate). In campo vale il rapporto 4-3 a turni ABBA (4 uomini nella prima meta, poi 3, 3, 4, 4…), per te e per l'avversario; i cambi a mano solo tra lo stesso genere. | Richiesta del proprietario. Interruttore `StatoPartita.mixed`, spento in tutte le partite della PWA: le prove di parità non cambiano. | 14/12/2026 |
| D-11 | Salto e tuffo su Android e iOS | Corsa, molleggio e fondale calcolati a ogni fotogramma. | Nella rincorsa si riusano 16 pose per ciclo, salvo il riflesso della divisa Oro Nero. Il paesaggio scorre con le tribune, i cartelloni hanno una velocità propria. Le stelle restano ferme durante la mira e l’esultanza del pubblico si aggiorna a 15 Hz. | Meno lavoro durante il tocco su richiesta del giocatore. Posizione del cursore, finestre di presa e contatto tra mano e disco seguono il tempo del gioco. | 15/12/2026 |

## Difetti della PWA da correggere dopo il porting

| # | Dove | Difetto | Come si vede | In Godot oggi |
|---|---|---|---|---|
| P-01 | `catchPop` (20-ui/01-base-camera.js) e `drawFx` | La particella «pop» (anello quadrato attorno alle mani dopo una presa) nasce senza `vx`, `vy`, `vz`: al primo `updateFx` la sua posizione diventa `NaN` e non si disegna mai. | L'effetto della presa non c'e' (restano le due scintille). | Uguale alla PWA (non si disegna), per parita'. Correzione: dare velocita' zero alla particella, in una pull request a parte. |

## Differenze volute di disegno della scenografia (tribune e pubblico, M5)

| Dove | Differenza | Perche' |
|---|---|---|
| Nuvole | Con lo strato del cielo separato non seguono lo scorrimento orizzontale della camera (`CX`): il cielo si ridisegna con camera ferma | Costo: il cielo non va ridisegnato a ogni passo della camera |
| Cartelloni LED | Il cambio di scritta dei LED (la vecchia esce in alto, la nuova entra dal basso, ritagliata al cartellone con `ctx.clip` nella PWA) si disegna in nodi con il ritaglio acceso (`NodoRitaglio`), uno per cartellone che scorre, perche' Godot ritaglia un intero elemento e non una parte. Le chiamate di disegno sono uguali alla PWA (test) | Godot non ha un ritaglio parziale dentro un `_draw()` |
| Bordocampo | Le persone e gli oggetti a bordo campo (sprite con le ombre a 16 bit) si calcolano una volta e diventano texture; le righe del fondo campo (rete, sentiero, siepe) si disegnano nello strato, che copre tutta l'altezza del campo: la PWA le limita alle righe sullo schermo. Per questo il disegno e' uguale ma la fase delle righe a due pixel (a passo 2 a partire dalla prima riga visibile) puo' differire di un pixel quando il bordo del campo e' tagliato dallo schermo | Strati trattenuti (costo sul telefono) |
| Tifosi (disegno) | Il pubblico seduto non e' disegnato dallo script: ogni tifoso diverso sta una volta in un atlante (`AtlanteTifosi`, disegnato con il codice della PWA) e una MultiMesh (`PubblicoGpu`) lo mette in scena con uno shader. Saltelli, ola, esultanza alla meta, bandiere e corridoi si calcolano nello shader con le formule di `crowdRow`, a ogni fotogramma (60 Hz come nella PWA). I pixel sono gli stessi: `tools/grafica/confronto-pubblico.gd` confronta la GPU con il disegno diretto, 0 pixel diversi a riposo, nei saltelli, nell'ola e nell'esultanza | Migliaia di rettangoli a ogni ridisegno costavano troppo sul telefono (condizione C3); cosi' lo zoom non ridisegna piu' nulla |
| Tifosi (lampi) | I lampi delle macchine fotografiche alla meta (livelli 4-5) alla GPU usano un altro generatore casuale (hash a virgola mobile nello shader, un tifoso su 97 ogni nono di secondo): in ogni istante lampeggiano altri tifosi, con la stessa frequenza | `ihash` e' un hash intero a 32 bit, ma Godot salva i dati delle istanze a mezza precisione |
| Tifosi (decimali) | Saltelli e ola usano la fase `h mod 2*pi` (mezza precisione) e `sin` a 32 bit: un tifoso puo' saltare qualche millisecondo prima o dopo della PWA | Limite della GPU; non si vede |
| Audio | Gli stessi suoni della PWA, resi una volta in file OGG (`tools/audio/rendi-audio.js`) invece che sintetizzati in tempo reale. Differenze: potenze del pubblico e distanze del lancio a fasce (la presa si scala col volume); niente fischi periodici del pubblico (la PWA li fa ogni 7-14 battute con una scelta casuale: restano quelli della meta avversaria); il tifo dei livelli 2-5 usa un giro di 8 battute reso una volta, con le sorti dei tamburi e delle trombe sempre uguali; le trombette e i battimani ogni tanto sono estratti dal servizio, non dal generatore | Costo sul telefono: sintetizzare in tempo reale in GDScript non e' pensabile (piano, sezione 3.7); le differenze sono di varieta', non di suono |
| Scene a tempo | I calcoli degli omini a pixel (qualche millisecondo ciascuno, fino a otto per fotogramma con le scie) si fanno su piu' processori prima del disegno (`AtletiInParallelo`, WorkerThreadPool): il risultato e' identico al calcolo diretto (provato), solo piu' veloce. Maglie a motivi e divisa Oro Nero: portate (30/11/2026, `test_divise`). Anche cielo e tetto dello Stadio d'Oro sono portati | Costo sul telefono |
| Stadio d'Oro | I riflessi e i fari sono poligoni e sfumature di Godot (nella web tracciati del canvas); le torce dei telefoni disegnate dalla GPU lampeggiano con un caso proprio dello shader; i coriandoli cadono su pixel interi; manca ancora il fotogramma fermo di «Riduci animazioni» (l'impostazione non esiste ancora) | Strumenti di disegno diversi |
| Larghezza dei testi grandi | `ptw` per i caratteri grandi («P» 16 px e «B» 32 px) vale un pixel in piu', come in Chromium: il carattere misura 16,00003 px e `ceil()` arrotonda per eccesso. Non e' una differenza dalla PWA: e' il comportamento della PWA riprodotto | Parita' dei testi centrati |
| Cambi di zoom | Durante la transizione di zoom il campo si ridisegna solo se la scala cambia di oltre il 3% e al piu' ogni 6 fotogrammi, e la scenografia (alberi, rete, corridoi, tetto: non i tifosi, che sono alla GPU) solo se la scala cambia di oltre il 4% e al piu' ogni 9 fotogrammi; nel frattempo il nodo si adatta in larghezza (al piu' un pixel di scarto ogni 25). A zoom fermo i pixel sono identici | Costo sul telefono (C3) |
| P-02 | `pradoSprite` (20-ui/25-prato-dettagli.js) | La memoria degli sprite del prato ha come chiave tipo, misure, seme e colore dell'erba, ma non se la pozzanghera e' fangosa ne' il colore dei ciuffi. Con la stessa squadra di casa le pozzanghere hanno lo stesso seme: se si cambia campo (livello o cura diversi) nella stessa sessione, la pozzanghera mostra lo sprite fangoso (o pulito) del campo di prima. | Una pozzanghera di colore sbagliato dopo un cambio di campo, solo con la pioggia. | Corretto in Godot (la chiave comprende «fangoso» e il colore dei ciuffi): il disegno e' quello giusto per ogni campo. La PWA resta com'e' (congelata). |
| P-03 | `puppet` (20-ui/02-pixel-art.js), scarpa della gamba lontana | Il riflesso della scarpa e' `shade(sh,0.2)` con `sh` gia' `shade(scarpa,0.12)`, cioe' una stringa «rgb(...)»: `shade` legge solo «#rrggbb» (`parseInt(hex.slice(1),16)`), con «rgb(...)» da' NaN e il riflesso viene grigio scuro (51,51,51) invece di una variante della scarpa. | Un pixel grigio sulla scarpa della gamba lontana di ogni giocatore. | **Riprodotto uguale in Godot** (`Pittore.shade` fa lo stesso con un colore non esadecimale): parita' di pixel. Si correggera' dopo, con una pull request a parte, in PWA e Godot insieme. |

## Errori di porting trovati e corretti (per memoria)

| Dove | Errore | Trovato da |
|---|---|---|
| `Prese` (duello in salto vinto) | il segno sul volo si chiamava `duel` invece di `_duel`: gioco uguale, stato diverso | prova densa C2 (M5) |
| `Preparazione.restore_form` | a fine partita `p.b` diventava `{}` invece di `null`: gioco uguale, stato diverso | prova C2 (M5) |
| `IaAttacco` (chiamata di un compagno) | errore nel percorso di chi gioca | `SuiteMotore` (M4) |

## Testi di Guida e Tutorial pensati per il web (da rivedere)

I testi sono quelli della PWA, esportati senza ritocchi (parita'). Alcuni descrivono cose che nell'app non ci sono o non ancora: «Aggiungi a schermata Home», tastiera e controller, scelta della lingua, dimensione dei pulsanti, colonna della carriera, Riconoscimenti. Il corsivo e il grassetto diventano colori (il font a pixel non li ha) e la moneta diventa la parola «monete». Decisione da prendere con il proprietario: quando riscrivere le voci che riguardano solo il web.

Fumetti della carriera: il testo della schermata principale cita «Inizia partita» (nell'app il pulsante provvisorio è «Gioca»). Si allinea con la schermata definitiva.

## Mescolamenti con comparatore casuale (`sort(()=>Math.random()-0.5)`)

La PWA mescola alcune liste (statistiche che calano dopo un infortunio serio, statistiche dei giovani che «esplodono») con `sort(()=>Math.random()-0.5)`. Il risultato di un ordinamento con comparatore casuale **dipende dal motore JavaScript**: Chromium 158 e Node 22 (V8 12.4) danno mescolamenti diversi con lo stesso seme. Non esiste quindi un «comportamento della PWA» unico da riprodurre. Godot usa `Js.ordina_v8`, che rifa l'algoritmo di V8 12.4 (riconoscimento della prima sequenza e inserzione binaria, per le liste sotto i 64 elementi); i riferimenti di parita' (`tools/parita/genera-carriera.js`) installano nella pagina lo stesso algoritmo, cosi' non cambiano con la versione del browser. Per il giocatore l'effetto e' lo stesso (un mescolamento equo).

## Il blasone dei club non si salva (difetto della PWA, da correggere dopo)

Nella PWA il livello storico di ogni club («blasone», `SV.hist[nome]`, 08-evoluzione-campionato.js) e' una proprieta' di `SV.hist`, che e' anche l'elenco delle stagioni giocate (un array). Le proprieta' con nome di un array non entrano nel JSON del salvataggio: dopo un ricaricamento il blasone riparte dal livello che il club ha in quel momento (`anc`), e quindi un club in declino «perde» il suo passato. In Godot il blasone sta in `sv.blasone` (un dizionario) e si salva: nella stessa sessione i risultati sono identici alla PWA (provato in `test_evoluzione_campionato.gd`); dopo un ricaricamento Godot ricorda il vero blasone. Decisione da prendere con il proprietario: tenere cosi' (e' l'intenzione del codice) oppure riprodurre il difetto.

## Festa del titolo: differenze volute o ancora aperte

- **Scritte sulla tela (da decidere con il proprietario)**: nella PWA la tela della festa sta nella pagina ed eredita i CSS del corpo (`font-size-adjust: 0.5`, `letter-spacing: .02em`): le scritte grandi del carattere a pixel escono più piccole (circa due terzi) e le altre un poco spaziate, e quindi cambiano anche le larghezze degli striscioni e quali nomi stanno sui cartelloni. La partita non ha questo effetto. In Godot le scritte hanno la grandezza normale, come in partita; il confronto pixel per pixel toglie quei due CSS (`tools/parita/genera-coppa.js`).
- **Premi**: portata la divisa Oro Nero (30/11/2026).
- **Audio**: la canzoncina e il pubblico sono registrati dal codice originale (OGG), non sintetizzati al momento.
- **«Riduci animazioni»**: come nella PWA segue l'impostazione del sistema (`servizi/accessibilita/animazioni.gd`). Godot la riferisce solo su Windows e macOS; su Android si legge `animator_duration_scale` (da provare su telefono); su iOS non c'è modo senza un componente nativo, quindi resta spenta.

## Riconoscimenti

- **Difetto della PWA riportato com'è**: `ricComp` taglia la chiave all'ultimo «:»; senza «:» toglie l'ultimo carattere, quindi «UT10» è letto come «UT1»: il badge «Primi 10» conta come un badge di carriera in «N su M» e vale 1 nel numero del titolo. Da correggere dopo, con una pull request a parte.
- Mancano l'alone e le scintille che si muovono sui badge più rari (effetti CSS); i badge nuovi lampeggiano.

## Premi (30/11/2026)

- **Manichino Oro Nero**: nella PWA il filetto dorato dei pantaloncini viene disegnato prima dei pantaloncini, che lo coprono. Portato com'è (parità).
- **Ordine dei nomi nell'amministratore**: la PWA ordina con `localeCompare` (regole della lingua del browser), Godot con il confronto naturale senza maiuscole: con nomi accentati l'ordine può differire di poco.
- **Premi letti all'apertura dei Riconoscimenti**: come nella PWA, si leggono solo aprendo quella schermata (al massimo ogni 30 secondi).

## Viste del Campionato (30/11/2026)

- **«Nationals in corso» anche da campioni**: la riga di stato dice «conclusi» solo se la tua squadra è stata eliminata; se vinci resta «in corso» (il campione è scritto sotto il tabellone). Portato com'è dalla PWA.
- **Non ancora portati**: gli stemmi dei club nelle tabelle; la legenda a quadratini colorati è scritta a parole; le spiegazioni dietro la «i» sono un pulsante «Come funziona».
- **Parità a pari merito nelle statistiche**: l'ultimo criterio (il nome) usa il confronto di Godot invece di `localeCompare`.

## Lingue (30/11/2026)

- **Dove avviene la traduzione**: `docs/ARCHITETTURA.md` e `docs/CONTRATTI.md` prevedono un `Testi.prepara()` (femminile → traduzione → moneta), che non esiste ancora. La traduzione passa dal `TranslationServer` di Godot (`servizi/lingua/traduzione_gioco.gd`), così ogni etichetta e pulsante è tradotto senza cambiare le schermate; le scritte dipinte nel campo passano da `Traduttore.campo`. Nello stesso punto ci sono ora il femminile (`nucleo/femminile.gd`; chi lo accende è la schermata, con `ContestoTesti.dichiara`) e la moneta (un carattere a colori, `assets/fonti/moneta.ttf`). I due documenti non sono stati aggiornati: **da confermare con il proprietario**.
- **Difetto della PWA non riportato (moneta nelle altre lingue)**: in inglese, francese e tedesco la PWA mette la moneta prima di tradurre, e le frasi con «crediti» restano in tutto o in parte in italiano. L’app traduce prima (ordine di `docs/ARCHITETTURA.md`) e le frasi escono tradotte, con la parola «credits», «crédits»... al posto della moneta. Anche il femminile, nella PWA applicato prima della traduzione, nell’app vale solo in italiano. **Da far confermare al proprietario**.
- **Scritte dell'app**: `dati/lingue/app.json` contiene le traduzioni delle scritte che la PWA non ha, preparate durante il porting e rilette il 22/12/2026 (non da madrelingua). I loro modelli che cominciano con un testo fisso o un numero vengono provati prima di quelli della PWA, gli altri dopo.
- **Righe fitte**: nelle altre lingue alcuni pulsanti hanno il carattere più piccolo (schermata principale, titolo) e qualche colonna è più stretta; in italiano non cambia nulla, salvo la terza colonna della Partita veloce (30 pixel in meno) e l'etichetta «Lingua» nelle Impostazioni.
- **Diagnostica**: le schermate per le misure sul telefono restano in italiano.

## Punti fissi dell'economia (30/11/2026)

- **Soglia E5 e seme**: con il seme riseminato di `genera-bilanci.js`, Wall City con la rosa ridotta a 16 guadagna 362 crediti a stagione più della rosa intera (la soglia della PWA è 300). Succede uguale nella PWA, perché le carriere sono identiche: non è una differenza di Godot. La soglia è tarata sul seme della prova originale, che non è stata rilanciata; **da far vedere a chi cura il bilanciamento**.

## Colore dei risultati nel calendario della Lega (01/12/2026)

- **Difetto della PWA riportato**: il foglio di stile colora di verde le vittorie e di rosso le sconfitte solo se il risultato è in uno `span` finale, ma il calendario lo scrive in uno `strong`: sul web i risultati sono tutti chiari. L’app fa lo stesso; da correggere in entrambe, se lo si vuole, con una modifica a parte.

## Scritte non tradotte nelle finestre della carriera (01/12/2026)

- **Difetto della PWA riportato**: il testo dell'esonero («I conti sono rimasti in rosso…») e la parola «contro» del cartello di presentazione non hanno una traduzione: nelle altre lingue restano in italiano anche sul web. Dal 22/12/2026 l’app li traduce.

## Impostazioni, «Comandi» (01/12/2026)

- **Editor della posizione**: la web mostra ancora le vecchie icone dei pulsanti «Lancio» e «Hammer» (che non esistono più in partita); l'app mostra handblock e tuffo, come in partita e come dice il testo.
- **Tastiera e controller** (INP-05): stessi tasti della PWA. Due differenze volute: mentre si scrive in una casella i tasti restano lettere e non mettono o tolgono la pausa; il controller non è stato provato con un apparecchio vero.

## Dimensione dell’interfaccia (01/12/2026)

- **Telefono**: la web con «Più grande» e «Molto più grande» passa a disposizioni compatte; l’app non le ha, quindi ingrandisce solo finché restano almeno 675×305 unità (sul telefono 20:9 «Molto più grande» vale circa 1,28 invece di 1,5). Su tablet e schermi grandi i valori sono quelli della web.
- **Rotazione automatica** e **Schermo intero**: sono opzioni del browser, nell’app non servono.

## Misura del font grande nei browser nuovi (01/12/2026)

- Con Chromium 159 il testo a 16 e 32 px della PWA misura un pixel in meno che con il Chromium usato per i riferimenti (per esempio il riquadro «PERFETTO!» delle scene laterali). L’app tiene la misura precedente (`Pittore.ptw`) e `tools/parita/genera-grafica.js` la fissa, così la verifica non dipende dal browser.

## Indicatori delle serie (02/12/2026)

- **Scelta voluta, diversa dalla PWA**: la serie atletica è solo lineette in movimento dietro chi corre (la PWA ha anche il cerchio arancione da fermi). La serie di lancio resta la stella, come nella PWA. Cambiano `grafica/omini/serie_a_terra.gd`, la figura dei Primi passi e un paragrafo di Tutorial e Guida (`TestiManuale.PARAGRAFI_NUOVI`, con le traduzioni in `dati/lingue/app.json`). Da fermi la serie atletica non ha nessun segno: da decidere con il proprietario se serve.

## Morale e affiatamento più rilevanti (02/12/2026)

Scelte dell'app, decise dal proprietario; la PWA non le ha. Nel gioco sono sempre accese; i test di parità (`tests/parita/`) le spengono con `RegolePwa.solo_pwa` per provare che il porting fa come la PWA (i campi solo-app di `StatoPartita` non entrano nell'impronta: `CAMPI_SOLO_APP` in `tests/stato_motore.gd`).

- **Litigi** (`dominio/carriera/litigi.gd`), per gravità dell'affiatamento: sotto 50 lieve (12% a partita, −1,5 di forma in campo), sotto 40 medio (25%, −2,5), sotto 30 serio (40%, −3,5), sotto 20 gravissimo (60%, −5). Lieve e medio fanno pace da soli se l'affiatamento sale di 6 (o torna a 50); dal serio in poi no. Il club interviene dopo 3 partite (lieve, medio) o 2 (serio, gravissimo): manda un avviso in Posta e organizza gratuitamente un incontro (+8/+8/+10/+12 affiatamento). Nel gravissimo, con almeno 14 giocatori in rosa, l’avviso critico anticipa la cessione di quello con l’Overall più basso a metà del valore (−3 morale, +12 affiatamento). La gravità può solo salire. Interventi dell'allenatore e pausa dopo un litigio: sezione «Revisione della Carriera». Stato in `sv.d["lit"]` e `sv.d["litPausa"]`.
- **Morale dentro la partita** (`motore/sistemi/morale_partita.gd`): parte dal morale della carriera; +3 per meta segnata, −3 per meta subita (±6 con un break), scalato dalla difficoltà (più alta: sale meno, scende di più). Dopo un break subito o fatto, con morale alto (oltre 65) la squadra si carica (fino a +2/+3 a tutte le statistiche per il punto dopo); dopo un break subito con morale basso (sotto 45) si sfalda (fino a −3/−4). L'effetto dura un punto. Le partite simulate non lo usano.
- **Serie negativa di lancio** (`Lanci._riuscite_per_uscire`): in carriera servono 4 lanci riusciti di fila per uscirne (2 nella PWA), 3 con affiatamento da 70, 2 da 85.
- **Morale alto (70 o più)** (`Forza.MOR_ALTO`): allenamenti fino al 15% più produttivi, richieste di premio dimezzate (assenti da 85), due imprevisti positivi nuovi («Spogliatoio carico», «Sessione extra volontaria»).
- **Affiatamento e difficoltà** (`Forza.cambia_chem`): ogni cambio di affiatamento in carriera passa da qui; i guadagni sono moltiplicati per 1 / 0,9 / 0,8 / 0,7 e le perdite per 1 / 1,15 / 1,3 / 1,5 (facile, medio, difficile, estrema). Restano fuori il ritorno verso 50 di fine stagione e l'intervento del club nei litigi. Con `RegolePwa.solo_pwa` il fattore è 1.
- **Pagina «Morale e affiatamento»** (`app/schermate/guida_squadra.gd`): raggiunta dal «?» sotto la barra dell'affiatamento; i numeri scritti nel testo sono quelli del codice, da tenere allineati.
- **Vignette** (`app/schermate/vignetta.gd`): per le scuse (si aprono con l'imprevisto) e per i litigi (`sv.d["vig"]`, una volta all'arrivo nella schermata Partita) una scena disegnata a codice e le battute dei giocatori; gli avvisi dei litigi sono le stesse battute. La scusa «fumo» dice «testa annebbiata» invece di «canne» (con `RegolePwa.solo_pwa` resta il testo della PWA).
- **Foto finta** (`dominio/carriera/finta_allenamento.gd`): con morale sotto 40, ogni allenamento individuale ha 6% + 0,7% per ogni punto sotto 40 (massimo 20%) di essere saltato con una foto falsa; la seduta non vale, il morale scende di 4. Si tira il dado solo con morale basso, quindi non sposta la sequenza casuale degli altri casi. Con `RegolePwa.solo_pwa` non accade.
- **Pace da soli a Facile e Medio**: 4 punti di affiatamento invece di 6 (`Litigi.salita`). Titoli delle scuse nuovi e scusa «fumo» anonima (`Scuse.testo`).
- **Barra del morale**: dal rosso (minimo) al verde (massimo), senza la faccina, con il valore (Casa e Società).
- **Overall minimo 42 nei pacchetti di Ultimate Team** (`CarteUt.OVR_MINIMO`, `_alza_al_minimo`): i giocatori veri del catalogo sotto 42 hanno tutte le statistiche alzate di 1 alla volta fino a 42 (massimo 99). Nella PWA le carte più deboli stavano a 38-39.
- **Apertura pacchetti** (`app/schermate/ut_pacchetto.gd`, `interfaccia/ut/carta_ut.gd`, `scoppio_ut.gd`): bordo neutro finché la carta è coperta, giro animato, scoppio di colore e suspense: solo grafica, nessun cambio di numeri.

## Il Greatest (novità dell'app)

- Il disco che esce dal campo con un attaccante a meno di 3 m oltre la portata (`Greatest.EXTRA`) apre una scena a due barre (presa, poi lancio all'indietro): `motore/sistemi/greatest.gd`, due fasi in `Stacco`, disegno in `grafica/stacchi/disegno_greatest.gd`. Nella PWA quel disco è semplicemente fuori.
- Con `RegolePwa.solo_pwa` il Greatest è spento, così le estrazioni casuali e i test di parità restano uguali alla PWA.
- Il lancio all'indietro non rifà il volo vero del disco: si decide con le due barre (verde/giallo/nero) e con il Lancio del giocatore. Se arriva, il compagno prende il disco con `catch_by` (conta due completamenti: il passaggio fuori campo e il rilancio); se non arriva, turnover come «Disco a terra».


- **Mira fuori campo**. Nell’app la mira libera può superare le linee del campo. In quella posizione non aggancia compagni e non chiama un taglio. Le regole di gittata, dispersione e turnover si applicano come per gli altri lanci.

- **Carriera**: una sconfitta parte da −8 morale con recupero verso 60 ridotto al 4,5% per partita. Affiatamento: −2,5 dopo una sconfitta, +1,5 dopo una vittoria (prima dei moltiplicatori per difficoltà). In Conti, cena (+5, 15 crediti) e vacanza (+12, 32 crediti) usano il moltiplicatore del costo per serie.

- **Invasione di campo**: una sola estrazione per partita di carriera in casa con Tribune di livello almeno 3 e oltre il 60% di tifosi, da circa 1 su 40 a 1 su 15. Il cronometro di gioco resta fermo durante la scena.

## Impostazioni e carriera (07/12/2026)

Scelte dell'app chieste dal proprietario; la PWA non le ha.

- **Difficoltà modificabile** (`CarrieraApp.cambia_difficolta`): nella PWA si sceglie con l'allenatore e non cambia più. Nell'app si cambia quando si vuole da Impostazioni › Carriera e vale dalla partita dopo (il motore la legge a ogni partita: avversarie, `plus`, frequenza degli allenamenti, affiatamento). Per i Riconoscimenti conta la più bassa giocata nella stagione (`sv.d["diffMin"] = {s, k}`, `RiconoscimentiApp.difficolta`); un cambio prima della prima giornata vale da solo. `diffMin` passa con la carriera nel cambio di lega (`LegaIncrociata.switch_league`). A stagione in corso, se il cambio sposta il badge della stagione, prima si apre un avviso con «Annulla» (`CarrieraApp.avviso_difficolta`): chi alza sa che il badge resta quello della difficoltà più bassa giocata, chi abbassa che il badge scende anche se poi rialza.
- **Opzioni dentro le Impostazioni**: il Menu della carriera ha Guida, Impostazioni e Menu principale. Le Opzioni della PWA (difficoltà, durata, salvataggi, nuova carriera) sono la prima scheda, «Carriera», delle Impostazioni aperte dalla carriera (`app/schermate/opzioni_carriera.gd`). Le schede sono Partita (difesa, meteo, salti e tuffi), Comandi, Schermo e audio, Generali (lingua, suggerimenti, statistiche anonime): la lingua e i suggerimenti valgono per tutto il gioco e non stanno più in Partita. I paragrafi della Guida che ne parlano sono in `TestiManuale.PARAGRAFI_NUOVI`.
- **Niente scheda «Avanzate»**: la Diagnostica serve a chi sviluppa e si apre toccando 7 volte la versione in Impostazioni › Generali.
- **Tasti lontani dai bordi** (`Layout.DISTANZA_TASTI`, 20 pixel più i margini sicuri): «Indietro», la barra della carriera con stemma, club e «Menu», la pausa in partita (52×26). La scritta della meta nella barra nera parte dal margine sicuro sinistro (`VistaPartita.inizio_meta`).
- **Scelta della divisione**: bandierine a colori pieni con un filo scuro, il numero di squadre di ogni campionato e «Scegli ›». La bandiera del Regno Unito ha le croci in proporzione all'altezza sotto i 132 pixel delle schede della PWA (sulle bandierine la croce rossa copriva tutto).

## Consigli in partita al posto delle prove dei Primi passi (07/12/2026)

- **Cosa cambia**: la PWA, nella prima partita, mette da parte la partita vera e fa fare sedici prove in fila su una copia (PrimiPassi). L'app invece
  dà consigli nella partita vera (`app/modalita/consigli_partita.gd`): quando capita per la prima volta una situazione (pull, disco in mano, stall oltre
  4 secondi, meno di 20 metri dalla meta, primo passaggio completato per il taglio, tre per il lancio alto, difesa manuale, schemi dopo la prima meta)
  il gioco si ferma e un riquadro in alto lo spiega. Il primo tocco fa ripartire; nei gesti (passaggio, taglio, lancio alto, difesa) è già l'inizio
  del gesto, nel pull (a tempo) e negli schemi (un tasto) fa solo ripartire. I testi sono quelli dei Primi passi.
- **Perché**: richiesta del proprietario dopo la prova su iPhone: imparare giocando, non con un percorso fisso.
- **Salvataggio**: i consigli visti stanno nello stesso file dei Primi passi, nella voce nuova `c` (un file di prima vale «nessun consiglio visto»);
  `spento` vale per entrambi, quindi chi aveva già finito o chiuso i Primi passi non li vede.
- **Parità**: con `RegolePwa.solo_pwa` la partita usa ancora le prove dei Primi passi della PWA (le prova `tests/integrazione/test_primi_passi.gd`);
  i consigli li prova `tests/integrazione/test_consigli_partita.gd`. Nella prima partita di carriera la finestra degli schemi si apre comunque.
- **Non coperti dai consigli** (restano nel Tutorial e nella Guida): presa in tuffo, handblock, tuffo difensivo, isolamento, timeout, serie.

## Schemi, tuffi e font dopo la prova su iPhone (07/12/2026)

- **Schemi a sequenza** (`Playbook.parti_senza_centrale`): nella PWA, se chi ha il disco non passava all'handler centrale (schema in preparazione), nessuno tagliava fino allo stall 6, quando lo schema si abbandonava. Nell'app, dopo 1,5 s con il disco in mano lo schema parte comunque da dove si trova il disco, senza abbandonarlo. Misura (8 partite, tu in attacco senza lanciare): tempo con al massimo un compagno in movimento dal 25% al 3%, soste oltre 2 s da 23 a 2 (la piu' lunga da 7,2 a 3,2 s).
- **Presa in tuffo sul campo** (`Prese._prepara_scivolata`, `scivola_tuffi`): nella PWA il tuffatore restava dov'era (fino a 5 m dal disco), il disco tornava indietro da lui e il tuffo, disegnato sempre in orizzontale, poteva lasciare il disco ai piedi. Nell'app scivola verso la presa in 0,3 s. Sul lato del tuffo si tiene conto della portata delle braccia (2,2 m), fino alla distanza disponibile. Chi manca la presa si ferma prima. Il disco segue la mano del portatore anche nel replay.
- Tutte e due si fermano con `RegolePwa.solo_pwa` (test di parità).
- **Spazio tra le lettere**: il testo dei menu ha 1 pixel tra le lettere (`TemaPixel.SPAZIO_LETTERE`), come il `letter-spacing:.02em` della PWA che il porting non aveva.
- **Margini sicuri**: il margine dal bordo è il più grande tra il minimo e quello del telefono (`Layout.dal_bordo`), non più la somma. Su iPhone in orizzontale iOS riserva lo stesso spazio (circa 59 punti) su entrambi i lati e né iOS né Godot dicono da che parte sta l'isola: la colonna della carriera si sposta da sola solo su Android, dove il margine è asimmetrico. Vale anche per la Guida (la testata in tedesco ora ci sta a 667 pixel); le finestre larghe 900 (`costruisci_finestra`) restano a larghezza fissa solo se avanza spazio contando insieme distanza dei tasti e margini sicuri, come prima.

## Pull, camera e liste dopo la seconda prova (08/12/2026)

Scelte dell'app chieste dal proprietario; con `RegolePwa.solo_pwa` (test di parità) tutto torna come nella PWA.

- **Pull** (tempo in aria sostituito dal «Volo del pull» del 22/12/2026, in fondo; restano bravura, `PM_SPD_APP` e `PULL_ERRORE_APP`) (`IaLanciatore.tempo_in_aria`, `ComandiGiocatore.pm_spd`, `pull_tocco`): nella PWA un buon pull non dava alla difesa più tempo per arrivare: misurato, lasciava il difensore più vicino perfino più lontano dal disco. Nell'app tempo e altezza del volo si moltiplicano per `PULL_ARIA` (0,95 · 1 · 1,15 · 1,3 per brick, corto, buono, ottimo) e per la bravura del lanciatore (`1 + (pull_skill - 60) · 0,002`). L'indicatore corre di `PM_SPD_APP` (0,85 · 1 · 1,18 · 1,3 per difficoltà) e l'errore del tocco cresce di `PULL_ERRORE_APP`. Misura (distanza media del difensore più vicino al punto di caduta): buono 48,2 → 42,2 m, ottimo 53,9 → 44,2 m. Prova: `tests/unita/test_pull_app.gd`.
- **Camera** (`CameraPartita.aggiorna`): la PWA insegue il bersaglio con un avvicinamento esponenziale, che parte di colpo a ogni cambio di bersaglio e fa scattare la vista su e giù. Nell'app x e y seguono una molla smorzata criticamente (nessun rimbalzo), la cui velocità cambia gradualmente; in verticale c'è una zona morta di ±0,9 m. Lo zoom non cambia, perché `attesa_zoom` lo usa nel gioco. Prova: `tests/unita/test_camera_morbida.gd` (primo passo 0,10 m contro 0,80 m, nessun superamento del bersaglio).
- **Liste che scorrono** (autoload `Scorrimento`, `IndizioScorrimento`): il tocco che ferma una lista ancora in corsa non arriva ai pulsanti; una lista verticale che continua sotto il bordo mostra una sfumatura con una freccetta finché non si arriva in fondo.
- **«Salta» del replay** in basso a destra, sopra il margine sicuro; **niente tasto musica** in «Altro» del titolo.
- **Apertura dei pacchetti** (`RaggiUt`, `UtPacchetto`): raggi e pioggia di quadratini che la PWA non aveva (era già indicata come «provvisoria»). Solo grafica, con un caso suo; con le animazioni ridotte non ci sono.

## Ultimate Team e Torneo nella veste da gioco (08/12/2026)

Richiesta del proprietario: le pagine sembravano moduli. Cambia solo la veste, non le regole né i dati salvati.

- **Scelta della modalità** (`SchermataUtModalita._voce`): carte colorate con l'icona in un tondo e una riga sola di spiegazione. Nella PWA le schede erano uguali e grigie, e la spiegazione delle Sfide online era più lunga.
- **Hub contro il computer** (`SchermataUtComputer`): in pagina restano forza, gettoni, gemme, il tasto della difficoltà, i sei turni, «Gioca»/«Simula» (o «Nuovo torneo») e i tasti di squadra, equipaggiamento, Negozio e obiettivi.
  - Gli obiettivi (barra di avanzamento e «Riscuoti») e la difficoltà (quattro tasti a colori, `SceltaATasti`) si aprono in una finestra. Nella PWA erano in pagina.
- **Creazione del Torneo** (`SchermataTorneo._creazione`):
  - la scheda della tua squadra mostra lo stemma grande e la forza;
  - squadre, avversarie, difficoltà e durata si scelgono con tasti grandi (`SceltaATasti`) al posto delle tendine;
  - cerca e filtri sono nella finestra «Cambia squadra», dove l'elenco si costruisce a pezzi e la forza dei club si scrive poco a poco;
  - la spiegazione lunga è dietro «Come funziona».
- **Tabellone** (`SchermataTorneo._disegna_tabellone`):
  - ci sono tutti i turni, anche quelli ancora da giocare;
  - ogni riquadro ha misura fissa, così posizioni e linee si calcolano una volta e si disegnano una sola volta;
  - il cammino della tua squadra è in oro e in fondo c'è la coppa con la vincitrice.
- Prove: `tests/integrazione/test_schermata_torneo.gd` e le nuove verifiche in `tests/integrazione/test_ut_app.gd`.

## Amministratore senza squadra online (08/12/2026)

Nella PWA il pulsante «Amministratore» era visibile solo a chi aveva un profilo online. Nell'app Godot la voce «Amministrazione» sta in «Altro» e si vede subito, quindi il codice funziona anche senza profilo: `UtOnline.assicura_accesso()` crea un accesso anonimo di servizio (file `ut_accesso_servizio`, solo il token di rinnovo) la prima volta, e `_db` lo usa quando non c'è un profilo con accesso. Stessi percorsi e stesse regole di Firebase (`ut/ctl`); non cambia `docs/firebase-rules.json`. `UtAmministrazione.visibile()` non serviva più ed è stata tolta.

## Revisione della Carriera (08/12/2026)

Scelte dell'app; la PWA non le ha. Con `RegolePwa.solo_pwa` sono tutte spente (i test di parità restano quelli). Prove: `tests/unita/test_carriera_revisione.gd`, `tests/unita/test_morale_litigi.gd`.

- **Resa degli allenamenti** (`Potenziali.resa_allenamento`, usata da `Staff.train_mul` al posto di `car_grow_k`): nell'app `car_grow_k` vale 1 da #229, quindi gli allenamenti rendevano uguale per tutti e una riserva che non giocava mai cresceva quasi come un titolare (simulazione: lo stesso talento a 27 anni 81 da riserva in Serie A, 79 da titolare in B). Ora la resa è `(0,4 + 0,6 × impiego) × sfida(livello della serie − Overall)`: l'impiego è la quota di partite in linea nella stagione (all'inizio pesa quella prima; 0,5 per chi non ha storia), la sfida è la stessa funzione delle partite (`ProvePotenziale.sfida`). Niente eccezioni per età o club. Con le stesse 20 stagioni simulate, a 27 anni: titolare in A 83, in B 78, in C 74,5, riserva in A 67.
- **Ancora delle squadre del computer** (`CampionatoIA.evolve_league`): #229 escludeva prospetti e under 26 dalla correzione verso il livello storico, in su e in giù; con le regole dell'app le serie salivano senza freno (in 20 stagioni C da 50 a 63, B da 68 a 78; nella PWA restano ferme). Ora l'esclusione vale solo per le spinte in su (il potenziale estratto dei prospetti resta il loro); quelle in giù valgono per tutti. Con questo le serie restano come nella PWA (C 49-52, B 67-69, A 80-86 in 20 stagioni). **Da rivedere con chi ha scritto #229.**
- **Contratti** (`dominio/carriera/contratti.gd`): ogni giocatore della tua rosa ha 1-4 stagioni (`p.ctr`; la durata per età e situazione è in «Contratti più dinamici e richieste di rinnovo»). Chi arriva firma per gli anni della sua età; a inizio carriera (e nei salvataggi vecchi) la durata che resta si assegna dal nome, tra 1 e 2-3 stagioni, così i veterani non scadono tutti insieme. Nell'ultima stagione si rinnova dalla scheda: chiede gli anni della sua età (e della sua importanza) e un aumento (5%, +10% se è tra i 7 migliori e gioca almeno metà delle partite, fino a +15% se è sopra il livello della squadra, −5% dai 32 anni; massimo 30%), che si rinegozia da capo a ogni rinnovo (`p.rinn`, in `Economia.wage_of`). Rifiuta se è scontento, se ha annunciato il ritiro o se è valido ma gioca meno del 30% delle partite. A fine stagione chi è in scadenza va tra gli svincolati del mercato (−2 morale per ogni titolare); se la rosa scendesse sotto il minimo, i migliori restano un anno con +5%. Avvisi importanti a inizio stagione e tre partite prima della fine. Chi è in scadenza vale il 25% in meno in cessione. Le squadre del computer non hanno contratti.
- **Freccia di tendenza** (`dominio/carriera/tendenza.gd`, `SegniGiocatore.tendenza`): verde in crescita, gialla stabile, arancione in calo, nella scheda e nella tabella della rosa. Confronta l'Overall di oggi con quello di 10 partite fa (l'estate conta come una partita); si accende oltre 0,8 punti e si spegne sotto 0,4. Non guarda il potenziale. Stato in `p.tnd`.
- **Litigi, interventi dell'allenatore** (`Litigi.intervieni`, dalla Posta): solo nei litigi seri e gravissimi, e con una sola proposta (`Litigi.intervento`): nel serio il colloquio con i due (6 crediti × serie, +25% di probabilità di pace alla partita dopo), nel gravissimo la mediazione del club (20 crediti × serie, +40%). I litigi lievi e medi non chiedono decisioni: si chiariscono da soli se l'affiatamento risale, altrimenti interviene il club. La riunione di squadra non c'è più. Quando un litigio finisce le sue decisioni si chiudono (`Litigi._chiudi_avvisi`): prima restavano aperte e, con un litigio nuovo in corso, nella Posta comparivano anche quelle dei litigi vecchi. Un intervento per giornata; la probabilità non supera mai il 75% e dopo ogni partita senza pace si dimezza. Il gravissimo aspetta 2 partite e alla prima arriva l'avviso critico con il nome di chi verrebbe ceduto. Dopo ogni litigio chiuso, per 3 partite non ne nasce uno nuovo (niente spirali).
- **Spiegazioni**: il programma automatico dice perché ha scelto la seduta di squadra (condizione media, indirizzo fissato, punti attesi) e i lavori individuali (priorità, infortunato, stanco, margine più alto). Lo staff mostra gli schemi dell'analista, quelli del livello dopo e il vantaggio medio e massimo contro le squadre del tuo campionato, calcolato con `Tattica.tactic_plan` come nelle partite simulate. Il bilancio segnala i contratti in scadenza; acquisto e rinnovo dicono quanto costano fino a fine campionato.

## Rifinitura della Carriera (09/12/2026)

Ritocchi di valori dopo simulazioni di 20 stagioni del mondo (3 squadre: A, B, C; prima e dopo). Solo app, spenti con `RegolePwa.solo_pwa`; i salvataggi restano compatibili (`p.ctr` arriva al massimo a 5 dopo un rinnovo). Prove: `tests/unita/test_carriera_revisione.gd`.

- **Contratti fino a 4 stagioni** (`Contratti.durata_per`, `ANNI_MAX` 3 → 4): alla durata dell'età (3 fino a 23 anni, 2 fino a 29, poi 1) si aggiunge una stagione per un giovane promettente (fino a 23 anni, con almeno 6 punti di Overall ancora da guadagnare: `MARGINE_PROMESSA`) e per un titolare importante fino a 34 anni (`ETA_IMPORTANTE_MAX`) che non è in calo (freccia di tendenza); un veterano di 30-33 anni in forma che è uno dei 3 migliori della rosa (`PILASTRI`, `ETA_PILASTRO_MAX`) ne aggiunge due. Quindi un trentenne non firma per forza una stagione alla volta: il migliore della rosa in forma firma per 3 stagioni fino a 33 anni e per 2 a 34; se è in calo resta agli anni dell'età; chi non è titolare firma per una. Chi arriva dal mercato conta solo come giovane promettente. Effetto misurato: circa 10-15% di rinnovi in meno per stagione, rifiuti rari come prima (circa 1 ogni 150-200 giocatori), monte stipendi invariato.
- **Prezzo dopo i 30 anni a gradini** (`Economia.price_of`, `PREZZO_30` 0,85 e `PREZZO_31` 0,7): nella PWA il valore passa da ×1 a ×0,55 nel compleanno dei 31 anni (−45% in un colpo). Ora 30 anni ×0,85, 31 ×0,7, dai 32 ×0,55 come prima: cala per gradi come il fisico. Il prezzo è anche la base delle offerte e dei limiti del mercato del computer: le serie restano allo stesso livello.
- **Resa minima della sfida** (`ProvePotenziale.SFIDA_MIN` 0,65 → 0,72): chi è molto più forte della sua serie o dei suoi avversari cresceva al 65% (partite e allenamenti). Un talento raro in Serie C (potenziale 84) arrivava a 76 a 29 anni contro 78-79 in B e 83 in A; ora a 77. Il vantaggio delle serie alte resta, quella bassa pesa un po' meno. Nessun effetto sul mondo del computer.
- **Squadre del computer** (`CampionatoIA.evolve_league`): la correzione verso il livello storico, ogni stagione, tocca gli 11 migliori di ogni rosa. Con le regole della PWA i veterani perdevano anche molta tecnica (−2/−4 in 5 anni, mentre l'età da sola la tiene ferma fino ai 36) e i giovani si fermavano verso i 24 anni. Nell'app:
  - i giovani sono un po' più protetti dalla correzione in giù: un under 24 la salta con probabilità 0,6 (`SALVA_GIOVANI`, PWA 0,4), uno di 24-25 anni con 0,3 (`SALVA_24_25`, PWA 0). In 5 anni un giovane del computer in B o C guadagna circa +4/+5 di Overall invece di +3;
  - dai 30 anni la correzione in giù toglie tutto al fisico e metà alla tecnica (`TECNICA_VETERANI` 0,5): i veterani calano ancora, la tecnica più piano (−2 in 5 anni);
  - per compensare chi ora è protetto, la correzione recupera l'88% della distanza invece dell'80% (`FORZA_CORREZIONE`). Senza, le serie B e C salivano di 2-3 punti in 20 stagioni; così salgono di circa 1 punto in media (B 67-68 → 69, C 51,5 → 53), con annate più forti e più deboli;
  - **annate delle serie** (`CampionatoIA.onda_serie`, stato in `sv.d.onda`, nei salvataggi vecchi parte da zero): ogni serie ha un'onda che sale e scende piano (ogni anno resta il 70% di quella prima più un passo casuale fino a ±1,6, al massimo ±3 punti), sommata al livello a cui la correzione porta le sue squadre. Le medie restano quelle di prima, ma in qualche stagione una serie intera è un po' più forte e in altre un po' più debole;
  - un buon giocatore che è titolare in una squadra del computer (almeno al livello della sua rosa) smette un anno dopo (`VitaGiocatori.RITIRO_IA_RINVIO`); chi non gioca o è sotto il livello smette come prima. Per i giocatori della tua rosa la regola c'era già (`ret_score`: chi gioca almeno il 70% delle partite smette più tardi, chi gioca meno del 25% prima).
  La crescita di chi non gioca (0,4 della crescita di un titolare) resta quella della PWA: chi non gioca cresce meno.
- **Verificati e lasciati com'erano** (già equilibrati): invecchiamento (fisico circa −1 all'anno dai 30, tecnica stabile fino ai 36), fasce e pesi del potenziale (`ProfiliPotenziale`), aumenti di contratto e soglia di impiego per i rifiuti, politiche delle squadre del computer, entrate e stipendi per serie.

## Contratti più dinamici e richieste di rinnovo (10/12/2026)

Solo app, spenti con `RegolePwa.solo_pwa`. Nessun campo nuovo nei salvataggi: la richiesta di rinnovo è un avviso della Posta (`act: "rinnovo"`) e il contratto è sempre `p.ctr`.

- **Durata per età senza gradini** (`Contratti.base_eta`, `CURVA_ETA`): la base non è più «3 fino a 23, 2 fino a 29, 1 dopo» ma una curva in linea retta tra [20 anni 3,4], [23 3,0], [26 2,6], [29 2,1], [32 1,4], [35 1,0] (a 27 anni 2,4; a 31 anni 1,6). `Contratti.durata(eta)` è la base arrotondata; da 35 anni al massimo 2 stagioni, da 38 una.
- **Forma e contesto con la virgola** (`Contratti.durata_per`): al punteggio dell'età si sommano, e solo alla fine si arrotonda (1-4 stagioni):
  - fino a 25 anni: il margine che il giocatore ha ancora da crescere (potenziale meno Overall, fino a +1,0 con 8 punti o più) al posto del vecchio «giovane promettente»;
  - titolare importante (tra i 7 migliori): +0,6 pesato dall'impiego (da 0,3 a 0,8), +0,4 se è uno dei 3 migliori, +0,3 se la freccia di tendenza è in crescita;
  - in calo: −0,5 e le spinte dell'importanza non contano;
  - dai 26 anni: −0,4 se non è tra i 7 migliori, −0,3 se gioca quasi mai.
  Per esempio il migliore della rosa, stabile: 27 anni 3 stagioni, 31 anni 3, 33 anni 2, 35 anni 2; lo stesso in calo: 2, 1, 1. Due giocatori di 28 anni, una stella e una riserva, chiedono 3 e 2. Chi arriva dal mercato (senza posto in rosa) conta per età e margine di crescita.
- **Rinnovo in anticipo** (`Contratti.richiesta`/`rinnova`): con 2 o più stagioni che restano il giocatore accetta di parlarne alle stesse condizioni (scontento, ritiro, poco spazio) e gli anni chiesti si sommano a quelli che restano, senza superare la stagione in corso più `ANNI_MAX` (5 in tutto). Con un contratto già lungo non c'è niente da rinnovare. Nell'ultima stagione funziona come prima.
- **Richiesta spontanea** (`Contratti.richieste_spontanee`, chiamata da `fine_stagione` dopo la discesa dei contratti): chi ha 2 stagioni che restano, non si ritira, è contento (`Tifosi.mood_key` «g»), non è in calo, è un titolare importante e le sue condizioni sono accettabili scrive alla Posta («sta bene qui e chiede di rinnovare il contratto con un anno di anticipo»). Al massimo `RICHIESTE_MAX` = 2 a stagione, i più forti, così la Posta non si riempie di decisioni. I pulsanti sono «Rinnova · N stagioni · +X%» (calcolati al momento: forma e squadra possono cambiare) e «Più avanti». La decisione resta aperta finché al giocatore restano 2 stagioni (`Posta.al_open`); intanto la sua scheda offre «Rinnova» (`Contratti.richiesta_aperta`). Se si rifiuta, si riparla l'anno dopo con le regole di sempre.

## Ritocchi dopo la prova su iPhone (10/12/2026)

Solo app, spenti con `RegolePwa.solo_pwa`. Nessun campo nuovo nei giocatori: il registro degli imprevisti sta in `sv.d.impr` (nei salvataggi vecchi manca e riparte da zero).
Prove: `tests/unita/test_morale_litigi.gd`, `tests/unita/test_mercato_giovani.gd`, `tests/unita/test_squadre_storiche.gd`, `tests/integrazione/test_scheda_azioni.gd`, `tests/integrazione/test_scorrimento.gd`.

- **Imprevisti più rari** (`Imprevisti`, `Scuse.roll`, `FintaAllenamento`): nella PWA, con il morale basso, una scusa (feste, testa tra le nuvole, ferie...) arrivava anche dopo una partita su tre, e allo stesso giocatore più volte. Ora la probabilità delle scuse è dimezzata (`SCUSE_K_APP` 0,5), tra una scusa e l'altra passano almeno 4 partite di campionato (`SCUSE_PAUSA_APP`) e ogni giocatore ne ha al massimo una a stagione. La foto falsa dell'allenamento (già solo app) scende da 0,06 + 0,007 a punto (fino a 0,2) a 0,04 + 0,004 (fino a 0,12), al massimo una a settimana per la squadra e una a stagione per giocatore.
- **Giovani inventati nel mercato** (`Mercato.giovane_generato`): circa un mercato su tre (`GEN_GIOVANE_P` 0,3) tra i «Giovani» compare un ragazzo inventato di 17-19 anni, 3-5 punti sopra il giovane vero più pronto (`GEN_GIOVANE_SOPRA`), con un potenziale da «buono» a «talento» (riferimento +4/+14). Ha un generatore suo (dal seme del mercato), quindi il resto del mercato resta uguale; costa come uno svincolato.
- **Club storici che non si spengono** (`CampionatoIA.sotto_blasone`, `MercatoIA.RINFORZO_*`, `CampionatoIA.RITORNO_BLASONE`): nella PWA una squadra con tanti veterani (per esempio la Fotta) perdeva forza quando quella generazione smetteva e il suo livello storico la seguiva in basso. Ora un club sceso di almeno 2,5 punti sotto il suo blasone va sul mercato d'estate per rinforzarsi (+0,45 di probabilità di muoversi, budget ×1,5, passa subito dopo le inseguitrici) e il suo livello storico risale ogni anno del 12% della distanza dal blasone; chi sale sopra il blasone resta libero di salire. Misura su 8 carriere da 12 stagioni: le sei squadre più forti della Serie A finiscono in media a 86,4 invece di 85,0 (partono da 88), la Fotta Offence a 88,1 invece di 85,4 (parte da 90); la media della Serie A resta 82,1 come all'inizio (con le regole di prima scendeva a 81,3), B e C cambiano di mezzo punto.
- **Scheda del giocatore**: prima le azioni (riposo, colloquio, rinnova, cedi...), poi le linguette; il confronto parte da «Nessuno» e si apre solo scegliendo un compagno (nella PWA confronta subito con il primo).
- **Posta**: il titolo «Avvisi» e quelli dopo il primo hanno 14 px sopra invece di 6, il titolo della giornata resta attaccato e prende il colore delle intestazioni.
- **Festa del titolo**: «Campioni di...» e il nome della squadra sono più grandi (6% e 3,6% dell'altezza dello schermo, fino a 34 e 20 px, invece di 3,6% e 2,1%).

## Difesa, simulazione per eventi e riconoscimenti (14/12/2026)

- In Carriera e Partita veloce si sceglie fra manuale (1) e saltata (2). Il vecchio valore 0 diventa 1 al caricamento. In Torneo e Ultimate Team si difende sempre a mano. In Ultimate Team sono disabilitati anche i comandi per simulare la meta e la partita intera. Il salto dei replay rimane indipendente.
- Prima del pull, «Simula meta» genera una sequenza di passaggi e cambi di possesso. «Salta» si ferma al primo recupero o alla meta avversaria. Le posizioni e la fatica sono stimate per evento. Il motore registra prese, intercetti e mete. Il modello non riproduce esattamente ogni traiettoria o i risultati a parità di seme. Dopo 96 eventi si completano i passaggi successivi fino alla meta per limitare la durata. Le tracce di parità usano ancora la simulazione originale. La simulazione di una partita intera in Carriera è invariata.
- I badge di carriera si estendono alle difficoltà inferiori e, in EUCF, ai piazzamenti inferiori del podio. Resta valida la difficoltà minima della stagione. La lettura completa i vecchi registri senza sostituire i risultati esistenti. I dati passano su disco al normale salvataggio del registro.

## Difficoltà Dinamica in Carriera (14/12/2026)

Novità dell'app, decisa dal proprietario; la PWA non la ha. Progetto e scelte in `docs/PROPOSTA-DIFFICOLTA-DINAMICA.md`, regole di Retro Bowl studiate in `docs/STUDIO-DIFFICOLTA-RETRO-BOWL.md`. Con `RegolePwa.solo_pwa` non esiste (vale Facile).

- **Contatore** (`Forza.dyn_*`, campo `dynP` della carriera, da 0 a 24): 3 tacche per livello (0 Facile, 3 Medio, 6 Difficile, 9 Estrema, fino a 24 = Estrema +5). Una carriera nuova parte da Medio; chi passa alla Dinamica la prima volta parte dal livello della difficoltà fissa che aveva. Dopo ogni partita di carriera, anche simulata: +1 vittoria, +2 con uno scarto di almeno metà dei punti della durata (per eccesso), −1 sconfitta, −2 con lo stesso scarto. Conta la difficoltà con cui la partita è cominciata; il livello resta fisso per tutta la partita, anche sospesa.
- **Leve** (`motore/formule/difficolta.gd`): a un livello intero da Facile a Estrema ogni valore è quello della difficoltà fissa (prova `test_dinamica_motore.gd`: stessa partita estrazione per estrazione). Fra due livelli si interpolano bonus delle avversarie (`DIFF_PLUS`), IA (`DIFF_AI`, riga calcolata all'avvio in `g.ai_dyn`), barra di stacco (`CINE_DK`), velocità del pull (`PM_SPD_APP`), morale in partita (`PIU`/`MENO`), rischio dei possessi rapidi e partite simulate (`Forza.scarto_rapido`). Oltre Estrema salgono solo le avversarie delle partite giocate: +1,2 a tutte le statistiche per livello (+12 a Estrema +5, sempre al massimo 99), IA verso `DIFF_AI_OLTRE`, barra di stacco fino a 0,5. Pull, morale, allenamenti (`n`), affiatamento e litigi restano quelli di Estrema; aiuti e traiettorie seguono il livello intero.
- **Partite simulate**. La Carriera usa ora la curva descritta nella sezione «Economia e simulazioni della Carriera». Restano identici i gradini interi delle difficoltà fisse e della Dinamica.
- **Riconoscimenti**: per ora la Dinamica non ne dà. In `diffMin` vale come la più bassa di tutte: una stagione in cui l'hai usata (dopo la prima giornata) resta senza riconoscimenti.

## Revisione della Carriera: stagioni, contratti, mercato e crescita (15/12/2026)

Solo app, spenti con `RegolePwa.solo_pwa`. Nessun campo nuovo nei salvataggi. Prove: `tests/unita/test_contratti_rosa.gd`, `tests/unita/test_mercato_portata.gd`, `tests/unita/test_potenziale_strutture.gd`, `tests/integrazione/test_nuova_stagione_thread.gd`.

- **Cambio di stagione** (`CarrieraApp.nuova_stagione`, `VeloAttesa`): `GiroStagione.new_season` gira in un thread, con un velo «Prepariamo la nuova stagione» che blocca i tocchi; il salvataggio arriva alla fine, sul thread principale. Il mercato estivo delle altre squadre (`MercatoIA.ai_market`) tiene una scheda per squadra (forza, stipendi, prezzi) e la ricalcola solo per le squadre toccate da un'operazione: stesso risultato bit per bit (impronta su 3 squadre × 3 semi × 3 estati), da 8 a 12 volte più veloce (3 estati: Serie A da 14,5 a 1,2 s, USA da 26,3 a 1,8 s).
- **Contratti iniziali distribuiti** (`Contratti._anni_iniziali`, `assegna_iniziali`): alla prima stagione scade il 27% dei contratti (`SCADENZE_PRIMO_ANNO`); gli altri durano da 2 stagioni fino alla durata dell'età. Se una rosa ne ha più del 30% in scadenza (`SCADENZE_MAX`), i migliori in eccesso passano a 2 stagioni. Prima si poteva perdere metà squadra alla prima estate.
- **Rosa corta ed età** (`Contratti.fine_stagione`, `completa_rosa`, `VitaGiocatori.retire_own`): con la rosa sotto il minimo restano per forza solo i giocatori in scadenza fino a 33 anni (`ETA_TRATTENUTO_MAX`); dai 40 anni (`ETA_RITIRO_FORZATO`) chi ha annunciato il ritiro lascia comunque. I posti che mancano per arrivare a 12 li riempiono ragazzi del vivaio, come i provini, con un avviso nella Posta. Prima un veterano poteva restare in squadra all'infinito.
- **Rinnovi in blocco** (`Contratti.da_rinnovare`, `consigliato`, `anteprima_consigliati`, `rinnova_consigliati`; Rosa, pulsante «Rinnovi · N»): una finestra con chi è da rinnovare (in scadenza o con la richiesta aperta). La stella segna i consigliati: tra i 14 migliori senza essere in calo fuori dai 7 titolari, oppure fino a 23 anni con almeno 5 punti da crescere. «Rinnova i consigliati» chiede conferma e mostra il monte stipendi prima e dopo.
- **Mercato alla portata** (`Mercato.alla_portata`): se il mercato ha meno di 3 giocatori firmabili adesso (`PORTATA_MIN`; in Serie A, in Serie B e negli USA all'inizio era quasi sempre zero), aggiunge svincolati e giocatori dei club che puoi davvero firmare (prezzo, reputazione, motivazioni) e che stanno almeno 2 punti sotto il livello dei titolari (`PORTATA_SOTTO`), sorteggiati tra gli 8 più forti (`PORTATA_SCELTA`). Generatore suo: il resto del mercato non cambia.
- **Forbice del potenziale** (`Progressione.pot_range`, `POT_FRENATA`): `pot_x` è l'Overall con le statistiche al massimo, pesato sull'età, ma la crescita rallenta salendo di livello. In 7 stagioni simulate i giovani realizzano in mediana il 33% del margine (altri club) e il 42-45% (tua rosa, titolari). La forbice mostrata parte quindi dalla metà del margine fino a 20 anni, dal 40% fino a 23 e dal 35% dopo. Con la tua rosa contiene quasi tutti i casi; negli altri club circa due su tre, e i talenti tardivi la superano. Il prezzo (`Economia.price_of`) usa ancora la forbice senza frenata: i valori di mercato non cambiano.
- **Talenti tardivi** (`ProvePotenziale.SOGLIA` 0,45 → 0,32, `PROBABILITA_BASE` 0,40 → 0,70): in 7 stagioni simulate (Serie A e B) i giovani che sbloccano un margine nuovo salgono dall'1,8-2,8% al 5,3-5,9%.
- **Strutture secondo la serie** (`Economia.fac_k`, `FAC_SERIE` 2,3): prezzo e manutenzione di centro sportivo e vivaio seguono il peso della serie (`SR_K`): in Serie A 2,5 volte, in Serie B 1,7, in Serie C come prima (mai meno). Il primo livello costa 112 crediti in A e 76 in B (45 in C). Prima in Serie A tutte le strutture erano al massimo dopo 2-3 stagioni e la cassa cresceva senza uno scopo. Non ci sono spese nuove: cene, vacanze e osservatori seguivano già la serie.
- **Morale tra le stagioni**: invariato. Il ritorno verso la media c'era già (`GiroStagione.new_season`: a metà strada verso 60).

## Revisione dell'interfaccia: testi, nomi e menu (15/12/2026)

Solo app, spenti con `RegolePwa.solo_pwa` dove toccano formule o dati. Prove: `tests/unita/test_chiarezza_app.gd`, `tests/integrazione/test_avvio.gd`.

- **Giornata leggibile** (`Cruscotto._giornata_di`, `_giornata_poi`): nella linea della Home «G7 di 15» diventa «Partita 7 di 15» e «G8» diventa «Partita 8». Col carattere a pixel una «G» piccola si legge come un 6 («67 di 15»). Le prove di parità conservano la forma della PWA.
- **Forza con il suo nome**: nella Home il confronto è «Forza tu 88 · 73 loro». La classifica, il Torneo e il Mercato usano la stessa scala; il «livello» dei 7 titolari (Squadra) è un'altra misura, spiegata nella legenda della Guida. Non c'era nessuna differenza di scala da correggere: nel carattere piccolo un «88» sembra un «66».
- **Omonimi in Rosa** (`RosaLinee.apply_surnames`): con lo stesso cognome e la stessa iniziale («Laffi A.» due volte) si usano più lettere del nome («Laffi Al.», «Laffi Ar.»), fino al nome intero. Con iniziali diverse resta «Rossi L.».
- **Menu iniziale**: **Guida** e **Allenamento** sono pulsanti in alto, accanto ad **Altro**, che tiene Impostazioni e Amministrazione.
- **Mercato**: sulla carta «▼ -4 su Solmi» diventa «▼ -4 rispetto a Solmi» (il confronto è con il più debole della rosa nello stesso ruolo).
- **Sponsor**: la finestra della scelta dello sponsor ha l'etichetta «Sponsor» al posto di «Imprevisto».
- **Scheda EUCF**: quando ti sei qualificata e il campionato è chiuso, la scheda «Campionato europeo (EUCF)» in Lega si apre (come il grande tasto «Gioca l'EUCF») invece di restare bloccata.
- **Equipaggiamento (Ultimate Team)**: «Preparatore atletico» non si spezza più a metà parola: il titolo della casella si rimpicciolisce.
- **Cognomi USA** (`RoseUsa.ff_split`): il numero d'ordine fa parte del cognome («Alan Walker II»: cognome «Walker II», non «II»). **Non corretto:** «C Simon» (VOS Open, Belgio): nei dati di partenza il cognome è davvero «C»; serve il cognome vero, che non invento.
- **Obiettivo personale di crescita** (`ProgressioneClub.goal_for`): +3 Overall sotto 75, +2 fino a 85, +1 oltre (prima sempre +3, anche dove la crescita rallenta).
- **Guida e Tutorial**: il Pull non cita più la barra spaziatrice; nuova legenda («numeri e simboli»: Forza e livello, ! rosso e verde, NEW, morale, affiatamento, energia, Overall e POT, ★ e ▲▼), una voce sul **Mixed** nella Guida e una lezione «Mixed: Italia e USA» nel capitolo dei campionati. I punti d'ingresso (Guida e Allenamento in alto) sono aggiornati.

## Salvataggi più leggeri e badge dei campionati mancanti (15/12/2026)

- **Salvataggio della Carriera** (`ProvePotenziale.valuta`, `_compatta`): i conteggi delle prove di sviluppo (due blocchi di partite per ogni giocatore di 19-25 anni) servono solo finché la stagione è in corso. Dopo la valutazione restano `{stagione, chiuse}`. Dopo 6 stagioni la carriera passa da circa 800 a 576 KB (-28%) e il salvataggio da circa 260 a 200 ms. Stesso stato di prima (confrontato su 6 stagioni, escluse le sole schede buttate); formato invariato, i salvataggi vecchi si riaprono e si alleggeriscono da soli alla prima valutazione. **Non fatto, con il motivo:** non scrivere i valori predefiniti (guadagno circa 10%, rischio sul formato), arrotondare i decimali (cambierebbe i risultati dopo un ricaricamento) e scrivere il file in un thread (il salvataggio è la rete di sicurezza della carriera: guadagna circa 110 ms su 200, ma aggiunge attese, errori in ritardo e possibili letture a metà).
- **Badge mancanti** (`BadgeLegheApp`): Italia Mixed (A, B), USA Mixed, Belgio, Francia, Germania e Regno Unito Women non avevano un badge: chi vinceva il titolo non riceveva nulla. Ora sì, con forme e bandiere dei campionati cugini (Women = gemma, come Italia Women) e la lettera incisa. Sono 7 badge in più (da 19 a 26 di carriera, totale 104). Con `RegolePwa.solo_pwa` non compaiono (i test di parità confrontano l'elenco della PWA). Prove: `tests/unita/test_badge_leghe_app.gd`.
- **Riconoscimenti divisi in gruppi** (`Riconoscimenti.gruppo`, `SchermataRiconoscimenti`): in alto **Open**, **Women**, **Mixed**, **Ultimate Team** e **Altro**; sotto, le bandiere del solo gruppo scelto (Open: Italia, Belgio, Francia, Germania, Regno Unito, USA; Women: le sei Women; Mixed: Italia e USA). La Carriera in corso apre il suo gruppo. Con 14 campionati le linguette in una sola fila andavano su quattro righe e a 675×305 in tedesco la schermata non ci stava più.

## Testi di Rosa, Mercato, Staff, Slot e Allenatore (15/12/2026)

- **Solo app, nessun cambio di gioco**: nella testata della Rosa compare «Contratto in scadenza» accanto al «!» rosso (solo se almeno un giocatore è in scadenza); nel confronto del Mercato i nomi lunghi (oltre 12 caratteri) vanno a capo all'ultimo spazio, o si accorciano con «…», invece di troncarsi a metà parola; nello Staff vuoto una riga suggerisce il Preparatore atletico e il Fisioterapista; negli slot vuoti una frase spiega che si può allenare un'altra squadra senza toccare le altre carriere; nella scelta dell'allenatore la frase «Potrai cambiarla quando vuoi…» è a 14 px. Le scritte nuove sono nei dizionari delle lingue (`dati/lingue/app.json`).


## Economia e simulazioni della Carriera (15/12/2026)

- **Partite rapide del proprio club**. `Forza.scarto_rapido` vale anche per le probabilità del bilancio. Il divario di forza, comprese le correzioni di formazione, tattica e forma, pesa 0,30 per i primi sei punti e 0,12 per i successivi, fino a ±4,2. A questo si aggiunge una sola correzione per difficoltà (+0,85, −0,22, −0,95, −1,355). In Dinamica si interpola fino a −4,20 al gradino 8. Nella massima serie e nei campionati a divisione unica, su sette mete a parità effettiva, si ottengono circa 61%, 47%, 37% e 32%; a Estrema +5 circa 8% alla pari e 36% con dieci punti di forza in più. Nelle divisioni con promozioni a Difficile il correttivo aumenta di 0,90 e la probabilità sale a circa 41%. In Dinamica il vantaggio aggiuntivo sfuma a zero verso Medio ed Estrema. Il pronostico conserva le ipotesi sulle condizioni future. La partita in campo, le sfide fra club del computer e gli altri modi mantengono le loro regole.
- **Mercato**. Nelle serie che ammettono la promozione il limite minimo è la mediana inferiore dei livelli iniziali delle rivali, arrotondata per difetto, meno uno, più un punto per livello del Centro sportivo e del Vivaio. Altrove il limite di reputazione è almeno il primo quartile dei livelli iniziali degli altri club iscritti alla serie, arrotondato per difetto, meno un punto. Per una lega USA si prendono tutte le conference. Si usa il bacino già salvato per il potenziale. Se manca il riferimento resta la formula di reputazione. Restano prezzo, motivazione, vincoli e salari.
- **Sponsor**. Alle tre offerte e al contratto equilibrato di chi subentra si somma una quota fissa per incontro. Si parte dal costo medio per gara delle rose rivali da 16 usato da `eco_k`. Si prende il 56% del costo che eccede 10, fino a 17 crediti, e si moltiplica per la quota di sostegno legata ai tifosi, `clamp((120 − tifosi) / 70, 0.35, 1)`. Si arrotonda una sola volta. Gli acquisti del giocatore non gonfiano la quota. L’offerta già salvata dura fino alla scadenza.
- **Strutture**. Il listino di base diventa 45, 60, 80, 120 e 170. Nessun aumento per i primi tre livelli. Si conservano i moltiplicatori per serie, il costo di manutenzione e i valori storici che determinano gli affitti.
- **Allenamenti**. Per chi ha meno di 22 anni il minimo di resa passa dal 40% al 55% con tre punti percentuali per livello di Vivaio. L’effetto diminuisce fino a zero per chi gioca sempre. Identico calcolo nella previsione e nella seduta. Restano invariati calendario, ricompense estive, probabilità dei profili e limiti di sviluppo.
- **Compatibilità e prove**. Il formato del salvataggio resta invariato. Con `RegolePwa.solo_pwa` si conservano i valori storici. Le prove di festa, riconoscimenti e qualificazione usano il vantaggio di collaudo nel solo tratto in cui serve una vittoria per entrare nella schermata. In partita il vantaggio è zero. Le probabilità si controllano separatamente in `test_potenziale_strutture.gd`.

## Revisione dell'audit (16/12/2026)

- **Maturità spenta** (`talent_grow`, solo `RegolePwa.solo_pwa`): nell'app il «superare il proprio limite d'estate» della PWA non esiste più. Al suo posto ci sono le prove di sviluppo (`ProvePotenziale`, giocatori di 19-25 anni, al massimo due aperture). La Guida e il Tutorial lo dicono, e la crescita non dipende più dalla serie (`car_grow_k` vale 1): dipende da età, potenziale, minuti giocati e forza degli avversari.
- **Guida e Tutorial allineati** (`TestiManuale.PARAGRAFI_NUOVI`): serie negativa in Carriera (4 passaggi, 3 con affiatamento ≥ 70, 2 con ≥ 85), contratti nella voce della Rosa, sedute di allenamento ogni 1, 2 o 3 partite secondo la difficoltà, Diagnostica descritta per ciò che offre (si apre toccando 7 volte la versione).
- **Rosa a 14** (`Contratti.completa_rosa`, `RosaLinee.SQ_COMODA`): dopo ritiri e scadenze il vivaio riporta la rosa a 14 giocatori e non più a 12 (il minimo resta 12). Con 12 due giocatori dovevano giocare in doppia linea, svantaggio che il computer non ha. Solo app.
- **Ancore dei club di altre leghe** (`CampionatoIA.league_anchors`): un club che non è tra gli italiani e che entra dopo la prima stagione ancora il blasone al livello vero della rosa, non al tetto 62 della serie C. Solo app.
- **Tasto Indietro di Android** (`Navigazione._indietro_android`, `project.godot`: `quit_on_go_back=false`): non chiude più il gioco. Chiude la finestra aperta, altrimenti torna alla schermata prima; sul titolo serve un secondo tocco entro 2 secondi per uscire; in partita apre la pausa.
- **Il morale basso toglie punti** (invariato, scelta confermata): in partita il morale basso continua a togliere punti ai giocatori.

## Carriera ed EUCF, 16 dicembre 2026

Nelle nuove edizioni di Carriera Godot, il ranking iniziale dell’EUCF, le simulazioni tra club e le gare del manager usano la stessa rosa di base. Il livello nominale serve a generare la rosa. La forza deriva dai giocatori disponibili, esclusi i trasferiti. La scelta delle qualificate resta separata dal sorteggio. Il bonus per le coppe già vinte resta nella PWA e nei tabelloni già sorteggiati con la vecchia regola. Restano attivi gli effetti della difficoltà. I controlli sono in `tests/integrazione/test_forza_eucf.gd`.

Il prezzo del cartellino cresce più lentamente fino a 82 di overall e il coefficiente sale progressivamente fino a 93. La quota di lega degli sponsor dipende dal costo delle rose rivali. Gli ultimi due livelli delle strutture costano 135 e 220 prima dei coefficienti locali. La preparazione facoltativa dura fino a fine stagione. La difficoltà Dinamica valuta tre risultati alla volta. Le regole storiche restano disponibili per i controlli di parità.

## Pull e meteo, portata del tuffo (17/12/2026)

- **Pull controvento** (sostituito dal «Volo del pull» del 22/12/2026, in fondo) (`IaLanciatore.pull_plan`, `do_pull`; `Vento.PULL_*`; solo app): con la PWA un giocatore che compensava il vento contrario con più carica entrava nella zona «oltre la tacca» (carica > `PULL_TH`), dove l'errore cresce molto, e usciva dal fondo anche il 24-31% delle volte (mirando a 9-10 m dentro la meta, abilità 75, vento 2-3), contro il 14% in calma. Ora: (1) la tacca si sposta in avanti dei metri di vento contrario (`hw`), quindi compensare il vento non fa entrare nella zona dell'errore; (2) il vento allarga l'errore di 0,10 per livello (PWA 0,15); (3) lo spostamento del vento è `PULL_WK` × vento × tempo di volo / `PULL_T_RIF`, tra 0,6 e 1,2 (PWA: sempre 1); (4) pioggia e neve moltiplicano l'errore per `WX_SIG`, come per i lanci; (5) col vento contrario l'errore di distanza in eccesso si smorza di 1/(1 + `PULL_CONTRO` × `hw`). Con la stessa mira in 1500 pull: calma 14,7% lunghi, controvento forte 7,6%, vento in coda 19,9%. Con `RegolePwa.solo_pwa` tutto resta come nella PWA (`hw` = 0).
- **Portata del tuffo** (`Punto.dr_of`, `tuffo_calo`, `DR_APP`, `TUFFO_CALO_APP`; solo app): in 100 partite intere gli intercetti in volo e quelli all'arrivo avvenivano entro 1,9 m dal disco, i «Blocchi in tuffo» dei difensori a una mediana di 3,5 m (10% oltre 5 m, massimo 6,2 m), il 21% di tutti gli intercetti difensivi. La portata oltre il braccio passa da 3-5,4 m (Tuffo 40-100) a 1,6-3,2 m, e la probabilità cala di 0,14 per metro oltre la portata (PWA 0,10). Vale anche per gli attaccanti che si tuffano (pochissimi casi sopra i 3 m). La finestra del tuffo a tempo del giocatore usa la stessa portata.

## Linee delle partite simulate e comandi in partita (18/12/2026)

- In Carriera l'app calcola la forza di gara usando i posti occupati nelle due linee. Le riserve contano quando entrano. La valutazione della rosa conserva i pesi 60/35/5 e impedisce che un nuovo acquisto abbassi il valore dei posti vuoti. I confronti con la PWA mantengono le regole originali con `RegolePwa.solo_pwa`. Vedi [simulazione delle partite](SIMULAZIONE-LINEE.md).
- Durante una scena a tempo, se l'app perde il fuoco, si ferma fino a «Riprendi». Impostazioni e partita riservano alla leva e al cambio del difensore lo stesso spazio. Su telefono si preparano poche figure del pubblico alla volta prima del duello.
- Il caricamento locale e il ripristino dei tornei verificano l'intero percorso dei vincitori. Nei tornei in corso, un campo `champ` assente si legge come stringa vuota. Nessun cambio di versione del salvataggio.

## Segno oltre il colore nell'anello del tempismo (20/12/2026)

- **Spunta, trattino, croce** (`MiraDisegno.timing_ring`, `draw_segno_esito`, `SEGNI_ESITO`; solo app): a cerchio concluso, l'anello del tuffo e dell'handblock porta sopra di sé un piccolo segno a pixel dello stesso colore con il bordo scuro: spunta per «perfetto» (verde), trattino per «buono» (giallo), croce per «mancato» (rosso). Prima l'esito si leggeva solo dal colore (HIG: non affidarsi al solo colore). Soglie, tempi, colori, fotogrammi e fisica non cambiano; le chiamate di disegno dell'anello restano le stesse e il segno si aggiunge in coda, solo a cerchio concluso. Prova: `tests/unita/test_segno_tempismo.gd`.
- **Non fatto**: lo stesso segno sulle barre del pull a tempo e sulle barre del salto (il pull ha già un'etichetta di testo accanto al bersaglio; le barre del salto sono divise in zone di posizione e larghezza diverse, ma il colore resta il solo segno della zona). Si valuterà se i tester non distinguono le zone.

## Interfaccia per iPhone e iPad: contrasto e testi piccoli (20/12/2026)

- **Rosso per le scritte** (`TemaPixel.BAD_TESTO`, `#ffa3a6`; solo app): `BAD` (`#ff6b70`) misura 3,6:1 sul pannello e 2,7:1 sullo sfondo, sotto i 4,5:1 consigliati per il testo. Le scritte rosse (avvisi della Rosa e delle schede, cassa in rosso, errori, contratti in scadenza, tipo «Infortunio» e «Dirigenza» nella Posta) usano la versione chiara, 5,3:1 sul pannello. Barre, punti di legenda, bordi e il marcatore dell'avversaria in Partita veloce restano del rosso di prima, dove il colore serve a risaltare e non a essere letto. Non cambia nient'altro della palette.
- **Scritte di servizio a 15 px invece di 13** (ruolo e stato nelle carte, nota del Club, Bacheca, Partita veloce, Eroi, Riconoscimenti, colonna della carriera, messaggi della Rosa): la prova di impaginazione a cinque risoluzioni, notch e lingue lunghe resta verde. **Non toccati**: i titoli e i numeri in carattere a pixel (Press Start) a 9-12 px, le carte di Ultimate Team a 11-12 px (geometria fissa in pixel) e le etichette già a 14 o più: ingrandirli cambierebbe la grafica delle carte e va deciso con un'anteprima a parte.
- **Contrasto misurato**: `tests/unita/test_contrasto.gd` calcola il rapporto WCAG dei colori del testo su pannello e sfondo; INK 9,1, MUTE 7,4, ACCENT 6,9, GOOD 6,2, AVVISO 5,6, INTESTAZIONE 5,9 e BAD_TESTO 5,3 sul pannello; il testo disabilitato resta più basso di proposito (è un segno di «non disponibile»).

- **Livelli di ingrandimento distinti** (`ServizioImpostazioni.ingrandimento`; solo app, PWA `UZ_STEP` invariata): i livelli sopra l'Automatica stanno alla stessa frazione del massimo di quello schermo in cui stanno tra 1 e 1,5 (livello 2 a metà strada, livello 3 al massimo). Su un telefono (massimo circa 1,25-1,28) diventano 1,12 e 1,25 invece di 1,25 e 1,25; da tablet in su (massimo 1,5 o più) restano 1,25 e 1,5. Le schermate non escono mai dallo spazio minimo (`SPAZIO_MINIMO`). **Non fatto**: ingrandire un poco l'Automatica sui telefoni più piccoli (iPhone SE, mini): cambierebbe l'aspetto di partenza per chi non ha toccato niente, e va provato su uno schermo vero prima di deciderlo.


## Interfaccia per iPhone e iPad: aree di tocco (20/12/2026)

- **Area sensibile allargata** (`PulsantePixel`, creato solo da `TemaPixel.pulsante`; solo app): l'aspetto e le dimensioni dei pulsanti non cambiano. L'area che risponde al dito arriva a 44×44 punti (Apple Human Interface Guidelines) con un margine invisibile di al più 16 unità per lato. Dove due pulsanti sono vicini, nella striscia di margine risponde solo chi non ha sopra il disegno di un altro pulsante. Le unità si convertono in punti con la scala vera dello schermo (`DisplayServer.screen_get_scale`): su un iPhone SE una unità vale circa 0,8 punti, quindi il margine è più largo.
- **Limiti noti**: i pochi controlli che non nascono da `TemaPixel.pulsante` (schede e carte toccabili, interruttori) restano con la loro area; sono già grandi, o si valuteranno uno a uno. Sui telefoni più piccoli il tetto di 16 unità può non bastare a 44 punti per i pulsanti più bassi (Pausa 26): si preferisce non coprire il campo.

## Conformità a Google Play: nomi, regole e cancellazione (19/12/2026)

- **Filtro dei nomi online** (`FiltroNomi`, solo app): la PWA accettava qualunque nome ripulito dai soli caratteri speciali (`utoName`). Nell'app il nome della classifica passa prima da un filtro prudente (parolacce e offese in quattro lingue, nomi riservati, indirizzi e telefoni) e dalla conferma delle regole: Google Play tratta i nomi in classifica come contenuti degli utenti. `uto_name` resta identico alla PWA; il filtro sta sopra e non cambia né estrazioni né punteggi.
- **Messaggi di cancellazione**: il testo dopo «Elimina profilo online» non rimanda più a un'assistenza e dice «entro 30 giorni»; la cancellazione vera la completa il workflow `cancellazioni-firebase.yml` (`docs/GOOGLE-PLAY.md`).
- **Privacy e regole**: nuova schermata raggiungibile da Impostazioni › Generali › Privacy; nessun cambio di gioco.
- **Segnalare, nascondere, togliere** (solo app): `UtOnline.segnala`, `GiocatoriNascosti`, regole `ut/reports` in `firebase/database.rules.json`, `firebase/modera.mjs`. Il filtro dei giocatori nascosti agisce prima di `uto_pick_opp`, che resta identico alla PWA: scegliendo tra i candidati rimasti le estrazioni casuali non cambiano per chi non nasconde nessuno.

## Traduzioni di Ultimate Team: primo pacchetto ed equipaggiamento (20/12/2026)

- **Difetto della PWA corretto** (solo traduzioni, `dati/lingue/app.json`): in inglese, francese e tedesco il primo pacchetto si chiamava «iniziale pack» (il modello «Pacchetto {0}» non conosceva «iniziale») e nell'equipaggiamento restavano in italiano la statistica accanto al numero («+3 Lancio», «Bonus a tutta la squadra: Lancio +3»), le scritte «indossato» ed «equipaggia» e la rarità in minuscolo nel messaggio di conferma («Scarpini raro: …»). Ora: «Starter pack», «+3 Throw», «worn», «equip», «Cleats rare: …» (e le versioni francese e tedesca). Le scritte italiane, il gioco e i dizionari della PWA non cambiano. Prova: `test_pacchetti_e_equipaggiamento` in `tests/parita/test_lingue.gd`.

## Volo del pull (22/12/2026)

Richiesta del proprietario: il vento deve agire sul volo, senza dominare la partita, e contro un vento forte il pull non deve mai uscire dal fondo. Solo app: con `RegolePwa.solo_pwa` il pull resta quello della PWA (`pull_plan`, `_lancio_pwa`).

- **Volo** (`motore/sistemi/volo_pull.gd`): portanza e resistenza sulla velocità relativa all'aria, passo di 1/30 s, un solo calcolo al rilascio. `g.pull` porta la traiettoria (`punti`) e la durata vera (`durata`); `update_disc` la percorre. `T` è la durata vista in partita: durata vera / `RITMO`, più lunga per i più bravi (`PULL_ARIA_BRAVURA`). La resistenza è più bassa di quella di un disco vero, altrimenti i pull sarebbero corti per questo campo; il disco sente metà del vento (`VENTO`).
- **Errore**: cambia velocità, direzione, salita e inclinazione del lancio (`PULL_ERR_*`), non il punto d'arrivo. È troncato a 2,2 volte la sua misura e la velocità non supera `V_MAX`, quella di un braccio a tutta forza. Non c'è alcun limite sulla distanza.
- **Mai lungo controvento**: a potenza massima e con ogni combinazione degli errori più grandi (abilità 20, Estrema, neve) il punto più lontano è 96,8 m con vento medio contrario, 92,1 m con vento forte, 98,9 m con vento medio a 45°. Il fondo è a 100 m. Cambiando `V_MAX`, `VENTO`, `SALITA` o `MUSO` va rifatta la prova `test_contro_vento_forte_nessun_errore_porta_lungo`.
- **Di lato invece si può uscire**, anche controvento, se la direzione è sbagliata. Abilità 75, direzione a metà barra: 15-20% in calma, circa 35% col vento forte contrario.
- **Pull di chi gioca**, abilità 75, Medio, mira a 9 m dentro la meta, tocchi fuori tempo di 30 ms:

| Vento | Lunghi prima | Lunghi ora | In meta ora |
|---|---|---|---|
| Calma | 13,0% | 2,8% | 82% |
| Medio contrario | 8,3% | 0% | 92% |
| Forte contrario | 9,3% | 0% | 92% |
| Forte in coda | 16,6% | 9,1% | 67% |
| Forte di lato | 15,1% | 1,7% | 83% |

- **Effetto sulla partita** (32 partite IA contro IA, forza 62, vento forte, stessi semi): palloni persi per punto da 2,08 a 2,31. Ci sono meno brick, quindi chi riceve parte più spesso dal fondo.
- **Anteprima e barre** (`MiraDisegno`): arco e zone colorate usano lo stesso volo. I punti d'arrivo delle barre si calcolano una volta e si rifanno solo se cambiano lanciatore, vento o carica. Costo del calcolo per fotogramma, in un container Linux: da 1.170 a 180 µs. Il pull dell'IA costa circa 0,7 ms in più, una volta per meta.
- **IA** (`_ai_pull_volo`): cerca carica e direzione con lo stesso volo, leggendo dal 63% al 95% del vento secondo la bravura.
- **Atterraggio**: il disco resta dove cade, fino a mezzo metro dalla linea laterale (prima 3 m). Se esce resta visibile fuori per 0,4 s (`PULL_FUORI_T`), poi va al segno.
- **Prove**: `tests/unita/test_pull_tuffo_meteo.gd`, `tests/unita/test_pull_app.gd`. I vecchi controlli su `hw`, `sd` e `PULL_ARIA` descrivevano la regola sostituita.

## Lanci lunghi (22/12/2026)

Richiesta del proprietario: i lanci lunghi riuscivano troppo spesso anche a chi non li sa fare, ma un buon giocatore deve restare molto preciso e sbagliare poco. Solo app: con `RegolePwa.solo_pwa` la dispersione resta quella della PWA.

- **Regola** (`Lanci.lungo_k`, usata da `plan_throw`): da 30 m in su la dispersione si moltiplica per un valore fra 1 e 1,7. Dipende da quanto manca a Sparo 80 (il massimo a 55 o meno) e da quanto si superano i 30 m (il massimo da 36 m). Da Sparo 80 in su vale sempre 1. Mira, stima dell'IA e lancio vero leggono lo stesso progetto.
- **Lanci da 30 m in su riusciti**, IA contro IA, forza delle squadre 62, 70, 78 e 86, Medio (36 partite prima, 48 dopo; margine circa ±4 punti, ±6 sotto Sparo 60):

| Sparo di chi lancia | Prima | Ora |
|---|---|---|
| 85 o più | 87% | 84% |
| 75-84 | 80% | 84% |
| 60-74 | 79% | 69% |
| sotto 60 | 77% | 59% |

Per chi ha 80 o più la formula è identica: le differenze delle prime due righe sono il caso del campione. Mete per partita: 9,9 prima, 9,8 ora.
- **Provate e scartate**: +100% e +200% partendo da Sparo 85 (sotto 60 riusciva il 43% e il 29%) e +100% partendo da 80 (39%): troppo severe.
- **Partite simulate** (`Forza`, `PossessoRapido`): non cambiano, usano già Sparo e Difesa in una formula loro.
- **Prove**: `tests/unita/test_lanci_lunghi.gd`.

## Funzioni della PWA tolte perché mai usate (22/12/2026)

`hasT`, `simInjuries`, `spTxt`, `adultPot`, `starsOf`, `teamMoodKey`, `utHeroSub` erano state portate ma nessuna parte del gioco le chiamava (alcune solo il loro test di parità). Se servissero, il riferimento è in `legacy-pwa/` e i valori campione restano in `tests/riferimenti/`. Tolti anche `Js.urshift`, `FiltroNomi.accettabile`, `SuiteMotore.numero_passi`/`nome_passo`, `Ombre16.PS_FAR`/`PS_NEAR` e `RiquadroAllenatore`.

## Traduzioni rilette e spagnolo (22/12/2026)

Solo testi: gioco, salvataggi e scritte italiane non cambiano (tranne i casi in fondo). I dizionari della PWA (`dati/json/lingua_*.json`) restano com'erano; con `RegolePwa.solo_pwa` i test di parità usano ancora solo quelli e il traduttore originale.

- **Correzioni** in `dati/lingue/en.json`, `fr.json`, `de.json`: ogni voce prende il posto di quella della PWA. Parole fisse uguali ovunque (per esempio francese «assists» e «blocks», tedesco «Blocks» e «reguläre Saison», inglese «Point 1» nella barra della partita e non «Goal 1»).
- **Spagnolo**: la PWA non lo ha. `dati/lingue/es.json` contiene tutte le sue scritte, `app.json` ha una quarta colonna. Privacy, cancellazione e assistenza aprono le pagine spagnole del sito. I numeri d'ordine si scrivono «2.°» e non «2.º», perché nel carattere del gioco «º» è disegnato come una «o».
- **Una frase alla volta** (`Traduttore._a_frasi`): un messaggio composto da più frasi, se il dizionario non lo conosce intero, si divide e si traduce frase per frase. Un modello non può più prendersi due frasi in un solo segnaposto.
- **Modello tolto**: «G{0} di {1}» (giornata) trasformava ogni frase che comincia per G («Giocatori di…»). Nell'app vale solo con i numeri. Una traduzione vuota in `dati/lingue/<lingua>.json` toglie un modello della PWA.
- **Francese**: lo spazio prima di «: ; ! ?» e dentro le virgolette è quello che non va a capo.
- **Numeri d'ordine** (`Traduttore.ORDINALI`): «1st, 2nd, 3rd, 4th» in inglese (la PWA scriveva «place 1»), «1re place» e «1er» in francese, «1.er puesto» in spagnolo. `Traduttore.posto(n)` vale per il numero scritto da solo. Lì si sistema anche «1 assists» (in italiano «assist» non cambia al plurale).
- **Elenchi composti nel codice** (infortuni e crescita a fine partita, bonus dell'equipaggiamento, mesi dei badge, avvisi della linea, obiettivi delle Sfide): ogni voce si traduce da sola prima di unirle; nella PWA dalla seconda in poi restavano in italiano.
- **Titoli corti delle notizie** (`Posta.al_short`): la PWA accorciava la frase italiana e il dizionario non la riconosceva più. Nelle altre lingue si accorcia la frase già tradotta; in italiano il risultato è identico.
- **Imprevisti nelle notizie** («Titolo: esito»): titolo ed esito si traducono separatamente (`Traduttore._titolo_e_testo`).
- **Frasi a cui il codice aggiunge il punto** (descrizioni di staff e strutture): se il dizionario ha la voce senza punto, si traduce quella e il punto si rimette in fondo.
- **Squadre con un punto o un'iniziale in fondo al nome** («shame.», «Rhino Slam!», «SMASH'D»): il risultato resta nella sua frase e la frase dopo si traduce.
- **Nomi «Blu» e «Rossi»**: nella partita veloce sono tradotti anche nel punteggio, nella pausa, a fine partita e dipinti nelle mete.
- **Italiano corretto**: «Siete campionesse d'Italia!» nella lega Women e «Siete campioni d'Italia Mixed!» nel Mixed; «Resta 1 lavoro individuale» al singolare; «dopo 1 partita, 1 meta» nei messaggi di ritiro (la PWA scriveva «1 partite, 1 mete») e «1 giovane migliorato» nei premi delle strutture.
- **Guida corretta anche in italiano** (`TestiManuale.PARAGRAFI_NUOVI`): otto righe della PWA dicevano cose non vere nell'app. Il filtro del Mercato si chiama «Solo disponibili»; i Suggerimenti stanno in Impostazioni › Generali; la dimensione dei pulsanti di gioco in Impostazioni › Comandi; non ci sono rotazione, schermo intero né «Aggiungi a Home».
- **«Classifica»** da sola è la tabella del campionato: «Standings» in inglese, «Tabelle» in tedesco. In Ultimate Team il pulsante usa in quelle due lingue la voce «Classifica online» («Online ranking», «Online-Rangliste»).
- **Costo**: caricare una lingua richiede tra 0 e 10 ms in più (misura prima/dopo su un server Linux: inglese 36-38 ms prima, 38-49 dopo), una volta sola; una scritta nuova costa come prima (circa 0,3 ms) e poi resta in memoria. In italiano nessuna differenza.
- **Prove**: `test_scritte_rilette`, `test_sigle_dell_app` e `test_messaggi_composti` in `tests/parita/test_lingue.gd`, `test_messaggi_carriera`, `test_impaginazione` in cinque lingue.

## Audit della Carriera e del bilanciamento (23/12/2026)

Richieste del proprietario dopo l'audit completo. Con `RegolePwa.solo_pwa` vale tutto come prima (prove di parità). «Prima» e «ora» sono misure sullo stesso server, con gli stessi semi.

- **Nomi dei minorenni**: 330 persone reali sotto i 18 anni hanno nome e cognome inventati; il resto non cambia (`docs/CONTRATTI.md`, «Dati»). I riferimenti di parità sono stati rigenerati dalla PWA rinominata in memoria.
- **Cambio di lega avanti negli anni** (`RicambioEstero.porta_a_oggi`): la PWA invecchiava e basta le rose del 2026. Alla 15ª stagione l'età media era 41 anni (massimo 65); ora 26, con ritiri, giovani e livelli vicini a quelli di partenza.
- **Squadre straniere** (`RicambioEstero`): in EUCF, scambi e mercato estero cambiano giocatori un po' alla volta, sempre allo stesso modo per seme, club e stagione. Dopo 10 stagioni circa metà rosa è nuova. Costo circa 5 ms a rosa, niente in più nel salvataggio.
- **Talenti** (`TalentiMondo`): ogni tanto si affaccia un giovane già forte e con potenziale alto. In un'estate normale la probabilità è del 35% in tutta la serie più alta (non in ogni squadra), 12% e 8% nelle altre; ogni estate si moltiplica per un numero a caso fra 0,2 e 1,8 (annate magre e buone), scende dopo un'estate con un talento, sale se i fuoriclasse rivali sono pochi o meno dei tuoi. Un club non ne ha mai due giovani insieme. Non tutti sbocciano: la crescita estiva va da normale a quadrupla, sempre la stessa per la stessa persona. Di rado (5% a stagione, fino al 10% con il vivaio al massimo; meno della metà se hai già più di tre campioni) il ragazzo è tuo e arriva dal vivaio con un avviso in Posta. In otto carriere intere (106 stagioni, Italia e Belgio, Medio e Difficile) i rivali da 90 in su sono sempre stati fra 3 e 26, i tuoi fra 0 e 14.
- **Alternanza dei campioni** (`TalentiMondo.alternanza`): chi vince più volte nelle ultime sei stagioni cala un po' e le inseguitrici crescono; la tua squadra non viene mai toccata. In 20 stagioni le vincitrici diverse in Serie A passano da 3 a 5–7, nella prima serie francese da 1 a 3–4.
- **Cassa ferma** (`Ambizione`): con cassa molto alta e squadra ferma da due stagioni la dirigenza chiede un posto in più (fino a tre) e il pubblico cala del 7% per volta; a Facile la metà. Nessuna tassa. Finisce appena si investe.
- **Avviso prima di andare in rosso** (`Bilancio.avviso_rosso`): assumendo staff, comprando o rinnovando si legge fra quante partite la cassa andrebbe sotto zero. Nessuno sconto.
- **T1** (`SchemiApp`): la difesa ha più vantaggio contro di lui e nelle simulate rende meno; inoltre, se uno schema chiude in meta almeno il 70% dei punti (da quattro in su), l'IA lascia le difese che sta bucando. A parità di forza (Medio, 144 partite prima e 144 dopo, stessi semi) T1 vince il 60% invece del 65% e tiene il 60% dei suoi attacchi invece del 65%; gli altri schemi ne tengono il 52% e non cambiano. Il calo è piccolo e vicino all'incertezza della misura (±4 punti): T1 resta lo schema più forte. Provato e scartato perché senza effetto misurabile: bonus difensivo ancora più alto, più metri di protezione sul lungo, difesa che riconosce prima la giocata, meno tagli profondi, attaccanti più vicini. Il vantaggio viene soprattutto dai lanci lunghi: per ridurlo di più andrebbero toccati quelli.
- **Mete e assist nelle partite simulate** (`Statistiche.QUOTA_H`): agli Handler il 4,5% delle mete e il 28% degli assist, come in campo (4,3% e 28% su 15.000 mete); prima erano 30% e 69%.
- **Favorite nette nelle simulate** (`Forza.SIM_NETTO*`): da 8 punti di vantaggio in su si vince di più. A Medio +12 passa dall'85 al 90%, +20 dal 91 al 97%; sotto gli 8 punti non cambia nulla.
- **«Ripristina la copia precedente»** tolto dalle Opzioni della carriera. Il recupero automatico da un file rovinato resta.
- **Avvisi della panchina** (`VitaGiocatori._avviso_panchina`): chi si lamenta nella stessa giornata sta in un avviso solo, con i nomi; frasi diverse e, per chi si era già lamentato in stagione, un promemoria breve che non interrompe. Conseguenze identiche.
- **Forza mostrata**: una sola formula ovunque (`docs/CONTRATTI.md`, «Motore e stato»). La forza «dichiarata» delle liste arrivava a 12 punti di distanza da quella vera.
