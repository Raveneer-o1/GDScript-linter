@tool
extends Node

const Plugin = preload("../plugin.gd")
const AutoFixer = preload("./auto_fixer.gd")
const StyleScanner = preload("./style_scanner.gd")

@onready var tree: Tree = $"../Tree"
@onready var info_label: Label = $"../HBoxContainer/Info_Label"
@onready var auto_fixer: AutoFixer = $"../AutoFixer"
@onready var style_scanner: StyleScanner = $".."

var _file_to_item: Dictionary[String, TreeItem]

## Defines the titles available as sorting keys.
## Additional titles can be added to the tree via [method _get_titles], but
## values not present in this constant cannot be sorted by.
const DEFAULT_TITLES = ["file", "line", "member", "description"]
const WIDTHS = [150, -80, 50, 100, -20, -20]
const _ROOT_INDEX = 0
const ICON = preload("uid://betpqrb7hccef")

## Replaces current content of the main dock with the provided items.
## Each dictionary should have the keys corresponding to the titles of the dock.
func add_items(arr: Array[Dictionary]) -> void:
	_clean_tree()
	for dict in arr:
		_add_item(dict)
	info_label.text = "Found %d violations in %d files" % [arr.size(), _file_to_item.size()]
	info_label.modulate = _editor_color("font_placeholder_color", Color(0.6, 0.6, 0.6))

func _add_item(dict: Dictionary) -> void:
	var current_item := _create_item(dict)
	for key in dict:
		if (key as String).begins_with("."): continue
		_populate_item(current_item, key, dict)
		_add_ignore_checkbox(current_item, dict)

func _add_ignore_checkbox(current_item: TreeItem, dict: Dictionary) -> void:
	var index := _get_titles().find("ignore")
	if index < 0:
		push_error("Invalid titles structure")
		return
	var rule_name := (dict[".rule"] as Plugin.Rule).get_rule_name()
	current_item.set_cell_mode(index, TreeItem.CELL_MODE_CHECK)
	current_item.set_editable(index, true)
	current_item.set_metadata(index, rule_name)
	current_item.set_checked(
		index,
		auto_fixer.ignore_manager.is_ignored_file(
			dict["file"], 
			dict["member"], 
			rule_name
		)
	)

func _populate_item(current_item: TreeItem, key: String, dict: Dictionary) -> void:
	var i := _get_titles().find(key)
	if key == "description":
		var severity: StringName = dict.get("severity", &"")
		current_item.set_custom_color(
			i, 
			_get_description_color(severity)
		)
		if style_scanner.auto_fixer.ignore_manager.is_ignored_file(
			dict.get("file", ""), 
			dict.get("member", ""),
			(dict[".rule"] as Plugin.Rule).get_rule_name()
		):
			severity = Plugin.SEVERITY_DISABLED
		current_item.set_tooltip_text(
			i, 
			_get_severity_description(
				(dict[".rule"] as Plugin.Rule).get_rule_name(), 
				severity
			)
		)
		current_item.set_metadata(
			i,
			severity
		)
	if key == _get_root_title(): return
	if key == "fix":
		_add_fix_button(current_item, dict)
		return
	if i < 0: return
	current_item.set_text(i, str(dict.get(key, "")))

func _get_severity_description(rule: String, severity: StringName) -> String:
	match severity:
		Plugin.SEVERITY_AUTO_FIX:
			return rule + ": The violations will be fixed on file save"
		Plugin.SEVERITY_DISABLED:
			return rule + ": The violations is ignored"
		Plugin.SEVERITY_WARNING:
			return rule + ": The violations is treated as warning"
		Plugin.SEVERITY_ERROR:
			return rule + ": The violations is treated as error"
		Plugin.SEVERITY_NOTE:
			return rule + ": The violations is treated as information"
	return rule

func _create_item(dict: Dictionary) -> TreeItem:
	var root_item := _get_root_entry(str(dict.get(_get_root_title(), "")))
	if not root_item: return null
	
	var root_value: String = str(dict.get(_get_root_title(), ""))
	# in case root is file name
	root_value = root_value.get_slice("/", root_value.get_slice_count("/") - 1)
	var current_item := tree.create_item(root_item)
	
	current_item.set_text(_ROOT_INDEX, root_value)
	current_item.set_custom_color(
		_ROOT_INDEX, 
		_editor_color("font_placeholder_color", Color(0.6, 0.6, 0.6))
	)
	return current_item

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
	result.append("fix")
	result.append("ignore")
	if i == 0: return result
	var root_title: String = DEFAULT_TITLES[i]
	result.remove_at(i)
	result.push_front(root_title)
	return result

func _get_root_title() -> String:
	return _get_titles()[_ROOT_INDEX]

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
	auto_fixer.register_fix(current_item, (dict["callback"] as Callable).bind(prop_dict))
	#callback_mapping[current_item] = (dict["callback"] as Callable).bind(prop_dict)

func _get_description_color(severity: StringName) -> Color:
	#print(severity)
	if not severity: return Color.WHITE
	match severity:
		Plugin.SEVERITY_NOTE:
			return Color.PALE_GREEN
		Plugin.SEVERITY_WARNING:
			return Color.GOLD
		Plugin.SEVERITY_ERROR:
			return Color.DARK_RED
		Plugin.SEVERITY_AUTO_FIX:
			return Color.SKY_BLUE
		Plugin.SEVERITY_DISABLED:
			return Color(0.6, 0.6, 0.6)
	return Color.WHITE

func _editor_color(color_name: String, fallback: Color) -> Color:
	var theme: Theme = EditorInterface.get_editor_theme()
	
	if theme and theme.has_color(color_name, "Editor"):
		return theme.get_color(color_name, "Editor")
	return fallback
