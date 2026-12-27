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
	var wifi := TemaPixel.pulsante("1vs1 Wi-Fi", "sec")
	wifi.name = "duello_wifi"
	wifi.custom_minimum_size.x = 168
	_gioca.get_parent().add_child(wifi)
	wifi.pressed.connect(_duello_wifi)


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


## Indietro di Android con il Duello aperto fa quello che fa il suo «Indietro»: prima usciva da Eventi, saltando la stanza.
func indietro_android() -> bool:
	var sala: Node = get_node_or_null("DuelloWifi")
	if sala == null:
		return super.indietro_android()
	sala.esci.pressed.emit()
	return true


func _duello_wifi() -> void:
	if _gioca.disabled or has_node("DuelloWifi"):
		return
	var sala := preload("res://app/schermate/duello_wifi.gd").new()
	sala.name = "DuelloWifi"
	sala.rose = [_rosa_a.duplicate(true), _rosa_b.duplicate(true)]
	sala.scelte = scelte.duplicate()
	add_child(sala)
