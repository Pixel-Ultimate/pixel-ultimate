# Studio: come funziona la difficoltà di Retro Bowl (1.6.56)

Documento di riferimento per la difficoltà dinamica di Pixel Ultimate (`docs/PROPOSTA-DIFFICOLTA-DINAMICA.md`).
Descrive **solo regole e formule di gioco**: nel repository non c'è nessun file né codice di Retro Bowl, e la nostra
versione usa numeri e leve proprie.

Analisi della versione `1.6.56` per Android (arm64). Il gioco è fatto con GameMaker e compilato in codice nativo (YYC),
quindi la logica non è in bytecode ma dentro `libyoyo.so`. I nomi di funzioni e variabili sono rimasti nei simboli: l'analisi
li usa per orientarsi (decompilazione con angr dove riesce, lettura del codice macchina dove fallisce).

Legenda affidabilità: **[certo]** letto direttamente con costanti e condizioni; **[probabile]** struttura chiara ma un dettaglio
dedotto; **[parziale]** so che esiste e cosa tocca, non ho ricostruito ogni passaggio.

---

## 1. Le due variabili

| Variabile | Che cos'è |
|---|---|
| `op_difficulty` | L'opzione scelta nel menu: 0 Dinamica, 1 Facile, 2 Media, 3 Difficile, 4 Estrema. Il pulsante la fa girare 0→1→2→3→4→0. In una carriera nuova vale **0 (Dinamica)**. [certo] |
| `difficulty` | Il numero usato davvero in partita. **Più è alto, più il gioco è facile per te.** Si fissa all'inizio di ogni partita. [certo] |

All'inizio della partita (`obj_controller` alla creazione) [certo]:

| Opzione | `difficulty` |
|---|---|
| Facile | 7 |
| Media | 2 |
| Difficile | −5 |
| Estrema | −5 (in più: avversari tutti a 5 stelle, vedi §4) |
| **Dinamica** | il contatore adattivo `suppress_difficulty` |

## 2. Il modello adattivo (opzione Dinamica)

È un **contatore a gradini** aggiornato **dopo ogni partita** in `s_end_match`. Non guarda statistiche, forza delle squadre o
andamento della partita: solo il risultato e lo scarto.

- **Valore iniziale**: 10, cioè il più facile possibile (carriera nuova, `s_startup_set_master_variables`). [certo]
- **Sconfitta**: +1 (più facile). [certo]
- **Pareggio**: nessun cambiamento. [certo]
- **Vittoria**: −1 (più difficile). [certo]
- **Vittoria con più di 14 punti di scarto** (il tuo punteggio supera quello avversario + 14): un altro −1, quindi −2 in totale. [certo]
- **Limiti**: il valore viene tenuto fra **−1 e 10** finché non hai vinto almeno un Retro Bowl (obiettivo `ACH_WIN_RETROBOWL1`);
  da lì in poi fra **−5 e 10**, cioè può arrivare al livello di «Difficile». In modalità College la soglia usa altri obiettivi
  (`ACH_WIN_MAJOR_SUB` / `ACH_WIN_MINOR_SUB`). [certo]
- **Livello mostrato a schermo**: 16 − (5 + valore) = **11 − valore**. Si parte dal livello 1 (valore 10); senza Retro Bowl vinti
  il massimo è 12 (valore −1), dopo si arriva a 16 (valore −5). [certo]
- Il contatore si aggiorna a ogni partita **qualunque sia l'opzione scelta**, ma viene usato solo con «Dinamica». Nel tratto
  di `s_end_match` che lo modifica non c'è un controllo dell'opzione. [probabile]

Conseguenza pratica: il sistema cerca il punto in cui vinci e perdi più o meno con la stessa frequenza. Le vittorie larghe lo
spingono su più in fretta. Non c'è nessun «elastico» durante la partita: lo stato della partita in corso non cambia `difficulty`.

## 3. Cosa cambia in partita `difficulty`

Molte formule usano la forma normalizzata **t = (difficulty + 5) / 15** (−5 → 0, 10 → 1).

