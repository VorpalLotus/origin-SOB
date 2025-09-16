## ============================================================================
## MERCHANT SHOP SCENE BUILDER - Editor Tool
## ============================================================================
## Save as: addons/merchant_shop_builder/MerchantShopSceneBuilder.gd
## This is a tool script that creates the MerchantShopMenu scene automatically
#
#@tool
#extends EditorScript
#
#func _run():
	#"""Run the scene builder"""
	#print("🏗️ Building MerchantShopMenu scene...")
	#
	#var scene = _create_merchant_shop_scene()
	#if scene:
		#_save_scene(scene)
		#print("✅ MerchantShopMenu scene created successfully!")
	#else:
		#print("❌ Failed to create scene")
#
#func _create_merchant_shop_scene() -> PackedScene:
	#"""Create the complete MerchantShopMenu scene"""
	#
	## Create root node
	#var root = Control.new()
	#root.name = "MerchantShopMenu"
	#root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#
	## Set up the root script
	#var script_path = "res://Scripts/UI/MerchantShopMenu.gd"
	#if ResourceLoader.exists(script_path):
		#var script = load(script_path)
		#root.set_script(script)
	#else:
		#print("⚠️ Script not found at: %s" % script_path)
		#print("   Please create the script first or update the path")
	#
	## Build the hierarchy
	#_build_shop_panel(root)
	#
	## Create packed scene
	#var packed_scene = PackedScene.new()
	#packed_scene.pack(root)
	#return packed_scene
#
#func _build_shop_panel(root: Control):
	#"""Build the main shop panel structure"""
	#
	## ShopPanel (Panel)
	#var shop_panel = Panel.new()
	#shop_panel.name = "ShopPanel"
	#shop_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	#shop_panel.size = Vector2(1000, 700)
	#root.add_child(shop_panel)
	#shop_panel.owner = root
	#
	## Main VBoxContainer
	#var main_vbox = VBoxContainer.new()
	#main_vbox.name = "VBoxContainer"
	#main_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#main_vbox.add_theme_constant_override("separation", 10)
	#shop_panel.add_child(main_vbox)
	#main_vbox.owner = root
	#
	## Build sections
	#_build_header_section(main_vbox, root)
	#_build_separator(main_vbox, root)
	#_build_main_content_section(main_vbox, root)
	#_build_footer_section(main_vbox, root)
#
#func _build_header_section(parent: VBoxContainer, root: Control):
	#"""Build the header section with merchant info and close button"""
	#
	#var header_container = HBoxContainer.new()
	#header_container.name = "HeaderContainer"
	#header_container.add_theme_constant_override("separation", 20)
	#parent.add_child(header_container)
	#header_container.owner = root
	#
	## Merchant Name Label
	#var merchant_name_label = Label.new()
	#merchant_name_label.name = "MerchantNameLabel"
	#merchant_name_label.text = "Merchant Shop"
	#merchant_name_label.add_theme_font_size_override("font_size", 24)
	#merchant_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	#header_container.add_child(merchant_name_label)
	#merchant_name_label.owner = root
	#
	## HSeparator
	#var separator1 = HSeparator.new()
	#separator1.name = "HSeparator"
	#separator1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#header_container.add_child(separator1)
	#separator1.owner = root
	#
	## Tier Name Label
	#var tier_name_label = Label.new()
	#tier_name_label.name = "TierNameLabel"
	#tier_name_label.text = "Shop Tier"
	#tier_name_label.add_theme_font_size_override("font_size", 20)
	#tier_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#header_container.add_child(tier_name_label)
	#tier_name_label.owner = root
	#
	## Close Button
	#var close_button = Button.new()
	#close_button.name = "CloseButton"
	#close_button.text = "✕"
	#close_button.custom_minimum_size = Vector2(40, 40)
	#close_button.add_theme_font_size_override("font_size", 20)
	#header_container.add_child(close_button)
	#close_button.owner = root
#
#func _build_separator(parent: VBoxContainer, root: Control):
	#"""Add a separator"""
	#var separator = HSeparator.new()
	#separator.name = "HSeparator"
	#parent.add_child(separator)
	#separator.owner = root
#
#func _build_main_content_section(parent: VBoxContainer, root: Control):
	#"""Build the main content area with items and info panels"""
	#
	#var main_content = HBoxContainer.new()
	#main_content.name = "MainContent"
	#main_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#main_content.add_theme_constant_override("separation", 20)
	#parent.add_child(main_content)
	#main_content.owner = root
	#
	## Build items panel and info panel
	#_build_items_panel(main_content, root)
	#_build_info_panel(main_content, root)
