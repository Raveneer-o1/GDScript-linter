@tool
extends "../rule.gd"

const _PATTERN := r"(##.*?\n)?@export\s+var[^\S\r\n]+?(.*?)[^\S\r\n]*:[^\S\r\n]*.*?(##.*|\n|$)"

func _get_rule_docstring() -> String:
	return "If enabled, detects when exported properties don't have a docstring defined with '##'"

func _get_rule_name() -> String:
	return "documentation/Undocumented export property"

func _get_violations(script: Script, _setting: Variant = null) -> Array[Dictionary]:
	var code := script.source_code
	
	var regex := RegEx.new()
	regex.compile(_PATTERN)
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
		
		if docsctring or inline_doc.begins_with("##"): continue
		
		var line := code.count("\n", 0, regex_match.get_start()) + 1
		
		result.append({
			"member": var_name,
			"line": line,
			"description": "Export property without documentation",
		})
	return result
