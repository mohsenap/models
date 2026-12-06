extends "user://foodscene/makaroni/Makaroni.gd"

const FoodProps := preload("user://foodscene/shared/CounterFoodProps.gd")
const PREP := Vector3(19.25,.905,.8)
var fryer: Node3D
var fountain: Node3D
var fries: Node3D
var main: Node3D
var bread: Node3D
var toppings: Node3D
var potato_units: Array[Node3D] = []
var baskets: Array[Node3D] = []
var chicken_order := false
var note := Label.new()

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room := get_parent().get_node("PrepareKitchen")
	fryer = room.get_node("TwinVatFryer")
	fountain = room.find_child("SodaFountain",true,false)
	chicken_order = food.FoodId == "fried_chicken"
	for side in 2:
		var basket := FoodProps.group(fryer,Vector3((side*2-1)*.302,.807,0))
		for prefix in ["Removable basket weave","Basket rim and bail","Heat-proof grip"]:
			var parts := fryer.find_children(prefix+"*","MeshInstance3D",true,false)
			for part: MeshInstance3D in parts:
				var center := fryer.to_local(part.to_global(part.get_aabb().get_center()))
				if (center.x > 0) == (side == 1):
					part.reparent(basket)
		baskets.append(basket)
	super.start(food,chef,stockroom)
	status.get_parent().get_parent().add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	note.offset_top = -104
	note.offset_left = 48
	note.offset_right = -48
	note.offset_bottom = -14
	note.text_direction = Control.TEXT_DIRECTION_RTL
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_theme_font_size_override("font_size",24)
	note.add_theme_stylebox_override("normal",surface(Color(.08,.20,.21,.7)))
	speak_step()

func speak_step() -> void:
	if step < steps.size():
		note.text = steps[step].Prompt
	else:
		note.text = "نوش جان!"

func voice_for(_cue: String) -> AudioStream:
	return null

func collection_aisle() -> float:
	return 4.8 if current.kind == "Baguette" else super.collection_aisle()

func present_pickup(unit: Dictionary) -> void:
	var item: Node3D = unit.node
	if unit.kind == "Baguette":
		await visit(item.global_position+Vector3(.06,.45,-.27),item.global_position,52.)
	elif unit.kind == "DillPickle":
		var jar: Node3D = unit.holder
		var lid := jar.get_node("Lid") as Node3D
		var mouth := jar.to_global(Vector3.UP*.15)
		await visit(mouth+Vector3(.03,.13,.43),mouth,48.)
		await slide(lid,"position:y",.195,.14)
		await slide(lid,"position:x",-.10,.18)
		await slide(item,"position:y",.24,.32)
		await slide(item,"position:x",.11,.22)
		await slide(lid,"position:x",0.,.20)
		await slide(lid,"position:y",.155,.14)
	elif unit.kind == "BeefFrank":
		await visit(item.global_position+Vector3(.04,.19,.40),item.global_position,48.)
		await slide(item,"position:y",item.position.y+.07,.22)

func deliver() -> void:
	await super.deliver()
	for unit in batch:
		if unit.kind == "Potato":
			potato_units.append(unit.node)

func interaction_point() -> Vector3:
	match steps[step].Action:
		"blanch","crisp": return baskets[0].global_position
		"fry","fry_frank": return baskets[1].global_position
		"soda": return fountain.global_position
		"cut_fries","dredge","marinate","garnish","plate": return PREP
	return super.interaction_point()

func frame(point: Vector3) -> void:
	await visit(point+Vector3(-.38,.42,.28),point,52.)

func cook(id: String) -> void:
	note.text = steps[step].Prompt
	match id:
		"cut_fries": await cut_fries()
		"blanch","crisp": await fry_batch(fries,0,id == "crisp")
		"marinate","dredge": await bread_chicken(id)
		"fry": await fry_batch(main,1,true)
		"fry_frank": await fry_sausage()
		"garnish": await garnish()
		"plate": await plate()
		"soda": await pour_soda()
		_: await serve_course(id)

