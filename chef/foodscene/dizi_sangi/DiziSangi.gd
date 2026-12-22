extends "user://foodscene/abgoosht/Abgoosht.gd"

const BREAD_STATION_SCRIPT := "user://foodscene/bake_bread/BreadStation.gd"
const POT_COUNT := 4
const DIZI_LABELS := {
	"DiziPot":"چهار دیزی سنگی دردار",
	"FoilRoll":"رول فویل آلومینیومی",
	"WasteBowl":"ظرف دورریز",
	"Masher":"چهار گوشت‌کوب"
}
const OVEN_SLOTS := [
	Vector3(-.17,.009,-.12),
	Vector3(.17,.009,-.12),
	Vector3(-.17,.009,.12),
	Vector3(.17,.009,.12)
]

var pot_waters: Array[MeshInstance3D] = []
var pot_lids: Array[Node3D] = []
var pot_meat: Array[Node3D] = []
var potatoes: Array[Node3D] = []
var peeled_potatoes: Array[MeshInstance3D] = []
var potato_peels: Array[Node3D] = []
var pot_contents: Array = [[],[],[],[]]
var pot_mashes: Array[Node3D] = []
var foil_wraps: Array[Node3D] = []
var pot_work_positions: Array[Vector3] = []
var peel_transfers := 0
var baked_on_bread_stone := false

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var kitchen: Node3D = get_parent().get_node("PrepareKitchen")
	var room: Dictionary = kitchen.food_storage
	room.dizi_pots = kitchen.place("Cabinet",Vector3(13.39,0,-7.42),0)
	room.dizi_pots.name = "DiziStorageCabinet"
	stock_dizi_gear(room,stockroom)
	super.start(food,chef,stockroom)

func stock_dizi_gear(room: Dictionary, stockroom: Inventory) -> void:
	var cabinet: Node3D = room.dizi_pots
	var shelf := cabinet.find_child("BasecabinetShelfSocket1",true,false) as Node3D
	var left_door := cabinet.find_child("BasecabinetLeftHinge",true,false) as Node3D
	var right_door := cabinet.find_child("BasecabinetRightHinge",true,false) as Node3D
	for i in POT_COUNT:
		var pot := Node3D.new()
		pot.name = "DiziPot%d" % i
		shelf.add_child(pot)
		pot.position = Vector3(-.12+.24*(i%2),.025,-.12+.24*floori(i/2))
		sculpt_dizi_pot(pot)
		var unit := stockroom.register("DiziPot",pot,shelf,"کابینت اختصاصی دیزی سنگی",left_door)
		unit.second_door = right_door

	shelf = room.pans.find_child("BasecabinetShelfSocket2",true,false) as Node3D
	left_door = room.pans.find_child("BasecabinetLeftHinge",true,false) as Node3D
	right_door = room.pans.find_child("BasecabinetRightHinge",true,false) as Node3D
	var roll := Node3D.new()
	roll.name = "FoilRoll"
	shelf.add_child(roll)
	roll.position = Vector3(0,.025,0)
	var foil := Props.finish(Color("#c8cdd0"),.78,Vector2(1,12))
	foil.roughness = .3
	Props.ring(roll,.041,.041,.08,.16,foil)
	Props.ring(roll,.029,.029,.082,.164,Props.finish(Color("#6d7378"),.72))
	var roll_unit := stockroom.register("FoilRoll",roll,shelf,"کابینت ابزار آشپزخانه",left_door)
	roll_unit.second_door = right_door
	stockroom.label(roll,"فویل",.19)

	shelf = cabinet.find_child("BasecabinetShelfSocket2",true,false) as Node3D
	left_door = cabinet.find_child("BasecabinetLeftHinge",true,false) as Node3D
	right_door = cabinet.find_child("BasecabinetRightHinge",true,false) as Node3D
	var waste := Node3D.new()
	waste.name = "WasteBowl"
	shelf.add_child(waste)
	waste.position = Vector3(.18,.015,.12)
	Props.vessel(waste,[Vector2(.055,.004),Vector2(.071,.014),Vector2(.078,.039),Vector2(.071,.045),Vector2(.063,.018),Vector2(.052,.008)],Props.finish(Color("#eee4d1"),.08))
	var waste_unit := stockroom.register("WasteBowl",waste,shelf,"کابینت ظروف",left_door)
	waste_unit.second_door = right_door
	stockroom.label(waste,"دورریز",.07)

