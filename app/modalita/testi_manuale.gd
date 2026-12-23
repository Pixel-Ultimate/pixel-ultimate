class_name TestiManuale
extends RefCounted
## I testi per imparare il gioco (dati/json/manuale.json, esportati dalla PWA): tutorial a capitoli, passi dei Primi passi e Guida a schede.
## Qui stanno anche le lezioni gia' lette (PWA: chiave «ultimate-tutorial», sul dispositivo e non nel salvataggio: valgono per tutte le carriere)
## e la conversione del poco HTML dei testi nel BBCode di Godot. PWA: 50-schermate/20-tutorial-contenuti.js e 21-tutorial.js.

const PERCORSO: String = "user://tutorial.json"
const SALVATAGGIO_V: int = 1

static var percorso: String = PERCORSO
## Lezioni lette: {idLezione: true}.
static var lette: Dictionary = {}


## Paragrafi dell'app che non sono piu' quelli della PWA (docs/DIFFERENZE-NOTE.md): il testo vecchio e quello nuovo. Le traduzioni dei nuovi stanno in dati/lingue/app.json («ricchi»).
const PARAGRAFI_NUOVI: Dictionary = {
	"Gli <b>slot</b> sono tre carriere separate sullo stesso dispositivo: «Carriera» nel menu iniziale li mostra per primi. Gli slot occupati offrono «Continua», «Nuova carriera» ed «Elimina carriera»; quelli vuoti mostrano solo «Nuova carriera». Per sostituire o eliminare una carriera devi confermare; l’eliminazione rimuove anche la copia precedente. Esportare e importare un file vale per lo slot in cui sei.":
		"Gli <b>slot</b> sono tre carriere separate sullo stesso dispositivo: «Carriera» nel menu iniziale li mostra per primi. Gli slot occupati offrono «Continua», «Nuova carriera» ed «Elimina carriera»; quelli vuoti mostrano solo «Nuova carriera». Per sostituire o eliminare una carriera devi confermare. Esportare e importare un file vale per lo slot in cui sei.",
	"<b>T1</b>: il più efficace, ma va eseguito bene (serve Visione alta).":
		"<b>T1</b>: tra i più efficaci, ma va eseguito bene (serve Visione alta). Se uno schema segna troppo, l’avversaria cambia difesa.",
	"<i>T1</i>: schema a sequenza, il più efficace (3 handler dietro, 4 cutter davanti). Si esegue alla lettera tanto più quanto è alta la Visione.":
		"<i>T1</i>: schema a sequenza, tra i più efficaci (3 handler dietro, 4 cutter davanti). Si esegue alla lettera tanto più quanto è alta la Visione. Se segna troppo, l’avversaria cambia difesa.",
	# Le durate vere sono in Durata.METE (5, 7, 9): tests/unita/test_tutorial_durate.gd controlla che il manuale non ne citi altre.
	"Vince chi arriva per primo a 7 mete (11 o 15 nelle partite più lunghe).":
		"Vince chi arriva per primo a 7 mete (5 o 9 nelle partite più brevi o più lunghe).",
	"<b>Intervallo</b>: alla 4ª meta (6ª su 11, 8ª su 15). Chi aveva iniziato in difesa riprende in attacco.":
		"<b>Intervallo</b>: alla 4ª meta (3ª a 5, 5ª a 9). Chi aveva iniziato in difesa riprende in attacco.",
	"<b>Durata</b>: Arcade 7 mete, Competitiva 11, Lunga 15. <b>Difficoltà</b>: da Facile a Estrema.":
		"<b>Durata</b>: 5, 7 o 9 mete (di solito 7). <b>Difficoltà</b>: da Facile a Estrema.",
	"Dopo ogni meta si cambia campo e chi ha segnato tira il pull. Vince chi arriva per primo a 7 mete (11 o 15 nelle partite più lunghe).":
		"Dopo ogni meta si cambia campo e chi ha segnato tira il pull. Vince chi arriva per primo a 7 mete (5 o 9 nelle partite più brevi o più lunghe).",
	"<b>Campionato europeo (EUCF)</b>: dopo la qualificazione, devi concluderlo prima di avviare un nuovo campionato. Puoi giocare o simulare le partite.":
		"<b>Campionato europeo (EUCF)</b>. Gioca o simula le partite prima di iniziare la nuova stagione. Le fasce dipendono dalla forza delle rose al sorteggio. Se acquisti un giocatore da una rivale europea, non lo affronterai in coppa.",
	"La crescita è più rapida in Serie C e più lenta in A, e rallenta se la tua squadra domina già la serie.":
		"La crescita non dipende dalla serie ma da età, potenziale, minuti giocati e forza degli avversari: giocare contro rivali forti (di solito nelle serie alte) fa crescere di più, una riserva che gioca poco cresce poco, e rallenta se la tua squadra domina già la serie.",
	"<b>Maturità</b>: d’estate chi ha raggiunto il proprio limite può superarlo di un punto (al massimo due volte).":
		"<b>Prove di sviluppo</b>: i giocatori tra 19 e 25 anni che giocano abbastanza vengono valutati due volte a stagione. Se mostrano più margine di quanto si pensasse, il loro potenziale si apre (al massimo due volte). Il Vivaio aiuta un poco.",
	"<b>Serie di lancio</b>. Dopo 8 passaggi riusciti di fila lanci meglio. Dopo 2 errori di fila lanci peggio. Due passaggi riusciti di fila chiudono la serie negativa. Vedi una stella sotto i piedi, anche in corsa. Arancione per la serie positiva, azzurra per quella negativa.":
		"<b>Serie di lancio</b>. Dopo 8 passaggi riusciti di fila lanci meglio. Dopo 2 errori di fila lanci peggio. Per chiudere la serie negativa bastano 2 passaggi riusciti di fila; in Carriera ne servono 4 (3 con affiatamento almeno 70, 2 con almeno 85). Vedi una stella sotto i piedi, anche in corsa. Arancione per la serie positiva, azzurra per quella negativa.",
	"<b>Rosa</b> (schermata Squadra): i giocatori sono carte con ruolo (verde acqua Handler, ambra Cutter, viola Defender), Overall, umore, stelle, condizione e bollini A e D.":
		"<b>Rosa</b> (schermata Squadra): i giocatori sono carte con ruolo (verde acqua Handler, ambra Cutter, viola Defender), Overall, umore, stelle, condizione e bollini A e D. <b>Contratti</b>: ognuno dura da 1 a 4 stagioni. Nell’ultima lo rinnovi dalla scheda del giocatore (chiede anni e un aumento, e rifiuta se è scontento o non trova spazio) o con «Rinnovi» per tutta la rosa. Un anno prima un giocatore contento può chiedere lui il rinnovo, dalla Posta. Chi arriva a fine contratto se ne va a parametro zero.",
	"A ogni giornata: <b>una seduta di squadra</b> e fino a <b>3 lavori individuali</b>, che rendono di più. Cinque indirizzi: <b>Tecnica</b>, <b>Atletismo</b>, <b>Difesa</b>, <b>Tattica</b> e <b>Recupero</b> (ridà condizione, nessuna crescita).":
		"A Facile e Medio a ogni partita, a Difficile ogni due, a Estrema ogni tre: <b>una seduta di squadra</b> e fino a <b>3 lavori individuali</b>, che rendono di più. Cinque indirizzi: <b>Tecnica</b>, <b>Atletismo</b>, <b>Difesa</b>, <b>Tattica</b> e <b>Recupero</b> (ridà condizione, nessuna crescita).",
	"<b>Schermata Partita</b>: il punto di partenza di ogni giornata.":
		"<b>Schermata Partita</b>. Qui scegli se giocare o simulare. A Difficile simulare è più impegnativo nella massima serie. Prova a giocare gli incontri decisivi.",
	"<b>Mercato</b>: 15 giocatori veri di livello vicino al tuo, rinnovati ogni 5 giornate. Vengono dalle rose che esistono: chi compri lascia la sua squadra.":
		"<b>Mercato</b>. Le offerte cambiano ogni 5 giornate. Contano serie, reputazione e livello dei titolari. Il Vivaio aiuta a trovare rinforzi. Nelle serie inferiori conta anche il Centro sportivo.",
	"<b>Allenamenti</b>: a ogni giornata una seduta di squadra e fino a 3 lavori individuali (rendono il 50% in più).":
		"<b>Allenamenti</b>. A Facile e Medio ti alleni a ogni partita, a Difficile ogni due, a Estrema ogni tre. Puoi fare una seduta di squadra e fino a 3 lavori individuali. Le sedute rendono il 30% in più a Difficile e il 45% in più a Estrema.",
	"<b>Strutture</b>: investi in base a ciò che serve alla squadra.":
		"<b>Strutture</b>. Il prezzo dipende dalla serie e dal campionato. Al massimo livello di tutte le strutture puoi finanziare la preparazione personalizzata fino a fine stagione.",
	"<i>Vivaio e osservatori</i>: trova più giovani e spendi meno per osservarli.":
		"<i>Vivaio e osservatori</i>. Trovi più giovani e spendi meno per osservarli. Fino a 21 anni chi gioca poco migliora di più in allenamento se potenzi il Vivaio.",
	"<b>Sponsor e conti in rosso</b>":
		"<b>Sponsor e conti in rosso</b>. Le offerte dipendono da campionato e reputazione. Nelle serie con stipendi alti c’è una quota legata agli ingaggi delle rivali. Puoi spendere liberamente i ricavi.",
	"Prima di ogni partita: guarda il meteo e svuota «Questa settimana». Per cominciare con calma, parti in Facile.":
		"Controlla «Questa settimana». A Difficile prova a giocare gli incontri decisivi.",
	"Fai Recupero il giorno prima di una partita importante. Punta su 2-3 giovani con potenziale alto.":
		"Alterna lavoro e Recupero. Il Vivaio aiuta chi ha meno di 22 anni e gioca poco.",
	"Se fai spesso il tutto esaurito, valuta di ampliare le Tribune.":
		"Prima di ampliare le strutture, controlla il saldo previsto a fine stagione.",
	"Un giovane con potenziale alto che oggi è scarso diventa il titolare di domani: osservalo prima di decidere.":
		"Controlla anche lo stipendio. La serie e la tua reputazione contano per chi accetta di venire.",
	"<b>Simula meta</b>: a inizio meta, accanto a «Schemi» e «Cambi». La meta la gioca il computer anche per la tua squadra, con le stesse statistiche, la stessa fatica e gli stessi schemi, e i giocatori fanno la stessa esperienza. Non c’è nel menu di pausa.":
		"<b>Simula meta</b>. Prima del pull il computer può simulare passaggi, recuperi e meta. In Ultimate Team giochi sempre tu.",
	"<b>Tuffo difensivo</b>: al rallentatore si illumina il pulsante rosso del tuffo. Premilo quando il cerchio raggiunge l’anello interno. In difesa automatica puoi toccare il campo.":
		"<b>Tuffo difensivo</b>. Tocca il pulsante rosso quando il cerchio raggiunge l’anello interno.",
	"<b>Difesa automatica</b> (predefinita): i tuoi difendono da soli seguendo lo schema scelto e il gioco scorre più in fretta.":
		"<b>Difesa manuale</b> attiva di serie. In Eventi e Ultimate Team è obbligatoria.",
	"Difendere: automatica o manuale":
		"Difesa manuale e saltata",
	# Nell'app la casella del Mercato si chiama «Solo disponibili» e i Suggerimenti stanno in «Generali».
	"Si rinnova ogni 5 giornate: <b>15 giocatori</b> di livello vicino al tuo (giovani, svincolati, in vendita da altre squadre e, con la stella, internazionali veri). «Solo chi posso prendere» nasconde chi costa troppo o non ha posto in rosa.":
		"Si rinnova ogni 5 giornate: <b>15 giocatori</b> di livello vicino al tuo (giovani, svincolati, in vendita da altre squadre e, con la stella, internazionali veri). «Solo disponibili» nasconde chi costa troppo o non ha posto in rosa.",
	"Alla prima visita di ogni sezione un fumetto la spiega (si spegne da Impostazioni › Partita › Suggerimenti).":
		"Alla prima visita di ogni sezione un fumetto la spiega (si spegne da Impostazioni › Generali › Suggerimenti).",
	"«Solo chi posso prendere» nasconde chi costa troppo, chiede più reputazione o non ha posto in rosa; «Ordina per» cambia l’ordine.":
		"«Solo disponibili» nasconde chi costa troppo, chiede più reputazione o non ha posto in rosa; «Ordina per» cambia l’ordine.",
	# Queste righe parlavano del gioco nel browser (rotazione, schermo intero, «Aggiungi a Home»): nell’app non ci sono.
	"Sul telefono si gioca in orizzontale: se lo tieni in verticale il gioco si gira da solo.":
		"Il gioco resta sempre in orizzontale: puoi girare il telefono da un lato o dall’altro.",
	"<b>Telefono e schermo</b>: il campo si gioca in orizzontale; in verticale il gioco si gira da solo (si spegne da Impostazioni › Schermo e audio). Per averlo come app: iPhone, Safari › Condividi › Aggiungi a Home; Android, menu › Aggiungi a schermata Home.":
		"<b>Telefono e schermo</b>: si gioca sempre in orizzontale. Se giri il telefono dall’altro lato, l’immagine si raddrizza da sola.",
	"<b>Dimensione dell’interfaccia</b>: menu e pulsanti si adattano allo schermo. In Impostazioni › Schermo e audio scegli la dimensione (da «Più piccola» a «Molto più grande») e, a parte, quella dei pulsanti di gioco.":
		"<b>Dimensione dell’interfaccia</b>: menu e pulsanti si adattano allo schermo. In Impostazioni › Schermo e audio scegli la dimensione (da «Più piccola» a «Molto più grande»). Quella dei pulsanti di gioco si sceglie in Impostazioni › Comandi.",
	"<i>Schermo e audio</i>: interfaccia, colonna della carriera, audio, rotazione, schermo intero.":
		"<i>Schermo e audio</i>: fluidità, dettaglio di pioggia e neve, interfaccia, colonna della carriera, musica, effetti sonori, movimento e vibrazione.",
	"<b>Pausa e sospensione</b>: il tasto «II» in alto a destra ferma la partita (si ferma da sola se cambi app). Da lì regoli audio, salti e tuffi, difesa e schermo intero, apri la guida o abbandoni.":
		"<b>Pausa e sospensione</b>: il tasto «II» in alto a destra ferma la partita (si ferma da sola se cambi app). Da lì regoli musica, effetti sonori, salti e tuffi e difesa, apri le impostazioni o la guida, oppure abbandoni.",
	"I Primi passi si aprono nella tua prima partita. Puoi fare le prove al tuo ritmo.":
		"Apri la <b>Guida passo passo</b> in alto nella Guida per leggere le lezioni.",
	"<b>Touch e mouse</b>: per lanciare trascina il dito all’indietro e rilascia; per chiamare un compagno toccalo; in difesa usa i pulsanti rossi in basso.":
		"<b>Comandi touch</b>. Trascina indietro e rilascia per lanciare. Tocca un compagno per chiamarlo.",
	"Nella prima partita trovi 16 Primi passi. Leggi a gioco fermo, poi segui la barra sotto il campo.":
		"Nelle partite i consigli fermano il gioco per spiegare un’azione. <b>Il risultato conta.</b>",
	"Puoi saltare una prova o uscire dal tutorial. Per rifarlo, spegni e riaccendi i Suggerimenti in Impostazioni › Partita.":
		"Gestisci i consigli in <b>Impostazioni › Generali</b>.",
	"<b>Automatica</b> (predefinita): i tuoi difendono da soli. Quando vuoi tocchi <b>Salta</b> (Invio, Y sul controller): il possesso avversario si gioca in un istante. Ogni tanto arriva un momento a tempo (un tuffo o un duello in salto).":
		"La difesa è <b>manuale</b> di serie. Puoi scegliere <b>Saltata</b> in Partita veloce e Carriera. In Eventi e Ultimate Team difendi sempre tu.",
	"Il pulsante <b>Marcatura</b> (tasto F) sceglie tra <b>contenimento</b> (dietro all’uomo, protegge il profondo) e <b>anticipo</b> (davanti all’uomo: toglie i passaggi corti ma rischia sui lanci lunghi).":
		"<b>Marcatura</b>. Il contenimento protegge il profondo. L’anticipo copre i passaggi corti e rischia sui lanci lunghi.",
	"<i>Comandi</i>: sensibilità del lancio, carica con tastiera e controller, pulsanti di gioco.":
		"<i>Comandi</i> regola sensibilità, dimensioni e posizione dei pulsanti touch.",
	"Il <b>Tutorial</b> è nel menu iniziale in «Altro» e in alto in questa guida. È diviso in capitoli e lezioni brevi.":
		"Apri la <b>Guida passo passo</b> in alto nella Guida per leggere le lezioni.",
	"Con «Salta» (Invio, Y sul controller) il possesso avversario si gioca in un istante, con le stesse statistiche, e una fascia dice com’è finito.":
		"In Partita veloce e Carriera puoi toccare <b>Salta</b> per simulare il possesso avversario. In Ultimate Team ogni meta si gioca.",
	"I <b>Primi passi</b> partono nella prima partita. Leggi le spiegazioni a gioco fermo, poi prova le azioni senza rischiare mete. Per rifarli, spegni e riaccendi i Suggerimenti in Impostazioni › Partita.":
		"Nelle partite i consigli fermano il gioco per spiegare un’azione. <b>Il risultato conta.</b>",
	"<b>Marcatura</b> (pulsante in basso a sinistra, tasto F): <i>contenimento</i> = dietro all’uomo, protegge il profondo; <i>anticipo</i> = davanti all’uomo, toglie i passaggi corti ma rischia sui lanci lunghi (anello arancione).":
		"<b>Marcatura</b>. Il contenimento protegge il profondo. L’anticipo copre i passaggi corti e rischia sui lanci lunghi.",
	"Se sbagli, riprovi senza subire mete. Per le prove difensive guidi tu un difensore. Alla fine riparte la partita con le tue impostazioni.":
		"Per giocare senza modificare la Carriera scegli <b>Partita veloce</b>.",
	"<b>Difesa manuale</b>: guidi un difensore con l’anello azzurro (trascina il dito, o frecce e stick); se non tocchi nulla marca da solo. Tocca un altro difensore per passare a lui (Tab o Q). Quando l’avversario lancia il controllo passa al difensore che arriva prima al punto d’arrivo. Handblock e tuffo stanno sui due pulsanti rossi.":
		"<b>Difesa manuale</b>. Trascina il difensore cerchiato. Tocca un altro difensore per selezionarlo. Se lo lasci, marca da solo.",
	"Le conferme (acquisti, miglioramenti, assunzioni) si annullano con «Annulla», Esc o un tocco fuori.":
		"Tocca <b>Annulla</b> per chiudere una conferma senza modifiche.",
	"La divisa vale in tutte le modalità; la togli o la rimetti da quella scheda o da Equipaggiamento in Ultimate Team.":
		"In <b>Ultimate Team</b> la divisa scelta ha la precedenza sulla divisa premio.",

	"In carriera, nel torneo e in Ultimate Team abbandonare è una <b>sconfitta a tavolino</b>: per fermarti usa <b>Sospendi e continua più tardi</b>.":
		"Nelle partite offline, se abbandoni non si registra alcun risultato. In Carriera scegli <b>Sospendi e continua più tardi</b> per riprendere la partita.",
	"Servono internet e la partita va finita: abbandonare conta come sconfitta.":
		"Per giocare online serve una connessione a internet. Se abbandoni o chiudi il gioco prima della meta decisiva, la sfida conta come <b>sconfitta</b> e puoi perdere punti in classifica.",
	"In carriera, nel torneo e in Ultimate Team abbandonare è una <b>sconfitta a tavolino</b>; nella partita veloce non viene registrato nulla.":
		"Se abbandoni nelle <b>Sfide online</b> o in <b>Superpoteri</b>, perdi la partita e puoi perdere punti in classifica. Offline il risultato non viene registrato.",
	"<b>Torneo</b>: eliminazione diretta a 4, 8 o 16 squadre vere di tutti i campionati. Scegli la tua squadra, se le avversarie vengono dalla sua serie, dal suo campionato o da tutti e la difficoltà; le tue partite le giochi o le simuli e il tabellone resta salvato. Abbandonare una partita è una sconfitta a tavolino.":
		"In <b>Eventi</b> gli amministratori possono giocare una partita singola scegliendo le squadre come in Partita veloce.",
	"Servono internet e la partita va finita: abbandonare o chiudere il gioco conta come sconfitta.":
		"Per giocare online serve una connessione a internet. Se abbandoni o chiudi il gioco prima della meta decisiva, la sfida conta come <b>sconfitta</b> e puoi perdere punti in classifica.",
	"Dal menu iniziale scegli: <b>Carriera</b> (più stagioni: si apre con i tre slot), <b>Partita veloce</b>, <b>Torneo</b> e <b>Ultimate Team</b> (carte). Guida, Guida passo passo, Audio e Impostazioni stanno in «Altro», in alto a destra.":
		"Dal menu iniziale scegli: <b>Carriera</b> (più stagioni: si apre con i tre slot), <b>Partita veloce</b> e <b>Ultimate Team</b> (carte). La Guida è in alto; le Impostazioni stanno in «Altro», in alto a destra: la Guida passo passo si apre dalla Guida, la musica si regola nelle Impostazioni.",
	"Il pulsante «Questa settimana» apre l’elenco di ciò che serve adesso (il numero dice quante cose ci sono): ogni riga porta alla schermata giusta. «Consiglio» apre un suggerimento; «Un altro» passa al seguente.":
		"In «Questa settimana» leggi notizie e avvisi e rispondi alle decisioni. Tocca un’attività per aprire la relativa schermata. «Consiglio» apre un suggerimento.",
	"<b>Posta</b>: solo ciò che chiede un’azione. «Da decidere» (offerte, ritiri, cessioni, panchine e scambi) e «Avvisi» (infortuni, addii, conti, stanchezza): una riga ciascuno con il suo pulsante, il testo intero al tocco; gli avvisi letti passano nell’Archivio dopo la partita. Crescite, rientri, traguardi e mercato sono nella scheda <b>Notizie</b>, riassunti in «Questa settimana»; non accendono la campanella.":
		"In <b>Questa settimana</b> trovi attività, decisioni, notizie e avvisi. Puoi rispondere direttamente. Se lasci che un giocatore si ritiri, chiudi la decisione. Usa «Mostra l’archivio» per rileggere le notizie precedenti.",
	"La <b>Posta</b> tiene solo ciò che chiede un’azione: <b>Da decidere</b> e <b>Avvisi</b>, una riga ciascuno con il suo pulsante. Le decisioni si aprono da sole. Crescite, rientri e mercato stanno nella scheda <b>Notizie</b>.":
		"Leggi avvisi, rientri e novità di mercato in <b>Questa settimana</b>. Rispondi alle decisioni nella stessa finestra. Per un ritiro puoi proporre un’altra stagione o lasciare che il giocatore si ritiri.",
	"Con 8 passaggi riusciti di fila lanci meglio fino al primo errore. Dopo 2 lanci sbagliati di fila lanci peggio finché completi 2 passaggi di fila. Tre difese, tre tuffi o tre prese in salto migliorano Difesa, Tuffo e Salto per 5 mete, compresa quella in corso.":
		"Con 8 passaggi riusciti di fila lanci meglio fino al primo errore. Dopo 2 lanci sbagliati di fila lanci peggio finché completi 4 passaggi di fila (con l’affiatamento alto ne bastano 3, o 2). Tre difese, tre tuffi o tre prese in salto migliorano Difesa, Tuffo e Salto per 5 mete, compresa quella in corso.",
	"<b>Serie atletica</b>. Tre difese, tre tuffi o tre prese in salto accendono la scia arancione. Ogni tipo conta a sé. Difesa, Tuffo e Salto migliorano per cinque mete, compresa quella in corso.":
		"<b>Serie atletica</b>. Tre difese, tre tuffi o tre prese in salto accendono le lineette arancioni che si muovono dietro chi corre. Ogni tipo conta a sé. Difesa, Tuffo e Salto migliorano per cinque mete, compresa quella in corso.",
	"Le <b>Impostazioni</b> (menu iniziale, in «Altro», e pausa) hanno quattro schede: Partita, Comandi, Schermo e audio, Avanzate.":
		"Le <b>Impostazioni</b> (menu iniziale, in «Altro», e pausa) hanno quattro schede: Partita, Comandi, Schermo e audio, Generali. Aperte dal Menu della carriera hanno in testa anche la scheda Carriera.",
	"<b>Colonna a sinistra</b>: Partita, Squadra, Allena, Mercato, Lega, Società. <b>Menu</b>: Guida, Tutorial, Opzioni (difficoltà, durata, salvataggi) e Menu principale.":
		"<b>Colonna a sinistra</b>: Partita, Squadra, Allena, Mercato, Lega, Società. <b>Menu</b>: Guida, Impostazioni (con la scheda Carriera: difficoltà, durata, salvataggi) e Menu principale.",
	"<b>Difficoltà</b>: a ogni livello l’avversario è più attento (sceglie meglio il compagno, scatta più spesso, si stanca meno) e i suoi 7 in campo hanno +0, +2, +4 o +6 a tutte le statistiche (Facile, Medio, Difficile, Estrema). In Estrema la traiettoria del lancio non si vede. In Sfide online è fissa: Difficile, con +3.":
		"<b>Difficoltà</b>: a ogni livello l’avversario è più attento (sceglie meglio il compagno, scatta più spesso, si stanca meno) e i suoi 7 in campo hanno +0, +2, +4 o +6 a tutte le statistiche (Facile, Medio, Difficile, Estrema). In Estrema la traiettoria del lancio non si vede. In Carriera c’è anche la <b>Dinamica</b>: parte da Medio. Ogni tre gare, anche simulate, sali con tre vittorie. Scendi con tre sconfitte o con due se il saldo degli scarti è pesante. Un risultato largo pesa il doppio. Tre tacche fanno un livello. Può superare Estrema fino a <b>Estrema +5</b>, con avversarie fino a +12. In Dinamica non si vincono riconoscimenti. In Sfide online è fissa: Difficile, con +3.",
	"<b>Impostazioni</b>: quattro schede. In carriera le Opzioni (dal Menu) riguardano solo la carriera: durata, salvataggi, nuova carriera. La difficoltà della carriera si sceglie all’inizio, dopo la squadra, e poi non si cambia più.":
		"<b>Impostazioni</b>: quattro schede. Aperte dal Menu della carriera ce n’è una in più, <i>Carriera</i>: difficoltà, durata delle partite, salvataggi e nuova carriera. La difficoltà si sceglie all’inizio, dopo la squadra, e si può cambiare quando vuoi: vale dalla prossima partita. I riconoscimenti di una stagione valgono per la difficoltà più bassa giocata in quella stagione.",
	"<i>Partita</i>: lingua (Italiano, English, Français o Deutsch), difesa, meteo, salti e tuffi, suggerimenti.":
		"<i>Partita</i>: difesa, meteo, salti e tuffi.",
	"<i>Avanzate</i>: diagnostica.":
		"<i>Generali</i>: lingua (Italiano, English, Français, Deutsch o Español), suggerimenti e statistiche facoltative.",
	"Puoi passare a «Difesa: manuale» o «Difesa: saltata» da Impostazioni, Opzioni o Pausa.":
		"Puoi passare a «Difesa: manuale» o «Difesa: saltata» da Impostazioni o dalla Pausa.",
	"<b>Durata e intervallo</b>: Arcade (7 mete), Competitiva (11) o Lunga (15), a scelta nelle Opzioni della carriera, nella partita veloce e nel torneo; in Ultimate Team sempre 7. L’esperienza di una partita è la stessa qualunque sia la durata. Alla 4ª meta (la 6ª su 11, l’8ª su 15) c’è l’<b>intervallo</b>: si recupera pochissima energia e chi aveva iniziato in difesa riprende in attacco.":
		"<b>Durata e intervallo</b>: si gioca a 7 mete di default. Puoi scegliere 5, 7 o 9 mete in Impostazioni › Carriera, nella Partita veloce e in Eventi. Ultimate Team si gioca a 7 mete. L’esperienza guadagnata è la stessa per tutte le durate. L’<b>intervallo</b> scatta a metà del punteggio obiettivo, arrotondato per eccesso. Si recupera un po’ di energia e chi ha iniziato in difesa riparte in attacco.",
	"In alto: stemma, <span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>, Posta, volto dell’allenatore e Menu (Guida, Tutorial, Opzioni, Menu principale).":
		"In alto: stemma, <span class=\"cr\"><i class=\"coin\" role=\"img\" aria-label=\"Moneta\"></i></span>, Posta, volto dell’allenatore e Menu (Guida, Impostazioni, Menu principale).",
	"<b>Statistiche anonime</b>: il gioco manda solo conteggi (quante partite, in che modalità, con quale difesa), senza nome né dati personali. Si spengono da Impostazioni › Avanzate.":
		"<b>Statistiche facoltative</b>. Solo se accetti, il gioco invia conteggi di aperture, partite e impostazioni. Puoi disattivarle in Impostazioni › Generali.",
	"<b>Diagnostica</b> (Impostazioni › Avanzate): fa giocare al gioco partite computer contro computer e controlla che tutto resti nei valori attesi. Serve a chi sviluppa il gioco: la tua carriera non viene toccata.":
		"<b>Diagnostica</b>: fa giocare al gioco partite computer contro computer e controlla che tutto resti nei valori attesi. Serve a chi sviluppa il gioco, per questo è nascosta: si apre toccando 7 volte la versione in Impostazioni › Generali. La tua carriera non viene toccata.",
	"Ogni meta comincia con il pull. Lo tiri con due tocchi (o Spazio):":
		"Ogni meta comincia con il pull. Lo tiri con due tocchi:",
	"<b>Pull</b>: si tira con due tocchi (o Spazio).":
		"<b>Pull</b>: si tira con due tocchi. Il vento sposta il disco in volo: controvento serve più potenza, con il vento alle spalle meno. L’arco e i colori delle barre ne tengono già conto.",
	"In Carriera, prima del campionato, scegli la divisione: maschile o femminile. Nella partita veloce la scelta Maschile / Femminile in alto mostra solo le squadre di quella divisione.":
		"In Carriera, prima del campionato, scegli la divisione: maschile, femminile o <b>Mixed</b>. In Partita veloce ed Eventi la stessa scelta mostra solo le squadre di quella divisione. Nel Mixed in campo vanno 4 giocatori di un genere e 3 dell’altro, a turni, e si cambia solo con lo stesso genere.",
	# Lanci.lungo_k: sotto Sparo 80 un lancio da 30 m in su è meno preciso.
	"<b>Sparo e gittata</b>: lo Sparo decide fin dove il lancio è preciso e quanto lontano arriva (con 60 circa 42 m precisi e 60 al massimo, con 75 circa 55 e 76, con 99 tutto il campo). Oltre la distanza precisa il lancio sbanda sempre di più, oltre il massimo cade corto. I compagni lo sanno: con un lanciatore che non spara partono pochi tagli lunghi. Più Lancio, più il disco viaggia veloce; più Visione, prima si decide.":
		"<b>Sparo e gittata</b>: lo Sparo decide quanto è preciso un lancio lungo e quanto lontano arriva. Da 80 in su resta preciso; più sei sotto, più il disco si allarga già dai 30 m. La distanza comoda è circa 42 m con 60, 55 con 75, tutto il campo con 99: oltre, il lancio sbanda sempre di più. Oltre il massimo (60 m con 60, 76 con 75) cade corto. I compagni lo sanno: con un lanciatore che non spara partono pochi tagli lunghi. Più Lancio, più il disco viaggia veloce; più Visione, prima si decide.",
	"<b>Sparo</b>: oltre 30 m. Fin dove è preciso e quanto lontano arriva dipende dalla statistica Sparo: con 60 circa 40 m precisi, con 75 circa 55, con 99 tutto il campo.":
		"<b>Sparo</b>: oltre 30 m conta la statistica Sparo. Da 80 in su il lancio lungo è preciso; più sei sotto, più il disco si allarga. Cambia anche la distanza comoda: circa 40 m con 60, 55 con 75, tutto il campo con 99.",
}
const SOLO_PWA: Array = [
	"Il tasto «!» in alto a sinistra (o «Segnala un problema» nella pausa) salva in un file gli ultimi 15 secondi: posizioni, disco, schemi e un filmato dello schermo, salti e tuffi compresi. Mandalo a chi sviluppa il gioco con due righe su cosa è successo.",
	"<b>Tastiera</b>: frecce o WASD = direzione; Spazio o J = lancio (tieni premuto per caricare); Maiusc o K = lancio alto (in difesa, tuffo); E = taglio; Q = isolamento; C = clear; Esc = annulla; Invio = salta il possesso avversario.",
	"<b>Controller</b>: stick o croce = direzione; A o RT = lancio; X o B = lancio alto; Y = «Salta».",
	"Da tastiera: E = taglio, Q = isolamento, C = clear, verso il compagno indicato dalle frecce.",
	"<b>Tastiera e controller</b>:",
]
## Solo app (docs/DIFFERENZE-NOTE.md): una pagina che spiega i numeri e i simboli della Carriera, e il Mixed, che la PWA non ha. Le traduzioni stanno in dati/lingue/app.json («ricchi»).
const LEGENDA_CARRIERA: Dictionary = {
	"x": "<b>Legenda: numeri e simboli</b>",
	"s": [
		{"x": "<b>Forza</b>: il numero che confronta le squadre (Partita «Forza tu 88 · 78 loro», Classifica, Mercato). Pesa tutta la rosa, di più i migliori. Il <i>livello</i> dei 7 titolari nella Squadra è un'altra misura, più alta: la media dei soli sette in campo. In Carriera, se la difficoltà dà un bonus agli avversari, compare in arancione accanto al loro numero («Forza tu 88 · 78 +4 loro»): in partita conta già."},
		{"x": "<b>! rosso</b> accanto a Squadra: le linee non sono complete o c'è un infortunato in campo. <b>! verde</b> accanto ad Allena: c'è un allenamento da fare. <b>NEW</b> accanto a Mercato: sono arrivati giocatori nuovi."},
		{"x": "<b>Morale</b>: l'umore della squadra, da 0 a 100. Sale con le vittorie e scende con le sconfitte. A fine stagione torna a metà strada verso 60. <b>Affiatamento</b>: quanto gioca bene insieme il gruppo. <b>Energia</b>: quanto è fresco ogni giocatore."},
		{"x": "<b>Overall e POT</b>: l'Overall è il valore di oggi. POT è il potenziale: un intervallo che si restringe osservando il giocatore, e che mostra quanto cresce di solito, non il massimo possibile. Qualcuno lo supera."},
		{"x": "<b>★ nei Rinnovi</b>: conviene rinnovare. <b>▲ e ▼</b> nel Mercato: quanto il giocatore è meglio o peggio del più debole della tua rosa nello stesso ruolo."},
	],
}
const GUIDA_MONDO: Dictionary = {"x": "<b>Il mondo va avanti</b>: ogni tanto si affaccia un giovane già forte, più spesso nelle serie alte ma a volte anche in quelle basse e, di rado, nel tuo vivaio. Non tutti mantengono le promesse. Chi vince tanti titoli di fila rallenta e le rivali si rinforzano. Con gli anni cambiano giocatori anche le squadre straniere."}
const GUIDA_SOLDI: Dictionary = {"x": "<b>Soldi fermi</b>: con molti crediti in cassa e la squadra ferma da due stagioni, la dirigenza alza l’obiettivo e una parte dei tifosi resta a casa finché non investi. Quando assumi, compri o rinnovi, un avviso dice se a questo ritmo la cassa andrà in rosso."}
const GUIDA_MIXED: Dictionary = {
	"x": "<b>Mixed</b>: la terza divisione, accanto a maschile e femminile. Italia Mixed ha Serie A e B (30 club); USA Mixed gioca nel formato USA (48 club, Conference e Nationals). I club Mixed giocano solo tra loro. In campo vanno 4 giocatori di un genere e 3 dell'altro, a turni, e si cambia solo con lo stesso genere. Le rose hanno almeno 7 giocatori e 7 giocatrici.",
}
const LEZIONE_MIXED: Dictionary = {
	"id": "lega-mixed", "t": "Mixed: Italia e USA",
	"b": [
		"La divisione <b>Mixed</b> si sceglie all'inizio della Carriera, nella Partita veloce e in Eventi. I club Mixed giocano solo tra loro.",
		[
			"<b>Italia Mixed</b>: Serie A e Serie B, 30 club.",
			"<b>USA Mixed</b>: 48 club nel formato USA (8 Conference, interregionali, Play-in e Nationals).",
			"<b>In campo</b>: 4 giocatori di un genere e 3 dell'altro, a turni (4 uomini nella prima meta, poi 4 donne per due mete, e così via). Si cambia solo con lo stesso genere.",
		],
		"Le rose hanno almeno 7 giocatori e 7 giocatrici: chi manca è inventato al livello della panchina.",
	],
	"tip": "Nei cambi scegli un giocatore dello stesso genere di quello che esce.",
}
static var _corretta: bool = false


