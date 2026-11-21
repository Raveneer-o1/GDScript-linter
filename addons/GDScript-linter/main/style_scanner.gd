@tool
extends VBoxContainer

const Linter = preload("../linter/linter.gd")
const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")
const Filter := preload("./filter.gd")

const DEFAULT_TITLES = ["file", "line", "member", "description", "fix"]
const WIDTHS = [150, -80, 50, 100, -20]
const _ROOT_INDEX = 0
#const _ROOT_TITLE = TITLES[ROOT_INDEX]

@onready var tree: Tree = $Tree
@onready var linter: Linter = $Linter
@onready var info_label: Label = $HBoxContainer/Info_Label
@onready var filter: Filter = $Filter
@onready var match_case_filter_check_box: CheckBox = $Filter_HBoxContainer/MatchCase_Filter_CheckBox
@onready var filter_text_edit: TextEdit = $Filter_HBoxContainer/Filter_TextEdit

var _file_to_item: Dictionary[String, TreeItem]
var _callback_mapping: Dictionary[TreeItem, Callable]

func _get_root_index() -> int:
	var editor_settings := EditorInterface.get_editor_settings()
	if editor_settings.has_setting(Plugin.ROOT_INDEX_SETTING):
		var i := DEFAULT_TITLES.find(
				editor_settings.get_setting(Plugin.ROOT_INDEX_SETTING))
		if i >= 0:
			return i
		push_error("Unexpected value of the setting '%s'" % Plugin.ROOT_INDEX_SETTING)
	return _ROOT_INDEX

func _get_widths() -> Array:
	var i := _get_root_index()
	var result := WIDTHS.duplicate()
	if i == 0: return result
	var root_title: int = WIDTHS[i]
	result.remove_at(i)
	result.push_front(root_title)
	return result

func _get_titles() -> Array:
	var i := _get_root_index()
	var result := DEFAULT_TITLES.duplicate()
	if i == 0: return result
	var root_title: String = DEFAULT_TITLES[i]
	result.remove_at(i)
	result.push_front(root_title)
	return result

func _get_root_title() -> String:
	return _get_titles()[_ROOT_INDEX]

func _ready() -> void:
	_init_settings()
	_init_tree()

func _init_settings() -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	if not editor_settings.has_setting(Plugin.ROOT_INDEX_SETTING):
		editor_settings.set_setting(
			Plugin.ROOT_INDEX_SETTING,
			DEFAULT_TITLES[_ROOT_INDEX],
		)
		editor_settings.set_initial_value(
			Plugin.ROOT_INDEX_SETTING,
			DEFAULT_TITLES[_ROOT_INDEX],
			true,
		)
	editor_settings.add_property_info({
		"name": Plugin.ROOT_INDEX_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": ",".join(DEFAULT_TITLES),
	})
	SettingsDocs.set_editor_setting_desc(
		Plugin.ROOT_INDEX_SETTING,
		"This value determines how linter results are grouped " +
		"(i.e., it becomes the first column in the table, letting you " +
		"expand/collapse rows sharing the same value). \n" +
		"Typically it only makes sense to use [b]file[/b] to group results " +
		"by file, or [b]description[/b] to group results by violation type, " +
		"though any of the allowed values can be assigned."
	)

func _init_tree() -> void:
	if not tree.get_root():
		tree.create_item()
	tree.columns = _get_titles().size()
	var widths := _get_widths()
	for i in range(widths.size()):
		tree.set_column_custom_minimum_width(i, absi(widths[i]))
		tree.set_column_expand(i, widths[i] > 0)
	for i in range(_get_titles().size()):
		var title: String = _get_titles()[i]
		tree.set_column_title(i, title.to_upper())

## Runs the linter and populates the tree with the messages.
func scan_files() -> void:
	_clean_tree()
	_add_items(linter.lint_directory())

func _clean_tree() -> void:
	_file_to_item.clear()
	tree.clear()
	_init_tree()

