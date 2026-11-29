@tool
extends RefCounted

var _plugin: Plugin

const AutoFixer = preload("./auto_fixer.gd")
const Plugin = preload("../plugin.gd")

func _init(plugin: Plugin) -> void:
	_plugin = plugin
	plugin.resource_saved.connect(_on_file_saved)

func _on_file_saved(res: Resource) -> void:
	if not _plugin:
		return
	if res is not Script:
		return
	var script := res as Script
	var fixer := _plugin.root_node.auto_fixer
	for r in _plugin.root_node.linter.get_rules():
		if r.get_severity() == Plugin.SEVERITY_AUTO_FIX:
			fixer.fix_script(script, r)
	EditorInterface.get_script_editor().reload_open_files()
	EditorInterface.edit_script(script)
