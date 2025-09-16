# === UnitNodeRegistry.gd (Production-Ready with Auto-Cleanup) ===
extends Node

# === Configuration ===
@export var verbose_logging: bool = false
@export var overwrite_policy: OverwritePolicy = OverwritePolicy.WARN_AND_REPLACE

enum OverwritePolicy {
	WARN_AND_REPLACE,  # Default: warn but allow replacement
	ERROR_AND_REJECT,  # Reject registration and show error
	SILENT_REPLACE     # Replace silently
}

# === Core Storage (Typed) ===
var nodes_by_id: Dictionary = {}  # String -> WeakRef
var connected_signals: Dictionary = {}  # String -> SignalConnection for cleanup

# === Auto-cleanup timer ===
var cleanup_timer: Timer

# === CORE FUNCTIONS (Enhanced with Auto-Unregister) ===

func register_node(unit_id: String, node: Node) -> bool:
	"""Register node with automatic cleanup on tree_exiting"""
	if unit_id.is_empty():
		push_error("❌ register_node called with empty id!")
		return false
	
	if not is_instance_valid(node):
		push_error("❌ register_node called with invalid node for id: %s" % unit_id)
		return false
	
	# Handle existing registration based on policy
	if nodes_by_id.has(unit_id):
		match overwrite_policy:
			OverwritePolicy.ERROR_AND_REJECT:
				push_error("❌ Unit ID already registered: %s" % unit_id)
				return false
			OverwritePolicy.WARN_AND_REPLACE:
				push_warning("⚠️ Overwriting existing node registration for unit_id: %s" % unit_id)
				_cleanup_existing_registration(unit_id)
			OverwritePolicy.SILENT_REPLACE:
				_cleanup_existing_registration(unit_id)
	
	# Store as weak reference
	nodes_by_id[unit_id] = weakref(node)
	
	# Set unit_id as metadata (universal and safe)
	node.set_meta("unit_id", unit_id)
	
	# Connect to tree_exiting for automatic cleanup (all Nodes have this signal)
	var cleanup_callable = _create_cleanup_callable(unit_id)
	node.tree_exiting.connect(cleanup_callable, Object.CONNECT_ONE_SHOT)
	connected_signals[unit_id] = {
		"node": weakref(node),
		"callable": cleanup_callable
	}
	
	_log_verbose("📝 Registered node for unit: %s" % unit_id)
	return true

func unregister_node(unit_id: String) -> bool:
	"""Unregister node and clean up connections"""
	if not nodes_by_id.has(unit_id):
		return false
	
	_cleanup_existing_registration(unit_id)
	_log_verbose("🗑️ Unregistered node for unit: %s" % unit_id)
	return true

func get_unit_node_by_id(unit_id: String) -> Node:
	"""Get node by ID with automatic cleanup of dead references"""
	if not nodes_by_id.has(unit_id):
		return null
	
	var weak_ref = nodes_by_id[unit_id]
	if weak_ref == null:
		_cleanup_dead_reference(unit_id)
		return null
	
	var node = weak_ref.get_ref()
	if node == null:
		_cleanup_dead_reference(unit_id)
		return null
	
	return node

# === ENHANCED API (Typed Returns) ===

func get_unit_node(unit_id: String) -> Node:
	"""Alias for get_unit_node_by_id"""
	return get_unit_node_by_id(unit_id)

func has_unit_node(unit_id: String) -> bool:
	"""Check if unit node is registered and valid"""
	return get_unit_node_by_id(unit_id) != null

func get_all_unit_ids() -> Array[String]:
	"""Get array of all valid unit IDs"""
	var valid_ids: Array[String] = []
	for unit_id in nodes_by_id.keys():
		if get_unit_node_by_id(unit_id) != null:
			valid_ids.append(unit_id)
	return valid_ids

func get_all_valid_nodes() -> Array[Node]:
	"""Get array of all valid nodes"""
	var valid_nodes: Array[Node] = []
	for unit_id in get_all_unit_ids():
		var node = get_unit_node_by_id(unit_id)
		if node:
			valid_nodes.append(node)
	return valid_nodes

func get_registry_state() -> Dictionary:
	"""Get typed registry state info (NOTE: auto-cleans invalid references)"""
	var total_refs = nodes_by_id.size()
	var valid_ids = get_all_unit_ids()  # This auto-cleans invalid refs
	var valid_count = valid_ids.size()
	var dead_count = total_refs - valid_count
	
	return {
		"total_references": total_refs,
		"valid_nodes": valid_count,
		"dead_references": dead_count,
		"health_percentage": (float(valid_count) / float(total_refs)) * 100.0 if total_refs > 0 else 100.0,
		"valid_ids": valid_ids,
		"signal_connections": connected_signals.size()
	}

func get_node_count() -> int:
	"""Get total number of valid nodes"""
	return get_all_unit_ids().size()

# === ID UTILITIES ===

