# Proposta: difficoltà dinamica in Carriera

Stato: **approvata e implementata (14/12/2026)**. Le note per chi sviluppa sono in `docs/DIFFERENZE-NOTE.md` («Difficoltà Dinamica in Carriera») e `docs/CONTRATTI.md`; i valori oltre Estrema sono da tarare giocando. È una decisione che tocca più sistemi (motore, carriera, salvataggi, riconoscimenti, interfaccia):
per `CLAUDE.md` va rivista prima di cominciare. Riguarda solo **Godot**; la PWA è congelata e non cambia.

## In breve

Una quinta difficoltà della Carriera, **Dinamica**, accanto a Facile, Media, Difficile ed Estrema.
- Parte da Media.
- Sale quando vinci e scende quando perdi: può scendere fino a Facile.
- Può andare **oltre Estrema, fino a Estrema +5**, così una squadra diventata fortissima trova sempre avversari all'altezza.
- Il livello raggiunto si vede sempre.

L'idea viene dal modello adattivo di Retro Bowl (studio in `docs/STUDIO-DIFFICOLTA-RETRO-BOWL.md`): un contatore che si muove di poco dopo ogni partita.
Numeri, soglie e leve sono nostri e si tarano provando.

### Decisioni prese (14/12/2026)

| Domanda | Scelta |
|---|---|
| Da dove parte | **Media**; può scendere fino a Facile e salire fino a Estrema +5 |
| Quanto si muove | +1 vittoria, **+2 vittoria con almeno metà delle mete di scarto**, −1 sconfitta, −2 sconfitta con lo stesso scarto, 0 pareggio |
| Passi | **3 tacche** per ogni livello |
| Partite simulate | **contano** come quelle giocate, sia per il contatore sia per la forza avversaria |
| Riconoscimenti | **per ora nessuno** in Dinamica |
| Livello visibile | sì, in casa e a fine partita quando cambia |

## 1. Il contatore

- **Dove**: campo facoltativo della carriera `dynP`, intero da **0 a 24**.
- **Livello**: `L = dynP / 3`, da 0.0 a 8.0.
  - **Livelli interi**: 0 Facile, 1 Media, 2 Difficile, 3 Estrema, da 4 a 8 Estrema +1 … +5.
  - **Ogni livello ha 3 tacche**: la difficoltà sale e scende un po' alla volta, senza salti.

| Risultato (partita giocata o simulata) | Effetto su `dynP` |
|---|---|
| Vittoria | +1 |
| Vittoria con scarto ampio: almeno **metà dei punti della durata**, arrotondata per eccesso (`ceil(durata / 2)`: 4 su 7, 6 su 11, 8 su 15; con le durate 5/7/9 oggi in `main`, 3, 4 e 5) | +2 |
| Pareggio | 0 |
| Sconfitta | −1 |
| Sconfitta con scarto ampio (stessa soglia) | −2 |

- **Limiti**: `dynP` resta sempre fra 0 (Facile) e 24 (Estrema +5).
- **Velocità**:
  - da Media a Estrema servono 6 vittorie nette (di meno con vittorie larghe);
  - da Media al tetto ne servono 21, cioè un paio di stagioni dominate;
  - da Media a Facile bastano 3 sconfitte nette.
- **Durata delle partite**: la soglia dello scarto si calcola dalla durata della carriera (`Forza.car_len(sv)`), non da numeri scritti a mano, così vale con qualunque durata. Nota: la PWA usa 7/11/15, mentre in Godot la pull request #256 (13/12/2026) ha portato le durate a 5/7/9 (`motore/sistemi/durata.gd`); se si torna a 7/11/15 la regola non cambia.
- **Quando si aggiorna**: alla fine di ogni partita della carriera, giocata o simulata, playoff compresi.
- **Durante la partita il livello non cambia.** Resta fisso dal fischio d'inizio, anche se la partita viene sospesa e poi ripresa.
- **Inizio**:
  - una carriera nuova in Dinamica parte da **Media** (`dynP` 3);
  - chi passa a Dinamica da una difficoltà fissa riparte dal livello che aveva (Facile → 0, Media → 3, Difficile → 6, Estrema → 9);
  - chi torna a una difficoltà fissa conserva `dynP`, che riprende da lì se si torna a Dinamica.