func cut_fries() -> void:
	var board: Node3D = picked.CuttingBoard.node
	await move_item("CuttingBoard",PREP,"میز آماده‌سازی")
	await frame(PREP)
	fries = FoodProps.group(self,PREP+Vector3(0,.026,.29))
	var raw := FoodProps.finish(Color("#f2dfae"))
	for i in potato_units.size():
		var potato := potato_units[i]
		await move_food(potato,board,Vector3.UP*.021,Vector3.ZERO,false)
		var knife: Node3D = picked.TableKnife.node
		for cut in 4:
			var at := PREP+Vector3((cut-1.5)*.015,.035,0)
			await slide(knife,"global_position",at+Vector3.UP*.095,.14)
			await slide(knife,"global_position",at,.10)
		potato.hide()
		for j in 10:
			var stick := FoodProps.block(fries,Vector3(.080+(j%3)*.008,.009,.009),Vector3((i-1)*.096,.006+(j/5)*.011,(j%5-2)*.012),raw)
			stick.rotation.y = .10*sin(j)
	await return_item("TableKnife")
	await slide(fries,"global_position",SINK+Vector3.UP*.025,.55)
	await frame(fries.global_position)
	await pour_ingredient("Water",SINK+Vector3.UP*.24,fries.global_position,.65,Color("#a8d7e5"))
	var towel := FoodProps.block(self,Vector3(.36,.006,.15),PREP+Vector3(0,.004,.30),FoodProps.finish(Color("#e1e2d9"),0,Vector2(12,12)))
	await slide(fries,"global_position",towel.global_position+Vector3.UP*.008,.6)
	await frame(fries.global_position)

func fry_batch(food: Node3D, vat: int, finish_fry: bool) -> void:
	var basket := baskets[vat]
	await frame(basket.global_position)
	await slide(basket,"position:y",.96,.32)
	food.reparent(basket)
	await slide(food,"position",Vector3.UP*.015,.55)
	await slide(basket,"position:y",.785,.4)
	await get_tree().create_timer(.75).timeout
	if finish_fry:
		for piece in food.get_children():
			if vat == 1: FoodProps.brown(piece)
			else: piece.material_override = FoodProps.finish(Color("#e8ae49"))
	var tray: Node3D = picked.ServingTray.node
	var landing := tray.to_global(Vector3(.095,.035,-.054) if vat == 0 else Vector3(-.12,.035,.05))
	if vat == 0:
		await skim_fries(food,landing)
	else:
		await slide(basket,"position:y",.97,.45)
		await get_tree().create_timer(.5).timeout
		food.reparent(self)
		await slide(food,"global_position",landing,.65)
	await slide(basket,"position:y",.807,.28)
	await frame(landing)
	if vat == 1:
		var thickest: Node3D = food.get_child(0)
		var probe := FoodProps.group(self,thickest.global_position+Vector3.UP*.15)
		FoodProps.ring(probe,.0018,.0018,.035,.07,FoodProps.finish(Color.SILVER,.85))
		FoodProps.block(probe,Vector3(.054,.028,.012),Vector3.UP*.082,FoodProps.finish(Color("#244548")))
		FoodProps.print_label(probe,"۷۴ °C",Vector3(0,.082,.007),.00031)
		await slide(probe,"global_position",thickest.global_position+Vector3.UP*.023,.32)
		await get_tree().create_timer(.7).timeout
		await slide(probe,"position:y",probe.position.y+.10,.25)
		probe.queue_free()
	if vat == 0 and finish_fry:
		await season("Salt",landing,1.9)

