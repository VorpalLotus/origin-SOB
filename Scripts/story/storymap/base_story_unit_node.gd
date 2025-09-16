extends Area2D

@export var unit_id: String = ""
@export_enum("unit", "merchant", "messenger") var placeholder_type: String = "unit"

func _ready():
	update_visibility()

func update_visibility():
	var visible = true
	if placeholder_type == "unit" and unit_id != "":
		visible = ArmyManager.has_unit(unit_id) and ArmyManager.is_unit_alive(unit_id)
	# Set self.visible accordingly
	self.visible = visible
