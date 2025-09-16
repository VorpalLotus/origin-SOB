## MultiTargetConfirmPopup.gd - Enhanced version with both keyboard and button support
#extends ConfirmationDialog
#class_name MultiTargetConfirmPopup
#
#signal confirm_pressed(selected: Array[String])
#signal cancel_pressed()
#
#@export var allow_less_than_max: bool = true
#@export var min_required: int = 1
#@export var show_counter: bool = true
#@export var show_buttons: bool = true  # New: Control button visibility
#
#var _selected: Array[String] = []
#var max_targets: int = 10
#var counter_label: Label
#var info_label: Label
#var confirm_button: Button
#var cancel_button: Button
#
#func _ready() -> void:
	#print("MultiTargetConfirmPopup: _ready() called - hybrid mode")
	#
	## Set basic dialog properties
	#title = "Confirm Targets"
	#size = Vector2i(350, 220)  # Slightly taller for buttons
	#
	## Configure default buttons based on show_buttons setting
	#get_ok_button().visible = show_buttons
	#get_cancel_button().visible = show_buttons
	#
	## Connect signals
	#if not canceled.is_connected(_on_canceled):
		#canceled.connect(_on_canceled)
	#if not confirmed.is_connected(_on_confirmed):
		#confirmed.connect(_on_confirmed)
	#
	## Create content
	#_create_dialog_content()
	#print("MultiTargetConfirmPopup: Hybrid popup ready")
#
#func _create_dialog_content() -> void:
	#"""Create dialog content with both keyboard instructions and optional buttons"""
	#print("MultiTargetConfirmPopup: Creating hybrid content")
	#
	## Clear existing content
	#for child in get_children():
		#if child.name == "DialogContent":
			#child.queue_free()
	#
	## Main container
	#var main_vbox = VBoxContainer.new()
	#main_vbox.name = "DialogContent"
	#add_child(main_vbox)
	#
	## Title
	#var title_label = Label.new()
	#title_label.text = "Multi-Target Selection"
	#title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#title_label.add_theme_font_size_override("font_size", 16)
	#main_vbox.add_child(title_label)
	#
	## Add spacing
	#var spacer1 = Control.new()
	#spacer1.custom_minimum_size = Vector2(0, 10)
	#main_vbox.add_child(spacer1)
	#
	## Counter label
	#counter_label = Label.new()
	#counter_label.name = "CounterLabel"
	#counter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#counter_label.text = "0 / 1 selected"
	#counter_label.add_theme_font_size_override("font_size", 14)
	#main_vbox.add_child(counter_label)
	#
	## Selected targets info
	#info_label = Label.new()
	#info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#info_label.text = "Click targets to select/deselect"
	#info_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	#main_vbox.add_child(info_label)
	#
	## Spacer
	#var spacer2 = Control.new()
	#spacer2.custom_minimum_size = Vector2(0, 15)
	#main_vbox.add_child(spacer2)
	#
	## Keyboard instructions
	#var instructions_container = VBoxContainer.new()
	#main_vbox.add_child(instructions_container)
	#
	#var enter_instruction = Label.new()
	#enter_instruction.name = "EnterInstruction"
	#enter_instruction.text = "⏎ PRESS ENTER TO CONFIRM"
	#enter_instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#enter_instruction.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
	#enter_instruction.add_theme_font_size_override("font_size", 14)
	#instructions_container.add_child(enter_instruction)
	#
	#var cancel_instruction = Label.new()
	#cancel_instruction.text = "ESC to cancel"
	#cancel_instruction.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#cancel_instruction.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	#cancel_instruction.add_theme_font_size_override("font_size", 11)
	#instructions_container.add_child(cancel_instruction)
	#
	## Optional custom buttons (in addition to default OK/Cancel)
	#if show_buttons:
		#var spacer3 = Control.new()
		#spacer3.custom_minimum_size = Vector2(0, 10)
		#main_vbox.add_child(spacer3)
		#
		#var button_container = HBoxContainer.new()
		#button_container.alignment = BoxContainer.ALIGNMENT_CENTER
		#main_vbox.add_child(button_container)
		#
		## Confirm button
		#confirm_button = Button.new()
		#confirm_button.text = "Confirm Selection"
		#confirm_button.name = "ConfirmButton"
		#confirm_button.pressed.connect(_on_confirm_button_pressed)
		#button_container.add_child(confirm_button)
		#
		## Add some spacing between buttons
		#var button_spacer = Control.new()
		#button_spacer.custom_minimum_size = Vector2(10, 0)
		#button_container.add_child(button_spacer)
		#
		## Cancel button
		#cancel_button = Button.new()
		#cancel_button.text = "Cancel"
		#cancel_button.name = "CancelButton"
		#cancel_button.pressed.connect(_on_cancel_button_pressed)
		#button_container.add_child(cancel_button)
	#
	#print("MultiTargetConfirmPopup: Hybrid content created")
#
#func show_for_selection(selected: Array[String], max_targets_param: int, show_counter_param: bool = true, show_buttons_param: bool = true) -> void:
	#print("MultiTargetConfirmPopup: show_for_selection - targets: %d, max: %d, buttons: %s" % [selected.size(), max_targets_param, show_buttons_param])
	#
	#_selected = selected.duplicate()
	#max_targets = max(1, max_targets_param)
	#show_counter = show_counter_param
	#show_buttons = show_buttons_param
	#
	## Update button visibility
	#get_ok_button().visible = show_buttons
	#get_cancel_button().visible = show_buttons
	#if confirm_button:
		#confirm_button.visible = show_buttons
	#if cancel_button:
		#cancel_button.visible = show_buttons
	#
	## Update display
	#update_display()
	#
	## Show dialog
	#var dialog_height = 180 if not show_buttons else 220
	#popup_centered(Vector2i(350, dialog_height))
	#print("MultiTargetConfirmPopup: Hybrid popup shown - visible: %s" % visible)