func skim_fries(food: Node3D, landing: Vector3) -> void:
	var skimmer: Node3D = picked.FryerSkimmer.node
	var sticks := food.get_children()
	# Each potato makes ten sticks. Lift one scoop at a time.
	for start in range(0,sticks.size(),10):
		var first := sticks[start] as Node3D
		var offset := Vector3(first.position.x,0,0)
		var scoop := food.to_global(offset)
		await frame(scoop)
		await slide(skimmer,"global_position",scoop+Vector3(0,.12,.08),.36)
		await slide(skimmer,"global_position",scoop-Vector3.UP*.009,.25)
		for i in range(start,mini(start+10,sticks.size())):
			sticks[i].reparent(skimmer)
		await slide(skimmer,"global_position",scoop+Vector3.UP*.14,.38)
		await get_tree().create_timer(.26).timeout
		var end := landing+food.global_basis*offset
		await slide(skimmer,"global_position",end+Vector3.UP*.10,.48)
		await frame(end)
		await slide(skimmer,"global_position",end,.23)
		for i in range(start,mini(start+10,sticks.size())):
			sticks[i].reparent(self)
		await slide(skimmer,"global_position",end+Vector3(0,.06,-.12),.23)
	food.reparent(self)
	food.global_position = landing
	for stick in sticks: stick.reparent(food)
	await return_item("FryerSkimmer")

func season(kind: String, point: Vector3, tilt: float) -> void:
	var jar: Node3D = picked[kind].node
	await slide(jar,"global_position",point+Vector3(.13,.16,0),.32)
	await slide(jar,"rotation:z",tilt,.23)
	await pour_ingredient(kind,jar.to_global(Vector3.UP*.139),point,.55)
	await slide(jar,"rotation:z",0.,.20)
	await return_item(kind)

func bread_chicken(id: String) -> void:
	var bowl: Node3D = picked.MarinadeBowl.node
	if id == "marinate":
		await move_item("MarinadeBowl",PREP+Vector3(0,0,-.32),"میز آماده‌سازی")
		await frame(bowl.global_position)
		var yogurt: Node3D = picked.Yogurt.node
		await slide(yogurt,"global_position",bowl.global_position+Vector3(.06,.17,0),.35)
		await slide(yogurt,"rotation:z",1.9,.25)
		await pour_ingredient("Yogurt",yogurt.global_position,bowl.global_position+Vector3.UP*.045,.6,Color("#f8f2de"))
		await slide(yogurt,"rotation:z",0.,.2)
		await return_item("Yogurt")
		surface_disc(bowl,Vector3.UP*.048,.087,.009,Color("#f8f2de"))
		main = FoodProps.group(self,PREP)
		var raw: Node3D = picked.Chicken.node
		await slide(raw,"global_position",PREP+Vector3.UP*.025,.4)
		raw.hide()
		for i in 2:
			FoodProps.drum(main,Vector3(0,0,(i-.5)*.077))
		await slide(main,"global_position",bowl.global_position+Vector3.UP*.046,.45)
		main.reparent(bowl)
		var fridge: Node3D = get_parent().get_node("PrepareKitchen").food_storage.fridge
		var shelf := fridge.find_child("FridgeShelf_4_R",true,false) as Node3D
		var door := fridge.find_child("FridgeDoorRight",true,false) as Node3D
		await slide(door,"rotation:y",1.4,.32)
		await move_item("MarinadeBowl",shelf.to_global(Vector3(.10,.015,0)),"یخچال")
		await slide(door,"rotation:y",0.,.32)
		await get_tree().create_timer(.7).timeout
		await slide(door,"rotation:y",1.4,.32)
		await move_item("MarinadeBowl",PREP+Vector3(0,0,-.32),"میز آماده‌سازی")
		await slide(door,"rotation:y",0.,.32)
	else:
		var dry: Node3D = picked.MixBowl.node
		await frame(dry.global_position)
		var center := dry.global_position+Vector3.UP*.065
		var flour: Node3D = picked.CakeFlour.node
		await slide(flour,"global_position",center+Vector3(.08,.17,0),.35)
		await slide(flour,"rotation:z",1.9,.25)
		await pour_ingredient("CakeFlour",flour.global_position,center,.6,Color("#f3e8cd"))
		await slide(flour,"rotation:z",0.,.2)
		await return_item("CakeFlour")
		surface_disc(dry,Vector3.UP*.065,.086,.01,Color("#e4d1ad"))
		var toasted := FoodProps.baguette(dry)
		toasted.scale = Vector3(.38,.6,.7)
		toasted.position = Vector3(0,.15,0)
		var grater := FoodProps.block(dry,Vector3(.095,.003,.075),Vector3(0,.118,0),FoodProps.finish(Color.SILVER,.78))
		for i in 20:
			FoodProps.oval(grater,Vector3((i%5-2)*.015,.002,(i/5-1.5)*.016),Vector3(.009,.004,.006),FoodProps.finish(Color("#737f82"),.7))
		for stroke in 3:
			await slide(toasted,"position:x",.03,.15)
			await pour_ingredient("Crumbs",grater.global_position,center,.22,Color("#d5aa6e"))
			await slide(toasted,"position:x",-.03,.15)
		grater.queue_free()
		toasted.queue_free()
		await season("Paprika",center,1.9)
		await season("BlackPepper",center,1.9)
		await season("Salt",center,1.9)
		var whisk: Node3D = picked.Whisk.node
		for i in 14:
			await slide(whisk,"global_position",center+Vector3(.034*cos(i*.75),.013,.034*sin(i*.75)),.07)
		await return_item("Whisk")
		main.reparent(self)
		for piece: Node3D in main.get_children():
			var rest := piece.position
			await slide(piece,"global_position",center,.35)
			await slide(piece,"rotation:x",PI,.25)
			FoodProps.coat(piece)
			await slide(piece,"rotation:x",TAU,.25)
			await slide(piece,"position",rest+Vector3.UP*.12,.3)
		# Center the coated pieces on the basket floor.
		main.global_position += Vector3.UP*.12
		for piece: Node3D in main.get_children(): piece.position.y -= .12

