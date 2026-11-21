@tool
extends "./_naming_members.gd"

func _fix(s: Script, what: Dictionary) -> void:
	super._fix(s, what)

func _get_member_type_plural() -> String:
	return "Classes"

func _get_object_name(object: Variant) -> String:
	return object as String

const CLASS_NAME_PATTERN = r"(?:\n|^)class_name\s+(.*?)\s"

func _get_script_objects(script: Script) -> Array:
	var result := []
	var regex := RegEx.new()
	regex.compile(CLASS_NAME_PATTERN)
	var m := regex.search(script.source_code)
	if m: result.append(m.get_string(1))
	return result

func _get_line(script: Script, object: Variant) -> int:
	var object_name := _get_object_name(object)
	var pos := script.source_code.find("class_name " + object_name)
	return script.source_code.count("\n", 0, pos)

func _get_default_key() -> int:
	return _KEY_PASCAL_CASE
