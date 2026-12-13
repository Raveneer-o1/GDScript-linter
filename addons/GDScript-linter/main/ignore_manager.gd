@tool
extends Node

const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")
const DirIgnoreManager = preload("./dir_ignore_manager.gd")
const FileIgnoreManager = preload("./file_ignore_manager.gd")

const DIR_IGNORE_SETTING: StringName = Plugin.PLUGIN_SETTINGS + &"ignore_directories"
const IGNORE_MEMBERS_SETTING = Plugin.PLUGIN_SETTINGS + &"ignore_metadata"

@onready var dir_ignore_manager: DirIgnoreManager = $DirIgnoreManager
@onready var file_ignore_manager: FileIgnoreManager = $FileIgnoreManager

func is_ignored_directory(path: String) -> bool:
	return dir_ignore_manager.is_ignored_directory(path)

## Equivalent to calling [method is_ignored_directory] with the result of
## [method String.get_base_dir] applied to the original file name.
func is_file_in_ignored_directory(path: String) -> bool:
	path = path.simplify_path()
	return dir_ignore_manager.is_ignored_directory(path.get_base_dir())

## Marks the given [param member] of [param script] as ignored by the linter
## when [param value] is [code]true[/code], or removes the ignore status when
## [param value] is [code]false[/code].
func set_ignored(script: Script, member: String, value: bool) -> void:
	if not script: return
	var key := file_ignore_manager.get_key(script, member)
	if not key: return
	file_ignore_manager.ignores[key] = value

## Marks the given [param member] of [param script] as ignored by the linter
## when [param value] is [code]true[/code], or removes the ignore status when
## [param value] is [code]false[/code].
func set_ignored_file(file: String, member: String, value: bool) -> void:
	var uid := file_ignore_manager.get_uid_if_valid_script(file)
	if not uid:
		return
	file_ignore_manager.ignores[file_ignore_manager.get_key_string(uid, member)] = value

## Returns whether the given [param member] of [param script] should be ignored
## by the linter. [br][br]
## Any invalid input returns [code]true[/code] (i.e., if the arguments
## are invalid, the linter should ignore the member)[br][br]
## See also: [method is_ignored_file].
func is_ignored(script: Script, member: String) -> bool:
	var key := file_ignore_manager.get_key(script, member)
	if not key:
		return true
	return file_ignore_manager.ignores.get(key, false)

## Returns whether the specified [param member] in the given [param file] should be
## ignored by the linter. [br][br]
## Functionally similar to [method is_ignored], but accepts a [String] path and is
## faster when the script is not already loaded, because it does not load the
## resource from disk.
func is_ignored_file(file: String, member: String) -> bool:
	var uid := file_ignore_manager.get_uid_if_valid_script(file)
	if not uid:
		return true
	return file_ignore_manager.ignores.get(file_ignore_manager.get_key_string(uid, member), false)


func _ready() -> void:
	Plugin.instance.cleanup_triggered.connect(_save_file)
	_init_settings.call_deferred()
	file_ignore_manager.read_file.call_deferred()

func _init_settings() -> void:
	_init_file_setting()
	_init_dir_setting()

func _init_dir_setting() -> void:
	var settings := EditorInterface.get_editor_settings()
	if not settings.has_setting(DIR_IGNORE_SETTING):
		settings.set_setting(DIR_IGNORE_SETTING, ["res://addons"])
	SettingsDocs.set_editor_setting_desc(
		DIR_IGNORE_SETTING,
		"Listed directoris and individual files will be ignored by the linter. " + \
		"This list may contain glob patterns if needed."
	)

func _init_file_setting() -> void:
	var settings := EditorInterface.get_editor_settings()
	if not settings.has_setting(IGNORE_MEMBERS_SETTING):
		settings.set_setting(
			IGNORE_MEMBERS_SETTING,
			Plugin.plugin_folder.path_join(FileIgnoreManager.DEFAULT_IGNORE_FILE)
		)
	settings.set_initial_value(
		IGNORE_MEMBERS_SETTING,
		Plugin.plugin_folder.path_join(FileIgnoreManager.DEFAULT_IGNORE_FILE),
		false
	)
	SettingsDocs.set_editor_setting_desc(
		IGNORE_MEMBERS_SETTING,
		"The name of the file containing the metadata for the linter to store ignored members"
	)

func _save_file() -> void:
	var file := file_ignore_manager.get_ignore_file(FileAccess.ModeFlags.WRITE)
	if not file: return
	for key in file_ignore_manager.ignores:
		if not file_ignore_manager.ignores[key]: continue
		if not file.store_line(key):
			push_error(
				"An error occurred during writing the metadata: ", 
				error_string(file.get_error())
			)
			file.close()
			return
	file.close()
