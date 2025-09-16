# =============================================================================
# 📍 MINIMAL UNIT POSITION COMPONENT - Data Container Only
# =============================================================================
# Just stores basic position state. All logic handled by external systems.
class_name UnitPositionComponent
extends RefCounted

# === CORE IDENTIFICATION ===
var unit_id: String = ""

# === MINIMAL POSITION STATE ===
var map_x: int = -1                    # Tile X coordinate (-1 = not deployed)
var map_y: int = -1                    # Tile Y coordinate (-1 = not deployed)
var world_x: float = 0.0               # World X position (for visuals)
var world_y: float = 0.0               # World Y position (for visuals)
var facing_direction: int = 0          # 0=down, 1=left, 2=up, 3=right

# === DEPLOYMENT STATUS ===
var deployment_status: String = "not_deployed"  # "not_deployed", "deployed", "reserve"

# === UNIT SIZE (from template, immutable at runtime) ===
var footprint_size: Vector2i = Vector2i(1, 1)  # Unit dimensions

# =============================================================================
# 🏗️ STANDARD INITIALIZATION
# =============================================================================
func initialize_from_template(data: Dictionary) -> bool:
	"""Initialize from template data - minimal setup"""
	
	# Position data (usually starts undeployed)
	map_x = data.get("map_x", -1)
	map_y = data.get("map_y", -1)
	world_x = data.get("world_x", 0.0)
	world_y = data.get("world_y", 0.0)
	deployment_status = data.get("deployment_status", "not_deployed")
	facing_direction = data.get("facing_direction", 0)
	
	# Footprint size from template
	if data.has("footprint_size"):
		var size_data = data.footprint_size
		if size_data is Vector2i:
			footprint_size = size_data
		elif size_data is Dictionary:
			footprint_size = Vector2i(size_data.get("x", 1), size_data.get("y", 1))
		else:
			footprint_size = Vector2i(1, 1)
	else:
		footprint_size = Vector2i(1, 1)
	
	return true

# =============================================================================
# BASIC DATA ACCESS - No Logic
# =============================================================================
func is_deployed() -> bool:
	"""Check if unit is deployed"""
	return deployment_status == "deployed" and map_x >= 0 and map_y >= 0

func get_map_position() -> Vector2i:
	"""Get map position as Vector2i"""
	return Vector2i(map_x, map_y)

func set_map_position(pos: Vector2i) -> void:
	"""Set map position"""
	map_x = pos.x
	map_y = pos.y
	deployment_status = "deployed" if pos.x >= 0 and pos.y >= 0 else "not_deployed"

func get_world_position() -> Vector2:
	"""Get world position as Vector2"""
	return Vector2(world_x, world_y)

func set_world_position(pos: Vector2) -> void:
	"""Set world position"""
	world_x = pos.x
	world_y = pos.y

func clear_position() -> void:
	"""Clear position (remove from battlefield)"""
	map_x = -1
	map_y = -1
	deployment_status = "not_deployed"

# =============================================================================
# FOOTPRINT INFO - Read Only
# =============================================================================
func get_footprint_size() -> Vector2i:
	"""Get unit footprint size"""
	return footprint_size

# =============================================================================
# COMPONENT INTERFACE
# =============================================================================
func get_component_type() -> String:
	"""Get component type for GameUnitState"""
	return "position"

func debug_info() -> String:
	"""Get debug information about this component"""
	return "Position: (%d,%d) %s size=%s" % [map_x, map_y, deployment_status, footprint_size]
