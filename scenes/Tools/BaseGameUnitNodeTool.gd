@tool
extends EditorScript

func _run():
	create_base_game_unit_node_scene()

func create_base_game_unit_node_scene():
	# Create root Node2D
	var unit_node = Node2D.new()
	unit_node.name = "BaseGameUnitNode"
	
	# Attach script
	var script = load("res://path/to/BaseGameUnitNode.gd")
	unit_node.set_script(script)
	
	# Create sprite_body - CHANGED to AnimatedSprite2D
	var sprite_body = AnimatedSprite2D.new()
	sprite_body.name = "sprite_body"
	unit_node.add_child(sprite_body)
	sprite_body.owner = unit_node
	
	# Create name_label
	var name_label = Label.new()
	name_label.name = "name_label"
	name_label.position = Vector2(0, -30)  # Above unit
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unit_node.add_child(name_label)
	name_label.owner = unit_node
	
	# Create health_bar
	var health_bar = ProgressBar.new()
	health_bar.name = "health_bar"
	health_bar.position = Vector2(-25, 35)  # Below unit
	health_bar.size = Vector2(50, 8)
	health_bar.show_percentage = false
	unit_node.add_child(health_bar)
	health_bar.owner = unit_node
	
	# Create shield_bar
	var shield_bar = ProgressBar.new()
	shield_bar.name = "shield_bar"
	shield_bar.position = Vector2(-25, 45)  # Below health bar
	shield_bar.size = Vector2(50, 6)
	shield_bar.show_percentage = false
	shield_bar.visible = false  # Hidden by default
	unit_node.add_child(shield_bar)
	shield_bar.owner = unit_node
	
	# Export the sprite_body, name_label, health_bar, shield_bar to script
	# (This will be handled by the @export vars in the script)
	
	# Save scene
	var packed_scene = PackedScene.new()
	packed_scene.pack(unit_node)
	var save_result = ResourceSaver.save(packed_scene, "res://Scenes/BaseGameUnitNode.tscn")
	
	if save_result == OK:
		print("✅ BaseGameUnitNode scene created successfully with AnimatedSprite2D!")
	else:
		print("❌ Failed to save BaseGameUnitNode scene")
	
	# Clean up
	unit_node.queue_free()
