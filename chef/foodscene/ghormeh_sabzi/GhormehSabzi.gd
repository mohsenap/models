extends "user://foodscene/joojeh_kabab/JoojehKabab.gd"

const LIMES := "DriedLimes"
const BEANS := "KidneyBeans"
const HERBS := "StewHerbs"
const LABELS := {"LambShoulder":"سردست گوسفندی","KidneyBeans":"شیشهٔ لوبیا قرمز","DriedLimes":"شیشهٔ لیموعمانی","StewHerbs":"سبد سبزی قورمه","BeanBowl":"کاسهٔ خیساندن","PressureCooker":"زودپز","Ladle":"ملاقه","BrothBowl":"چهار خورش‌خوری","Pitcher":"پارچ بزرگ","PeaPot":"قابلمهٔ کوچک","لپه":"شیشهٔ لپه"}
var station: Node3D
var glasses: Array[Node3D] = []
var pot: Node3D
var lid: Node3D
var greens: Node3D
var leafy: Node3D
var pieces: Node3D
var beans: Node3D
var limes: Node3D
var broth: MeshInstance3D
var bowls: Array[Dictionary] = []
var shoulder_home: Node3D
var shoulder_pose: Transform3D
var shoulder_door: Node3D
var second_spud: Dictionary
var green_stew := true
var caps := {}
var pan_oil: Node3D
var pulses: Node3D
var broth_color := Color("#37441a")

func voice_for(_cue: String) -> AudioStream: return null
func present_pickup(unit: Dictionary) -> void:
	if unit.kind == HERBS:
		var focus: Vector3 = unit.node.global_position+Vector3.UP*.1
		await visit(focus+Vector3(0,.12,.48),focus,45.)
		await get_tree().create_timer(.7).timeout
	if unit.kind in [BEANS,LIMES,"لپه"]:
		var focus: Vector3 = unit.holder.global_position+Vector3.UP*.12
		await visit(focus+Vector3(0,.035,.68),focus,41.)
		await get_tree().create_timer(.7).timeout
func speak_step() -> void: pass

func item_names(kinds: Array) -> String:
	var titles := PackedStringArray()
	for kind in kinds: titles.append(LABELS.get(kind,super.item_names([kind])))
	return "، ".join(titles)

