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
			#print(r.get_rule_name())
			fixer.fix_script(script, r)
	if EditorInterface.get_script_editor().get_current_script() != script:
		return
	_reload_script(
		EditorInterface.get_script_editor().get_current_editor().get_base_editor(),
		script.source_code,
	)
	#EditorInterface.get_script_editor().reload_open_files()
	#EditorInterface.edit_script(script)

func _reload_script(text_edit: CodeEdit, source_code: String) -> void:
	var column := text_edit.get_caret_column()
	var row := text_edit.get_caret_line()
	var scroll_position_h := text_edit.get_h_scroll_bar().value
	var scroll_position_v := text_edit.get_v_scroll_bar().value

	text_edit.text = source_code
	text_edit.set_caret_line(row)
	text_edit.set_caret_column(column)
	text_edit.scroll_horizontal = scroll_position_h
	text_edit.scroll_vertical = scroll_position_v

	text_edit.tag_saved_version()