func set_jaws(tool: Node3D, angle: float) -> void:
	var pinch := create_tween().set_parallel()
	pinch.tween_property(tool.get_node("JawLeft"),"rotation:y",angle,.18)
	pinch.tween_property(tool.get_node("JawRight"),"rotation:y",-angle,.18)
	await pinch.finished

func fry_sausage() -> void:
	main = picked.BeefFrank.node
	var tool: Node3D = picked.FryerTongs.node
	var basket := baskets[1]
	var center := main.global_position+Vector3(0,.018,.012)
	await frame(center)
	await slide(tool,"global_position",center+Vector3.UP*.09,.3)
	await slide(tool,"global_position",center,.22)
	await set_jaws(tool,.116)
	main.reparent(tool)
	await slide(tool,"global_position",center+Vector3.UP*.15,.22)
	await frame(basket.global_position)
	await slide(tool,"global_position",basket.global_position+Vector3.UP*.16,.55)
	await slide(tool,"global_position",basket.global_position+Vector3.UP*.022,.32)
	main.reparent(basket)
	await set_jaws(tool,.22)
	await slide(tool,"global_position",tool.global_position+Vector3.UP*.13,.26)
	await slide(basket,"position:y",.777,.28)
	await get_tree().create_timer(.8).timeout
	var browned := FoodProps.finish(Color("#9e492d"),0,Vector2(6,2))
	for surface: MeshInstance3D in main.get_child(0).get_children():
		surface.material_override = browned
	await slide(tool,"global_position",main.global_position+Vector3(0,.018,.012),.32)
	await set_jaws(tool,.116)
	main.reparent(tool)
	await slide(tool,"global_position",tool.global_position+Vector3.UP*.19,.39)
	await get_tree().create_timer(.45).timeout
	await slide(basket,"position:y",.807,.25)
	var tray: Node3D = picked.ServingTray.node
	var place := tray.to_global(Vector3(-.11,.056,-.054))
	await slide(tool,"global_position",place+Vector3.UP*.11,.55)
	await frame(place)
	await slide(tool,"global_position",place,.25)
	main.reparent(self)
	await set_jaws(tool,.22)
	await slide(tool,"global_position",place+Vector3.UP*.09,.23)
	await return_item("FryerTongs")