## 2. Che cosa cambia con il livello

**Regola generale.** Con un livello intero da 0 a 3 ogni valore è **esattamente** quello della difficoltà fissa corrispondente: Facile in Dinamica è identica a Facile.
Fra due livelli i valori si interpolano. Oltre Estrema crescono solo le leve elencate qui sotto, verso un tetto. Tutte le altre restano ferme al valore di Estrema.

### In partita (motore)

| Leva | Oggi | Fra Facile ed Estrema | Oltre Estrema (fino a +5) |
|---|---|---|---|
| Bonus statistiche avversari (`DIFF_PLUS`) | 0 / 2 / 4 / 6 | interpolato | 6 + 1.2 per livello → **12** a +5. Ogni statistica resta comunque al massimo 99 (`opp_boost`) |
| Comportamento dell'IA (`DIFF_AI`, 12 parametri) | 4 righe fisse | interpolato fra le righe | interpolato fra la riga di Estrema e una **riga tetto** nuova (`DIFF_AI_OLTRE`), noise 0.6, wander 0.5, react 0.6, smart 1.7, poach 1.5, mark 0.5, hb 1.3, sprint 0.16. `think`, `pat`, `adapt`, `sw` restano come Estrema |
| Barra di stacco e tuffo (`CINE_DK`) | 1.0 / 0.85 / 0.72 / 0.6 | interpolato | scende fino a **0.5** a +5 |
| Rischio nei possessi rapidi (±0.008 × livello) | lineare | lineare | si ferma a livello 4 (non oltre ±0.032) |
| Superpoteri dell'IA (`k1 = (0.6 + 0.25·lv)·dt`) | lineare | — | non toccati: in Carriera non ci sono superpoteri |
| Velocità del pull (`PM_SPD`) | tabella | interpolato | ferma a Estrema |
| Morale in partita (`PIU`/`MENO`) | tabelle | interpolato | fermo a Estrema |

**Una sola regola per tutte le leve.** Oltre Estrema l'avversario diventa più forte e gioca meglio, ma i tuoi comandi non diventano più scomodi, a parte la barra di stacco. Il gioco resta giusto, non frustrante.

### In carriera (fuori dal campo)

| Leva | Oggi (indice `ai`) | In Dinamica |
|---|---|---|
| Ritmo degli allenamenti (`n`), affiatamento (`CHEM_GUADAGNO`/`CHEM_PERDITA`), salita dei litigi | gradino 0–3 | gradino intero `min(3, floor(L))`; oltre Estrema resta come Estrema |
| Partite simulate (`SIM_DIFF`: 0 / −1.5 / −2.7 / −3.9, bonus statistiche) e previsione del bilancio | gradino 0–3 | interpolato fino a Estrema; **come le fisse fino a Estrema; oltre, lo svantaggio scende da 9.9 a 7.4 e i punti di forza contano meno (pendenza 0.72)**: a Estrema +5 con +8 di forza si vince il 56%, con +10 il 74%, con +15 il 97% |
| Potenza avversaria mostrata | `plus` | stesso `plus` della partita |

Oltre Estrema cresce la forza degli avversari, non la severità della gestione: allenamenti, affiatamento e litigi restano quelli di Estrema.

## 3. Come entra nel codice

- **`Forza.car_diff(sv)`**: con `diff == "dyn"` restituisce:
  - `ai`: il gradino intero, per le tabelle a 4 righe;
  - `plus`: interpolato o esteso;
  - `n`: quello del gradino;
  - un campo nuovo **`liv`** con il livello decimale `L`.

  Con le difficoltà fisse `liv` è l'indice stesso: nulla cambia.
- **`g.lvl[1]`** resta il gradino intero, così tutti i punti del motore che lo leggono con `clampi(int(...), 0, 3)` restano invariati.
- **Nuovo campo `g.lvl_dyn`** in `StatoPartita`:
  - è il livello decimale;
  - vale −1 fuori dalla Dinamica;
  - si azzera a ogni avvio partita (`docs/CONTRATTI.md`).
