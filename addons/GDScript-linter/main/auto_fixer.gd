@tool
extends Node

const Plugin = preload("../plugin.gd")
const StyleScanner = preload("./style_scanner.gd")
const TreePopulator = preload("./tree_populator.gd")

@onready var style_scanner: StyleScanner = $".."
@onready var tree_populator: TreePopulator = $"../TreePopulator"

var callback_mapping: Dictionary[TreeItem, Callable]

func register_fix(item: TreeItem, callback: Callable) -> void:
	if callback_mapping.has(item):
		push_warning("Fix for an item is already registered, it will be overridden")
	callback_mapping[item] = callback

func fix(item: TreeItem) -> void:
	if not callback_mapping.has(item): return
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	callback_mapping[item].call(script)

func clear_fixes() -> void:
	callback_mapping.clear()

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
