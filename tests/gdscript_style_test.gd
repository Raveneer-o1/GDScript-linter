@warning_ignore_start("unused_variable")

class_name GDScriptStyleTest
extends Node

## A fixture containing examples for testing a GDScript style checker.
##
## It is not intended to be used as a linter component.

signal health_changed
@warning_ignore("unused_signal")
signal health_change
# VIOLATION: signal names should use snake_case and past tense.
@warning_ignore("unused_signal")
signal HealthChanged
@warning_ignore("unused_signal")
signal HealthChangedForReal

enum DamageType {
	PHYSICAL,
	FIRE,
	ICE,
}

# VIOLATION: enum names should use PascalCase, not CONSTANT_CASE.
enum DAMAGE_TYPE {
	PHYSICAL,
	FIRE,
	ICE,
}

const MAX_HEALTH = 100
# VIOLATION: constants should use CONSTANT_CASE.
const maxHealth = 75

@export var movement_speed: float = 120.0
# VIOLATION: variables should use snake_case.
@export var MovementSpeed: float = 90.0

var current_health: int = MAX_HEALTH
var _internal_counter: int = 0
# VIOLATION: private variables should start with a single underscore.
var internalCounter: int = 0

@onready var health_label: Label = get_node_or_null("HealthLabel") as Label


func _ready() -> void:
	health_changed.emit()


func _process(delta: float) -> void:
	# ADHERENCE: the parameter and local variable use snake_case.
	var elapsed_time := delta
	_internal_counter += int(elapsed_time)


## Returns the current health value.
##
## The result is clamped to the valid health range.
func get_health() -> int:
	return clampi(current_health, 0, MAX_HEALTH)


## Applies damage to this test object.
##
## [param amount] is the number of health points to remove.
## [param damage_type] describes the kind of damage being applied.
## [b]Note:[/b] This method is only a test fixture.
@warning_ignore("unused_parameter")
func apply_damage(amount: int, damage_type: DamageType) -> void:
	current_health = maxi(current_health - amount, 0)
	health_changed.emit()
	HealthChanged.emit()
	HealthChangedForReal.emit()


func undocumented_public_method() -> void:
	pass


## Returns whether the object can still receive damage.
func is_alive() -> bool:
	return current_health > 0


# VIOLATION: public function name uses PascalCase instead of snake_case.
func GetHealthPercentage() -> float:
	return float(current_health) / float(MAX_HEALTH)


# VIOLATION: private helper function is missing its leading underscore.
func recalculate_health() -> void:
	current_health = clampi(current_health, 0, MAX_HEALTH)


func _private_helper() -> void:
	# ADHERENCE: private helper function starts with one underscore.
	pass

