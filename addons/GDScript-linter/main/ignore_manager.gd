@tool
extends Node

const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")

const DEFAULT_IGNORE_FILE = ".lintignore"

var _ignores: Dictionary[String, bool]

## Marks the given [param member] of [param script] as ignored by the linter
## when [param value] is [code]true[/code], or removes the ignore status when
## [param value] is [code]false[/code].
func set_ignored(script: Script, member: String, value: bool) -> void:
	if not script: return
	var key := _get_key(script, member)
	if not key: return
	_ignores[key] = value

## Marks the given [param member] of [param script] as ignored by the linter
## when [param value] is [code]true[/code], or removes the ignore status when
## [param value] is [code]false[/code].
func set_ignored_file(file: String, member: String, value: bool) -> void:
	var uid := _get_uid_if_valid_script(file)
	if not uid:
		return
	_ignores[_get_key_string(uid, member)] = value

## Returns whether the given [param member] of [param script] should be ignored
## by the linter. [br][br]
## Any invalid input returns [code]true[/code] (i.e., if the arguments
## are invalid, the linter should ignore the member)[br][br]
## See also: [method is_ignored_file].
func is_ignored(script: Script, member: String) -> bool:
	var key := _get_key(script, member)
	if not key:
		return true
	return _ignores.get(key, false)

## Returns whether the specified [param member] in the given [param file] should be
## ignored by the linter. [br][br]
## Functionally similar to [method is_ignored], but accepts a [String] path and is
## faster when the script is not already loaded, because it does not load the
## resource from disk.
func is_ignored_file(file: String, member: String) -> bool:
	var uid := _get_uid_if_valid_script(file)
	if not uid:
		return true
	return _ignores.get(_get_key_string(uid, member), false)

func _get_uid_if_valid_script(file: String) -> String:
	if not FileAccess.file_exists(file):
		push_warning("file '%s' does not exist" % file)
		return ""
	if not file.ends_with(".gd"):
		push_warning("file '%s' is not a script" % file)
		return ""
	var uid := ResourceUID.path_to_uid(file)
	if uid == file:
		push_warning("file '%s' does not have a corresponding UID")
		return ""
	return uid

func _get_key(script: Script, member: String) -> String:
	var key: String = ResourceUID.path_to_uid(script.resource_path)
	if key == script.resource_path:
		push_error("%s doesn't have an associated UID" % script.resource_path)
		return ""
	return _get_key_string(key, member)

func _get_key_string(uid: String, member: String) -> String:
	return uid + " " + member

func _ready() -> void:
	Plugin.instance.cleanup_triggered.connect(_save_file)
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
		if not _ignores[key]: continue
		if not file.store_line(key):
			push_error(
				"An error occurred during writing the metadata: ", 
				error_string(file.get_error())
			)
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
