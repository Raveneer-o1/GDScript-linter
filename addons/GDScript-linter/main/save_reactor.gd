@tool
extends RefCounted

var _plugin: Plugin

const AutoFixer = preload("./auto_fixer.gd")
const Rule = preload("../linter/rule.gd")
const Plugin = preload("../plugin.gd")

func _init(plugin: Plugin) -> void:
	_plugin = plugin
	plugin.resource_saved.connect(_on_file_saved)

func _on_file_saved(res: Resource) -> void:
	if not _plugin or res is not Script:
		return
	
	if _plugin.root_node.auto_fixer.ignore_manager. \
			is_file_in_ignored_directory(res.resource_path):
		return
	
	var script := res as Script
	var modified := false
	
	for r in _plugin.root_node.linter.get_rules():
		if _work_on_rule(r, script):
			modified = true
	
	if not modified:
		return
	if EditorInterface.get_script_editor().get_current_script() != script:
		return
	
	_reload_script(
		EditorInterface.get_script_editor().get_current_editor().get_base_editor(),
		script.source_code,
	)

func _work_on_rule(r: Rule, script: Script) -> bool:
	var fixer := _plugin.root_node.auto_fixer
	match r.get_severity():
		Plugin.SEVERITY_AUTO_FIX:
			fixer.fix_script(script, r)
			return true
		Plugin.SEVERITY_ERROR:
			_report_rule_violations(script, r)
	return false

func _report_rule_violations(script: Script, rule: Rule) -> void:
	var setting = _plugin.root_node.linter._get_editor_setting(rule)
	for v in rule.get_violations(script, setting):
		push_error(v.get("description", "Violating rule treated as error"))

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