func get_id_from_node(node: Node) -> String:
	"""Get unit ID from node metadata"""
	if not is_instance_valid(node):
		return ""
	
	if node.has_meta("unit_id"):
		return node.get_meta("unit_id", "")
	
	return ""

# === POSITION MANAGEMENT (Fixed for Node Types) ===

func update_unit_position(unit_id: String, position: Vector2) -> bool:
	"""Update unit position with proper type handling"""
	var node = get_unit_node_by_id(unit_id)
	if not node:
		return false
	
	# Handle different node types properly
	if node is Node2D:
		(node as Node2D).global_position = position
	elif node is Control:
		(node as Control).global_position = position
	elif node.has_method("set_global_position"):
		node.set_global_position(position)
	else:
		_log_verbose("⚠️ Cannot set position for node type: %s" % node.get_class())
		return false
	
	_log_verbose("📍 Updated position for unit %s to %s" % [unit_id, position])
	return true

# === ID MANAGEMENT (Rename Helper) ===

func rename_unit_id(old_id: String, new_id: String) -> bool:
	"""Rename/reassign unit ID with proper cleanup callback handling"""
	if old_id.is_empty() or new_id.is_empty():
		push_error("❌ Cannot rename with empty IDs")
		return false
	
	if old_id == new_id:
		return true  # No-op
	
	var node = get_unit_node_by_id(old_id)
	if not node:
		push_error("❌ Cannot rename non-existent unit: %s" % old_id)
		return false
	
	# Handle collision based on policy
	if nodes_by_id.has(new_id):
		match overwrite_policy:
			OverwritePolicy.ERROR_AND_REJECT:
				push_error("❌ Target ID already exists: %s" % new_id)
				return false
			OverwritePolicy.WARN_AND_REPLACE:
				push_warning("⚠️ Replacing existing registration for: %s" % new_id)
				_cleanup_existing_registration(new_id)
			OverwritePolicy.SILENT_REPLACE:
				_cleanup_existing_registration(new_id)
	
	# Disconnect old signal and erase old mapping
	_disconnect_cleanup_signal(old_id)
	nodes_by_id.erase(old_id)
	connected_signals.erase(old_id)
	
	# Re-register with NEW id (this fixes the callback closure bug)
	nodes_by_id[new_id] = weakref(node)
	
	# Update metadata with new ID
	node.set_meta("unit_id", new_id)
	
	# Connect new cleanup signal with NEW id
	var cleanup_callable = _create_cleanup_callable(new_id)
	node.tree_exiting.connect(cleanup_callable, Object.CONNECT_ONE_SHOT)
	connected_signals[new_id] = {
		"node": weakref(node),
		"callable": cleanup_callable
	}
	
	_log_verbose("🔄 Renamed unit: %s -> %s" % [old_id, new_id])
	return true

# === CLEANUP SYSTEM (Enhanced) ===

func clear_registry() -> int:
	"""Clear all registered nodes and return count cleared"""
	var count = nodes_by_id.size()
	
	# Clean up all signal connections
	for unit_id in connected_signals.keys():
		_disconnect_cleanup_signal(unit_id)
	
	nodes_by_id.clear()
	connected_signals.clear()
	
	_log_verbose("🧹 Registry cleared (%d references removed)" % count)
	return count

func cleanup_invalid_nodes() -> int:
	"""Clean up dead references and return count cleaned"""
	var initial_count = nodes_by_id.size()
	var invalid_ids: Array[String] = []
	
	for unit_id in nodes_by_id.keys():
		var weak_ref = nodes_by_id[unit_id]
		if weak_ref == null or weak_ref.get_ref() == null:
			invalid_ids.append(unit_id)
	
	for id in invalid_ids:
		_cleanup_dead_reference(id)
	
	var cleaned_count = invalid_ids.size()
	if cleaned_count > 0:
		_log_verbose("🧹 Cleaned up %d dead references (was %d, now %d)" % [
			cleaned_count, initial_count, nodes_by_id.size()
		])
	
	return cleaned_count

# === INTERNAL CLEANUP HELPERS ===

func _cleanup_existing_registration(unit_id: String):
	"""Clean up an existing registration completely"""
	_disconnect_cleanup_signal(unit_id)
	nodes_by_id.erase(unit_id)
	connected_signals.erase(unit_id)

func _cleanup_dead_reference(unit_id: String):
	"""Clean up a dead reference"""
	_disconnect_cleanup_signal(unit_id)
	nodes_by_id.erase(unit_id)
	connected_signals.erase(unit_id)

func _disconnect_cleanup_signal(unit_id: String):
	"""Disconnect cleanup signal for unit if it exists"""
	if connected_signals.has(unit_id):
		var signal_data = connected_signals[unit_id]
		var node_ref = signal_data.get("node")
		var callable = signal_data.get("callable")
		
		if node_ref and callable:
			var node = node_ref.get_ref()
			# Note: One-shot connections may already be disconnected, so check first
			if node and node.tree_exiting.is_connected(callable):
				node.tree_exiting.disconnect(callable)