- **Le leve dinamiche si calcolano una volta all'avvio partita** e si tengono in `StatoPartita`: la riga dell'IA interpolata, `CINE_DK`, `PM_SPD`, morale, fattore dei superpoteri.
  - `aik()` restituisce la riga pronta invece di `DIFF_AI[int(...)]`.
  - Niente calcoli a ogni fotogramma (regole di efficienza).
- **Una funzione sola** nel motore, `Difficolta.valore(tabella, L, tetto)`: interpola e, oltre 3, va verso il tetto. Si usa per tutte le leve, senza duplicare la formula.
- **Aggiornamento del contatore**:
  - in `PartitaCarriera.chiudi` e in `PartitaCarriera.simula`, dopo `GiroStagione.record_result`;
  - solo se la partita è stata **avviata** in Dinamica (`dati_iniziali["diff"] == "dyn"`).

## 4. Salvataggi

- Campi facoltativi: `diff = "dyn"` e `dynP` (intero). Se `dynP` manca, vale il livello della difficoltà fissa salvata (salvataggio vecchio: Facile → 0, Media → 3, …).
- **Nessuna migrazione, `SALVATAGGIO_V` invariato**, come per gli altri campi facoltativi (`docs/CONTRATTI.md`, Salvataggi). La regola si annota lì.
- `dynP` si aggiunge:
  - alle chiavi copiate nella lega incrociata (`lega_incrociata.gd`, accanto a `diff` e `diffMin`);
  - ai dati iniziali della partita (per la sospensione e la ripresa);
  - al controllo del file di backup.
- Un salvataggio vecchio si comporta esattamente come oggi.

## 5. Riconoscimenti (badge)

