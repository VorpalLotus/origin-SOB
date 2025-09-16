## res://Tools/GenerateCharacterPreviewPanel.gd
#@tool
#extends EditorScript
#
## Output paths (lowercase ui)
#const DIR_PATH := "res://ui"
#const SCENE_PATH := DIR_PATH + "/CharacterPreviewPanel.tscn"
#const SCRIPT_PATH := DIR_PATH + "/CharacterPreviewPanel.gd"
#
#func _run() -> void:
	#print("🛠️ Generating CharacterPreviewPanel...")
	#_ensure_dir(DIR_PATH)
	#_write_runtime_script()
	#var root := _build_scene()
	#_own_tree(root, root)  # ensure all children are owned by root for saving
#
	#var packed := PackedScene.new()
	#var pack_err := packed.pack(root)
	#if pack_err != OK:
		#push_error("Failed to pack CharacterPreviewPanel: %s" % pack_err)
		#return
#
	#var save_err := ResourceSaver.save(packed, SCENE_PATH)
	#if save_err != OK:
		#push_error("Failed to save scene: %s" % save_err)
		#return
#
	#print("✅ Saved scene: ", SCENE_PATH)
	#root.queue_free()
#
#func _ensure_dir(path: String) -> void:
	#if not DirAccess.dir_exists_absolute(path):
		#var err := DirAccess.make_dir_recursive_absolute(path)
		#if err != OK:
			#push_error("Couldn't create directory: %s (err %d)" % [path, err])
#
#func _write_runtime_script() -> void:
	#var code := """
#extends Control
#class_name CharacterPreviewPanel
#
#@onready var portrait_rect: TextureRect = $"PanelContainer/Margin/Main/Left/Portrait"
#@onready var bloodline_rect: TextureRect = $"PanelContainer/Margin/Main/Left/BloodlineSymbol"
#@onready var name_label: Label = $"PanelContainer/Margin/Main/Right/NameRow/NameLabel"
#@onready var hp_bar: ProgressBar = $"PanelContainer/Margin/Main/Right/Bars/HPRow/HPBar"
#@onready var hp_value_label: Label = $"PanelContainer/Margin/Main/Right/Bars/HPRow/HPValue"
#@onready var shield_bar: ProgressBar = $"PanelContainer/Margin/Main/Right/Bars/ShieldRow/ShieldBar"
#@onready var shield_value_label: Label = $"PanelContainer/Margin/Main/Right/Bars/ShieldRow/ShieldValue"
#@onready var stats_grid: GridContainer = $"PanelContainer/Margin/Main/Right/StatsGrid"
#
#const DEFAULT_STATS := ["Power","Defense","Magic","Intellect","Speed","Luck"]
#
#func _ready() -> void:
	#pause_mode = Node.PAUSE_MODE_PROCESS
	## placeholder visuals so you can see it live
	#set_hp(75, 100)
	#set_shield(10, 30)
	#set_name_text("Unit Name")
	#for i in DEFAULT_STATS.size():
		#set_stat(DEFAULT_STATS[i], 10 + i)
#
#func set_name_text(t: String) -> void:
	#if name_label:
		#name_label.text = t
#
#func set_portrait(tex: Texture2D) -> void:
	#if portrait_rect:
		#portrait_rect.texture = tex
#
#func set_bloodline_symbol(tex: Texture2D) -> void:
	#if bloodline_rect:
		#bloodline_rect.texture = tex
#
#func set_hp(current: int, max_value: int) -> void:
	#if not hp_bar: return
	#hp_bar.max_value = max(1, max_value)
	#hp_bar.value = clamp(current, 0, hp_bar.max_value)
	#if hp_value_label:
		#hp_value_label.text = "%d / %d" % [int(hp_bar.value), int(hp_bar.max_value)]
#
#func set_shield(current: int, max_value: int) -> void:
	#if not shield_bar: return
	#shield_bar.max_value = max(0, max_value)
	#shield_bar.value = clamp(current, 0, shield_bar.max_value)
	#if shield_value_label:
		#shield_value_label.text = "%d / %d" % [int(shield_bar.value), int(shield_bar.max_value)]
#
#func set_stat(name: String, value: int) -> void:
	#if not stats_grid: return
	#for child in stats_grid.get_children():
		#if child is HBoxContainer and child.get_child_count() >= 2:
			#var n := child.get_child(0)
			#if n is Label and n.text == name + ":":
				#var v := child.get_child(1)
				#if v is Label: v.text = str(value)
				#return
	#_add_stat_row(name, value)
#
#func _add_stat_row(name: String, value: int) -> void:
	#if not stats_grid: return
	#var row := HBoxContainer.new()
	#row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#var name_lbl := Label.new()
	#name_lbl.text = name + ":"
	#name_lbl.size_flags_horizontal = Control.SIZE_FILL
	#var val_lbl := Label.new()
	#val_lbl.text = str(value)
	#val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	#val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#row.add_child(name_lbl)
	#row.add_child(val_lbl)
	#stats_grid.add_child(row)
