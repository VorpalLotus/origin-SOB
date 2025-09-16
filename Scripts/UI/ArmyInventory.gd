# ============================================================================
# ARMY INVENTORY SYSTEM - Mixed Storage (Stacking + Individual Items)
# ============================================================================
extends Node
# Autoload: ArmyInventory

# ============================================================================
# STACK CLASS - Only for consumables (ability books)
# ============================================================================
class AbilityBookStack:
	var book: AbilityBook
	var quantity: int
	
	func _init(book_ref: AbilityBook, qty: int = 1):
		book = book_ref
		quantity = qty
	
	func add(amount: int) -> int:
		"""Add to stack, returns amount actually added"""
		var space_left = MAX_STACK_SIZE - quantity
		var can_add = min(amount, space_left)
		quantity += can_add
		return can_add
	
	func remove(amount: int) -> int:
		"""Remove from stack, returns amount actually removed"""
		var can_remove = min(amount, quantity)
		quantity -= can_remove
		return can_remove
	
	func is_empty() -> bool:
		return quantity <= 0

# ============================================================================
# INVENTORY STORAGE - Mixed approach
# ============================================================================
var ability_books: Dictionary = {}     # item_id -> AbilityBookStack (STACKING)
var blood_items: Array[BloodItem] = [] # Individual equipment items (NO STACKING)
var accessories: Array[ItemData] = []  # Individual equipment items (NO STACKING)
var Divinity: int = 0

# Sanity caps
const MAX_STACK_SIZE: int = 999999      # For consumable stacks only
const MAX_DIVINITY: int = 999999999     # Total currency
const MAX_EQUIPMENT_ITEMS: int = 10000  # Total individual equipment pieces

# ============================================================================
# NODE INITIALIZATION
# ============================================================================
func _ready():
	"""Initialize the autoloaded inventory system"""
	print("💾 ArmyInventory: Autoload initialized")
	# Set default starting values if needed
	if Divinity == 0:
		Divinity = 1000  # Starting currency
		print("💰 ArmyInventory: Set starting Divinity to %d" % Divinity)

# ============================================================================
# ABILITY BOOK MANAGEMENT
# ============================================================================
func add_ability_book(book: AbilityBook, quantity: int = 1) -> bool:
	"""Add ability books to inventory"""
	if not book or not book.is_valid() or quantity <= 0:
		print("❌ ArmyInventory: Invalid book or quantity")
		return false
	
	var item_id = book.item_id
	
	if ability_books.has(item_id):
		# Book already exists, add to stack
		var existing_stack = ability_books[item_id] as AbilityBookStack
		var added = existing_stack.add(quantity)
		if added < quantity:
			print("⚠️ ArmyInventory: %s stack hit limit, added %d/%d" % [book.name, added, quantity])
		print("📚 ArmyInventory: Added %d %s (now have %d)" % [added, book.name, existing_stack.quantity])
		return added == quantity
	else:
		# New book - validate initial quantity
		var capped_quantity = min(quantity, MAX_STACK_SIZE)
		var new_stack = AbilityBookStack.new(book, capped_quantity)
		ability_books[item_id] = new_stack
		if capped_quantity < quantity:
			print("⚠️ ArmyInventory: %s initial stack capped at %d/%d" % [book.name, capped_quantity, quantity])
		print("📚 ArmyInventory: Added %d %s (new book)" % [capped_quantity, book.name])
		return capped_quantity == quantity

func remove_ability_book(item_id: String, quantity: int = 1) -> bool:
	"""Remove ability books from inventory"""
	if not ability_books.has(item_id) or quantity <= 0:
		return false
	
	var book_stack = ability_books[item_id] as AbilityBookStack
	var removed = book_stack.remove(quantity)
	
	if removed > 0:
		if book_stack.is_empty():
			ability_books.erase(item_id)
			print("📚 ArmyInventory: Removed all %s" % book_stack.book.name)
		else:
			print("📚 ArmyInventory: Removed %d %s (%d remaining)" % [removed, book_stack.book.name, book_stack.quantity])
		return removed == quantity
	
	return false

