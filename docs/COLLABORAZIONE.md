# Lavorare in tre

Tre persone, ognuna con Claude Code, sullo stesso repository. L'idea è semplice:
**ognuno lavora nel proprio ramo, `main` cambia solo con le pull request, e ogni pull request viene provata insieme a tutto ciò che è già in `main`.**
Il sistema è quello che già funzionava per due persone (rami, pull request, unione automatica, «Aggiorna rami», ganci): non cambia, vale per tre.

## Primo avvio (una volta sola)

Il repository è <https://github.com/Pixel-Ultimate/pixel-ultimate> (**pubblico**: chiunque può leggerlo, solo i collaboratori invitati possono scriverci).
Chi lo possiede invita gli altri da GitHub: **Settings › Collaborators › Add people** (permesso di scrittura).

```bash
git clone https://github.com/Pixel-Ultimate/pixel-ultimate.git
cd pixel-ultimate && npm install
```

`npm install` attiva i ganci Git del progetto (non scarica nulla: la radice non ha dipendenze). Per la sola PWA: `cd legacy-pwa && npm install && npx playwright install chromium`.
Per Godot, dalla tappa M2, vedi `docs/CONFIGURAZIONE-AMBIENTE.md`. Per usare Claude Code sul web, collega GitHub da <https://claude.ai/connect-github>, dai all'app Claude l'accesso a questo repository e sceglilo all'avvio della sessione.

Le protezioni di `main` le imposta il proprietario una volta sola (dalle sessioni cloud di Claude non si possono cambiare le impostazioni del repository). Sono già attive: il ruleset *Proteggi main* (pull request obbligatoria, controllo **`verifica`**, ramo aggiornato, niente force push né cancellazione) e *Allow auto-merge*.
Se vanno rifatte: `bash tools/setup-github.sh pixel-ultimate` (serve `gh auth login`). Non si toccano senza una necessità verificata.

## Cosa deve fare ogni collaboratore (una volta sola)

Le regole per Claude **non vanno scritte a mano**: stanno nel repository (`CLAUDE.md`, `.claude/`, `tools/hooks/`) e Claude Code le legge da solo. Basta accettare l'invito, clonare, lanciare `npm install`, aprire Claude Code nella cartella e fidarsi del progetto; poi dire «/stato»: deve rispondere in italiano con rami e pull request aperte.
Due accortezze: non usare il proprio `.claude/settings.local.json` per aggirare i blocchi, e avvisare gli altri quando si cambiano le regole (`CLAUDE.md`, `docs/CONTRATTI.md`, `.claude/`, `tools/hooks/`, `.github/workflows/`): cambiano il modo di lavorare di tutti e passano da una pull request come ogni altra modifica.

## Le aree di lavoro (non sono assegnazioni rigide)

| Area | Cartelle | Esempi |
|---|---|---|
| **A** Motore e simulazione | `nucleo/`, `motore/` | lanci, IA, schemi, bilanciamento della partita |
| **B** Grafica e interfaccia | `grafica/`, `interfaccia/`, `assets/` | campo, omini, schermate, tema |
| **C** Carriera e modalità | `dominio/` | campionati, economia, mercato, Ultimate Team |
| **D** Dati e roster | `dati/`, `tools/dati/` | rose, Overall, stemmi, ritratti, traduzioni |
| **E** Servizi online | `servizi/online/`, `servizi/statistiche/` | Real player, classifiche, coda |
| **F** Infrastruttura e test | `app/`, altri `servizi/`, `tests/`, `tools/`, `.github/` | salvataggi, CI, build mobili |

