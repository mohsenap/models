extends "user://foodscene/ghormeh_sabzi/GhormehSabzi.gd"

const PEAS := "لپه"
const SPICE := "دارچین"
var peas: Node3D
var cinnamon: Node3D
var fries: Array[Node3D] = []
var towel: Node3D
var tomato: Node3D

func block(parent: Node3D, at: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return Props.part(parent,mesh,at,mat)

var pea_water: MeshInstance3D

func jar(kind: String, obj: Node3D) -> void:
	super.jar(kind,obj)
	if kind!=PEAS: return
	peas = Props.group(obj,Vector3.UP*.125)
	pulses = peas
	var colors := [Props.finish(Color("#dda12a")),Props.finish(Color("#eac153")),Props.finish(Color("#c7861f"))]
	# Only the top measure comes out. The rest stays behind the glass.
	for layer in 3:
		var parent := peas if layer==2 else obj
		for i in 225:
			var a := i*2.4+layer
			var radius := .052*sqrt((i%45+.5)/45.)
			var y := .006+.011*floori(i/45.) if layer==2 else .013+.056*layer+.011*floori(i/45.)
			var pea := Props.oval(parent,Vector3(radius*cos(a),y,radius*sin(a)),Vector3(.013,.008,.013),colors[i%3])
			pea.rotation.x = sin(a)*.74

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	var shelf: Node3D = room.spices.find_child("WallcabinetShelfSocket2",true,false)
	var bowl := Props.group(shelf,Vector3(-.32,.006,0))
	Props.vessel(bowl,[Vector2(.001,.002),Vector2(.047,.002),Vector2(.062,.04),Vector2(.057,.04),Vector2(.043,.008),Vector2(.001,.008)],Props.finish(Color("#66a9a7")))
	cinnamon = Props.group(bowl,Vector3.UP*.021)
	for i in 2:
		var roll := surface_disc(cinnamon,Vector3(0,0,i*.006),.004,.074,Color("#934b28"))
		roll.rotation.z = PI/2
	stockroom.label(bowl,SPICE,.07)
	stockroom.register(SPICE,bowl,shelf,food.Materials[SPICE].Source,room.spices.find_child("WallcabinetLeftHinge",true,false))
	var rack: Node3D = room.dishes.find_child("BasecabinetShelfSocket2",true,false)
	var small := Props.group(rack,Vector3(-.20,.005,0))
	asset("Tools/StockPot",small).scale = Vector3.ONE*.70
	stockroom.register("PeaPot",small,rack,"کابینت ظروف",room.dishes.find_child("BasecabinetLeftHinge",true,false))
	super.start(food,chef,stockroom)

func slice_potato() -> void:
	var board := prop("CuttingBoard")
	var focus := board.global_position+Vector3.UP*.022
	await move_item("Potato",SINK,"سینک")
	await stream_between(SINK+Vector3.UP*.25,SINK+Vector3.UP*.08,Color("#b4d9e3"),.6)
	await move_item("Potato",focus,"تختهٔ برش")
	var knife := prop("TableKnife")
	await move_item("TableKnife",focus+Vector3.UP*.15,"تختهٔ برش")
	await close_up(focus)
	await slide(knife,"global_rotation",Vector3(0,0,-PI/2),.2)
	var edge := knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	var raw := Props.finish(Color("#f6e1a1"))
	for side in [-1,1]:
		await slide(knife,"global_position",focus+Vector3(.04*side,.085,0)-edge,.2)
		await slide(knife,"global_position",focus+Vector3(.04*side,.005,0)-edge,.2)
	prop("Potato").hide()
	var peeled := Props.oval(board,Vector3.UP*.055,Vector3(.08,.069,.112),raw)
	for batch_index in 2:
		var sticks := Props.group(board,Vector3((batch_index-.5)*.084,.027,0))
		fries.append(sticks)
		for i in 6:
			var contact := sticks.global_position+Vector3((i-2.5)*.011,0,0)-edge
			await slide(knife,"global_position",contact+Vector3.UP*.09,.12)
			await slide(knife,"global_position",contact,.12)
			game_audio.effect("place")
			peeled.scale.x *= .83
			for j in 3:
				var stick := block(sticks,Vector3((i-2.5)*.011,j*.009,0),Vector3(.008,.008,.075+.015*sin(i+j)),raw)
				stick.rotation.y = .05*sin(i*j)
	peeled.queue_free()
	await slide(knife,"global_rotation",Vector3.ZERO,.2)
	await return_item("TableKnife")

func cook(action_id: String) -> void:
	var pan := prop("FryingPan") if picked.has("FryingPan") else null
	var small := prop("PeaPot") if picked.has("PeaPot") else null
	var cup := prop("RiceCup") if picked.has("RiceCup") else null
	var sieve := prop("Colander")
	match action_id:
		"soak_peas":
			var bowl := prop("BeanBowl")
			await take_from_jar(PEAS,peas,bowl,Vector3.UP*.009)
			await move_item("BeanBowl",SINK,"سینک")
			for i in 2:
				await stream_between(SINK+Vector3.UP*.24,SINK+Vector3.UP*.04,Color("#b4d9e3"),.6)
				var liquid := surface_disc(bowl,Vector3.UP*.067,.08,.003,Color("#b4c7b188"))
				if i == 1: await time_card(SINK+Vector3.UP*.15,"خیساندن لپه • دو ساعت")
				await slide(bowl,"rotation:z",.65,.3)
				await stream_between(bowl.to_global(Vector3(-.087,.085,0)),SINK+Vector3(-.17,-.09,0),Color("#ddd9bf"),.45)
				liquid.queue_free()
				await slide(bowl,"rotation:z",0.,.3)
			await return_item("BeanBowl")
		"parboil":
			await move_food(peas,small,Vector3.UP*.013,Vector3.ONE)
			await move_item("PeaPot",SINK,"سینک")
			await stream_between(SINK+Vector3.UP*.24,SINK+Vector3.UP*.04,Color("#b4d9e3"),.6)
			pea_water = surface_disc(small,Vector3.UP*.084,.089,.003,Color("#d4bf8088"))
			await move_item("PeaPot",BURNER,"اجاق")
			await flame(true)
			show_steam(small,.126)
			await time_card(BURNER+Vector3.UP*.21,"نیم‌پز شدن لپه • ۱۵ دقیقه")
			await close_up(BURNER+Vector3.UP*.055)
		"drain_peas":
			await flame(false)
			steam.emitting = false
			await move_item("Colander",SINK,"سینک")
			await move_item("PeaPot",SINK+Vector3(.10,.24,0),"بالای آبکش")
			await slide(small,"rotation:z",1.24,.3)
			await stream_between(small.to_global(Vector3(-.092,.117,0)),SINK,Color("#d4bf80"),.55)
			pea_water.queue_free()
			await move_food(peas,sieve,Vector3.UP*.075,Vector3.ONE)
			await slide(small,"rotation:z",0.,.3)
			await return_item("PeaPot")
			await move_food(peas,prop("BeanBowl"),Vector3.UP*.009,Vector3.ONE)
			await return_item("Colander")
		"paste":
			await slide(pieces,"position:x",.038,.3)
			await season("Oil",BURNER,-1.95)
			await sprinkle("TomatoPaste",pan,Color("#b33724"))
			tomato = surface_disc(pan,Vector3(-.043,.025,0),.04,.008,Color("#bf3522"))
			await stir(pan)
			tomato.material_override = Props.finish(Color("#a22e14"))
			await slide(pieces,"position:x",0.,.3)
		"load_stew":
			tomato.hide()
			await super.cook(action_id)
			await move_food(cinnamon,pot,Vector3(0,.15,-.065),Vector3.ONE)
		"finish_stew":
			await move_food(peas,pot,Vector3.UP*.15,Vector3.ONE)
			for grain in peas.get_children():
				var n := grain.get_index()
				grain.position = Vector3.RIGHT.rotated(Vector3.UP,n*2.4)*.131*sqrt((n+.5)/225.)
			await super.cook(action_id)
		"saffron":
			var tea := await draw_hot_water("RiceCup")
			await return_item("RiceCup")
			await sprinkle("Saffron",cup,Color("#c46e21"))
			tea.material_override = Props.finish(Color("#de7521"))
			await time_card(cup.global_position+Vector3.UP*.14,"دم کشیدن زعفران • ۱۰ دقیقه")
			await move_food(cinnamon,prop(SPICE),Vector3.UP*.021,Vector3.ONE)
			await move_item("RiceCup",BURNER+Vector3.UP*.36,"بالای خورش")
			await slide(cup,"rotation:z",1.7,.3)
			await stream_between(cup.global_position,broth.global_position,Color("#e78225"),.55)
			tea.queue_free()
			await slide(cup,"rotation:z",0.,.3)
			await return_item("RiceCup")
			await time_card(BURNER+Vector3.UP*.16,"جا افتادن قیمه • ۵ دقیقه")
			await flame(false)
			await return_item("PressureCooker")
		"julienne":
			picked.Potato = second_spud
			await slice_potato()
		"rinse_fries":
			await move_item("Colander",SINK,"سینک")
			for i in 2:
				await move_food(fries[i],sieve,Vector3((i-.5)*.075,.075,0),Vector3.ONE)
			await stream_between(SINK+Vector3.UP*.24,SINK+Vector3.UP*.09,Color("#bdd9da"),.8)
			towel = block(prop("CuttingBoard"),Vector3.UP*.024,Vector3(.24,.003,.16),Props.finish(Color("#fff8e9")))
			for i in 2:
				await move_food(fries[i],towel,Vector3((i-.5)*.105,.007,0),Vector3.ONE)
			await time_card(towel.global_position+Vector3.UP*.13,"خشک کردن کامل خلال‌ها")
			await return_item("Colander")
		"fry_fries":
			small = pan
			await move_item("FryingPan",SINK,"سینک")
			await stream_between(SINK+Vector3.UP*.25,SINK+Vector3.UP*.02,Color("#bdd9da"),.6)
			await time_card(SINK+Vector3.UP*.14,"خشک کردن کامل ماهیتابه")
			await heat_pan()
			for i in 2:
				await move_food(fries[i],small,Vector3.UP*.021,Vector3.ONE)
				frying_active = true
				for stick in fries[i].get_children():
					var n := stick.get_index()
					stick.position = Vector3((n%9-4)*.016,0,(n/9-.5)*.082)
					stick.rotation.y = .14*sin(n)
				await time_card(BURNER+Vector3.UP*.13,"سرخ شدن خلال‌ها تا طلایی و ترد شوند")
				for stick in fries[i].get_children():
					stick.material_override = Props.finish(Color("#eda22a").lerp(Color("#ffd457"),(stick.get_index()%5)*.2))
					stick.position *= .48
					stick.position.y = (stick.get_index()%3)*.008
					stick.rotation.y = sin(stick.get_index())*.7
				frying_active = false
				await move_food(fries[i],towel,Vector3((i-.5)*.105,.007,0),Vector3.ONE)
			await flame(false)
			await sprinkle("Salt",towel,Color.WHITE)
		"portion":
			await super.cook(action_id)
			for i in 4:
				var topping := Props.group(towel,fries[i/2].position)
				for j in 9:
					var stick := fries[i/2].get_child(0) as Node3D
					stick.reparent(topping)
					stick.position = Vector3((j%3-1)*.012,.006*(j/3),0)
					stick.rotation.y = .67*sin(j)
				await move_food(topping,bowls[i].node,Vector3.UP*.083,Vector3.ONE)
		_:
			await super.cook(action_id)
