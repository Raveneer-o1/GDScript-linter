@tool
extends Node

const Scanner := preload("./style_scanner.gd")
const Plugin := preload("../plugin.gd")

@onready var style_scanner: Scanner = $".."
@onready var filter_text_edit: TextEdit = $"../Filter_HBoxContainer/Filter_TextEdit"
@onready var match_case_filter_check_box: CheckBox = $"../Filter_HBoxContainer/MatchCase_Filter_CheckBox"

func filter(pattern: String, match_case: bool) -> void:
	if not pattern.begins_with("*"):
		pattern = "*" + pattern
	if not pattern.ends_with("*"):
		pattern = pattern + "*"
	var items: Array[TreeItem] = []
	# appending all second level children
	for item in style_scanner.tree.get_root().get_children():
		items.append_array(item.get_children())
	for tree_item in items:
		items.append_array(tree_item.get_children())
		tree_item.visible = _matches_pattern(tree_item, pattern, match_case)

func _matches_pattern(item: TreeItem, pattern: String, match_case: bool) -> bool:
	if not pattern or pattern == "*": return true
	for i in style_scanner.tree.columns:
		if match_case:
			if item.get_text(i).match(pattern): 
				return true
		else:
			if item.get_text(i).matchn(pattern): 
				return true
			
	return false

func _on_filter_text_edit_text_changed() -> void:
	filter(
		filter_text_edit.text, 
		match_case_filter_check_box.button_pressed
	)


func _on_match_case_filter_check_box_toggled(toggled_on: bool) -> void:
	filter(
		filter_text_edit.text, 
		toggled_on
	)