## La tabella dei testi, con i paragrafi dell'app al posto di quelli vecchi della PWA (una volta sola).
static func _tabella() -> Dictionary:
	var t: Dictionary = Dati.tabella("manuale")
	if not _corretta:
		_corretta = true
		_sostituisci(t["tutorial"])
		_sostituisci(t["guida"])
		_sostituisci(t["passi"])
		t["guida"][2]["v"].append({"x": "<b>Difesa in Eventi</b>. Punta con il joystick e tocca le frecce blu per scattare. Sul cerchio del tuffo tocca di nuovo sul verde. Il cerchio rosso indica Handblock. Il triangolo giallo indica chi controlli. Tocca le frecce opposte per passare al difensore con il triangolo bianco. Tieni premuto per marcare il lanciatore."})
		t["guida"][5]["v"].append(LEGENDA_CARRIERA)
		t["guida"][5]["v"].append(GUIDA_MIXED)
		t["guida"][5]["v"].append(GUIDA_MONDO)
		t["guida"][5]["v"].append(GUIDA_SOLDI)
		t["tutorial"][4]["les"].append(LEZIONE_MIXED)
		for passo in t["passi"]:
			match str(passo["id"]):
				"iso", "def":
					passo.erase("a")
				"alto":
					passo["a"] = "Completa un passaggio con un lancio alto."
				"stall":
					passo["a"] = "Passa prima che il conteggio arrivi a 10."
				"throw":
					passo["x"] = "Trascina all’indietro come con una fionda e rilascia per lanciare. Il cerchio mostra la zona in cui può cadere il disco."
	return t