func sculpt_dizi_pot(pot: Node3D) -> void:
	var clay := Props.finish(Color("#a75f3c"),.03,Vector2(3,2))
	clay.roughness = .43
	var dark_clay := Props.finish(Color("#57382d"),.02)
	Props.vessel(pot,[Vector2(.055,.004),Vector2(.071,.014),Vector2(.083,.043),Vector2(.083,.112),Vector2(.073,.13),Vector2(.062,.13),Vector2(.061,.04),Vector2(.05,.025)],clay)
	Props.ring(pot,.061,.061,.042,.004,dark_clay)
	for side in [-1,1]:
		var handle := TorusMesh.new()
		handle.inner_radius = .012
		handle.outer_radius = .017
		var loop := Props.part(pot,handle,Vector3(side*.078,.075,0),clay)
		loop.rotation.z = PI/2
	var lid := Node3D.new()
	lid.name = "DiziLid"
	pot.add_child(lid)
	lid.position.y = .132
	Props.ring(lid,.073,.073,.005,.009,clay)
	Props.ring(lid,.062,.062,.012,.009,dark_clay)
	Props.ring(lid,.012,.012,.025,.019,clay)
	var foil := Node3D.new()
	foil.name = "FoilWrap"
	pot.add_child(foil)
	var silver := Props.finish(Color("#c5c9cc"),.72,Vector2(2,9))
	silver.roughness = .36
	Props.vessel(foil,[Vector2(.074,.108),Vector2(.087,.108),Vector2(.087,.148),Vector2(.082,.154),Vector2(.07,.154)],silver)
	var cover := CylinderMesh.new()
	cover.top_radius = .085
	cover.bottom_radius = .085
	cover.height = .003
	Props.part(foil,cover,Vector3.UP*.152,silver)
	foil.hide()

func stock_count(kind: String) -> int:
	return POT_COUNT if kind in ["DiziPot","Masher"] else super.stock_count(kind)

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for kind in kinds:
		titles.append(DIZI_LABELS.get(kind,"چهار سیب‌زمینی" if kind=="Potato" else super.item_names([kind])))
	return "، ".join(titles)

func voice_for(cue: String) -> AudioStream:
	var path := "user://foodscene/dizi_sangi/sound/"+cue+".mp3"
	return ModelLibrary.voice(path) if FileAccess.file_exists(path) else super.voice_for(cue)

func sound(cue: String) -> void:
	if FileAccess.file_exists("user://foodscene/dizi_sangi/sound/"+cue+".wav"):
		if game_audio.replaying: return
		var player := AudioStreamPlayer.new()
		add_child(player)
		player.stream = ModelLibrary.voice("user://foodscene/dizi_sangi/sound/"+cue+".wav")
		player.volume_db = -9
		player.finished.connect(player.queue_free)
		player.play()
	else:
		super.sound(cue)

func staging_slot(slot: int) -> Vector3:
	var unit: Dictionary = batch[slot-count]
	var index := batch.slice(0,slot-count).filter(func(entry): return entry.kind==unit.kind).size()
	match unit.kind:
		"DiziPot": return Vector3(20.05+.24*(index%2),.905,-1.55+.25*floori(index/2))
		"FoilRoll": return Vector3(19.52,.905,-.12)
		"WasteBowl": return Vector3(19.34,.905,.68)
		"Masher": return Vector3(19.3+.12*index,.905,.82)
	return super.staging_slot(slot)

