@tool
extends "./_naming_members.gd"

func _fix(s: Script, what: Dictionary) -> void:
	super._fix(s, what)

func _get_member_type_plural() -> String:
	return "Classes"

func _get_object_name(object: Variant) -> String:
	return object as String

const CLASS_PATTERN = r"\nclass\s+(.*?)\s*\:"

func _get_script_objects(script: Script) -> Array:
	var result := []
	var regex := RegEx.new()
	regex.compile(CLASS_PATTERN)
	var arr = regex.search_all(script.source_code)
	for arr_m in arr:
		result.append(arr_m.get_string(1))
	return result

func _get_line(script: Script, object: Variant) -> int:
	var object_name := _get_object_name(object)
	var pos := script.source_code.find("\nclass " + object_name)
	return script.source_code.count("\n", 0, pos) + 1

func _get_default_key() -> int:
	return _KEY_PASCAL_CASE