func get_ability_book(item_id: String) -> AbilityBook:
	"""Get ability book by ID"""
	if not ability_books.has(item_id):
		return null
	var stack = ability_books[item_id] as AbilityBookStack
	return stack.book

func has_ability_book(item_id: String, quantity: int = 1) -> bool:
	"""Check if inventory has ability book"""
	if not ability_books.has(item_id):
		return false
	var stack = ability_books[item_id] as AbilityBookStack
	return stack.quantity >= quantity

func get_ability_book_quantity(item_id: String) -> int:
	"""Get quantity of ability book"""
	if not ability_books.has(item_id):
		return 0
	var stack = ability_books[item_id] as AbilityBookStack
	return stack.quantity

func get_books_for_ability(ability_id: String) -> Array[Dictionary]:
	"""Get all books that teach a specific ability"""
	var books: Array[Dictionary] = []
	
	for item_id in ability_books.keys():
		var book_stack = ability_books[item_id] as AbilityBookStack
		if book_stack.book.ability_id == ability_id:
			books.append({
				"item_id": item_id,
				"book": book_stack.book,
				"quantity": book_stack.quantity
			})
	
	return books

# ============================================================================
# BLOOD ITEM MANAGEMENT - Individual items, no stacking
# ============================================================================
func add_blood_item(item: BloodItem) -> bool:
	"""Add blood item to inventory as individual item"""
	if not item or not item.is_valid():
		print("❌ ArmyInventory: Invalid blood item")
		return false
	
	if (blood_items.size() + accessories.size()) >= MAX_EQUIPMENT_ITEMS:
		print("❌ ArmyInventory: Equipment inventory full")
		return false
	
	blood_items.append(item)
	print("🩸 ArmyInventory: Added %s" % item.name)
	return true

func remove_blood_item(item: BloodItem) -> bool:
	"""Remove specific blood item from inventory"""
	var index = blood_items.find(item)
	if index != -1:
		blood_items.remove_at(index)
		print("🩸 ArmyInventory: Removed %s" % item.name)
		return true
	return false

func remove_blood_item_by_id(item_id: String) -> bool:
	"""Remove first blood item with matching ID"""
	for i in range(blood_items.size()):
		if blood_items[i].item_id == item_id:
			var item = blood_items[i]
			blood_items.remove_at(i)
			print("🩸 ArmyInventory: Removed %s" % item.name)
			return true
	return false

func find_blood_item_by_id(item_id: String) -> BloodItem:
	"""Find first blood item by ID"""
	for item in blood_items:
		if item.item_id == item_id:
			return item
	return null

func has_blood_item_by_id(item_id: String) -> bool:
	"""Check if inventory has blood item by ID"""
	return find_blood_item_by_id(item_id) != null

func get_blood_items_by_id(item_id: String) -> Array[BloodItem]:
	"""Get all blood items with matching ID"""
	var matching_items: Array[BloodItem] = []
	for item in blood_items:
		if item.item_id == item_id:
			matching_items.append(item)
	return matching_items

func get_all_blood_items() -> Array[BloodItem]:
	"""Get all blood items"""
	return blood_items.duplicate()

# ============================================================================
# ACCESSORY MANAGEMENT - Individual items, no stacking
# ============================================================================
func add_accessory(item: ItemData) -> bool:
	"""Add accessory to inventory as individual item"""
	if not item or not item.is_valid():
		print("❌ ArmyInventory: Invalid accessory")
		return false
	
	if (blood_items.size() + accessories.size()) >= MAX_EQUIPMENT_ITEMS:
		print("❌ ArmyInventory: Equipment inventory full")
		return false
	
	accessories.append(item)
	print("💎 ArmyInventory: Added %s" % item.name)
	return true

func remove_accessory(item: ItemData) -> bool:
	"""Remove specific accessory from inventory"""
	var index = accessories.find(item)
	if index != -1:
		accessories.remove_at(index)
		print("💎 ArmyInventory: Removed %s" % item.name)
		return true
	return false

