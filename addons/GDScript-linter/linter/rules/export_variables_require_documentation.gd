@tool
extends "../rule.gd"

#const _FUNC_PATTERN := r"(##.*?)?\nfunc\s+?(.*)\("
const _FUNC_PATTERN := r"(##.*?\n)?@export\s+var[^\S\r\n]+?(.*?)[^\S\r\n]*:[^\S\r\n]*.*?(##.*|\n|$)"

func _get_rule_docstring() -> String:
	return "If enabled, detects when exported properties don't have a docstring defined with '##'"

func _get_rule_name() -> String:
	return "documentation/Undocumented export property"

func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]:
	var code := script.source_code
	
	var regex := RegEx.new()
	regex.compile(_FUNC_PATTERN)
	var regex_matches := regex.search_all(code)
	if not regex_matches: return [] as Array[Dictionary]
	
	var result: Array[Dictionary] = []
	
	for regex_match in regex_matches:
		var matches := regex_match.strings
		
		#var full_match := matches[0]
		var docsctring := matches[1]
		var var_name := matches[2]
		var inline_doc := matches[3]
		
		# exports don't care about underscore
		#if var_name.begins_with("_"): continue
		if docsctring or inline_doc.begins_with("##"): continue
		
		#var base_script := script.get_base_script()
		#var _var_found := false
		#while base_script:
			#var properties := base_script.get_property_list()
			#var index := properties.find_custom(func(d: Dictionary) -> bool:
				#return d.name == var_name
			#)
			#if index >= 0:
				#_var_found = true
				#break
			#base_script = base_script.get_base_script()
		#if _var_found: continue
		
		var line := code.count("\n", 0, regex_match.get_start()) + 1
		
		result.append({
			"member": var_name,
			"line": line,
			"description": "Export property without documentation",
		})
	return result
