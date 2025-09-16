# ============================================================================
# STORY MAP SCENE SETUP GUIDE & EXAMPLES
# ============================================================================

"""
SCENE TREE STRUCTURE:

StoryMapScene (Node2D)
├── Background (Sprite2D)
├── StoryMapUIController (Control) - Your main UI controller
│   ├── MapViewPanel (Control)
│   │   └── MapBackground (TextureRect)
│   ├── DialoguePanel (Control)
│   │   ├── DialogueBackground (NinePatchRect)
│   │   ├── CharacterName (Label)
│   │   ├── CharacterPortrait (TextureRect)
│   │   ├── DialogueText (RichTextLabel)
│   │   ├── OptionsContainer (VBoxContainer)
│   │   └── CloseButton (Button)
│   └── CharacterInfoPanel (Control)
│       ├── InfoBackground (NinePatchRect)
│       ├── InfoName (Label)
│       ├── InfoPortrait (TextureRect)
│       ├── InfoDescription (RichTextLabel)
│       └── InfoCloseButton (Button)
├── Characters (Node2D) - Container for all character placeholders
│   ├── Messenger_Crow (StoryMapPlaceholder)
│   ├── Unit_Elena (StoryMapPlaceholder)  
│   ├── Merchant_Blacksmith (StoryMapPlaceholder)
│   └── Unit_Marcus (StoryMapPlaceholder)
├── DialogueSystems (Node) - Container for dialogue systems
│   ├── MessengerDialogueSystem
│   ├── UnitDialogueSystem
│   └── MerchantDialogueSystem
└── StoryMapController (Node2D) - Your existing controller

"""

# ============================================================================
# SETUP FOR YOUR EXISTING STRUCTURE - Use what you already have!
# ============================================================================
@tool
extends EditorScript

func _run():
	"""Setup guide for your existing dialogue system structure"""
	
	print("🎯 Using your existing dialogue system structure...")
	print("")
	print("✅ You already have the perfect folder structure!")
	print("📁 Your current structure:")
	print("   res://dialogues/ - ✅ Ready for dialogue resources")
	print("   Scripts/story/dialogue/Merchants/ - ✅ Merchant system ready")
	print("   Scripts/story/dialogue/Messengers/ - ✅ Messenger system ready") 
	print("   Scripts/story/dialogue/UnitDialogue/ - ✅ Unit dialogue ready")
	print("   Scripts/story/dialogue/DialogueManager.gd - ✅ Manager ready")
	print("")
	print("🎯 Next steps with YOUR existing scripts:")
	print("   1. Your scripts are in Scripts/story/dialogue/")
	print("   2. Just create dialogue resources in res://dialogues/")
	print("   3. Use your existing DialogueManager to load them")
	print("")
	print("💡 Integration points:")
	print("   • Use your MessengerDialogueSystem.gd (already exists)")
	print("   • Use your UnitDialogueSystem.gd (already exists)")  
	print("   • Use your MerchantDialogueSystem.gd (already exists)")
	print("   • Create resources using your existing Resource classes")
	print("")
	
	# Just ensure arcs folder exists since that might be new
	_create_folder_if_not_exists("res://arcs/")
	
	print("🎯 SIMPLE WORKFLOW WITH YOUR EXISTING SYSTEM:")
	print("   1. Create SimpleArcResource in res://arcs/ (if you don't have arc system yet)")
	print("   2. Create MessengerDialogueResource in res://dialogues/ using your existing .gd file")
	print("   3. Use your existing DialogueManager to load the resources")
	print("   4. Your existing systems should handle the rest!")

func _create_folder_if_not_exists(path: String):
	"""Create folder if it doesn't exist"""
	if not DirAccess.dir_exists_absolute(path):
		DirAccess.open("res://").make_dir_recursive(path)
		print("📁 Created: %s" % path)
	else:
		print("📁 Already exists: %s" % path)

# ============================================================================
# INTEGRATION WITH YOUR EXISTING SYSTEM
# ============================================================================

"""
PERFECT! Your structure is already set up. Here's how to integrate:

📂 YOUR EXISTING SCRIPTS (don't recreate these):
├── Scripts/story/dialogue/Messengers/MessengerDialogueSystem.gd ✅
├── Scripts/story/dialogue/UnitDialogue/UnitDialogueSystem.gd ✅  
├── Scripts/story/dialogue/Merchants/MerchantDialogueSystem.gd ✅
└── Scripts/story/dialogue/DialogueManager.gd ✅

📂 WHAT YOU NEED TO CREATE (resources only):
├── res://dialogues/your_messenger.tres (using your MessengerDialogueResource.gd)
├── res://dialogues/your_unit.tres (using your UnitDialogueResource.gd)
├── res://dialogues/your_merchant.tres (using your MerchantDialogueResource.gd)
└── res://arcs/your_arc.tres (create SimpleArcResource if you don't have arc system)

🎯 INTEGRATION STEPS:

1. UPDATE YOUR EXISTING MessengerDialogueResource.gd:
   - Add the enhanced features from my MessengerOptionResource
   - Add drag & drop target_arc support
   - Keep your existing structure, just enhance it

2. UPDATE YOUR EXISTING SYSTEMS:
   - Your MessengerDialogueSystem.gd can use the enhanced requirements checking
   - Your UnitDialogueSystem.gd can add the additive dialogue features
   - Your MerchantDialogueSystem.gd can add level-based inventory

3. CREATE STORY MAP UI:
   - Use the StoryMapUIController but point it to YOUR existing dialogue systems
   - Set the NodePaths to point to your Scripts/story/dialogue/ scripts

4. CREATE PLACEHOLDERS:
   - Use StoryMapPlaceholder but have it reference your dialogue resources
   - Your existing DialogueManager loads the resources

The beauty is: You keep your existing architecture, just enhance it!
"""

