@abstract
@tool
extends "../rule.gd"

func _get_rule_docstring() -> String:
	return "The stuff has to be good"

func _get_rule_name() -> String:
	return "Rule name"

func _get_default_severity() -> StringName:
	return &"Warning"

func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for o in _get_script_objects(script, _setting):
		var dict := _form_violation_dict(o, script, _setting)
		if not dict: continue
		result.append(dict)
	return result

func _get_script_objects(script: Script, _setting: Variant) -> Array:
	return []

func _form_violation_dict(object: Variant, script: Script, _setting: Variant) -> Dictionary:
	return {}

func _get_property_info() -> Dictionary:
	return {}
