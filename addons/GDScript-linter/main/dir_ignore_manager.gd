@tool
extends Node

const Plugin = preload("../plugin.gd")
const SettingsDocs = preload("../settings_description/editor_settings_description.gd")
const IgnoreManager = preload("./ignore_manager.gd")

func is_ignored_directory(path: String) -> bool:
	#print(path)
	for dir in _get_ignored_directories():
		if path.match(dir): return true
	return false

func _get_ignored_directories() -> Array:
	var editor_setting: Array = EditorInterface.get_editor_settings().get_setting(
		IgnoreManager.DIR_IGNORE_SETTING
	)
	var result := editor_setting.duplicate()
	_dirs_to_glob(result)
	#print(result)
	
	return result

func _dirs_to_glob(arr: Array) -> void:
	var indexes_to_remove: Array[int] = []
	for i in range(arr.size()):
		if arr[i] is not String:
			indexes_to_remove.append(i)
			continue
		var str := arr[i] as String
		if FileAccess.file_exists(str):
			# if the file with such name exists, add the item to ignore it specifically
			# as well as directories with the same name.
			# the item is appnded at the end so 'i' is still going through the same items.
			arr.append(str)
		if not str.ends_with("*"):
			arr[i] = str.path_join("*")
	
	# technically this allows for faster array modifications
	indexes_to_remove.reverse()
	
	for i in indexes_to_remove:
		arr.remove_at(i)

func _clean_directories_list(arr: Array) -> void:
	var indexes_to_remove: Array[int] = []
	for i in range(arr.size()):
		var dir := DirAccess.open(arr[i])
		if dir:
			# Normalize technically valid but oddly formatted paths,
			# since directory comparisons are performed as raw string comparisons.
			arr[i] = dir.get_current_dir()
			continue
		
		#arr[i] = _fix_attempt(arr[i])
		#if not arr[i]: indexes_to_remove.append(i)
		
		indexes_to_remove.append(i)
	
	# technically this allows for faster array modifications
	indexes_to_remove.reverse()
	
	for i in indexes_to_remove:
		arr.remove_at(i)
