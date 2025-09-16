# ============================================================================
# MERCHANT SHOP MENU UI - Integrated with ArmyInventory & MerchantSystem
# ============================================================================
extends Control
class_name MerchantShopMenu

@export_group("UI Panels")
@export var shop_panel: Panel
@export var header_container: HBoxContainer
@export var content_container: VBoxContainer
@export var footer_container: HBoxContainer

@export_group("Header UI")
@export var merchant_name_label: Label
@export var tier_name_label: Label
@export var currency_label: Label
@export var mode_toggle_button: Button
@export var close_button: Button

@export_group("Content UI")
@export var item_grid_container: GridContainer
@export var selected_item_panel: Panel
@export var selected_item_info: RichTextLabel

@export_group("Footer UI")
@export var action_button: Button
@export var price_label: Label

@export_group("Item Display")
@export var item_button_scene: PackedScene  # Scene for individual item buttons
@export var items_per_row: int = 4

# ============================================================================
# SHOP STATE
# ============================================================================
var current_inventory_tier: MerchantInventoryTier
var merchant_id: String = ""
var selected_item: Resource = null
var item_buttons: Array[Button] = []
var shop_mode: String = "buy"  # "buy" or "sell"
var pricing_system: MerchantSystem = null

# Signals - Expected by MerchantSystem
signal item_purchase_requested(item: Resource, merchant_id: String)
signal item_sell_requested(item: Resource, merchant_id: String)
signal shop_mode_changed(mode: String)
signal shop_closed()

# ============================================================================
# ARMY INVENTORY ACCESS
# ============================================================================
func _get_army_inventory() -> ArmyInventory:
	"""Get ArmyInventory autoload safely"""
	return ArmyInventory

# ============================================================================
# SETUP
# ============================================================================
func _ready():
	_setup_ui()
	_connect_signals()

func _setup_ui():
	"""Initialize UI elements"""
	if not item_grid_container:
		push_error("MerchantShopMenu: item_grid_container not assigned!")
		return
	
	# Set grid columns
	item_grid_container.columns = items_per_row
	
	# Setup UI elements
	if action_button:
		action_button.disabled = true
		action_button.text = "Select an item"
	
	if mode_toggle_button:
		mode_toggle_button.text = "Switch to Sell Mode"
	
	if selected_item_info:
		selected_item_info.text = "Select an item to view details"
	
	_update_currency_display()

func _connect_signals():
	"""Connect UI signals"""
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
	
	if action_button:
		action_button.pressed.connect(_on_action_pressed)
	
	if mode_toggle_button:
		mode_toggle_button.pressed.connect(_on_mode_toggle_pressed)

# ============================================================================
# SHOP INITIALIZATION - Called by MerchantSystem
# ============================================================================
func set_inventory(tier: MerchantInventoryTier, p_merchant_id: String = ""):
	"""Initialize shop with inventory tier"""
	if not tier or not tier.is_valid():
		push_error("MerchantShopMenu: Invalid inventory tier provided")
		return
	
	current_inventory_tier = tier
	merchant_id = p_merchant_id
	
	_populate_shop_header()
	_populate_item_display()
	_update_currency_display()

func set_pricing_system(system: MerchantSystem):
	"""Set pricing system reference"""
	pricing_system = system

func update_currency_display(amount: int):
	"""Update currency display - Called by MerchantSystem"""
	if currency_label:
		currency_label.text = "Divinity: %d" % amount

func refresh_inventory_display():
	"""Refresh item display - Called by MerchantSystem"""
	_populate_item_display()
	_clear_selection()

# ============================================================================
# SHOP HEADER
# ============================================================================
func _populate_shop_header():
	"""Setup shop header with merchant/tier info"""
	if merchant_name_label:
		if merchant_id != "":
			merchant_name_label.text = "Merchant: " + merchant_id
		else:
			merchant_name_label.text = "Shop"
	
	if tier_name_label and current_inventory_tier:
		tier_name_label.text = current_inventory_tier.tier_name
	
	_update_currency_display()

func _update_currency_display():
	"""Update currency display from ArmyInventory"""
	var army_inv = _get_army_inventory()
	if army_inv and currency_label:
		currency_label.text = "Divinity: %d" % army_inv.get_Divinity()

