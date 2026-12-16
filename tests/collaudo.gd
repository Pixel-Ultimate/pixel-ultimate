class_name Collaudo
extends RefCounted
## Base di ogni file di test (tests/**/test_*.gd). Un file di test estende Collaudo, dichiara area e livello e ha uno o più metodi `test_*`
## che chiamano ok(), uguale() o vicino(). L'esecutore (tests/esegui.gd) li trova, li esegue e scrive il rapporto.
## Perché non GUT o gdUnit4: la suite da portare è fatta di controlli con valori e bande attese («[OK] nome: valore (nota)»), non di
## asserzioni xUnit, e così non dipendiamo dalla compatibilità di un componente esterno a ogni versione di Godot (docs/TEST.md).

## L'albero della scena, per i test che istanziano scene o aspettano fotogrammi.
var albero: SceneTree
## I controlli registrati da questo file: {nome, ok, valore, nota}.
var risultati: Array[Dictionary] = []
## I controlli che non si sono potuti fare, con il motivo: {nome, motivo}. Non contano come superati e non si nascondono (riepilogo e rapporto JUnit).
var saltati: Array[Dictionary] = []


## Area del test (come in tests/aree.json): serve a eseguire solo ciò che riguarda i file cambiati.
func area() -> String:
	return "generale"


## Livello minimo in cui il test gira: «rapido» (sempre), «pr» (pull request) o «completo» (prima di un rilascio, dopo modifiche al motore).
func livello() -> String:
	return "rapido"


## Un controllo con esito vero o falso. `valore` è ciò che è stato misurato, `nota` la fascia o la spiegazione.
func ok(nome: String, condizione: bool, valore: String = "", nota: String = "") -> void:
	risultati.append({"nome": nome, "ok": condizione, "valore": valore, "nota": nota})


## Un controllo che in questa corsa non si puo' fare (per esempio manca qualcosa che di solito c'e'). Non e' un successo: si riporta come saltato, con il motivo.
func salta(nome: String, motivo: String) -> void:
	saltati.append({"nome": nome, "motivo": motivo})


## Uguaglianza STRETTA: anche il tipo deve coincidere (1 e 1.0 sono diversi). È voluto: nel porting dei dati, un intero che
## diventa decimale dopo la lettura di un JSON è un errore da vedere subito (docs/PIANO-MIGRAZIONE-GODOT.md, Appendice A).
func uguale(nome: String, atteso: Variant, ottenuto: Variant, nota: String = "") -> void:
	var giusto: bool = typeof(atteso) == typeof(ottenuto) and atteso == ottenuto
	var valore: String = str(ottenuto) if giusto else "ottenuto %s, atteso %s" % [var_to_str(ottenuto), var_to_str(atteso)]
	ok(nome, giusto, valore, nota)


## Uguaglianza numerica con tolleranza (per i valori in virgola mobile).
func vicino(nome: String, atteso: float, ottenuto: float, tolleranza: float = 1e-9, nota: String = "") -> void:
	var giusto: bool = absf(atteso - ottenuto) <= tolleranza
	var valore: String = str(ottenuto) if giusto else "ottenuto %s, atteso %s (tolleranza %s)" % [ottenuto, atteso, tolleranza]
	ok(nome, giusto, valore, nota)


## Per le prove di partita che non riguardano i Primi passi: il giocatore li ha gia' fatti (il file e' di prova, non quello vero).
func primi_passi_gia_fatti() -> void:
	PrimiPassi.percorso = "user://prova_senza_primi.json"
	PrimiPassi.fatti = []
	PrimiPassi.spento = true
	PrimiPassi.salva()


## I fumetti della carriera risultano gia' visti: per le prove delle schermate che non riguardano i fumetti (la loro prova e' tests/integrazione/test_consigli_app.gd).
func fumetti_gia_visti(sv: StatoCarriera) -> void:
	var visti: Dictionary = {}
	for k in Consigli.TIPS:
		visti[k] = 1
	sv.d["tips"] = visti


func fallite() -> int:
	var n: int = 0
	for r in risultati:
		if not r["ok"]:
			n += 1
	return n