func formatting_examples() -> void:
	var position_x := 10
	var position_y := 20

	# VIOLATION: missing spaces around the assignment operator.
	position_x=15

	# VIOLATION: missing space after commas.
	var coordinates_bad := Vector2(position_x,position_y)

	# ADHERENCE: spaces after commas and around operators.
	var coordinates_good := Vector2(position_x, position_y)

	# VIOLATION: unnecessary spaces inside an index expression.
	var values := [10, 20, 30]
	var first_value = values [0]

	# VIOLATION: unnecessary space before a function-call parenthesis.
	print ("This call has an extra space.")

	# ADHERENCE: no unnecessary space before the call.
	print("This call is formatted correctly.")

	# VIOLATION: vertically aligned assignments add unnecessary spaces.
	var horizontal       = 100
	var vertical         = 200
	var movement_velocity = 300

	# ADHERENCE: ordinary single spaces around the assignment operator.
	var clean_horizontal = 100
	var clean_vertical = 200

	# VIOLATION: unnecessary parentheses around a condition.
	if (position_x > 0):
		pass

	# ADHERENCE: omit unnecessary parentheses.
	if position_y > 0:
		pass

	# ADHERENCE: ternary expressions are an allowed single-line expression.
	var direction_name := "right" if position_x > 0 else "left"

	# VIOLATION: multiple statements on one line.
	if position_x > 0: position_x = 0

	# ADHERENCE: use one statement per line.
	if position_y > 0:
		position_y = 0

	# ADHERENCE: multiline arrays use one indentation level and a trailing comma.
	var good_array := [
		1,
		2,
		3,
	]

	# VIOLATION: multiline array is missing its trailing comma.
	var array_without_trailing_comma := [
		4,
		5,
		6
	]

	# ADHERENCE: a single-line array does not need a trailing comma.
	var compact_array := [7, 8, 9]

	# VIOLATION: trailing comma is unnecessary in a single-line array.
	var compact_array_with_trailing_comma := [7, 8, 9,]

	# ADHERENCE: a multiline dictionary uses a trailing comma.
	var good_dictionary := {
		"name": "Example",
		"health": 100,
	}

	# VIOLATION: single-line dictionary should have inner spacing.
	var compact_dictionary_bad := {"name": "Example"}

	# ADHERENCE: single-line dictionary has a space just inside each brace.
	var compact_dictionary_good := { "name": "Example" }

	# VIOLATION: single quotes are used without an escaping benefit.
	var quote_style_bad := 'ordinary string'

	# ADHERENCE: double quotes are preferred for ordinary strings.
	var quote_style_good := "ordinary string"

	# ADHERENCE: single quotes avoid escaping the double quote.
	var quote_style_exception := 'The word "quoted" is here.'

	# VIOLATION: floating-point literal omits its leading zero.
	var fraction_without_leading_zero := .25

	# VIOLATION: floating-point literal omits its trailing zero.
	var whole_without_trailing_zero := 12.

	# ADHERENCE: floating-point literals include leading and trailing zeroes.
	var good_fraction := 0.25
	var good_whole_float := 12.0

	# VIOLATION: hexadecimal digits should be lowercase.
	var uppercase_hex := 0xFFAA00

	# ADHERENCE: hexadecimal digits are lowercase.
	var lowercase_hex := 0xffaa00

	# VIOLATION: large integer is harder to read without separators.
	var hard_to_read_large_number := 1234567890

	# ADHERENCE: underscores improve readability in large numeric literals.
	var readable_large_number := 1_234_567_890


func comment_examples() -> void:
	# ADHERENCE: regular comments start with a space.

	#VIOLATION: regular comment is missing the required space.

	# ADHERENCE: commented-out code has no space after the hash.
	#print("This is intentionally commented-out code.")

	# VIOLATION: this resembles a comment, but has a space and is
	# therefore not the preferred form for commented-out code.
	# print("This is another commented-out line.")
	pass

func long_line_examples() -> void:
	var position_x := 25
	var position_y := 50
	# VIOLATION: this source line intentionally exceeds the 100-character
	# recommendation from the official guide so a line-length rule can detect it.
	var deliberately_long_variable_name_for_testing_line_length := "This string is intentionally placed on a very long source line to trigger the checker."

	# ADHERENCE: multiline expressions use parentheses and continuation
	# indentation that is visually distinct from the function body.
	var is_inside_bounds := (
			position_x > 0
			and position_x < 100
			and position_y > 0
			and position_y < 100
	)

	# ADHERENCE: boolean expressions use the English operators.
	if is_inside_bounds and is_alive():
		print("Inside bounds.")

	# VIOLATION: redundant parentheses around a simple expression.
	var redundant_parentheses := (position_x + position_y)

	print([
		deliberately_long_variable_name_for_testing_line_length,
		redundant_parentheses,
	])


# VIOLATION: this public method appears after the private helper above.
# The official guide recommends public methods before private methods.
func public_method_after_private() -> void:
	pass


## A small inner class used to test class declaration formatting.
class InventoryEntry:
	var item_name: String
	var quantity: int
	
	func _init(new_item_name: String, new_quantity: int) -> void:
		item_name = new_item_name
		quantity = new_quantity


@warning_ignore_restore("unused_variable")
