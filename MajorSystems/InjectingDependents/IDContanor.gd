#extends Node
#class_name DIContainer
#
## ============================================================================
## DEPENDENCY INJECTION CONTAINER - Global Services Only
## ============================================================================
## This DI container manages ONLY persistent, global services.
## Battle-specific systems are managed by MapLoader instances.
## 
## Add this as an autoload named "DI"
## ============================================================================
#
#enum ServiceType { SINGLETON, TRANSIENT, INSTANCE }
#
#var _services: Dictionary = {}
#var _singletons: Dictionary = {}
#var _resolving_stack: Array = []
#
#class ServiceDefinition:
	#var service_type: ServiceType
	#var factory_method: Callable
	#var instance: Object
	#var dependencies: Array = []
	#
	#func _init(type: ServiceType, factory: Callable = Callable(), deps: Array = []):
		#service_type = type
		#factory_method = factory
		#dependencies = deps
#
## ============================================================================
## REGISTRATION METHODS
## ============================================================================
#
#func register_singleton(service_name: String, factory: Callable, dependencies: Array = []) -> DIContainer:
	#_services[service_name] = ServiceDefinition.new(ServiceType.SINGLETON, factory, dependencies)
	#return self
#
#func register_transient(service_name: String, factory: Callable, dependencies: Array = []) -> DIContainer:
	#_services[service_name] = ServiceDefinition.new(ServiceType.TRANSIENT, factory, dependencies)
	#return self
#
#func register_instance(service_name: String, instance: Object) -> DIContainer:
	#var def = ServiceDefinition.new(ServiceType.INSTANCE)
	#def.instance = instance
	#_services[service_name] = def
	#return self
#
#func register_singleton_class(service_name: String, script_class, dependencies: Array = []) -> DIContainer:
	#var factory = func(): return script_class.new()
	#return register_singleton(service_name, factory, dependencies)
#
## ============================================================================
## RESOLUTION
## ============================================================================
#
#func resolve(service_name: String) -> Object:
	#if not _services.has(service_name):
		#push_error("Service '%s' not registered in DI container" % service_name)
		#return null
	#
	## Check for circular dependencies
	#if service_name in _resolving_stack:
		#var cycle = _resolving_stack.slice(_resolving_stack.find(service_name))
		#cycle.append(service_name)
		#push_error("Circular dependency detected: %s" % " -> ".join(cycle))
		#return null
	#
	#var service_def = _services[service_name]
	#
	#match service_def.service_type:
		#ServiceType.INSTANCE:
			#return service_def.instance
		#ServiceType.SINGLETON:
			#if _singletons.has(service_name):
				#return _singletons[service_name]
			#_resolving_stack.append(service_name)
			#var instance = _create_instance(service_def)
			#_resolving_stack.pop_back()
			#if instance:
				#_singletons[service_name] = instance
			#return instance
		#ServiceType.TRANSIENT:
			#_resolving_stack.append(service_name)
			#var instance = _create_instance(service_def)
			#_resolving_stack.pop_back()
			#return instance
	#return null
#
#func _create_instance(service_def: ServiceDefinition) -> Object:
	#var resolved_dependencies = []
	#for dep_name in service_def.dependencies:
		#var dep = resolve(dep_name)
		#if not dep:
			#push_error("Failed to resolve dependency '%s'" % dep_name)
			#return null
		#resolved_dependencies.append(dep)
	#
	#var instance = null
	#if service_def.factory_method.is_valid():
		#if resolved_dependencies.is_empty():
			#instance = service_def.factory_method.call()
		#else:
			#instance = service_def.factory_method.callv(resolved_dependencies)
	#
	#if not instance:
		#push_error("Factory method failed to create instance")
		#return null
	#
	## Add as child if it's a Node
	#if instance is Node:
		#add_child(instance)
	#
	## Call injection method if available
	#if instance.has_method("inject_dependencies"):
		#instance.inject_dependencies(resolved_dependencies)
	#
	#return instance
#
## ============================================================================
## DEPENDENCY INJECTION
## ============================================================================
#
#func inject_into(target: Object, dependencies: Array = []) -> void:
	#if not target:
		#return
	#var resolved_dependencies = []
	#for dep_name in dependencies:
		#var dep = resolve(dep_name)
		#if dep:
			#resolved_dependencies.append(dep)
	#if target.has_method("inject_dependencies"):
		#target.inject_dependencies(resolved_dependencies)
#
## ============================================================================
## UTILITY METHODS
## ============================================================================
#
#func has_service(service_name: String) -> bool:
	#return _services.has(service_name)
#
#func clear_all() -> void:
	#for singleton in _singletons.values():
		#if singleton is Node and singleton.get_parent() == self:
			#singleton.queue_free()
	#_services.clear()
	#_singletons.clear()
	#_resolving_stack.clear()
