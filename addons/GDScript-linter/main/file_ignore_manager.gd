@tool
extends Node

const DEFAULT_IGNORE_FILE = ".lintignore"

const SettingsDocs = preload("../settings_description/editor_settings_description.gd")
const Plugin = preload("../plugin.gd")
const IgnoreManager = preload("./ignore_manager.gd")

var ignores: Dictionary[String, bool]

## Returns the UID for [param file] if it is a script with an associated UID.
## Otherwise, returns an empty string.
func get_uid_if_valid_script(file: String) -> String:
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

## Returns the formatted key for the [member ignores] dictionary and the
## ignore file entry.
func get_key(script: Script, member: String, rule_name: String) -> String:
	var key: String = ResourceUID.path_to_uid(script.resource_path)
	if key == script.resource_path:
		push_error("%s doesn't have an associated UID" % script.resource_path)
		return ""
	return get_key_string(key, member, rule_name)

## Equivalent to:
## [codeblock]
## uid + " " + member + " " + rule_name
## [/codeblock]
func get_key_string(uid: String, member: String, rule_name: String) -> String:
	return uid + " " + member + " " + rule_name

func read_file() -> void:
	var file := get_ignore_file()
	if not file: return
	while not file.eof_reached():
		var key := file.get_line()
		if not key: continue
		if key in ignores:
			push_warning("Duplicate key: %s" % key)
		ignores[key] = true
	file.close()

func get_ignore_file(mode := FileAccess.READ_WRITE) -> FileAccess:
	if not EditorInterface.get_editor_settings().has_setting(IgnoreManager.IGNORE_MEMBERS_SETTING):
		push_error("Undefined ignore metadata file")
		return null
	var path: String = EditorInterface.get_editor_settings().get_setting(IgnoreManager.IGNORE_MEMBERS_SETTING)
	var result: FileAccess
	if FileAccess.file_exists(path):
		result = FileAccess.open(path, mode)
	else:
		result = FileAccess.open(path, FileAccess.WRITE_READ)
	
	if not result:
		push_error("Open error: ", error_string(FileAccess.get_open_error()))
		return null
	return result