#"""
	#var file := FileAccess.open(SCRIPT_PATH, FileAccess.WRITE)
	#if file:
		#file.store_string(code)
		#file.close()
		#print("✅ Saved runtime script: ", SCRIPT_PATH)
	#else:
		#push_error("Failed to write runtime script: %s" % SCRIPT_PATH)
#
#func _build_scene() -> Control:
	#var root := Control.new()
	#root.name = "CharacterPreviewPanel"
	#root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	#root.custom_minimum_size = Vector2(520, 220)
#
	#var script := load(SCRIPT_PATH)
	#if script:
		#root.set_script(script)
#
	#var panel := PanelContainer.new()
	#panel.name = "PanelContainer"
	#panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#root.add_child(panel)
#
	#var margin := MarginContainer.new()
	#margin.name = "Margin"
	#margin.add_theme_constant_override("margin_left", 12)
	#margin.add_theme_constant_override("margin_right", 12)
	#margin.add_theme_constant_override("margin_top", 12)
	#margin.add_theme_constant_override("margin_bottom", 12)
	#panel.add_child(margin)
#
	#var main := HBoxContainer.new()
	#main.name = "Main"
	#main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#main.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#main.add_theme_constant_override("separation", 12)
	#margin.add_child(main)
#
	#var left := VBoxContainer.new()
	#left.name = "Left"
	#left.custom_minimum_size = Vector2(160, 0)
	#left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#left.add_theme_constant_override("separation", 8)
	#main.add_child(left)
#
	#var portrait := TextureRect.new()
	#portrait.name = "Portrait"
	#portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#portrait.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	#portrait.custom_minimum_size = Vector2(160, 160)
	#portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#portrait.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#left.add_child(portrait)
#
	#var blood := TextureRect.new()
	#blood.name = "BloodlineSymbol"
	#blood.custom_minimum_size = Vector2(48, 48)
	#blood.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	#left.add_child(blood)
#
	#var right := VBoxContainer.new()
	#right.name = "Right"
	#right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#right.add_theme_constant_override("separation", 8)
	#main.add_child(right)
#
	#var name_row := HBoxContainer.new()
	#name_row.name = "NameRow"
	#name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#var name_label := Label.new()
	#name_label.name = "NameLabel"
	#name_label.text = "Unit Name"
	#name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#name_label.add_theme_font_size_override("font_size", 18)
	#name_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	#name_row.add_child(name_label)
	#right.add_child(name_row)
#
	#var bars := VBoxContainer.new()
	#bars.name = "Bars"
	#bars.add_theme_constant_override("separation", 6)
	#right.add_child(bars)
#
	#var hp_row := HBoxContainer.new()
	#hp_row.name = "HPRow"
	#hp_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#var hp_label := Label.new()
	#hp_label.text = "HP"
	#hp_label.custom_minimum_size = Vector2(40, 0)
	#var hp_bar := ProgressBar.new()
	#hp_bar.name = "HPBar"
	#hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#hp_bar.custom_minimum_size = Vector2(0, 18)
	#var hp_val := Label.new()
	#hp_val.name = "HPValue"
	#hp_val.text = "0 / 0"
	#hp_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	#hp_val.custom_minimum_size = Vector2(64, 0)
	#hp_val.size_flags_horizontal = Control.SIZE_FILL
	#hp_row.add_child(hp_label)
	#hp_row.add_child(hp_bar)
	#hp_row.add_child(hp_val)
	#bars.add_child(hp_row)
#
	#var sh_row := HBoxContainer.new()
	#sh_row.name = "ShieldRow"
	#sh_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#var sh_label := Label.new()
	#sh_label.text = "Shield"
	#sh_label.custom_minimum_size = Vector2(40, 0)
	#var sh_bar := ProgressBar.new()
	#sh_bar.name = "ShieldBar"
	#sh_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#sh_bar.custom_minimum_size = Vector2(0, 18)
	#var sh_val := Label.new()
	#sh_val.name = "ShieldValue"
	#sh_val.text = "0 / 0"
	#sh_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	#sh_val.custom_minimum_size = Vector2(64, 0)
	#sh_val.size_flags_horizontal = Control.SIZE_FILL
	#sh_row.add_child(sh_label)
	#sh_row.add_child(sh_bar)
	#sh_row.add_child(sh_val)
	#bars.add_child(sh_row)
#
	#var stats := GridContainer.new()
	#stats.name = "StatsGrid"
	#stats.columns = 1
	#stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#right.add_child(stats)
#
	#return root
#
## --- make sure all children get saved in the PackedScene ---
#func _own_tree(node: Node, owner: Node) -> void:
	#node.set_owner(owner)
	#for child in node.get_children():
		#_own_tree(child, owner)