func asset(key: String, parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var node := ModelLibrary.instantiate_model(key)
	parent.add_child(node)
	node.position = at
	return node

func jar(kind: String, obj: Node3D) -> void:
	var glass := Props.finish(Color("#bae5f32c"))
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .12
	Props.vessel(obj,[Vector2(.001,.002),Vector2(.062,.002),Vector2(.062,.176),Vector2(.059,.19),Vector2(.056,.19),Vector2(.059,.006)],glass)
	var colors := {"Chickpeas":"#137578","WhiteBeans":"#a83a31",BEANS:"#722738",LIMES:"#b98737","لپه":"#e6a118"}
	caps[kind] = Props.ring(obj,.064,.064,.197,.014,Props.finish(Color(colors[kind]),.28))
	if kind == "لپه": return
	if kind == LIMES:
		limes = Props.group(obj,Vector3.UP*.157)
		for i in 12:
			var a := i*TAU/3
			var fruit := asset("Persian/DriedLimes",limes if i>=9 else obj)
			fruit.position = Vector3(.031*cos(a),0 if i>=9 else .029+.044*floori(i/3.),.031*sin(a))
			fruit.rotation.y = i*.77
			fruit.rotation.x = sin(i)*.27
		return
	var dry := Props.finish(Color("#ddac64" if kind=="Chickpeas" else "#ffebbe"))
	if kind == BEANS:
		beans = Props.group(obj,Vector3.UP*.125)
		if green_stew: pulses = beans
	for i in 360:
		var a := i*2.4
		var point := Vector3.RIGHT.rotated(Vector3.UP,a)*.051*sqrt((i%30+.5)/30.)
		point.y = .01+.0148*floori(i/30.)
		if kind == BEANS:
			var grain := asset("Persian/KidneyBeans",beans if i>=240 else obj,point-Vector3.UP*(.125 if i>=240 else 0.))
			grain.rotation = Vector3(i*.53,a,0)
			grain.scale *= 1.36
		else:
			var pea := Props.oval(obj,point,Vector3(.016,.016,.016) if kind=="Chickpeas" else Vector3(.020,.014,.012),dry)
			pea.rotation.y = a

func basket(obj: Node3D) -> void:
	var trim := Props.finish(Color("#167b74"))
	var reed := Props.finish(Color("#d8994b"))
	Props.ring(obj,.144,.146,.004,.008,trim).scale.z = .79
	for i in 44:
		var a := TAU*i/44
		var bar := Props.ring(obj,.003,.003,.044,.083,reed)
		bar.position += Vector3(.159*cos(a),0,.125*sin(a))
		bar.rotation = Vector3(.25*sin(a),0,-.34*cos(a))
	for i in 7:
		var hoop := TorusMesh.new()
		hoop.inner_radius = .14+i*.0048
		hoop.outer_radius = hoop.inner_radius+.007
		var rim := Props.part(obj,hoop,Vector3.UP*(.009+i*.012),trim if i==6 else reed)
		rim.scale.z = .79
	leafy = asset("Persian/StewHerbs",obj,Vector3.UP*.049)

func pitcher(obj: Node3D) -> void:
	var glaze := Props.finish(Color("#d8ece6"),.17)
	Props.vessel(obj,[Vector2(.001,.002),Vector2(.076,.002),Vector2(.074,.141),Vector2(.062,.179),Vector2(.072,.197),Vector2(.067,.197),Vector2(.056,.18),Vector2(.068,.14),Vector2(.07,.01),Vector2(.001,.01)],glaze)
	var hoop := TorusMesh.new()
	hoop.inner_radius = .047
	hoop.outer_radius = .064
	var grip := Props.part(obj,hoop,Vector3(.074,.11,0),Props.finish(Color("#176969")))
	grip.rotation.x = PI/2
	grip.scale.x = .76
	Props.ring(obj,.075,.075,.034,.012,Props.finish(Color("#176969")))

func start(food: Dictionary, chef: Camera3D, stockroom: Inventory) -> void:
	green_stew = food.FoodId=="ghormeh_sabzi"
	if not green_stew: broth_color = Color("#b4421d")
	var room: Dictionary = get_parent().get_node("PrepareKitchen").food_storage
	setup_station(room.spare)
	shoulder_home = room.fridge.find_child("FridgeShelf_2_L",true,false)
	shoulder_door = room.fridge.find_child("FridgeDoorLeft",true,false)
	var shoulder := asset("Materials/LambShoulder",shoulder_home,Vector3.UP*.015)
	shoulder_pose = shoulder.transform
	stockroom.register("LambShoulder",shoulder,shoulder_home,"یخچال",shoulder_door)
	if green_stew:
		var shelf: Node3D = room.fridge.find_child("FridgeShelf_3_R",true,false)
		var fresh := Props.group(shelf,Vector3.UP*.012)
		basket(fresh)
		stockroom.register(HERBS,fresh,shelf,"یخچال",room.fridge.find_child("FridgeDoorRight",true,false))
	var pantry: Node3D = room.oils.find_child("WallcabinetShelfSocket2",true,false)
	var jars := [["Chickpeas",-.30,"نخود"],["WhiteBeans",-.15,"لوبیا سفید"],[BEANS,0.,"لوبیا قرمز"],[LIMES,.30,"لیموعمانی"]]
	if not green_stew: jars.append(["لپه",.15,"لپه"])
	for spec in jars:
		var obj := Props.group(pantry,Vector3(spec[1],.015,0))
		jar(spec[0],obj)
		stockroom.label(obj,spec[2],.235)
		var jar_unit := stockroom.register(spec[0],obj,pantry,"کابینت مواد غذایی",room.oils.find_child("WallcabinetLeftHinge",true,false))
		jar_unit.second_door = room.oils.find_child("WallcabinetRightHinge",true,false)
	var cupboard: Node3D = room.spices
	for spec in [["PressureCooker",1,0.,0.],["Pitcher",1,-.28,0.],["Ladle",2,-.32,.1],["BrothBowl",2,-.16,0.],["BrothBowl",2,0.,0.],["BrothBowl",2,.16,0.],["BrothBowl",2,.32,0.]]:
		var shelf := cupboard.find_child("BasecabinetShelfSocket%d"%spec[1],true,false) as Node3D
		var obj := Props.group(shelf,Vector3(spec[2],.004,spec[3]))
		match spec[0]:
			"PressureCooker":
				pot = obj
				asset("Tools/PressureCooker",pot)
				lid = asset("Tools/PressureLid",pot,Vector3.UP*.227)
			"Pitcher":
				pitcher(obj)
				# Keep the wide jug below the 155 mm high boiler outlet.
				obj.scale.y = .62
			"Ladle": asset("Tools/Ladle",obj)
			"BrothBowl": asset("Tools/BrothBowl",obj)
		var unit := stockroom.register(spec[0],obj,shelf,"کابینت پایین ادویه‌ها",cupboard.find_child("BasecabinetLeftHinge",true,false))
		unit.second_door = cupboard.find_child("BasecabinetRightHinge",true,false)
	var shelf: Node3D = room.dishes.find_child("BasecabinetShelfSocket1",true,false)
	var vessel := Props.group(shelf,Vector3(-.285,.01,0))
	Props.vessel(vessel,[Vector2(.001,.001),Vector2(.065,.001),Vector2(.094,.087),Vector2(.089,.087),Vector2(.061,.007),Vector2(.001,.007)],Props.finish(Color("#2e8687")))
	stockroom.register("BeanBowl",vessel,shelf,"کابینت ظروف",room.dishes.find_child("BasecabinetLeftHinge",true,false))
	super.start(food,chef,stockroom)

func staging_slot(slot: int) -> Vector3:
	var kind: String = batch[slot-count].kind
	if kind=="CuttingBoard": return Vector3(19.24,.905,-2.45)
	if kind=="Platter": return Vector3(20.37,.905,-2.45)
	if kind=="BrothBowl": return Vector3(20.07+.19*(slot-count),.905,-2.09)
	return Vector3(20.36-floori(slot/9.)*.60,.905,-1.65+(slot%9)*.54)

func deliver() -> void:
	await super.deliver()
	for unit in batch:
		if unit.kind=="BrothBowl": bowls.append(unit)
		if unit.kind=="Potato" and unit!=picked.Potato: second_spud = unit
		if unit.kind=="FryingPan":
			# Imported grip points +X and the bowl lies 96 mm behind the origin.
			for child in unit.node.get_children():
				if child is Node3D: child.position.x += .096
			unit.node.rotation.y = PI
		if unit.kind=="PressureCooker":
			await move_food(lid,self,to_local(Vector3(19.81,.905,-2.46)),Vector3.ONE)

func tint_food(food: Node3D, color: Color) -> void:
	for mesh in food.find_children("*","MeshInstance3D",true,false):
		mesh.material_override = Props.finish(color)

func sprinkle(kind: String, vessel: Node3D, tint: Color) -> void:
	var jar_node := prop(kind)
	var target := vessel.global_position+Vector3.UP*(.19 if vessel==pot else .04)
	await move_item(kind,target+Vector3(.11,.12,0),"بالای ظرف")
	await slide(jar_node,"rotation:z",1.65,.22)
	await pour_ingredient(kind,jar_node.to_global(Vector3.UP*.11),target,.48,tint)
	await slide(jar_node,"rotation:z",0.,.22)
	await return_item(kind)

func heat_pan() -> void:
	var pan := prop("FryingPan")
	await move_item("FryingPan",BURNER,"اجاق")
	await slide(pan,"rotation:y",PI,.24)
	await flame(true)
	await season("Oil",pan.global_position,-1.95)

func season(kind: String, point: Vector3, tilt: float) -> void:
	if kind!="Oil" or steps[step].Action=="tahdig":
		await super.season(kind,point,tilt)
		return
	var bottle := prop("Oil")
	var cap := bottle.find_child("Screw cap*",true,false) as Node3D
	var end := point+Vector3.UP*.009
	await move_item(kind,end+Vector3.UP*.15-(Vector3.UP*.29).rotated(Vector3.BACK,tilt),"بالای ماهیتابه")
	if cap: cap.hide()
	await slide(bottle,"rotation:z",tilt,.35)
	game_audio.effect("pour")
	if is_instance_valid(pan_oil): pan_oil.queue_free()
	pan_oil = surface_disc(prop("FryingPan"),Vector3.UP*.009,.102,.0015,COOKING_OIL)
	pan_oil.scale = Vector3(.04,1,.04)
	create_tween().tween_property(pan_oil,"scale",Vector3.ONE,.78)
	await stream_between(bottle.to_global(Vector3.UP*.29),end,Color("#dfac3d"),.82)
	await slide(bottle,"rotation:z",0.,.3)
	if cap: cap.show()
	await return_item(kind)
func stir(vessel: Node3D) -> void:
	var spoon := prop("Teaspoon")
	var rest := spoon.rotation
	await move_item("Teaspoon",vessel.global_position+Vector3.UP*.2,"بالای تابه")
	await slide(spoon,"rotation",Vector3(-PI/2,0,0),.2)
	var tip_offset := spoon.global_basis*Vector3(0,.007,-.13)
	await close_up(vessel.global_position)
	for i in 16:
		var a := i*PI/4
		await slide(spoon,"global_position",vessel.to_global(Vector3(.05*cos(a),.029,.05*sin(a)))-tip_offset,.095)
	await slide(spoon,"rotation",rest,.2)
	await return_item("Teaspoon")

func take_from_jar(kind: String, contents: Node3D, destination: Node3D, at: Vector3) -> void:
	var container := prop(kind)
	var cap: Node3D = caps[kind]
	await close_up(container.global_position+Vector3.UP*.1)
	await slide(cap,"rotation:y",PI,.35)
	await slide(cap,"position:y",.265,.23)
	await slide(cap,"position:x",.16,.22)
	await slide(cap,"position:y",.008,.26)
	await slide(contents,"position:y",.27,.34)
	await move_food(contents,destination,at,Vector3.ONE)
	await close_up(container.global_position+Vector3.UP*.1)
	await slide(cap,"position:y",.265,.26)
	await slide(cap,"position:x",0.,.22)
	await slide(cap,"position:y",.197,.23)
	await slide(cap,"rotation:y",0.,.33)

func rinse_beans() -> void:
	var bowl := prop("BeanBowl")
	await take_from_jar(BEANS,beans,bowl,Vector3.UP*.012)
	await move_item("BeanBowl",SINK,"سینک")
	for i in 2:
		await stream_between(SINK+Vector3.UP*.26,SINK+Vector3.UP*.06,Color("#b2d8ec"),.64)
		var liquid := surface_disc(bowl,Vector3.UP*.068,.081,.003,Color("#add5ea77"))
		await time_card(SINK+Vector3.UP*.16,"خیساندن لوبیا • ۶ ساعت" if i==0 else "تعویض آب • ۶ ساعت دیگر")
		await slide(bowl,"rotation:z",.68,.3)
		await stream_between(bowl.to_global(Vector3(-.085,.08,0)),SINK+Vector3(-.14,-.07,0),Color("#cba993"),.49)
		liquid.queue_free()
		await slide(bowl,"rotation:z",0.,.3)
	await return_item("BeanBowl")
	await move_item("Colander",SINK,"سینک")
	await move_food(beans,prop("Colander"),Vector3.UP*.074,Vector3.ONE)
	await stream_between(SINK+Vector3.UP*.24,SINK+Vector3.UP*.09,Color("#b2d8ec"),.48)
	await return_item("Colander")

func knife_pass(focus: Vector3, cuts: int, width: float, axis: float, height: float) -> void:
	var knife := prop("TableKnife")
	await move_item("TableKnife",focus+Vector3.UP*(height+.08),"تخته")
	await slide(knife,"global_rotation",Vector3(0,axis,-PI/2),.23)
	await close_up(focus)
	var edge := knife.global_basis*Vector3(knife.get_meta("cutting_edge"))
	for i in cuts:
		var at := focus+Vector3.RIGHT.rotated(Vector3.UP,axis)*width*((i+.5)/cuts-.5)-edge
		await slide(knife,"global_position",at+Vector3.UP*height,.11)
		await slide(knife,"global_position",at,.11)
		game_audio.effect("place")
	await slide(knife,"global_position",focus+Vector3.UP*(height+.08),.18)
	await slide(knife,"global_rotation",Vector3.ZERO,.21)
	await return_item("TableKnife")

func cut_shoulder() -> void:
	var board := prop("CuttingBoard")
	var focus := board.global_position+Vector3.UP*.023
	var shoulder := prop("LambShoulder")
	await move_item("LambShoulder",focus,"تختهٔ کار")
	await knife_pass(focus-Vector3.RIGHT*.035,1,0.,0.,.14)
	shoulder.scale.x *= .64
	shoulder.global_position.x += .048
	pieces = Props.group(board,Vector3(-.081,.037,0))
	for i in 24:
		var chunk := asset("Persian/StewLamb",pieces,Vector3((i%4-1.5)*.021,0,(floori(i/4.)-2.5)*.022))
		chunk.rotation.y = sin(i)*.27
		chunk.scale = Vector3(1.+.09*sin(i),1.+.14*cos(i),1.)
	await visit(shoulder_home.global_position+Vector3(0,.13,.95),shoulder_home.global_position,52.)
	await slide(shoulder_door,"rotation:y",-1.56,.36)
	await transfer(picked.LambShoulder,shoulder_home.to_global(shoulder_pose.origin),"یخچال",shoulder_home)
	await slide(shoulder_door,"rotation:y",0.,.36)
	await close_up(focus)
	await slide(pieces,"position:x",0.,.35)
	await knife_pass(focus,3,.066,0.,.075)
	await knife_pass(focus,5,.11,PI/2,.075)
	for i in 24:
		var chunk := pieces.get_child(i) as Node3D
		chunk.position = Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*.09*sqrt((i+.5)/24.)
		chunk.rotation = Vector3(sin(i)*.42,i*2.4,cos(i)*.38)

func pierce_limes() -> void:
	var board := prop("CuttingBoard")
	await take_from_jar(LIMES,limes,board,Vector3.UP*.049)
	await move_item("CuttingBoard",SINK,"سینک")
	await stream_between(SINK+Vector3.UP*.25,SINK+Vector3.UP*.072,Color("#aed8ee"),.5)
	await return_item("CuttingBoard")
	for fruit in limes.get_children():
		var top: Vector3 = fruit.global_position+Vector3.UP*.019
		await knife_pass(top,2,.021,0.,.072)
		for side in [-1,1]:
			surface_disc(fruit,Vector3(side*.006,.023,0),.002,.002,Color("#2a1709"))

func draw_hot_water(kind: String) -> Node3D:
	var vessel := prop(kind)
	var large := kind=="Pitcher"
	var boiler: Node3D = get_parent().get_node("PrepareKitchen/ElectricWaterBoiler")
	var tap := boiler.find_child("Dispensing spout",true,false) as MeshInstance3D
	var box := tap.get_aabb()
	var spout := tap.to_global(Vector3(box.get_center().x,box.position.y,box.end.z-.011))
	var lever := boiler.find_child("Tap lever",true,false) as Node3D
	var closed := lever.rotation.y
	var duration := 1.35 if large else .53
	await move_item(kind,spout-Vector3.UP*(.147 if large else .115),"زیر شیر کتری")
	await visit(spout+Vector3(.22,.12,.48),spout-Vector3.UP*.025,42.)
	await slide(lever,"rotation:y",closed-PI/2,.38)
	var liquid := surface_disc(vessel,Vector3.UP*.012,.065 if large else .033,.003,Color("#adcbd9"))
	var level := .105 if large else .042
	create_tween().tween_property(liquid,"position:y",level,duration)
	await stream_between(spout,liquid.global_position,Color("#bdd9da"),duration,.006 if large else .004)
	await slide(lever,"rotation:y",closed,.38)
	return liquid

func fill_pitcher() -> void:
	var jug := prop("Pitcher")
	var liquid := await draw_hot_water("Pitcher")
	await move_item("Pitcher",BURNER+Vector3(.158,.375,0),"بالای زودپز")
	await slide(jug,"rotation:z",1.24,.43)
	liquid.hide()
	broth = surface_disc(pot,Vector3.UP*.055,.146,.008,broth_color)
	create_tween().tween_property(broth,"position:y",.148,1.35)
	await stream_between(jug.to_global(Vector3(-.067,.197,0)),BURNER+Vector3.UP*.135,Color("#bdd9da"),1.4,.009)
	liquid.queue_free()
	await slide(jug,"rotation:z",0.,.36)
	await return_item("Pitcher")

func pressure_cycle() -> void:
	await move_food(lid,pot,Vector3.UP*.227,Vector3.ONE)
	game_audio.effect("click")
	await slide(lid,"rotation:y",.43,.5)
	if steam and steam.get_parent()!=pot: steam.reparent(pot,false)
	show_steam(pot,.31)
	steam.position = lid.transform*Vector3(0,.081,.089)
	steam.emission_sphere_radius = .008
	await slide(service.dial,"rotation:z",.42,.4)
	await time_card(BURNER+Vector3.UP*.41,"پخت با فشار و شعلهٔ کم • ۳۵ دقیقه")
	await flame(false)
	steam.emitting = false

func portion_stew() -> void:
	var ladle := prop("Ladle")
	var cooked := [Props.finish(Color("#68301c")),Props.finish(Color("#834129")),Props.finish(Color("#542719"))]
	for i in 4:
		var bowl: Node3D = bowls[i].node
		var source := pot.global_position+Vector3.UP*.145
		await move_item("Ladle",source+Vector3.UP*.15,"بالای زودپز")
		await slide(ladle,"global_position",source,.32)
		var scoop := surface_disc(ladle,Vector3.UP*.023,.04,.004,broth_color)
		await slide(ladle,"global_position",source+Vector3.UP*.18,.28)
		await move_item("Ladle",bowl.global_position+Vector3.UP*.15,"بالای خورش‌خوری")
		await slide(ladle,"rotation:z",1.13,.25)
		await stream_between(ladle.global_position,bowl.global_position+Vector3.UP*.048,broth_color,.5,.012)
		scoop.queue_free()
		await slide(ladle,"rotation:z",0.,.25)
		var serving := surface_disc(bowl,Vector3.UP*.052,.064,.008,broth_color)
		serving.name = "Stew"
		broth.position.y -= .025
		for j in 30:
			var grain := pulses.get_child(0) as Node3D
			grain.reparent(bowl)
			grain.position = Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*.056*sqrt((j+.5)/30.)+Vector3.UP*.056
			grain.scale = Vector3.ONE if green_stew else Vector3(.009,.005,.009)
		for j in 6:
			var chunk := pieces.get_child(0) as Node3D
			chunk.reparent(bowl)
			chunk.position = Vector3.RIGHT.rotated(Vector3.UP,j*TAU/6+i*.63)*(.033+.009*sin(j*4+i))+Vector3.UP*.058
			chunk.scale *= .9
			for mesh in chunk.find_children("*","MeshInstance3D",true,false): mesh.material_override = cooked[(i+j)%3]
		if green_stew:
			var flecks := asset("Persian/MincedHerbs",bowl,Vector3.UP*.055)
			flecks.scale = Vector3(.51,.13,.51)
			tint_food(flecks,Color("#344b13"))
		if i<3:
			var fruit := limes.get_child(0) as Node3D
			fruit.reparent(bowl)
			fruit.position = Vector3(.009*sin(i),.068,.007*cos(i))
		for j in 7:
			surface_disc(bowl,Vector3(.051*cos(j*.89),.0565,.051*sin(j*.89)),.004,.0005,Color("#cb882299"))
		await close_up(bowl.global_position)
	broth.hide()
	onion.hide()
	if green_stew: greens.hide()
	await return_item("Ladle")
	await visit(prop("Platter").global_position+Vector3(-.1,.94,.55),prop("Platter").global_position+Vector3.BACK*.14,48.)

func setup_station(counter: Node3D) -> void:
	station = preload("res://Scripts/Fixtures/SodaFountain.gd").fountain(counter)
	station.position = Vector3(-.22,.91,.35)
	station.name = "DooghFountain"
	var enamel := Props.finish(Color("#137b91"),.24)
	for child in station.get_children():
		if child is Label3D: child.text = "دوغ"
		elif child is MeshInstance3D and child.position.y > .19 and child.position.z < 0:
			child.material_override = enamel
	for i in 4: glasses.append(station.get_node("Glass%d"%i))

func fill_doogh() -> void:
	for i in 4:
		await visit(station.to_global(Vector3(0,.46,.88)),station.to_global(Vector3(0,.17,.08)),51.)
		var glass := glasses[i]
		await slide(glass,"position",Vector3(0,.059,.25),.43)
		await slide(glass,"position",Vector3(0,.042,.085),.42)
		var liquid := Props.finish(Color("#faf8e9"))
		var stream := Props.ring(station,.005,.005,.161,.216,liquid)
		stream.position.z = .085
		var drink := Props.ring(glass,.024,.035,.012,.139,liquid)
		drink.scale.y = .02
		game_audio.effect("pour")
		var fill := create_tween().set_parallel()
		fill.tween_property(drink,"scale:y",1.,1.24)
		fill.tween_property(drink,"position:y",.081,1.24)
		await fill.finished
		stream.queue_free()
		Props.ring(glass,.035,.035,.152,.005,Props.finish(Color.WHITE))
		await slide(glass,"position",Vector3(0,.06,.26),.34)
		drink.name = "Doogh"
		var pos := Vector3(-.351 if i%2==0 else .351,.841,-.065 if i<2 else .065)
		await move_food(glass,service.cart,pos,Vector3.ONE)

func interaction_point() -> Vector3:
	if steps[step].Action=="drinks": return station.global_position+Vector3.UP*.2
	return super.interaction_point()

func serve_stew(loading: bool) -> void:
	var holder: Node3D = service.cart if loading else service.tables[4]
	var y := .841 if loading else .761
	var dish := prop("Platter")
	await transfer(picked.Platter,holder.to_global(Vector3(0,y,0)),"چرخ سرو" if loading else "میز مهمان",holder)
	await slide(dish,"rotation:y",PI/2 if loading else 0.,.3)
	for i in 4:
		var x := (-1 if i%2==0 else 1)*(.237 if loading else .157)
		var z := (-1 if i<2 else 1)*(.101 if loading else .263)
		await transfer(bowls[i],holder.to_global(Vector3(x,y,z)),"چرخ سرو" if loading else "میز مهمان",holder)
	if not loading:
		for i in 4:
			var place := Vector3(.444,y,.218).rotated(Vector3.UP,i*PI/2)
			await move_food(glasses[i],holder,place,Vector3.ONE)
	await visit(holder.to_global(Vector3(.04,y+1.42,.74)),holder.to_global(Vector3.UP*y),49.)

func cook(action_id: String) -> void:
	var pan := prop("FryingPan") if picked.has("FryingPan") else null
	match action_id:
		"soak_beans":
			await rinse_beans()
		"chop_herbs":
			var board := prop("CuttingBoard")
			await move_food(leafy,board,Vector3.UP*.021,Vector3.ONE)
			await knife_pass(board.global_position+Vector3.UP*.025,16,.31,0.,.133)
			leafy.hide()
			greens = asset("Persian/MincedHerbs",board,Vector3.UP*.025)
			greens.scale = Vector3(1.38,1.9,1.12)
			await knife_pass(board.global_position+Vector3.UP*.025,14,.22,PI/2,.12)
		"herbs":
			await heat_pan()
			await move_food(greens,pan,Vector3.UP*.014,Vector3(1.,1.4,1.))
			frying_active = true
			await stir(pan)
			await slide(greens,"scale",Vector3(.94,.58,.94),.65)
			tint_food(greens,Color("#345622"))
			await time_card(BURNER+Vector3.UP*.15,"تفت آرام سبزی در روغن • ۱۵ دقیقه")
			await flame(false)
			await close_up(BURNER)
			await move_food(greens,pot,Vector3.UP*.026,Vector3(1.12,.8,1.12))
			await return_item("FryingPan")
		"base":
			await cut("Onion",6)
			await heat_pan()
			await move_food(onion,pan,Vector3.UP*.018,Vector3.ONE)
			frying_active = true
			await stir(pan)
			tint_food(onion,Color("#dca447"))
			await sprinkle("Turmeric",pan,Color("#d89d29"))
			await sprinkle("BlackPepper",pan,Color("#463f39"))
			await flame(false)
		"butcher":
			await cut_shoulder()
		"sear_lamb":
			await flame(true)
			await move_food(pieces,pan,Vector3.UP*.028,Vector3.ONE)
			frying_active = true
			await stir(pan)
			for chunk in pieces.get_children():
				tint_food(chunk,Color("#6c301b").lerp(Color("#9b5832"),.5+.45*sin(chunk.get_index())))
			await wash_tools()
		"load_stew":
			await flame(false)
			await move_food(pieces,pot,Vector3.UP*.076,Vector3.ONE)
			await move_food(onion,pot,Vector3.UP*.055,Vector3.ONE,false)
			await return_item("FryingPan")
			if green_stew:
				await move_food(beans,pot,Vector3.UP*.088,Vector3.ONE)
			await move_item("PressureCooker",BURNER,"اجاق")
			await fill_pitcher()
			await flame(true)
		"pressure":
			await pressure_cycle()
		"pierce":
			await pierce_limes()
		"rest":
			await time_card(BURNER+Vector3.UP*.41,"افت طبیعی و کامل فشار")
			await slide(lid,"rotation:y",0.,.45)
			game_audio.effect("click")
			await move_food(lid,self,to_local(Vector3(19.81,.905,-2.46)),Vector3.ONE)
			await return_item("PressureCooker")
		"measure","wash","boil","drain","tahdig","steam":
			if action_id=="boil" and steam:
				steam.reparent(prop("StockPot"),false)
				steam.position = Vector3.ZERO
				steam.emission_sphere_radius = .038
			await super.cook(action_id)
			if action_id=="steam":
				await time_card(BURNER+Vector3.UP*.23,"پایان دم کشیدن پلو • حدود ۴۰ دقیقه")
				steam.emitting = false
				await flame(false)
				await return_item("PotLid")
				await return_item("StockPot")
		"finish_stew":
			await move_item("PressureCooker",BURNER,"اجاق")
			await flame(true)
			await move_food(limes,pot,Vector3.UP*.155,Vector3.ONE)
			pieces.position.y = .148
			for i in 3:
				limes.get_child(i).position = Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3)*.075
			if green_stew:
				greens.position.y = .149
				greens.scale = Vector3(1.23,.14,1.31)
				beans.position.y = .149
				for grain in beans.get_children():
					var n := grain.get_index()
					grain.position = Vector3.RIGHT.rotated(Vector3.UP,n*2.4)*.132*sqrt((n+.5)/120.)
					grain.position.y = sin(n)*.003
					grain.scale = Vector3.ONE
			await close_up(BURNER+Vector3.UP*.15)
			await time_card(BURNER+Vector3.UP*.27,"جا افتادن خورش بدون فشار • ۳۰ دقیقه")
			await sprinkle("Salt",pot,Color.WHITE)
			if green_stew:
				await flame(false)
				await return_item("PressureCooker")
		"plate_rice":
			var dish := prop("Platter")
			await move_food(grain_pile,dish,Vector3(0,.033,-.018),Vector3(1.60,1.55,1.05))
			for i in slices.size():
				slices[i].material_override = Props.finish(Color("#bd8438"))
				await move_food(slices[i],dish,Vector3(-.09+(i%4)*.035,.035+floori(i/4.)*.009,.091),Vector3(.73,1,.73),false)
		"portion":
			await portion_stew()
		"drinks":
			await fill_doogh()
		"load_cart","deliver_table":
			await serve_stew(action_id=="load_cart")
		_:
			await serve_course(action_id)
