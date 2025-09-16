
class_name MenuPositioner
extends Node

func position_menu_at_mouse(menu: Control, background_panel: NinePatchRect) -> void:
	"""DPI-aware, theme-responsive positioning"""
	if not background_panel:
		return
	
	var mouse_pos = menu.get_global_mouse_position()
	var screen_size = menu.get_viewport().get_visible_rect().size
	var menu_size = background_panel.size
	
	# Get UI scale factor for DPI awareness
	var ui_scale = _get_ui_scale_factor()
	var offset = Vector2(10, 10) * ui_scale
	
	var menu_pos = mouse_pos + offset
	
	# Adjust for screen edges with UI scale
	if menu_pos.x + menu_size.x > screen_size.x:
		menu_pos.x = mouse_pos.x - menu_size.x - offset.x
	
	if menu_pos.y + menu_size.y > screen_size.y:
		menu_pos.y = mouse_pos.y - menu_size.y - offset.y
	
	# Ensure menu stays on screen
	menu_pos.x = max(0, min(menu_pos.x, screen_size.x - menu_size.x))
	menu_pos.y = max(0, min(menu_pos.y, screen_size.y - menu_size.y))
	
	menu.global_position = menu_pos

func _get_ui_scale_factor() -> float:
	"""Get UI scale factor for DPI awareness"""
	# Try to get from project settings or theme
	var base_scale = ProjectSettings.get_setting("display/window/size/viewport_width", 1920) / 1920.0
	var content_scale = DisplayServer.screen_get_scale()
	return base_scale * content_scale