#
#func update_display() -> void:
	#"""Update display elements with dynamic button states"""
	#if counter_label and show_counter:
		#counter_label.text = "%d / %d selected" % [_selected.size(), max_targets]
		#counter_label.visible = true
	#elif counter_label:
		#counter_label.visible = false
	#
	#if info_label:
		#if _selected.size() == 0:
			#info_label.text = "Click targets to select/deselect"
		#else:
			#var selected_names = []
			#for target in _selected:
				#selected_names.append(target.split("_")[0])
			#info_label.text = "Selected: %s" % ", ".join(selected_names)
	#
	#var can_confirm = _selected.size() >= min_required
	#
	## Update Enter instruction
	#var enter_instruction = get_node_or_null("DialogContent/VBoxContainer/EnterInstruction")
	#if enter_instruction:
		#if can_confirm:
			#enter_instruction.text = "⏎ PRESS ENTER TO CONFIRM"
			#enter_instruction.add_theme_color_override("font_color", Color(0.2, 1.0, 0.2))
			#enter_instruction.visible = true
		#else:
			#enter_instruction.text = "Select %d more target(s)" % (min_required - _selected.size())
			#enter_instruction.add_theme_color_override("font_color", Color(0.8, 0.8, 0.2))
			#enter_instruction.visible = true
	#
	## Update button states
	#if confirm_button:
		#confirm_button.disabled = not can_confirm
		#if can_confirm:
			#confirm_button.text = "Confirm Selection"
		#else:
			#confirm_button.text = "Need %d more" % (min_required - _selected.size())
	#
	## Update default OK button as well
	#get_ok_button().disabled = not can_confirm
#
#func update_selection(selected: Array[String]) -> void:
	#"""Update selection from external source with max limit enforcement"""
	#print("MultiTargetConfirmPopup: update_selection - %d targets" % selected.size())
	#
	## Enforce max_targets limit
	#if selected.size() > max_targets:
		#_selected = selected.slice(0, max_targets)
		#print("Warning: Selection truncated to max %d targets" % max_targets)
	#else:
		#_selected = selected.duplicate()
	#
	#update_display()
#func try_confirm() -> bool:
	#"""Attempt to confirm selection - returns true if successful"""
	#print("MultiTargetConfirmPopup: try_confirm called - selected: %d, min: %d" % [_selected.size(), min_required])
	#
	#if _selected.size() >= min_required:
		#print("MultiTargetConfirmPopup: Confirming selection: %s" % _selected)
		#confirm_pressed.emit(_selected)
		#hide()
		#return true
	#else:
		#print("MultiTargetConfirmPopup: Cannot confirm - need at least %d targets" % min_required)
		## Flash feedback for insufficient targets
		#_flash_insufficient_targets_feedback()
		#return false
#
#func try_cancel() -> void:
	#"""Cancel the selection"""
	#print("MultiTargetConfirmPopup: try_cancel called")
	#cancel_pressed.emit()
	#hide()
#
## Button signal handlers
#func _on_confirm_button_pressed() -> void:
	#"""Custom confirm button pressed"""
	#try_confirm()
#
#func _on_cancel_button_pressed() -> void:
	#"""Custom cancel button pressed"""
	#try_cancel()
#
## Default dialog button handlers (Godot's built-in OK/Cancel)
#func _on_confirmed() -> void:
	#"""Default OK button pressed"""
	#try_confirm()
#
#func _on_canceled() -> void:
	#"""Default Cancel button or X button pressed"""
	#try_cancel()
#
#func _flash_insufficient_targets_feedback() -> void:
	#"""Provide visual feedback when not enough targets are selected"""
	#if counter_label:
		#var original_color = counter_label.get_theme_color("font_color")
		#counter_label.add_theme_color_override("font_color", Color.RED)
		#await get_tree().create_timer(0.3).timeout
		#counter_label.add_theme_color_override("font_color", original_color)
	#
	## Also flash the confirm button if visible
	#if confirm_button and confirm_button.visible:
		#var original_text = confirm_button.text
		#confirm_button.text = "Need more targets!"
		#confirm_button.modulate = Color.RED
		#await get_tree().create_timer(0.5).timeout
		#confirm_button.text = original_text
		#confirm_button.modulate = Color.WHITE
#
## Legacy compatibility methods
#func ensure_counter_label() -> void:
	#update_display()
#
#func set_counter_visibility(visible_param: bool) -> void:
	#show_counter = visible_param
	#update_display()
#
#func debug_state() -> void:
	#print("=== Hybrid MultiTargetConfirmPopup Debug ===")
	#print("  - Visible: %s" % visible)
	#print("  - Size: %s" % size)
	#print("  - Selected: %d targets" % _selected.size())
	#print("  - Min required: %d" % min_required)
	#print("  - Can confirm: %s" % (_selected.size() >= min_required))
	#print("  - Show buttons: %s" % show_buttons)
	#print("  - Confirm button disabled: %s" % (confirm_button.disabled if confirm_button else "N/A"))
	#print("==========================================")