func _get_root_entry(key: String) -> TreeItem:
	if not key: return null
	if _file_to_item.has(key): return _file_to_item[key]
	var result := tree.create_item()
	result.set_text(_ROOT_INDEX, key)
	_file_to_item[key] = result
	return result

func _add_items(arr: Array[Dictionary]) -> void:
	for dict in arr:
		var file_item := _get_root_entry(str(dict.get(_get_root_title(), "")))
		if not file_item: continue
		
		var file_name: String = str(dict.get(_get_root_title(), ""))
		file_name = file_name.get_slice("/", file_name.get_slice_count("/") - 1)
		var current_item := tree.create_item(file_item)
		#current_item.set_text_alignment(0, HORIZONTAL_ALIGNMENT_RIGHT)
		current_item.set_text(_ROOT_INDEX, file_name)
		current_item.set_custom_color(
			_ROOT_INDEX, 
			_editor_color("font_placeholder_color", Color(0.6, 0.6, 0.6))
		)
		
		for key in dict:
			var i := _get_titles().find(key)
			if key == "description":
				current_item.set_custom_color(i, _get_description_color(dict.get("severity", &"")))
			if key == _get_root_title(): continue
			if key == "fix":
				_add_fix_button(current_item, dict)
				continue
			if i < 0: continue
			current_item.set_text(i, str(dict[key]))
	info_label.text = "Found %d violations in %d files" % [arr.size(), _file_to_item.size()]
	info_label.modulate = _editor_color("font_placeholder_color", Color(0.6, 0.6, 0.6))

const ICON = preload("uid://betpqrb7hccef")

func _add_fix_button(current_item: TreeItem, prop_dict: Dictionary) -> void:
	if not current_item: return
	var dict: Dictionary = prop_dict.get("fix", {})
	if not dict: return
	if not dict.get("callback"): return
	var i := _get_titles().find("fix")
	#var btn_id := current_item.get_button_count(i)
	current_item.add_button(
		i, 
		dict.get("texture", ICON),
		-1,
		false,
		dict.get("tooltip", ""),
	)
	_callback_mapping[current_item] = (dict["callback"] as Callable).bind(prop_dict)

func _get_description_color(severity: StringName) -> Color:
	#print(severity)
	if not severity: return Color.WHITE
	match severity:
		&"Note":
			return Color.PALE_GREEN
		&"Warning":
			return Color.GOLD
		&"Error":
			return Color.DARK_RED
			#return _editor_color()
	return Color.WHITE

func _editor_color(color_name: String, fallback: Color) -> Color:
	var theme: Theme = EditorInterface.get_editor_theme()
	
	if theme and theme.has_color(color_name, "Editor"):
		return theme.get_color(color_name, "Editor")
	return fallback

func _on_rescan_button_pressed() -> void:
	scan_files()

func _on_tree_item_activated() -> void:
	var item := tree.get_selected()
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	var line_text := item.get_text(_get_titles().find("line"))
	if line_text.is_valid_int():
		EditorInterface.edit_script(script, line_text.to_int())
	else: EditorInterface.edit_script(script)


func _on_tree_item_edited() -> void:
	var col = _get_titles().find("fix")
	print(col)
	if tree.get_edited_column() != col: return
	var item := tree.get_edited()
	if not _callback_mapping.has(item): return
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	_callback_mapping[item].call(script)

func _get_script(item: TreeItem) -> Script:
	while not FileAccess.file_exists(item.get_text(_ROOT_INDEX)):
		item = item.get_parent()
		if not item: return
	var script := load(item.get_text(_ROOT_INDEX))
	if script is not Script: return
	return script


func _on_tree_button_clicked(
	item: TreeItem, 
	column: int, 
	id: int, 
	mouse_button_index: int
) -> void:
	if not _callback_mapping.has(item): return
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	_callback_mapping[item].call(script)