func remove_accessory_by_id(item_id: String) -> bool:
	"""Remove first accessory with matching ID"""
	for i in range(accessories.size()):
		if accessories[i].item_id == item_id:
			var item = accessories[i]
			accessories.remove_at(i)
			print("💎 ArmyInventory: Removed %s" % item.name)
			return true
	return false

func find_accessory_by_id(item_id: String) -> ItemData:
	"""Find first accessory by ID"""
	for item in accessories:
		if item.item_id == item_id:
			return item
	return null

func has_accessory_by_id(item_id: String) -> bool:
	"""Check if inventory has accessory by ID"""
	return find_accessory_by_id(item_id) != null

func get_accessories_by_id(item_id: String) -> Array[ItemData]:
	"""Get all accessories with matching ID"""
	var matching_items: Array[ItemData] = []
	for item in accessories:
		if item.item_id == item_id:
			matching_items.append(item)
	return matching_items

func get_all_accessories() -> Array[ItemData]:
	"""Get all accessories"""
	return accessories.duplicate()

# ============================================================================
# GENERIC ITEM ACCESS - Works with mixed storage types
# ============================================================================
func find_item_by_id(item_id: String):
	"""Find any item by ID - checks all categories"""
	# Try ability books first (stacking)
	var book = get_ability_book(item_id)
	if book:
		return book
	
	# Try blood items (individual)
	var blood_item = find_blood_item_by_id(item_id)
	if blood_item:
		return blood_item
	
	# Try accessories (individual)
	var accessory = find_accessory_by_id(item_id)
	if accessory:
		return accessory
	
	return null

func has_item_by_id(item_id: String) -> bool:
	"""Check if inventory has any item by ID"""
	return (has_ability_book(item_id) or 
			has_blood_item_by_id(item_id) or 
			has_accessory_by_id(item_id))

func get_item_type(item_id: String) -> String:
	"""Get the type of item by ID"""
	if has_ability_book(item_id):
		return "ability_book"
	elif has_blood_item_by_id(item_id):
		return "blood_item"
	elif has_accessory_by_id(item_id):
		return "accessory"
	
	return "unknown"

func remove_item_by_reference(item) -> bool:
	"""Remove a specific item instance"""
	if item is AbilityBook:
		# For books, we remove 1 from the stack
		return remove_ability_book(item.item_id, 1)
	elif item is BloodItem:
		return remove_blood_item(item)
	elif item is ItemData:
		return remove_accessory(item)
	
	return false

# ============================================================================
# DIVINITY MANAGEMENT
# ============================================================================
func add_Divinity(amount: int) -> bool:
	"""Add Divinity to inventory"""
	if amount <= 0:
		return false
	
	var space_left = MAX_DIVINITY - Divinity
	var can_add = min(amount, space_left)
	Divinity += can_add
	
	if can_add < amount:
		print("💰 ArmyInventory: Added %d Divinity, capped at %d (wanted %d)" % [can_add, MAX_DIVINITY, amount])
	else:
		print("💰 ArmyInventory: Added %d Divinity (total: %d)" % [amount, Divinity])
	
	return can_add == amount

func spend_Divinity(amount: int) -> bool:
	"""Spend Divinity from inventory"""
	if amount <= 0 or Divinity < amount:
		return false
	
	Divinity -= amount
	print("💰 ArmyInventory: Spent %d Divinity (remaining: %d)" % [amount, Divinity])
	return true

func has_Divinity(amount: int) -> bool:
	"""Check if inventory has enough Divinity"""
	return Divinity >= amount

func get_Divinity() -> int:
	"""Get current Divinity amount"""
	return Divinity

