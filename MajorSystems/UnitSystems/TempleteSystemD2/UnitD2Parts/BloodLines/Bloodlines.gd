# BloodlineData.gd
extends Resource
class_name BloodlineData
# Simple bloodline template - just race identity and shared resources
# Scion evolution handled by separate Scion system

# ============================================================================
# BLOODLINE IDENTITY
# ============================================================================
@export var name: String = ""
@export var bloodline_id: String = ""
@export var description: String = ""
@export var symbol: Texture2D  # Easy reference symbol/icon

# ============================================================================
# SHARED BLOODLINE RESOURCES
# ============================================================================
@export var shared_resources: Array[Resource] = []  # Generic Resource references

# ============================================================================
# VALIDATION & QUERIES
# ============================================================================

func is_valid() -> bool:
	return not name.is_empty() and not bloodline_id.is_empty()

func get_resources() -> Array[Resource]:
	"""Get copy of shared resources"""
	return shared_resources.duplicate()

func has_resource(resource: Resource) -> bool:
	"""Check if bloodline has a specific resource"""
	return shared_resources.has(resource)

func add_resource(resource: Resource) -> bool:
	"""Add a resource to the bloodline"""
	if not resource:
		return false
	
	# Check for duplicates
	if has_resource(resource):
		return false
	
	shared_resources.append(resource)
	return true

func remove_resource(resource: Resource) -> bool:
	"""Remove a resource from the bloodline"""
	var index = shared_resources.find(resource)
	if index != -1:
		shared_resources.remove_at(index)
		return true
	return false

func get_resource_count() -> int:
	"""Get number of shared resources"""
	return shared_resources.size()

func clear_resources() -> void:
	"""Remove all resources"""
	shared_resources.clear()

# ============================================================================
# VALIDATION & CLEANUP
# ============================================================================

func cleanup_null_resources() -> int:
	"""Remove null resource references and return count removed"""
	var original_size = shared_resources.size()
	shared_resources = shared_resources.filter(func(resource): return resource != null)
	return original_size - shared_resources.size()

# ============================================================================
# DEVELOPMENT HELPERS
# ============================================================================

func print_resources() -> void:
	"""Debug helper: print all resources for this bloodline"""
	print("\n🧬 Bloodline '%s' resources:" % name)
	
	if shared_resources.is_empty():
		print("  No resources")
		return
	
	for resource in shared_resources:
		if resource == null:
			print("  ❌ NULL resource reference")
		else:
			print("  %s (%s)" % [resource.resource_path, resource.get_class()])

func get_debug_info() -> Dictionary:
	"""Get debug information about the bloodline"""
	var info = {
		"name": name,
		"bloodline_id": bloodline_id,
		"resource_count": shared_resources.size(),
		"null_resources": 0
	}
	
	for resource in shared_resources:
		if resource == null:
			info.null_resources += 1
	
	return info
