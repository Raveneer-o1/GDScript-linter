@abstract
extends "../rule.gd"

## Disable
const _KEY_DISABLE = 0
## snake_case
const _KEY_SNAKE_CASE = 1
## camelCase
const _KEY_CAMEL_CASE = 2
## PascalCase
const _KEY_PASCAL_CASE = 3
## CONSTANT_CASE
const _KEY_CONSTANT_CASE = 4

const _SETTING_INT_TO_STR = {
	_KEY_DISABLE: "Disable",
	_KEY_SNAKE_CASE: "snake_case",
	_KEY_CAMEL_CASE: "camelCase",
	_KEY_PASCAL_CASE: "PascalCase",
	_KEY_CONSTANT_CASE: "CONSTANT_CASE",
}

@abstract func _get_member_type_plural() -> String
@abstract func _get_object_name(object: Variant) -> String
@abstract func _get_script_objects(script: Script) -> Array
@abstract func _get_line(script: Script, object: Variant) -> int
@abstract func _get_default_key() -> int

func _fix(s: Script, what: Dictionary) -> void:
	var member_name: String = what.get("member", "")
	if not member_name: 
		push_error("Empty name. \n\t", what)
		return
	
	var target_name := _get_case_transformed(
			member_name, 
			get_editor_setting(_get_default_key())
	)
	if _check_name_collisions(s, target_name):
		push_warning("Name collision detecred with %s. Fix aborted." % target_name)
		return
	
	var regex := RegEx.new()
	const PATTERN = r"\W%s(?:\W|$)"
	regex.compile(PATTERN % member_name)
	var matches := regex.search_all(s.source_code)
	matches.reverse()
	for m in matches:
		s.source_code = s.source_code \
				.erase(m.get_start() + 1, member_name.length()) \
				.insert(m.get_start() + 1, target_name)

func _get_rule_docstring() -> String:
	return  \
"[b]Disable:[/b] Do not apply this rule.
[b]snake_case:[/b] %s must use [b][i]snake_case[/i][/b].
[b]camelCase:[/b] %s must use [b][i]camelCase[/i][/b].
[b]PascalCase:[/b] %s must use [b][i]PascalCase[/i][/b].
[b]CONSTANT_CASE:[/b] %s must use [b][i]CONSTANT_CASE[/i][/b]." % \
		[
			_get_member_type_plural().to_lower(),
			_get_member_type_plural().to_lower(),
			_get_member_type_plural().to_lower(),
			_get_member_type_plural().to_lower(),
		]

func _get_rule_name() -> String:
	return "naming/%s" % _get_member_type_plural()

func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _setting == 0: return result
	for o in _get_script_objects(script):
		var dict := _form_violation_dict(o, script, _setting)
		if not dict: continue
		result.append(dict)
	return result

func _get_fix_tooltip() -> String:
	return "This will replace all instantes of this member in this script " + \
			"but will not rename other instanses in other scripts"

func _form_violation_dict(object: Variant, script: Script, _setting: Variant) -> Dictionary:
	var object_name := _get_object_name(object)
	if object_name == _get_case_transformed(object_name, _setting):
		return {}
	return {
			"member": object_name,
			"line": _get_line(script, object),
			"description": "%s should use %s" % \
					[_get_member_type_plural(), _SETTING_INT_TO_STR.get(_setting, "???")],
	}

func _get_case_transformed(str: String, setting: int) -> String:
	match setting:
		_KEY_DISABLE: return str
		_KEY_SNAKE_CASE: return str.to_snake_case()
		_KEY_CAMEL_CASE: return str.to_camel_case()
		_KEY_PASCAL_CASE: return str.to_pascal_case()
		_KEY_CONSTANT_CASE: return str.to_upper().replace(" ", "_")
	push_error("Unknown setting value: %d" % setting)
	return ""

func _check_name_collisions(s: Script, target_name: String) -> bool:
	if not target_name: 
		push_error("Can not find empty member")
		return true
	# Important: has_method() is not applicable here as it does 
	# not check inherited members
	if s.get_script_method_list().find_custom(
			func(d): return d["name"] == target_name
	) >= 0:
		return true
	if s.get_script_property_list().find_custom(
			func(d): return d["name"] == target_name
	) >= 0:
		return true
	if s.get_script_signal_list().find_custom(
			func(d): return d["name"] == target_name
	) >= 0:
		return true
	return false

func _get_property_info() -> Dictionary:
	return {
		"type": TYPE_INT,
		"default": _get_default_key(),
		"hint": PROPERTY_HINT_ENUM,
		"hint_string": _get_setting_hint_string(),
	}

func _get_setting_hint_string() -> String:
	return ",".join(_SETTING_INT_TO_STR.values())
