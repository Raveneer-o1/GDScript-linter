@tool
extends VBoxContainer

const Linter = preload("../linter/linter.gd")
const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")
const Filter := preload("./filter.gd")
const Populator = preload("./tree_populator.gd")

#const _ROOT_TITLE = TITLES[ROOT_INDEX]

@onready var tree: Tree = $Tree
@onready var linter: Linter = $Linter
@onready var info_label: Label = $HBoxContainer/Info_Label
@onready var filter: Filter = $Filter
@onready var match_case_filter_check_box: CheckBox = $Filter_HBoxContainer/MatchCase_Filter_CheckBox
@onready var filter_text_edit: TextEdit = $Filter_HBoxContainer/Filter_TextEdit
@onready var tree_populator: Populator = $TreePopulator

func _ready() -> void:
	_init_settings()
	tree_populator._init_tree()

func _init_settings() -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	if not editor_settings.has_setting(Plugin.ROOT_INDEX_SETTING):
		editor_settings.set_setting(
			Plugin.ROOT_INDEX_SETTING,
			Populator.DEFAULT_TITLES[Populator._ROOT_INDEX],
		)
	editor_settings.add_property_info({
		"name": Plugin.ROOT_INDEX_SETTING,
		"type": TYPE_STRING,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": ",".join(Populator.DEFAULT_TITLES),
	})
	editor_settings.set_initial_value(
		Plugin.ROOT_INDEX_SETTING,
		Populator.DEFAULT_TITLES[Populator._ROOT_INDEX],
		false,
	)
	SettingsDocs.set_editor_setting_desc(
		Plugin.ROOT_INDEX_SETTING,
		"This value determines how linter results are grouped " +
		"(i.e., it becomes the first column in the table, letting you " +
		"expand/collapse rows sharing the same value). \n" +
		"Typically it only makes sense to use [b]file[/b] to group results " +
		"by file, or [b]description[/b] to group results by violation type, " +
		"though any of the allowed values can be assigned. \n" + 
		"[b]Note:[/b] you can change this property by clicking titles in the dock."
	)

## Runs the linter and populates the tree with the messages.
func scan_files() -> void:
	tree_populator.add_items(linter.lint_directory())

func _on_rescan_button_pressed() -> void:
	scan_files()

func _on_tree_item_activated() -> void:
	var item := tree.get_selected()
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	var line_text := item.get_text(tree_populator._get_titles().find("line"))
	if line_text.is_valid_int():
		EditorInterface.edit_script(script, line_text.to_int())
	else: EditorInterface.edit_script(script)


func _on_tree_item_edited() -> void:
	var col = tree_populator._get_titles().find("fix")
	print(col)
	if tree.get_edited_column() != col: return
	var item := tree.get_edited()
	if not tree_populator.callback_mapping.has(item): return
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	tree_populator.callback_mapping[item].call(script)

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


func _on_tree_button_clicked(
	item: TreeItem, 
	column: int, 
	id: int, 
	mouse_button_index: int
) -> void:
	if not tree_populator.callback_mapping.has(item): return
	var script := _get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	tree_populator.callback_mapping[item].call(script)


func _on_tree_column_title_clicked(column: int, mouse_button_index: int) -> void:
	var title := tree.get_column_title(column).to_lower()
	if title not in Populator.DEFAULT_TITLES:
		#push_error("Invalid title '%s'" % title)
		return
	var editor_settings := EditorInterface.get_editor_settings()
	editor_settings.set_setting(
		Plugin.ROOT_INDEX_SETTING,
		title,
	)
	scan_files()


func _on_reload_rules_button_pressed() -> void:
	tree_populator._init_tree()
