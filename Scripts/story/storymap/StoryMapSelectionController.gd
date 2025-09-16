extends Node2D

func _ready():
	for placeholder in get_tree().get_nodes_in_group("story_map_placeholder"):
		# Always update placeholder state first
		placeholder.update_visibility()
		# Connect only once (avoid duplicate connections)
		if not placeholder.placeholder_selected.is_connected(_on_placeholder_selected):
			placeholder.placeholder_selected.connect(_on_placeholder_selected)

func _on_placeholder_selected(type: String, id: String):
	match type:
		"unit":
			EventBus.story_map_unit_selected.emit(id)
		"merchant":
			EventBus.story_map_merchant_selected.emit(id)
		"messenger":
			EventBus.story_map_messenger_selected.emit(id)
