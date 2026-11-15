@tool
extends EditorPlugin

const _STYLE_SCANNER = preload("./main/style_scanner.tscn")
const _ICON = preload("./icon.png")

const StyleScanner = preload("./main/style_scanner.gd")
const SettingsDocs = preload("./settings_description/editor_settings_description.gd")

var root_node: StyleScanner
var dock: EditorDock

# TODO: make this property dynamic
const PLUGIN_FOLDER = "res://addons/GDScript-linter/"

const PLUGIN_SETTINGS: StringName = &"plugin/style_guide/"
const DIR_IGNORE_SETTING: StringName = PLUGIN_SETTINGS + &"ignore_directories"
const RULES_SETTINGS_SUB: StringName = PLUGIN_SETTINGS + &"rules"

func _enter_tree() -> void:
	_init_settings()
	_create_new_dock()
	_add_rule_settings()
	root_node.scan_files()

func _init_settings() -> void:
	var settings := EditorInterface.get_editor_settings()
	if not settings.has_setting(DIR_IGNORE_SETTING):
		settings.set_initial_value(DIR_IGNORE_SETTING, ["res://addons"], true)

func _exit_tree() -> void:
	_remove_rule_settings()
	_remove_root()

func _remove_rule_settings() -> void:
	var settings := EditorInterface.get_editor_settings()
	for property in settings.get_property_list():
		if not (property.name as String).begins_with(RULES_SETTINGS_SUB): continue
		print_verbose("removing ", property.name)
		settings.erase(property.name)

func _add_rule_settings() -> void:
	for r in root_node.linter.get_rules_list():
		var setting: String = RULES_SETTINGS_SUB + "/" + r["name"].to_snake_case()
		r["name"] = setting
		var editor_settings := EditorInterface.get_editor_settings()
		editor_settings.set_setting(
			setting,
			r["default"],
		)
		editor_settings.set_initial_value(
			setting,
			r["default"],
			true,
		)
		#print(r)
		editor_settings.add_property_info(r)
		SettingsDocs.set_editor_setting_desc(setting, r["editor_docstring"])

func _remove_root() -> void:
	if not dock: return
	remove_dock(dock)
	dock.queue_free()

func _create_new_dock() -> void:
	_remove_root()
	root_node = _STYLE_SCANNER.instantiate()
	root_node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock = EditorDock.new()
	dock.dock_icon = _ICON
	dock.name = "GDScript Style"
	dock.default_slot = EditorDock.DOCK_SLOT_BOTTOM
	dock.add_child(root_node)
	add_dock(dock)