static func _sostituisci(nodo: Variant) -> void:
	if nodo is Array:
		for i in range(nodo.size() - 1, -1, -1):
			var testo: Variant = nodo[i].get("x") if nodo[i] is Dictionary else nodo[i]
			if testo is String and SOLO_PWA.has(testo):
				nodo.remove_at(i)
				continue
			if nodo[i] is String and PARAGRAFI_NUOVI.has(nodo[i]):
				nodo[i] = PARAGRAFI_NUOVI[nodo[i]]
			else:
				_sostituisci(nodo[i])
	elif nodo is Dictionary:
		for k in nodo:
			if nodo[k] is String and PARAGRAFI_NUOVI.has(nodo[k]):
				nodo[k] = PARAGRAFI_NUOVI[nodo[k]]
			else:
				_sostituisci(nodo[k])


static func capitoli() -> Array:
	return _tabella()["tutorial"]


static func schede_guida() -> Array:
	return _tabella()["guida"]


static func passi() -> Array:
	return _tabella()["passi"]


## PWA: tutLessons(). Tutte le lezioni in ordine: [{c: capitolo, l: lezione}].
static func lezioni() -> Array:
	var out: Array = []
	for c in capitoli():
		for l in c["les"]:
			out.append({"c": c, "l": l})
	return out


