
extends Control
class_name CharacterPreviewPanel

@onready var portrait_rect: TextureRect = $"PanelContainer/Margin/Main/Left/Portrait"
@onready var bloodline_rect: TextureRect = $"PanelContainer/Margin/Main/Left/BloodlineSymbol"
@onready var name_label: Label = $"PanelContainer/Margin/Main/Right/NameRow/NameLabel"
@onready var hp_bar: ProgressBar = $"PanelContainer/Margin/Main/Right/Bars/HPRow/HPBar"
@onready var hp_value_label: Label = $"PanelContainer/Margin/Main/Right/Bars/HPRow/HPValue"
@onready var shield_bar: ProgressBar = $"PanelContainer/Margin/Main/Right/Bars/ShieldRow/ShieldBar"
@onready var shield_value_label: Label = $"PanelContainer/Margin/Main/Right/Bars/ShieldRow/ShieldValue"
@onready var stats_grid: GridContainer = $"PanelContainer/Margin/Main/Right/StatsGrid"

const DEFAULT_STATS := ["Power","Defense","Magic","Intellect","Speed","Luck"]

func _ready() -> void:
	# placeholder visuals so you can see it live
	set_hp(0, 10)
	set_shield(1, 3)
	set_name_text("Unit Name")
	for i in DEFAULT_STATS.size():
		set_stat(DEFAULT_STATS[i], 10 + i)

func set_name_text(t: String) -> void:
	if name_label:
		name_label.text = t

func set_portrait(tex: Texture2D) -> void:
	if portrait_rect:
		portrait_rect.texture = tex

func set_bloodline_symbol(tex: Texture2D) -> void:
	if bloodline_rect:
		bloodline_rect.texture = tex

func set_hp(current: int, max_value: int) -> void:
	if not hp_bar: return
	hp_bar.max_value = max(1, max_value)
	hp_bar.value = clamp(current, 0, hp_bar.max_value)
	if hp_value_label:
		hp_value_label.text = "%d / %d" % [int(hp_bar.value), int(hp_bar.max_value)]

func set_shield(current: int, max_value: int) -> void:
	if not shield_bar: return
	shield_bar.max_value = max(0, max_value)
	shield_bar.value = clamp(current, 0, shield_bar.max_value)
	if shield_value_label:
		shield_value_label.text = "%d / %d" % [int(shield_bar.value), int(shield_bar.max_value)]

func set_stat(name: String, value: int) -> void:
	if not stats_grid: return
	for child in stats_grid.get_children():
		if child is HBoxContainer and child.get_child_count() >= 2:
			var n := child.get_child(0)
			if n is Label and n.text == name + ":":
				var v := child.get_child(1)
				if v is Label: v.text = str(value)
				return
	_add_stat_row(name, value)

func _add_stat_row(name: String, value: int) -> void:
	if not stats_grid: return
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_lbl := Label.new()
	name_lbl.text = name + ":"
	name_lbl.size_flags_horizontal = Control.SIZE_FILL
	var val_lbl := Label.new()
	val_lbl.text = str(value)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_lbl)
	row.add_child(val_lbl)
	stats_grid.add_child(row)
