class_name ImpFinta
extends Node
## Le impostazioni finte per le prove: stessa interfaccia di `ServizioImpostazioni` (ottieni, imposta) senza toccare i file dell'utente.

var valori: Dictionary = {"statistiche": false, "stat_scelta": false}


func ottieni(nome: String) -> Variant:
	return valori.get(nome)


func imposta(nome: String, v: Variant) -> void:
	valori[nome] = v
