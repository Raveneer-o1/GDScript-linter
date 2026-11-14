@abstract
extends Node

@abstract func _get_violations(script: Script) -> Array[Dictionary]
@abstract func _get_rule_name() -> String

func get_rule_name() -> String:
	return _get_rule_name()

func get_violations(s: Script) -> Array[Dictionary]:
	if not s: return [] as Array[Dictionary]
	var result := _get_violations(s)
	for d in result:
		d.merge({
			"file": s.resource_path
		})
	return result