# ============================================================================
# SHOP MODE MANAGEMENT
# ============================================================================
func _on_mode_toggle_pressed():
	"""Toggle between buy and sell modes"""
	if shop_mode == "buy":
		shop_mode = "sell"
		mode_toggle_button.text = "Switch to Buy Mode"
	else:
		shop_mode = "buy"
		mode_toggle_button.text = "Switch to Sell Mode"
	
	_populate_item_display()
	_clear_selection()
	shop_mode_changed.emit(shop_mode)
	
	print("🏪 Shop mode changed to: %s" % shop_mode)

# ============================================================================
# ITEM DISPLAY
# ============================================================================
func _populate_item_display():
	"""Populate the item display based on current mode"""
	_clear_item_grid()
	
	var items_to_display: Array = []
	
	if shop_mode == "buy":
		items_to_display = _get_merchant_items()
	else:  # sell mode
		items_to_display = _get_player_sellable_items()
	
	for item_data in items_to_display:
		if not item_data:
			continue
		
		var item_button = _create_item_button(item_data)
		if item_button:
			item_grid_container.add_child(item_button)
			item_buttons.append(item_button)

func _get_merchant_items() -> Array:
	"""Get items from merchant inventory"""
	if not current_inventory_tier:
		return []
	
	var items: Array = []
	var all_items = current_inventory_tier.get_all_items()
	
	for item in all_items:
		if item:
			items.append({
				"item": item,
				"source": "merchant",
				"price": _get_item_price(item, true)  # buy price
			})
	
	return items

func _get_player_sellable_items() -> Array:
	"""Get sellable items from player inventory"""
	var army_inv = _get_army_inventory()
	if not army_inv:
		return []
	
	var items: Array = []
	
	# Add blood items
	var blood_items = army_inv.get_all_blood_items()
	for item in blood_items:
		items.append({
			"item": item,
			"source": "player",
			"price": _get_item_price(item, false)  # sell price
		})
	
	# Add accessories
	var accessories = army_inv.get_all_accessories()
	for item in accessories:
		items.append({
			"item": item,
			"source": "player", 
			"price": _get_item_price(item, false)  # sell price
		})
	
	# Add ability books (from stacks)
	var books = army_inv.get_all_ability_books()
	for book_data in books:
		var book = book_data.book
		var quantity = book_data.quantity
		items.append({
			"item": book,
			"source": "player",
			"price": _get_item_price(book, false),  # sell price
			"quantity": quantity
		})
	
	return items

func _get_item_price(item: Resource, is_buying: bool) -> int:
	"""Get item price using pricing system"""
	if pricing_system:
		return pricing_system.get_item_display_price(item, is_buying)
	else:
		# Fallback price calculation
		var base_value = 100
		if "base_value" in item:
			base_value = item.base_value
		return base_value if is_buying else int(base_value * 0.6)

func _clear_item_grid():
	"""Clear all item buttons"""
	for button in item_buttons:
		if is_instance_valid(button):
			button.queue_free()
	item_buttons.clear()
	
	# Clear any remaining children
	for child in item_grid_container.get_children():
		child.queue_free()

func _create_item_button(item_data: Dictionary) -> Button:
	"""Create a button for an item"""
	var button: Button
	var item = item_data.get("item")
	var price = item_data.get("price", 0)
	var quantity = item_data.get("quantity", 1)
	
	# Use scene if provided, otherwise create programmatically
	if item_button_scene:
		var instance = item_button_scene.instantiate()
		if instance is Button:
			button = instance as Button
		else:
			push_error("item_button_scene must be a Button scene")
			return null
	else:
		button = Button.new()
		button.custom_minimum_size = Vector2(140, 100)
	
	# Configure button
	_configure_item_button(button, item, price, quantity)
	
	# Connect selection signal
	button.pressed.connect(_on_item_selected.bind(item_data))
	
	return button

func _configure_item_button(button: Button, item: Resource, price: int, quantity: int = 1):
	"""Configure item button display"""
	var item_name = _get_item_property(item, "name", "Unknown Item")
	var rarity_enum: Rarity.Type = _get_item_property(item, "rarity", Rarity.Type.COMMON)
	
	# Set button text with price
	var button_text = item_name
	if quantity > 1:
		button_text += " (x%d)" % quantity
	button_text += "\n%d Divinity" % price
	
	button.text = button_text
	
	# Add rarity styling
	_apply_rarity_styling(button, rarity_enum)
	
	# Set tooltip
	var tooltip = _generate_item_tooltip(item, price)
	button.tooltip_text = tooltip