# ============================================================================
# INVENTORY QUERIES - Mixed storage approach
# ============================================================================
func get_all_ability_books() -> Array[Dictionary]:
	"""Get all ability books with quantities"""
	var books: Array[Dictionary] = []
	
	for item_id in ability_books.keys():
		var book_stack = ability_books[item_id] as AbilityBookStack
		books.append({
			"item_id": item_id,
			"book": book_stack.book,
			"quantity": book_stack.quantity
		})
	
	return books

func get_all_items() -> Dictionary:
	"""Get all items organized by category"""
	return {
		"ability_books": get_all_ability_books(),
		"blood_items": get_all_blood_items(),
		"accessories": get_all_accessories(),
		"Divinity": Divinity
	}

func get_equipment_items() -> Array:
	"""Get all equipment items (blood items + accessories) as individual items"""
	var equipment: Array = []
	equipment.append_array(blood_items)
	equipment.append_array(accessories)
	return equipment

# ============================================================================
# INVENTORY STATUS AND UTILITIES
# ============================================================================
func get_inventory_summary() -> Dictionary:
	"""Get comprehensive inventory summary"""
	return {
		"Divinity": Divinity,
		"max_Divinity": MAX_DIVINITY,
		"max_stack_size": MAX_STACK_SIZE,
		"max_equipment_items": MAX_EQUIPMENT_ITEMS,
		"ability_books_types": ability_books.size(),
		"blood_items_count": blood_items.size(),
		"accessories_count": accessories.size(),
		"total_equipment_items": blood_items.size() + accessories.size()
	}

func get_space_info() -> Dictionary:
	"""Get space information for UI"""
	var total_equipment = blood_items.size() + accessories.size()
	return {
		"books_types": ability_books.size(),
		"equipment_count": total_equipment,
		"equipment_space_left": MAX_EQUIPMENT_ITEMS - total_equipment,
		"equipment_space_full": total_equipment >= MAX_EQUIPMENT_ITEMS
	}

# ============================================================================
# DEBUG AND UTILITIES
# ============================================================================
func debug_print_inventory() -> void:
	"""Debug print entire inventory"""
	print("=== ARMY INVENTORY ===")
	print("Divinity: %d" % Divinity)
	print("")
	
	if ability_books.size() > 0:
		print("📚 ABILITY BOOKS (%d types):" % ability_books.size())
		for item_id in ability_books.keys():
			var book_stack = ability_books[item_id] as AbilityBookStack
			var book = book_stack.book
			print("  %s x%d (teaches: %s)" % [book.name, book_stack.quantity, book.ability_id])
	
	if blood_items.size() > 0:
		print("🩸 BLOOD ITEMS (%d individual):" % blood_items.size())
		for i in range(min(10, blood_items.size())):  # Show first 10
			var item = blood_items[i]
			print("  [%d] %s" % [i, item.name])
		if blood_items.size() > 10:
			print("  ... and %d more" % (blood_items.size() - 10))
	
	if accessories.size() > 0:
		print("💎 ACCESSORIES (%d individual):" % accessories.size())
		for i in range(min(10, accessories.size())):  # Show first 10
			var item = accessories[i]
			print("  [%d] %s" % [i, item.name])
		if accessories.size() > 10:
			print("  ... and %d more" % (accessories.size() - 10))
	
	print("======================")

func validate_inventory_integrity() -> bool:
	"""Validate inventory data integrity - mixed storage validation"""
	var issues = []
	
	# Check ability books (stacking)
	for item_id in ability_books.keys():
		var stack = ability_books[item_id] as AbilityBookStack
		if not stack.book or not stack.book.is_valid():
			issues.append("Invalid book in stack: %s" % item_id)
		if stack.quantity <= 0:
			issues.append("Empty book stack: %s" % item_id)
		if stack.quantity > MAX_STACK_SIZE:
			issues.append("Book stack too large: %s has %d (max: %d)" % [item_id, stack.quantity, MAX_STACK_SIZE])
	
	# Check blood items (individual)
	for i in range(blood_items.size()):
		var item = blood_items[i]
		if not item or not item.is_valid():
			issues.append("Invalid blood item at index %d" % i)
	
	# Check accessories (individual)
	for i in range(accessories.size()):
		var item = accessories[i]
		if not item or not item.is_valid():
			issues.append("Invalid accessory at index %d" % i)
	
	# Check equipment count
	var total_equipment = blood_items.size() + accessories.size()
	if total_equipment > MAX_EQUIPMENT_ITEMS:
		issues.append("Too many equipment items: %d (max: %d)" % [total_equipment, MAX_EQUIPMENT_ITEMS])
	
	# Check Divinity
	if Divinity < 0 or Divinity > MAX_DIVINITY:
		issues.append("Invalid Divinity amount: %d (max: %d)" % [Divinity, MAX_DIVINITY])
	
	if issues.size() > 0:
		print("🚨 INVENTORY INTEGRITY ISSUES:")
		for issue in issues:
			print("  %s" % issue)
		return false
	else:
		print("✅ ArmyInventory: Integrity check passed")
		return true

