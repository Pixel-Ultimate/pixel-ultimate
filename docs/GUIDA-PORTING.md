# Guida al porting JavaScript → GDScript

Come si porta il codice della PWA (`legacy-pwa/src/`) in Godot **senza cambiare i risultati**. Le regole sotto sono state **misurate** (tappa M3, 28/11/2026) e quelle verificabili le controlla `tools/controlli.js`. Riassunto nell'Appendice A del piano.

## Il metodo

1. Leggi il modulo JavaScript, la sua sezione in `legacy-pwa/docs/CONTRATTI.md` e la riga di `docs/MATRICE-PARITA-FUNZIONALE.md`.
2. Porta **funzione per funzione**: stessi nomi in `snake_case`, stesse costanti, stesso ordine dei calcoli e delle estrazioni casuali. In testa a ogni funzione `## PWA: nomeFunzione (file.js)`.
3. Aggiungi il caso in `tools/parita/genera.js` (la PWA produce i valori attesi con semi fissi) e il test in `tests/parita/`.
4. `node tools/parita/genera.js`, poi `npm test`. Un difetto della PWA non si corregge durante il porting: si annota in `docs/DIFFERENZE-NOTE.md`.

## Le trappole (misurate)

| # | JavaScript | GDScript | Perché |
|---|---|---|---|
| 1 | `a / b` tra interi dà un decimale | dichiara `float`, scrivi `1.0` | in GDScript `3/2 == 1` |
| 2 | `Math.round(x)` | `Js.arrotonda(x)` | `round()` di Godot manda -2.5 a -3, JavaScript a -2 |
| 3 | `x\|0`, `>>>`, `Math.imul` | `Js.int32`, `Js.uint32`, `Js.imul` | gli interi di GDScript sono a 64 bit |
| 4 | `hashStr` | `Js.hash_str` | lavora sulle unità UTF-16, come `charCodeAt` |
| 5 | `Math.random`, `mulberry32` | un `Rng` passato (`prossimo`, `intervallo`, `scegli`, `normale`) | stesse estrazioni nello stesso ordine; mai `randf()` |
| 6 | `Array.sort(cmp)` | `Js.ordina_stabile(lista, cmp)` | `sort_custom` non è stabile: a parità l'ordine cambierebbe |
| 7 | **`Math.hypot(a,b)`** (nella PWA `hyp`) | **`MathJs.hypot(a,b)`** | V8 normalizza e usa la somma di Kahan: **diverso da `sqrt(a*a+b*b)` nel 37% dei casi**. Anche `Vector2.length()`/`distance_to()` sono diversi |
| 8 | `Math.sin cos atan2 exp log pow asin acos`, `**` | `MathJs.sin` ecc. | V8 usa fdlibm: le funzioni di Godot (libreria C, diversa su ogni telefono) differiscono nel 2-13% dei casi |
| 9 | costanti decimali lunghe (più di 15 cifre o esponenti) | costruite dai bit (come `MathJs._K`) | Godot legge male alcune costanti lunghe (es. `9.33263618503218878990e-302`); i decimali corti come `0.85` o `12.34` li legge giusti (0 errori su 38.198 provati) |
| 10 | numeri nei file JSON | nei riferimenti: bit esatti (`f:<esadecimale>`, `Riferimenti.carica`) | il lettore JSON di Godot sbaglia l'ultimo bit in circa un decimale su cinque (35.973 su 200.000). **Vale anche per i salvataggi** (tappa M8) |
| 11 | dentro una classe, una funzione chiamata `atan`, `sin`… | chiama `MathJs.atan(...)` per esteso | GDScript sceglie la funzione **globale** di Godot: è stato l'ultimo errore trovato in `atan2` |
| 12 | `x \|\| 0`, `x ?? y`, `undefined` | scrivi il caso esplicito, `dict.get(k, predefinito)` | in GDScript array e dizionari vuoti sono falsi, in JavaScript no |
| 13 | chiavi degli oggetti JavaScript | ordina come JavaScript dove l'ordine conta | JavaScript mette prima le chiavi numeriche in ordine crescente |
| 14 | lambda che modificano variabili esterne | usa un array o un oggetto | GDScript copia le variabili locali catturate |
| 15 | `toFixed`, `localeCompare`, date in ora italiana | funzioni dedicate (dalla tappa in cui servono) | regole diverse da Godot |

### Trappole incontrate nel porting del motore (tappa M4)

