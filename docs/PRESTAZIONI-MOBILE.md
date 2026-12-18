# Prestazioni e navigazione su mobile

Per il confronto da `aabdc7b` e per la procedura di verifica sui telefoni, vedere [Audit delle prestazioni](AUDIT-OTTIMIZZAZIONE-PRESTAZIONI.md).

Le [misure della preparazione delle partite](PRESTAZIONI-ACCESSO-PARTITE.md) documentano l’intervento successivo e i nuovi strumenti di rilevazione.

La [verifica dei caricamenti e della modalità Auto](PRESTAZIONI-120.md) descrive i dati preparati in fase di esportazione e le prove fino a 120 FPS.

## Caricamento e stato

`Navigazione` centralizza le transizioni. La richiesta più recente può sostituire quella in attesa. I doppi tocchi sulla stessa destinazione si accorpano. Il caricatore di Godot prepara le risorse e restituisce la scena solo dopo `THREAD_LOAD_LOADED`. La scena corrente rimane attiva durante l’attesa. Dopo 100 ms compare un messaggio con «Annulla». Un errore lascia la scena corrente disponibile e viene segnalato. Un lavoro nativo già avviato viene raccolto anche se la richiesta è stata annullata.

Il servizio tiene fino a cinque `PackedScene` e rimuove la meno recente. Le schermate, le loro finestre e i controlli si ricreano a ogni apertura. Il cambio scena e i dati a consumo unico, come la configurazione della prossima partita, si applicano sul thread principale. La cache non contiene copie di `StatoCarriera`. Rosa e Mercato conservano ordine, filtro o vista e posizione di scorrimento. Il ripristino dello scorrimento si applica alla carriera già aperta e attende l’impaginazione della lista.

Il precaricamento parte dopo 350 ms nella stessa schermata. L’[audit successivo](PRESTAZIONI-AUDIT-MOBILE.md) verifica avvio, partite consecutive e memoria. C’è un lavoro predittivo alla volta e al massimo due caricamenti nativi in corso, contando la richiesta del giocatore. Il titolo anticipa gli slot di carriera, Partita veloce e Torneo. Gli slot anticipano Casa e la scelta della squadra. Casa anticipa Rosa, Mercato e Lega. Quando c’è un incontro, mette in testa la scena di partita. Partita veloce, Torneo, Allenamento e le modalità Ultimate Team anticipano la scena di partita durante la configurazione. Il menu Ultimate Team anticipa il pacchetto e le modalità, la Guida anticipa il Tutorial. La partita ferma le previsioni. La scena impacchettata resta soggetta al limite della cache. La partita attiva possiede la simulazione, gli atlanti e i nodi del campo.

`CostruzioneProgressiva` usa il budget condiviso di 4,5 ms di `Navigazione.lavori` per le prime righe e per i passi successivi. Una singola riga o l’inizializzazione di una tabella può superarlo. Il lavoro appartiene alla schermata, quindi una nuova ricerca sostituisce le righe pendenti e l’uscita ferma il lavoro. Il costo del layout e del rendering rimane a parte. Le liste a carte hanno altezze variabili, schede apribili e dimensioni dipendenti dallo schermo. Sono ancora normali contenitori Godot. Il Tutorial condivide le variazioni di font della Guida e continua a costruire una sola lezione o sezione alla volta.

La selezione delle squadre riusa la cache delle forze di Partita veloce e Torneo. La mappa dei giovani si costruisce per club e per giocatore su una copia privata dei dati. La ricerca nelle fasce di età conta gli stessi valori minori e uguali usando limiti su gruppi ordinati. La mappa è visibile ai chiamanti solo quando completa. Il catalogo Ultimate Team usa gli stessi dati e completa la preparazione prima di consumare il pacchetto. Nodi, renderer e cache condivise si aggiornano sul thread principale.

## Riprodurre le misure

Importare il progetto con Godot 4.7.2. Usare un renderer reale o uno schermo virtuale con OpenGL. Impostare `XDG_DATA_HOME` su una cartella temporanea distinta per variante. Per misurare il commit precedente, copiare nel suo checkout isolato `tools/grafica/misura-menu.gd` e usare lo stesso comando. La prima apertura di ciascuna scena parte in un processo nuovo. I tre ritorni avvengono nello stesso processo.