# ============================================================================
# SIMPLE INTEGRATION EXAMPLE - Use Your Existing Scripts
# ============================================================================

"""
EXAMPLE SCENE SETUP WITH YOUR STRUCTURE:

StoryMapScene (Node2D)
├── StoryMapUIController (Control) - New UI controller script
│   └── [your UI elements]
├── Characters (Node2D)
│   └── YourPlaceholder (StoryMapPlaceholder) - Enhanced placeholder
├── DialogueSystems (Node) - Your existing scripts!
│   ├── MessengerDialogueSystem - Scripts/story/dialogue/Messengers/MessengerDialogueSystem.gd
│   ├── UnitDialogueSystem - Scripts/story/dialogue/UnitDialogue/UnitDialogueSystem.gd
│   ├── MerchantDialogueSystem - Scripts/story/dialogue/Merchants/MerchantDialogueSystem.gd
│   └── DialogueManager - Scripts/story/dialogue/DialogueManager.gd
└── YourStoryMapController (Node2D) - Your existing controller

WORKFLOW:
1. Keep using your existing dialogue systems
2. Enhance your existing resource classes with drag & drop features
3. Use the new UI and placeholder systems to connect everything
4. Your DialogueManager loads resources from res://dialogues/
5. Everything else works the same, just with better UI!
"""

# ============================================================================
# WHAT TO ENHANCE IN YOUR EXISTING SCRIPTS
# ============================================================================

"""
OPTIONAL ENHANCEMENTS TO YOUR EXISTING SCRIPTS:

1. IN YOUR MessengerDialogueResource.gd:
   - Add target_arc: SimpleArcResource field for drag & drop
   - Add required_completed_arcs: Array[SimpleArcResource] 
   - Add auto_generate_text functionality
   - Keep everything else the same!

2. IN YOUR MessengerDialogueSystem.gd:
   - Add the enhanced _check_enhanced_requirements() method
   - Add support for multiple arc requirements
   - Keep your existing dialogue flow

3. IN YOUR UnitDialogueSystem.gd:
   - Add the add_dialogue_option() method for additive dialogue
   - Add runtime_options tracking
   - Keep your existing base dialogue system

You can make these changes gradually - the systems work fine as-is!
"""

# ============================================================================
# SCENE STRUCTURE - Using YOUR Existing Scripts
# ============================================================================

"""
SCENE SETUP WITH YOUR EXISTING DIALOGUE SYSTEM:

StoryMapScene (Node2D)
├── Background (Sprite2D) - Your map background
├── StoryMapUIController (Control) - NEW: UI controller (uses your existing systems)
│   ├── MapViewPanel (Control)
│   ├── DialoguePanel (Control) - NEW: UI for dialogues
│   │   ├── CharacterName (Label)
│   │   ├── CharacterPortrait (TextureRect)  
│   │   ├── DialogueText (RichTextLabel)
│   │   ├── OptionsContainer (VBoxContainer)
│   │   └── CloseButton (Button)
│   └── CharacterInfoPanel (Control)
├── Characters (Node2D)
│   ├── YourMessenger (StoryMapPlaceholder) - NEW: Enhanced placeholder
│   ├── YourUnit (StoryMapPlaceholder)
│   └── YourMerchant (StoryMapPlaceholder)  
├── DialogueSystems (Node) - YOUR EXISTING SCRIPTS:
│   ├── MessengerDialogueSystem
│   │   └── Script: Scripts/story/dialogue/Messengers/MessengerDialogueSystem.gd ✅
│   ├── UnitDialogueSystem  
│   │   └── Script: Scripts/story/dialogue/UnitDialogue/UnitDialogueSystem.gd ✅
│   ├── MerchantDialogueSystem
│   │   └── Script: Scripts/story/dialogue/Merchants/MerchantDialogueSystem.gd ✅
│   └── DialogueManager
│       └── Script: Scripts/story/dialogue/DialogueManager.gd ✅
└── YourStoryMapController (Node2D) - YOUR EXISTING: emits EventBus signals

NODEPATH SETUP IN StoryMapUIController:
- messenger_system_path: "../DialogueSystems/MessengerDialogueSystem"
- unit_system_path: "../DialogueSystems/UnitDialogueSystem"  
- merchant_system_path: "../DialogueSystems/MerchantDialogueSystem"

This way you use YOUR existing dialogue systems with the new UI!
"""