# ============================================================================
# SAVE/LOAD SUPPORT
# ============================================================================
func serialize() -> Dictionary:
	"""Serialize inventory for save system - mixed storage"""
	# Serialize ability books (stacking)
	var serialized_books = {}
	for item_id in ability_books.keys():
		var book_stack = ability_books[item_id] as AbilityBookStack
		serialized_books[item_id] = {
			"book_data": book_stack.book.serialize(),
			"quantity": book_stack.quantity
		}
	
	# Serialize blood items (individual)
	var serialized_blood_items = []
	for item in blood_items:
		serialized_blood_items.append(item.serialize())
	
	# Serialize accessories (individual)
	var serialized_accessories = []
	for item in accessories:
		serialized_accessories.append(item.serialize())
	
	return {
		"version": "3.0",
		"timestamp": Time.get_unix_time_from_system(),
		"Divinity": Divinity,
		"ability_books": serialized_books,
		"blood_items": serialized_blood_items,
		"accessories": serialized_accessories
	}

func deserialize(data: Dictionary) -> void:
	"""Deserialize inventory from save system - mixed storage"""
	if data.is_empty():
		print("⚠️ ArmyInventory: deserialize called with empty data")
		return

	# Currency
	Divinity = clamp(int(data.get("Divinity", 0)), 0, MAX_DIVINITY)

	# Rebuild ability books (stacking)
	ability_books.clear()
	var books_dict: Dictionary = data.get("ability_books", {})
	for item_id in books_dict.keys():
		var saved = books_dict[item_id]
		if typeof(saved) != TYPE_DICTIONARY:
			continue
		var book_data: Dictionary = saved.get("book_data", {})
		var qty := int(saved.get("quantity", 1))
		var book := AbilityBook.deserialize(book_data)
		if book and book.is_valid():
			qty = clamp(qty, 1, MAX_STACK_SIZE)
			ability_books[item_id] = AbilityBookStack.new(book, qty)

	# Rebuild equipment (individual items) with global cap
	blood_items.clear()
	accessories.clear()
	var total_capacity_left := MAX_EQUIPMENT_ITEMS

	# Blood items
	var blood_arr: Array = data.get("blood_items", [])
	for item_dict in blood_arr:
		if total_capacity_left <= 0:
			break
		if typeof(item_dict) != TYPE_DICTIONARY:
			continue
		var bi := BloodItem.deserialize(item_dict)
		if bi and bi.is_valid():
			blood_items.append(bi)
			total_capacity_left -= 1

	# Accessories (you were missing this)
	var acc_arr: Array = data.get("accessories", [])
	for item_dict in acc_arr:
		if total_capacity_left <= 0:
			break
		if typeof(item_dict) != TYPE_DICTIONARY:
			continue
		var acc := ItemData.deserialize(item_dict)
		if acc and acc.is_valid():
			accessories.append(acc)
			total_capacity_left -= 1

	print("💾 ArmyInventory: Deserialized - books:%d, blood:%d, accessories:%d, Divinity:%d"
		% [ability_books.size(), blood_items.size(), accessories.size(), Divinity])
