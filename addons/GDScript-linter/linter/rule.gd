@abstract
extends Node

const Plugin = preload("../plugin.gd")

@abstract func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]
@abstract func _get_rule_name() -> String
@abstract func _get_rule_docstring() -> String

## This method should return one of the values defined in the plugin's
## [constant SEVERITY_STRING] constant.
func _get_default_severity() -> StringName:
	return Plugin.SEVERITY_WARNING

func _get_fix_tooltip() -> String:
	return ""

func _get_fix_button_texture() -> Texture2D:
	return null

## Returns this rule's name formatted with [method String.to_snake_case].
func get_rule_name() -> String:
	return _get_rule_name().to_snake_case()

## Returns the description of this rule meant as an editor hint.
func get_rule_docstring() -> String:
	return _get_rule_docstring()

func _fix(s: Script, what: Dictionary) -> void:
	push_error("called undefined _fix() on: %s" % \
			(get_script() as Script).resource_path)

func _fix_wrapper(s: Script, what: Dictionary) -> void:
	_fix(s, what)
	var err := ResourceSaver.save(s)
	if err != OK:
		push_error("Save error: ", error_string(err))
		return
	err = s.reload()
	if err != OK:
		push_error("Reload error: ", error_string(err))
		return
	

## Returns the dictionary defining the autiomatic fix. Has the following entries:[br][br]
## [code]callback[/code]: the method used to attempt automatic fixes for
## violations of this rule.[br][br]
## [code]texture[/code][i](optional)[/i]: The [Texture2D] resource to be
## displayed as the button's icon.[br][br]
## [code]tooltip[/code][i](optional)[/i]: a [String] serving as a tooltip
## for the button.[br][br]
## The returned callable has the following signature:
## [codeblock]
## func (s: Script, what: Dictionary) -> void
## [/codeblock]
## The [param what] argument should contain the same
## data returned by [method get_violations].[br][br]
## If the rule does not support automatic correction, returns empty dictionary.
func get_fix() -> Dictionary:
	var callback := _get_fix_callback()
	if not callback: return {}
	var result := { "callback": callback }
	var texture := _get_fix_button_texture()
	var tooltip := _get_fix_tooltip()
	if texture:
		result["texture"] = texture
	if tooltip:
		result["tooltip"] = tooltip
	return result

func _get_fix_callback() -> Callable:
	if not (get_script() as Script).has_script_method(&"_fix"):
		return Callable()
	return _fix_wrapper

## Returns all violations of this rule found in the given script [param s].
## Each violation is a dictionary with the following keys:
## [br][code]file[/code]: Full path to the script file.
## [br][code]severity[/code]: One of the values defined by the plugin's
## [constant SEVERITY_STRING] constant.
## [br][code]member[/code]: [b]Name[/b] of the class member violating the rule
## (e.g., function name or property name).
## [br][code]line[/code]: Line number in the script file.
## [br][code]description[/code]: Description of the violation.
## This text is written to the linter results, not as an editor description.
## [br][code]fix[/code]: Dictionary defining the autiomatic fix
## [br][code].rule[/code]: Reference to this object
## (see [method get_fix])
func get_violations(s: Script, setting: Variant) -> Array[Dictionary]:
	if not s: return [] as Array[Dictionary]
	var result := _get_violations(s, setting)
	var fix := get_fix()
	for d in result.duplicate():
		if not d.has("member"):
			push_error("%s reported invalid violation: 'member' is missing" % get_rule_name(), d)
			result.erase(d)
			continue
		d.merge({
			"file": s.resource_path,
			"severity": get_severity(),
			"fix": fix,
			".rule": self,
		})
	return result

## The returned dictionary must have the following entries in order to be valid:[br]
## [code]type[/code]: one of the type constants (see [enum Variant.Type]);[br]
## [code]default[/code]: the default value for the editor property;[br]
## [br]
## And the following if needed: [br]
## [code]hint[/code][br]
## [code]hint_string[/code][br]
## [br]
## [b]Note:[/b] By default, every rule receives a [bool] property and is skipped by
## the linter when the user disables it. If you use any other property type, it is
## your responsibility to provide a way to disable the rule and to handle the value
## set by the user (the rule is invoked for any non‑bool property type regardless
## of its actual value). [br][br]
## [b]Note 2:[/b] The user can still disable the rule by setting the warning setting
## to [b]Disable[/b], even if this setting does not provide such functionality.
func _get_property_info() -> Dictionary:
	return {}

## Returns the severity setting for this rule.
## If the editor setting exists (it should be created during plugin initialization),
## returns its value. Otherwise, returns this rule's default
## severity (defined by overriding [method _get_default_severity]).
func get_severity() -> StringName:
	var editor_settings := EditorInterface.get_editor_settings()
	var setting := Plugin.SEVERITY_SETTINGS.path_join(get_rule_name())
	if editor_settings.has_setting(setting):
		return editor_settings.get_setting(setting)
	return _get_default_severity()

## Returns the dictionary describing this rule for creating its editor property.
## Contains the following keys:
## [br][code]name[/code]: Rule name (also obtainable via [method get_rule_name]).
## [br][code]type[/code]: Editor property type
## (e.g., [constant @GlobalScope.TYPE_BOOL]).
## [br][code]default[/code]: Default (reset) value of the property.
## [br][code]editor_docstring[/code]: Description applied to the editor property.
## [br][code]severity[/code]: One of the values defined by the plugin's
## [constant SEVERITY_STRING] constant.
## [br][code]hint[/code] and [code]hint_string[/code]:
## See [enum @GlobalScope.PropertyHint].
func get_property_info() -> Dictionary:
	var _overridden := _get_property_info()
	if _overridden and \
			_overridden.has("type") and \
			_overridden.has("default"):
		_overridden.merge(
			{ 
				"name": get_rule_name(),
				"editor_docstring": get_rule_docstring(),
				"severity": get_severity(),
			}, 
			true
		)
		return _overridden
	return {
		"name": get_rule_name(),
		"type": TYPE_BOOL,
		"default": true,
		"editor_docstring": get_rule_docstring(),
		"severity": get_severity(),
		#"hint": PROPERTY_HINT_FLAGS,
		#"hint_string": ,
	}

## Returns the current value of the editor setting associated with this rule.
## The type is defined by [method get_property_info].
## If the setting does not exist, returns [param default].
func get_editor_setting(default: Variant = true) -> Variant:
	var editor_settings := EditorInterface.get_editor_settings()
	var setting: String = Plugin.RULES_SETTINGS_SUB.path_join(get_rule_name())
	if not editor_settings.has_setting(setting): return default
	return editor_settings.get_setting(setting)