func present_pickup(unit: Dictionary) -> void:
	if unit.kind in ["DiziPot","FoilRoll","WasteBowl","Masher"]:
		var focus: Vector3 = unit.node.global_position+Vector3.UP*.12
		await visit(focus+unit.holder.global_basis.z.normalized()*.55+Vector3.UP*.18,focus,52.)
	else:
		await super.present_pickup(unit)

func pots() -> Array:
	var result: Array = []
	for unit in groups.get("DiziPot",[]):
		result.append(unit.node)
	return result

func cook(action_id: String) -> void:
	var custom := ["fill","wash","slice","load","onions","spice","paste","wrap","bake","unwrap","settings","garnish","soup","debone","mash","portion","pickles","stack_bread","yogurts"]
	if action_id in custom and not game_audio.replaying:
		narrate(voice_for(action_id))
	match action_id:
		"fill": await fill_dizi_pots()
		"wash": await wash_potatoes()
		"slice": await divide_meat()
		"load": await load_dizi_ingredients()
		"onions": await add_onions(false)
		"spice": await season_pots()
		"paste": await add_tomato_paste()
		"wrap": await wrap_pots()
		"bake": await bake_pots()
		"unwrap": await unwrap_pots()
		"settings": await set_dizi_table()
		"garnish": await garnish_table()
		"soup": await serve_broth()
		"debone": await discard_bones()
		"mash": await mash_servings()
		"portion": await plate_servings()
		"pickles": await serve_pickles()
		"stack_bread": await serve_bread()
		"yogurts": await serve_yogurts()
		"deliver_table": await deliver_dizi_table()
		_: 
			await super.cook(action_id)
			return
	if narrator.playing: await narrator.finished

func fill_dizi_pots() -> void:
	var units := pots()
	var sink := SINK
	for i in units.size():
		var pot: Node3D = units[i]
		var lid: Node3D = pot.get_node("DiziLid")
		pot_lids.append(lid)
		await move_food(lid,self,Vector3(19.45,.913,-1.36+.13*i))
		var rest := pot.global_position
		await slide(pot,"global_position",sink+Vector3((i%2-.5)*.13,-.13,.04*floori(i/2)),.24)
		var water := surface_disc(pot,Vector3.UP*.035,.058,.004,Color("#88b8c5"))
		var material := water.mesh.material as StandardMaterial3D
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = .62
		pot_waters.append(water)
		await close_up(pot.global_position+Vector3.UP*.08)
		await stream_between(pot.global_position+Vector3.UP*.25,pot.global_position+Vector3.UP*.01,Color("#b4dfeb"),.45,.008)
		await slide(pot,"global_position",rest,.24)

func wash_potatoes() -> void:
	var units: Array = groups.get("Potato",[])
	var sink := SINK
	assert(units.size()==POT_COUNT, "Dizi Sanghi requires one potato per pot")
	for i in POT_COUNT:
		var potato: Node3D = units[i].node
		await move_food(potato,self,sink-Vector3.UP*.04)
		await close_up(sink)
		await stream_between(sink+Vector3.UP*.22,sink+Vector3.UP*.025,Color("#b4dfeb"),.6,.008)
		var pot: Node3D = pots()[i]
		await move_food(potato,pot,Vector3(0,.055,0))
		potatoes.append(potato)
		pot_contents[i].append(potato)
		await return_item("Potato")

func divide_meat() -> void:
	var units := pots()
	await slice_shoulder(units[0])
	pot_meat.append(cut_meat)
	pot_contents[0].append(cut_meat)
	for i in range(1,POT_COUNT):
		var portion := cut_meat.duplicate() as Node3D
		units[i].add_child(portion)
		portion.position = Vector3(0,.063,0)
		pot_meat.append(portion)
		pot_contents[i].append(portion)
		for child in portion.get_children():
			if child is Node3D and not child is MeshInstance3D:
				bones.append(child)