func _apply_rarity_styling(button: Button, rarity: Rarity.Type):
	"""Apply rarity color styling to button"""
	var color = Rarity.get_color(rarity)
	button.modulate = color

func _generate_item_tooltip(item: Resource, price: int) -> String:
	"""Generate tooltip text for item"""
	var tooltip = []
	
	var name = _get_item_property(item, "name", "Unknown")
	var description = _get_item_property(item, "description", "")
	var rarity_enum: Rarity.Type = _get_item_property(item, "rarity", Rarity.Type.COMMON)
	
	tooltip.append(name)
	tooltip.append("Price: %d Divinity" % price)
	tooltip.append("Rarity: " + Rarity.rarity_to_string(rarity_enum).capitalize())
	
	if description != "":
		tooltip.append("")
		tooltip.append(description)
	
	# Add item-specific info
	if item is BloodItem:
		_add_blood_item_tooltip_info(tooltip, item as BloodItem)
	elif item is AbilityBook:
		_add_ability_book_tooltip_info(tooltip, item as AbilityBook)
	elif item is ItemData:
		_add_item_data_tooltip_info(tooltip, item as ItemData)
	
	return "\n".join(tooltip)

func _add_item_data_tooltip_info(tooltip: Array, item: ItemData):
	"""Add ItemData specific tooltip info"""
	var bonuses = item.get_all_stat_bonuses()
	if not bonuses.is_empty():
		tooltip.append("")
		tooltip.append("Stat Bonuses:")
		for stat_enum in bonuses:
			var bonus = bonuses[stat_enum]
			if bonus != 0:
				var stat_name = StatKeys.key_to_display_name(stat_enum)
				tooltip.append("  %s: +%s" % [stat_name, str(bonus)])

func _add_blood_item_tooltip_info(tooltip: Array, item: BloodItem):
	"""Add BloodItem specific tooltip info"""
	var bonuses = item.get_all_stat_bonuses()
	var has_bonuses = false

	for stat_enum in bonuses:
		var bonus = bonuses[stat_enum]
		if bonus != 0:
			if not has_bonuses:
				tooltip.append("")
				tooltip.append("Stat Bonuses:")
				has_bonuses = true
			var stat_name = StatKeys.key_to_display_name(stat_enum)
			tooltip.append("  %s: +%s" % [stat_name, str(bonus)])

	if not item.granted_abilities.is_empty():
		tooltip.append("")
		tooltip.append("Granted Abilities:")
		for ability in item.granted_abilities:
			tooltip.append("  " + ability)

func _add_ability_book_tooltip_info(tooltip: Array, book: AbilityBook):
	"""Add AbilityBook specific tooltip info"""
	if book.ability_id != "":
		tooltip.append("")
		tooltip.append("Teaches: " + book.ability_id)

# ============================================================================
# ITEM SELECTION
# ============================================================================
func _on_item_selected(item_data: Dictionary):
	"""Handle item selection"""
	selected_item = item_data.get("item")
	var price = item_data.get("price", 0)
	var quantity = item_data.get("quantity", 1)
	
	_update_selection_display(item_data)
	_update_action_button(price)

func _update_selection_display(item_data: Dictionary):
	"""Update selected item info display"""
	if not selected_item_info or not selected_item:
		return
	
	var item = item_data.get("item")
	var price = item_data.get("price", 0)
	var quantity = item_data.get("quantity", 1)
	
	var info = []
	var name = _get_item_property(item, "name", "Unknown Item")
	var description = _get_item_property(item, "description", "")
	
	info.append("[b]%s[/b]" % name)
	
	if quantity > 1:
		info.append("[color=cyan]Quantity: %d[/color]" % quantity)
	
	info.append("[color=yellow]Price: %d Divinity[/color]" % price)
	
	if description != "":
		info.append("")
		info.append(description)
	
	# Add detailed info based on item type
	if item is BloodItem:
		_add_blood_item_info_display(info, item as BloodItem)
	elif item is AbilityBook:
		_add_ability_book_info_display(info, item as AbilityBook)
	elif item is ItemData:
		_add_item_data_info_display(info, item as ItemData)
	
	selected_item_info.text = "\n".join(info)

