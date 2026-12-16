extends SceneTree
## Esecutore dei test del progetto. Uso (dalla radice, dopo `godot --headless --path . --import`):
##   godot --headless --path . --script res://tests/esegui.gd -- --livello=pr [--area=app,progetto] [--junit=rapporto.xml] [--elenco]
## Trova tests/**/test_*.gd, li esegue per livello e area, stampa «[OK] nome: valore (nota)», scrive a fine corsa che cosa è stato
## SALTATO e perché (un controllo saltato non si nasconde mai) e esce con 0 solo se tutto è passato.

const LIVELLI: Array[String] = ["rapido", "pr", "completo"]

var _livello: String = "pr"
var _aree: Array[String] = []
var _junit: String = ""
var _solo_elenco: bool = false


func _initialize() -> void:
	ReteApp.collegata = true   # le prove non usano mai il database vero: i servizi restano senza rete anche quando si apre il titolo
	RegistroRiconoscimenti.percorso = "user://prova_riconoscimenti/registro.json"   # le prove non toccano i badge veri
	RegistroPremi.percorso = "user://prova_premi/premi.json"
	Salvataggi.elimina(RegistroPremi.percorso)
	var codice: int = await _esegui()
	quit(codice)


func _esegui() -> int:
	if not _leggi_argomenti():
		return 2
	var file: Array[String] = []
	_cerca("res://tests", file)
	file.sort()
	var tot: int = 0
	var male: int = 0
	var saltati: Array[String] = []
	var controlli_saltati: Array[String] = []   # i controlli che un test ha dichiarato di non poter fare (Collaudo.salta)
	var suite: Array[Dictionary] = []   # per il rapporto JUnit: {file, risultati, saltati, secondi}
	print("Livello: %s%s." % [_livello, "" if _aree.is_empty() else ", aree: " + ", ".join(_aree)])
	for percorso in file:
		var script: Variant = load(percorso)
		if script == null or not (script is GDScript) or not (script as GDScript).can_instantiate():
			print("\n== %s\n  [NO] il file di test non si carica (errore di sintassi o di tipo: vedi sopra)" % percorso)
			tot += 1
			male += 1
			suite.append({"file": percorso, "risultati": [{"nome": "caricamento", "ok": false, "valore": "il file non si carica", "nota": ""}]})
			continue
		var t: Collaudo = (script as GDScript).new() as Collaudo
		if t == null:
			print("\n== %s\n  [NO] il file di test deve estendere Collaudo" % percorso)
			tot += 1
			male += 1
			continue
		t.albero = self
		var motivo: String = _motivo_salto(t)
		if not motivo.is_empty():
			saltati.append("%s (%s): %s" % [percorso.trim_prefix("res://"), t.area(), motivo])
			continue
		if _solo_elenco:
			print("  %s  (area %s, livello %s)" % [percorso.trim_prefix("res://"), t.area(), t.livello()])
			continue
		print("\n== %s  (area %s, livello %s)" % [percorso.trim_prefix("res://"), t.area(), t.livello()])
		RegolePwa.solo_pwa = percorso.contains("/tests/parita/")   # i test di parita' provano la PWA: le novita' dell'app si fermano
		var inizio_ms: int = Time.get_ticks_msec()
		for m in (script as GDScript).get_script_method_list():
			var nome: String = m["name"]
			if nome.begins_with("test_"):
				await t.call(nome)
		var secondi: float = (Time.get_ticks_msec() - inizio_ms) / 1000.0
		for r in t.risultati:
			tot += 1
			if not r["ok"]:
				male += 1
			print("  [%s] %s: %s%s" % ["OK" if r["ok"] else "NO", r["nome"], r["valore"], "" if r["nota"] == "" else "  (%s)" % r["nota"]])
		for s in t.saltati:
			print("  [--] %s: saltato (%s)" % [s["nome"], s["motivo"]])
			controlli_saltati.append("%s: %s (%s)" % [percorso.trim_prefix("res://"), s["nome"], s["motivo"]])
		if t.risultati.is_empty() and t.saltati.is_empty():
			print("  [NO] nessun controllo registrato: un file di test senza controlli non prova nulla")
			tot += 1
			male += 1
		suite.append({"file": percorso, "risultati": t.risultati, "saltati": t.saltati, "secondi": secondi})
	print("\n=== Riepilogo ===")
	print("  %d controlli superati su %d" % [tot - male, tot])
	for s in saltati:
		print("  saltato: " + s)
	if saltati.is_empty():
		print("  nessun file di test saltato")
	for s in controlli_saltati:
		print("  controllo saltato: " + s)
	if not _junit.is_empty():
		_scrivi_junit(suite)
	return 1 if male > 0 or (tot == 0 and not _solo_elenco) else 0


func _motivo_salto(t: Collaudo) -> String:
	var l: String = t.livello()
	if not LIVELLI.has(l):
		return "livello «%s» sconosciuto" % l
	if LIVELLI.find(l) > LIVELLI.find(_livello):
		return "serve il livello %s (si esegue %s)" % [l, _livello]
	if not _aree.is_empty() and not _aree.has(t.area()):
		return "l'area non è tra quelle toccate"
	return ""


func _leggi_argomenti() -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--livello="):
			_livello = a.trim_prefix("--livello=")
		elif a.begins_with("--area="):
			for x in a.trim_prefix("--area=").split(",", false):
				_aree.append(x)
		elif a.begins_with("--junit="):
			_junit = a.trim_prefix("--junit=")
		elif a == "--elenco":
			_solo_elenco = true
		else:
			printerr("Argomento sconosciuto: " + a)
			return false
	if not LIVELLI.has(_livello):
		printerr("Livello sconosciuto: %s (rapido, pr o completo)" % _livello)
		return false
	return true


func _cerca(cartella: String, fuori: Array[String]) -> void:
	var d: DirAccess = DirAccess.open(cartella)
	if d == null:
		return
	for sotto in d.get_directories():
		_cerca(cartella.path_join(sotto), fuori)
	for f in d.get_files():
		if f.begins_with("test_") and f.ends_with(".gd"):
			fuori.append(cartella.path_join(f))


func _scrivi_junit(suite: Array[Dictionary]) -> void:
	var out: String = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<testsuites>\n"
	for s in suite:
		var rs: Array = s["risultati"]
		var kk: int = 0
		for r in rs:
			if not r["ok"]:
				kk += 1
		var sal: Array = s.get("saltati", [])
		out += "  <testsuite name=\"%s\" tests=\"%d\" failures=\"%d\" skipped=\"%d\" time=\"%.2f\">\n" % [(s["file"] as String).xml_escape(), rs.size() + sal.size(), kk, sal.size(), float(s.get("secondi", 0.0))]
		for r in rs:
			out += "    <testcase classname=\"%s\" name=\"%s\"" % [(s["file"] as String).xml_escape(), (r["nome"] as String).xml_escape()]
			if r["ok"]:
				out += "/>\n"
			else:
				out += ">\n      <failure message=\"%s\"/>\n    </testcase>\n" % (r["valore"] as String).xml_escape(true)
		for x in sal:
			out += "    <testcase classname=\"%s\" name=\"%s\">\n      <skipped message=\"%s\"/>\n    </testcase>\n" % [(s["file"] as String).xml_escape(), (x["nome"] as String).xml_escape(), (x["motivo"] as String).xml_escape(true)]
		out += "  </testsuite>\n"
	out += "</testsuites>\n"
	var f: FileAccess = FileAccess.open(_junit, FileAccess.WRITE)
	if f == null:
		printerr("Non riesco a scrivere il rapporto JUnit in " + _junit)
		return
	f.store_string(out)
