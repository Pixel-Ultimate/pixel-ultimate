extends Collaudo
## Gli omini delle scene si disegnano su piu' processori insieme (AtletiInParallelo). In Godot 4.7 un'operazione con operandi senza tipo, eseguita per la prima volta da due processori
## nello stesso istante, ferma l'app con il segnale 11: era l'arresto dei due rapporti da iPhone. Qui si ripete quella prima volta centinaia di volte, in un processo a parte.
## E' una questione di tempi: con il codice di prima succedeva circa una volta ogni tre o quattro prove da 40 secondi. Un verde solo non e' una garanzia; per questo gira ogni notte.

const SECONDI: int = 40


func area() -> String:
	return "app"


func livello() -> String:
	return "completo"


func test_prima_volta_su_piu_processori() -> void:
	var uscita: Array = []
	var esito: int = OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "tests/gara_omini.gd", "--", str(SECONDI)], uscita, true)
	var detto: String = str(uscita[0]) if not uscita.is_empty() else ""
	ok("otto processi disegnano insieme la prima volta e nessuno si ferma", esito == 0 and detto.contains("giri "), "uscita %d: %s" % [esito, detto.right(400)])