## PWA: tutRead(c).
static func lette_nel(c: Dictionary) -> int:
	var n: int = 0
	for l in c["les"]:
		if lette.has(l["id"]):
			n += 1
	return n


static func carica() -> void:
	lette = {}
	var letto: Dictionary = Salvataggi.leggi("tutorial", percorso, SALVATAGGIO_V)
	if letto["ok"] and letto["contenuto"] is Dictionary and letto["contenuto"].get("lette") is Array:
		for id in letto["contenuto"]["lette"]:
			lette[str(id)] = true


static func segna(id: String) -> void:
	if not lette.has(id):
		lette[id] = true
		_salva()


static func azzera() -> void:
	lette = {}
	_salva()


static func _salva() -> void:
	Salvataggi.scrivi("tutorial", percorso, {"lette": lette.keys()}, SALVATAGGIO_V)


const MONETA_HTML: String = '<span class="cr"><i class="coin" role="img" aria-label="Moneta"></i></span>'


## Il poco HTML dei testi (<b>, <i>, <span>, la moneta) in BBCode. Il font a pixel non ha grassetto ne' corsivo: si distinguono col colore.
static func bbcode(html: String) -> String:
	var t: String = html.replace("[", "[lb]")
	if t.contains('class="coin"'):
		for nome in ["Moneta", "Coin", "Pièce", "Münze", "Moneda"]:
			t = t.replace(MONETA_HTML.replace("Moneta", nome), TraduzioneGioco.MONETA)
	t = t.replace("<b>", "[b]").replace("</b>", "[/b]")
	t = t.replace("<i>", "[i]").replace("</i>", "[/i]")
	return t


