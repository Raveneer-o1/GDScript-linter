@tool
extends "./_naming_members.gd"

func _fix(s: Script, what: Dictionary) -> void:
	super._fix(s, what)

func _get_member_type_plural() -> String:
	return "Variables"

func _get_object_name(object: Variant) -> String:
	return object["name"] as String

func _get_script_objects(script: Script) -> Array:
	return script.get_script_property_list()

func _get_line(script: Script, object: Variant) -> int:
	var object_name := _get_object_name(object)
	# TODO: resolve name collisions with local variables
	var pos := script.source_code.find("var " + object_name)
	return script.source_code.count("\n", 0, pos)

func _get_default_key() -> int:
	return _KEY_SNAKE_CASE
