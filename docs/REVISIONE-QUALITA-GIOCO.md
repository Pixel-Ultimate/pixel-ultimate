# Revisione della qualità del gioco (dicembre 2026)

Fase di perfezionamento, ottimizzazione e consolidamento: un solo ramo (`claude/qualita-gioco-1797900000`), nessuna modifica a grafica, regole, economia, difficoltà o statistiche,
nessun intervento sulle aree escluse (Firebase, privacy, account, firma, store: vedi «Interventi rinviati»). Il documento si aggiorna a ogni passo, per riprendere il lavoro se la sessione si interrompe.

**Stato dell'avanzamento** (aggiornato a ogni commit)

| Fase | Contenuto | Stato |
|---|---|---|
| F1 | Baseline: test completo, misure, schermate di riferimento | test completo di `main` (807a209): 3515 controlli su 3515, nessun file saltato; memoria misurata (F3); schermate prima/dopo di Riconoscimenti USA e Home Carriera acquisite |
| P1-P4 | Quattro segnalazioni dell'utente (sotto) | P1, P2, P3 corretti; P4 non riprodotto (indurimento + prova) |
| F2 | Bug, stabilità, input, salvataggi | prova di uscita/ripresa fatta; diagnosi partite con invarianti, salvataggi su copie: da fare |
| F3 | Caricamenti, fluidità, memoria | memoria: 105 cambi di schermata e 10 partite senza crescita; caricamenti e allocazioni per fotogramma: da fare |
| F4 | Tocco, impaginazione, accessibilità, lingue | test del tocco vero fatto; 12 risoluzioni, contrasto, lingue: da fare |
| F5 | Gameplay, IA, bilanciamento (solo proposte) | simulazioni dei quattro livelli fatte (1200 partite), nessuna proposta di cambio |
| F6 | Carriera e Ultimate Team locale | 12 stagioni di seguito senza errori (Dinamica ed Estrema); Ultimate Team: da fare |
| F7 | Strumenti e CI | anteprima UT corretta; esito dei test separato in test, chiusura, risorse (modalità rigorosa); benchmark con mediana e p95: non fatto |
| F8 | Collaudo completo | `npm run test:completo` sul ramo: **3635 controlli su 3635** (main: 3515; +120 nuovi), nessun file saltato, controlli statici, parità e PWA superati; Godot segnala a chiusura «1 resources still in use» (difetto noto 4.7.2, la corsa è verde); esportazioni Android/iOS e prove su dispositivo: non eseguite |

Classificazioni usate: GIÀ RISOLTO · VERIFICATO E FUNZIONANTE · CORRETTO E VERIFICATO · MIGLIORATO E VERIFICATO · NON RIPRODOTTO · DA VERIFICARE SU DISPOSITIVO · RICHIEDE DECISIONE DI GAME DESIGN · RINVIATO ALLA FASE FIREBASE E PRIVACY.

## Le quattro segnalazioni