func load_dizi_ingredients() -> void:
	for kind in ["Chickpeas","WhiteBeans"]:
		var jar := prop(kind)
		var jar_lid: Node3D = jar.get_meta("lid")
		await move_food(jar_lid,self,jar.global_position+Vector3.BACK*.16)
		await close_up(jar.global_position+Vector3.UP*.12)
		for pot_index in POT_COUNT:
			var pot: Node3D = pots()[pot_index]
			var pour_at := pot.global_position+Vector3.UP*.31
			await move_item(kind,pour_at,"بالای دیزی")
			await visit(pour_at+Vector3(-.34,.28,.43),pot.global_position+Vector3.UP*.08,47.)
			await slide(jar,"rotation:z",1.94,.35)
			var rain := create_tween().set_parallel()
			for grain_index in 30:
				var grain: Node3D = doses[kind].pop_back()
				grain.reparent(pot)
				grain.global_position = jar.global_position+Vector3(randf_range(-.03,.03),.19,randf_range(-.03,.03))
				grain.show()
				var position := Vector3.RIGHT.rotated(Vector3.UP,grain_index*2.4)*.047*sqrt((grain_index+.5)/30.)
				position.y = .048+.006*(0 if kind=="Chickpeas" else 1)
				rain.tween_property(grain,"position",position,.3).set_delay(grain_index*.006)
				pot_contents[pot_index].append(grain)
			await rain.finished
			await slide(jar,"rotation:z",0.,.28)
		await return_item(kind)
		await move_food(jar_lid,jar,Vector3.UP*.197)

func add_onions(garnish: bool) -> void:
	var units: Array = groups.get("Onion",[])
	var onion_index := 2 if garnish else 0
	var count := 1 if garnish else 2
	for index in range(onion_index,onion_index+count):
		var onion: Node3D = units[index].node
		await close_up(onion.global_position+Vector3.UP*.07)
		onion.hide()
		for quarter in 4:
			var target := (quarter+index)%POT_COUNT
			var destination: Node3D = groups.OnionPlate[0].node if garnish else pots()[target]
			var piece := oval(destination,Vector3.RIGHT.rotated(Vector3.UP,quarter*PI/2.)*.025+Vector3.UP*.025,Vector3(.022,.019,.017),glaze("e8d2a4",.56))
			piece.rotation.y = quarter*PI/2.
			onion_pieces.append(piece)
			if not garnish: pot_contents[target].append(piece)
		await return_item("Onion")

func season_pots() -> void:
	for kind in ["Turmeric","BlackPepper","Salt"]:
		var shaker := prop(kind)
		for i in POT_COUNT:
			var pot: Node3D = pots()[i]
			await slide(shaker,"global_position",pot.global_position+Vector3.UP*.22,.12)
			var tint := Color("#d59a32") if kind=="Turmeric" else (Color("#392f28") if kind=="BlackPepper" else Color("#e8dfc8"))
			for grain in 6:
				var at := Vector3.RIGHT.rotated(Vector3.UP,grain*2.4)*randf_range(.012,.05)
				oval(pot,at+Vector3.UP*.07,Vector3(.003,.002,.003),Props.finish(tint))
		await return_item(kind)

func add_tomato_paste() -> void:
	var tin := prop("TomatoPaste")
	for i in POT_COUNT:
		var water: MeshInstance3D = pot_waters[i]
		await move_item("TomatoPaste",water.global_position+Vector3.UP*.12,"بالای دیزی")
		await close_up(water.global_position)
		await slide(tin,"rotation:z",2.15,.26)
		await stream_between(tin.global_position+Vector3.UP*.08,water.global_position,Color("#ae2815"),.28,.009)
		(water.mesh.material as StandardMaterial3D).albedo_color = Color("#c75117")
		await slide(tin,"rotation:z",0.,.22)
	await return_item("TomatoPaste")

