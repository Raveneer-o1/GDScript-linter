@abstract
extends Node

@abstract func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]
@abstract func _get_rule_name() -> String
@abstract func _get_rule_docstring() -> String

func _get_default_severity() -> StringName:
	return &"Warning"

func get_rule_name() -> String:
	return _get_rule_name().to_snake_case()

func get_rule_docstring() -> String:
	return _get_rule_docstring()

func get_violations(s: Script, setting: Variant) -> Array[Dictionary]:
	if not s: return [] as Array[Dictionary]
	var result := _get_violations(s, setting)
	for d in result:
		d.merge({
			"file": s.resource_path
		})
	return result

## The returned dictionary must have the following entries in order to be valid:[br]
## [code]type[/code][br]
## [code]default[/code][br]
## [br]
## And the following if needed: [br]
## [code]hint[/code][br]
## [code]hint_string[/code][br]
func _get_property_info() -> Dictionary:
	return {}

func _get_severity() -> StringName:
	var editor_settings := EditorInterface.get_editor_settings()
	#editor_settings.has_setting()
	return &""

func get_property_info() -> Dictionary:
	var _overridden := _get_property_info()
	if _overridden and \
			_overridden.has("type") and \
			_overridden.has("default"):
		_overridden.merge(
			{ 
				"name": get_rule_name(),
				"editor_docstring": get_rule_docstring(),
				"severity": _get_severity(),
			}, 
			true
		)
		return _overridden
	return {
		"name": get_rule_name(),
		"type": TYPE_BOOL,
		"default": true,
		"editor_docstring": get_rule_docstring(),
		"severity": _get_severity(),
		#"hint": PROPERTY_HINT_FLAGS,
		#"hint_string": ,
	}
