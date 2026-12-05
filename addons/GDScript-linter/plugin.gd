@tool
extends EditorPlugin

var root_node: StyleScanner
var dock: EditorDock

static var plugin_folder: String = ""
static var instance: Plugin
var _saver: SaveReactor

const Plugin = preload("./plugin.gd")
const StyleScanner = preload("./main/style_scanner.gd")
const SettingsDocs = preload("./settings_description/editor_settings_description.gd")
const SaveReactor = preload("./main/save_reactor.gd")

const PLUGIN_SETTINGS_ROOT: StringName = &"style_plugin/"
const PLUGIN_SETTINGS: StringName = PLUGIN_SETTINGS_ROOT + &"style_guide/"
const SEVERITY_SETTINGS: StringName = PLUGIN_SETTINGS_ROOT + &"rules_warnings/"
const RULES_SETTINGS_SUB: StringName = PLUGIN_SETTINGS_ROOT + &"rules"
## The directories defined by this setting will be ignored by the linter.
const DIR_IGNORE_SETTING: StringName = PLUGIN_SETTINGS + &"ignore_directories"
const ROOT_INDEX_SETTING: StringName = PLUGIN_SETTINGS + &"grouping_value"
## List of available severity settings.
## Prefer using dedicated constants rather than spelling the names.
const SEVERITY_STRING: String = \
		SEVERITY_DISABLED + "," + \
		SEVERITY_NOTE + "," + \
		SEVERITY_WARNING + "," + \
		SEVERITY_ERROR + "," + \
		SEVERITY_AUTO_FIX
const SEVERITY_DISABLED = &"Disable"
const SEVERITY_NOTE = &"Note"
const SEVERITY_WARNING = &"Warning"
const SEVERITY_ERROR = &"Error"
const SEVERITY_AUTO_FIX = &"Auto fix"
const IGNORE_MEMBERS_SETTING = PLUGIN_SETTINGS + &"ignore_metadata"

const _STYLE_SCANNER = preload("./main/style_scanner.tscn")
const _ICON = preload("./icon.png")

signal cleanup_triggered

func _enter_tree() -> void:
	instance = self
	_find_folder()
	_init_settings()
	_create_new_dock()
	_add_rule_settings()
	root_node.scan_files.call_deferred()
	_init_saver()

func _find_folder() -> void:
	var path := (get_script() as Script).resource_path
	var slice_count := path.get_slice_count("/")
	var last_slice := path.get_slice("/", slice_count - 1)
	plugin_folder = path.trim_suffix(last_slice)

func _init_settings() -> void:
	var settings := EditorInterface.get_editor_settings()
	if not settings.has_setting(DIR_IGNORE_SETTING):
		settings.set_setting(DIR_IGNORE_SETTING, ["res://addons"])
		settings.set_initial_value(DIR_IGNORE_SETTING, ["res://addons"], true)

func _init_saver() -> void:
	_saver = SaveReactor.new(self)

func _exit_tree() -> void:
	cleanup_triggered.emit()
	_remove_root()
	instance = null

func _remove_rule_settings(except := {}) -> void:
	var settings := EditorInterface.get_editor_settings()
	for property in settings.get_property_list():
		var n := property.name as String
		if n in except: continue
		if n.begins_with(RULES_SETTINGS_SUB) or \
				n.begins_with(SEVERITY_SETTINGS):
			print_verbose("removing ", n)
			settings.erase(n)

func _add_rule_settings() -> void:
	var prop_dict: Dictionary
	for r in root_node.linter.get_rules_list():
		var prop_name: String = r["name"]
		_add_setting(r)
		prop_dict[RULES_SETTINGS_SUB.path_join(prop_name)] = true
		prop_dict[SEVERITY_SETTINGS.path_join(prop_name)] = true
	_remove_rule_settings(prop_dict)

func _add_setting(r: Dictionary) -> void:
	var prop_name: String = r["name"]
	var setting: String = RULES_SETTINGS_SUB + "/" + prop_name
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
	editor_settings.add_property_info(r)
	SettingsDocs.set_editor_setting_desc(setting, r["editor_docstring"])
	
	setting = SEVERITY_SETTINGS.path_join(prop_name)
	if not editor_settings.has_setting(setting):
		editor_settings.set_setting(
			setting,
			r["severity"],
		)
		editor_settings.set_initial_value(
			setting,
			r["severity"],
			true,
		)
	editor_settings.add_property_info({
		"name": setting,
		"type": TYPE_STRING_NAME,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": SEVERITY_STRING,
	})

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
