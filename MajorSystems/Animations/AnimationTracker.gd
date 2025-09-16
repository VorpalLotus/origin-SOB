## === AnimationTracker.gd (Updated with Failsafes and Signals) ===
#extends Node
#class_name AnimationTracker
#
## === Signals ===
#signal animation_removed(unit_id: String, category: String)
#signal all_animations_stopped()
#
## === Tracking ===
#var active_animations: Dictionary = {}  # unit_id -> { category: animation_instance }
#
#func track_animation(instance: Node, unit_node: Node, category: String):
	## Failsafe: Validate inputs
	#if not is_instance_valid(instance) or not is_instance_valid(unit_node):
		#print("⚠️ AnimationTracker: Invalid nodes for tracking")
		#return
		#
	#var unit_id = get_unit_id(unit_node)
	#if unit_id == "":
		#print("⚠️ AnimationTracker: Could not get unit ID")
		#return
	#
	## Stop any existing animation in this category for this unit
	#if active_animations.has(unit_id) and active_animations[unit_id].has(category):
		#var existing_anim = active_animations[unit_id][category]
		#if is_instance_valid(existing_anim):
			#cleanup_animation(existing_anim, unit_id, category)
	#
	## Initialize unit tracking if needed
	#if not active_animations.has(unit_id):
		#active_animations[unit_id] = {}
	#
	## Track the new animation
	#active_animations[unit_id][category] = instance
	#
	## Connect cleanup signals with error handling
	#_connect_cleanup_signals(instance, unit_id, category)
#
#func _connect_cleanup_signals(instance: Node, unit_id: String, category: String):
	## Failsafe: Check if signals exist before connecting
	#if instance.has_signal("tree_exited"):
		#if not instance.tree_exited.is_connected(_on_animation_tree_exited):
			#instance.tree_exited.connect(_on_animation_tree_exited.bind(instance, unit_id, category))
	#
	## Check for custom completion signals
	#if instance.has_signal("animation_completed"):
		#if not instance.animation_completed.is_connected(_on_animation_completed):
			#instance.animation_completed.connect(_on_animation_completed.bind(instance, unit_id, category))
	#elif instance.has_signal("finished"):
		#if not instance.finished.is_connected(_on_animation_completed):
			#instance.finished.connect(_on_animation_completed.bind(instance, unit_id, category))
	#else:
		## Fallback: Use a timer to auto-cleanup
		#var timer = Timer.new()
		#timer.wait_time = 5.0  # Generous cleanup time
		#timer.one_shot = true
		#timer.timeout.connect(_on_animation_timeout.bind(instance, unit_id, category))
		#instance.add_child(timer)
		#timer.start()
#
#func _on_animation_completed(instance: Node, unit_id: String, category: String):
	#cleanup_animation(instance, unit_id, category)
#
#func _on_animation_tree_exited(instance: Node, unit_id: String, category: String):
	## Animation was removed from tree, clean up tracking
	#_remove_from_tracking(unit_id, category)
#
#func _on_animation_timeout(instance: Node, unit_id: String, category: String):
	#print("⚠️ Animation timed out, force cleanup: %s/%s" % [unit_id, category])
	#cleanup_animation(instance, unit_id, category)
#
#func cleanup_animation(instance: Node, unit_id: String = "", category: String = ""):
	## Failsafe: Check instance validity
	#if instance and is_instance_valid(instance):
		## Safely queue for deletion
		#instance.queue_free()
	#
	## Remove from tracking
	#_remove_from_tracking(unit_id, category)
#
#func _remove_from_tracking(unit_id: String, category: String):
	#if unit_id != "" and active_animations.has(unit_id):
		#if category != "" and active_animations[unit_id].has(category):
			#active_animations[unit_id].erase(category)
			#animation_removed.emit(unit_id, category)
			#
			## Clean up empty unit entry
			#if active_animations[unit_id].is_empty():
				#active_animations.erase(unit_id)
#
#func stop_animations_for_unit(unit_node: Node, category: String = ""):
	## Failsafe: Check node validity
	#if not is_instance_valid(unit_node):
		#return
		#
	#var unit_id = get_unit_id(unit_node)
	#if not active_animations.has(unit_id):
		#return
	#
	#if category != "":
		#_stop_category_animation(unit_id, category)
	#else:
		#_stop_all_unit_animations(unit_id)