# La forma dei glifi è la stessa per tutte le etichette della Guida e del Tutorial.
static var _grassetto: FontVariation
static var _corsivo: FontVariation


## Un testo lungo, che va a capo e lascia scorrere il dito sulla lista che lo contiene.
static func testo_ricco(html: String, dimensione: int = 18, colore: Color = TemaPixel.INK, prefisso: String = "", titoli_oro: bool = false) -> RichTextLabel:
	var r: RichTextLabel = RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.add_theme_font_override("normal_font", TemaPixel.font(TemaPixel.FONT_TESTO))
	if _grassetto == null:
		_grassetto = FontVariation.new()
		_grassetto.base_font = TemaPixel.font(TemaPixel.FONT_TESTO)
		_grassetto.variation_embolden = 0.7
		_corsivo = FontVariation.new()
		_corsivo.base_font = _grassetto.base_font
		_corsivo.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(0.2, 1.0), Vector2.ZERO)
	r.add_theme_font_override("bold_font", _grassetto)
	r.add_theme_font_override("italics_font", _corsivo)
	for tipo in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		r.add_theme_font_size_override(tipo, dimensione)
	r.add_theme_color_override("default_color", colore)
	var tradotto: String = ServizioLingua.ricco(html)
	# Nel tutorial il sorgente usa «crediti», il corrispondente blocco della PWA ha già la moneta.
	if tradotto == "" and (html.contains("crediti") or html.contains("credito")):
		tradotto = ServizioLingua.ricco(TraduzioneGioco.moneta(html).replace(TraduzioneGioco.MONETA, MONETA_HTML))
	# Le intestazioni in grassetto hanno una voce semplice, senza marcatori né due punti.
	if tradotto == "" and html.begins_with("<b>") and (html.ends_with("</b>") or html.ends_with("</b>:")):
		var chiave: String = html.trim_prefix("<b>").trim_suffix(":").trim_suffix("</b>")
		if Traduttore.esatto(chiave):
			tradotto = "<b>" + Traduttore.tr_testo(chiave) + "</b>" + (":" if html.ends_with(":") else "")
	if tradotto == "" and prefisso != "":   # col pallino davanti la scritta non sarebbe piu' quella del dizionario: si traduce prima
		tradotto = Traduttore.tr_testo(html)
	var testo: String
	if tradotto == "":
		testo = bbcode(html)
	else:
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		testo = prefisso + bbcode(TraduzioneGioco.moneta(tradotto))
	if titoli_oro:
		testo = testo.replace("[b]", "[color=#ffd23f]").replace("[/b]", "[/color]")
	r.text = testo
	return r


## Libera le varianti di font condivise alla chiusura dell'app.
static func chiudi() -> void:
	_grassetto = null
	_corsivo = null
