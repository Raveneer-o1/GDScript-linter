@tool
extends HBoxContainer

const Plugin = preload("../plugin.gd")
const StyleScanner = preload("./style_scanner.gd")

const EDITOR_SETTINGS = Plugin.PLUGIN_SETTINGS + &"visible_rules/"
const NOTE_EDITOR_SETTINGS = EDITOR_SETTINGS + &"note"
const WARNING_EDITOR_SETTINGS = EDITOR_SETTINGS + &"warning"
const ERROR_EDITOR_SETTINGS = EDITOR_SETTINGS + &"error"
const INFO_EDITOR_SETTINGS = EDITOR_SETTINGS + &"to_be_fixed"
const DISABLE_EDITOR_SETTINGS = EDITOR_SETTINGS + &"ignored"

@onready var style_scanner: StyleScanner = $"../.."

func get_setting_value(severity: StringName) -> bool:
	var editor_settings := EditorInterface.get_editor_settings()
	match severity:
		Plugin.SEVERITY_AUTO_FIX:
			return editor_settings.get_setting(INFO_EDITOR_SETTINGS)
		Plugin.SEVERITY_DISABLED:
			return editor_settings.get_setting(DISABLE_EDITOR_SETTINGS)
		Plugin.SEVERITY_ERROR:
			return editor_settings.get_setting(ERROR_EDITOR_SETTINGS)
		Plugin.SEVERITY_NOTE:
			return editor_settings.get_setting(NOTE_EDITOR_SETTINGS)
		Plugin.SEVERITY_WARNING:
			return editor_settings.get_setting(WARNING_EDITOR_SETTINGS)
	push_error("Unknown severity value: ", severity)
	return true

func _ready() -> void:
	_init_settings()
	for c in get_children():
		if c is not Button:
			continue
		_connect_button.call_deferred(c)
	_update_buttons()

func _init_settings() -> void:
	_init_setting(NOTE_EDITOR_SETTINGS, true)
	_init_setting(WARNING_EDITOR_SETTINGS, true)
	_init_setting(ERROR_EDITOR_SETTINGS, true)
	_init_setting(INFO_EDITOR_SETTINGS, true)
	_init_setting(DISABLE_EDITOR_SETTINGS, false)

func _init_setting(setting: StringName, value: bool) -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	if not editor_settings.has_setting(setting):
		editor_settings.set_setting(setting, value)
	editor_settings.set_initial_value(setting, value, false)

func _connect_button(b: Button) -> void:
	b.toggled.connect(style_scanner.filter.update_visibility.call_deferred.unbind(1))

func _update_buttons() -> void:
	$ErrorButton.set_pressed_no_signal(not get_setting_value(Plugin.SEVERITY_ERROR))
	$WarningButton.set_pressed_no_signal(not get_setting_value(Plugin.SEVERITY_WARNING))
	$NoteButton.set_pressed_no_signal(not get_setting_value(Plugin.SEVERITY_NOTE))
	$InfoButton.set_pressed_no_signal(not get_setting_value(Plugin.SEVERITY_AUTO_FIX))
	$DisabledButton.set_pressed_no_signal(not get_setting_value(Plugin.SEVERITY_DISABLED))

func _on_error_button_toggled(toggled_on: bool) -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	editor_settings.set_setting(ERROR_EDITOR_SETTINGS, not toggled_on)


func _on_warning_button_toggled(toggled_on: bool) -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	editor_settings.set_setting(WARNING_EDITOR_SETTINGS, not toggled_on)


func _on_note_button_toggled(toggled_on: bool) -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	editor_settings.set_setting(NOTE_EDITOR_SETTINGS, not toggled_on)


func _on_info_button_toggled(toggled_on: bool) -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	editor_settings.set_setting(INFO_EDITOR_SETTINGS, not toggled_on)


func _on_disabled_button_toggled(toggled_on: bool) -> void:
	var editor_settings := EditorInterface.get_editor_settings()
	editor_settings.set_setting(DISABLE_EDITOR_SETTINGS, not toggled_on)
