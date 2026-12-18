class_name CalcoliPronti
extends ArchivioCalcoli
## Calcoli deterministici preparati durante la build: le tabelle più grandi, la mappa dei giovani, le forze dei club di Partita veloce e Torneo (stagione 1) e il catalogo dei
## giocatori veri di Ultimate Team. Dipendono solo da dati e codice, ma in GDScript costano secondi su un telefono: sono le rose di
## tutti i club, con le statistiche ricavate dall'Overall. Le build di Android e iOS li calcolano dopo l'importazione
## (tools/calcoli-pronti.gd) e li mettono nel pacchetto accanto a build_info.json. Il gioco li usa solo se portano lo stesso commit
## della build e le stesse regole; senza file, con un commit diverso o in sviluppo (commit «locale») calcola come sempre.
## Non sono salvataggi: stanno in res://, nel pacchetto, e si leggono soltanto (docs/CONTRATTI.md, «Calcoli pronti»).

const FORZE: String = "forze_qm.bin"
const CATALOGO: String = "catalogo_ut.bin"


## Calcola e scrive i file con il commit di build_info.json. Le forze usano la stagione 1, come Partita veloce fuori dalla carriera.
static func genera(commit: String, cartella: String = CARTELLA) -> Error:
	# Leggi sempre le fonti originali per generare una nuova build.
	for nome: String in TABELLE:
		var dati: Dictionary = Dati.leggi_json(nome)
		if dati.is_empty():
			return ERR_FILE_CORRUPT
		var esito: Error = _scrivi(cartella + nome + ".bin", commit, dati)
		if esito != OK:
			return esito
	var mappa: Dictionary = Precocita.calcola(Dati.italia(), Dati.generazione()["nomi"])
	var errore: Error = _scrivi(cartella + GIOVANI, commit, mappa)
	if errore != OK:
		return errore
	Precocita.pubblica(mappa, Precocita.revisione)
	var forze_club: Dictionary = {}
	for nome: String in Mondo.all_clubs(StatoCarriera.new()):
		forze_club[nome] = Mondo.q_power(nome, 1)
	errore = _scrivi(cartella + FORZE, commit, forze_club)
	if errore != OK:
		return errore
	return _scrivi(cartella + CATALOGO, commit, CarteUt.catalogo())


## Le forze preparate per questo commit ({club: forza con i decimali}), oppure {}. Senza commit: quello della build.
static func forze(commit: String = "", cartella: String = CARTELLA) -> Dictionary:
	var valore: Variant = leggi(cartella + FORZE, commit)
	return valore if valore is Dictionary else {}


## Il catalogo preparato per questo commit (lo stesso di CarteUt.catalogo()), oppure []. Senza commit: quello della build.
static func catalogo(commit: String = "", cartella: String = CARTELLA) -> Array:
	var valore: Variant = leggi(cartella + CATALOGO, commit)
	return valore if valore is Array else []


## store_var conserva i tipi (interi, decimali esatti, dizionari): il valore riletto è identico a quello calcolato.
static func _scrivi(percorso: String, commit: String, valore: Variant) -> Error:
	DirAccess.make_dir_recursive_absolute(percorso.get_base_dir())
	var f: FileAccess = FileAccess.open_compressed(percorso, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		return FileAccess.get_open_error()
	f.store_var({"formato": FORMATO, "commit": commit, "solo_pwa": RegolePwa.solo_pwa, "valore": valore})
	f.close()
	return OK