#
#func _build_items_panel(parent: HBoxContainer, root: Control):
	#"""Build the items display panel"""
	#
	#var items_panel = Panel.new()
	#items_panel.name = "ItemsPanel"
	#items_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#items_panel.custom_minimum_size = Vector2(600, 0)
	#parent.add_child(items_panel)
	#items_panel.owner = root
	#
	#var items_vbox = VBoxContainer.new()
	#items_vbox.name = "VBoxContainer"
	#items_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#items_vbox.add_theme_constant_override("separation", 10)
	#items_panel.add_child(items_vbox)
	#items_vbox.owner = root
	#
	## Items Label
	#var items_label = Label.new()
	#items_label.name = "ItemsLabel"
	#items_label.text = "Available Items"
	#items_label.add_theme_font_size_override("font_size", 18)
	#items_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#items_vbox.add_child(items_label)
	#items_label.owner = root
	#
	## Scroll Container
	#var scroll_container = ScrollContainer.new()
	#scroll_container.name = "ScrollContainer"
	#scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	#items_vbox.add_child(scroll_container)
	#scroll_container.owner = root
	#
	## Item Grid Container
	#var item_grid = GridContainer.new()
	#item_grid.name = "ItemGridContainer"
	#item_grid.columns = 4
	#item_grid.add_theme_constant_override("h_separation", 10)
	#item_grid.add_theme_constant_override("v_separation", 10)
	#scroll_container.add_child(item_grid)
	#item_grid.owner = root
#
#func _build_info_panel(parent: HBoxContainer, root: Control):
	#"""Build the item info panel"""
	#
	#var info_panel = Panel.new()
	#info_panel.name = "InfoPanel"
	#info_panel.custom_minimum_size = Vector2(350, 0)
	#parent.add_child(info_panel)
	#info_panel.owner = root
	#
	#var info_vbox = VBoxContainer.new()
	#info_vbox.name = "VBoxContainer"
	#info_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	#info_vbox.add_theme_constant_override("separation", 15)
	#info_panel.add_child(info_vbox)
	#info_vbox.owner = root
	#
	## Info Label
	#var info_label = Label.new()
	#info_label.name = "InfoLabel"
	#info_label.text = "Item Details"
	#info_label.add_theme_font_size_override("font_size", 18)
	#info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	#info_vbox.add_child(info_label)
	#info_label.owner = root
	#
	## Selected Item Info
	#var selected_info = RichTextLabel.new()
	#selected_info.name = "SelectedItemInfo"
	#selected_info.text = "Select an item to view details"
	#selected_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	#selected_info.bbcode_enabled = true
	#selected_info.fit_content = true
	#selected_info.scroll_active = false
	#info_vbox.add_child(selected_info)
	#selected_info.owner = root
	#
	## Purchase Button
	#var purchase_button = Button.new()
	#purchase_button.name = "PurchaseButton"
	#purchase_button.text = "Purchase"
	#purchase_button.custom_minimum_size = Vector2(0, 50)
	#purchase_button.add_theme_font_size_override("font_size", 16)
	#purchase_button.disabled = true
	#info_vbox.add_child(purchase_button)
	#purchase_button.owner = root
#
#func _build_footer_section(parent: VBoxContainer, root: Control):
	#"""Build the footer section with currency display"""
	#
	#var footer_container = HBoxContainer.new()
	#footer_container.name = "FooterContainer"
	#footer_container.add_theme_constant_override("separation", 20)
	#parent.add_child(footer_container)
	#footer_container.owner = root
	#
	## Currency Label
	#var currency_label = Label.new()
	#currency_label.name = "CurrencyLabel"
	#currency_label.text = "Divinity: 0"
	#currency_label.add_theme_font_size_override("font_size", 16)
	#currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	#footer_container.add_child(currency_label)
	#currency_label.owner = root
	#
	## Spacer
	#var spacer = Control.new()
	#spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	#footer_container.add_child(spacer)
	#spacer.owner = root
	#
	## Footer Separator
	#var footer_separator = HSeparator.new()
	#footer_separator.name = "HSeparator"
	#footer_separator.custom_minimum_size = Vector2(200, 0)
	#footer_container.add_child(footer_separator)
	#footer_separator.owner = root
#
#func _save_scene(scene: PackedScene):
	#"""Save the scene to disk"""
	#var save_path = "res://UI/MerchantShopMenu.tscn"
	#
	## Create directory if it doesn't exist
	#var dir = DirAccess.open("res://")
	#if not dir.dir_exists("UI"):
		#dir.make_dir("UI")
	#
	#var result = ResourceSaver.save(scene, save_path)
	#if result == OK:
		#print("💾 Scene saved to: %s" % save_path)
		#
		## Refresh the file system
		#EditorInterface.get_resource_filesystem().scan()
		#EditorInterface.get_resource_filesystem().update_file(save_path)
		#
		#print("📁 File system refreshed")
		#print("")
		#print("🎯 Next Steps:")
		#print("   1. Open the scene in the editor")
		#print("   2. Assign the export variables in MerchantShopMenu.gd:")
		#print("      • shop_panel → ShopPanel")
		#print("      • header_container → HeaderContainer")
		#print("      • item_grid_container → ItemGridContainer")
		#print("      • footer_container → FooterContainer")
		#print("      • merchant_name_label → MerchantNameLabel")
		#print("      • tier_name_label → TierNameLabel")
		#print("      • close_button → CloseButton")
		#print("      • currency_label → CurrencyLabel")
		#print("      • purchase_button → PurchaseButton")
		#print("      • selected_item_info → SelectedItemInfo")
		#print("   3. Customize the styling/theme as needed")
		#print("   4. Test with your MerchantSystem!")
	#else:
		#print("❌ Failed to save scene: Error code %d" % result)
