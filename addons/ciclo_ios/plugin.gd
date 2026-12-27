@tool
extends EditorPlugin
## Solo per l'editor e l'esportazione: registra EsportaCicloIos. Il gioco non usa questa cartella (e' esclusa dal pacchetto in export_presets.cfg).

const Esporta = preload("res://addons/ciclo_ios/esporta.gd")

var _esporta: EditorExportPlugin


func _enter_tree() -> void:
	_esporta = Esporta.new()
	add_export_plugin(_esporta)


func _exit_tree() -> void:
	remove_export_plugin(_esporta)
	_esporta = null
