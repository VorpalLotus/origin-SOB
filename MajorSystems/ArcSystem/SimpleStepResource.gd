@tool
extends Resource
class_name SimpleStepResource

# ============================================================================
# CORE STEP CONFIGURATION
# ============================================================================
@export_group("Step Execution")
@export var scene_ref: PackedScene  # The .tscn file that handles this step
@export var is_final_step: bool = false  # Marks end of arc
@export var display_name: String = ""  # Optional override for inspector/debug

# ============================================================================
# OPTIONAL METADATA (only when needed)
# ============================================================================
@export_group("Step Data", "data_")
@export var data_recruit_units: Array[String] = []  # For recruit steps
@export var data_extra: Dictionary = {}  # Any additional metadata

# ============================================================================
# VALIDATION & UTILITIES
# ============================================================================
func is_valid() -> bool:
	return scene_ref != null

func get_display_name() -> String:
	if not display_name.is_empty():
		return display_name
	if scene_ref:
		return scene_ref.resource_path.get_file().get_basename()
	return "Unnamed Step"

func get_summary() -> String:
	var name = get_display_name()
	var scene_path = scene_ref.resource_path if scene_ref else "❌ No Scene"
	var final_marker = " [FINAL]" if is_final_step else ""
	return "%s (%s)%s" % [name, scene_path, final_marker]

# ============================================================================
# RUNTIME EXECUTION DATA
# ============================================================================
func get_execution_data() -> Dictionary:
	return {
		"scene": scene_ref,
		"is_final": is_final_step,
		"display_name": get_display_name(),
		"recruit_units": data_recruit_units,
		"extra_data": data_extra,
	}