```sh
godot --path . --resolution 844x390 --disable-vsync --max-fps 60   --script res://tools/grafica/misura-menu.gd -- partita_veloce
```

Per le altre schermate usare `guida`, `tutorial`, `torneo`, `carriera_home`, `carriera_rosa`, `carriera_mercato`, `ut_modalita` e `main`. Il programma riporta invio, caricamento (compresa l’attesa della verifica per il caricatore nativo), istanza, fine di `_ready()`, primo disegno, abilitazione di «Gioca» e distribuzione dei tempi dei fotogrammi. Il primo disegno misura l’uscita dal renderer. La prova non include il tempo di presentazione del display di un telefono.

```sh
godot --path . --resolution 844x390 --disable-vsync --max-fps 60 -- --misura-stadio --esci
```

La prova C3 usa il seme 2026 e salva `user://misura_partita.txt`. Confrontare media, mediana, p95, p99, massimo e conteggi sopra 16,67/20/33,33 ms. I tempi di motore, disegno e HUD misurano il codice sul thread principale. I tempi del fotogramma comprendono renderer, sistema e cadenza. La C3 disabilita scene laterali e replay. Per verificare salti, tuffi, esultanze e replay usare anche le prove di parità e una partita giocata.

## Risultati locali

Confronto con `958f7b4`, Godot 4.7.2, Linux e OpenGL software Mesa llvmpipe, finestra 844×390. Ogni riga ha un'apertura a freddo e tre ritorni. La colonna del picco usa i primi 120 intervalli fra disegni a partire dalla richiesta. La macchina era condivisa con le prove automatiche e i tempi a freddo variano tra processi. «Titolo» misura il riaprirsi della scena da una richiesta, mentre all'avvio dell'app Godot apre direttamente la scena principale.

| Schermata | Primo disegno a freddo | Primo disegno al ritorno, mediana | Intervallo più lungo a freddo |
| --- | ---: | ---: | ---: |
| Partita veloce | 3221 → 1876 ms | 73 → 68 ms | 3221 → 208 ms |
| Torneo | 390 → 597 ms | 50 → 35 ms | 390 → 93 ms |
| Guida | 177 → 158 ms | 109 → 33 ms | 177 → 103 ms |
| Tutorial | 65 → 83 ms | 42 → 37 ms | 65 → 65 ms |
| Casa carriera | 699 → 902 ms | 55 → 59 ms | 699 → 232 ms |
| Rosa | 626 → 572 ms | 51 → 46 ms | 626 → 235 ms |
| Mercato | 782 → 1063 ms | 126 → 44 ms | 782 → 588 ms |
| Ultimate Team | 61 → 117 ms | 27 → 28 ms | 191 → 102 ms |
| Titolo | 394 → 574 ms | 26 → 31 ms | 394 → 116 ms |

Il beneficio più stabile è nei ritorni al Mercato e alla Guida e negli intervalli massimi durante le aperture. Il caricatore rende possibile continuare a disegnare la schermata di partenza anche quando la destinazione richiede ancora tempo. Nel campione più carico, «Gioca» in Partita veloce è passato da 3,22 s a 4,19 s a freddo. I comandi e le impostazioni appaiono prima mentre prosegue la scelta dell’avversaria. La preparazione completa delle squadre resta un costo da verificare sui telefoni più lenti.

La seconda prova C3 ha campionato 3.570 fotogrammi nello stadio di livello 5.

| Misura C3 | Media | Mediana | p95 | Massimo |
| --- | ---: | ---: | ---: | ---: |
| Fotogramma | 16,86 → 16,67 ms | 16,67 → 16,67 ms | 16,67 → 16,67 ms | 82,82 → 25,34 ms |
| Motore | 0,70 → 0,58 ms | 0,63 → 0,55 ms | 1,10 → 0,95 ms | 53,57 → 9,08 ms |
| Disegno, script | 1,72 → 1,50 ms | 1,48 → 1,34 ms | 3,30 → 2,69 ms | 39,06 → 11,81 ms |
| HUD, script | 0,05 → 0,05 ms | 0,05 → 0,04 ms | 0,09 → 0,07 ms | 0,97 → 1,88 ms |