func _create_cleanup_callable(unit_id: String) -> Callable:
	"""Create cleanup callable for auto-unregister"""
	return func(): _on_node_tree_exiting(unit_id)

func _on_node_tree_exiting(unit_id: String):
	"""Handle node tree_exiting signal"""
	_log_verbose("🔄 Auto-unregistering node on tree_exiting: %s" % unit_id)
	_cleanup_dead_reference(unit_id)

# === INITIALIZATION ===

func _ready():
	"""Initialize registry with auto-cleanup timer"""
	# Set up periodic cleanup timer (longer interval since auto-cleanup handles most cases)
	cleanup_timer = Timer.new()
	cleanup_timer.wait_time = 300.0  # 5 minutes - just a safety net
	cleanup_timer.timeout.connect(_periodic_cleanup)
	cleanup_timer.autostart = true
	add_child(cleanup_timer)
	
	# Connect to EventBus if available
	_connect_eventbus()
	
	print("✅ UnitNodeRegistry initialized with auto-cleanup (safety interval: %.0fs)" % cleanup_timer.wait_time)

func _periodic_cleanup():
	"""Periodic cleanup of dead references (safety net)"""
	var cleaned = cleanup_invalid_nodes()
	if cleaned > 0 and verbose_logging:
		print("🔄 Safety cleanup: removed %d dead references" % cleaned)

func _connect_eventbus():
	"""Connect to EventBus for lifecycle events if available"""
	var event_bus = get_node_or_null("/root/EventBus")
	if not event_bus:
		return
	
	# Connect to scene transition events
	if event_bus.has_signal("scene_transition_started"):
		event_bus.scene_transition_started.connect(_on_scene_transition)
	
	# Connect to battle events for cleanup
	if event_bus.has_signal("battle_ended"):
		event_bus.battle_ended.connect(_on_battle_ended)
	
	_log_verbose("📡 Connected to EventBus for lifecycle events")

func _on_scene_transition():
	"""Handle scene transitions"""
	var cleared = clear_registry()
	print("🔄 Scene transition: cleared %d node registrations" % cleared)

func _on_battle_ended(battle_id: String, summary: Dictionary):
	"""Handle battle end cleanup"""
	_log_verbose("🏁 Battle ended cleanup for: %s" % battle_id)
	# Could add battle-specific cleanup logic here

# === UTILITIES ===

func _log_verbose(message: String):
	"""Log message if verbose logging enabled"""
	if verbose_logging:
		print(message)

# === DEBUG AND VALIDATION ===

func debug_registry():
	"""Enhanced debug output"""
	print("=== UNIT NODE REGISTRY DEBUG ===")
	
	var state = get_registry_state()
	print("References: %d total, %d valid, %d dead (%.1f%% health)" % [
		state.total_references, state.valid_nodes, state.dead_references, state.health_percentage
	])
	print("Signal connections: %d" % state.signal_connections)
	print("Overwrite policy: %s" % OverwritePolicy.keys()[overwrite_policy])
	print("Verbose logging: %s" % verbose_logging)
	
	if state.valid_nodes == 0:
		print("  (No valid nodes registered)")
	else:
		print("  Valid nodes:")
		for unit_id in state.valid_ids:
			var node = get_unit_node_by_id(unit_id)
			if node:
				var type_name = node.get_class()
				var node_unit_id = get_id_from_node(node)
				var id_match = node_unit_id == unit_id
				var position = ""
				if node is Node2D:
					position = " at %s" % (node as Node2D).global_position
				elif node is Control:
					position = " at %s" % (node as Control).global_position
				
				print("    • %s: %s%s%s%s" % [
					unit_id, type_name, 
					" (ID✓)" if id_match else " (ID✗)",
					" [meta: %s]" % node_unit_id if not id_match else "",
					position
				])
	
	print("================================")

func validate_registry() -> Dictionary:
	"""Validate registry integrity"""
	var issues: Array[String] = []
	var state = get_registry_state()
	
	# Check for orphaned signal connections
	for unit_id in connected_signals.keys():
		if not nodes_by_id.has(unit_id):
			issues.append("Orphaned signal connection: %s" % unit_id)
	
	# Check for missing signal connections on valid nodes
	for unit_id in nodes_by_id.keys():
		var node = get_unit_node_by_id(unit_id)
		if node and node.has_signal("tree_exiting") and not connected_signals.has(unit_id):
			issues.append("Missing signal connection: %s" % unit_id)
	
	var validation_result = {
		"valid": issues.size() == 0,
		"issues": issues,
		"registry_state": state
	}
	
	if not validation_result.valid:
		print("🚨 REGISTRY VALIDATION ISSUES:")
		for issue in issues:
			print("  %s" % issue)
	else:
		print("✅ Registry validation passed")
	
	return validation_result