Assegnazione iniziale proposta (la decide il proprietario, e può cambiare quando serve): uno su A+F, uno su B, uno su C+D+E. Chi lavora fuori dalla propria area lo dice agli altri: `/stato` mostra chi sta toccando cosa.
**Ramo di base**: `main` (se si decide un ramo d'integrazione `migrazione/godot`, verrà scritto qui e i comandi `/inizia` e `/consegna` partiranno da quello).

## Il lavoro di tutti i giorni

1. **`/inizia aggiungo il tiro a effetto`**: aggiorna `main` e crea il ramo `agg/tiro-a-effetto` (per la migrazione `agg/godot-…`).
2. Si lavora. Claude prova i passi intermedi con `npm run test:rapido`.
3. **`/consegna`**: porta dentro le modifiche degli altri, fa la verifica, carica il ramo e apre la pull request. Entra in `main` da sola quando la verifica di GitHub è verde.

Altri comandi: **`/sincronizza`** (aggiornarsi a metà lavoro), **`/integra`** (unire le pull request aperte), **`/stato`** (chi sta cambiando cosa). A inizio sessione Claude riceve lo stato del repository e sincronizza prima di consegnare.

## Cosa succede quando lavorate nello stesso momento

| Situazione | Cosa fa Claude |
|---|---|
| Avete cambiato file o funzioni diverse | Unisce da solo e fa i test. Non chiede nulla. |
| Avete cambiato la stessa funzione, la stessa scena o la stessa meccanica | Legge lo scopo delle modifiche e scrive una versione che le contiene tutte. Lo riporta in una riga. |
| Le modifiche si contraddicono (due regole opposte per la stessa cosa) | Si ferma, propone una soluzione che conserva il più possibile di tutte e chiede conferma. È l'unico caso in cui chiede. |
| Nessun conflitto Git, ma una modifica usa ciò che un altro ha cambiato | `npm run confronto` lo segnala; Claude rilegge i pezzi e i test verificano l'insieme. |
| Una scena di Godot (`.tscn`) cambiata da due | Non si unisce il testo alla cieca: si riaprono le versioni e si controlla che nodi, segnali e risorse di entrambi ci siano ancora. |

Per ridurre le sovrapposizioni: il codice è diviso per area e per sistema (`docs/ARCHITETTURA.md`), il codice nuovo va in file nuovi, le scene restano piccole con la logica negli script, e `project.godot` ed `export_presets.cfg` sono contratti da annunciare.

## Le protezioni

1. **Claude Code** (`.claude/settings.json`, `tools/hooks/guard-git.js`): blocca commit e merge su `main`, push verso `main`, force push; chiede conferma prima di comandi che scartano lavoro.
2. **Git sul vostro computer** (`.githooks/`): le stesse regole anche se usate Git a mano; prima del push controlli veloci (`tools/controlli-radice.js` e controlli della PWA).
3. **GitHub** (protezione di `main`): pull request obbligatoria, verifica obbligatoria sul risultato dell'unione, niente force push né cancellazione, nemmeno per il proprietario.

## La verifica su GitHub

Il controllo `verifica` raccoglie l'esito di più aree (dettaglio in `docs/TEST.md` e in `.github/workflows/verifica.yml`): **radice** (sempre), **PWA** (se cambia `legacy-pwa/`), **Godot** (se cambia il progetto, dalla tappa M2).
Il riepilogo del lavoro mostra cosa è stato eseguito e cosa saltato: un'area saltata perché non toccata non nasconde errori. Le modifiche solo a Godot non rifanno i test della PWA e viceversa.

## Domande frequenti

**Dove trovo la PWA da provare?** Non serve più: è obsoleta e non si aggiorna (era la base da cui è nata l'app). Se proprio serve consultarla: <https://pelandro.github.io/pixel-ultimate/>, che GitHub pubblica da sola (workflow `pwa-pages.yml`) quando una modifica di `legacy-pwa/` entra in `main` con la verifica verde. Per provare un ramo: `cd legacy-pwa && npm run build` crea `legacy-pwa/dist/ultimate-frisbee.html`, e ogni verifica che tocca la PWA lo allega tra gli «Artifacts».

**Se consegniamo nello stesso momento?** Le pull request si mettono in fila da sole: entra per prima la prima che ha la verifica verde; le altre restano «indietro» e il lavoro **Aggiorna rami** porta `main` dentro il loro ramo e rilancia la verifica sul risultato (così si prova la combinazione); se è verde entrano da sole.
Se due lavori toccano le stesse righe c'è un conflitto: il bot non tocca nulla e scrive un commento; chi ha aperto la pull request dice a Claude `/sincronizza` e poi si riprende da sola.

**La pagina della PWA non si aggiorna.** Aspetta qualche minuto. Poi guarda in **Actions** l'ultima esecuzione di «Pubblica la PWA»: se dice «saltata» per Pages, attiva **Settings › Pages › Source: GitHub Actions** e rilancia con **Run workflow** (da `main`).

**Posso modificare `main` per una correzione al volo?** No: anche una riga passa da un ramo e da una pull request.

**La verifica su GitHub è rossa.** La pull request non entra. Apri il ramo, di' a Claude «la verifica è fallita, sistemala»: legge l'esito e corregge.

**La migrazione a Godot entra in `main`?** Solo con la revisione e l'autorizzazione del proprietario (regola 8 di `CLAUDE.md`).