func _add_blood_item_info_display(info: Array, item: BloodItem):
	"""Add detailed BloodItem info to selection display"""
	var bonuses = item.get_all_stat_bonuses()
	var has_bonuses = false

	for stat_enum in bonuses:
		var bonus = bonuses[stat_enum]
		if bonus != 0:
			if not has_bonuses:
				info.append("")
				info.append("[b]Stat Bonuses:[/b]")
				has_bonuses = true
			var stat_name = StatKeys.key_to_display_name(stat_enum)
			info.append("• %s: [color=green]+%s[/color]" % [stat_name, str(bonus)])

	if not item.granted_abilities.is_empty():
		info.append("")
		info.append("[b]Granted Abilities:[/b]")
		for ability in item.granted_abilities:
			info.append("• " + ability)

func _add_ability_book_info_display(info: Array, book: AbilityBook):
	"""Add detailed AbilityBook info to selection display"""
	if book.ability_id != "":
		info.append("")
		info.append("[b]Teaches Ability:[/b] " + book.ability_id)

func _add_item_data_info_display(info: Array, item: ItemData):
	"""Add detailed ItemData info to selection display"""
	var bonuses = item.get_all_stat_bonuses()
	if not bonuses.is_empty():
		info.append("")
		info.append("[b]Stat Bonuses:[/b]")
		for stat_enum in bonuses:
			var bonus = bonuses[stat_enum]
			if bonus != 0:
				var stat_name = StatKeys.key_to_display_name(stat_enum)
				info.append("• %s: [color=green]+%s[/color]" % [stat_name, str(bonus)])

func _update_action_button(price: int):
	"""Update action button based on mode and selection"""
	if not action_button:
		return
	
	action_button.disabled = false
	
	if shop_mode == "buy":
		action_button.text = "Buy for %d Divinity" % price
		
		# Check if player can afford
		var army_inv = _get_army_inventory()
		if army_inv and not army_inv.has_Divinity(price):
			action_button.disabled = true
			action_button.text = "Not enough Divinity"
	else:
		action_button.text = "Sell for %d Divinity" % price
	
	if price_label:
		price_label.text = "%d Divinity" % price

func _clear_selection():
	"""Clear current selection"""
	selected_item = null
	
	if action_button:
		action_button.disabled = true
		action_button.text = "Select an item"
	
	if selected_item_info:
		selected_item_info.text = "Select an item to view details"
	
	if price_label:
		price_label.text = ""

# ============================================================================
# ACTIONS
# ============================================================================
func _on_action_pressed():
	"""Handle action button press (buy/sell)"""
	if not selected_item:
		return
	
	if shop_mode == "buy":
		_request_purchase()
	else:
		_request_sale()

func _request_purchase():
	"""Request item purchase"""
	print("🛒 Requesting purchase: %s" % _get_item_property(selected_item, "name", "Unknown"))
	item_purchase_requested.emit(selected_item, merchant_id)

func _request_sale():
	"""Request item sale"""
	print("💰 Requesting sale: %s" % _get_item_property(selected_item, "name", "Unknown"))
	item_sell_requested.emit(selected_item, merchant_id)

# ============================================================================
# UI MANAGEMENT
# ============================================================================
func _on_close_pressed():
	"""Handle close button press"""
	_close_shop()

func _close_shop():
	"""Close the shop"""
	# Tell UnifiedUIManager to close current menu
	EventBus.close_all_menus.emit()
	
	# Emit shop-specific signal for MerchantSystem
	shop_closed.emit()
	
	# Don't queue_free() here - let UnifiedUIManager handle visibility
	# queue_free()

# ============================================================================
# UTILITY METHODS
# ============================================================================
func _get_item_property(item: Resource, property: String, default_value = null):
	"""Safely get property from item resource"""
	if not item:
		return default_value
	
	# Check if property exists and get it
	if property in item:
		return item.get(property)
	else:
		return default_value

# ============================================================================
# DEBUG
# ============================================================================
func debug_shop_info():
	"""Debug current shop state"""
	print("=== MERCHANT SHOP DEBUG ===")
	print("Merchant ID: %s" % merchant_id)
	print("Shop Mode: %s" % shop_mode)
	print("Tier: %s" % (current_inventory_tier.tier_name if current_inventory_tier else "None"))
	print("Items displayed: %d" % item_buttons.size())
	print("Selected item: %s" % (_get_item_property(selected_item, "name", "None") if selected_item else "None"))
	print("Pricing system: %s" % ("Available" if pricing_system else "None"))
	
	var army_inv = _get_army_inventory()
	print("Army Inventory: %s" % ("Available" if army_inv else "None"))
	if army_inv:
		print("Player Divinity: %d" % army_inv.get_Divinity())
	print("============================")