func wrap_pots() -> void:
	var roll := prop("FoilRoll")
	var units := pots()
	for i in POT_COUNT:
		var pot: Node3D = units[i]
		var lid: Node3D = pot_lids[i]
		await move_food(lid,pot,Vector3.UP*.132)
		await move_item("FoilRoll",pot.global_position+Vector3.UP*.19,"کنار دیزی")
		var wrapper: Node3D = pot.get_node("FoilWrap")
		wrapper.show()
		foil_wraps.append(wrapper)
		await slide(roll,"rotation:z",TAU,.28)
	await return_item("FoilRoll")

func bake_pots() -> void:
	var prep := get_parent().get_node("PrepareKitchen")
	assert(FileAccess.file_exists(BREAD_STATION_SCRIPT), "The bread oven station script was not downloaded")
	var station: Node = prep.get("bakery")
	assert(station != null, "The bakery peel station is missing")
	var stone := station.get("stone") as Node3D
	var loading_peel := station.get("loading_peel") as Node3D
	var unloading_peel := station.get("unloading_peel") as Node3D
	assert(stone != null and loading_peel != null and unloading_peel != null, "The bread oven and both bread peels are required")
	var destinations: Array[Node3D] = []
	var positions: Array[Vector3] = []
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		pot_work_positions.append(pot.global_position)
		destinations.append(stone)
		positions.append(OVEN_SLOTS[i])
	await move_pots_with_peel(loading_peel,"Bread paddle",destinations,positions)
	baked_on_bread_stone = true
	await time_card(stone.global_position+Vector3.UP*.52,"پخت آرام در تنور نانوایی")
	destinations.clear()
	positions.clear()
	for i in POT_COUNT:
		destinations.append(self)
		positions.append(to_local(pot_work_positions[i]))
	await move_pots_with_peel(unloading_peel,"Turning blade",destinations,positions)
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		(water_material(i)).albedo_color = Color("#c75117")
		for part in pot_meat[i].find_children("*","MeshInstance3D",true,false):
			part.material_override = glaze("834125",.46)

func move_peel_blade(peel: Node3D, blade_center: Vector3, target: Vector3, duration: float) -> void:
	await slide(peel,"global_position",target-peel.global_basis*blade_center,duration)

func move_pots_with_peel(peel: Node3D, blade_name: String, destinations: Array[Node3D], positions: Array[Vector3]) -> void:
	assert(destinations.size()==POT_COUNT and positions.size()==POT_COUNT)
	var blade := peel.find_child(blade_name,true,false) as MeshInstance3D
	var handle := peel.find_child("Beech handle*",true,false) as MeshInstance3D
	assert(blade != null and handle != null, "The selected bread peel is missing its blade or handle")
	var rack_pose := peel.global_transform
	var blade_center := peel.to_local(blade.to_global(blade.get_aabb().get_center()))
	var handle_center := handle.to_global(handle.get_aabb().get_center())
	await visit(handle_center+Vector3(.42,.58,-.65),handle_center,55.)
	await slide(peel,"global_position",Vector3(rack_pose.origin.x,.28,4.22),.55)
	await slide(peel,"global_rotation",Vector3(PI/2,0,0),.42)
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		var source := pot.global_position
		await visit(source+Vector3(-.42,.62,.52),source+Vector3.UP*.07,52.)
		await move_peel_blade(peel,blade_center,Vector3(source.x,1.28,4.22),.36)
		await move_peel_blade(peel,blade_center,Vector3(source.x,1.28,source.z),.32)
		await move_peel_blade(peel,blade_center,source,.3)
		pot.reparent(peel,true)
		await slide(pot,"global_position",source+Vector3.UP*.025,.22)
		var destination := destinations[i]
		var target := destination.to_global(positions[i])
		await move_peel_blade(peel,blade_center,Vector3(target.x,1.28,4.22),.38)
		await move_peel_blade(peel,blade_center,Vector3(target.x,1.28,target.z),.32)
		await move_peel_blade(peel,blade_center,target-Vector3.UP*.025,.32)
		await slide(pot,"global_position",target,.25)
		pot.reparent(destination,true)
		pot.global_rotation = Vector3.ZERO
		peel_transfers += 1
		await visit(target+Vector3(-.34,.48,.38),target,50.)
	await move_peel_blade(peel,blade_center,Vector3(peel.global_position.x,1.28,4.22),.38)
	await slide(peel,"global_transform",rack_pose,.62)