I conteggi sopra 16,7/20/30 ms sono passati da 91/55/17 a 18/3/0. Nella prima prova C3 gli stessi conteggi erano 16/5/1 e 39/21/7. La mediana e il p95 del fotogramma sono rimasti a 16,67 ms in entrambe le prove. La variabilità dei picchi e il costo basso dell’HUD hanno motivato il mantenimento della logica di aggiornamento dell’interfaccia durante la partita.

Quattro acquisizioni a 844×390 del titolo con animazioni ridotte e di una partita nello stadio di livello 5 sono identiche pixel per pixel rispetto al riferimento. I tre stati della partita sono asciutto, pioggia e asciutto dopo la pioggia. La verifica copre anche la rimozione dei cerchi delle gocce quando cambia il meteo.

In una prova senza renderer, 23 cambi consecutivi tra Guida, Tutorial e Impostazioni hanno lasciato stabile il numero di nodi della stessa schermata (99 nel riferimento e 106 nel ramo). Misurato dopo la stessa sequenza, l’heap riportato da Godot è passato da 89.753 a 90.339 KiB. La differenza include la cache delle scene e le risorse mantenute dal gioco. Memoria grafica e comportamento a lungo termine richiedono le prove sui dispositivi.

## Controlli su Android e iOS da completare

- Su un Android di fascia bassa, un Android recente e un iPhone compatibile, ripetere aperture a freddo e ritorni dal titolo. Provare tocchi ravvicinati, annullamento, rotazione orizzontale, filtri, notch e scorrimento delle liste.
- Giocare con pioggia e asciutto in uno stadio piccolo e in uno grande, con zoom, replay, scene laterali ed esultanze. Provare una sospensione e ripresa in carriera e un pacchetto iniziale di Ultimate Team.
- Rilevare tempi, CPU, GPU e memoria con gli strumenti della piattaforma. Ripetere dopo 20 passaggi fra Rosa, Mercato e Casa e dopo alcuni minuti di titolo. Controllare anche il costo con risparmio energetico e animazioni di sistema ridotte.


## File della modifica

<details>
<summary>Elenco dei file</summary>

```text
app/main.gd
app/modalita/testi_manuale.gd
app/navigazione/costruzione_progressiva.gd
app/navigazione/costruzione_progressiva.gd.uid
app/navigazione/navigazione.gd
app/navigazione/navigazione.gd.uid
app/partita/partita.gd
app/schermate/allenamento.gd
app/schermate/carriera_allenamento.gd
app/schermate/carriera_allenatore.gd
app/schermate/carriera_campionato.gd
app/schermate/carriera_club.gd
app/schermate/carriera_home.gd
app/schermate/carriera_mercato.gd
app/schermate/carriera_opzioni.gd
app/schermate/carriera_posta.gd
app/schermate/carriera_rosa.gd
app/schermate/carriera_slot.gd
app/schermate/carriera_squadra.gd
app/schermate/diagnostica.gd
app/schermate/finestra_posta.gd
app/schermate/guida.gd
app/schermate/guscio.gd
app/schermate/guscio_carriera.gd
app/schermate/impostazioni.gd
app/schermate/partita_veloce.gd
app/schermate/scelta_squadra.gd
app/schermate/torneo.gd
app/schermate/tutorial.gd
app/schermate/ut_admin.gd
app/schermate/ut_classifica.gd
app/schermate/ut_computer.gd
app/schermate/ut_equipaggiamento.gd
app/schermate/ut_eroi.gd
app/schermate/ut_modalita.gd
app/schermate/ut_negozio.gd
app/schermate/ut_pacchetto.gd
app/schermate/ut_real.gd
app/schermate/ut_squadra.gd
app/titolo/sfondo_stadio.gd
dati/lingue/app.json
docs/ARCHITETTURA.md
docs/CHANGELOG.md
docs/CONTRATTI.md
docs/PRESTAZIONI-MOBILE.md
dominio/campionati/italia/precocita.gd
dominio/ultimate_team/carte_ut.gd
grafica/partita/vista_partita.gd
project.godot
tests/integrazione/test_carriera_app.gd
tests/integrazione/test_consigli_app.gd
tests/integrazione/test_navigazione.gd
tests/integrazione/test_navigazione.gd.uid
tests/integrazione/test_partita_veloce_leghe.gd
tests/integrazione/test_ut_online.gd
tools/grafica/misura-menu.gd
tools/grafica/misura-menu.gd.uid
```

</details>
