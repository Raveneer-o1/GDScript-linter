@tool
extends "../rule.gd"


#"Disable,snake_case,camelCase,PascalCase,CONSTANT_CASE"

const _SETTING_INT_TO_STR = {
	0: "Disable",
	1: "snake_case",
	2: "camelCase",
	3: "PascalCase",
	4: "CONSTANT_CASE",
}

func _get_rule_docstring() -> String:
	return  \
"[b]Disable:[/b] Do not apply this rule.
[b]snake_case:[/b] Signals must be written in [b][i]snake_case[/i][/b].
[b]camelCase:[/b] Signals must be written in [b][i]camelCase[/i][/b].
[b]PascalCase:[/b] Signals must be written in [b][i]PascalCase[/i][/b].
[b]CONSTANT_CASE:[/b] Signals must be written in [b][i]CONSTANT_CASE[/i]/[b]."

func _get_setting_hint_string() -> String:
	return ",".join(_SETTING_INT_TO_STR.values())

func _get_rule_name() -> String:
	return "Signals Naming"

func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _setting == 0: return result
	for o in _get_script_objects(script, _setting):
		var dict := _form_violation_dict(o, script, _setting)
		if not dict: continue
		result.append(dict)
	return result

func _get_script_objects(script: Script, _setting: Variant) -> Array:
	return script.get_script_signal_list()

func _form_violation_dict(object: Variant, script: Script, _setting: Variant) -> Dictionary:
	var signal_dict: Dictionary = object
	var signal_name := signal_dict["name"] as String
	if signal_name == _get_case_transformed(signal_name, _setting):
		return {}
	var pos := script.source_code.find("signal " + signal_name)
	return {
			"member": signal_name,
			"line": script.source_code.count("\n", 0, pos),
			"description": "Signal should use %s" % _SETTING_INT_TO_STR.get(_setting, "???"),
	}

func _get_case_transformed(str: String, setting: int) -> String:
	match setting:
		1: return str.to_snake_case()
		2: return str.to_camel_case()
		3: return str.to_pascal_case()
		4: return str.to_upper().replace(" ", "_")
	push_error("Unknown setting value: %d" % setting)
	return ""

func _get_property_info() -> Dictionary:
	return {
		"type": TYPE_INT,
		"default": 1,
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": _get_setting_hint_string(),
	}
