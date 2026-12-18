# Come incidono le formazioni sulla simulazione rapida

La scelta di far riposare un titolare ha un costo nella singola partita. L'Overall individuale e le statistiche reali da cui deriva restano invariati. La modifica riguarda la combinazione delle forze dei giocatori in Carriera.

## Criteri osservati in altri giochi

Ho confrontato il codice di quattro gestionali sportivi. I primi tre fanno parte della famiglia ZenGM. Bygfoot usa un motore indipendente. I collegamenti puntano alle revisioni consultate il 18 dicembre 2026.

| Gioco | Come viene calcolato il contributo dei giocatori |
| --- | --- |
| [Basketball GM](https://github.com/zengm-games/zengm/blob/976bcc1b89cc68d60b01c3738dc48988d2da64d3/src/worker/core/GameSim.basketball/index.ts#L1257-L1298) | Le abilità collettive derivano dai giocatori in campo, con un correttivo per l'energia. |
| [Football GM](https://github.com/zengm-games/zengm/blob/976bcc1b89cc68d60b01c3738dc48988d2da64d3/src/worker/core/GameSim.football/index.ts#L1439-L1497) | La formazione determina i posti da coprire. L'assegnazione tiene conto di ruolo, infortuni ed energia. |
| [ZenGM Hockey](https://github.com/zengm-games/zengm/blob/976bcc1b89cc68d60b01c3738dc48988d2da64d3/src/worker/core/GameSim.hockey/index.ts#L1742-L1805) | Alterna le linee e considera la [fatica dei giocatori sul ghiaccio](https://github.com/zengm-games/zengm/blob/976bcc1b89cc68d60b01c3738dc48988d2da64d3/src/worker/core/GameSim.hockey/index.ts#L2022-L2037). |
| [Bygfoot](https://github.com/tstellar/bygfoot/blob/ba8eefd386e5614eb6c3a506933f350794955d23/src/game.c#L52-L96) | I titolari contribuiscono ai reparti. La loro [abilità di gara](https://github.com/tstellar/bygfoot/blob/ba8eefd386e5614eb6c3a506933f350794955d23/src/player.c#L810-L821) dipende anche dalla condizione. |

Il principio comune è attribuire il contributo a chi partecipa. I pesi e le penalità che seguono sono quelli scelti per Pixel Ultimate.

## Regola adottata

1. **Rosa.** [Potenza](../motore/formule/potenza.gd) ordina gli Overall nel loro ruolo. Conserva il 60% per i primi sette, il 35% per il secondo gruppo e il 5% per il terzo. Nei due gruppi successivi si può sempre riutilizzare il più debole del gruppo precedente con otto punti di penalità, fino al minimo di 25. È la soglia per valutare ogni posto di quel gruppo. Aggiungere una riserva non riduce la copertura degli altri posti. Quattordici giocatori da 80 valgono 79,60 sia prima sia dopo l'ingresso di un quindicesimo da 50. Prima dell'intervento scendevano a 78,16.
2. **Formazione.** [Forza](../dominio/carriera/forza.gd) usa i sette di attacco e i sette di difesa restituiti da `RosaLinee.match_line`, compresi i sostituti degli infortunati. Chi gioca in entrambe le linee occupa due posti e perde 7 punti in ciascuno. Restano le penalità di giornata, compresi 0,04 punti per ogni punto di condizione mancante. Per il computer si usa la stessa scelta dei ruoli e dei doppi turni della partita giocata, tramite [RoseSim.two_lines](../motore/sistemi/rose_sim.gd).
3. **Confronto.** A posti coperti si ordinano i quattordici valori corretti. I primi sette pesano per il 60%, i successivi per il 35%. Il 5% residuo usa la media dei quattordici meno 8, con minimo 25. Questo evita di moltiplicare il peso del singolo più debole. Il 60% non è un bonus per l'attacco. Lo scambio fra linee degli stessi giocatori, a parità di impiego, non cambia da solo il risultato del calcolo.
4. **Risultato.** [PartitaCarriera.simula](../dominio/carriera/partita_carriera.gd) conserva il bonus di calibrazione di 0,6 della squadra allenata, forma, tattica, difficoltà e il sorteggio meta per meta. La panchina entra nel calcolo se copre un posto. La simulazione rapida non ricostruisce sostituzioni durante ogni singola meta. Per un avversario senza rosa rimane la stima statica del club.

Il nuovo calcolo non modifica gli attributi tra una partita e l'altra. La PWA di riferimento conserva il calcolo storico. I test [Overall](../tests/unita/test_overall.gd) verificano la monotonia della rosa, le sostituzioni, la condizione, i doppi turni e la scala comune tra giocatore e computer.

## Misure ripetibili

Carriera di prova con BFD La Fotta Offence, seme 2026. Aggiunta una riserva con tutte le statistiche a 50. Nella sola linea di attacco è uscito il migliore fra i giocatori che non erano anche in difesa, con Overall 92,03.

| Misura | Versione di partenza 128762a | Nuove regole |
| --- | ---: | ---: |
| Forza con il titolare | 87,0801 | 88,9338 |
| Forza con la riserva | 87,0801 | 86,5689 |
| Punteggi diversi in 100 coppie | 0 | 8 |
| Prestazioni assegnate al giocatore schierato | 200/200 | 200/200 |

Ogni coppia ripete la prima gara a Facile usando lo stesso seme nelle due varianti, da 1050 a 1149. È un confronto sulla stessa avversaria. La probabilità cambia anche quando il risultato estratto rimane uguale.

Per isolare l'effetto sul risultato a parità di forza iniziale, il secondo controllo fissa l'avversaria a 88,93375 e azzera gli altri modificatori. Per ogni difficoltà e formazione si simulano 10.000 gare a 7 mete usando `Forza.scarto_rapido` e `PartiteSimulate.sim_match`, con seme `7131 + 7919 × i` e `i` da 0 a 9999.

| Difficoltà | Vittorie con il titolare | Vittorie con la riserva |
| --- | ---: | ---: |
| Facile | 62,18% | 52,88% |
| Medio | 47,72% | 38,09% |
| Difficile | 37,85% | 29,71% |
| Estrema | 32,95% | 25,21% |

Sono risultati di uno scenario controllato. In stagione incidono anche avversaria, morale, condizione e schemi.

## Verifica su più campionati

Ho simulato 50 stagioni nazionali per versione con i club nell'ordine seguente, BFD La Fotta Offence, CUS Padova Barbastreji, Grem, BFD Shout, New York PoNY, Mooncatchers, M.U.C., Ka-Pow!, Iceni e BFD Mix White. Ogni club parte una volta per difficoltà, senza allenatore, con seme `2701 + 100 × indice_difficoltà + indice_club` e indici da zero. Si usa il comando Simula fino alla fine del campionato.

| Difficoltà | Vittorie su partite con 128762a | Vittorie su partite con le due linee |
| --- | ---: | ---: |
| Facile | 119/149 | 109/145 |
| Medio | 103/143 | 100/146 |
| Difficile | 94/145 | 87/138 |
| Estrema | 83/138 | 89/142 |
| Dinamica | 100/145 | 101/145 |
| Totale | 499/720 (69,31%) | 486/716 (67,88%) |

Tutte le stagioni si sono chiuse, con punteggi coerenti con il vincitore e la durata. Il numero di gare può cambiare per la qualificazione alle fasi finali. Con BFD Shout e seme 2904 sono sufficienti nove partite del girone e una di fase finale. Le percentuali descrivono questo campione, che comprende diverse squadre di vertice. Dieci stagioni per difficoltà non bastano per stabilire se Difficile ed Estrema siano sufficientemente distinte.

Un secondo controllo ha seguito gli stessi dieci club per tre stagioni consecutive a Difficile (semi da 2901 a 2910). Sono state giocate 421 gare nazionali e 50 europee, rifiutando le offerte di cambio squadra e di scambio. Tutti i 30 passaggi di stagione hanno consentito di salvare, riaprire la carriera e trovare la partita successiva. Nessuno dei dieci club ha cambiato serie in questi percorsi. In quattro prove aggiuntive in Serie C a Facile (semi da 4401 a 4404), One Tribe U17 e NoMad Goose hanno ottenuto la promozione. Alla riapertura entrambe risultavano in Serie B con una nuova partita in calendario.
