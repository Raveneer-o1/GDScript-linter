@tool
extends Node

const Plugin = preload("../plugin.gd")
const StyleScanner = preload("./style_scanner.gd")
const TreePopulator = preload("./tree_populator.gd")
const Rule = preload("../linter/rule.gd")
const IgnoreManager = preload("./ignore_manager.gd")

@onready var style_scanner: StyleScanner = $".."
@onready var tree_populator: TreePopulator = $"../TreePopulator"
@onready var ignore_manager: IgnoreManager = $IgnoreManager

var callback_mapping: Dictionary[TreeItem, Callable]

## Applies the auto-fix provided by the specified [param rule] to the given [param script].
## This does [b]not[/b] update the plugin's UI — existing violations remain visible
## in the dock until rescanned. [br][br]
## If [param rule] does not support auto-fixing, this method does nothing. [br][br]
## This method respects ignore settings.
func fix_script(script: Script, rule: Rule) -> void:
	var callback: Callable = rule.get_fix().get("callback", Callable())
	if not callback:
		return
	var violations := rule.get_violations(script, rule.get_editor_setting())
	for violation in violations:
		if not _is_ignored(script, violation, rule.get_rule_name()):
			callback.call(script, violation)

## Registers the provided auto‑fix [param callback] for the given tree [param item].
## Must be called before [method fix] can be used for that item.[br]
## The callback receives a single argument: the [Script] on which the fix is requested.[br][br]
## Bind any other required parameters to the callable before passing it here.
func register_fix(item: TreeItem, callback: Callable) -> void:
	if callback_mapping.has(item):
		push_warning("Fix for an item is already registered; it will be overridden")
	callback_mapping[item] = callback

## Applies all available auto‑fixes.
func fix_all() -> void:
	for item in callback_mapping:
		var script := _get_script(item)
		_fix(item, script)
	EditorInterface.get_script_editor().reload_open_files()

## Applies the auto‑fix registered for this [param item] via [method register_fix].
func fix(item: TreeItem) -> void:
	if not callback_mapping.has(item): return
	var script := _get_script(item)
	_fix(item, script)
	var line := _get_line(callback_mapping[item])
	EditorInterface.get_script_editor().reload_open_files()
	EditorInterface.edit_script(script, line)

func _fix(item: TreeItem, script: Script) -> void:
	if not script:
		push_error("Unable to find the script")
		return
	callback_mapping[item].call(script)

func _get_line(c: Callable) -> int:
	var bound_arr := c.get_bound_arguments()
	if not bound_arr: return -1
	var dict: Variant = bound_arr.front()
	if dict is not Dictionary: return -1
	return (dict as Dictionary).get("line", -1)

## Clears the mapping created via [method register_fix].
func clear_fixes() -> void:
	callback_mapping.clear()

## Reads the main [Tree]'s structure to dynamically locate the script file
## associated with the given [param item].
func _get_script(item: TreeItem) -> Script:
	var index := tree_populator._get_titles().find("file")
	if index < 0:
		push_error("Invalid structure of the titles")
		return null

	var file_name := item.get_text(index)
	if not FileAccess.file_exists(file_name):
		item = item.get_parent()
		if not item:
			push_error("Unable to find the file '%s'" % file_name)
			return null
		if not FileAccess.file_exists(item.get_text(index)):
			push_error("Unable to find file '%s' or '%s'" % \
					[file_name, item.get_text(index)])
			return null
		file_name = item.get_text(index)

	var script := load(file_name)
	if script is not Script: return
	return script

func _is_ignored(script: Script, violation: Dictionary, rule_name: String) -> bool:
	var member: String = violation.get("member", "")
	if not member: 
		push_error("Member if not defined")
		return true
	return ignore_manager.is_ignored(script, member, rule_name)
