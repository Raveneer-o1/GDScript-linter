@tool
extends "./_naming_members.gd"

func _fix(s: Script, what: Dictionary) -> void:
	super._fix(s, what)

func _get_member_type_plural() -> String:
	return "Constants"

func _get_object_name(object: Variant) -> String:
	return object as String

func _get_script_objects(script: Script) -> Array:
	var result := []
	for k in script.get_script_constant_map().keys():
		# This excludes double-spaces, should probably pre-format the thing
		if script.source_code.contains("const " + k):
			result.append(k)
	return result

func _get_line(script: Script, object: Variant) -> int:
	var object_name := _get_object_name(object)
	var pos := script.source_code.find("\nconst " + object_name)
	return script.source_code.count("\n", 0, pos) + 1

func _get_default_key() -> int:
	return _KEY_CONSTANT_CASE
