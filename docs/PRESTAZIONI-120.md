# Pixel Ultimate · Fluidità e caricamenti

Confronto fra `bdc30f3` e `1657ebe` con Godot 4.7.2 su Linux. Le misure riguardano il codice e i pacchetti di risorse. La cadenza e i consumi sul telefono restano da misurare.

## Come attivare i 120 FPS

Apri **Impostazioni → Schermo e audio → Fluidità in partita → Auto**. I nuovi profili usano Auto. Chi ha salvato 30 o 60 FPS mantiene la propria scelta. Il menu conserva il limite di 30 o 60 FPS.

- Auto segue la frequenza disponibile fino a 120 Hz. Su uno schermo da 90 Hz il limite è 90 FPS. Se manca un dato attendibile il gioco usa 60.
- Su Android il gioco controlla anche le frequenze supportate alla risoluzione corrente. Su Android 11 e successivi, quando la superficie di Godot espone l’API, chiede al sistema una frequenza superiore a 60 Hz. Ritira la richiesta all’uscita dal campo. Il risparmio energetico limita Auto a 60. Su iOS il progetto ha già attiva l’alta frequenza.
- Un campione ogni tre secondi aiuta a distinguere un picco di lavoro da un calo persistente. Dopo tre campioni lenti il gioco può scendere di un livello, dopo cinque campioni stabili riprova a salire. La scelta del dettaglio meteo resta invariata.
- Per sostenere 120 FPS il dispositivo deve completare un fotogramma in circa 8,33 ms. Schermo, sistema operativo, temperatura e carico di lavoro possono limitare la frequenza. Auto può aumentare il consumo di batteria.

## Tempi di accesso

Il menu principale prepara le quattro schermate più probabili e poi il campo, mantenendo la cache di cinque scene. Se si entra subito in Partita veloce e il caricatore è libero, può iniziare a preparare il campo mentre il gioco costruisce i comandi e le rose. Il precaricamento si ferma in modalità di memoria ridotta.

**PCK Android su Linux.** Tempi mediani in millisecondi, con ordine di esecuzione alternato tra la versione iniziale e quella aggiornata. La prima serie coincide in parte con altri collaudi. La seconda è stata eseguita da sola.

| Prima apertura | Prove per versione | Fino a Gioca | Dal tocco al campo | Totale |
|---|---:|---:|---:|---:|
| Immediata, prima serie | 6 | 194,2 → 151,9 | 359,1 → 436,2 | 611,6 → 588,0 |
| Immediata, seconda serie | 6 | 191,1 → 161,6 | 444,1 → 441,6 | 635,1 → 606,0 |
| Dopo 3 secondi sul titolo | 3 | 247,9 → 58,5 | 42,0 → 30,9 | 293,3 → 89,4 |

Con l’ingresso immediato il totale mediano cala di circa il 4–5% nelle due serie. La variabilità è ampia e la fase dopo il tocco in una serie si allunga. Il vantaggio maggiore compare quando il titolo ha avuto tempo di preparare il campo. In queste tre prove il totale mediano scende di circa il 70%. Non serve aspettare apposta per avviare una partita.

Ogni prova parte in un processo nuovo e apre tre partite consecutive. Per la prima entrata si misura prima quanto impiega il pulsante «Gioca» a diventare disponibile, poi il tempo dal tocco alla scena con due formazioni da sette. Il totale è la mediana delle somme di ogni prova. La permanenza volontaria sul titolo è esclusa. Le prove senza finestra non misurano il primo disegno sulla GPU.

## Dati e grafica

Il pacchetto contiene nove tabelle compresse e la mappa iniziale dei giovani oltre a forze e catalogo già preparati. Si leggono solo i dati richiesti e si verificano formato, commit e regole. I JSON restano disponibili come riserva. Dopo una modifica delle età la mappa si ricalcola. Il pacchetto Android passa da 9.013.400 a 9.975.080 byte e quello iOS da 9.013.448 a 9.975.128 byte. L’aumento è di circa 0,92 MiB.

| Operazione isolata | Prima | Dopo |
|---|---:|---:|
| Mappa di 369 giovani pronta, mediana di quattro letture | 293,62 ms | 0,23 ms |
| Pioggia, tempo tipico per fotogramma | 861 µs | 472 µs |
| Neve, tempo tipico per fotogramma | 521 µs | 168 µs |
| Giocatori, tempo tipico per fotogramma | 475 µs | 449 µs |

La mappa era calcolata in un altro thread. Il tempo fino alla sua disponibilità comprende l’attesa del risultato e può sovrapporsi ad altri lavori. I tempi delle singole operazioni non si sommano al guadagno dell’intero caricamento.

Le misure grafiche riportano la mediana delle mediane di cinque esecuzioni per versione. Per la pioggia e la neve si misurano le istruzioni di disegno, per i giocatori l’aggiornamento delle pose con Mesa llvmpipe. Il costo dei fotogrammi più lenti dei giocatori è variabile. Il 95º percentile della serie riportata passa da 1,69 a 1,76 ms. La riduzione più evidente riguarda gli effetti meteo.

Le impronte delle istruzioni grafiche corrispondono su 720 fotogrammi di pioggia e 720 di neve, con i tre dettagli, vento e dimensioni variabili. Corrispondono anche le impronte delle texture, posizioni, colori e mani su 840 fotogrammi dei giocatori. Sono rimasti gli stessi 227.058 rettangoli di pioggia, 59.760 di neve e 351 nuove pose per sequenza. Nessuna modifica ai video, alle risorse grafiche, al numero dei fotogrammi delle animazioni o alla risoluzione.

## Verifiche e limiti

- La stessa partita simulata a 30, 60 e 120 FPS ha richiesto 20.923 passi del motore. Risultato 7–4, statistiche, sequenza casuale e stato finale identici.
- 809 controlli mirati in 25 file, quattro controlli di parità della partita e 46 controlli degli strumenti superati. Verifiche statiche superate. Le prove grafiche usano ora una tela separata e rilasciano gli oggetti delle impostazioni.
- Sei configurazioni grafiche in italiano, inglese, francese e tedesco, con 18 selezioni di frequenza. Il controllo separato di impaginazione supera 580 combinazioni. Alla chiusura del processo di questa prova Godot segnala `corrupted size vs. prev_size in fastbins` e termina in errore. Si riproduce anche sulla base precedente. La causa resta aperta.
- I pacchetti PCK dei preset Android e iOS sono stati esportati e avviati con Godot su Linux. Sono state aperte anche tre partite veloci e tre partite di carriera con il pacchetto iOS. Restano da provare i dispositivi fisici, la richiesta Android sulla superficie nativa, ProMotion, il ritorno dalla sospensione e la tenuta termica.

## Come ripetere il confronto

In una copia preparata dalla pipeline con `build_info.json` e `tools/calcoli-pronti.gd`, esportare il PCK. Usare lo stesso script di misura per entrambe le versioni. Per provare l’ingresso immediato eseguire il primo comando. Per lasciare tre secondi sul titolo eseguire il secondo.

```sh
godot --headless --main-pack gioco.pck --script "$PWD/tools/grafica/misura-accesso-partita.gd" -- --immediato
godot --headless --main-pack gioco.pck --script "$PWD/tools/grafica/misura-accesso-partita.gd" -- --immediato --attendi-titolo
```
