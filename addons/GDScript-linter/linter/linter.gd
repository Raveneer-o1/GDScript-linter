@tool
extends Node

#const _IGNORE = ["addons"]

const Plugin = preload("../plugin.gd")
const Rule = preload("rule.gd")

func get_rules_list() -> Array[String]:
	var result: Array[String]
	for c in get_children():
		if c is Rule:
			result.append(c.get_rule_name())
	return result

func _init_rules() -> void:
	const FOLDER = Plugin.PLUGIN_FOLDER + "linter/rules"
	var dir := DirAccess.open(FOLDER)
	#print(DirAccess.get_open_error())
	for f in dir.get_files():
		if not f.ends_with(".gd"): continue
		var s := load(FOLDER.path_join(f))
		if s is not Script: continue
		if not (s as Script).can_instantiate(): continue
		add_child(s.new())

func lint_directory(path := "res://") -> Array[Dictionary]:
	return _go_through_directory(path)

func _get_ignored_directories() -> Array:
	return EditorInterface.get_editor_settings().get_setting(
		Plugin.DIR_IGNORE_SETTING
	)

func _go_through_directory(path: String) -> Array[Dictionary]:
	var dir := DirAccess.open(path)
	if not dir:
		push_error(DirAccess.get_open_error())
		return [] as Array[Dictionary]
	
	var result: Array[Dictionary] = []
	dir.list_dir_begin()
	var next := dir.get_next()
	while next:
		if next in _get_ignored_directories():
			next = dir.get_next()
			continue
		if dir.current_is_dir():
			result.append_array(_go_through_directory(path.path_join(next)))
			next = dir.get_next()
			continue
		if not next.ends_with(".gd"):
			next = dir.get_next()
			continue
		result.append_array(_read_file(path.path_join(next)))
		next = dir.get_next()
	
	return result

func _read_file(file: String) -> Array[Dictionary]:
	if not FileAccess.file_exists(file): return [] as Array[Dictionary]
	var script := load(file)
	if script is not Script: return [] as Array[Dictionary]
	
	var result: Array[Dictionary] = []
	for c in get_children():
		if c is Rule:
			var value := EditorInterface.get_editor_settings(). \
					get_setting(
						_rule_setting_string(c)
					)
			if value:
				result.append_array(c.get_violations(script))
			else:
				print(_rule_setting_string(c), " skipped")
	
	return result

func _rule_setting_string(rule: Rule) -> String:
	return Plugin.RULES_SETTINGS_SUB + "/" + rule.get_rule_name().to_snake_case()

func _ready() -> void:
	_init_rules()
