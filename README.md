# GDScript Style

A modular, customizable style checker for Godot Engine.

**GDScript Style** is an editor plugin designed to help maintain consistent GDScript code style through configurable rules. It catches style violations defined by the rules customized to your project's needs.

## Features

- **Modularity:** Rules are defined to handle a single task.
- **Customization:** Every rule can be customized or disabled to meet the project's requirements.
- **Godot-native implementation:** The plugin is implemented in GDScript and runs natively in the editor.
- **Ignore list:** Any particular violation can be marked to be ignored by the linter.

## Installation

## Customization

**GDScript Style** offers two levels of customization
1. Rules can define a single configurable setting exposed via Godot's Editor Settings. The setting is passed to the rule when linting and can be used to fine-tune the behavior.
2. Each rule receives an additional setting that defines how linter treats the violations detected by it. This includes configuring the setting to be treated as errors vs notifications and automatic fixes when available.
