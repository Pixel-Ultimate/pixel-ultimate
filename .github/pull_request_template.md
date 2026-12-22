## Cosa cambia
<!-- In due o tre righe, dal punto di vista di chi gioca (o di chi sviluppa, se è un cambiamento interno). -->

## Area e file toccati
<!-- Area (A motore · B grafica e interfaccia · C carriera e modalità · D dati · E online · F infrastruttura) e file principali. `npm run confronto` lo produce. -->
- Area:
- Funzionalità (riga di `docs/MATRICE-PARITA-FUNZIONALE.md`, se c'è):

## Contratti toccati
<!-- Spunta ciò che questa modifica cambia; se nulla, lascia vuoto. L'elenco è in docs/CONTRATTI.md. -->
- [ ] Salvataggi (`SALVATAGGIO_V`, campi di `StatoCarriera`/`GiocatoreSim`, migrazioni, file campione)
- [ ] Stato e ganci del motore (`StatoPartita`, `GanciPartita`, `GiocatoreSim`)
- [ ] Statistiche e pesi dell'Overall (`KEYS`, `ROLE_W`) o altre costanti di bilanciamento
- [ ] Formato dei dati (`dati/json/`, `DATI_V`)
- [ ] Firebase (percorsi, formato dei dati online, `firebase/database.rules.json`)
- [ ] `project.godot`, autoload, mappa degli input, `export_presets.cfg`
- [ ] Schermate o navigazione (elenco delle schermate, scene condivise, tema)
- [ ] Workflow o strumenti di CI (`.github/workflows/`, `tools/`)

## Parità con la PWA
<!-- Solo se la modifica porta o cambia una funzionalità della PWA. Livelli P0-P5 in docs/TEST.md. -->
- [ ] Riga della matrice aggiornata (stato e verifica)
- [ ] Riferimenti di parità rigenerati o confrontati (se tocca il motore o i dati)
- [ ] Differenze volute o difetti trovati scritti in `docs/DIFFERENZE-NOTE.md`

## Verifiche
<!-- Scrivi cosa è stato eseguito E cosa è stato saltato, con il motivo (lo riporta il riepilogo di `npm test`). -->
- [ ] `npm test` superato in locale (livello: pr / rapido / completo)
- [ ] Salvataggi: nessun formato cambiato, oppure migrazione e campione aggiunti
- [ ] Efficienza: rispettate le regole di `CLAUDE.md` (sezione «Efficienza»); se tocca avvio, caricamenti, partita o grafica del campo, misura prima/dopo qui sotto
- [ ] Modifica grafica: anteprima visiva allegata
- [ ] Provato a mano (dire cosa e su quale dispositivo)
