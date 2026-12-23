# Passaggio di consegne (30/11/2026)

Documento per chi riprende il lavoro (un'altra sessione di Claude Code, un altro account o uno sviluppatore). Va letto insieme a `CLAUDE.md` e a `docs/PIANO-MIGRAZIONE-GODOT.md` (lì c'è la tabella di stato di ogni tappa).

## 1. Dove siamo

**Aggiornamento 01/12/2026:** il proprietario ha provato l'APK, ha provato le Sfide online sul database vero (funzionano) e ha chiesto di **unire in `main`**. La revisione di Opus su salvataggi, carriera e online **non è stata fatta**: si consiglia prima di distribuire l'app. Il resto di questo documento descrive la situazione al 30/11.

- Ramo di lavoro: **`claude/upbeat-allen-afuydj`** (129 commit avanti a `main`, tutto salvato e inviato su GitHub; l'ultimo commit è «Piano di migrazione: stato delle tappe M6-M12»). **Non è stato unito in `main`**: la migrazione non si unisce senza la revisione e l'autorizzazione del proprietario.
- Ultima verifica completa: `node tools/test.js --solo=godot` → **VERIFICA SUPERATA** (exit 0; circa 325 controlli nell'area `app` più tutte le aree di parità).
- Progetto: migrazione della PWA «Pixel Ultimate» (`legacy-pwa/`, congelata) a **Godot 4.7.2** (Android e iOS). Regola d'oro: **parità con la PWA** (stessi nomi, costanti, ordine dei calcoli e delle estrazioni casuali). Rispondere sempre in italiano, in modo semplice ma completo.
- Il promemoria automatico («Riprendi M8 carriera», ore 01:12 UTC) è vecchio: quel lavoro è già stato fatto e superato, non va rifatto.

## 2. Come lavorare (metodo che ha funzionato)

1. Leggere `CLAUDE.md`. Comandi principali: `node tools/test.js --solo=godot` (area Godot, **deve finire con exit 0 prima di ogni commit**), `npm run controlli`, `node tools/controlli.js`.
2. Godot: `G=/root/.cache/pixel-ultimate/4.7.2-stable/godot/Godot_v4.7.2-stable_linux.x86_64` (se manca: `node tools/godot-scarica.js`). Dopo aver aggiunto script: `$G --headless --path . --import` (genera i `.uid`). Prova veloce di un'area: `$G --headless --path . --script res://tests/esegui.gd -- --livello=completo --area=app` (aree: `app`, `carriera`, `campionati`, `motore`...).
3. **Parità**: `node tools/parita/genera-carriera.js --solo=<caso>` fa girare la PWA vera in Chromium e scrive `tests/riferimenti/carriera_<caso>.json`; i test Godot in `tests/parita/` rifanno la stessa sequenza e confrontano (`Riferimenti.carica / prima_differenza`). Ogni funzione portata ha in testa `## PWA: nomeFunzione (file.js)`.
4. Regole del codice (controllate da `tools/controlli.js`): GDScript tipizzato; nel motore/dominio niente `.sort(` (usare `Js.ordina_stabile` / `Js.ordina_v8`), niente `Time`, `randf()` globali (usare `Rng`), `Js.vero` / `Js.arrotonda` per la semantica JavaScript; `Js.stringa` serve **solo per i numeri** (con una stringa restituisce "0"); i JSON di Godot leggono i numeri come decimali (`Js.interi`).
5. Schermate: tutte provvisorie (tema semplice); azioni importanti con `conferma()` del `GuscioSchermata`; margini da `Layout`; ogni scena di `app/schermate/` entra da sola nella prova di impaginazione (5 risoluzioni, anche col notch). Prima di pubblicare una modifica grafica va inviata un'**anteprima reale** (es. `tools/grafica/anteprima-*.gd` con `xvfb-run`, poi screenshot).
6. Ogni modifica: aggiornare `docs/CHANGELOG.md` (e la matrice `docs/MATRICE-PARITA-FUNZIONALE.md`), test, poi commit con il trailer richiesto (vedi CLAUDE.md / istruzioni della sessione) e push sul ramo `claude/upbeat-allen-afuydj`. Niente segreti nel repository (è pubblico).
7. Test «online»: **mai contro il database vero**. Si usa `tests/db_finto.gd` (database Firebase finto in memoria) e `tests/imp_finta.gd`. `tests/esegui.gd` imposta `ReteApp.collegata = true`, così nemmeno aprendo il titolo si installa il collegamento vero; fare lo stesso negli strumenti di anteprima che aprono il titolo.

## 3. Cosa è fatto (per tappa)

| Tappa | Stato |
|---|---|
| M2–M5 | Scheletro, nucleo (`Rng`, `Js`, `MathJs`), formule, motore della partita identico alla PWA, grafica e audio della partita (Galaxy A7: C3 chiusa) |
| M6 (Interfaccia) | **Parziale**: titolo, impostazioni (musica, effetti, scene, meteo, difesa, statistiche anonime), `Layout` con margini sicuri e test di impaginazione, ritratti dei giocatori (841 veri + volto generato, 150 volti identici pixel per pixel, `grafica/ritratti/ritratti.gd`) |
| M7 | Torneo personalizzato e campo di allenamento |
| M8 (Carriera Italia) | Dominio completo e identico alla PWA (calendario, rosa, economia, mercato, vita dei giocatori, premi, traguardi, stagione, salvataggi nativi con slot). Schermate: slot, scelta squadra, **allenatore + difficoltà**, **subentro**, schermata principale con **scheda di fine stagione**, Rosa, Allenamenti, Mercato, **Club a 4 schede** (Società, Strutture, Staff, Bacheca con trofei/albo/stagioni/traguardi/record/Hall of Fame), Posta, Campionato, **sospendi e riprendi la partita** (`dominio/carriera/sospensione.gd`) |
| M9 (Campionati) | USA e USA Women, leghe europee e Women, EUCF, lega incrociata e offerte, scelta del campionato: identici alla PWA su decine di carriere intere |
| M10 (UT e online) | Ultimate Team completo (pacchetti, 2979 carte vere, torneo, negozio, equipaggiamento col manichino, eroi), Real player e Superpoteri online (`servizi/online/`: `Firebase`, `UtOnline`, `UtAmministrazione`, `Trasporto*`), classifica Elo con stagioni mensili e badge, coda senza rete, statistiche anonime (`servizi/statistiche/`), amministratore, schermate `ut_*` |

## 4. Cosa manca (in ordine di priorità suggerito)

**A. Carriera / interfaccia (M8–M6)**
1. ~~Primi passi / Tutorial / Guida~~ **fatto il 30/11/2026** (`app/modalita/primi_passi.gd`, `app/schermate/tutorial`, `guida`; testi in `dati/json/manuale.json`; prova `tests/integrazione/test_primi_passi.gd`). Fatti anche gli indicatori delle serie in campo (`grafica/omini/serie_a_terra.gd`, `test_serie`), le tre figure e il tasto «?» delle schermate di carriera. Restano: la revisione dei testi pensati per il web (`docs/DIFFERENZE-NOTE.md`) e la prova su telefono.
2. ~~Conferenza stampa e consigli a fumetto~~ **fatto il 30/11/2026** (`dominio/carriera/conferenza_stampa.gd`, `consigli.gd`, `app/schermate/guscio_carriera.gd`). Fatte il 30/11/2026 anche la linea delle giornate e «Questa settimana» (`dominio/carriera/cruscotto.gd`, `test_cruscotto`).
3. ~~Festa del titolo / «alza la coppa»~~ **fatta il 30/11/2026** (`grafica/festa/`, `interfaccia/festa/schermata_coppa.gd`, `app/modalita/festa_titolo.gd`; prove `test_coppa` e `test_festa`). Restano la divisa Oro Nero (con i premi, punto 4) e la prova d'ascolto su telefono. «Riduci animazioni» e la scossa dello schermo sono fatte (`servizi/accessibilita/animazioni.gd`, `grafica/camera/scossa.gd`): su Android da provare, su iOS manca un componente nativo.
4. ~~Riconoscimenti (badge)~~ **fatti il 30/11/2026** (`34-riconoscimenti.js`). Premi Oro Nero e Sostenitore fatti (`35-premi.js`: `dominio/riconoscimenti/premi.gd`, divisa, assegnazione dall'amministratore); e **Stadio d'Oro** (`grafica/scenario/stadio_oro.gd`, `test_stadio_oro`).
5. ~~Elimina carriera, esonero, Conference USA, Play-in, Nationals, ranking, albo, EUCF~~ **fatti il 30/11/2026** (`app/schermate/viste_torneo.gd`, prova `test_viste_torneo`). Fatti anche calendario, statistiche, playoff italiani e viste delle leghe europee (`app/schermate/viste_lega.gd`). Fatte anche la linea delle giornate e «Questa settimana» (`dominio/carriera/cruscotto.gd`). Fatti anche i conti del club (saldo e barre, spiegazioni, conferme di strutture e assunzioni, rescissione: `app/schermate/carriera_club.gd`).
6. ~~Lingue~~ **fatte il 30/11/2026** (en, fr, de: `nucleo/traduttore.gd`, `servizi/lingua/`; prove `test_lingue` e impaginazione). Il 22/12/2026 si sono aggiunti lo **spagnolo** e la rilettura di tutte le traduzioni. Ogni scritta nuova dell'app va aggiunta a `dati/lingue/app.json` con le quattro traduzioni (en, fr, de, es) (si trovano con `tools/lingua/mancanti.gd`; per le righe troppo larghe `tools/lingua/larghezze.gd`). Fatti il 30/11/2026 anche i testi al femminile (`nucleo/femminile.gd`, `ContestoTesti`) e la moneta (`assets/fonti/moneta.ttf`, `tools/grafica/genera-moneta.py`; `test_testi_donne`). Restano la decisione su `Testi.prepara()` e la conferma sul difetto della PWA non riportato (`docs/DIFFERENZE-NOTE.md`).
7. Tema e componenti definitivi: **in corso (01/12/2026)**. Fatti lo stile del tema azzurro (`interfaccia/tema/tema_pixel.gd`, `stile_blocco.gd`, `sfondo_schermata.gd`) e la cornice della carriera (`app/schermate/barre_carriera.gd`); anteprima con `tools/grafica/anteprima-tema.gd`. Rosa a carte con scheda (`app/schermate/scheda_giocatore.gd`, completa, con `rapporto_giocatore.gd`). Anche il Mercato è a carte (con ordinamento e «Solo chi posso prendere», anche con rapporto dell'osservatore e confronto). La schermata iniziale è fatta (`app/main.gd`, `app/titolo/`, con il giocatore in tuffo). Le Opzioni della carriera sono la scheda «Carriera» delle Impostazioni (`opzioni_carriera.gd`, dal 07/12/2026; con il ripristino della copia precedente, esporta e importa su file e la difficoltà modificabile). La colonna a destra è fatta (impostazione «Colonna della carriera»). Stemmi dei club **messi nei menu il 30/11/2026** (`interfaccia/componenti/stemma_club.gd`, anche Partita veloce, Torneo e righe delle partite; nelle liste della Partita veloce solo sopra, per il club scelto), diagnostica rifinita. «Segnala un problema» è stata rimossa il 13/12/2026 (D-07).
8. ~~UT: catalogo carte per il telefono~~ **fatto il 30/11/2026**: si prepara a passi nel menu (`CarteUt.prepara`); da provare sul telefono.

**B. Qualità e consegna**
9. **Punti fissi di bilanciamento (P3)**: **fatto il 01/12/2026**. Economia: tre stagioni di 15 carriere identiche alla PWA, comprese due dominanti col vantaggio in campo (`tests/parita/test_carriere_lunghe.gd`, `tools/parita/genera-bilanci.js`). Crescita: dieci stagioni di 7 carriere identiche (`tests/parita/test_crescita.gd`, `tools/parita/genera-crescita.js`). Le soglie (`legacy-pwa/tools/test-bilanci.js`: E1-E5, G1-G6) risultano rispettate nella PWA e, per identità, nell'app. Sono tutti test di livello «completo»: nelle verifiche di pull request si saltano. `ContestoCarriera.vantaggio` e `.xp` servono solo a queste prove (0 e 1 nel gioco).
10. **M5.4 (pendente)**: input touch su telefono vero, prova P5 (suono, scene, esultanze), C3 su telefono recente (tetto 1%).
11. **M11**: firma Android/iOS, App Distribution, iPhone, prestazioni (servono credenziali e telefoni del proprietario). Una sola build per volta: l'utente ha solo un Galaxy A7 2018 e preferisce pochi APK.
12. **M12**: matrice tutta «Verificato», confronto finale con la PWA, documenti, PR verso `main` (**solo con autorizzazione**).
13. **Controllo di Opus dopo M8** (sintesi in `docs/CONTROLLO-M8.md`): **non è stato fatto**; non dichiarare mai di aver consultato Opus se non è avvenuto.

## 5. Da chiedere al proprietario (tutte insieme, a lavoro finito)

- ~~Autorizzazione a unire la migrazione in `main`~~: data il 01/12/2026. Resta la revisione finale.
- Distribuzione ai tester (Firebase App Distribution), build/APK, negozi.
- Real player sul database Firebase vero: provato dal proprietario il 01/12/2026. Resta la verifica delle regole del database (non modificarle senza chiedere; il database e i percorsi `ut/…`, `uh/…` sono quelli della PWA).
- Prova sul telefono di «Condividi» e del selettore file per i backup, revisione Opus del cancello M8, comportamento del difetto del blasone (annotato in `docs/DIFFERENZE-NOTE.md`).

## 6. Trappole già incontrate (per non ricaderci)

- Test che usano `change_scene_to_file` dentro l'albero dei test creano una seconda scena sopra la propria: nelle anteprime/test impostare lo stato a mano invece di premere il pulsante.
- `get_combined_minimum_size()` della radice è (0,0) se i figli sono ancorati: nel test di impaginazione si misurano i figli.
- `Pittore.shade` restituisce testo «rgb(r,g,b)»: leggerlo con `Pittore.colore`.
- I riferimenti di parità sono grandi (fino a 3–4 MB): normale. `DATI_V` è 11 (dizionari delle lingue).
- La suite completa richiede diversi minuti: lanciarla in primo piano con timeout alto o in background.
- Lanciando solo alcuni file di prova con le schermate di carriera, Godot headless può chiudersi con «corrupted size vs. prev_size» (uscita 134) **dopo** il riepilogo: succede anche senza modifiche (verificato sul commit 969a487); la verifica completa esce con 0.
- Il repository usa il **merge** (mai rebase/force-push); `gh pr` non funziona nelle sessioni cloud (usare `node tools/pr.js`, ma qui non si apre nessuna PR senza richiesta esplicita).

## 7. File utili

`CLAUDE.md`, `docs/PIANO-MIGRAZIONE-GODOT.md` (stato per tappa), `docs/MATRICE-PARITA-FUNZIONALE.md` (una riga per funzione), `docs/CHANGELOG.md`, `docs/RAPPORTO-M8.md`, `docs/RAPPORTO-M9.md`, `docs/CONTROLLO-M8.md`, `docs/DECISIONE-STATO-CARRIERA.md`, `docs/GUIDA-PORTING.md`, `docs/TEST.md`.