func unwrap_pots() -> void:
	for i in POT_COUNT:
		var wrapper: Node3D = pots()[i].get_node("FoilWrap")
		wrapper.hide()

func water_material(index: int) -> StandardMaterial3D:
	return pot_waters[index].mesh.material as StandardMaterial3D

func arrange_shared(unit: Dictionary, tray_index: int, position: Vector3) -> void:
	var tray: Node3D = groups.ServingTray[tray_index].node
	await transfer(unit,tray.to_global(position),"سینی",tray)

func set_dizi_table() -> void:
	var prep := get_parent().get_node("PrepareKitchen")
	var station: Node = prep.get("bakery")
	var unloading_peel := station.get("unloading_peel") as Node3D
	var destinations: Array[Node3D] = []
	var positions: Array[Vector3] = []
	for i in POT_COUNT:
		var tray: Node3D = groups.ServingTray[i].node
		destinations.append(tray)
		positions.append(Vector3(-.16,.012,0))
	await move_pots_with_peel(unloading_peel,"Turning blade",destinations,positions)
	for i in POT_COUNT:
		await arrange_shared(groups.BrothBowl[i],i,Vector3(.15,.012,-.075))
		await arrange_shared(groups.MashPlate[i],i,Vector3(.15,.012,.075))
		await arrange_shared(groups.Masher[i],i,Vector3(-.005,.012,0))

func garnish_table() -> void:
	await add_onions(true)
	var waste: Node3D = groups.WasteBowl[0].node
	for i in foil_wraps.size():
		var wrapper: Node3D = foil_wraps[i]
		wrapper.scale = Vector3.ONE*.3
		wrapper.show()
		await move_food(wrapper,waste,Vector3(-.035+.023*(i%3),.045+.006*floori(i/3),.01))

func serve_pickles() -> void:
	await close_up(jar_cap.global_position)
	await slide(jar_cap,"rotation:y",PI,.35)
	await slide(jar_cap,"position",Vector3(0,.21,0),.2)
	await move_food(jar_cap,self,Vector3(19.48,.913,.27))
	for i in POT_COUNT:
		var dish: Node3D = groups.PickleDish[i].node
		await move_food(garlic.pop_back(),dish,Vector3.UP*.037)
		await arrange_shared(groups.PickleDish[i],i,Vector3(-.01,.012,-.11))

func serve_bread() -> void:
	for i in groups.Bread.size():
		var unit: Dictionary = groups.Bread[i]
		for label in unit.node.find_children("*","Label3D",true,false):
			label.hide()
		unit.node.scale = Vector3(.69,1,.69)
		await arrange_shared(unit,2,Vector3(-.09,.011+.027*i,.085))

func serve_yogurts() -> void:
	var table: Node3D = service.tables[4]
	for i in POT_COUNT:
		await transfer(groups.Yogurt[i],table.to_global(Vector3(.59,.77,-.15+.1*i)),"کنار میز مهمان",table)

func place_drink(glass: Node3D, index: int) -> void:
	var table: Node3D = service.tables[4]
	await move_food(glass,table,Vector3(-.59,.77,-.15+.1*index))