func garnish() -> void:
	var board: Node3D = picked.CuttingBoard.node
	await frame(board.global_position)
	bread = picked.Baguette.node
	await move_food(bread,board,Vector3(0,.023,-.067),Vector3.ZERO,false)
	var knife: Node3D = picked.TableKnife.node
	var pickle: Node3D = picked.DillPickle.node
	var tomato: Node3D = picked.Tomatoes.node.get_child(0)
	await move_food(pickle,board,Vector3(0,.028,.052),Vector3.ZERO,false)
	await move_food(tomato,board,Vector3(.08,.047,.045),Vector3.ZERO,false)
	for i in 4:
		var cut := board.to_global(Vector3(i*.028,.034,.05))
		await slide(knife,"global_position",cut+Vector3.UP*.08,.14)
		await slide(knife,"global_position",cut,.14)
	pickle.hide()
	tomato.hide()
	await return_item("TableKnife")
	toppings = FoodProps.group(board,Vector3(0,.028,.045))
	for i in 3:
		var wedge := FoodProps.oval(toppings,Vector3((i-1)*.045,.012,-.018),Vector3(.05,.024,.021),FoodProps.finish(Color("#cc4434")))
		FoodProps.oval(wedge,Vector3(0,.34,.14),Vector3(.65,.32,.7),FoodProps.finish(Color("#ed8055")))
	for i in 2:
		FoodProps.oval(toppings,Vector3((i-.5)*.072,.009,.018),Vector3(.079,.018,.02),FoodProps.finish(Color("#78954a"),0,Vector2(3,6)))
	await get_tree().create_timer(.5).timeout

func plate() -> void:
	var tray: Node3D = picked.ServingTray.node
	await frame(tray.global_position)
	await move_food(bread,tray,Vector3(-.11,.032,-.054),Vector3.ZERO,false)
	if chicken_order:
		await move_food(main,tray,Vector3(-.11,.037,.048),Vector3.ZERO,false)
		await move_food(toppings,tray,Vector3(.05,.034,.072),Vector3.ZERO,false)
	else:
		await move_food(main,bread,Vector3(0,.034,0),Vector3.ZERO,false)
		await move_food(toppings,bread,Vector3(0,.052,0),Vector3.ZERO,false)
		var mustard := FoodProps.finish(Color("#f1bd23"))
		for i in 27:
			FoodProps.oval(bread,Vector3((i-13)*.0055,.069,.009*sin(i*.7)),Vector3(.010,.006,.009),mustard)
	fries.scale = Vector3(.66,1,.95)
	await move_food(fries,tray,Vector3(.105,.036,-.052),Vector3.ZERO,false)

func serving_vessel() -> Dictionary:
	return picked.get("ServingTray",{})

func pour_soda() -> void:
	var glass := fountain.get_node("Glass0") as Node3D
	await frame(fountain.to_global(Vector3(0,.16,.085)))
	await slide(glass,"position",Vector3(0,.042,.085),.4)
	var cola := FoodProps.finish(Color("#492319"))
	var stream := FoodProps.ring(fountain,.005,.005,.161,.216,cola)
	stream.position.z = .085
	var drink := FoodProps.ring(glass,.026,.033,.055,.094,cola)
	drink.scale.y = .02
	drink.position.y = .009
	var fill := create_tween().set_parallel()
	fill.tween_property(drink,"scale:y",1.,1.15)
	fill.tween_property(drink,"position:y",.055,1.15)
	await fill.finished
	stream.queue_free()
	FoodProps.ring(glass,.032,.033,.104,.006,FoodProps.finish(Color("#e7c89b")))
	var tray: Node3D = picked.ServingTray.node
	await move_food(glass,tray,Vector3(.232,.032,.087),Vector3.ZERO,false)
