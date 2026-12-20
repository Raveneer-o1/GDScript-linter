@tool
extends Node

#const _IGNORE = ["addons"]

const Plugin = preload("../plugin.gd")
const IgnoreManager = preload("../main/ignore_manager.gd")
const Rule = preload("rule.gd")

@onready var ignore_manager: IgnoreManager = $"../AutoFixer/IgnoreManager"

## Main entry point for the linter. Recursively processes all files and directories
## except those skipped by the editor settings
## (see [constant "addons/GDScript-linter/plugin.gd".DIR_IGNORE_SETTING]).
func lint_directory(path := "res://") -> Array[Dictionary]:
	return _go_through_directory(path)

func get_rules() -> Array[Rule]:
	var result: Array[Rule]
	for c in get_children():
		if c is Rule:
			result.append(c)
	return result

## Returns a list of rule descriptions obtained via
## [method "addons/GDScript-linter/linter/rule.gd".get_property_info].[br][br]
## Note: This does not return the rule objects themselves, only their property metadata.
func get_rules_list() -> Array[Dictionary]:
	var result: Array[Dictionary]
	for c in get_children():
		if c is Rule:
			result.append(c.get_property_info())
	return result

func _init_rules() -> void:
	_remove_rule_instances()
	var folder := Plugin.plugin_folder.path_join("linter/rules")
	#var folder = "linter/rules"
	var dir := DirAccess.open(folder)
	for f in dir.get_files():
		if not f.ends_with(".gd"): continue
		var s := load(folder.path_join(f))
		if s is not Script: continue
		# For some reason abstract scripts return true on can_instantiate()
		if (s as Script).is_abstract(): continue
		if not (s as Script).can_instantiate(): continue
		add_child(s.new())

func _remove_rule_instances() -> void:
	for c in get_children():
		if c is Rule:
			c.free()

func _go_through_directory(path: String) -> Array[Dictionary]:
	var dir := DirAccess.open(path)
	if not dir:
		push_error(DirAccess.get_open_error())
		return [] as Array[Dictionary]
	
	var result: Array[Dictionary] = []
	dir.list_dir_begin()
	var next := dir.get_next()
	while next:
		if ignore_manager.is_ignored_directory(path.path_join(next)):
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
			if c.get_severity() == Plugin.SEVERITY_DISABLED:
				continue
			var setting := _get_editor_setting(c)
			if setting is bool and not setting:
				print_verbose(_rule_setting_string(c), " skipped")
				continue
			result.append_array(c.get_violations(script, setting))
	
	return result

func _get_editor_setting(rule: Rule) -> Variant:
	return EditorInterface.get_editor_settings(). \
			get_setting(_rule_setting_string(rule))

func _rule_setting_string(rule: Rule) -> String:
	return Plugin.RULES_SETTINGS_SUB + "/" + rule.get_rule_name()

func _ready() -> void:
	_init_rules()