#
#func _stop_category_animation(unit_id: String, category: String):
	#if active_animations[unit_id].has(category):
		#var anim = active_animations[unit_id][category]
		#if is_instance_valid(anim):
			#if anim.has_method("interrupt"):
				#anim.interrupt()
			#elif anim.has_method("stop"):
				#anim.stop()
			#else:
				#cleanup_animation(anim, unit_id, category)
#
#func _stop_all_unit_animations(unit_id: String):
	#if active_animations.has(unit_id):
		#var categories_to_stop = active_animations[unit_id].keys()
		#for cat in categories_to_stop:
			#var anim = active_animations[unit_id][cat]
			#if is_instance_valid(anim):
				#cleanup_animation(anim, unit_id, cat)
#
#func stop_all_animations():
	#var units_to_stop = active_animations.keys()
	#var total_stopped = 0
	#
	#for unit_id in units_to_stop:
		#var categories_to_stop = active_animations[unit_id].keys()
		#for category in categories_to_stop:
			#var anim = active_animations[unit_id][category]
			#if is_instance_valid(anim):
				#cleanup_animation(anim, unit_id, category)
				#total_stopped += 1
	#
	## Clear any remaining entries
	#active_animations.clear()
	#
	#if total_stopped > 0:
		#print("🛑 Stopped %d animations" % total_stopped)
	#
	## Emit signal
	#all_animations_stopped.emit()
#
#func get_unit_id(unit_node: Node) -> String:
	## Failsafe: Multiple ways to get unit ID
	#if not is_instance_valid(unit_node):
		#return ""
		#
	#if unit_node.has_method("get_unit_id"):
		#return unit_node.get_unit_id()
	#elif unit_node.has("unit_state") and unit_node.unit_state:
		#return str(unit_node.unit_state.unit_id)
	#elif unit_node.has("unit_id"):
		#return str(unit_node.unit_id)
	#else:
		#return unit_node.name
#
#func get_active_animations_for_unit(unit_node: Node) -> Array[String]:
	#"""Get list of active animation categories for a unit"""
	#var unit_id = get_unit_id(unit_node)
	#if active_animations.has(unit_id):
		#return active_animations[unit_id].keys()
	#return []
#
#func is_animation_active(unit_node: Node, category: String = "") -> bool:
	#"""Check if unit has any active animations (or specific category)"""
	#var unit_id = get_unit_id(unit_node)
	#if not active_animations.has(unit_id):
		#return false
	#
	#if category == "":
		#return not active_animations[unit_id].is_empty()
	#else:
		#return active_animations[unit_id].has(category)
#
#func get_total_active_animations() -> int:
	#"""Get total number of active animations across all units"""
	#var total = 0
	#for unit_id in active_animations.keys():
		#total += active_animations[unit_id].size()
	#return total
#
#func debug_active_animations():
	#print("=== ANIMATION TRACKER DEBUG ===")
	#print("🎬 Active animations: %d units, %d total animations" % [active_animations.size(), get_total_active_animations()])
	#
	#if active_animations.is_empty():
		#print("  (No active animations)")
	#else:
		#for unit_id in active_animations.keys():
			#var categories = active_animations[unit_id].keys()
			#var instances_info = []
			#for cat in categories:
				#var anim = active_animations[unit_id][cat]
				#var status = "✅ Valid" if is_instance_valid(anim) else "❌ Invalid"
				#instances_info.append("%s(%s)" % [cat, status])
			#print("  • %s: %s" % [unit_id, ", ".join(instances_info)])
	#print("==============================")
#
#func cleanup_invalid_animations():
	#"""Remove any invalid animation references"""
	#var units_to_clean = []
	#
	#for unit_id in active_animations.keys():
		#var categories_to_clean = []
		#for category in active_animations[unit_id].keys():
			#var anim = active_animations[unit_id][category]
			#if not is_instance_valid(anim):
				#categories_to_clean.append(category)
		#
		## Clean up invalid categories
		#for cat in categories_to_clean:
			#active_animations[unit_id].erase(cat)
			#animation_removed.emit(unit_id, cat)
		#
		## Mark empty units for cleanup
		#if active_animations[unit_id].is_empty():
			#units_to_clean.append(unit_id)
	#
	## Clean up empty units
	#for unit_id in units_to_clean:
		#active_animations.erase(unit_id)
	#
	#if not units_to_clean.is_empty():
		#print("🧹 Cleaned up %d invalid animation references" % units_to_clean.size())
