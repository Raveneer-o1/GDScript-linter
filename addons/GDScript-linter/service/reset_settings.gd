@tool
extends EditorScript

const Plugin := preload("../plugin.gd")

const SETTINGS_NAME = "plugin/style_guide/"

func _run() -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	for prop in editor_settings.get_property_list():
		var p_name := prop["name"] as String
		if _should_erase(p_name):
			editor_settings.erase(p_name)
	

func _should_erase(p_name: String) -> bool:
	if p_name.begins_with(Plugin.PLUGIN_SETTINGS): return true
	if p_name.begins_with(Plugin.SEVERITY_SETTINGS): return true
	return false
