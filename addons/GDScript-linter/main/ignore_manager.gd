@tool
extends Node

const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")

const DEFAULT_IGNORE_FILE = ".lintignore"

var _ignores: Dictionary[String, bool]

## Returns if the provided [param member] if the provided [param script]
## should be ignored by the linter.
func is_ignored(script: Script, member: String) -> bool:
	return _ignores.get(_get_key(script, member), false)

func _get_key(script: Script, member: String) -> String:
	var key: String = ResourceUID.path_to_uid(script.resource_path)
	key += " " + member
	return key

func _ready() -> void:
	_init_setting.call_deferred()
	_read_file.call_deferred()

func _init_setting() -> void:
	if not EditorInterface.get_editor_settings().has_setting(Plugin.IGNORE_MEMBERS_SETTING):
		EditorInterface.get_editor_settings().set_setting(
			Plugin.IGNORE_MEMBERS_SETTING,
			Plugin.plugin_folder.path_join(DEFAULT_IGNORE_FILE)
		)
	EditorInterface.get_editor_settings().set_initial_value(
		Plugin.IGNORE_MEMBERS_SETTING,
		Plugin.plugin_folder.path_join(DEFAULT_IGNORE_FILE),
		false
	)
	SettingsDocs.set_editor_setting_desc(
		Plugin.IGNORE_MEMBERS_SETTING,
		"The name of the file containing the metadata for the linter to store ignored members"
	)

func _save_file() -> void:
	var file := _get_ignore_file(FileAccess.ModeFlags.WRITE)
	if not file: return
	for key in _ignores:
		if not file.store_line(key):
			push_error("An error occurred during writing the metadata")
			file.close()
			return
	file.close()

func _read_file() -> void:
	var file := _get_ignore_file()
	if not file: return
	while not file.eof_reached():
		var key := file.get_line()
		if not key: continue
		if key in _ignores:
			push_warning("Duplicate key: %s" % key)
		_ignores[key] = true
	file.close()

func _get_ignore_file(mode := FileAccess.READ_WRITE) -> FileAccess:
	if not EditorInterface.get_editor_settings().has_setting(Plugin.IGNORE_MEMBERS_SETTING):
		push_error("Undefined ignore metadata file")
		return null
	var path: String = EditorInterface.get_editor_settings().get_setting(Plugin.IGNORE_MEMBERS_SETTING)
	var result: FileAccess
	if FileAccess.file_exists(path):
		result = FileAccess.open(path, mode)
	else:
		result = FileAccess.open(path, FileAccess.WRITE_READ)
	
	if not result:
		push_error("Open error: ", error_string(FileAccess.get_open_error()))
		return null
	return result