func deliver_dizi_table() -> void:
	await super.cook("deliver_table")
	var table: Node3D = service.tables[4]
	await transfer(groups.OnionPlate[0],table.to_global(Vector3(0,.77,0)),"وسط میز مهمان",table)
	await transfer(groups.WasteBowl[0],table.to_global(Vector3(-.17,.77,0)),"وسط میز مهمان",table)
	await transfer(groups.Ladle[0],table.to_global(Vector3(.17,.77,0)),"وسط میز مهمان",table)

func serve_broth() -> void:
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		var lid: Node3D = pot_lids[i]
		await move_food(lid,self,lid.global_position+Vector3.UP*.08)
		await ladle_broth(groups.BrothBowl[i].node,pot,pot_waters[i])
	await arrange_shared(groups.Ladle[0],0,Vector3(-.15,.012,.09))

func discard_bones() -> void:
	var waste: Node3D = groups.WasteBowl[0].node
	for i in bones.size():
		var bone: Node3D = bones[i]
		await close_up(bone.global_position)
		await move_food(bone,waste,Vector3(-.035+.017*(i%5),.06+.008*floori(i/5),.015))
	for i in POT_COUNT:
		var potato: Node3D = potatoes[i]
		var pot: Node3D = pots()[i]
		await visit(potato.global_position+Vector3(-.27,.36,.32),potato.global_position,48.)
		potato.hide()
		var peeled := oval(pot,Vector3(0,.058,0),Vector3(.042,.032,.036),glaze("f0d28a",.48))
		peeled.name = "PeeledPotato%d" % i
		peeled_potatoes.append(peeled)
		pot_contents[i].append(peeled)
		for strip_index in 6:
			var angle := strip_index*TAU/6.
			var strip := oval(pot,Vector3(.031*cos(angle),.06,.031*sin(angle)),Vector3(.012,.004,.021),glaze("9b6637",.7))
			strip.name = "PotatoPeel%d_%d" % [i,strip_index]
			strip.rotation.y = angle
			potato_peels.append(strip)
			await move_food(strip,waste,Vector3(-.035+.018*(strip_index%5),.075+.008*floori(strip_index/5),.025))

func mash_servings() -> void:
	pot_mashes.clear()
	for i in POT_COUNT:
		var pot: Node3D = pots()[i]
		var masher: Node3D = groups.Masher[i].node
		var origin := masher.global_position
		var mash := Node3D.new()
		mash.name = "MashedDizi%d" % i
		pot.add_child(mash)
		mash.position = Vector3.UP*.045
		mash.scale = Vector3.ONE*.01
		var brown := glaze("ae592c",.62,0,Vector2(3,3))
		oval(mash,Vector3.UP*.012,Vector3(.047,.018,.047),brown)
		for piece in 24:
			var radius := .038*sqrt((piece+.5)/24.)
			var at := Vector3.RIGHT.rotated(Vector3.UP,piece*2.4)*radius
			at.y = .02-.008*radius/.038
			oval(mash,at,Vector3(.008,.004,.007),brown if piece%4 else glaze("cc773f"))
		for strike in 5:
			var offset := Vector3.RIGHT.rotated(Vector3.UP,strike*TAU/5.)*.022
			await slide(masher,"global_position",pot.global_position+offset+Vector3.UP*.2,.13)
			await slide(masher,"global_position",pot.global_position+offset+Vector3.UP*.105,.10)
			sound("cut")
		for ingredient in pot_contents[i]:
			if is_instance_valid(ingredient): ingredient.hide()
		pot_waters[i].hide()
		await slide(mash,"scale",Vector3.ONE,.35)
		await slide(masher,"global_position",origin,.18)
		pot_mashes.append(mash)

func plate_servings() -> void:
	for i in POT_COUNT:
		var plate: Node3D = groups.MashPlate[i].node
		var serving := pot_mashes[i].duplicate() as Node3D
		pot_mashes[i].get_parent().add_child(serving)
		serving.name = "MeatPortion%d" % i
		serving.scale = Vector3.ONE*.72
		await move_food(serving,plate,Vector3.UP*.018)
