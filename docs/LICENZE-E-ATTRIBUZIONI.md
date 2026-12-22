# Licenze e attribuzioni

Inventario di tutto ciò che nel gioco non è scritto da zero dagli autori, con la licenza (o l'assenza di una prova) e che cosa resta da fare.
Stati: **CONFORME** (licenza nota e rispettata), **PARZIALMENTE CONFORME**, **NON DOCUMENTATO** (manca la prova di un diritto: non si tocca nulla, si chiede al proprietario),
**NON APPLICABILE**. Dove serve una dichiarazione legale o un'autorizzazione di terzi, questo file **non la inventa**: la elenca come azione del proprietario.
Nessuna risorsa è stata tolta, sostituita o ridisegnata in questa revisione.

La schermata del gioco è Impostazioni › Generali › Privacy › **Autori e licenze** (`app/schermate/crediti.gd`, test `tests/integrazione/test_crediti.gd`).

## Codice e dati del progetto

| Cosa | Titolare / licenza | Stato |
|---|---|---|
| Codice, testi e dati creati per il gioco | Autori del progetto, `LICENSE` della radice (tutti i diritti riservati, uso personale consentito) | CONFORME |
| Intestazione di `LICENSE` | Cita ancora il profilo GitHub personale `pelandro` come indirizzo del repository; il repository ora è `Pixel-Ultimate/pixel-ultimate` | **RICHIEDE DECISIONE DEL PROPRIETARIO** (non modificato: è un atto legale) |
| Pubblicazione sugli store | Serve un titolare dichiarato (persona o società) per le schede di Apple e Google | **RICHIEDE DECISIONE DEL PROPRIETARIO** |

## Componenti di terzi con licenza che chiede attribuzione

| Componente | Dove | Licenza | Attribuzione | Stato |
|---|---|---|---|---|
| **Stemma Tsunami** (adattamento da «Logo_tsunami.png» di Régis Brouard, Wikimedia Commons) | `dati/json/stemmi.json` (disegno a pixel generato) | CC BY-SA 4.0 | Autore, fonte, licenza e modifiche (testo e anelli tolti, onda e giocatore semplificati, ridisegnato a pixel) nella schermata Autori e licenze, con i pulsanti per la licenza e per l'originale | CORRETTO E VERIFICATO (test). **ShareAlike**: l'adattamento resta CC BY-SA 4.0; gli altri stemmi non sono un'opera derivata. Un legale può confermare che l'inserimento dello stemma nel gioco non estenda la licenza al resto: finora si è scelto di indicarlo esplicitamente nel testo |
| **Godot Engine** | motore dell'app | MIT, più componenti di terze parti | Testo della licenza e dei componenti letti dal motore (`Engine.get_license_text()`, `get_license_info()`, `get_copyright_info()`) nella stessa schermata | CORRETTO E VERIFICATO (test) |
| **Press Start 2P**, **Jersey 10**, **Tiny5** | `assets/fonti/*.woff2` (i file `*_ext.woff2` sono la parte «latin-ext» degli stessi caratteri, per ą, ř, š…) | SIL Open Font License 1.1 | Copyright dei progetti e testi OFL (`assets/fonti/OFL-*.txt`) nella stessa schermata; i file `OFL-*.txt` ora entrano nel pacchetto (`include_filter` di Android e iOS) | CORRETTO E VERIFICATO (test sul filtro; pacchetto non esportato qui) |

Il filtro di esportazione prima non includeva i `.txt` delle licenze: senza di essi la licenza OFL (che chiede di accompagnare il carattere) non viaggiava con l'app.

## Risorse prodotte con gli strumenti del progetto

| Cosa | Come nasce | Stato |
|---|---|---|
| Musiche ed effetti (`assets/audio/`) | Generati da `tools/audio/rendi-audio.js`; il manifest dice di non modificarli a mano | CONFORME (nessuna fonte esterna nel repository) |
| Simbolo della moneta (`assets/fonti/moneta.ttf`) | Generato da `tools/grafica/genera-moneta.py` | CONFORME |
| Simboli (★, ▲, ✓, →, lucchetto…: `assets/fonti/simboli.ttf`, `simboli_numeri.ttf`) | Disegnati a pixel da `tools/grafica/genera-simboli.py` | CONFORME |
| Icona, schermata di avvio, ritratti a pixel (`assets/immagini/`, `dati/json/ritratti.json`), costumi (`skin_ut`) | Disegnati o generati dal progetto (`tools/grafica/`) | CONFORME salvo conferma degli autori del progetto |
| Sponsor del gioco (`dati/json/sponsor.json`: 14 nomi, marchi a pixel, 8 insegne locali) | Nomi e marchi **inventati** per il gioco | CONFORME; **DA VERIFICARE** che nessun nome coincida con un marchio reale registrato (azione del proprietario, prima del rilascio) |

## Nomi, squadre, stemmi e giocatori reali

| Cosa | Situazione | Stato |
|---|---|---|
| Nomi di squadre e di giocatori reali nei campionati (`dati/json/italia.json`, `europa.json`, `usa.json`, `mixed.json`, `ovr.json`…) | Entrano solo nome, ruolo, età e Overall (regola del progetto); nessuna data di nascita, foto o dato personale. **Non c'è nel repository alcuna prova di autorizzazione** dei titolari né delle federazioni/leghe | **NON DOCUMENTATO** → **RICHIEDE DECISIONE DEL PROPRIETARIO** (vedi sotto) |
| Stemmi dei club (`stemmi.json`: 136 disegni a pixel, più marchi, sigle e monogrammi) | Reinterpretazioni semplificate a pixel; per gli stemmi diversi da Tsunami non è registrata né la fonte dell'originale né un permesso | **NON DOCUMENTATO** → **RICHIEDE DECISIONE DEL PROPRIETARIO** |
| Ritratti | Generati a pixel da `ritratti.json` (841 nomi, palette e maglie), non sono fotografie | CONFORME |
| Nome «Ultimate Frisbee» | Termine descrittivo dello sport; «Frisbee» è anche un marchio registrato (Wham-O) | **DA VERIFICARE** con un legale per il nome in scheda store (non cambiato) |

Cosa serve al proprietario (nessuna di queste cose è stata decisa o dichiarata dal codice):

1. Per ogni campionato reale: chi ne è titolare e se esiste un'autorizzazione, oppure la decisione di usare nomi fittizi.
2. Per ogni stemma reale: fonte dell'originale e licenza/permesso, oppure la decisione di sostituirlo. Fino ad allora il testo della schermata dice soltanto che sono reinterpretazioni e che marchi e nomi appartengono ai loro titolari.
3. Il titolare dichiarato per le schede degli store e per `LICENSE`.
4. Le risposte alle domande sui contenuti nelle schede store (App Store: contenuti di terzi; Google Play: dichiarazione dei contenuti/diritti) devono riflettere i punti sopra.

## Dipendenze di sviluppo (non nel pacchetto dell'app)

| Cosa | Dove | Nota |
|---|---|---|
| Strumenti Firebase per le regole (`firebase-tools`, emulatore) | `firebase/package.json`, `firebase/package-lock.json` (ora versionato) | Solo sviluppo e CI; non entrano nell'app. Le licenze dei pacchetti sono quelle dei rispettivi autori (npm) |
| Modelli di esportazione e SDK Android | scaricati dalla CI | Strumenti di build |
| Il gioco non usa SDK pubblicitari, di analisi di terzi né acquisti reali | — | NON APPLICABILE |

## Come tenerlo aggiornato

- Una risorsa di terzi nuova entra solo con: autore, fonte, licenza, modifiche, una riga qui e una nella schermata Autori e licenze (con traduzioni), e il test aggiornato.
- Se una licenza chiede il testo, il file va in `assets/fonti/` o in una cartella simile ed entra nell'`include_filter` dei preset.