- **Per ora la Dinamica non dà riconoscimenti.**
- **Oggi** i badge usano la difficoltà più bassa giocata nella stagione (`diffMin`). La Dinamica entra in questa regola come «la più bassa di tutte»:
  - se nella stagione giochi anche una sola partita in Dinamica, quella stagione non dà riconoscimenti;
  - se passi a Dinamica prima della prima giornata e poi torni a una fissa, la stagione conta normalmente (come oggi, prima della prima giornata conta solo l'ultima scelta).
- In pratica: `diffMin` può valere `"dyn"`; `RiconoscimentiApp.difficolta(sv)` restituisce `""` e il riconoscimento non si assegna.
- **Avviso**: chi passa a Dinamica a stagione in corso vede, nella finestra di conferma, che in questa stagione non riceverà riconoscimenti. Lo stesso messaggio è nella spiegazione del pulsante.
- La lista `DIFFICOLTA` dei riconoscimenti non cambia. Badge per la Dinamica (anche «oltre Estrema») si potranno aggiungere dopo, a parte.

## 6. Interfaccia e testi

- **Scelta della difficoltà**:
  - quinto pulsante **Dinamica** in `carriera_allenatore` (nuova carriera) e in `opzioni_carriera` (Impostazioni › Carriera);
  - spiegazione breve: «Parte da Media e cambia dopo ogni partita: sale quando vinci, scende quando perdi. Può superare Estrema. Non dà riconoscimenti.»
- **Casa della carriera** (`carriera_home`, riquadri): «Dinamica · Difficile», con 3 tacche verso il livello successivo.
- **Fine partita**: una riga solo quando cambia il livello intero, ad esempio «Difficoltà dinamica: sali a Estrema +1» oppure «scendi a Media».
- **Nessuna schermata nuova.** Prima di pubblicare si mandano le anteprime grafiche dei pulsanti e della riga in casa.
- **Testi**:
  - tono e parole di `legacy-pwa/docs/STILE-TESTI.md`;
  - scritte nuove nei dizionari delle lingue;
  - guida, Primi passi e `docs/CHANGELOG.md` aggiornati.
  - `docs/MATRICE-PARITA-FUNZIONALE.md`: riga nuova «solo Godot».

## 7. Dove NON vale

Partita veloce, Ultimate Team (anche Real player, `UTO_DIFF` fisso), Torneo, partite online, allenamenti.

Con `RegolePwa.solo_pwa` (test di parità) la Dinamica non esiste e non cambia nulla.

## 8. Test

**Unità**
- regole del contatore (le 5 righe della tabella, soglia dello scarto calcolata da `Forza.car_len(sv)` per ogni durata ammessa, limiti 0 e 24, pareggio);
- con un livello intero da 0 a 3 ogni leva è identica alla difficoltà fissa;
- interpolazione monotona fra i livelli;
- oltre Estrema nessuna leva supera il suo tetto e nessuna statistica supera 99.

**Carriera**
- partita giocata e partita simulata aggiornano il contatore;
- la sospensione conserva il livello;
- passaggio fisso ↔ Dinamica;
- nessun riconoscimento in una stagione con una partita in Dinamica; stagione normale se la Dinamica è stata tolta prima della prima giornata;
- copia nella lega incrociata.

**Salvataggi**
- andata e ritorno con `dynP`;
- un salvataggio vecchio senza il campo.

**Parità**
- tutti i test di oggi con difficoltà fissa restano identici: stesse estrazioni casuali, stessi risultati;
- un controllo statico che le modalità escluse non leggano `dynP`.

**Taratura** (diagnostica, non test di superamento)
- simulare molte stagioni con squadre di forza diversa e guardare dove si assesta il contatore;
- obiettivo: una squadra media oscilla fra Media e Difficile, una fortissima arriva oltre Estrema.

## 9. Rischi e domande aperte

1. **Effetto elastico.** Più vinci, più è dura: chi domina può sentirsi «punito».
   - Le mitigazioni sono già nella proposta: passi piccoli, livello visibile, tetto a +5, scelta libera di tornare a una difficoltà fissa.
2. **Perdere apposta** per abbassare il livello. Costa classifica, soldi e morale: rischio basso, nessuna contromisura per ora.
3. **Partite simulate troppo dure oltre Estrema.** Superato dal ribilanciamento del 15 e 16/12/2026: tutte le simulate della Carriera usano `Forza.scarto_rapido`. A Estrema sono identiche a Estrema fissa; oltre la curva scende fino a `Forza.SIM_TETTO`. A Estrema +5, in una gara a 7 mete, si vince l'8% alla pari, il 23% con +5 di forza, il 36% con +10 e il 47% con +15. Se servono più morbide si alza quel solo numero.
4. **Velocità del contatore.** +1/+2/−1/−2, 3 tacche per livello e la soglia di metà delle mete sono decisi; si ritoccano solo se le prove di gioco lo chiedono.
5. **Parità.** È una funzione nuova, solo Godot: va in una pull request a parte. Non cambia nulla delle difficoltà fisse, e i test di parità lo verificano.

## 10. File da toccare (stima)

| Livello | File |
|---|---|
| motore | `motore/sistemi/punto.gd` (`aik`, `DIFF_AI_OLTRE`), `motore/comandi/stacco.gd`, `motore/comandi/comandi_giocatore.gd`, `motore/sistemi/superpoteri.gd`, `motore/sistemi/possesso_rapido.gd`, `motore/sistemi/morale_partita.gd`, `motore/formule/partite_simulate.gd`, `motore/partita/stato_partita.gd` (campo `lvl_dyn` e leve pronte), nuovo `motore/formule/difficolta.gd` (interpolazione) |
| dominio | `dominio/carriera/forza.gd` (`car_diff`), `dominio/carriera/partita_carriera.gd` (avvio, `chiudi`, `simula`), `dominio/carriera/bilancio.gd`, `dominio/campionati/lega_incrociata.gd` |
| app | `app/modalita/carriera.gd` (`cambia_difficolta`, `avviso_difficolta`), `app/modalita/riconoscimenti_app.gd`, `app/modalita/salvataggio_file.gd` (controllo) |
| interfaccia | `app/schermate/carriera_allenatore.gd`, `app/schermate/opzioni_carriera.gd`, `app/schermate/carriera_home.gd`, `app/schermate/riquadri_casa.gd`, fine partita |
| documenti | `docs/CONTRATTI.md`, `docs/MATRICE-PARITA-FUNZIONALE.md`, `docs/CHANGELOG.md`, guida e Primi passi, dizionari delle lingue |
| test | `tests/` unità, integrazione carriera (`test_opzioni_carriera.gd`), salvataggi |

Stima: lavoro medio, in due passi.
1. **Motore e contatore**, con i test di identità sulle difficoltà fisse.
2. **Interfaccia, testi e taratura.**