| Dove | Effetto | Affidabilità |
|---|---|---|
| Presa dei tuoi ricevitori (`s_check_ball_collision`) | Distanza massima a cui il ricevitore afferra il pallone: 20 × lerp(0,75 → 1,0; t), cioè da 15 a 20. Con Difficile/Estrema al posto di t si usa la bravura del giocatore (skill / 11). | certo |
| Intercetti dei difensori avversari (stessa funzione) | Distanza di intercetto: 20 × lerp(0,9 → 0,5; t), cioè da 18 a 10 (più facile = difensori meno pericolosi). Con Difficile/Estrema: lerp(0,95 → 0,8; t), cioè da 19 a 16. | certo |
| Dado della presa (`s_set_anim`) | Presa finale = bravura del ricevitore (+ squadra) **+ 2 × difficulty**, limitata a 1–100, poi tiro di dado. Difficile −10, Media +4, Facile +14, Dinamica fino a +20. | certo (formula); probabile (chi riceve il bonus) |
| Calci (`s_get_kick_direction`) | Bonus di precisione = (difficulty + 5) / 5 + tratti del calciatore, limitato a 0–3; riduce l'oscillazione del calcio, che resta fra 3 e 9. | certo |
| Vento (`obj_weather`) | difficulty < 1: vento forte (casuale fino a 9). difficulty > 5: vento debole (0–5). In mezzo: vento normale. | certo |
| Portatori di palla (`s_set_skills_and_skin_new`) | Resistenza ai placcaggi (`my_tackle_limit`) proporzionale a (20 + difficulty), quindi da 15 a 30 per un fattore. difficulty < 2: un «braccio teso» e un salto in meno; difficulty < 5: altre riduzioni casuali di 0 o 1. | probabile |
| Lancio (`s_throw_ball`) | difficulty < 0: al momento del lancio i giocatori del tuo attacco con ruolo 2 perdono braccio teso e salto. | certo (condizione); probabile (ruolo) |
| Movimento dei tuoi giocatori (`s_obj_player_step2`) | difficulty > 5: comportamento in più per i giocatori d'attacco (percorsi, placcaggi, «trucking»). | parziale |
| IA difensiva (`s_aim_AI_defense`) | Con k = clamp(difficulty, 1, 10) / 10 regola due parametri dell'inseguimento: lerp(10 → 40; k) e lerp(0,25 → 0,5; k). Sotto 1 tutti i valori contano come 1. | parziale |
| Possessi simulati dell'avversario (`s_update_commentary`) | Usa attacco e difesa delle due squadre più un bonus round(clamp(difficulty, 0, 10) × 0,3), cioè 0–3. Con Estrema la forza avversaria vale 10. | parziale |
| `s_set_up_play` | Il valore +5 finisce solo in un messaggio di debug: nessun effetto sul gioco. | certo |

## 4. Effetti legati solo all'opzione (`op_difficulty`)

- **Estrema**: attacco e difesa di ogni squadra del computer valgono 10, cioè 5 stelle (`s_get_team_offense` / `_defense`),
  anche nelle simulazioni. Ha anche un comportamento dedicato nei tuffi (`s_check_dive`). [certo]
- **Difficile ed Estrema** (opzione ≥ 3):
  - la presa usa la bravura del giocatore e l'intercetto è più ampio (vedi §3) [certo];
  - spariscono alcune protezioni sugli infortuni legate alla struttura di riabilitazione e alla durata (`s_check_for_injury`) [probabile].
- **Inizio stagione** (`s_refactor_team_strengths`, chiamata solo da `s_start_new_season`): le forze delle squadre si rimescolano
  (con parti casuali) solo se l'opzione è Difficile/Estrema **oppure** se il contatore adattivo è sotto 3. Altrimenti il
  rimescolamento non avviene. [probabile]
- Fuori dalla modalità College la «reputazione» delle squadre vale 0: non entra nella difficoltà del Retro Bowl normale. [certo]

## 5. Che cosa NON fa

- Non cambia le stelle degli avversari in base al tuo andamento: le stelle cambiano solo con l'opzione Estrema o con il
  rimescolamento di inizio stagione.
- Non adatta la difficoltà durante la partita.
- Non usa le tue statistiche (passaggi riusciti, yard, intercetti subiti): solo vittoria, pareggio, sconfitta e scarto oltre 14 punti.

## 6. Come è stata fatta l'analisi

Il gioco è compilato in codice nativo: le regole sono state ricostruite leggendo il programma con strumenti di analisi
(decompilazione dove possibile, lettura del codice macchina altrove), orientandosi con i nomi di funzioni e variabili rimasti
nel file. I nomi tra apici inversi sono quelli del gioco e servono solo a ritrovare la regola.

## 7. Che cosa abbiamo preso e che cosa no

- **Preso**: l'idea del contatore che si muove dopo ogni partita in base a risultato e scarto, fisso durante la partita, con il livello visibile.
- **Diverso da noi**: partiamo da Media e non dal livello più facile; possiamo andare oltre Estrema (fino a +5) invece di fermarci a Difficile;
  scendiamo anche con le sconfitte larghe; ogni livello ha 3 tacche; le leve sono quelle di Pixel Ultimate (IA, bonus statistiche, stacco, partite simulate).
