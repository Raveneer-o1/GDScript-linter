@tool
extends VBoxContainer

const Linter = preload("../linter/linter.gd")
const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")
const Filter = preload("./filter.gd")
const AutoFixer = preload("./auto_fixer.gd")
const Populator = preload("./tree_populator.gd")
const VisibleButtons = preload("./visible_buttons_h_box_container.gd")

#const _ROOT_TITLE = TITLES[ROOT_INDEX]

@onready var tree: Tree = $Tree
@onready var linter: Linter = $Linter
@onready var info_label: Label = $HBoxContainer/Info_Label
@onready var filter: Filter = $Filter
@onready var match_case_filter_check_box: CheckBox = $Filter_HBoxContainer/MatchCase_Filter_CheckBox
@onready var filter_text_edit: TextEdit = $Filter_HBoxContainer/Filter_TextEdit
@onready var tree_populator: Populator = $TreePopulator
@onready var auto_fixer: AutoFixer = $AutoFixer
@onready var visible_buttons: VisibleButtons = $Filter_HBoxContainer/VisibleButtons_HBoxContainer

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
	auto_fixer.clear_fixes()
	tree_populator.add_items(linter.lint_directory())
	visible_buttons.update_buttons()
	filter.update_visibility()

func _on_rescan_button_pressed() -> void:
	scan_files()

func _on_tree_item_activated() -> void:
	var item := tree.get_selected()
	var script := auto_fixer._get_script(item)
	if not script:
		push_error("Unable to find the script")
		return
	var line_text := item.get_text(tree_populator._get_titles().find("line"))
	if line_text.is_valid_int():
		EditorInterface.edit_script(script, line_text.to_int())
	else: EditorInterface.edit_script(script)

func _on_tree_item_edited() -> void:
	_update_ignore()

func _update_ignore() -> void:
	var expected_col = tree_populator._get_titles().find("ignore")
	var col := tree.get_edited_column()
	if col != expected_col: return
	var item := tree.get_edited()
	var value := item.is_checked(col)
	var member_col := tree_populator._get_titles().find("member")
	if member_col < 0:
		push_error("Invalid structure of the titles: 'members' not found")
		return
	var member := item.get_text(member_col)
	var script := auto_fixer._get_script(item)
	var rule_name: Variant = item.get_metadata(col)
	if rule_name is not String:
		push_error("Invalid metadata")
		return
	auto_fixer.ignore_manager.set_ignored(script, member, rule_name, value)

func _on_tree_button_clicked(
	item: TreeItem, 
	column: int, 
	id: int, 
	mouse_button_index: int
) -> void:
	auto_fixer.fix(item)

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
	linter._init_rules()
	Plugin.instance._add_rule_settings()
	tree_populator._init_tree()
	scan_files()

func _on_fix_all_button_pressed() -> void:
	auto_fixer.fix_all()
