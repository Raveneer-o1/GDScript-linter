@tool
extends "../rule.gd"

#const _FUNC_PATTERN := r"(##.*?)?\nfunc\s+?(.*)\("
const _FUNC_PATTERN := r"(##.*?)?\n(?:@\w+\s+)?func[^\S\r\n]+?(.*)[^\S\r\n]*\(.*?->[^\S\r\n]*\w*:?[^\S\r\n]*(##.*)?"

func _get_rule_docstring() -> String:
	return "If enabled, detects when public funtions (without trailing underscore in their name) don't have a docstring defined with '##'"

func _get_rule_name() -> String:
	return "documentation/Undocumented pulbic function"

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
		var func_name := matches[2]
		var inline_doc := matches[3]
		
		if func_name.begins_with("_"): continue
		if docsctring or inline_doc: continue
		var base_script := script.get_base_script()
		var _method_found := false
		while base_script:
			if base_script.has_script_method(func_name):
				_method_found = true
				break
			base_script = base_script.get_base_script()
		if _method_found: continue
		
		var line := code.count("\n", 0, regex_match.get_start()) + 1
		
		result.append({
			"member": func_name,
			"line": line,
			"description": "Public function without documentation",
		})
	return result
