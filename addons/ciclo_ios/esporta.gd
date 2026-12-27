@tool
extends EditorExportPlugin
## All'esportazione per iOS aggiunge ciclo_ios.cpp al progetto Xcode (Godot lo mette in dummy.cpp): e' il modo previsto da Godot per avere codice nativo senza
## ricompilare il motore. Perche' serve sta scritto in testa a ciclo_ios.cpp.

const CODICE: String = "res://addons/ciclo_ios/ciclo_ios.cpp"


func _get_name() -> String:
	return "CicloIos"


func _export_begin(caratteristiche: PackedStringArray, _debug: bool, _percorso: String, _opzioni: int) -> void:
	if not caratteristiche.has("ios"):
		return
	var testo: String = FileAccess.get_file_as_string(CODICE)
	if testo.is_empty():
		push_error("ciclo_ios.cpp non si legge: l'app iOS non avrebbe la protezione dalle interruzioni")
		return
	add_apple_embedded_platform_cpp_code(testo)