#
## ============================================================================
## INITIALIZATION
## ============================================================================
#
#func _ready():
	#print("🏗️ DI Container: Starting initialization...")
	#
	## Register persistent autoloads only (NOT MapLoader)
	#var autoloads = [
		#"EventBus",          # global events
		#"UnitRegistry",      # global unit lookup
		#"GlobalGameState",   # overall state
		#"Settings",          # game config
		#"DataManager",       # static resources/data
		#"MapRegistry",       # persistent map info
		#"InputHandler",      # input management
		#"RecruitmentSystem", # global meta progression
		#"RelationshipSystem",# global relationships
		#"ArmyManager"        # persistent army management
		## MapLoader removed - it's created per battle
	#]
	#
	#for autoload_name in autoloads:
		#var node = get_node_or_null("/root/" + autoload_name)
		#if node:
			#register_instance(autoload_name, node)
			#print("  ✅ Registered autoload: %s" % autoload_name)
	#
	#print("📦 Autoloads registered: %d services" % _services.size())
	#
	## Register DI-managed services (global services only)
	#_register_di_services()
	#
	#print("🏗️ DI Container: Complete - %d total services" % _services.size())
#
#func _exit_tree():
	#clear_all()
#
#func _register_di_services():
	#"""Register services managed by DI (NOT battle systems)
	#
	#MANAGED BY DI:
	#- ValidationService: Centralized validation logic
	#- UICoordinator: UI state coordination (TODO: Rename to avoid confusion with battle UI)
	#- UIMenuFactory: Menu creation (TODO: Clarify if this is for main menus or battle menus)
	#- PreBattlePrepManager: Preparation flow management
	#
	#NOT REGISTERED HERE (Created by battle map scene and managed inside):
	#- TileManager
	#- EnemyManager
	#- TileEffectSystem
	#- BattleCoordinator
	#- DeploymentSystem
	#- CombatSystem
	#- SelectionController
	#- UnitActionMenu
	#"""
	#
	## === VALIDATION SERVICE (Centralized Validation) ===
	#register_singleton("ValidationService", func(): return ValidationService.new(), 
		#["UnitRegistry", "MapRegistry", "ArmyManager"])
	#
	## === UI SERVICES ===
	## TODO: Determine if these are for battle UI or main menu UI
	## === TRANSIENT SERVICES ===
	## UnitEquipmentManager might need to move to MapLoader if it's battle-specific
	#register_transient("UnitEquipmentManager", func(): return UnitEquipmentManager.new(), 
		#["DataManager", "EventBus"])
	#
	#print("🏗️ DI: Registered DI-managed services")
#
## ============================================================================
## PUBLIC API - Simplified
## ============================================================================
#
#func get_validation_service() -> Node:
	#"""Quick access to validation service"""
	#return resolve("ValidationService")
#
#func create_preparation_services() -> Dictionary:
	#"""Create services for pre-battle preparation"""
	#return {
		#"prep_manager": resolve("PreBattlePrepManager"),
		#"ui_coordinator": resolve("UICoordinator"),
		#"ui_factory": resolve("UIMenuFactory"),
		#"validation_service": resolve("ValidationService"),
		#"equipment_manager": resolve("UnitEquipmentManager")
	#}
#
## ============================================================================
## SERVICE DOCUMENTATION
## ============================================================================
#
#func get_service_map() -> Dictionary:
	#"""Documentation map of all services and their management"""
	#return {
		#"di_managed": {
			#"singletons": {
				#"ValidationService": "Centralized validation logic",
				#"UICoordinator": "UI state coordination",
				#"UIMenuFactory": "Menu creation factory",
				#"PreBattlePrepManager": "Preparation flow management"
			#},
			#"transients": {
				#"UnitEquipmentManager": "Per-battle equipment management"
			#}
		#},
		#"autoloads": {
			#"EventBus": "Global event coordination",
			#"UnitRegistry": "Core unit data store",
			#"GlobalGameState": "Game state management",
			#"ArmyManager": "Persistent army management",
			#"RelationshipSystem": "Unit relationships",
			#"DataManager": "Static data management",
			#"MapRegistry": "Map information registry",
			#"RecruitmentSystem": "Unit recruitment"
		#}
	#}
#
#func debug_services() -> void:
	#"""Debug all registered services"""
	#print("=== DI CONTAINER DEBUG ===")
	#print("DI-Managed Services:")
	#for service_name in _services:
		#var service_def = _services[service_name]
		#var type_str = "SINGLETON" if service_def.service_type == ServiceType.SINGLETON else "TRANSIENT"
		#if service_def.service_type == ServiceType.INSTANCE:
			#type_str = "INSTANCE"
		#print("  %s [%s]" % [service_name, type_str])
	#
	#print("\nNote: Battle systems are created by MapLoader instances")
	#print("==========================")