### P1 · Riconoscimenti dei campionati USA con i premi EUCF — CORRETTO E VERIFICATO
- **Problema**: nella scheda dei Riconoscimenti di USA, USA Women, USA Mixed e Italia Mixed compariva il podio dell'EUCF, una coppa che questi campionati non giocano. Gravità media (informazione sbagliata).
- **Causa**: `app/schermate/riconoscimenti.gd` aggiungeva il blocco «EUCF» a ogni campionato.
- **Modifica**: `Riconoscimenti.ha_eucf(lk)` (`dominio/riconoscimenti/riconoscimenti.gd`) risponde con la tabella dei paesi di `dati/json/europa.json`, la stessa che decide chi gioca l'EUCF; il blocco e la frase che lo cita compaiono solo se vale. La PWA resta com'era (modalità parità).
- **Prove**: `test_badge_leghe_app` (coincidenza con `eu > 0` dei formati), `test_riconoscimenti_app` (ogni linguetta: il podio EUCF c'è se e solo se `ha_eucf`). 118 e 57 controlli superati.
- **Rischi**: nessuno sui salvataggi (i premi EUCF già assegnati restano nel registro, solo non si mostrano dove la coppa non esiste).

### P2 · Forza diversa tra scelta della squadra e Carriera — CORRETTO E VERIFICATO (visualizzazione)
- **Misura** (tutti i club di tutte le leghe, stessa funzione di forza): la **tua squadra** parte con lo **stesso numero** in tutte le leghe (0 differenze). Gli **altri club** differiscono di poco, al massimo circa 1 punto (Italia: 13 club su 45 diversi, scarto medio 0,24, massimo 1,10; USA 13 su 47, massimo 0,68; Francia 1 su 35, massimo 0,14): la rosa dell'anteprima (9 giocatori, seme «preview») e quella dell'avversario in Carriera (7 giocatori, seme della carriera) sono generate in modo diverso.
- **La differenza grande** vista dall'utente era un'altra: nella schermata principale della Carriera il numero «loro» sommava alla forza della rosa il **bonus della difficoltà** (+2 Medio, +4 Difficile, +6 Estrema; `Punto.DIFF_PLUS`), che la scelta della squadra non può conoscere perché la difficoltà si sceglie dopo.
- **Modifica** (solo testo mostrato, `app/schermate/riquadri_casa.gd`): ora si legge «Forza tu 88 · 71 +4 loro»; il numero «loro» è quello della rosa (come nella scelta), il bonus è a parte, in arancione. La forza usata in partita non cambia.
- **Non cambiato di proposito**: il seme delle rose avversarie e la loro composizione (cambiarli sposterebbe le estrazioni e la parità). Se si volesse anche ±1 zero, serve una decisione di game design (mostrare nella scelta la rosa generata con il seme della carriera).
- **Prove**: `tests/unita/test_forza_mostrata.gd` (14 controlli: la tua squadra coincide in IT, FR, BE, US; avversari entro 2 punti; il bonus mostrato a parte a tutti e quattro i livelli) e anteprima della Home (844×390).

### P3 · La visuale «trema e scatta» — CORRETTO E VERIFICATO (misura su simulazione) · DA VERIFICARE SU DISPOSITIVO
- **Causa**: il motore va a passi fissi di 1/60 s; un fotogramma vero non dura mai esattamente un passo (anche a 60 Hz). L'interpolazione del disegno, introdotta il 19/12, era accesa solo se `Engine.max_fps > 60` (o 0): a 60 e a 30 FPS, e ogni volta che «Auto» scendeva a 60, il numero di passi per fotogramma oscillava fra 0, 1 e 2 e chi correva si fermava o saltava di due passi.
- **Misura** (`corsa a 6 m/s, 60 s di fotogrammi con scarto casuale`):

| Frequenza | Scarto del fotogramma | Fotogrammi con spostamento sbagliato (oltre il 25%) senza interpolazione | con interpolazione | Scarto massimo con interpolazione |
|---|---|---|---|---|
| 60 Hz | ±0,3 ms | 25 su 3597 | 0 | 2% |
| 60 Hz | ±1 ms | 84 su 3597 | 0 | 6% |
| 60 Hz | ±2 ms | 201 su 3597 | 0 | 12% |
| 30 Hz | ±1 ms | 42 su 1797 | 0 | 3% |

  Costo: `MovimentoVisivo.acquisisci` 5,6 µs per passo (14 giocatori, Linux), cioè meno dell'1‰ di un fotogramma a 60 Hz.
- **Modifica**: `partita.gd` imposta `prima_del_passo` una volta all'avvio e interpola sempre; il disegno cambia, la simulazione no (stessi passi, stesse estrazioni).
- **Prove**: `test_fluidita::test_movimento_regolare_con_fotogrammi_irregolari` (30, 60, 90, 120 Hz con scarti di 0,5, 1 e 2 ms, scarto massimo e prova che senza interpolazione il motore sbaglia davvero i passi), `test_pannelli_partita::test_la_visuale_si_interpola_a_ogni_frequenza`.
- **Da verificare su telefono**: la sensazione reale su schermi 60/90/120 Hz. Osservazione, non modificata: il limitatore di «Auto» (`prestazioni_mobile.gd`) scende a 30 FPS dopo tre campioni lenti consecutivi (circa 9 s sotto l'83% del limite) e il campione `Engine.get_frames_per_second()` conta anche momenti pesanti come i replay; se sul telefono si vedesse un calo improvviso, è il primo posto dove guardare.
- **Rischi**: l'oggetto disegnato ritarda al massimo di un passo (16,7 ms) rispetto alla simulazione, già così sopra i 60 FPS.

### P4 · «Riprendi» e la partita resta ferma — NON RIPRODOTTO · indurimento fatto · DA VERIFICARE SU DISPOSITIVO
- **Che cosa ho provato**: `tests/integrazione/test_pausa_ripresa.gd` gioca la partita vera (scena completa, fotogrammi veri), esce dall'app (`FOCUS_OUT` e `PAUSED`) in istanti casuali (12 semi × 6 uscite per variante), aspetta 1-120 fotogrammi, tocca «Riprendi» e controlla che la partita muova i giocatori entro 15 s di gioco, con pausa e pannelli chiusi. Varianti: partita veloce; con tocchi, trascinamenti e dito ancora sullo schermo; Carriera (salvataggio automatico della sospensione, schemi); torneo (difesa manuale); durante l'invasione di campo (scena interrotta 6 volte). Tutte superate.
- **Trovato e corretto**: all'uscita non si dimenticava il dito sul pulsante «cambia difensore» (`_dito_cambio`, `_pressione_dif` nell'HUD): riprendendo, il tempo trascorso valeva come pressione lunga (cambio difensore non voluto) e un nuovo tocco sul pulsante veniva ignorato. Ora `PartitaApp._azzera_gesti()` azzera anche questi (`HudPartita.azzera_dita`), prova in `test_pannelli_partita`.
- **Non coperto dalle prove automatiche**: eventi veri del sistema operativo (rientro con superficie ricreata, ritorno dopo molto tempo, notifiche, tocchi persi), `Primi passi` e suggerimenti attivi durante l'uscita, partite online. Servono i dettagli di chi l'ha visto (che schermata, se in Carriera o Partita veloce, quanto tempo fuori) o un dispositivo: se capita ancora, un `adb logcat` o una registrazione dello schermo dicono subito se la partita è ferma (campo fermo) o solo il disegno.

## Altri interventi

- **Strumenti** (F7): `tools/grafica/anteprima-ut.gd` ora accetta le regole del nome («Accetto») e arriva in fondo (12 immagini, prima si fermava con un errore su `fresh`); `tools/esito-godot.js` separa test, chiusura, risorse residue ed errori e ha la modalità rigorosa (`node tools/test.js --rigoroso`, o `PIXEL_ESITO_RIGOROSO=1`): con Godot 4.7.2 la chiusura cade quasi sempre per un difetto noto del motore, quindi non è la predefinita e non si attiva in CI finché il difetto non c'è più; `--file=` in `tests/esegui.gd` per lanciare solo alcuni file di test.
- **Nomi coerenti**: gli strumenti di bilanciamento e `docs/TEST-E-REGRESSIONI.md` dicevano «Normale»; nel gioco il livello si chiama «Medio». Allineati.

## F3 · Memoria — VERIFICATO E FUNZIONANTE (Linux, senza grafica)
`tools/grafica/misura-memoria.gd --dieci-partite` sul ramo (con l'interpolazione sempre accesa): 105 cambi di schermata (7 schermate × 15 giri) e poi 10 partite.
- Memoria degli oggetti dopo i cambi di schermata: 146,2 → 146,3 → 146,6 → 148,0 MB (7, 35, 70, 105 cambi); oggetti 2772 → 2778; nodi sempre 250. Il salto di RSS fra 70 e 105 cambi (394 → 430 MB) avviene una volta sola e poi resta piatto.
- Dopo ogni partita si torna sempre agli stessi numeri: 143,6 MB di oggetti, 35 nodi, 2267 oggetti, 367 risorse (identici dopo la 1ª e dopo la 10ª): nessuna partita lascia qualcosa in memoria (contratto C4).
- Durante la partita: 98-103 nodi, 2882-2920 oggetti, 146-147 MB; RSS piatto a 431 MB dalla seconda partita.
Non misurato: memoria video e texture (la macchina non ha GPU), Carriera e Ultimate Team in cicli, telefono vero (**DA VERIFICARE SU DISPOSITIVO**).

## F4 · Il tocco vero attraverso la finestra — VERIFICATO E FUNZIONANTE
Il test delle aree di tocco (`test_aree_tocco`) chiama `_has_point` a mano e non vede come Godot sceglie fra controlli sovrapposti. Nuovo `tests/integrazione/test_tocco_vero.gd`: su Menu principale, Partita veloce, Impostazioni e Torneo, a 844×390, 667×375 e 1194×834, spinge un vero movimento del mouse in una finestra virtuale e guarda quale controllo lo riceve:
1. ogni punto dentro il disegno di un pulsante (centro e quattro angoli interni) raggiunge quel pulsante;
2. su una griglia di punti ogni 6 unità, un pulsante preso per la sua area allargata non toglie mai il punto a un altro pulsante che lo contiene.
36 controlli superati. Per sapere che la prova vede il difetto si è tolta a mano la regola «non rubare il tocco ai vicini»: i controlli superati scendono da 36 a 14 (poi ripristinata). La parte di pulsante fuori schermo o sotto il bordo di un'area scorrevole non si conta (si scorre). Non coperto: le altre schermate (Carriera, Ultimate Team), il tocco con più dita, la partita.

## F5 · Bilanciamento — VERIFICATO E FUNZIONANTE · nessun cambio, nessuna proposta
Aggiunti i livelli Facile e Difficile alla tabella di `docs/TEST-E-REGRESSIONI.md` (100 partite per scenario, semi ripetibili): con forze uguali (62 contro 62) il lato 0 vince il 50% a Facile, 21% a Medio, 8% a Difficile, 5% a Estrema; con rivale 74 non vince mai a nessun livello. La curva è regolare e nessuna partita si blocca. Il lato 0 è un'IA di base, non una persona: il bilanciamento vero richiede partite di tester. Il nome del livello negli strumenti era «Normale», nel gioco è «Medio»: allineato.

## F6 · Carriera lunga — VERIFICATO E FUNZIONANTE
Nuovo `tools/diagnostica/carriera-lunga.gd` (solo misura): gioca N stagioni di fila «simulate» con EUCF, mercato e offerte, controlla a ogni stagione che si chiuda, che la nuova parta, rosa tra 7 e 40, età plausibili, valori finiti e che il salvataggio ricodificato e riaperto sia uguale. 12 stagioni di fila con Mooncatchers in Dinamica ed Estrema (seme 401): 0 errori. Osservazioni, non errori:
- la rosa passa da 27 a 19 e poi resta a 14 giocatori perché la carriera simulata non rinnova né compra nessuno; la forza scende da 89 a circa 71 in dodici stagioni (circa −1,5 a stagione): è l'effetto dell'età senza un allenatore che gestisca la squadra, non un difetto;
- il salvataggio passa da 391 KB (stagione 1) a 912 KB (stagione 12), crescita che rallenta (da +70 a +15 KB a stagione): nessuna crescita fuori controllo;
- una stagione simulata dura 1,1-2,5 s su questa macchina.
Non coperto: la differenza fra partita giocata e simulata, gli altri campionati nello stesso strumento (si cambia con `--club=`), Ultimate Team locale (pacchetti, acquisti).

## Consegna per gli store (richiesta del 20/12/2026, area privacy aperta su richiesta esplicita)
Confronto del documento «Consegna per gli store» con il gioco: quasi tutto c'era già (pagine del sito raggiungibili senza accesso, nome in classifica e segnalazione, statistiche spente in partenza con revoca che riparte alla riapertura, eliminazione con due conferme, solo HTTPS, Android senza AD_ID).
Fatto su richiesta: dati raccolti nel manifesto iOS (`export_presets.cfg`, tabella in `docs/PRIVACY-E-DATI.md`), pagine del sito in italiano per chi gioca in italiano (`Legale.nella_lingua`), pulsante «Assistenza sul sito» in «Privacy e regole». CORRETTO E VERIFICATO con `test_legale` (manifesto, lingue, pulsanti) e `test_impaginazione`; il manifesto esportato va controllato su Mac (riepilogo di `ios.yml`).

## Correzione dopo la prima verifica su GitHub (PR #305)
`test_tocco_vero` passava qui e falliva su GitHub: al primo avvio (cartella dei dati vuota, come sulla macchina di GitHub) il titolo mostra la scelta della lingua, e il test provava anche i pulsanti coperti dal velo. Ora il test fissa le impostazioni (su un file di prova) e prova due casi: il titolo libero e la scelta della lingua, contando solo i pulsanti della finestra. Riprodotto con una cartella dei dati vuota: prima 31 controlli superati su 36, dopo 79 su 79 (insieme a `test_avvio`), uguale con le impostazioni di questa macchina.

## Interventi rinviati alla fase Firebase e Privacy

Nessuno finora. (Le prove di Ultimate Team online usano solo il database simulato dei test.)
