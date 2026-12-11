extends "user://foodscene/shared/FryerMeals.gd"

const BOTTLES := ["KetchupBottle", "FrenchBottle", "MustardBottle"]

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	food.PhasedCollection = true
	super.start(food,chef,stockroom)
	var table: Node3D = service.tables[2]
	table.get_node("TableSalt").position = Vector3(.20,.761,.32)
	table.get_node("TissueBox").position = Vector3(-.14,.761,.36)
	for setting in table.get_children():
		if setting.is_in_group("dining_place_settings"):
			setting.hide()

func voice_for(cue: String) -> AudioStream:
	return ModelLibrary.voice("user://foodscene/hot_dog/sound/%s.wav" % cue)

func speak_step() -> void:
	if step >= steps.size() or carrying or steps[step].Action != "collect":
		super.speak_step()
		return
	var kinds: Array = steps[step].Items
	var clips := AudioStreamPlaylist.new()
	clips.stream_count = kinds.size()
	clips.loop = false
	clips.fade_time = 0.0
	for i in kinds.size():
		clips.set_list_stream(i,voice_for(kinds[i]))
	narrate(clips)

func present_pickup(unit: Dictionary) -> void:
	if unit.kind in ["FryerTongs","FryerSkimmer"]:
		var focus: Vector3 = unit.node.global_position
		var front: Vector3 = unit.opener.global_basis.z.normalized()
		await visit(focus + Vector3.UP*.62 + front*.20,focus,55.)
	else:
		await super.present_pickup(unit)

func plate() -> void:
	var tray: Node3D = picked.ServingTray.node
	await move_food(toppings,bread,Vector3(0,.052,0))
	await move_food(bread,tray,Vector3(-.11,.032,-.054))

func deliver() -> void:
	if current.kind not in BOTTLES:
		await super.deliver()
		return
	var tray: Node3D = picked.ServingTray.node
	await frame(tray.global_position)
	for unit in batch:
		var slot := BOTTLES.find(unit.kind)
		var position_on_tray := Vector3((slot-1)*.09,.032,.09)
		inventory.move(unit,tray,"سینی سرو")
		await slide(unit.node,"position",position_on_tray,.45)
		unit.node.rotation = Vector3.ZERO
		picked[unit.kind] = unit
