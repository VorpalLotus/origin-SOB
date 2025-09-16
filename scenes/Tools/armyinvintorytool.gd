#@tool
#extends EditorScript
#
## Generates the Army Equipment Menu scene to match ArmyEquipmentMenu.gd expectations
## and correctly saves ALL children by setting their owner to the root.
##
## Saves to:  res://UI/Menus/ArmyEquipmentMenu.tscn
## Attaches:  res://UI/Menus/ArmyEquipmentMenu.gd (if present)
#
#const SCENE_PATH := "res://UI/Menus/ArmyEquipmentMenu.tscn"
#const SCRIPT_PATH := "res://UI/Menus/ArmyEquipmentMenu.gd"
#const DIR_PATH   := "res://UI/Menus"
#
#func _run():
	#print("🛠️ Generating Army Equipment Menu scene...")
#
	## Ensure directory exists
	#var da := DirAccess.open("res://")
	#if da and not da.dir_exists(DIR_PATH):
		#var err := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR_PATH))
		#if err != OK:
			#push_error("Failed to create directory: %s (err %s)" % [DIR_PATH, err])
#
	#var root := _create_scene()
	#if root == null:
		#push_error("Failed to create scene root.")
		#return
#
	## Attach script if available
	#if ResourceLoader.exists(SCRIPT_PATH):
		#var script := load(SCRIPT_PATH)
		#root.set_script(script)
	#else:
		#print("⚠️ Script not found at %s. You can attach it later." % SCRIPT_PATH)
#
	## IMPORTANT: mark all nodes as owned by the root so they are saved into the .tscn
	#_mark_owned_by_root(root)
#
	## Pack & save
	#var packed := PackedScene.new()
	#var ok := packed.pack(root)
	#if ok != OK:
		#push_error("Failed to pack scene. Error code: %s" % ok)
		#root.queue_free()
		#return
#
	#var save_err := ResourceSaver.save(packed, SCENE_PATH)
	#if save_err == OK:
		#print("✅ Saved: %s" % SCENE_PATH)
	#else:
		#push_error("❌ Failed to save scene. Error code: %s" % save_err)
#
	#root.queue_free()
#
#
#func _mark_owned_by_root(root: Node) -> void:
	## Every node that should be serialized into the scene needs its `owner` set to `root`.
	#root.owner = root
	#_mark_owned_recursive(root, root)
#
#func _mark_owned_recursive(node: Node, owner: Node) -> void:
	#for child in node.get_children():
		#child.owner = owner
		#_mark_owned_recursive(child, owner)
#
#
#func _create_scene() -> Control:
	#var root := Control.new()
	#root.name = "ArmyEquipmentMenu"
	#root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
#
	## ===== Top VBox: Stats + Bulk actions =====
	#var top_vbox := VBoxContainer.new()
	#top_vbox.name = "VBoxContainer"
	#top_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#top_vbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#root.add_child(top_vbox)
#
	## --- StatsContainer
	#var stats := HBoxContainer.new()
	#stats.name = "StatsContainer"
	#stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#stats.custom_minimum_size = Vector2(0, 40)
	#top_vbox.add_child(stats)
#
	#stats.add_child(_make_stat_card("TotalUnitsCard", "Total Units"))
	#stats.add_child(_make_stat_card("EquippedItemsCard", "Equipped Items"))
	#stats.add_child(_make_stat_card("UnequippedUnitsCard", "Unequipped Units"))
	#stats.add_child(_make_stat_card("DivinityCard", "Divinity"))
#
	## --- BulkActionsContainer
	#var bulk := HBoxContainer.new()
	#bulk.name = "BulkActionsContainer"
	#bulk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#bulk.custom_minimum_size = Vector2(0, 40)
	#top_vbox.add_child(bulk)
#
	## Spacer
	#var spacer := Control.new()
	#spacer.custom_minimum_size = Vector2(0, 4)
	#spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	#root.add_child(spacer)
#
	## ===== Split Area: Left (Units) | Right (Inventory) =====
	#var split := HSplitContainer.new()
	#split.name = "HSplitContainer"
	#split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#root.add_child(split)
#
	## Left panel
	#var left_panel := VBoxContainer.new()
	#left_panel.name = "LeftPanel"
	#left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
#
	#var left_scroll := ScrollContainer.new()
	#left_scroll.name = "ScrollContainer"
	#left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#left_panel.add_child(left_scroll)
#
	#var unit_list := VBoxContainer.new()
	#unit_list.name = "UnitList"
	#unit_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#unit_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#left_scroll.add_child(unit_list)
#
	#split.add_child(left_panel)
#
	## Right panel
	#var right_panel := VBoxContainer.new()
	#right_panel.name = "RightPanel"
	#right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
#
	#var inventory_container := VBoxContainer.new()
	#inventory_container.name = "InventoryContainer"
	#inventory_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#inventory_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#right_panel.add_child(inventory_container)
#
	#var right_scroll := ScrollContainer.new()
	#right_scroll.name = "ScrollContainer"
	#right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#inventory_container.add_child(right_scroll)
#
	#var inventory_list := VBoxContainer.new()
	#inventory_list.name = "InventoryList"
	#inventory_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#inventory_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#right_scroll.add_child(inventory_list)
#
	#split.add_child(right_panel)
#
	## Optional: bias left width a bit
	#left_panel.custom_minimum_size = Vector2(520, 0)
#
	## Confirmation Dialog
	#var confirm := AcceptDialog.new()
	#confirm.name = "ConfirmationDialog"
	#confirm.title = "Confirm"
	#confirm.dialog_text = "Are you sure?"
	#root.add_child(confirm)
#
	#return root
#
#
#func _make_stat_card(card_name: String, title: String) -> VBoxContainer:
	#var card := VBoxContainer.new()
	#card.name = card_name
	#card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	#card.custom_minimum_size = Vector2(0, 40)
	#card.add_theme_constant_override("separation", 2)
#
	#var title_label := Label.new()
	#title_label.name = "TitleLabel"
	#title_label.text = title
	#title_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	#title_label.add_theme_font_size_override("font_size", 12)
	#card.add_child(title_label)
#
	#var value_label := Label.new()
	#value_label.name = "ValueLabel"
	#value_label.text = "0"
	#value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	#value_label.add_theme_font_size_override("font_size", 16)
	#card.add_child(value_label)
#
	#return card