- **Le lambda di GDScript catturano le variabili locali per valore**: riassegnare una variabile catturata dentro la lambda non la cambia fuori. Si lavora in place (`lista.clear(); lista.append_array(...)`). Esempio: `heroAssign`, dove `free.sort(...)` di JavaScript riordina la lista stessa e i pareggi dei pick successivi dipendono da quell'ordine.
- **`Array.sort(() => Math.random() - 0.5)` di V8 non e' un rimescolamento qualsiasi**: la sequenza di estrazioni dipende dall'algoritmo (ordinamento per inserzione binaria sotto le 22 voci, con la corsa iniziale). `Superpoteri.hero_rand` lo riproduce.
- **`undefined` e `null` sono la stessa cosa in Godot**: un campo creato a meta' partita nella PWA (`G.ezUsed`, `p.sx`...) e' `Variant = null` nella classe di stato; i campi sempre presenti sono tipizzati. Il confronto dello stato omette i `null`.
- **`||` e `&&` di JavaScript restituiscono un valore, quelli di GDScript un booleano**; `[]` e `{}` sono veri in JavaScript e falsi in GDScript (`if lista:`). Si scrivono i controlli per esteso (`is_empty()`, `!= null`).
- **Dizionari con giocatori come chiavi** (`Map` della PWA: `f.lnm`, `c.fool`, le mappe di `playRead`): `Dictionary` con chiavi oggetto (identita'). I dizionari con chiavi di testo numeriche (`pb.follow[p.id]`) usano chiavi intere. Le voci della rosa avversaria (Dictionary) si confrontano per identita' con `is_same`, mai con `==` (che confronta il contenuto).
- **Le chiavi dei dizionari di stato sono in `snake_case`** come i campi (`stageT` → `stage_t`, `readyR` resta com'e' nelle tabelle generate degli schemi); `trait` si chiama `tratto` (parola riservata).
- **Indici**: un numero letto da un file o da uno stato esportato e' sempre un decimale; si usa `int(x)` negli indici e nei contatori che servono a scegliere un elemento.
- **Il clone dei superpoteri** eredita dal giocatore vero (`Object.create`): in Godot e' un `GiocatoreSim` che ne copia i campi e si riallinea a ogni fotogramma (`frz`, `hx`); nello stato esportato ha solo i campi propri.
- **Sistemi e riferimenti**: ogni sistema (`motore/sistemi/`) tiene un riferimento a `MatchSim` che a sua volta li possiede; a fine partita `MatchSim.chiudi()` rompe il ciclo. `MatchSim.t` non si sostituisce mai (i sistemi ne tengono un alias): si svuota e si riempie.

## Trappole viste nella tappa M5 (partita giocata)

- **L'interfaccia della PWA scrive nello stato**: gestori dei tocchi, `HOOKS.toast` (chi prende in tuffo resta a terra: `p.dv`), il replay (allunga `G.banner.t`), l'indicatore del pull (`pm`, fuori da G). In Godot queste parti stanno in `motore/comandi/`, mai nella grafica. Prima di portare un file di `20-ui/` si cercano le scritture `G.x=` e `p.x=`.
- **Caso della grafica**: nella PWA polvere, scintille e `diveAir` consumano `Math.random`, che è il generatore della partita. In Godot no (`docs/DIFFERENZE-NOTE.md`, D-01). I riferimenti della partita giocata si generano quindi con il disegno spento (`tools/parita/comandi-pwa.js`).
- **Nomi con il trattino basso**: `f._duel` resta `_duel` (lo stato si confronta anche nei nomi); `null` e `{}` non sono la stessa cosa nello stato (`p.b` dopo `restoreForm` è `null`).
- **`G.high`** vale `false`, `0`, `1` o `true` (pulsanti, dita, doppio tocco): in Godot è un `Variant`, non un `bool`; `planThrow` lo legge come vero o falso.
- **Campi creati dall'interfaccia** (`G.paused`, `G.zoomHold`, `G.recorded`): nascono `null` in `StatoPartita`, come `undefined` nella PWA, altrimenti lo stato delle partite simulate cambierebbe.

## Cosa controlla `tools/controlli.js` nel motore (`motore/`, `dominio/`)

- niente `sin cos tan asin acos atan atan2 exp log pow round hypot`, `**`, `.distance_to`, `.angle`, `.sort`, `.sort_custom` di Godot;
- niente decimali lunghi scritti nel codice (anche in `nucleo/`);
- niente `Node`, `Input`, `OS`, `FileAccess`, `Time`, `randf`… (logica pura).

## Note sui riferimenti

- Si generano su **x86-64** (come la CI di GitHub): su un processore ARM il compilatore di Node potrebbe fondere moltiplicazioni e somme e cambiare l'ultimo bit.
- `node tools/parita/genera.js --verifica` controlla che i file salvati siano ancora quelli che la PWA produce.
- `MathJs` porta V8 12.4 (Node 22). Se la PWA venisse provata con un altro motore JavaScript, i valori di riferimento restano quelli di V8.
