class_name SchermataEventi
extends SchermataPartitaVeloce
## Il percorso storico resta valido, anche entrando direttamente nella scena.


var _verificando := false


func _ready() -> void:
	var amm := UtAmministrazione.new(UtApp.online)
	var autorizzato := await amm.verifica_accesso()
	if not is_inside_tree():
		return
	if not autorizzato:
		costruisci("Eventi")
		corpo.add_child(TemaPixel.etichetta("Accesso riservato agli amministratori. Verifica la connessione e il codice.", 16, TemaPixel.INK))
		return
	_prepara_schermata("Eventi")


func _avvia() -> void:
	if _verificando or _gioca == null or _gioca.disabled:
		return
	_verificando = true
	var selezione := scelte.duplicate()
	var amm := UtAmministrazione.new(UtApp.online)
	var autorizzato := await amm.verifica_accesso()
	if not is_inside_tree():
		return
	if not autorizzato:
		Navigazione.apri("res://app/main.tscn")
		return
	_verificando = false
	if _gioca.disabled or selezione != scelte:
		return
	_avvia_veloce(true)
