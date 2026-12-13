extends "user://foodscene/shared/FryerMeals.gd"

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	super.start(food,chef,stockroom)
	var table: Node3D = service.tables[2]
	table.get_node("TableSalt").position = Vector3(.20,.761,.32)
	table.get_node("TissueBox").position = Vector3(-.14,.761,.36)
	for setting in table.get_children():
		if setting.is_in_group("dining_place_settings"):
			setting.hide()
