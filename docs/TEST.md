# Test

Obiettivo: verificare davvero che il gioco funzioni e impedire che gli aggiornamenti di tre sviluppatori producano errori o incompatibilità, **senza** test duplicati o inutilmente pesanti.
Regole: ogni test ha uno scopo concreto; si verifica il risultato reale (non l'esistenza di una funzione); niente test tolti per andare più veloci; **un controllo saltato si dice sempre, con il motivo**; seme fisso per tutto ciò che è casuale.

**Stato**: operativi l'orchestratore `tools/test.js`, i controlli di radice, i test degli strumenti, la verifica completa della PWA (`legacy-pwa/`) e l'area Godot (controlli statici, importazione, esecutore `tests/esegui.gd` con 40 controlli: build, scelte di `project.godot` verificate sull'effetto, avvio della scena, prova dell'attrezzatura di test). I test di parità e le suite statistiche nascono con le tappe M3-M4.

## Comandi

| Comando | Cosa esegue |
|---|---|
| `npm test` | livello PR: le aree toccate rispetto a `origin/main` (più le modifiche non salvate) |
| `npm run test:rapido` | come sopra con i passi più corti (per i passi intermedi) |
| `npm run test:completo` | tutte le aree, senza guardare i file cambiati |
| `npm run controlli` | solo i controlli di radice (meno di un secondo) |
| `node tools/test.js --ref <rif>` | confronta con un altro riferimento invece di `origin/main` |
| `node tools/test.js --solo=godot` | seleziona un ambito, senza filtrare per file. La CI aggiunge `--base <sha>` per usare il confronto esatto dell’evento |
| `node tools/controlli.js` | solo i controlli statici di Godot (meno di un secondo, senza avviare Godot) |
| `cd legacy-pwa && npm test` / `npm run test:rapido` | solo la PWA |

A fine corsa `npm test` stampa un riepilogo: per ogni area «eseguita: superata / FALLITA» oppure «saltata: motivo».

## Verifica dell’IA in partita

Eseguire `godot --headless --path . --script res://tests/esegui.gd -- --area=motore --livello=rapido` dopo l’importazione. Il file `tests/unita/test_ia_partita.gd` verifica le decisioni dell’app a geometria controllata. Per isolare la difficoltà, mantiene fissa la Visione. Per confrontare due rose, mantiene fissa la difficoltà.

Per una verifica più lunga, eseguire `godot --headless --path . --script res://tools/diagnostica/bilancio-ia.gd`. Produce una riga JSON per incontro. Le 24 partite ai 5 punti usano il percorso di Partita veloce, con squadra di casa di forza 62 pilotata dall’IA base, avversaria di forza 50, 62 o 74, quattro livelli e due semi con ricezione iniziale alternata. Gli indici 0 e 1 negli array indicano rispettivamente casa e avversaria.

Controllare che ogni incontro termini. Aggregare punti e completamenti per forza e per livello. Due partite per combinazione servono a evidenziare anomalie grossolane. Per stimare le percentuali di vittoria servono più semi e rose. I campioni di finta sono osservazioni ogni sei passi, una finta può comparire più volte. I percentili in microsecondi misurano il passo del motore senza grafica e risentono del carico della macchina. Usare [la procedura mobile](BENCHMARK-MOBILE.md) per misurare la fluidità sul dispositivo.

### Risultati del 14/12/2026

Con Godot 4.7.2 sono terminati tutti i 24 incontri. Le avversarie di forza 50, 62 e 74 hanno completato rispettivamente il 65,4%, l’81,1% e l’87,0% dei passaggi, sommando prese e lanci su otto incontri per forza. A forza 62 l’avversaria ha vinto otto incontri su otto anche ripetendo la prova a rose e nomi invertiti. La squadra di casa usa sempre il livello base e mantiene lo schema predefinito, mentre l’avversaria può cambiare schema.

In un controllo separato a livello base, con forza 62 per entrambe, ciascuna parte ha vinto quattro incontri su otto. Per riprodurlo usare i semi da 813 a 820, alternando la ricezione a partire dalla squadra di casa. Generare le rose in coppie con i semi testuali `c1` e `a1` per i primi due incontri, fino a `c4` e `a4` per gli ultimi due. Questi risultati dipendono dalle formazioni e dai semi scelti.

## Misure con renderer attivo

`tools/grafica/misura-menu.gd` misura prima visita, ritorni e prima partita con `--profila-prestazioni`. `tools/grafica/misura-memoria.gd` può aggiungere dieci partite ai 105 cambi di schermata. `tools/grafica/confronto-pubblico.gd` confronta i pixel dei due percorsi del pubblico e verifica che lo stadio senza file eviti l’atlante e che quello piccolo usi una texture di altezza ridotta. Le prove con renderer attivo si lanciano separatamente dalla suite headless. [Comandi e procedura mobile](AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md#riprodurre-il-confronto)

## Aree

| Area | Quando si esegue | Contenuto oggi |
|---|---|---|
| Radice | sempre | struttura (PWA in `legacy-pwa/`, `.gdignore`), controllo `verifica` presente, nessun segno di conflitto, nessuna chiave privata né file di firma, a capo finale |
| PWA | se cambia `legacy-pwa/` | `legacy-pwa/tools/test.js`: controlli statici, stemmi, salvataggi, motore (137 controlli, seme fisso), prova nel browser (43 percorsi), impaginazione (175 schermate su 7 risoluzioni), Overall, ritratti; su GitHub anche i punti fissi del bilanciamento quando servono |
| Strumenti | se cambiano `tools/prepara-export.js`, `build-info.js`, `note-distribuzione.js`, `android-sdk.js`, `esito-godot.js`, `play-carica.js`, `export_presets.cfg` o il codice nativo iOS (`addons/`, `tests/nativo/`) | `tools/test-strumenti.js`: inserimento di identificativi e numero di build nei preset, validazione dei valori, identità della build, note per i tester, come si giudica una corsa di Godot caduta in chiusura (`tools/esito-godot.js`), caricamento su Google Play con un Google finto (`tools/play-carica.js`) |
| Godot | se cambia il progetto | `tools/controlli.js` (livelli del codice, API vietate nel motore, `.uid`, riferimenti rotti, JSON, `tests/aree.json`, preset senza segreti), importazione (`godot --headless --import`) e `tests/esegui.gd` con le sole aree toccate (`tests/aree.json`; un file non mappato fa eseguire tutto); rapporto JUnit in `test-results/godot.xml` |

## Livelli

| Livello | Quando | Contenuto | Obiettivo |
|---|---|---|---|
| 1 Rapido | durante lo sviluppo, prima del push | statici, importazione, script, test unitari e di parità **delle aree toccate**, contratti | meno di 90 s |
| 2 PR | ogni pull request (controllo `verifica`) | livello 1 + integrazione delle aree coinvolte + parità P0-P2 + suite del motore con poche partite + schermate senza finestra + salvataggi (file campione e guasti) + build di verifica solo se cambiano esportazione o progetto | meno di 10 min |
| 3 Completo | prima di un rilascio; dopo modifiche a motore, IA, fisica, salvataggi, economia, online; ogni notte su `main` | suite statistiche complete (P3), punti fissi di economia e crescita, confronti visivi (P4), build Android e iOS, misure di prestazioni | 30-60 min |

Non si fa una build Android e iOS completa a ogni minima modifica.

## Riferimenti mantenuti da Godot

La PWA non si confronta più: i file in `tests/riferimenti/` sono nati da lei durante il porting e **ora fanno da allarme per Godot**. Se un test che li legge fallisce, una modifica ha cambiato un'uscita del gioco.

- Se il cambio è un errore, si corregge il codice.
- Se il cambio è voluto, si rigenera con `npm run riferimenti` (o `npm run riferimenti -- test_forza` per un solo file) e si controlla il diff: deve cambiare soltanto ciò che si voleva.
- I confronti scritti con `Riferimenti.conferma`/`differenza` si rigenerano da soli; gli altri (`==` diretto, immagini, impronte) si aggiornano a mano. Un test nuovo usa `conferma`/`differenza`.
- Nei test di `tests/parita/` le novità solo dell'app restano spente (`RegolePwa.solo_pwa`): quelle le coprono i test unitari e di integrazione.
- I generatori `tools/parita/genera*.js` non fanno più parte della verifica e **non vanno lanciati**: riscriverebbero i riferimenti con i valori della PWA.

Il resto di questa pagina che parla di «PWA» racconta com'è nato ogni controllo.

## Riferimenti dei test

I file in `tests/riferimenti/` sono nati dalla PWA durante il porting. Da dicembre 2026 **li mantiene Godot**: la verifica non lancia più la PWA per produrli o controllarli.

- Se un test di `tests/parita/` diventa rosso e il cambio **non è voluto**, è un errore da correggere.
- Se il cambio è voluto: `npm run riferimenti` (oppure `npm run riferimenti -- test_forza` per un solo file), poi si controlla il diff: deve cambiare solo quello che la modifica voleva cambiare.
- Non tutti i confronti si rigenerano da soli (quelli scritti con `==`, o su valori calcolati nel test): se restano rossi si aggiornano a mano.
- I test di confronto girano con le novità solo dell’app spente (`RegolePwa.solo_pwa`): quelle vanno coperte dai test di `tests/unita/`.
- I generatori di `tools/parita/` restano solo come storia: **non lanciarli**, riscriverebbero i riferimenti con le uscite della vecchia PWA. Lo stesso vale dove le note qui sotto li citano.

## Livelli di parità con la PWA

| Livello | Cosa si confronta | Dove |
|---|---|---|
| P0 identico | uscite esatte con gli stessi ingressi e lo stesso seme | Overall, potenza, stipendi, prezzi, generazione delle rose, pacchetti, Elo, calendari, classifiche |
| P1 numerico | virgola mobile entro 1e-9 relativo | traiettorie, gittata, precisione, `estimateThrow` |
| P2 traccia breve | da un'istantanea, N fotogrammi (60-300) con lo stesso seme: posizioni, possesso, eventi | movimento, IA, lanci, prese |
| P3 statistico | molte partite con semi diversi: punteggi, completamenti, turnover, blocchi, durata; bande della suite della PWA e confronto delle distribuzioni | equilibrio complessivo |
| P4 visivo | stessa scena disegnata dalla PWA (Playwright) e da Godot: pixel uguali per gli strati fermi, differenza minima per quelli mobili | campo, tribune, omini, HUD |
| Prova visiva del pubblico alla GPU | stessa partita ferma disegnata con lo script e con la GPU (`tools/grafica/confronto-pubblico.gd`, serve uno schermo anche virtuale: `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 844x390 --script res://tools/grafica/confronto-pubblico.gd`); non gira in `--headless`, quindi non fa parte di `npm test` | livelli 2-5, tifosi fermi, saltelli e ola, meta (tolleranza 0, salvo i lampi dei livelli 4-5) |
| P5 manuale | prove sui dispositivi (sensazione dei controlli, tempi, suoni) | controlli e ritmo |

**Aggiornamento (tappa M4)**: con `MathJs` (la matematica di V8 riprodotta bit per bit) il motore Godot e quello della PWA danno la **stessa partita intera**, non solo finestre brevi: ogni numero, ogni estrazione del caso, ogni fotogramma. Quindi P2 si fa in due modi, entrambi bit per bit:
1. **Finestre** (`tests/parita/test_motore_finestre.gd`, `tests/riferimenti/motore_finestre.json`): da uno stato esatto della PWA (G, giocatori, stato del generatore) si eseguono 360 fotogrammi e si confronta il riassunto a 32 bit di *ogni* fotogramma (posizioni, velocità, energie, disco, punteggio) e l'impronta SHA-256 dello stato intero alla fine. Servono a trovare il primo fotogramma sbagliato.
2. **Partite intere** (`test_motore_partite.gd`, `motore_partite.json`): rose generate, preparazione (`newGame`, `setSquad`, `applyRoster`, `applyForm`), partita fino alla fine con il ciclo di `testMatch`; si confrontano il riassunto ogni 300 fotogrammi, il numero di fotogrammi, punteggio, statistiche, stato del caso e impronta dello stato finale. La stessa partita a 30, 60 e 120 fotogrammi al secondo dello schermo dà lo stesso stato finale (il motore va a passo fisso 1/60 s).
3. **Partite giocate** (`test_comandi.gd`, `comandi.json`, condizione C2): un giocatore automatico gioca nella PWA con i veri gestori dei comandi (`tools/parita/genera-comandi.js`); Godot ricarica lo stato iniziale, rigioca la registrazione degli input con `SessioneMotore` e confronta il riassunto ogni 10 fotogrammi e, alla fine, punteggio, statistiche, caso e stato intero. Un secondo controllo pretende che ogni comando di `SessioneMotore.COMANDI` sia provato (30 tipi: lancio, chiamate, pull, difesa, pulsanti di difesa, cambi, schemi, finestre, pausa, timeout, scene a tempo, replay, superpoteri...); le registrazioni comprendono anche infortuni e cambi. Prova densa: `node tools/parita/genera-comandi.js --denso /tmp/c.json 80`, poi il test con `COMANDI=/tmp/c.json`; per cercare una divergenza `--stato <partita> <fotogrammi> <file>` stampa lo stato della PWA in quel punto.
4. **Grafica con la PWA completa** (`test_cartelloni.gd`, `grafica_cartelloni.json`, tappa M5): `tools/parita/genera-grafica.js` apre la PWA intera in un browser, ne registra le **chiamate di disegno** (rettangoli, testi, stemmi, ritagli) di `boardFace`, `drawBoard` (striscioni, pannelli, LED fermi, in cambio di scritta e alla meta) e `cineBoard`, insieme a chiavi e sigle dei club, maiuscole dei marchi, larghezze dei testi a pixel e sequenze dei cartelloni di sei stadi. Godot rifa' le stesse chiamate con un `Pittore` che registra e confronta. Questo modo di provare (confronto delle chiamate di disegno, non dei pixel) vale per ogni funzione di disegno che si porta in M5: e' esatto, veloce e gira senza schermo.
   Esultanze (`test_esultanze.gd`): 52 mete di prova con tutti e 7 i tipi (spike, petto, balletto, tuffo, disco al cielo, mucchio, universe); fotogramma per fotogramma (ogni 0,05 s) si confrontano la posa di chi esulta, le chiamate di disegno degli omini (`puppet`, `puppetDive`), della scia, del fumetto e del disco, con lo stesso generatore del caso (`mulberry32`) nello stesso ordine di estrazione. Per cercare una differenza: `node tools/parita/genera-grafica.js --cel=<meta>:<fotogramma>` stampa le chiamate degli omini della PWA, `CEL_DETTAGLIO=<meta> CEL_FOT=<fotogramma>` quelle del porting. La prova dal vivo (`tools/grafica/anteprima-esultanze.gd`, con schermo virtuale) gioca davvero le mete e salva le schermate.
Per cercare differenze rare (non nel repository): `node tools/parita/genera-motore.js --denso /tmp/f.json 48` (1500 finestre) e `--denso-partite /tmp/p.json 30`, poi i test con `MOTORE_FINESTRE=/tmp/f.json` o `MOTORE_PARTITE=/tmp/p.json`. Alla chiusura della tappa M4: 1498 finestre (48 partite) e 30 partite intere identiche.
Il ponte con la PWA sta in `tools/parita/stato-motore.js` (esporta G, giocatori e rose in un formato con i decimali come bit esatti, testo canonico e impronta) e `tests/stato_motore.gd` (lo ricarica, lo riscrive e lo confronta). **I numeri che restano di P3** (bande della suite di prova: percentuali di completamento, durata, equilibrio degli schemi...) seguono dalla parità bit per bit; la suite `SuiteMotore` (porting di `14-test.js`, `motore/diagnostica/suite_motore.gd`) dà **le stesse righe della PWA** (nome, valore, esito, nota) per ogni passo, con lo stesso seme e lo stesso numero di partite (`tests/parita/test_suite_motore.gd`, riferimenti da `tools/parita/genera-suite.js`). I passi con molte partite (equilibrio degli schemi, forza, attributi, pull, durata, vento, adattamento) girano al livello «completo»: in Godot una partita costa circa 10 secondi su un server, contro mezzo secondo di V8. I quattro passi di Ultimate Team e la riga «Squadra online con gli eroi» compaiono come rinviati alla tappa M10, con il motivo.
I riferimenti (`tests/riferimenti/`) si generano dal motore e dal dominio della PWA con `tools/parita/genera.js` (tappa M3).
   Scene a tempo (`test_stacchi.gd`): 97 omini a pixel confrontati pixel per pixel (somma dei byte dell'immagine), le posizioni di mano e disco, e 85 scene intere (salto, tuffo a due, tuffo, 6 livelli di stadio, fasi di mira e di risultato, rallentatore) chiamata per chiamata con le somme di controllo ogni 25. Il confronto passa dalla stessa rasterizzazione parallela delle partite. I tifosi dello sfondo si disegnano rettangolo per rettangolo (`Pubblico.diretto`) come nella PWA. Per cercare una differenza: `node tools/parita/genera-grafica.js --cel=s<indice>` (PWA) e `SCENA_DETTAGLIO=<indice>` (Godot).
5. **Audio** (`tests/unita/test_audio.gd`): tutti i file del manifest esistono e sono importati, le musiche a ciclo durano esattamente 8 battute, ogni scelta del servizio (`ScelteAudio`) porta a un file che esiste. L'ascolto vero si prova sul telefono (P5): le prove da riga di comando non hanno una scheda audio.
6. **Salvataggi** (`tests/unita/test_salvataggi.gd`): scrittura e rilettura, impronta indipendente dall'ordine delle chiavi, tre copie a rotazione, file troncato o modificato a mano (si recupera la copia e lo si dice), un principale rotto che non cancella una copia buona, `.tmp` lasciato a meta', versione futura rifiutata, catena di migrazioni, e i file campione v1 (`tests/salvataggi/fixture/v1/`) letti dal codice di oggi.
6b. **Slot delle carriere** (`tests/unita/test_archivio_carriera.gd`): salvataggio e riapertura identici (campo per campo), riassunto e indice degli slot (ricostruito se manca), slot fuori misura rifiutato, carriera senza rosa non aperta, file troncato recuperato dalla copia, formato futuro rifiutato, e il campione v1 (`tests/salvataggi/fixture/v1/carriera_1.json`) letto dal codice di oggi.
6c. **Il giro della carriera nell'app** (`tests/integrazione/test_carriera_app.gd`): slot liberi, scelta della squadra, schermata principale con la prossima partita, una partita di carriera portata a fine (giornata avanti, conti della giornata nel riquadro finale, salvataggio) e riapertura dello slot; la schermata principale con lo sponsor da scegliere, la Rosa (una riga per giocatore), l'Allenamento (seduta di squadra), il Club (strutture e staff), la Posta (decisione su un giocatore scontento) e il Campionato (classifiche).
7. **Carriera** (`tests/parita/test_calendario.gd`, area `carriera`): calendario a girone unico da 2 a 24 squadre, tabella e classifica di campionati simulati; `test_maturita.gd`: `talentGrow` su 240 prove con avvisi e notizie, le proprieta' di `StatoCarriera`; `test_rosa_linee.gd`: linee consigliate, sistemate e di oggi su 60 rose; `test_economia.gd`: prezzi, cessioni, stipendi, strutture e acquisti su 293 giocatori; `test_forza.gd`: potenza, livello e potenza di oggi delle squadre, linee, forma, difficolta'; `test_potenziali.gd`: riferimento del potenziale, estrazioni, adulti del mercato, freno alla crescita, notizie delle sorprese; `test_tifosi.gd`: tifosi, umore, stelle, motivazioni e prezzi del mercato; `test_staff.gd`: staff, effetti su allenamenti e infortuni, stipendi a giornata, candidati con il seme, assunzioni, indirizzi di sviluppo; `test_allenamenti_carriera.gd`: intensita', anteprima, sedute con infortuni e programma automatico eseguito con il seme; `test_allenatore.gd`: nomi, volti, caso, avvio; `test_fuori_stagione.gd`: infortuni chiusi in estate, sedute estive e avviso dei progressi; `test_campionato.gd`: serie parallele giornata per giornata, storie, rivalita', derby, zone playoff e tabelloni simulati; `test_economia_partita.gd`: dove si gioca, spettatori, premio vittoria, conto della giornata, registro, conti in rosso, premio per una partita straordinaria, presentazione delle partite che contano; `test_obiettivi.gd`: posizione attesa, traguardi, tre contratti di sponsor in Serie A, B e C; `test_statistiche.gd`: mete, assist e difese delle partite simulate e degli avversari; `test_azioni_giocatore.gd`: riposo, colloquio, soprannome, medaglie e scuse con il morale basso; `test_traguardi.gd`: elenco, avanzamento e premio dei traguardi; `test_vita_giocatori.gd`: ritiri, permanenza, rientro dagli infortuni, minutaggio e umore, offerte, estate, Hall of Fame, cessioni; `test_progressione_club.gd`: intesa tra coppie, obiettivi personali dei giocatori, bersaglio dei confronti; `test_dinamica.gd`: giocatori inventati, giovani del vivaio e dei provini, premi di mantenimento, sfida della dirigenza, dominio, dodici imprevisti con testi, scelte ed effetti, avvisi dopo la partita; `test_evoluzione_campionato.gd`: invecchiamento di tutte le rose, svincolati, ritiri, trasferimenti, giovani, ciclo e livello storico dei club su tre estati; `test_mercato_ia.gd`: mercato d'estate tra le squadre del computer (acquisti, scambi, svincolati, inseguitrici) su cinque estati; `test_posta.gd`: decisioni aperte, cosa va nella Posta, titoli corti, gruppi, riepilogo; `test_bilancio.gd`: schemi della carriera, piano tattico contro ogni avversaria, consiglio dello staff, bilancio previsionale (la probabilita' media di vittoria si confronta a 1e-12: puo' differire di un bit tra due versioni di JavaScript), avviso dei conti; `test_premi_stagione.gd`: statistiche del campionato, premi individuali, squadra ideale, bacheca, storia delle stagioni; `test_stagione.gd`: una stagione intera giocata partita per partita con playoff e fine stagione, la stagione nuova e altre sei partite (tutto il ciclo, con mercato del giocatore, EUCF e giocatori internazionali spenti); `test_partita_carriera.gd`: avvio di una partita di carriera (vento, meteo, campo e pubblico, linee, schemi, intesa, forma del giorno, posizioni e caso consumato) con cinque carriere diverse per difficolta', durata, infortuni, staff e strutture; `test_torneo16.gd`: torneo a 16 (8 tornei, ogni turno); `test_eucf.gd`: EUCF (campo, sorteggio e ogni partita in 4 carriere); `test_mercato.gd`: mercato iniziale, acquisto e secondo mercato con svincolati in cinque carriere; `test_rose_leghe.gd` (area campionati): rose di 320 club europei maschili, 96 rose di club USA maschili e 220 rose femminili (USA Women e leghe europee), con due semi e due stagioni; `test_simula_partita.gd`: partita simulata (potenza di oggi, risultato, esperienza, infortuni; tre partite di fila in cinque carriere); `test_chiusura_partita.gd`: fine della partita (forma tolta, crescita in partita, statistiche, risultato, soldi, fatica, infortuni, traguardi, titolo; contatori e punteggio uguali a quelli della PWA, la partita non si gioca); `test_avvio_carriera.gd`: inizio di una carriera (rose delle avversarie, calendario, tabelle, altre serie, obiettivo, sponsor, staff, allenatore, la tua rosa giocatore per giocatore) con una squadra di Serie A, B e C; tutto identico alla PWA (riferimenti di `tools/parita/genera-carriera.js`, che apre la PWA intera in Chromium); `test_carriere_lunghe.gd` (solo livello «completo»): tre stagioni intere di 13 carriere in cinque Paesi, anche femminili, partita per partita (`tools/parita/genera-bilanci.js`). `test_cruscotto.gd`: linea delle giornate e «Questa settimana» di quattro carriere (Italia, serie minore, USA, femminile) uguali alla PWA a ogni giornata di due stagioni (`tools/parita/genera-cruscotto.js`).
   Grafica: `test_serie.gd` confronta le chiamate di disegno degli indicatori delle serie con la PWA (`tools/parita/genera-serie.js`).

## Selezione dei controlli in CI

La verifica calcola il diff sulla base dell’evento. Usa il primo genitore del merge di prova per le pull request, la base della coda di unione per `merge_group` e il commit precedente al push su `main`. Un avvio manuale o una base indisponibile attivano tutti gli ambiti a livello PR. Se cambiano il pianificatore, la mappa delle aree o il workflow di verifica, partono i test del pianificatore e tutte le aree Godot.

- I controlli di radice partono sempre. I workflow toccati richiedono `actionlint`. Preset e strumenti di esportazione o distribuzione attivano i test dedicati.
- Godot importa il progetto e testa le aree coinvolte con le loro dipendenze. Cambi trasversali o senza corrispondenza nella mappa attivano tutte le aree Godot. Le prove usano i riferimenti salvati in `tests/riferimenti/`.
- La suite PWA parte per modifiche in `legacy-pwa/` o al job PWA in `.github/workflows/verifica.yml`. I test del pianificatore verificano questa regola con commit di prova.
- Su `main`, Godot può riusare l’esito di una PR riuscita solo se l’artefatto della verifica attesta **la stessa base Git e lo stesso albero di file**. Se l’attestazione non coincide o non è disponibile, vengono eseguiti i controlli calcolati per il push.

## Regressioni e conflitti logici

Git non vede le incompatibilità tra modifiche indipendenti (per esempio uno cambia i salvataggi e un altro il formato dei giocatori). Per questo:
- `tests/aree.json` (tappa M2) dice quali test esegue ogni percorso **e** quali aree collegate coinvolge (motore ↔ interfaccia, IA ↔ movimento, lanci ↔ prese, statistiche ↔ Overall, carriera ↔ economia, salvataggi ↔ progressione, campionati ↔ calendari, Ultimate Team ↔ pacchetti, Firebase ↔ online);
- ogni pull request è provata sul risultato dell'unione con `main`; «Aggiorna rami» riprova quelle rimaste indietro;
- `npm run confronto` segnala stesse funzioni, dipendenze incrociate e contratti toccati;
- partite registrate (seme + comandi) come regressione del motore.

## Come aggiungere un test

1. Scegli l'area e il livello (un controllo lento va al livello 3, non al 2).
2. Controlla che non ne esista già uno che verifica lo stesso comportamento.
3. Verifica il risultato (valori, bande), non l'assenza di errori; seme fisso.
4. Se una funzionalità della matrice passa di stato, aggiorna `docs/MATRICE-PARITA-FUNZIONALE.md`.
